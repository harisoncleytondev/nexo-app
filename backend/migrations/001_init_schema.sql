CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    is_guest BOOLEAN NOT NULL DEFAULT FALSE,
    initial_balance_cents BIGINT NOT NULL DEFAULT 0,
    monthly_income_goal_cents BIGINT NOT NULL DEFAULT 600000,
    allow_ai_feedback BOOLEAN NOT NULL DEFAULT TRUE,
    theme_mode TEXT NOT NULL DEFAULT 'light',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS notification_preferences (
    user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    default_morning_time TEXT NOT NULL DEFAULT '06:00',
    days_before_due INT NOT NULL DEFAULT 3,
    notify_on_due_date BOOLEAN NOT NULL DEFAULT TRUE,
    notify_overdue BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS categories (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    is_income BOOLEAN NOT NULL DEFAULT FALSE,
    color_value BIGINT NOT NULL DEFAULT 4285348072
);

CREATE TABLE IF NOT EXISTS credit_cards (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    limit_cents BIGINT NOT NULL,
    closing_day INT NOT NULL,
    due_day INT NOT NULL
);

CREATE TABLE IF NOT EXISTS transactions (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    category TEXT NOT NULL,
    amount_cents BIGINT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'invoicePayment')),
    payment_method TEXT NOT NULL,
    credit_card_id TEXT,
    linked_invoice_key TEXT,
    tx_date DATE NOT NULL,
    notes TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_transactions_user_date ON transactions(user_id, tx_date DESC);

CREATE TABLE IF NOT EXISTS card_installments (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    purchase_id TEXT NOT NULL,
    card_id TEXT NOT NULL REFERENCES credit_cards(id) ON DELETE CASCADE,
    description TEXT NOT NULL,
    category TEXT NOT NULL,
    installment_number INT NOT NULL,
    total_installments INT NOT NULL,
    amount_cents BIGINT NOT NULL,
    competence_date DATE NOT NULL,
    invoice_year INT NOT NULL,
    invoice_month INT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_installments_user_card ON card_installments(user_id, card_id);

CREATE TABLE IF NOT EXISTS paid_invoices (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    invoice_key TEXT NOT NULL,
    paid_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    linked_transaction_id TEXT NOT NULL,
    PRIMARY KEY (user_id, invoice_key)
);

CREATE TABLE IF NOT EXISTS bill_obligations (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    amount_cents BIGINT NOT NULL,
    due_date DATE NOT NULL,
    category TEXT NOT NULL,
    is_recurring BOOLEAN NOT NULL DEFAULT FALSE,
    recurring_day INT NOT NULL DEFAULT 10,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    status TEXT NOT NULL CHECK (status IN ('pending', 'paid', 'overdue', 'canceled')),
    paid_at TIMESTAMPTZ,
    linked_transaction_id TEXT
);
CREATE INDEX IF NOT EXISTS idx_bills_user_due ON bill_obligations(user_id, due_date);

CREATE TABLE IF NOT EXISTS agenda_events (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    event_date DATE NOT NULL,
    event_time TEXT,
    description TEXT NOT NULL DEFAULT '',
    recurrence TEXT NOT NULL DEFAULT 'Nenhuma',
    custom_schedule JSONB NOT NULL DEFAULT '[]'::jsonb
);
CREATE INDEX IF NOT EXISTS idx_agenda_user_date ON agenda_events(user_id, event_date);

CREATE TABLE IF NOT EXISTS todo_tasks (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    priority TEXT NOT NULL DEFAULT 'Média',
    due_date DATE,
    notify_time TEXT,
    is_done BOOLEAN NOT NULL DEFAULT FALSE,
    custom_schedule JSONB NOT NULL DEFAULT '[]'::jsonb
);

ALTER TABLE users ADD COLUMN IF NOT EXISTS theme_mode TEXT NOT NULL DEFAULT 'light';
ALTER TABLE agenda_events ADD COLUMN IF NOT EXISTS custom_schedule JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE todo_tasks ADD COLUMN IF NOT EXISTS custom_schedule JSONB NOT NULL DEFAULT '[]'::jsonb;

CREATE TABLE IF NOT EXISTS assistant_feedback (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    original_text TEXT NOT NULL,
    corrected_intent TEXT NOT NULL,
    corrected_category TEXT NOT NULL,
    corrected_amount_cents BIGINT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
