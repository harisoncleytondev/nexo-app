package assistant

import (
	_ "embed"
	"encoding/json"
	"math"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode"

	"golang.org/x/text/runes"
	"golang.org/x/text/transform"
	"golang.org/x/text/unicode/norm"
)

//go:embed weights.json
var embeddedWeights []byte

type tfidfSpec struct {
	Vocab    map[string]int `json:"vocab"`
	IDF      []float64      `json:"idf"`
	NgramMin int            `json:"ngram_min"`
	NgramMax int            `json:"ngram_max"`
}

type linearModelSpec struct {
	Classes   []string    `json:"classes"`
	Coef      [][]float64 `json:"coef"`
	Intercept []float64   `json:"intercept"`
	Word      tfidfSpec   `json:"word"`
	Char      tfidfSpec   `json:"char"`
}

type weightsPayload struct {
	IntentModel    linearModelSpec            `json:"intent_model"`
	CategoryModels map[string]linearModelSpec `json:"category_models"`
}

type InferData struct {
	Amount            *float64 `json:"amount"`
	Description       string   `json:"description"`
	SuggestedCategory string   `json:"suggested_category"`
	PaymentMethod     *string  `json:"payment_method"`
	Date              string   `json:"date"`
	Time              *string  `json:"time"`
}

type InferResponse struct {
	Intent     string    `json:"intent"`
	Confidence float64   `json:"confidence"`
	Data       InferData `json:"data"`
}

type Engine struct {
	weights weightsPayload
}

func NewEngine() (*Engine, error) {
	var w weightsPayload
	if err := json.Unmarshal(embeddedWeights, &w); err != nil {
		return nil, err
	}
	return &Engine{weights: w}, nil
}

func stripAccents(s string) string {
	t := transform.Chain(norm.NFD, runes.Remove(runes.In(unicode.Mn)), norm.NFC)
	res, _, err := transform.String(t, s)
	if err != nil {
		return s
	}
	return res
}

var wordTokenRe = regexp.MustCompile(`\b\w\w+\b`)
var taskOverrideRe = regexp.MustCompile(`\b(lembrar|lembra|não esquecer|nao esquecer|preciso fazer|tenho que fazer|devo fazer)\b`)

func computeTfidf(tokens []string, spec tfidfSpec) []float64 {
	vec := make([]float64, len(spec.IDF))
	if len(tokens) == 0 {
		return vec
	}

	counts := make(map[int]float64)
	for n := spec.NgramMin; n <= spec.NgramMax; n++ {
		if len(tokens) < n {
			continue
		}
		for i := 0; i <= len(tokens)-n; i++ {
			gram := strings.Join(tokens[i:i+n], " ")
			if idx, ok := spec.Vocab[gram]; ok {
				counts[idx]++
			}
		}
	}

	var normSq float64
	for idx, tf := range counts {
		val := tf * spec.IDF[idx]
		vec[idx] = val
		normSq += val * val
	}
	if normSq > 0 {
		invNorm := 1.0 / math.Sqrt(normSq)
		for idx := range counts {
			vec[idx] *= invNorm
		}
	}
	return vec
}

func computeCharWbTfidf(text string, spec tfidfSpec) []float64 {
	vec := make([]float64, len(spec.IDF))
	words := strings.Fields(strings.ToLower(text))
	if len(words) == 0 {
		return vec
	}

	counts := make(map[int]float64)
	for _, w := range words {
		padded := " " + w + " "
		runesWord := []rune(padded)
		for n := spec.NgramMin; n <= spec.NgramMax; n++ {
			if len(runesWord) < n {
				continue
			}
			for i := 0; i <= len(runesWord)-n; i++ {
				gram := string(runesWord[i : i+n])
				if idx, ok := spec.Vocab[gram]; ok {
					counts[idx]++
				}
			}
		}
	}

	var normSq float64
	for idx, tf := range counts {
		val := tf * spec.IDF[idx]
		vec[idx] = val
		normSq += val * val
	}
	if normSq > 0 {
		invNorm := 1.0 / math.Sqrt(normSq)
		for idx := range counts {
			vec[idx] *= invNorm
		}
	}
	return vec
}

