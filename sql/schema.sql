-- ThinkCNAP database schema (PostgreSQL). The database container runs it once, on an empty volume,
-- and then loads sql/seed-data.

-- Catalog: domain -> control -> measure. A control belongs to one layer of the 4C model;
-- its code repeats across layers.
CREATE TABLE security_domains (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

CREATE TABLE security_controls (
    id SERIAL PRIMARY KEY,
    domain_id INTEGER NOT NULL REFERENCES security_domains(id) ON DELETE CASCADE,
    code TEXT NOT NULL,
    layer TEXT NOT NULL DEFAULT 'cloud' CHECK (layer IN ('cloud', 'cluster', 'container', 'code')),
    text TEXT NOT NULL,
    UNIQUE (code, layer)
);

CREATE TABLE action_items (
    id SERIAL PRIMARY KEY,
    control_id INTEGER NOT NULL REFERENCES security_controls(id) ON DELETE CASCADE,
    measure_id TEXT NOT NULL UNIQUE,
    measure TEXT NOT NULL,
    comment TEXT
);

CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    password_hash TEXT,
    name TEXT,
    google_id TEXT,
    is_admin BOOLEAN NOT NULL DEFAULT FALSE,
    email_verified BOOLEAN NOT NULL DEFAULT TRUE,
    email_verified_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Default scores (is_default = 1, user_id NULL) and user scores (is_default = 0).
-- Levels: 0-3, -1 = not assessed, -2 = not applicable
CREATE TABLE scoring (
    id SERIAL PRIMARY KEY,
    measure_id TEXT NOT NULL REFERENCES action_items(measure_id) ON DELETE CASCADE ON UPDATE CASCADE,
    user_id TEXT,
    impact TEXT NOT NULL,
    effort TEXT NOT NULL,
    before_score INTEGER NOT NULL,
    maturity_score INTEGER NOT NULL,
    goal_score INTEGER NOT NULL,
    is_default INTEGER NOT NULL DEFAULT 0,
    UNIQUE (measure_id, user_id, is_default)
);

CREATE TABLE email_verification_tokens (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token TEXT NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE password_reset_tokens (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token TEXT NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Opaque API tokens: used by the attack-simulation job and /api/integrations/*
CREATE TABLE attack_simulation_tokens (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token TEXT NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    last_used_at TIMESTAMPTZ,
    revoked_at TIMESTAMPTZ
);

CREATE TABLE attack_simulation_reports (
    id SERIAL PRIMARY KEY,
    token_id INTEGER NOT NULL UNIQUE REFERENCES attack_simulation_tokens(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    report_json TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_security_controls_domain_id ON security_controls(domain_id);
CREATE INDEX idx_action_items_control_id ON action_items(control_id);
CREATE INDEX idx_scoring_user_id ON scoring(user_id);
CREATE INDEX idx_scoring_is_default ON scoring(is_default);
CREATE INDEX idx_email_verification_tokens_user_id ON email_verification_tokens(user_id);
CREATE INDEX idx_password_reset_tokens_user_id ON password_reset_tokens(user_id);
CREATE INDEX idx_password_reset_tokens_expires_at ON password_reset_tokens(expires_at);
CREATE INDEX idx_attack_simulation_tokens_user_id ON attack_simulation_tokens(user_id);
CREATE INDEX idx_attack_simulation_reports_user_id ON attack_simulation_reports(user_id);
