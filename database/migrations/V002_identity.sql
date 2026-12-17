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

CREATE UNIQUE INDEX uq_players_0 ON players(farm_id) WHERE is_host = 1 AND archived_at IS NULL;

CREATE UNIQUE INDEX uq_player_links_1 ON player_links(player_id) WHERE unlinked_at IS NULL;

CREATE UNIQUE INDEX uq_pending_player_links_2 ON pending_player_links(player_id) WHERE status = 'pending';

CREATE UNIQUE INDEX uq_farm_permissions_3 ON farm_permissions(farm_id,discord_user_id,permission_key) WHERE revoked_at IS NULL;

CREATE INDEX ix_links_user ON player_links(discord_user_id,unlinked_at);
