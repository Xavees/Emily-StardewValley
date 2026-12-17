CREATE TABLE polls (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    created_by_user_id INTEGER NOT NULL,
    farm_channel_id INTEGER NOT NULL,
    discord_message_id TEXT,
    title TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL CHECK (status IN ('draft','active','completed','cancelled')),
    is_anonymous INTEGER NOT NULL CHECK (is_anonymous IN (0,1)),
    allow_vote_change INTEGER NOT NULL CHECK (allow_vote_change IN (0,1)),
    show_partial_results INTEGER NOT NULL CHECK (show_partial_results IN (0,1)),
    eligibility_mode TEXT NOT NULL CHECK (eligibility_mode IN ('general','restricted')),
    deadline_type TEXT NOT NULL CHECK (deadline_type IN ('real','game','none')),
    deadline_at TEXT,
    deadline_game_year INTEGER CHECK (deadline_game_year IS NULL OR (deadline_game_year >= 1)),
    deadline_game_season INTEGER CHECK (deadline_game_season IS NULL OR (deadline_game_season BETWEEN 0 AND 3)),
    deadline_game_day INTEGER CHECK (deadline_game_day IS NULL OR (deadline_game_day BETWEEN 1 AND 28)),
    created_at TEXT NOT NULL,
    closed_at TEXT,
    closed_by_user_id INTEGER,
    close_reason TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    FOREIGN KEY (farm_id,farm_channel_id) REFERENCES farm_channels(farm_id,id),
    FOREIGN KEY (closed_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK ((status IN ('completed','cancelled')) = (closed_at IS NOT NULL)),
    CHECK ((deadline_type = 'real' AND deadline_at IS NOT NULL AND deadline_game_year IS NULL) OR (deadline_type = 'game' AND deadline_at IS NULL AND deadline_game_year IS NOT NULL) OR (deadline_type = 'none' AND deadline_at IS NULL AND deadline_game_year IS NULL)),
    CHECK ((deadline_game_year IS NULL) = (deadline_game_season IS NULL) AND (deadline_game_year IS NULL) = (deadline_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (deadline_at IS NULL OR (length(deadline_at) = 20 AND deadline_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') = deadline_at)),
    CHECK (closed_at IS NULL OR (length(closed_at) = 20 AND closed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', closed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', closed_at, '+0 seconds') = closed_at)),
    CHECK (discord_message_id IS NULL OR (length(discord_message_id) BETWEEN 1 AND 20 AND discord_message_id NOT GLOB '*[^0-9]*' AND substr(discord_message_id,1,1) <> '0' AND (length(discord_message_id) < 20 OR discord_message_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE poll_options (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    poll_id INTEGER NOT NULL,
    label TEXT NOT NULL,
    description TEXT,
    display_order INTEGER NOT NULL CHECK (display_order >= 0),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,poll_id) REFERENCES polls(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (poll_id,display_order),
    UNIQUE (poll_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE TABLE poll_votes (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    poll_id INTEGER NOT NULL,
    option_id INTEGER NOT NULL,
    discord_user_id INTEGER NOT NULL,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,poll_id) REFERENCES polls(farm_id,id),
    FOREIGN KEY (farm_id,option_id) REFERENCES poll_options(farm_id,id),
    FOREIGN KEY (discord_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    UNIQUE (poll_id,discord_user_id),
    FOREIGN KEY (poll_id,option_id) REFERENCES poll_options(poll_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE TABLE poll_eligible_voters (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    poll_id INTEGER NOT NULL,
    discord_user_id INTEGER NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,poll_id) REFERENCES polls(farm_id,id),
    FOREIGN KEY (discord_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    UNIQUE (poll_id,discord_user_id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE INDEX ix_poll_votes_query ON poll_votes(poll_id,option_id);

CREATE TRIGGER poll_insert_draft BEFORE INSERT ON polls WHEN NEW.status <> 'draft'
BEGIN SELECT RAISE(ABORT, 'poll_insert_draft'); END;

CREATE TRIGGER poll_open_options BEFORE UPDATE ON polls WHEN NEW.status='active' AND OLD.status='draft' AND (SELECT count(*) FROM poll_options WHERE poll_id=OLD.id) NOT BETWEEN 2 AND 10
BEGIN SELECT RAISE(ABORT, 'poll_open_options'); END;

CREATE TRIGGER poll_terminal_state BEFORE UPDATE ON polls WHEN OLD.status IN ('completed','cancelled') AND NEW.status<>OLD.status OR OLD.status='active' AND NEW.status='draft'
BEGIN SELECT RAISE(ABORT, 'poll_terminal_state'); END;

CREATE TRIGGER poll_options_insert BEFORE INSERT ON poll_options WHEN (SELECT status FROM polls WHERE id=NEW.poll_id)<>'draft'
BEGIN SELECT RAISE(ABORT, 'poll_options_insert'); END;

CREATE TRIGGER poll_options_update BEFORE UPDATE ON poll_options WHEN (SELECT status FROM polls WHERE id=NEW.poll_id)<>'draft' OR (SELECT status FROM polls WHERE id=OLD.poll_id)<>'draft'
BEGIN SELECT RAISE(ABORT, 'poll_options_update'); END;

CREATE TRIGGER poll_options_delete BEFORE DELETE ON poll_options WHEN (SELECT status FROM polls WHERE id=OLD.poll_id)<>'draft'
BEGIN SELECT RAISE(ABORT, 'poll_options_delete'); END;

CREATE TRIGGER poll_vote_insert BEFORE INSERT ON poll_votes WHEN NOT EXISTS (SELECT 1 FROM polls p WHERE p.id=NEW.poll_id AND p.status='active' AND (p.eligibility_mode='general' OR EXISTS (SELECT 1 FROM poll_eligible_voters v WHERE v.poll_id=p.id AND v.discord_user_id=NEW.discord_user_id)))
BEGIN SELECT RAISE(ABORT, 'poll_vote_insert'); END;

CREATE TRIGGER poll_vote_update BEFORE UPDATE ON poll_votes WHEN NOT EXISTS (SELECT 1 FROM polls p WHERE p.id=NEW.poll_id AND p.status='active' AND (p.eligibility_mode='general' OR EXISTS (SELECT 1 FROM poll_eligible_voters v WHERE v.poll_id=p.id AND v.discord_user_id=NEW.discord_user_id))) OR NEW.poll_id<>OLD.poll_id OR NEW.discord_user_id<>OLD.discord_user_id OR (NEW.option_id<>OLD.option_id AND NOT EXISTS (SELECT 1 FROM polls WHERE id=OLD.poll_id AND allow_vote_change=1))
BEGIN SELECT RAISE(ABORT, 'poll_vote_update'); END;
