CREATE TABLE session_participants (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    first_joined_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (session_id,player_id),
    CHECK (first_joined_at IS NULL OR (length(first_joined_at) = 20 AND first_joined_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', first_joined_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', first_joined_at, '+0 seconds') = first_joined_at))
) STRICT;

CREATE TABLE player_connection_intervals (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    participant_id INTEGER NOT NULL,
    connected_at TEXT NOT NULL,
    disconnected_at TEXT,
    last_observed_at TEXT NOT NULL,
    end_reason TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,participant_id) REFERENCES session_participants(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK (disconnected_at IS NULL OR disconnected_at >= connected_at),
    CHECK (last_observed_at >= connected_at),
    CHECK (disconnected_at IS NULL OR disconnected_at >= last_observed_at),
    CHECK (last_observed_at IS NULL OR (length(last_observed_at) = 20 AND last_observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_observed_at, '+0 seconds') = last_observed_at)),
    CHECK (connected_at IS NULL OR (length(connected_at) = 20 AND connected_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', connected_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', connected_at, '+0 seconds') = connected_at)),
    CHECK (disconnected_at IS NULL OR (length(disconnected_at) = 20 AND disconnected_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', disconnected_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', disconnected_at, '+0 seconds') = disconnected_at))
) STRICT;

CREATE TABLE farm_daily_snapshots (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    session_id INTEGER,
    game_year INTEGER NOT NULL CHECK (game_year >= 1),
    game_season INTEGER NOT NULL CHECK (game_season BETWEEN 0 AND 3),
    game_day INTEGER NOT NULL CHECK (game_day BETWEEN 1 AND 28),
    weather_key TEXT,
    daily_luck REAL,
    building_count INTEGER CHECK (building_count IS NULL OR (building_count >= 0)),
    animal_count INTEGER CHECK (animal_count IS NULL OR (animal_count >= 0)),
    planted_crop_count INTEGER CHECK (planted_crop_count IS NULL OR (planted_crop_count >= 0)),
    fruit_tree_count INTEGER CHECK (fruit_tree_count IS NULL OR (fruit_tree_count >= 0)),
    perfection_basis_points INTEGER CHECK (perfection_basis_points IS NULL OR (perfection_basis_points BETWEEN 0 AND 10000)),
    community_center_completed INTEGER CHECK (community_center_completed IS NULL OR (community_center_completed IN (0,1))),
    observed_at TEXT NOT NULL,
    save_status TEXT NOT NULL CHECK (save_status IN ('provisional','confirmed','reverted','unknown')),
    observation_revision INTEGER NOT NULL CHECK (observation_revision > 0),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_id,game_year,game_season,game_day,observation_revision),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE player_stat_snapshots (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    stat_key TEXT NOT NULL,
    metric_version INTEGER NOT NULL CHECK (metric_version > 0),
    session_id INTEGER,
    game_year INTEGER NOT NULL CHECK (game_year >= 1),
    game_season INTEGER NOT NULL CHECK (game_season BETWEEN 0 AND 3),
    game_day INTEGER NOT NULL CHECK (game_day BETWEEN 1 AND 28),
    value INTEGER NOT NULL,
    confidence TEXT NOT NULL,
    observed_at TEXT NOT NULL,
    save_status TEXT NOT NULL CHECK (save_status IN ('provisional','confirmed','reverted','unknown')),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (farm_id,session_id) REFERENCES game_sessions(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((game_year IS NULL) = (game_season IS NULL) AND (game_year IS NULL) = (game_day IS NULL)),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE UNIQUE INDEX uq_player_connection_intervals_6 ON player_connection_intervals(participant_id) WHERE disconnected_at IS NULL;

CREATE INDEX ix_player_stat_snapshots_query ON player_stat_snapshots(player_id,stat_key,observed_at);

CREATE INDEX ix_participation_player ON session_participants(player_id,session_id);

CREATE INDEX ix_intervals_participant ON player_connection_intervals(participant_id,connected_at);
