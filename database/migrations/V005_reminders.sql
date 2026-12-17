CREATE TABLE reminders (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    created_by_user_id INTEGER,
    title TEXT NOT NULL,
    description TEXT,
    reminder_type TEXT NOT NULL,
    visibility TEXT NOT NULL CHECK (visibility IN ('private','shared')),
    status TEXT NOT NULL CHECK (status IN ('active','paused','completed','cancelled')),
    is_recurring INTEGER NOT NULL CHECK (is_recurring IN (0,1)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    cancelled_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CHECK (visibility <> 'private' OR created_by_user_id IS NOT NULL),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (cancelled_at IS NULL OR (length(cancelled_at) = 20 AND cancelled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') = cancelled_at))
) STRICT;

CREATE TABLE reminder_triggers (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    reminder_id INTEGER NOT NULL,
    trigger_type TEXT NOT NULL,
    reference_key TEXT,
    target_at TEXT,
    target_game_year INTEGER CHECK (target_game_year IS NULL OR (target_game_year >= 1)),
    target_game_season INTEGER CHECK (target_game_season IS NULL OR (target_game_season BETWEEN 0 AND 3)),
    target_game_day INTEGER CHECK (target_game_day IS NULL OR (target_game_day BETWEEN 1 AND 28)),
    recurrence_type TEXT NOT NULL CHECK (recurrence_type IN ('none','yearly_game','seasonal_game','daily_real','weekly_real')),
    parameters_json TEXT CHECK (parameters_json IS NULL OR (json_valid(parameters_json))),
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,reminder_id) REFERENCES reminders(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (reminder_id,id),
    CHECK ((target_game_year IS NULL) = (target_game_season IS NULL) AND (target_game_year IS NULL) = (target_game_day IS NULL)),
    CHECK (target_at IS NULL OR (length(target_at) = 20 AND target_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', target_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', target_at, '+0 seconds') = target_at))
) STRICT;

CREATE TABLE reminder_offsets (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    trigger_id INTEGER NOT NULL,
    offset_value INTEGER NOT NULL CHECK (offset_value >= 0),
    offset_unit TEXT NOT NULL CHECK (offset_unit IN ('game_days','real_minutes','real_hours','real_days')),
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,trigger_id) REFERENCES reminder_triggers(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (trigger_id,offset_value,offset_unit),
    UNIQUE (trigger_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE TABLE reminder_recipients (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    reminder_id INTEGER NOT NULL,
    recipient_type TEXT NOT NULL CHECK (recipient_type IN ('player','role','channel','farm_members')),
    player_id INTEGER,
    farm_guild_id INTEGER,
    discord_role_id TEXT,
    farm_channel_id INTEGER,
    mention_enabled INTEGER NOT NULL CHECK (mention_enabled IN (0,1)),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,reminder_id) REFERENCES reminders(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (farm_id,farm_guild_id) REFERENCES farm_guilds(farm_id,id),
    FOREIGN KEY (farm_id,farm_channel_id) REFERENCES farm_channels(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((recipient_type = 'player' AND player_id IS NOT NULL AND discord_role_id IS NULL) OR (recipient_type = 'role' AND player_id IS NULL AND farm_guild_id IS NOT NULL AND discord_role_id IS NOT NULL) OR (recipient_type = 'channel' AND player_id IS NULL AND discord_role_id IS NULL AND farm_channel_id IS NOT NULL) OR (recipient_type = 'farm_members' AND player_id IS NULL AND discord_role_id IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (discord_role_id IS NULL OR (length(discord_role_id) BETWEEN 1 AND 20 AND discord_role_id NOT GLOB '*[^0-9]*' AND substr(discord_role_id,1,1) <> '0' AND (length(discord_role_id) < 20 OR discord_role_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE reminder_occurrences (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    reminder_id INTEGER NOT NULL,
    trigger_id INTEGER NOT NULL,
    offset_id INTEGER NOT NULL,
    occurrence_key TEXT NOT NULL,
    scheduled_at TEXT,
    scheduled_game_year INTEGER CHECK (scheduled_game_year IS NULL OR (scheduled_game_year >= 1)),
    scheduled_game_season INTEGER CHECK (scheduled_game_season IS NULL OR (scheduled_game_season BETWEEN 0 AND 3)),
    scheduled_game_day INTEGER CHECK (scheduled_game_day IS NULL OR (scheduled_game_day BETWEEN 1 AND 28)),
    status TEXT NOT NULL CHECK (status IN ('pending','queued','delivered','expired','cancelled','failed')),
    created_at TEXT NOT NULL,
    processed_at TEXT,
    expires_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,reminder_id) REFERENCES reminders(farm_id,id),
    FOREIGN KEY (farm_id,trigger_id) REFERENCES reminder_triggers(farm_id,id),
    FOREIGN KEY (farm_id,offset_id) REFERENCES reminder_offsets(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (reminder_id,occurrence_key),
    FOREIGN KEY (reminder_id,trigger_id) REFERENCES reminder_triggers(reminder_id,id),
    FOREIGN KEY (trigger_id,offset_id) REFERENCES reminder_offsets(trigger_id,id),
    CHECK ((scheduled_game_year IS NULL) = (scheduled_game_season IS NULL) AND (scheduled_game_year IS NULL) = (scheduled_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (scheduled_at IS NULL OR (length(scheduled_at) = 20 AND scheduled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', scheduled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', scheduled_at, '+0 seconds') = scheduled_at)),
    CHECK (expires_at IS NULL OR (length(expires_at) = 20 AND expires_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', expires_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', expires_at, '+0 seconds') = expires_at)),
    CHECK (processed_at IS NULL OR (length(processed_at) = 20 AND processed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', processed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', processed_at, '+0 seconds') = processed_at))
) STRICT;

CREATE INDEX ix_reminder_occurrences_query ON reminder_occurrences(status,scheduled_at);

CREATE INDEX ix_reminder_game_due ON reminder_occurrences(farm_id,status,scheduled_game_year,scheduled_game_season,scheduled_game_day);

CREATE TRIGGER recipient_guild_insert BEFORE INSERT ON reminder_recipients WHEN NEW.farm_channel_id IS NOT NULL AND NEW.farm_guild_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM farm_channels WHERE id=NEW.farm_channel_id AND farm_guild_id=NEW.farm_guild_id)
BEGIN SELECT RAISE(ABORT, 'recipient_guild_insert'); END;

CREATE TRIGGER recipient_guild_update BEFORE UPDATE ON reminder_recipients WHEN NEW.farm_channel_id IS NOT NULL AND NEW.farm_guild_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM farm_channels WHERE id=NEW.farm_channel_id AND farm_guild_id=NEW.farm_guild_id)
BEGIN SELECT RAISE(ABORT, 'recipient_guild_update'); END;
