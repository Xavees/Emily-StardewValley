CREATE TRIGGER dedup_identity_immutable BEFORE UPDATE ON notification_deduplication WHEN NEW.farm_id<>OLD.farm_id OR NEW.deduplication_key<>OLD.deduplication_key OR NEW.notification_type<>OLD.notification_type
BEGIN SELECT RAISE(ABORT, 'dedup_identity_immutable'); END;
CREATE TRIGGER dedup_final_delete BEFORE DELETE ON notification_deduplication WHEN OLD.final_status IS NOT NULL
BEGIN SELECT RAISE(ABORT, 'dedup_final_delete'); END;