func predictProba(model linearModelSpec, text string) (string, float64) {
	cleanWordText := stripAccents(strings.ToLower(text))
	tokens := wordTokenRe.FindAllString(cleanWordText, -1)

	wordVec := computeTfidf(tokens, model.Word)
	charVec := computeCharWbTfidf(text, model.Char)

	wordLen := len(wordVec)
	logits := make([]float64, len(model.Classes))
	maxLogit := math.Inf(-1)

	for c := range model.Classes {
		score := model.Intercept[c]
		coefRow := model.Coef[c]
		for i, v := range wordVec {
			if v != 0 {
				score += v * coefRow[i]
			}
		}
		for j, v := range charVec {
			if v != 0 {
				score += v * coefRow[wordLen+j]
			}
		}
		logits[c] = score
		if score > maxLogit {
			maxLogit = score
		}
	}

	var sumExp float64
	probs := make([]float64, len(logits))
	for i, l := range logits {
		e := math.Exp(l - maxLogit)
		probs[i] = e
		sumExp += e
	}

	bestIdx := 0
	bestProb := 0.0
	for i, p := range probs {
		prob := p / sumExp
		if prob > bestProb {
			bestProb = prob
			bestIdx = i
		}
	}
	return model.Classes[bestIdx], math.Round(bestProb*10000) / 10000
}

func categoryHint(text, intent string) string {
	if intent != "despesa" {
		return ""
	}
	lower := strings.ToLower(text)
	hints := []struct {
		category string
		words    []string
	}{
		{"Tecnologia", []string{"pc", "computador", "notebook", "celular", "fone", "teclado", "mouse", "monitor", "impressora", "tablet", "ssd", "webcam", "roteador", "smartwatch"}},
		{"Vestuário", []string{"camiseta", "calça", "calca", "tênis", "tenis", "vestido", "jaqueta", "meia", "bermuda", "blusa", "sapato", "sandália", "sandalia", "moletom", "pijama", "bolsa"}},
		{"Pets", []string{"ração", "racao", "veterinário", "veterinario", "pet", "cachorro", "gato", "coleira", "tosa", "antipulgas"}},
		{"Beleza", []string{"cabelo", "manicure", "shampoo", "perfume", "maquiagem", "barbearia", "sobrancelha", "depilação", "depilacao", "salão", "salao"}},
		{"Impostos e Taxas", []string{"iptu", "ipva", "multa", "tarifa", "cartório", "cartorio", "licenciamento", "imposto", "iof", "darf"}},
		{"Alimentação", []string{"coca", "refrigerante", "lanche", "almoço", "almoco", "janta", "comida", "mercado", "padaria", "pizza", "café", "cafe", "ifood"}},
		{"Transporte", []string{"uber", "ônibus", "onibus", "gasolina", "combustível", "combustivel", "estacionamento", "metrô", "metro", "passagem"}},
		{"Moradia", []string{"aluguel", "luz", "energia", "água", "agua", "condomínio", "condominio", "gás", "gas", "internet"}},
		{"Saúde", []string{"remédio", "remedio", "farmácia", "farmacia", "médico", "medico", "dentista", "consulta", "exame"}},
		{"Lazer", []string{"cinema", "show", "bar", "jogo", "viagem", "passeio", "sorvete"}},
		{"Educação", []string{"curso", "faculdade", "aula", "apostila", "escola", "livro"}},
		{"Assinaturas", []string{"netflix", "spotify", "icloud", "streaming", "assinatura"}},
	}

	for _, h := range hints {
		for _, w := range h.words {
			re := regexp.MustCompile(`\b` + regexp.QuoteMeta(w) + `\b`)
			if re.MatchString(lower) {
				return h.category
			}
		}
	}
	return ""
}

