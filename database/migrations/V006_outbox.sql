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

CREATE INDEX ix_notification_deliveries_query ON notification_deliveries(status,next_attempt_at);

CREATE INDEX ix_security_audit_logs_query ON security_audit_logs(farm_id,occurred_at);

CREATE INDEX ix_delivery_lease ON notification_deliveries(status,lease_expires_at);

CREATE INDEX ix_attempt_retention ON notification_attempts(finished_at);

CREATE TRIGGER delivery_channel_insert BEFORE INSERT ON notification_deliveries WHEN EXISTS (SELECT 1 FROM notification_deliveries d JOIN farm_channels a ON a.id=d.farm_channel_id JOIN farm_channels b ON b.id=NEW.farm_channel_id WHERE d.notification_id=NEW.notification_id AND a.discord_channel_id=b.discord_channel_id)
BEGIN SELECT RAISE(ABORT, 'delivery_channel_insert'); END;

CREATE TRIGGER outbox_final_key_insert BEFORE INSERT ON notification_outbox WHEN EXISTS (SELECT 1 FROM notification_deduplication k WHERE k.farm_id=NEW.farm_id AND k.deduplication_key=NEW.deduplication_key AND (k.notification_type<>NEW.notification_type OR k.final_status IS NOT NULL))
BEGIN SELECT RAISE(ABORT, 'outbox_final_key_insert'); END;

CREATE TRIGGER delivery_channel_update BEFORE UPDATE ON notification_deliveries WHEN EXISTS (SELECT 1 FROM notification_deliveries d JOIN farm_channels a ON a.id=d.farm_channel_id JOIN farm_channels b ON b.id=NEW.farm_channel_id WHERE d.notification_id=NEW.notification_id AND a.discord_channel_id=b.discord_channel_id AND d.id<>OLD.id)
BEGIN SELECT RAISE(ABORT, 'delivery_channel_update'); END;

CREATE TRIGGER outbox_final_key_update BEFORE UPDATE ON notification_outbox WHEN EXISTS (SELECT 1 FROM notification_deduplication k WHERE k.farm_id=NEW.farm_id AND k.deduplication_key=NEW.deduplication_key AND (k.notification_type<>NEW.notification_type))
BEGIN SELECT RAISE(ABORT, 'outbox_final_key_update'); END;

CREATE TRIGGER dedup_final_update BEFORE UPDATE ON notification_deduplication WHEN OLD.final_status IS NOT NULL AND (NEW.final_status IS NOT OLD.final_status OR NEW.finalized_at IS NOT OLD.finalized_at)
BEGIN SELECT RAISE(ABORT, 'dedup_final_update'); END;
