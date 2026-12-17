CREATE TABLE financial_accounts (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER,
    account_type TEXT NOT NULL CHECK (account_type IN ('shared','individual')),
    created_at TEXT NOT NULL,
    closed_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((account_type = 'shared') = (player_id IS NULL)),
    CHECK (closed_at IS NULL OR closed_at >= created_at),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (closed_at IS NULL OR (length(closed_at) = 20 AND closed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', closed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', closed_at, '+0 seconds') = closed_at))
) STRICT;

CREATE TABLE economy_mode_history (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    session_id INTEGER,
    previous_mode TEXT CHECK (previous_mode IS NULL OR (previous_mode IN ('shared','individual','unknown'))),
    new_mode TEXT NOT NULL CHECK (new_mode IN ('shared','individual','unknown')),
    game_year INTEGER CHECK (game_year IS NULL OR (game_year >= 1)),
    game_season INTEGER CHECK (game_season IS NULL OR (game_season BETWEEN 0 AND 3)),
    game_day INTEGER CHECK (game_day IS NULL OR (game_day BETWEEN 1 AND 28)),
    observed_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE financial_snapshots (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    account_id INTEGER NOT NULL,
    session_id INTEGER,
    game_year INTEGER NOT NULL CHECK (game_year >= 1),
    game_season INTEGER NOT NULL CHECK (game_season BETWEEN 0 AND 3),
    game_day INTEGER NOT NULL CHECK (game_day BETWEEN 1 AND 28),
    game_time INTEGER,
    balance INTEGER NOT NULL,
    capture_type TEXT NOT NULL CHECK (capture_type IN ('day_start','day_end','periodic','session_start','session_end','manual','daily_min','daily_max')),
    observed_at TEXT NOT NULL,
    save_status TEXT NOT NULL CHECK (save_status IN ('provisional','confirmed','reverted','unknown')),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,account_id) REFERENCES financial_accounts(farm_id,id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK (balance >= 0),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE financial_metric_snapshots (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    account_id INTEGER,
    metric_key TEXT NOT NULL,
    metric_version INTEGER NOT NULL CHECK (metric_version > 0),
    session_id INTEGER,
    game_year INTEGER NOT NULL CHECK (game_year >= 1),
    game_season INTEGER NOT NULL CHECK (game_season BETWEEN 0 AND 3),
    game_day INTEGER NOT NULL CHECK (game_day BETWEEN 1 AND 28),
    value INTEGER NOT NULL,
    observed_at TEXT NOT NULL,
    save_status TEXT NOT NULL CHECK (save_status IN ('provisional','confirmed','reverted','unknown')),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,account_id) REFERENCES financial_accounts(farm_id,id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE goals (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER,
    created_by_user_id INTEGER,
    title TEXT NOT NULL,
    description TEXT,
    goal_type TEXT NOT NULL,
    target_value INTEGER NOT NULL CHECK (target_value > 0),
    status TEXT NOT NULL CHECK (status IN ('active','completed','cancelled','expired')),
    is_system_generated INTEGER NOT NULL CHECK (is_system_generated IN (0,1)),
    deadline_at TEXT,
    deadline_game_year INTEGER CHECK (deadline_game_year IS NULL OR (deadline_game_year >= 1)),
    deadline_game_season INTEGER CHECK (deadline_game_season IS NULL OR (deadline_game_season BETWEEN 0 AND 3)),
    deadline_game_day INTEGER CHECK (deadline_game_day IS NULL OR (deadline_game_day BETWEEN 1 AND 28)),
    created_at TEXT NOT NULL,
    completed_at TEXT,
    cancelled_at TEXT,
    source_type TEXT,
    source_key TEXT,
    financial_account_id INTEGER,
    comparison_operator TEXT CHECK (comparison_operator IS NULL OR (comparison_operator IN ('ge','gt','eq','le','lt'))),
    parameters_json TEXT CHECK (parameters_json IS NULL OR (json_valid(parameters_json))),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    FOREIGN KEY (farm_id,financial_account_id) REFERENCES financial_accounts(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'completed') = (completed_at IS NOT NULL)),
    CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CHECK (goal_type <> 'perfection' OR target_value <= 10000),
    CHECK ((deadline_game_year IS NULL) = (deadline_game_season IS NULL) AND (deadline_game_year IS NULL) = (deadline_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (completed_at IS NULL OR (length(completed_at) = 20 AND completed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') = completed_at)),
    CHECK (cancelled_at IS NULL OR (length(cancelled_at) = 20 AND cancelled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') = cancelled_at)),
    CHECK (deadline_at IS NULL OR (length(deadline_at) = 20 AND deadline_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') = deadline_at))
) STRICT;

CREATE TABLE goal_progress_history (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    goal_id INTEGER NOT NULL,
    observed_value INTEGER NOT NULL,
    source_type TEXT NOT NULL,
    updated_by_user_id INTEGER,
    game_year INTEGER CHECK (game_year IS NULL OR (game_year >= 1)),
    game_season INTEGER CHECK (game_season IS NULL OR (game_season BETWEEN 0 AND 3)),
    game_day INTEGER CHECK (game_day IS NULL OR (game_day BETWEEN 1 AND 28)),
    observed_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,goal_id) REFERENCES goals(farm_id,id),
    FOREIGN KEY (updated_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE UNIQUE INDEX uq_financial_accounts_7 ON financial_accounts(farm_id) WHERE account_type = 'shared' AND closed_at IS NULL;

CREATE UNIQUE INDEX uq_financial_accounts_8 ON financial_accounts(player_id) WHERE account_type = 'individual' AND closed_at IS NULL;

CREATE INDEX ix_financial_snapshots_query ON financial_snapshots(account_id,observed_at);

CREATE INDEX ix_financial_retention ON financial_snapshots(capture_type,observed_at);
