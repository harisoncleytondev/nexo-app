# Nexo

Aplicativo para Windows e Android de gestão financeira pessoal, cartões de crédito, contas recorrentes, agenda, tarefas e assistente em linguagem natural.

## Visão geral da arquitetura

O cliente em Flutter conversa via REST/JSON com uma API em Go (Gin) conectada ao PostgreSQL 16. Notificações e seletores de arquivo usam `MethodChannel` direto para as APIs nativas de cada sistema operacional, sem plugins de terceiros.

```mermaid
flowchart LR
    subgraph Client["Cliente Flutter (Windows & Android)"]
        UI["Telas & Estado (NexoStore)"]
        API["ApiClient (HTTP + Bearer JWT)"]
        MC1["MethodChannel: nexo/notifications"]
        MC2["MethodChannel: nexo/files"]
    end

    subgraph Native["Camada Nativa"]
        WIN["Windows C++ (Shell_NotifyIconW / GetSaveFileNameW)"]
        AND["Android Kotlin (AlarmManager / ACTION_CREATE_DOCUMENT)"]
    end

    subgraph Server["Backend Go (Gin + pgxpool)"]
        MW["Middleware AuthRequired (JWT HS256)"]
        MOD["Módulos: auth, transactions, bills, cards, agenda, assistant"]
    end

    DB[("PostgreSQL 16")]

    UI --> API
    UI --> MC1 --> WIN
    UI --> MC2 --> WIN
    MC1 --> AND
    MC2 --> AND
    API -- "REST /api/v1" --> MW --> MOD --> DB
    ML["Pipeline ML (Python / scikit-learn)"] -. "export_weights.py -> weights.json" .-> MOD
```

### Estrutura do repositório

```text
Nexo/
├── app/                          # Aplicativo Flutter (Windows & Android)
│   ├── lib/
│   │   ├── main.dart             # Ponto de entrada e inicialização de tema/notificações
│   │   ├── screens/              # Telas (Dashboard, Movimentações, Contas, Cartões, Agenda, Relatórios, Assistente, Ajustes)
│   │   ├── services/             # ApiClient, NotificationService, ReportExportService
│   │   ├── state/                # NexoStore (ChangeNotifier central + sincronização REST)
│   │   ├── theme/                # Paleta e temas Claro/Escuro
│   │   ├── utils/                # Formatadores de moeda e data
│   │   └── widgets/              # Markdown editor/viewer e componentes reutilizáveis
│   ├── windows/runner/           # Runner Win32 C++ (notificações na bandeja e Salvar Como)
│   └── android/app/src/main/     # Runner Kotlin (AlarmManager e Storage Access Framework)
├── backend/                      # API REST em Go 1.25
│   ├── cmd/api/main.go           # Bootstrap do servidor, CORS, rotas e injeção de dependências
│   ├── internal/
│   │   ├── config/               # Leitura de variáveis de ambiente
│   │   ├── infra/database/       # Pool pgx e executor automático de migrations
│   │   ├── middleware/           # Geração e validação JWT (HS256)
│   │   └── modules/
│   │       ├── auth/             # Registro, login, visitante, refresh, bootstrap, perfil e preferências
│   │       ├── transactions/     # Transações e categorias personalizadas
│   │       ├── bills/            # Contas recorrentes e quitação/estorno mensal
│   │       ├── cards/            # Cartões de crédito, parcelas e fechamento/pagamento de faturas
│   │       ├── agenda/           # Compromissos e tarefas (com repetição personalizada)
│   │       └── assistant/        # Motor NLP local em Go + registro de feedback
│   └── migrations/
│       └── 001_init_schema.sql   # Schema inicial e alterações idempotentes
├── ml/                           # Pipeline de ML/NLP em Python (treino, avaliação e exportação)
│   ├── app/                      # Serviço FastAPI e modelos (classifier.py, extractor.py, description_model.py)
│   ├── data/                     # Datasets de treino e casos de regressão (dataset.json, regression_cases.json)
│   ├── tools/                    # Scripts de dataset, avaliação (evaluate_model.py) e exportação (export_weights.py)
│   ├── Dockerfile                # Container opcional do serviço FastAPI em Python
│   └── requirements.txt          # Dependências Python (FastAPI, scikit-learn, joblib)
├── docker-compose.yml            # Orquestração PostgreSQL 16 + Backend Go
└── Makefile                      # Atalhos para Docker e execução local
```

