import json
import re
from pathlib import Path
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.pipeline import FeatureUnion
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score

DATASET_PATH = Path(__file__).resolve().parent.parent / "data" / "dataset.json"


class NexoClassifier:
    """Lightweight TF-IDF + LogisticRegression classifier for intent and category."""

    def __init__(self) -> None:
        self.intent_pipeline: Pipeline = Pipeline([
            ("features", FeatureUnion([
                ("word", TfidfVectorizer(ngram_range=(1, 2), lowercase=True, strip_accents="unicode")),
                ("char", TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), min_df=1)),
            ])),
            ("clf", LogisticRegression(max_iter=500)),
        ])
        self.category_pipeline: Pipeline = Pipeline([
            ("tfidf", TfidfVectorizer(ngram_range=(1, 2), lowercase=True)),
            ("clf", LogisticRegression(max_iter=500)),
        ])
        self._train_from_dataset()

    def _train_from_dataset(self) -> None:
        with open(DATASET_PATH, "r", encoding="utf-8") as f:
            data = json.load(f)

        texts = [item["text"] for item in data]
        intents = [item["intent"] for item in data]
        categories = [item["category"] for item in data]

        train_x, test_x, train_y, test_y = train_test_split(
            texts, intents, test_size=0.2, random_state=42, stratify=intents
        )
        metric_model = Pipeline([
            ("tfidf", TfidfVectorizer(ngram_range=(1, 2), strip_accents="unicode")),
            ("clf", LogisticRegression(max_iter=1000)),
        ])
        metric_model.fit(train_x, train_y)
        self.intent_accuracy = float(accuracy_score(test_y, metric_model.predict(test_x)))
        if self.intent_accuracy < 0.80:
            raise RuntimeError("Acurácia de intent abaixo de 80%; treinamento interrompido.")

        self.intent_pipeline.fit(texts, intents)
        # Category is conditional on intent. A single global category model
        # incorrectly lets agenda words compete with expense categories.
        self.category_pipelines = {}
        for intent in sorted(set(intents)):
            indexes = [i for i, value in enumerate(intents) if value == intent]
            if intent in ("agenda", "tarefa"):
                continue
            self.category_pipelines[intent] = Pipeline([
                ("features", FeatureUnion([
                    ("word", TfidfVectorizer(ngram_range=(1, 2), lowercase=True, strip_accents="unicode")),
                    ("char", TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), min_df=1)),
                ])),
                ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
            ])
            self.category_pipelines[intent].fit([texts[i] for i in indexes], [categories[i] for i in indexes])
        self.category_accuracy = None

    def predict(self, text: str) -> tuple[str, float, str]:
        lower = text.casefold()
        if re.search(r"\b(lembrar|lembra|não esquecer|nao esquecer|preciso fazer|tenho que fazer|devo fazer)\b", lower):
            intent = "tarefa"
            confidence = 0.98
        else:
            intent_probs = self.intent_pipeline.predict_proba([text])[0]
            best_idx = intent_probs.argmax()
            intent = str(self.intent_pipeline.classes_[best_idx])
            confidence = float(intent_probs[best_idx])
        if intent == "agenda":
            category = "Compromisso"
        elif intent == "tarefa":
            category = "Tarefa"
        else:
            category = self._category_hint(text, intent)
            if category is None:
                category = str(self.category_pipelines[intent].predict([text])[0])
        return intent, round(confidence, 4), category

    @staticmethod
    def _category_hint(text: str, intent: str) -> str | None:
        """High-precision vocabulary for common short mobile messages."""
        if intent == "despesa":
            lower = text.casefold()
            hints = [
                ("Tecnologia", ("pc", "computador", "notebook", "celular", "fone", "teclado", "mouse", "monitor", "impressora", "tablet", "ssd", "webcam", "roteador", "smartwatch")),
                ("Vestuário", ("camiseta", "calça", "calca", "tênis", "tenis", "vestido", "jaqueta", "meia", "bermuda", "blusa", "sapato", "sandália", "sandalia", "moletom", "pijama", "bolsa")),
                ("Pets", ("ração", "racao", "veterinário", "veterinario", "pet", "cachorro", "gato", "coleira", "tosa", "antipulgas")),
                ("Beleza", ("cabelo", "manicure", "shampoo", "perfume", "maquiagem", "creme facial", "barbearia", "sobrancelha", "depilação", "depilacao", "salão", "salao")),
                ("Casa e Decoração", ("sofá", "sofa", "cortina", "tapete", "panela", "lençol", "lencol", "liquidificador", "ventilador", "micro-ondas", "tinta", "vaso")),
                ("Impostos e Taxas", ("iptu", "ipva", "multa", "taxa bancária", "taxa bancaria", "tarifa", "cartório", "cartorio", "licenciamento", "imposto", "iof", "darf")),
                ("Seguros", ("seguro", "apólice", "apolice", "franquia", "proteção veicular", "protecao veicular")),
                ("Filhos e Família", ("fralda", "mesada", "babá", "baba", "creche", "pediatra", "berço", "berco", "pensão", "pensao")),
                ("Alimentação", ("coca", "refrigerante", "lanche", "almoço", "janta", "comida", "mercado", "padaria", "pizza", "café")),
                ("Transporte", ("uber", "ônibus", "onibus", "gasolina", "combustível", "estacionamento", "metrô", "metro", "passagem")),
                ("Moradia", ("aluguel", "luz", "energia", "água", "agua", "condomínio", "condominio", "gás", "gas")),
                ("Saúde", ("remédio", "remedio", "farmácia", "farmacia", "médico", "medico", "dentista", "consulta", "exame")),
                ("Lazer", ("cinema", "show", "bar", "jogo", "viagem", "passeio", "sorvete")),
                ("Educação", ("curso", "faculdade", "aula", "apostila", "escola", "livro")),
                ("Assinaturas", ("netflix", "spotify", "icloud", "streaming", "assinatura")),
            ]
            for category, words in hints:
                if any(re.search(rf"\b{re.escape(word)}\b", lower) for word in words):
                    return category
        return None