var (
	milRe          = regexp.MustCompile(`(?i)\b(\d+(?:[.,]\d+)?)\s*mil\b`)
	currencyRe     = regexp.MustCompile(`(?i)r\$\s*(\d{1,3}(?:\.\d{3})*(?:,\d{1,2})|\d+(?:[.,]\d{1,2})?)`)
	commaDecRe     = regexp.MustCompile(`(\d{1,3}(?:\.\d{3})*,\d{1,2})`)
	unitCurrencyRe = regexp.MustCompile(`(?i)(\d+(?:[.,]\d{1,2})?)\s*(?:reais|real|conto|contos|pila)`)
	genericNumRe   = regexp.MustCompile(`\b(\d+(?:[.,]\d{1,2})?)\b`)
	fullDateRe     = regexp.MustCompile(`\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?\b`)
	dayNumRe       = regexp.MustCompile(`\bdia\s+(\d{1,2})\b`)
	timeRe         = regexp.MustCompile(`\b(\d{1,2})\s*(?:h(?:oras?)?|horas?|:)\s*(\d{2})?\b|(?:às|as)\s+(\d{1,2})\b`)
)

func extractAmount(text string) *float64 {
	if m := milRe.FindStringSubmatch(text); len(m) > 1 {
		raw := strings.ReplaceAll(m[1], ",", ".")
		if v, err := strconv.ParseFloat(raw, 64); err == nil {
			res := v * 1000.0
			return &res
		}
	}
	for _, re := range []*regexp.Regexp{currencyRe, commaDecRe, unitCurrencyRe} {
		if m := re.FindStringSubmatch(text); len(m) > 1 {
			raw := m[1]
			if strings.Contains(raw, ",") && strings.Contains(raw, ".") {
				raw = strings.ReplaceAll(strings.ReplaceAll(raw, ".", ""), ",", ".")
			} else if strings.Contains(raw, ",") {
				raw = strings.ReplaceAll(raw, ",", ".")
			}
			if v, err := strconv.ParseFloat(raw, 64); err == nil {
				return &v
			}
		}
	}
	if loc := genericNumRe.FindStringSubmatchIndex(text); len(loc) >= 4 {
		endPos := loc[1]
		if endPos < len(text) {
			nextChar := strings.ToLower(string(text[endPos]))
			if nextChar == "h" || nextChar == ":" {
				return nil
			}
		}
		raw := strings.ReplaceAll(text[loc[2]:loc[3]], ",", ".")
		if v, err := strconv.ParseFloat(raw, 64); err == nil {
			return &v
		}
	}
	return nil
}

func extractPaymentMethod(text string) *string {
	lower := strings.ToLower(text)
	kws := []struct {
		kw  string
		out string
	}{
		{"pix", "Pix"},
		{"débito", "Débito"},
		{"debito", "Débito"},
		{"crédito", "Cartão de Crédito"},
		{"credito", "Cartão de Crédito"},
		{"dinheiro", "Dinheiro"},
		{"espécie", "Dinheiro"},
		{"boleto", "Boleto"},
	}
	for _, item := range kws {
		re := regexp.MustCompile(`\b` + regexp.QuoteMeta(item.kw) + `\b`)
		if re.MatchString(lower) {
			val := item.out
			return &val
		}
	}
	return nil
}

