PRAGMA foreign_keys = ON;
BEGIN;
CREATE TABLE farms (
    id INTEGER PRIMARY KEY,
    game_save_id TEXT NOT NULL,
    name TEXT NOT NULL,
    economy_mode TEXT NOT NULL CHECK (economy_mode IN ('shared','individual','unknown')),
    first_seen_at TEXT NOT NULL,
    last_seen_at TEXT NOT NULL,
    archived_at TEXT,
    UNIQUE (game_save_id),
    CHECK (first_seen_at IS NULL OR (length(first_seen_at) = 20 AND first_seen_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', first_seen_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', first_seen_at, '+0 seconds') = first_seen_at)),
    CHECK (last_seen_at IS NULL OR (length(last_seen_at) = 20 AND last_seen_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_seen_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_seen_at, '+0 seconds') = last_seen_at)),
    CHECK (archived_at IS NULL OR (length(archived_at) = 20 AND archived_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', archived_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', archived_at, '+0 seconds') = archived_at))
) STRICT;

CREATE TABLE discord_users (
    id INTEGER PRIMARY KEY,
    discord_user_id TEXT NOT NULL,
    display_name TEXT,
    first_seen_at TEXT NOT NULL,
    last_seen_at TEXT NOT NULL,
    UNIQUE (discord_user_id),
    CHECK (first_seen_at IS NULL OR (length(first_seen_at) = 20 AND first_seen_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', first_seen_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', first_seen_at, '+0 seconds') = first_seen_at)),
    CHECK (last_seen_at IS NULL OR (length(last_seen_at) = 20 AND last_seen_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_seen_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_seen_at, '+0 seconds') = last_seen_at)),
    CHECK (discord_user_id IS NULL OR (length(discord_user_id) BETWEEN 1 AND 20 AND discord_user_id NOT GLOB '*[^0-9]*' AND substr(discord_user_id,1,1) <> '0' AND (length(discord_user_id) < 20 OR discord_user_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE discord_guilds (
    id INTEGER PRIMARY KEY,
    discord_guild_id TEXT NOT NULL,
    name TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    UNIQUE (discord_guild_id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (discord_guild_id IS NULL OR (length(discord_guild_id) BETWEEN 1 AND 20 AND discord_guild_id NOT GLOB '*[^0-9]*' AND substr(discord_guild_id,1,1) <> '0' AND (length(discord_guild_id) < 20 OR discord_guild_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE players (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    game_player_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    is_host INTEGER NOT NULL CHECK (is_host IN (0,1)),
    first_seen_at TEXT NOT NULL,
    last_seen_at TEXT NOT NULL,
    archived_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_id,game_player_id),
    CHECK (first_seen_at IS NULL OR (length(first_seen_at) = 20 AND first_seen_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', first_seen_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', first_seen_at, '+0 seconds') = first_seen_at)),
    CHECK (last_seen_at IS NULL OR (length(last_seen_at) = 20 AND last_seen_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_seen_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_seen_at, '+0 seconds') = last_seen_at)),
    CHECK (archived_at IS NULL OR (length(archived_at) = 20 AND archived_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', archived_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', archived_at, '+0 seconds') = archived_at))
) STRICT;

CREATE TABLE farm_guilds (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    guild_id INTEGER NOT NULL,
    is_enabled INTEGER NOT NULL CHECK (is_enabled IN (0,1)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (guild_id) REFERENCES discord_guilds(id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_id,guild_id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE TABLE player_links (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    discord_user_id INTEGER NOT NULL,
    linked_by_user_id INTEGER,
    link_method TEXT NOT NULL CHECK (link_method IN ('host_assisted','moderator_assisted','manual_config','migration')),
    linked_at TEXT NOT NULL,
    unlinked_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (discord_user_id) REFERENCES discord_users(id),
    FOREIGN KEY (linked_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (unlinked_at IS NULL OR unlinked_at >= linked_at),
    CHECK (linked_at IS NULL OR (length(linked_at) = 20 AND linked_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', linked_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', linked_at, '+0 seconds') = linked_at)),
    CHECK (unlinked_at IS NULL OR (length(unlinked_at) = 20 AND unlinked_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', unlinked_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', unlinked_at, '+0 seconds') = unlinked_at))
) STRICT;

CREATE TABLE pending_player_links (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('pending','linked','ignored','cancelled')),
    created_at TEXT NOT NULL,
    notified_at TEXT,
    resolved_at TEXT,
    resolved_by_user_id INTEGER,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (resolved_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'pending') = (resolved_at IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (resolved_at IS NULL OR (length(resolved_at) = 20 AND resolved_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', resolved_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', resolved_at, '+0 seconds') = resolved_at)),
    CHECK (notified_at IS NULL OR (length(notified_at) = 20 AND notified_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', notified_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', notified_at, '+0 seconds') = notified_at))
) STRICT;

CREATE TABLE farm_permissions (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    discord_user_id INTEGER NOT NULL,
    permission_key TEXT NOT NULL,
    granted_by_user_id INTEGER,
    granted_at TEXT NOT NULL,
    revoked_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (discord_user_id) REFERENCES discord_users(id),
    FOREIGN KEY (granted_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (revoked_at IS NULL OR revoked_at >= granted_at),
    CHECK (granted_at IS NULL OR (length(granted_at) = 20 AND granted_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', granted_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', granted_at, '+0 seconds') = granted_at)),
    CHECK (revoked_at IS NULL OR (length(revoked_at) = 20 AND revoked_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', revoked_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', revoked_at, '+0 seconds') = revoked_at))
) STRICT;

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

CREATE TABLE tasks (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    created_by_user_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    priority TEXT NOT NULL CHECK (priority IN ('low','medium','high')),
    status TEXT NOT NULL CHECK (status IN ('available','in_progress','completed','cancelled')),
    deadline_at TEXT,
    deadline_game_year INTEGER CHECK (deadline_game_year IS NULL OR (deadline_game_year >= 1)),
    deadline_game_season INTEGER CHECK (deadline_game_season IS NULL OR (deadline_game_season BETWEEN 0 AND 3)),
    deadline_game_day INTEGER CHECK (deadline_game_day IS NULL OR (deadline_game_day BETWEEN 1 AND 28)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    completed_at TEXT,
    cancelled_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'completed') = (completed_at IS NOT NULL)),
    CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CHECK ((deadline_game_year IS NULL) = (deadline_game_season IS NULL) AND (deadline_game_year IS NULL) = (deadline_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (completed_at IS NULL OR (length(completed_at) = 20 AND completed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') = completed_at)),
    CHECK (cancelled_at IS NULL OR (length(cancelled_at) = 20 AND cancelled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') = cancelled_at)),
    CHECK (deadline_at IS NULL OR (length(deadline_at) = 20 AND deadline_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') = deadline_at))
) STRICT;

CREATE TABLE task_assignees (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    task_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    assigned_by_user_id INTEGER,
    assigned_at TEXT NOT NULL,
    removed_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (assigned_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (assigned_at IS NULL OR (length(assigned_at) = 20 AND assigned_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') = assigned_at)),
    CHECK (removed_at IS NULL OR (length(removed_at) = 20 AND removed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') = removed_at))
) STRICT;

CREATE TABLE task_requirements (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    task_id INTEGER NOT NULL,
    requirement_type TEXT NOT NULL CHECK (requirement_type IN ('item','money','quantity','custom')),
    game_item_id TEXT,
    description TEXT NOT NULL,
    target_quantity INTEGER NOT NULL CHECK (target_quantity > 0),
    tracking_mode TEXT NOT NULL CHECK (tracking_mode IN ('manual','automatic')),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK (requirement_type <> 'item' OR game_item_id IS NOT NULL),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE TABLE task_requirement_progress (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    requirement_id INTEGER NOT NULL,
    observed_quantity INTEGER NOT NULL CHECK (observed_quantity >= 0),
    source_type TEXT NOT NULL CHECK (source_type IN ('manual','game_observation','resource_scan')),
    updated_by_user_id INTEGER,
    observed_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,requirement_id) REFERENCES task_requirements(farm_id,id),
    FOREIGN KEY (updated_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE task_history (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    task_id INTEGER NOT NULL,
    actor_user_id INTEGER,
    action_type TEXT NOT NULL,
    details_json TEXT CHECK (details_json IS NULL OR (json_valid(details_json))),
    details_version INTEGER NOT NULL CHECK (details_version > 0),
    occurred_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    FOREIGN KEY (actor_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (occurred_at IS NULL OR (length(occurred_at) = 20 AND occurred_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', occurred_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', occurred_at, '+0 seconds') = occurred_at))
) STRICT;

CREATE TABLE crop_plans (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    created_by_user_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    target_game_year INTEGER NOT NULL CHECK (target_game_year >= 1),
    target_game_season INTEGER NOT NULL CHECK (target_game_season BETWEEN 0 AND 3),
    visibility TEXT NOT NULL CHECK (visibility IN ('private','shared')),
    status TEXT NOT NULL CHECK (status IN ('draft','planned','in_progress','completed','cancelled')),
    budget INTEGER CHECK (budget IS NULL OR (budget >= 0)),
    source_plan_id INTEGER,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    completed_at TEXT,
    cancelled_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    FOREIGN KEY (farm_id,source_plan_id) REFERENCES crop_plans(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'completed') = (completed_at IS NOT NULL)),
    CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CHECK (source_plan_id IS NULL OR source_plan_id <> id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (completed_at IS NULL OR (length(completed_at) = 20 AND completed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') = completed_at)),
    CHECK (cancelled_at IS NULL OR (length(cancelled_at) = 20 AND cancelled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') = cancelled_at))
) STRICT;

CREATE TABLE crop_plan_items (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    seed_item_id TEXT NOT NULL,
    harvest_item_id TEXT NOT NULL,
    seed_quantity INTEGER NOT NULL CHECK (seed_quantity > 0),
    planting_game_year INTEGER NOT NULL CHECK (planting_game_year >= 1),
    planting_game_season INTEGER NOT NULL CHECK (planting_game_season BETWEEN 0 AND 3),
    planting_game_day INTEGER NOT NULL CHECK (planting_game_day BETWEEN 1 AND 28),
    growing_area TEXT NOT NULL,
    fertilizer_item_id TEXT,
    processing_type TEXT NOT NULL,
    parameters_json TEXT CHECK (parameters_json IS NULL OR (json_valid(parameters_json))),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (plan_id,id),
    CHECK ((planting_game_year IS NULL) = (planting_game_season IS NULL) AND (planting_game_year IS NULL) = (planting_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE TABLE crop_plan_assignees (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    assigned_by_user_id INTEGER,
    assigned_at TEXT NOT NULL,
    removed_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (assigned_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (assigned_at IS NULL OR (length(assigned_at) = 20 AND assigned_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') = assigned_at)),
    CHECK (removed_at IS NULL OR (length(removed_at) = 20 AND removed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') = removed_at))
) STRICT;

CREATE TABLE crop_plan_simulations (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    calculation_version TEXT NOT NULL,
    game_version TEXT NOT NULL,
    input_hash TEXT NOT NULL,
    input_json TEXT NOT NULL CHECK (json_valid(input_json)),
    assumptions_json TEXT NOT NULL CHECK (json_valid(assumptions_json)),
    result_json TEXT NOT NULL CHECK (json_valid(result_json)),
    estimated_cost INTEGER NOT NULL CHECK (estimated_cost >= 0),
    estimated_revenue INTEGER NOT NULL CHECK (estimated_revenue >= 0),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE TABLE crop_plan_tasks (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    plan_item_id INTEGER,
    task_id INTEGER NOT NULL,
    generation_key TEXT NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    FOREIGN KEY (farm_id,plan_item_id) REFERENCES crop_plan_items(farm_id,id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (plan_id,generation_key),
    FOREIGN KEY (plan_id,plan_item_id) REFERENCES crop_plan_items(plan_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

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

CREATE TABLE notification_deduplication (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    deduplication_key TEXT NOT NULL,
    notification_type TEXT NOT NULL,
    final_status TEXT,
    created_at TEXT NOT NULL,
    finalized_at TEXT,
    expires_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_id,deduplication_key),
    CHECK ((final_status IS NULL) = (finalized_at IS NULL)),
    CHECK (final_status IS NULL OR final_status IN ('delivered','expired','cancelled','failed')),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (expires_at IS NULL OR (length(expires_at) = 20 AND expires_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', expires_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', expires_at, '+0 seconds') = expires_at)),
    CHECK (finalized_at IS NULL OR (length(finalized_at) = 20 AND finalized_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', finalized_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', finalized_at, '+0 seconds') = finalized_at))
) STRICT;

CREATE TABLE notification_outbox (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    event_id INTEGER,
    reminder_occurrence_id INTEGER,
    notification_type TEXT NOT NULL,
    priority INTEGER NOT NULL CHECK (priority BETWEEN 0 AND 10000),
    status TEXT NOT NULL CHECK (status IN ('pending','processing','partially_delivered','delivered','expired','cancelled','failed')),
    payload_json TEXT NOT NULL CHECK (json_valid(payload_json)),
    payload_version INTEGER NOT NULL CHECK (payload_version > 0),
    deduplication_key TEXT NOT NULL,
    created_at TEXT NOT NULL,
    available_at TEXT NOT NULL,
    expires_at TEXT,
    completed_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,event_id) REFERENCES farm_events(farm_id,id),
    FOREIGN KEY (farm_id,reminder_occurrence_id) REFERENCES reminder_occurrences(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (farm_id,deduplication_key),
    CHECK (priority BETWEEN 0 AND 3),
    FOREIGN KEY (farm_id,deduplication_key) REFERENCES notification_deduplication(farm_id,deduplication_key),
    CHECK ((status IN ('delivered','expired','cancelled','failed')) = (completed_at IS NOT NULL)),
    CHECK (event_id IS NULL OR reminder_occurrence_id IS NULL),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (available_at IS NULL OR (length(available_at) = 20 AND available_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', available_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', available_at, '+0 seconds') = available_at)),
    CHECK (completed_at IS NULL OR (length(completed_at) = 20 AND completed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') = completed_at)),
    CHECK (expires_at IS NULL OR (length(expires_at) = 20 AND expires_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', expires_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', expires_at, '+0 seconds') = expires_at))
) STRICT;

CREATE TABLE notification_deliveries (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    notification_id INTEGER NOT NULL,
    farm_channel_id INTEGER NOT NULL,
    transport TEXT NOT NULL CHECK (transport IN ('gateway','webhook')),
    status TEXT NOT NULL CHECK (status IN ('pending','processing','delivered','expired','cancelled','failed','unknown_delivery')),
    attempt_count INTEGER NOT NULL CHECK (attempt_count >= 0),
    next_attempt_at TEXT,
    last_attempt_at TEXT,
    lease_expires_at TEXT,
    discord_message_id TEXT,
    last_error_code TEXT,
    delivered_at TEXT,
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,notification_id) REFERENCES notification_outbox(farm_id,id),
    FOREIGN KEY (farm_id,farm_channel_id) REFERENCES farm_channels(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (notification_id,farm_channel_id),
    CHECK ((status = 'processing') = (lease_expires_at IS NOT NULL)),
    CHECK ((status = 'delivered') = (delivered_at IS NOT NULL)),
    CHECK (status <> 'delivered' OR discord_message_id IS NOT NULL),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (lease_expires_at IS NULL OR (length(lease_expires_at) = 20 AND lease_expires_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', lease_expires_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', lease_expires_at, '+0 seconds') = lease_expires_at)),
    CHECK (next_attempt_at IS NULL OR (length(next_attempt_at) = 20 AND next_attempt_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', next_attempt_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', next_attempt_at, '+0 seconds') = next_attempt_at)),
    CHECK (last_attempt_at IS NULL OR (length(last_attempt_at) = 20 AND last_attempt_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', last_attempt_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', last_attempt_at, '+0 seconds') = last_attempt_at)),
    CHECK (delivered_at IS NULL OR (length(delivered_at) = 20 AND delivered_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', delivered_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', delivered_at, '+0 seconds') = delivered_at)),
    CHECK (discord_message_id IS NULL OR (length(discord_message_id) BETWEEN 1 AND 20 AND discord_message_id NOT GLOB '*[^0-9]*' AND substr(discord_message_id,1,1) <> '0' AND (length(discord_message_id) < 20 OR discord_message_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE notification_recipients (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    delivery_id INTEGER NOT NULL,
    recipient_type TEXT NOT NULL CHECK (recipient_type IN ('player','role')),
    player_id INTEGER,
    discord_role_id TEXT,
    mention_requested INTEGER NOT NULL CHECK (mention_requested IN (0,1)),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,delivery_id) REFERENCES notification_deliveries(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((recipient_type = 'player' AND player_id IS NOT NULL AND discord_role_id IS NULL) OR (recipient_type = 'role' AND player_id IS NULL AND discord_role_id IS NOT NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (discord_role_id IS NULL OR (length(discord_role_id) BETWEEN 1 AND 20 AND discord_role_id NOT GLOB '*[^0-9]*' AND substr(discord_role_id,1,1) <> '0' AND (length(discord_role_id) < 20 OR discord_role_id <= '18446744073709551615')))
) STRICT;

CREATE TABLE notification_attempts (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    delivery_id INTEGER NOT NULL,
    attempt_number INTEGER NOT NULL CHECK (attempt_number > 0),
    transport TEXT NOT NULL CHECK (transport IN ('gateway','webhook')),
    started_at TEXT NOT NULL,
    finished_at TEXT,
    result TEXT NOT NULL CHECK (result IN ('in_progress','success','retryable_failure','permanent_failure','rate_limited','unknown_delivery')),
    http_status_code INTEGER,
    error_code TEXT,
    duration_ms INTEGER CHECK (duration_ms IS NULL OR (duration_ms >= 0)),
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,delivery_id) REFERENCES notification_deliveries(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (delivery_id,attempt_number),
    CHECK ((result = 'in_progress') = (finished_at IS NULL)),
    CHECK (http_status_code IS NULL OR http_status_code BETWEEN 100 AND 599),
    CHECK (started_at IS NULL OR (length(started_at) = 20 AND started_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', started_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', started_at, '+0 seconds') = started_at)),
    CHECK (finished_at IS NULL OR (length(finished_at) = 20 AND finished_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', finished_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', finished_at, '+0 seconds') = finished_at))
) STRICT;

CREATE TABLE schema_migrations (
    version INTEGER PRIMARY KEY CHECK (version > 0),
    name TEXT NOT NULL,
    checksum TEXT NOT NULL,
    applied_at TEXT NOT NULL,
    execution_ms INTEGER NOT NULL CHECK (execution_ms >= 0),
    CHECK (applied_at IS NULL OR (length(applied_at) = 20 AND applied_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', applied_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', applied_at, '+0 seconds') = applied_at))
) STRICT;

CREATE TABLE security_audit_logs (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER,
    actor_user_id INTEGER,
    action_type TEXT NOT NULL,
    target_type TEXT,
    target_reference TEXT,
    result TEXT NOT NULL,
    details_json TEXT CHECK (details_json IS NULL OR (json_valid(details_json))),
    occurred_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (actor_user_id) REFERENCES discord_users(id),
    CHECK (occurred_at IS NULL OR (length(occurred_at) = 20 AND occurred_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', occurred_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', occurred_at, '+0 seconds') = occurred_at))
) STRICT;

CREATE UNIQUE INDEX uq_players_0 ON players(farm_id) WHERE is_host = 1 AND archived_at IS NULL;

CREATE UNIQUE INDEX uq_player_links_1 ON player_links(player_id) WHERE unlinked_at IS NULL;

CREATE UNIQUE INDEX uq_pending_player_links_2 ON pending_player_links(player_id) WHERE status = 'pending';

CREATE UNIQUE INDEX uq_farm_permissions_3 ON farm_permissions(farm_id,discord_user_id,permission_key) WHERE revoked_at IS NULL;

CREATE UNIQUE INDEX uq_farm_panels_4 ON farm_panels(farm_id) WHERE status IN ('pending','active','stale','missing');

CREATE UNIQUE INDEX uq_game_sessions_5 ON game_sessions(farm_id) WHERE status = 'active';

CREATE UNIQUE INDEX uq_player_connection_intervals_6 ON player_connection_intervals(participant_id) WHERE disconnected_at IS NULL;

CREATE UNIQUE INDEX uq_financial_accounts_7 ON financial_accounts(farm_id) WHERE account_type = 'shared' AND closed_at IS NULL;

CREATE UNIQUE INDEX uq_financial_accounts_8 ON financial_accounts(player_id) WHERE account_type = 'individual' AND closed_at IS NULL;

CREATE UNIQUE INDEX uq_task_assignees_9 ON task_assignees(task_id,player_id) WHERE removed_at IS NULL;

CREATE UNIQUE INDEX uq_crop_plan_assignees_10 ON crop_plan_assignees(plan_id,player_id) WHERE removed_at IS NULL;

CREATE INDEX ix_farm_events_query ON farm_events(farm_id,event_type,observed_at);

CREATE INDEX ix_player_stat_snapshots_query ON player_stat_snapshots(player_id,stat_key,observed_at);

CREATE INDEX ix_financial_snapshots_query ON financial_snapshots(account_id,observed_at);

CREATE INDEX ix_tasks_query ON tasks(farm_id,status);

CREATE INDEX ix_poll_votes_query ON poll_votes(poll_id,option_id);

CREATE INDEX ix_notification_deliveries_query ON notification_deliveries(status,next_attempt_at);

CREATE INDEX ix_reminder_occurrences_query ON reminder_occurrences(status,scheduled_at);

CREATE INDEX ix_security_audit_logs_query ON security_audit_logs(farm_id,occurred_at);
CREATE INDEX ix_session_farm_time ON game_sessions(farm_id,started_at);
CREATE INDEX ix_links_user ON player_links(discord_user_id,unlinked_at);
CREATE INDEX ix_participation_player ON session_participants(player_id,session_id);
CREATE INDEX ix_intervals_participant ON player_connection_intervals(participant_id,connected_at);
CREATE INDEX ix_event_player ON event_participants(player_id,event_id);
CREATE INDEX ix_financial_retention ON financial_snapshots(capture_type,observed_at);
CREATE INDEX ix_reminder_game_due ON reminder_occurrences(farm_id,status,scheduled_game_year,scheduled_game_season,scheduled_game_day);
CREATE INDEX ix_delivery_lease ON notification_deliveries(status,lease_expires_at);
CREATE INDEX ix_attempt_retention ON notification_attempts(finished_at);
CREATE TRIGGER delivery_channel_insert BEFORE INSERT ON notification_deliveries WHEN EXISTS (SELECT 1 FROM notification_deliveries d JOIN farm_channels a ON a.id=d.farm_channel_id JOIN farm_channels b ON b.id=NEW.farm_channel_id WHERE d.notification_id=NEW.notification_id AND a.discord_channel_id=b.discord_channel_id)
BEGIN SELECT RAISE(ABORT, 'delivery_channel_insert'); END;
CREATE TRIGGER recipient_guild_insert BEFORE INSERT ON reminder_recipients WHEN NEW.farm_channel_id IS NOT NULL AND NEW.farm_guild_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM farm_channels WHERE id=NEW.farm_channel_id AND farm_guild_id=NEW.farm_guild_id)
BEGIN SELECT RAISE(ABORT, 'recipient_guild_insert'); END;
CREATE TRIGGER outbox_final_key_insert BEFORE INSERT ON notification_outbox WHEN EXISTS (SELECT 1 FROM notification_deduplication k WHERE k.farm_id=NEW.farm_id AND k.deduplication_key=NEW.deduplication_key AND (k.notification_type<>NEW.notification_type OR k.final_status IS NOT NULL))
BEGIN SELECT RAISE(ABORT, 'outbox_final_key_insert'); END;
CREATE TRIGGER delivery_channel_update BEFORE UPDATE ON notification_deliveries WHEN EXISTS (SELECT 1 FROM notification_deliveries d JOIN farm_channels a ON a.id=d.farm_channel_id JOIN farm_channels b ON b.id=NEW.farm_channel_id WHERE d.notification_id=NEW.notification_id AND a.discord_channel_id=b.discord_channel_id AND d.id<>OLD.id)
BEGIN SELECT RAISE(ABORT, 'delivery_channel_update'); END;
CREATE TRIGGER recipient_guild_update BEFORE UPDATE ON reminder_recipients WHEN NEW.farm_channel_id IS NOT NULL AND NEW.farm_guild_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM farm_channels WHERE id=NEW.farm_channel_id AND farm_guild_id=NEW.farm_guild_id)
BEGIN SELECT RAISE(ABORT, 'recipient_guild_update'); END;
CREATE TRIGGER outbox_final_key_update BEFORE UPDATE ON notification_outbox WHEN EXISTS (SELECT 1 FROM notification_deduplication k WHERE k.farm_id=NEW.farm_id AND k.deduplication_key=NEW.deduplication_key AND (k.notification_type<>NEW.notification_type))
BEGIN SELECT RAISE(ABORT, 'outbox_final_key_update'); END;
CREATE TRIGGER channel_identity_immutable BEFORE UPDATE ON farm_channels WHEN OLD.discord_channel_id<>NEW.discord_channel_id OR OLD.farm_guild_id<>NEW.farm_guild_id OR OLD.farm_id<>NEW.farm_id
BEGIN SELECT RAISE(ABORT, 'channel_identity_immutable'); END;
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
CREATE TRIGGER dedup_final_update BEFORE UPDATE ON notification_deduplication WHEN OLD.final_status IS NOT NULL AND (NEW.final_status IS NOT OLD.final_status OR NEW.finalized_at IS NOT OLD.finalized_at)
BEGIN SELECT RAISE(ABORT, 'dedup_final_update'); END;
COMMIT;
CREATE TRIGGER dedup_identity_immutable BEFORE UPDATE ON notification_deduplication WHEN NEW.farm_id<>OLD.farm_id OR NEW.deduplication_key<>OLD.deduplication_key OR NEW.notification_type<>OLD.notification_type
BEGIN SELECT RAISE(ABORT, 'dedup_identity_immutable'); END;
CREATE TRIGGER dedup_final_delete BEFORE DELETE ON notification_deduplication WHEN OLD.final_status IS NOT NULL
BEGIN SELECT RAISE(ABORT, 'dedup_final_delete'); END;