## Funcionalidades

- Dashboard com saldo consolidado, saldo previsto após obrigações, receitas e despesas do mês, gráfico por categoria e ajuste de saldo inicial.
- Lançamentos de receitas, despesas e pagamentos de fatura, além de categorias personalizadas com escolha de tipo, cor e exclusão.
- Contas fixas/recorrentes ou avulsas com marcação de pagamento e reversão (*unpay*) por competência.
- Cartões de crédito com dia de fechamento e vencimento, compras parceladas e pagamento de fatura sem dupla contagem no saldo.
- Agenda e tarefas com repetição padrão ou personalizada (vários pares de data e hora no mesmo item), editor Markdown com pré-visualização ao vivo e leitura completa ao clicar no item.
- Assistente financeiro que interpreta comandos em linguagem natural usando modelos TF-IDF e Regressão Logística treinados em Python (`ml/`) e executados em Go (`weights.json`).
- Exportação de relatórios em CSV, Excel (.xlsx) e PDF usando o seletor nativo de destino tanto no Windows quanto no Android.
- Notificações nativas sem polling ocioso: Win32 (`Shell_NotifyIconW`) com timer *single-shot* no Windows e `AlarmManager` (`NotificationReceiver`) no Android, com regras de antecedência, dia do vencimento, contas atrasadas e horário padrão.
- Preferências de tema (`light`, `dark`, `system`), metas e notificações salvas no PostgreSQL, com botão de atualização que renova o token JWT e recarrega os dados do servidor.

## Pipeline de machine learning e NLP (`ml/`)

O diretório `ml/` treina, avalia e exporta os modelos de linguagem natural do assistente. Como os pesos vão para um arquivo JSON embutido no binário Go, a API responde localmente sem precisar manter um servidor Python rodando em produção.

### Como a predição funciona

Quando o usuário envia uma frase (como `"gastei 45 reais no uber hoje"`), o `nlp.go` lê os pesos de `weights.json` e passa o texto por cinco etapas:

1. Regra rápida de tarefa (*override*): antes de rodar o modelo estatístico, o código procura expressões explícitas de lembrete ou obrigação (`lembrar`, `não esquecer`, `preciso fazer`, `tenho que fazer`, `devo fazer`). Se encontrar, classifica como `tarefa` com confiança `0.98`.
2. Vetorização híbrida: o texto vai para minúsculas, perde os acentos e vira dois vetores TF-IDF concatenados (`FeatureUnion`). O primeiro usa *word n-grams* `(1, 2)` para pegar palavras e pares como `"gastei"` ou `"no uber"`; o segundo usa *char n-grams* `char_wb (3, 5)` dentro dos limites de palavra, o que ajuda em abreviações (`"hj"`, `"vc"`) e erros de digitação.
3. Classificação de intenção (`intent_model`): uma Regressão Logística (`coef · x + intercept`) seguida de Softmax calcula a probabilidade de cada intenção (`despesa`, `receita`, `agenda`, `tarefa`, etc.). A maior pontuação define `intent` e `confidence`.
4. Classificação condicional de categoria (`category_models`): a categoria depende da intenção escolhida para que termos de agenda não disputem espaço com categorias financeiras. Se `intent` for `agenda`, a categoria vira `"Compromisso"`; se for `tarefa`, vira `"Tarefa"`. Para `despesa` e `receita`, o motor checa primeiro *hints* léxicos de mensagens curtas (por exemplo, `"notebook"` cai em `Tecnologia`, `"ração"` em `Pets` e `"iptu"` em `Impostos e Taxas`). Se nenhum *hint* bater, entra o modelo de Regressão Logística específico daquela intenção, treinado com `class_weight="balanced"`.
5. Extração de entidades: em paralelo, expressões regulares capturam o valor (`R$ 1.250,50`, `50 reais`, `2 mil`, `30 conto`), a data e o horário (`hoje`/`hj`, `amanhã`, `ontem`, `dia 15`, `dd/mm`, `14h30`, `às 18`, `09:00`) e a forma de pagamento (`Pix`, `Débito`, `Crédito`, `Dinheiro`). O campo `description` mantém a mensagem original do usuário.