func extractDateAndTime(text string, ref time.Time) (string, *string) {
	lower := strings.ToLower(text)
	target := ref

	if strings.Contains(lower, "ontem") {
		target = ref.AddDate(0, 0, -1)
	} else if strings.Contains(lower, "amanhã") || strings.Contains(lower, "amanha") {
		target = ref.AddDate(0, 0, 1)
	} else if m := fullDateRe.FindStringSubmatch(lower); len(m) >= 3 {
		day, _ := strconv.Atoi(m[1])
		month, _ := strconv.Atoi(m[2])
		year := ref.Year()
		if m[3] != "" {
			if y, err := strconv.Atoi(m[3]); err == nil {
				year = y
				if year < 100 {
					year += 2000
				}
			}
		}
		if day >= 1 && day <= 31 && month >= 1 && month <= 12 {
			target = time.Date(year, time.Month(month), day, 0, 0, 0, 0, ref.Location())
		}
	} else if m := dayNumRe.FindStringSubmatch(lower); len(m) >= 2 {
		day, _ := strconv.Atoi(m[1])
		if day >= 1 && day <= 31 {
			target = time.Date(ref.Year(), ref.Month(), day, 0, 0, 0, 0, ref.Location())
		}
	}

	var timeOut *string
	if m := timeRe.FindStringSubmatch(lower); len(m) >= 4 {
		var hour, minute int
		if m[1] != "" {
			hour, _ = strconv.Atoi(m[1])
			if m[2] != "" {
				minute, _ = strconv.Atoi(m[2])
			}
		} else if m[3] != "" {
			hour, _ = strconv.Atoi(m[3])
		}
		if hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59 {
			formatted := strconv.Itoa(hour)
			if hour < 10 {
				formatted = "0" + formatted
			}
			minStr := strconv.Itoa(minute)
			if minute < 10 {
				minStr = "0" + minStr
			}
			val := formatted + ":" + minStr
			timeOut = &val
		}
	}

	return target.Format("2006-01-02"), timeOut
}

func cleanDescription(text string) string {
	v := strings.TrimSpace(text)
	actionRe := regexp.MustCompile(`(?i)^(?:eu\s+)?(?:gastei|paguei|comprei|recebi|ganhei|caiu|transferi|agendar|marcar)\b`)
	if loc := actionRe.FindStringIndex(v); loc != nil {
		v = strings.TrimLeft(v[loc[1]:], " ,:;-\")")
	}
	v = regexp.MustCompile(`(?i)\b(?:r\$\s*)?\d{1,3}(?:[. ]\d{3})*(?:[,.]\d+)?\s*(?:mil|reais|real|conto|contos|pila)\b`).ReplaceAllString(v, "")
	v = regexp.MustCompile(`(?i)\b(?:no|na|em|pelo|pela)\s+(?:pix|d[ée]bito|cr[ée]dito|cart[ãa]o|dinheiro)\b`).ReplaceAllString(v, "")
	v = regexp.MustCompile(`(?i)\b(?:hj|hoje|ontem|amanh[ãa]|dia\s+\d{1,2}|\d{1,2}/\d{1,2})\b`).ReplaceAllString(v, "")
	v = regexp.MustCompile(`(?i)\b(?:às|as)\s+\d{1,2}(?::\d{1,2})?\s*(?:h|horas?|m|minutos?)?\b`).ReplaceAllString(v, "")
	v = strings.Trim(regexp.MustCompile(`\s+`).ReplaceAllString(v, " "), " ,.-")
	if v == "" {
		return strings.TrimSpace(text)
	}
	return v
}

func (e *Engine) Infer(text string, ref time.Time) InferResponse {
	var intent string
	var confidence float64

	if taskOverrideRe.MatchString(strings.ToLower(text)) {
		intent = "tarefa"
		confidence = 0.98
	} else {
		intent, confidence = predictProba(e.weights.IntentModel, text)
	}

	var category string
	switch intent {
	case "agenda":
		category = "Compromisso"
	case "tarefa":
		category = "Tarefa"
	default:
		category = categoryHint(text, intent)
		if category == "" {
			if catModel, ok := e.weights.CategoryModels[intent]; ok {
				category, _ = predictProba(catModel, text)
			} else {
				category = "Outros"
			}
		}
	}

	var amount *float64
	var payment *string
	if intent == "despesa" || intent == "receita" {
		amount = extractAmount(text)
		payment = extractPaymentMethod(text)
	}
	dateStr, timeStr := extractDateAndTime(text, ref)

	return InferResponse{
		Intent:     intent,
		Confidence: confidence,
		Data: InferData{
			Amount:            amount,
			Description:       cleanDescription(text),
			SuggestedCategory: category,
			PaymentMethod:     payment,
			Date:              dateStr,
			Time:              timeStr,
		},
	}
}
