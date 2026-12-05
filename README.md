# Nexo

Aplicativo multiplataforma (**Windows** e **Android**) de gestão financeira pessoal, controle de cartões de crédito, contas recorrentes, agenda, tarefas e assistente em linguagem natural.

---

## Visão Geral da Arquitetura

O projeto segue uma arquitetura cliente-servidor desacoplada, com cliente **Flutter** comunicando-se via **REST/JSON** com uma API em **Go (Gin)** persistida em **PostgreSQL 16**. Recursos nativos de sistema operacional (notificações e seletor de arquivos) são integrados diretamente via `MethodChannel`, sem dependências pesadas de terceiros.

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
```

### Estrutura do Repositório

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
├── ml/                           # Artefatos/experimentos de ML
├── docker-compose.yml            # Orquestração PostgreSQL 16 + Backend Go
└── Makefile                      # Atalhos para Docker e execução local
```

---

## Principais Funcionalidades

- **Dashboard Financeiro:** saldo consolidado, saldo previsto pós-obrigações, receitas/despesas do mês, gráfico por categoria e ajuste de saldo inicial.
- **Movimentações e Categorias:** lançamentos de receitas, despesas e pagamentos de fatura; gerenciamento completo de categorias personalizadas (tipo, cor e exclusão).
- **Contas e Obrigações:** contas fixas/recorrentes ou avulsas com marcação de pagamento e reversão (*unpay*) por competência.
- **Cartões de Crédito:** múltiplos cartões com dia de fechamento/vencimento, compras parceladas e pagamento de fatura sem dupla contagem no saldo.
- **Agenda & Tarefas:**
  - Repetição padrão ou **Personalizada** (múltiplos pares de data e hora no mesmo item).
  - Editor **Markdown** com pré-visualização em tempo real e visualização completa ao clicar no item.
- **Assistente Financeiro:** interpretação de comandos em linguagem natural via motor NLP embutido no backend Go.
- **Relatórios e Exportação:** exportação em **CSV**, **Excel (.xlsx)** e **PDF** abrindo o seletor nativo de destino tanto no **Windows** quanto no **Android**.
- **Notificações Nativas (0% polling ocioso):**
  - Windows via bandeja Win32 (`Shell_NotifyIconW`) e agendamento single-shot.
  - Android via `AlarmManager` (`NotificationReceiver`).
  - Regras configuráveis para antecedência de vencimentos, aviso no dia do vencimento, contas atrasadas e horário padrão.
- **Preferências Persistidas:** tema (`light`, `dark`, `system`), metas e preferências de notificação salvos no PostgreSQL, além de botão de sincronização (**Refresh**) que renova o token JWT e recarrega o estado.

---

## Segurança e Autenticação

- **Senhas:** armazenadas com hash **bcrypt** (`golang.org/x/crypto/bcrypt`), com salt automático por usuário.
- **Sessão:** tokens **JWT (`HS256`)** via `github.com/golang-jwt/jwt/v5` com validade de 30 dias e endpoint protegido `POST /api/v1/auth/refresh`.
- **Limite de contas:** controlado por `MAX_REGISTERED_USERS` (padrão `5`).
- **Isolamento:** todas as rotas protegidas validam o `user_id` extraído da claim `sub` do JWT.

> **Nota para produção:** antes de expor a API fora da rede local, defina um `JWT_SECRET` forte via variável de ambiente, utilize **HTTPS/TLS** (proxy reverso), habilite SSL no PostgreSQL e restrinja o `Access-Control-Allow-Origin` no middleware de CORS.

---

## Como Rodar o Projeto

### Pré-requisitos

- **Docker** e **Docker Compose** (recomendado para subir banco + API)
- **Flutter SDK** `>= 3.5.0`
- **Go** `1.25+` (opcional, apenas se quiser rodar o backend fora do Docker)

### 1. Subir Backend e PostgreSQL (Docker)

Na raiz do repositório:

```bash
docker compose up -d --build
```

Ou usando o `Makefile`:

```bash
make up-build
```

Isso iniciará:
- `nexo_postgres` (`postgres:16-alpine`) na porta `5432`
- `nexo_backend` (API Go) na porta `8080`, executando automaticamente `backend/migrations/001_init_schema.sql` na inicialização.

Verifique se a API está saudável:

```bash
curl http://localhost:8080/health
```

### Variáveis de Ambiente do Backend

| Variável | Padrão (`docker-compose.yml` / `config.go`) | Descrição |
| :--- | :--- | :--- |
| `PORT` | `8080` | Porta HTTP da API Go |
| `DATABASE_URL` | `postgres://nexo:nexo_dev_password@postgres:5432/nexo_db?sslmode=disable` | String de conexão PostgreSQL |
| `JWT_SECRET` | `nexo-local-dev-secret` | Chave secreta usada para assinar JWTs (`HS256`) |
| `MAX_REGISTERED_USERS` | `5` | Limite máximo de contas cadastradas (exceto visitante) |

---

### 2. Rodar o Aplicativo Flutter

Entre na pasta `app/` e baixe as dependências:

```bash
cd app
flutter pub get
```

#### Windows (Desktop)

```bash
flutter run -d windows
```

Para gerar o executável de produção:

```bash
flutter build windows
```

#### Android

> No emulador Android, o `ApiClient` aponta automaticamente para `http://10.0.2.2:8080/api/v1` para acessar o backend rodando no host.

```bash
flutter run -d android
```

Para gerar o APK de debug:

```bash
flutter build apk --debug
```

---

## Testes e Verificação

### Backend (Go)

```bash
cd backend
go test ./...
```

### Frontend (Flutter)

```bash
cd app
flutter analyze
flutter test
```