### Treino, avaliação e exportação

1. `ml/app/classifier.py` lê `ml/data/dataset.json` e treina o `intent_model` e um `category_models[intent]` para cada intenção financeira.
2. `ml/tools/evaluate_model.py` faz uma divisão *train/test split* (`80/20`) e bloqueia o fluxo se `intent_accuracy` ficar abaixo de `0.80`.
3. `ml/tools/export_weights.py` serializa vocabulários, vetores IDF, coeficientes e interceptos para `backend/internal/modules/assistant/weights.json`, arquivo embutido no backend Go via `//go:embed`.

```bash
cd ml
pip install -r requirements.txt

# Avaliar acurácia do classificador de intenções
python tools/evaluate_model.py

# Retreinar e exportar os pesos atualizados para o backend Go
python tools/export_weights.py

# (Opcional) Subir o serviço FastAPI de prototipagem em Python
uvicorn app.main:app --reload --port 8001
```

## Segurança e autenticação

- As senhas usam hash bcrypt (`golang.org/x/crypto/bcrypt`) com salt automático por usuário.
- A sessão usa JWT (`HS256`) via `github.com/golang-jwt/jwt/v5`, com validade de 30 dias e renovação em `POST /api/v1/auth/refresh`.
- O limite de contas cadastradas é controlado por `MAX_REGISTERED_USERS` (padrão `5`).
- Todas as rotas protegidas leem o `user_id` diretamente da claim `sub` do JWT.

Para rodar fora da rede local, defina um `JWT_SECRET` forte por variável de ambiente, coloque a API atrás de HTTPS/TLS, ative SSL no PostgreSQL e restrinja o `Access-Control-Allow-Origin` no middleware de CORS.

## Como rodar o projeto

### Pré-requisitos

- Docker e Docker Compose (para subir banco e API)
- Flutter SDK `>= 3.5.0`
- Go `1.25+` (opcional, se quiser rodar a API fora do Docker)

### 1. Subir backend e PostgreSQL

Na raiz do repositório:

```bash
docker compose up -d --build
```

Ou via `Makefile`:

```bash
make up-build
```

Esse comando sobe o `nexo_postgres` (`postgres:16-alpine`) na porta `5432` e o `nexo_backend` na porta `8080`, aplicando `backend/migrations/001_init_schema.sql` na inicialização. Para confirmar que a API subiu:

```bash
curl http://localhost:8080/health
```

### Variáveis de ambiente do backend

| Variável | Padrão (`docker-compose.yml` / `config.go`) | Descrição |
| :--- | :--- | :--- |
| `PORT` | `8080` | Porta HTTP da API Go |
| `DATABASE_URL` | `postgres://nexo:nexo_dev_password@postgres:5432/nexo_db?sslmode=disable` | String de conexão PostgreSQL |
| `JWT_SECRET` | `nexo-local-dev-secret` | Chave secreta usada para assinar JWTs (`HS256`) |
| `MAX_REGISTERED_USERS` | `5` | Limite máximo de contas cadastradas (exceto visitante) |

### 2. Rodar o aplicativo Flutter

Entre em `app/` e instale as dependências:

```bash
cd app
flutter pub get
```

#### Windows

```bash
flutter run -d windows
```

Para gerar o executável:

```bash
flutter build windows
```

#### Android

No emulador Android, o `ApiClient` usa `http://10.0.2.2:8080/api/v1` para alcançar o backend rodando no host.

```bash
flutter run -d android
```

Para gerar o APK de debug:

```bash
flutter build apk --debug
```

## Testes e verificação

```bash
# Backend Go
cd backend
go test ./...

# Frontend Flutter
cd app
flutter analyze
flutter test
```
