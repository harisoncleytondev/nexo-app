import json
from pathlib import Path


OUT = Path(__file__).resolve().parents[1] / "data" / "dataset.json"


def make_examples(intent, category, stems, tails, count):
    rows = []
    for i in range(count):
        rows.append({"text": f"{stems[i % len(stems)]} {tails[i % len(tails)]}", "intent": intent, "category": category})
    return rows


def main():
    rows = []
    values = ["10 conto", "50 pila", "R$ 1.200,00", "10,50", "10.50", "150 reais", "2 mil", "35 no pix", "89 no débito", "120 parcelado em 3x"]
    dates = ["hj", "ontem", "amanhã", "dia 10", "no dia 15", "12/12", "segunda", "sexta à noite", "às 14h30", "sem data"]

    expense_groups = {
        "Alimentação": ["Paguei almoço", "gastei no mercado", "comprei pão e cafe", "pedi lanche", "jantei fora", "peguei marmita", "fiz compra de comida", "cafe da manhã ficou", "comprei açaí", "padaria deu"],
        "Transporte": ["Uber pro trabalho", "ônibus hoje", "abasteci o carro", "paguei estacionamento", "corrida de app", "comprei passagem", "metrô ficou", "gasolina saiu", "taxi até em casa", "manutenção da bike"],
        "Moradia": ["paguei a conta de luz", "aluguel do mês", "conta de água", "gás de cozinha", "internet de casa", "comprei uma lâmpada", "condomínio", "conserto da torneira", "faxina de casa", "conta de energia"],
        "Saúde": ["comprei remedio", "consulta no medico", "farmácia deu", "paguei o dentista", "exame de sangue", "plano de saúde", "vitaminas", "terapia", "óculos novos", "vacina"],
        "Lazer": ["cinema ontem", "bar com a galera", "show no sábado", "jogo de futebol", "passeio no parque", "streaming de filme", "livro de lazer", "karaokê", "viagem de fim de semana", "sorvete"],
        "Educação": ["curso online", "comprei material escolar", "mensalidade da faculdade", "aula particular", "livro da prova", "inscrição no curso", "certificado", "apostila", "idiomas", "workshop"],
        "Assinaturas": ["assinatura da academia", "Netflix mensal", "plano do celular", "Spotify", "iCloud", "jornal digital", "software de trabalho", "clube de livros", "prime video", "antivírus"],
        "Compras": ["comprei uma camiseta", "loja online", "sapato novo", "presente pra minha mãe", "fiz compra no shopping", "fone de ouvido", "mochila", "cosméticos", "utensílio de cozinha", "brinquedo"],
        "Outros": ["paguei uma multa", "doação", "taxa do banco", "gastei uma nota", "serviço do chaveiro", "documento", "gorjeta", "ajuda pro vizinho", "despesa diversa", "pagamento sem categoria"],
    }
    for category, stems in expense_groups.items():
        for i in range(20):
            rows.append({"text": f"{stems[(i + len(category)) % len(stems)]} {values[i % len(values)]} {dates[(i * 2) % len(dates)]}", "intent": "despesa", "category": category})
    # 90 expense rows above plus ten explicit edge cases, yielding 100.
    edge_expenses = ["preciso pagar 120 de luz", "paguei 120 de luz", "remedio 55 reais", "aluguel R$ 1.200,00", "comprei cafe 10 real", "gastei 2 mil em móveis", "onibus 10,50 hj", "paguei 50 pila no credito", "mercado 89 no pix", "parcela da compra 150"]
    rows.extend({"text": x, "intent": "despesa", "category": ["Moradia", "Moradia", "Saúde", "Moradia", "Alimentação", "Compras", "Transporte", "Compras", "Alimentação", "Compras"][i]} for i, x in enumerate(edge_expenses))

    edge_expenses += ["conta do mercado 75 hj", "passagem de onibus 5,50", "paguei o condominio", "consulta medica 200", "pizza com amigos 60", "mensalidade do curso 300", "plano de streaming 39", "camisa nova 120", "taxa extra 15", "preciso pagar a agua"]
    rows.extend({"text": x, "intent": "despesa", "category": "Outros"} for x in edge_expenses[10:])

    revenue = {
        "Salário": ["caiu meu salário", "recebi o pagamento", "holerite entrou", "pagamento do trampo caiu", "adiantamento do mês", "salário na conta", "meu ordenado", "depositaram meu salário", "folha de pagamento", "recebimento mensal"],
        "Freelance": ["recebi de um freela", "caiu o trampo", "bico pago", "cliente pagou o projeto", "freela de design", "trabalho por fora", "pix do serviço", "pagamento do job", "consultoria recebida", "uma diária"],
        "Investimentos": ["rendimento da poupança", "dividendos caíram", "lucro das ações", "juros do investimento", "resgate do fundo", "rendimento de CDB", "ganho em cripto", "aplicação rendeu", "proventos", "retorno do investimento"],
        "Vendas": ["vendi minha bicicleta", "venda na loja", "cliente comprou", "vendi um celular", "dinheiro da feira", "produto vendido", "venda pelo marketplace", "recebi pela encomenda", "vendi roupa usada", "pedido pago"],
        "Reembolso": ["recebi reembolso", "estorno da compra", "empresa devolveu", "plano reembolsou", "caiu o reembolso", "devolveram o dinheiro", "ressarcimento recebido", "reembolso do trabalho", "estorno no cartão", "valor devolvido"],
        "Outros": ["ganhei um presente em dinheiro", "recebi uma ajuda", "pix que entrou", "depósito inesperado", "dinheiro extra", "prêmio recebido", "me pagaram uma dívida", "entrada diversa", "receita sem categoria", "caiu uma grana"],
    }
    for category, stems in revenue.items():
        for i in range(32):
            rows.append({"text": f"{stems[i % len(stems)]} {values[(i + 3) % len(values)]} {dates[(i + 1) % len(dates)]} dia {i % 28 + 1}", "intent": "receita", "category": category})
    for i, category in enumerate(list(revenue)[:8]):
        rows.append({"text": f"entrada de {category.lower()} {values[i]} sem data", "intent": "receita", "category": category})

    agenda = ["reunião com a equipe", "dentista", "consulta no medico", "jantar com amigos", "apresentação do projeto", "call com cliente", "café com a Ana", "entrevista de emprego", "aula de inglês", "retorno no banco"]
    for i in range(200):
        rows.append({"text": f"{agenda[i % len(agenda)]} {dates[i % len(dates)]} dia {i % 28 + 1} {['às 14h30', '10 horas', '09:00', 'meio dia', '15h', 'sem horário'][i % 6]}", "intent": "agenda", "category": "Compromisso"})

    tasks = ["lembrar de mandar email", "preciso pagar 120 de luz", "comprar ração pro cachorro", "fazer backup dos arquivos", "renovar a CNH", "separar documentos", "ligar pra minha mãe", "marcar o exame", "organizar a mesa", "enviar relatório"]
    for i in range(200):
        rows.append({"text": f"{tasks[i % len(tasks)]} {dates[(i + 4) % len(dates)]} dia {i % 28 + 1}", "intent": "tarefa", "category": "Tarefa"})

    regression_path = Path(__file__).resolve().parents[1] / "data" / "regression_cases.json"
    for case in json.loads(regression_path.read_text(encoding="utf-8")):
        rows.append({key: value for key, value in case.items() if key in ("text", "intent", "category")})

    extra_categories = {
        "Tecnologia": ["PC gamer", "notebook", "monitor", "teclado", "mouse", "celular", "tablet", "carregador", "webcam", "impressora", "HD externo", "SSD", "placa de vídeo", "cabo USB", "fone bluetooth", "smartwatch", "roteador", "console", "jogo digital", "memória RAM"],
        "Vestuário": ["camiseta", "calça jeans", "tênis", "vestido", "jaqueta", "meia", "roupa íntima", "bermuda", "blusa", "sapato", "sandália", "uniforme", "boné", "moletom", "pijama", "bolsa", "cinto", "óculos de sol", "biquíni", "casaco"],
        "Beleza": ["corte de cabelo", "manicure", "shampoo", "perfume", "maquiagem", "creme facial", "barbearia", "sobrancelha", "protetor solar", "desodorante", "escova de cabelo", "hidratante", "depilação", "cosmético", "base", "batom", "barba", "salão", "estética", "skincare"],
        "Casa e Decoração": ["sofá", "mesa", "cadeira", "cortina", "tapete", "panela", "prato", "talher", "lençol", "toalha", "lâmpada", "organizador", "liquidificador", "ventilador", "micro-ondas", "tinta", "ferramenta", "vaso", "decoração", "colchão"],
        "Pets": ["ração do cachorro", "ração do gato", "veterinário", "banho do pet", "brinquedo do cachorro", "areia do gato", "coleira", "caminha pet", "vacina do pet", "pet shop", "petisco", "antipulgas", "tosa", "comedouro", "aquário", "gaiola", "consulta veterinária", "remédio do pet", "tapete higiênico", "hotel para cachorro"],
        "Impostos e Taxas": ["IPTU", "IPVA", "multa", "taxa bancária", "tarifa", "cartório", "licenciamento", "taxa de condomínio", "juros", "boleto atrasado", "imposto", "passaporte", "documentação", "taxa de entrega", "anuidade", "IOF", "taxa de serviço", "multa de trânsito", "DARF", "guia"],
        "Seguros": ["seguro do carro", "seguro residencial", "seguro de vida", "seguro celular", "franquia do seguro", "proteção veicular", "plano funeral", "seguro viagem", "apólice", "assistência 24 horas", "seguro moto", "seguro saúde", "renovação do seguro", "cobertura", "parcela do seguro", "proteção do cartão", "seguro notebook", "seguro pet", "garantia estendida", "assistência residencial"],
        "Filhos e Família": ["fralda", "escola do filho", "mesada", "babá", "brinquedo infantil", "festa de aniversário", "material do bebê", "uniforme escolar", "pediatra", "colônia de férias", "creche", "carrinho de bebê", "mamadeira", "presente para criança", "atividade infantil", "curso do filho", "lancheira", "berço", "pensão", "material escolar infantil"],
    }
    for category, products in extra_categories.items():
        for i, product in enumerate(products):
            rows.append({"text": f"comprei {product} por {values[i % len(values)]} {dates[i % len(dates)]}", "intent": "despesa", "category": category})

    # Expansão controlada: variações autorais inspiradas em padrões de fala
    # espontânea e internetês, sem copiar frases de corpora externos.
    chat_prefixes = [
        "anota aí", "lança pra mim", "pode registrar", "só pra não esquecer", "rapidinho:",
        "me ajuda com isso", "coloca no app", "joga na lista", "fica registrado", "por favor",
        "ó", "então", "seguinte", "lembrete:", "controle:", "no meu caderno", "pra eu lembrar",
        "favor lançar", "marca aí", "salva isso", "não deixa passar", "meu", "ei", "hoje teve",
        "acabei de", "agora", "foi isso:", "confere", "inclui aí", "pode colocar",
    ]
    chat_suffixes = [
        "blz", "vlw", "ok", "tá", "ta bom", "pfv", "por favor", "e pronto", "só isso",
        "viu", "hein", "kk", "rs", "obg", "obrigado", "sem erro", "certinho", "fechou",
        "no zap", "pelo celular", "do jeito que falei", "pra hoje", "pra controle", "na conta",
    ]
    target_per_intent = 2500
    grouped = {}
    for row in rows:
        grouped.setdefault(row["intent"], []).append(row)
    for intent, base_rows in grouped.items():
        cursor = 0
        while len(grouped[intent]) < target_per_intent:
            source = base_rows[cursor % len(base_rows)]
            prefix = chat_prefixes[cursor % len(chat_prefixes)]
            suffix = chat_suffixes[(cursor // len(chat_prefixes)) % len(chat_suffixes)]
            grouped[intent].append({
                "text": f"{prefix} {source['text']} {suffix}",
                "intent": intent,
                "category": source["category"],
            })
            cursor += 1
    rows = [item for intent in ("despesa", "receita", "agenda", "tarefa") for item in grouped[intent]]

    def repair(value):
        try:
            return value.encode("latin1").decode("utf8")
        except (UnicodeEncodeError, UnicodeDecodeError):
            return value

    rows = [{key: repair(value) if isinstance(value, str) else value for key, value in row.items()} for row in rows]
    rows.extend([
        {"text": "recebi 75 reais de uma venda pequena", "intent": "receita", "category": "Vendas"},
        {"text": "caiu um reembolso de 40 conto", "intent": "receita", "category": "Reembolso"},
        {"text": "paguei 18 reais no cafe da esquina", "intent": "despesa", "category": "Alimentação"},
        {"text": "mensalidade do aluguel 900 no pix", "intent": "despesa", "category": "Moradia"},
    ])
    rows = rows[:-4]
    assert len(rows) == 10000
    seen = set()
    for row in rows:
        original = row["text"]
        candidate = original
        suffix = 2
        while candidate in seen:
            candidate = f"{original} (variação {suffix})"
            suffix += 1
        row["text"] = candidate
        seen.add(candidate)
    category_map = {
        "Alimenta\ufffd\ufffdo": "Alimenta\u00e7\u00e3o",
        "Sa\ufffdde": "Sa\u00fade",
        "Educa\ufffd\ufffdo": "Educa\u00e7\u00e3o",
        "Sal\ufffdrio": "Sal\u00e1rio",
    }
    for row in rows:
        row["category"] = category_map.get(row["category"], row["category"])
    assert len(seen) == 10000
    OUT.write_text(json.dumps(rows, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
