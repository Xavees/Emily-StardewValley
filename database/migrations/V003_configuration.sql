CREATE TABLE farm_settings (
    farm_id INTEGER PRIMARY KEY,
    locale TEXT,
    timezone TEXT,
    panel_enabled INTEGER CHECK (panel_enabled IS NULL OR (panel_enabled IN (0,1))),
    panel_refresh_seconds INTEGER,
    daily_report_enabled INTEGER CHECK (daily_report_enabled IS NULL OR (daily_report_enabled IN (0,1))),
    session_notifications_enabled INTEGER CHECK (session_notifications_enabled IS NULL OR (session_notifications_enabled IN (0,1))),
    achievement_notifications_enabled INTEGER CHECK (achievement_notifications_enabled IS NULL OR (achievement_notifications_enabled IN (0,1))),
    financial_tracking_enabled INTEGER CHECK (financial_tracking_enabled IS NULL OR (financial_tracking_enabled IN (0,1))),
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    CHECK (panel_refresh_seconds BETWEEN 30 AND 300),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE TABLE farm_channels (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    farm_guild_id INTEGER NOT NULL,
    discord_channel_id TEXT NOT NULL,
    purpose TEXT NOT NULL,
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,farm_guild_id) REFERENCES farm_guilds(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_guild_id,discord_channel_id,purpose),
    CHECK (purpose IN ('general','notifications','daily_reports','achievements','panel','tasks','polls','reminders','administration','commands')),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (discord_channel_id IS NULL OR (length(discord_channel_id) BETWEEN 1 AND 20 AND discord_channel_id NOT GLOB '*[^0-9]*' AND substr(discord_channel_id,1,1) <> '0' AND (length(discord_channel_id) < 20 OR discord_channel_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE farm_role_mentions (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    farm_guild_id INTEGER NOT NULL,
    discord_role_id TEXT NOT NULL,
    notification_category TEXT NOT NULL,
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,farm_guild_id) REFERENCES farm_guilds(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_guild_id,discord_role_id,notification_category),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (discord_role_id IS NULL OR (length(discord_role_id) BETWEEN 1 AND 20 AND discord_role_id NOT GLOB '*[^0-9]*' AND substr(discord_role_id,1,1) <> '0' AND (length(discord_role_id) < 20 OR discord_role_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE player_notification_preferences (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    category TEXT NOT NULL,
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    mention_enabled INTEGER NOT NULL CHECK (mention_enabled IN (0,1)),
    muted_until TEXT,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (player_id,category),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (muted_until IS NULL OR (length(muted_until) = 20 AND muted_until GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', muted_until, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', muted_until, '+0 seconds') = muted_until))
) STRICT;

CREATE TABLE player_privacy_preferences (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    category TEXT NOT NULL,
    is_shared INTEGER NOT NULL CHECK (is_shared IN (0,1)),
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (player_id,category),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE TABLE farm_panels (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    farm_channel_id INTEGER NOT NULL,
    discord_message_id TEXT,
    status TEXT NOT NULL CHECK (status IN ('pending','active','stale','missing','disabled')),
    last_content_hash TEXT,
    last_updated_at TEXT,
    created_at TEXT NOT NULL,
    disabled_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,farm_channel_id) REFERENCES farm_channels(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'disabled') = (disabled_at IS NOT NULL)),
    CHECK (status <> 'active' OR discord_message_id IS NOT NULL),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (disabled_at IS NULL OR (length(disabled_at) = 20 AND disabled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', disabled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', disabled_at, '+0 seconds') = disabled_at)),
    CHECK (last_updated_at IS NULL OR (length(last_updated_at) = 20 AND last_updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_updated_at, '+0 seconds') = last_updated_at)),
    CHECK (discord_message_id IS NULL OR (length(discord_message_id) BETWEEN 1 AND 20 AND discord_message_id NOT GLOB '*[^0-9]*' AND substr(discord_message_id,1,1) <> '0' AND (length(discord_message_id) < 20 OR discord_message_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE panel_sections (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    panel_id INTEGER NOT NULL,
    section_key TEXT NOT NULL,
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    display_order INTEGER NOT NULL CHECK (display_order >= 0),
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,panel_id) REFERENCES farm_panels(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (panel_id,section_key),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE UNIQUE INDEX uq_farm_panels_4 ON farm_panels(farm_id) WHERE status IN ('pending','active','stale','missing');

CREATE TRIGGER channel_identity_immutable BEFORE UPDATE ON farm_channels WHEN OLD.discord_channel_id<>NEW.discord_channel_id OR OLD.farm_guild_id<>NEW.farm_guild_id OR OLD.farm_id<>NEW.farm_id
BEGIN SELECT RAISE(ABORT, 'channel_identity_immutable'); END;
