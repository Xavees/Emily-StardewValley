CREATE TABLE game_sessions (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    started_at TEXT NOT NULL,
    ended_at TEXT,
    last_observed_at TEXT NOT NULL,
    start_game_year INTEGER NOT NULL CHECK (start_game_year >= 1),
    start_game_season INTEGER NOT NULL CHECK (start_game_season BETWEEN 0 AND 3),
    start_game_day INTEGER NOT NULL CHECK (start_game_day BETWEEN 1 AND 28),
    end_game_year INTEGER CHECK (end_game_year IS NULL OR (end_game_year >= 1)),
    end_game_season INTEGER CHECK (end_game_season IS NULL OR (end_game_season BETWEEN 0 AND 3)),
    end_game_day INTEGER CHECK (end_game_day IS NULL OR (end_game_day BETWEEN 1 AND 28)),
    status TEXT NOT NULL CHECK (status IN ('active','completed','interrupted')),
    end_reason TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'active') = (ended_at IS NULL)),
    CHECK (last_observed_at >= started_at),
    CHECK (ended_at IS NULL OR ended_at >= last_observed_at),
    CHECK ((start_game_year IS NULL) = (start_game_season IS NULL) AND (start_game_year IS NULL) = (start_game_day IS NULL)),
    CHECK ((end_game_year IS NULL) = (end_game_season IS NULL) AND (end_game_year IS NULL) = (end_game_day IS NULL)),
    CHECK (started_at IS NULL OR (length(started_at) = 20 AND started_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', started_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', started_at, '+0 seconds') = started_at)),
    CHECK (ended_at IS NULL OR (length(ended_at) = 20 AND ended_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', ended_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', ended_at, '+0 seconds') = ended_at)),
    CHECK (last_observed_at IS NULL OR (length(last_observed_at) = 20 AND last_observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_observed_at, '+0 seconds') = last_observed_at))
) STRICT;

CREATE TABLE farm_events (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    session_id INTEGER,
    event_type TEXT NOT NULL,
    game_year INTEGER CHECK (game_year IS NULL OR (game_year >= 1)),
    game_season INTEGER CHECK (game_season IS NULL OR (game_season BETWEEN 0 AND 3)),
    game_day INTEGER CHECK (game_day IS NULL OR (game_day BETWEEN 1 AND 28)),
    game_time INTEGER,
    observed_at TEXT NOT NULL,
    confidence TEXT NOT NULL,
    payload_json TEXT NOT NULL CHECK (json_valid(payload_json)),
    payload_version INTEGER NOT NULL CHECK (payload_version > 0),
    deduplication_key TEXT NOT NULL,
    save_status TEXT NOT NULL CHECK (save_status IN ('provisional','confirmed','reverted','unknown')),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_id,deduplication_key),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE event_participants (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    event_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    participant_role TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,event_id) REFERENCES farm_events(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (event_id,player_id,participant_role)
) STRICT;

CREATE UNIQUE INDEX uq_game_sessions_5 ON game_sessions(farm_id) WHERE status = 'active';

CREATE INDEX ix_farm_events_query ON farm_events(farm_id,event_type,observed_at);

CREATE INDEX ix_session_farm_time ON game_sessions(farm_id,started_at);

CREATE INDEX ix_event_player ON event_participants(player_id,event_id);
