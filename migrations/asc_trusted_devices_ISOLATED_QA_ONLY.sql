CREATE TABLE IF NOT EXISTS asc_account_trusted_devices (
 id TEXT PRIMARY KEY CHECK(length(id)=32),
 account_id TEXT NOT NULL REFERENCES asc_accounts(id) ON DELETE CASCADE,
 session_id TEXT NOT NULL UNIQUE REFERENCES asc_account_sessions(id) ON DELETE CASCADE,
 secret_digest TEXT NOT NULL UNIQUE CHECK(length(secret_digest)=64),
 label TEXT NOT NULL CHECK(length(label) BETWEEN 1 AND 40),
 browser TEXT NOT NULL,
 registered_at INTEGER NOT NULL,
 last_active INTEGER NOT NULL,
 expires_at INTEGER NOT NULL CHECK(expires_at=registered_at+2592000),
 restored INTEGER NOT NULL DEFAULT 0 CHECK(restored IN (0,1))
);
CREATE INDEX IF NOT EXISTS asc_trusted_devices_owner ON asc_account_trusted_devices(account_id, expires_at);
CREATE INDEX IF NOT EXISTS asc_trusted_devices_expiry ON asc_account_trusted_devices(expires_at);
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_trusted_devices_session_revoked
AFTER UPDATE OF revoked_at ON asc_account_sessions
WHEN NEW.revoked_at IS NOT NULL AND OLD.revoked_at IS NULL
BEGIN
 DELETE FROM asc_account_trusted_devices WHERE session_id=NEW.id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_trusted_devices_end_restored_session
AFTER DELETE ON asc_account_trusted_devices
WHEN OLD.restored=1
BEGIN
 UPDATE asc_account_sessions SET revoked_at=unixepoch()
 WHERE id=OLD.session_id AND revoked_at IS NULL;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_trusted_devices_rotate_restored_session
AFTER UPDATE OF session_id ON asc_account_trusted_devices
WHEN OLD.restored=1 AND OLD.session_id<>NEW.session_id
BEGIN
 UPDATE asc_account_sessions SET revoked_at=unixepoch()
 WHERE id=OLD.session_id AND revoked_at IS NULL;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_trusted_devices_account_change
AFTER UPDATE OF epoch, status ON asc_accounts
WHEN NEW.epoch<>OLD.epoch OR NEW.status<>'normal'
BEGIN
 DELETE FROM asc_account_trusted_devices WHERE account_id=NEW.id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_trusted_devices_passkey_removed
AFTER DELETE ON asc_account_passkeys
BEGIN
 DELETE FROM asc_account_trusted_devices WHERE account_id=OLD.account_id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_trusted_devices_pairing_guard
BEFORE UPDATE OF authorizing_session_id ON asc_account_pairings
WHEN EXISTS (SELECT 1 FROM asc_account_trusted_devices WHERE session_id=NEW.authorizing_session_id AND restored=1)
BEGIN
 SELECT RAISE(IGNORE);
END;
