-- Isolated QA only. Populate snapshots outside HTTP from reviewed source records.
CREATE TABLE IF NOT EXISTS asc_account_legacy_oauth (
 state_hash TEXT PRIMARY KEY,
 account_id TEXT NOT NULL REFERENCES asc_accounts(id) ON DELETE CASCADE,
 web_session_id TEXT NOT NULL REFERENCES asc_account_sessions(id) ON DELETE CASCADE,
 credential_id TEXT NOT NULL REFERENCES asc_account_passkeys(credential_id) ON DELETE CASCADE,
 epoch INTEGER NOT NULL,
 transaction_json TEXT NOT NULL CHECK(json_valid(transaction_json)),
 expires_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS asc_account_legacy_oauth_expiry ON asc_account_legacy_oauth(expires_at);
CREATE TABLE IF NOT EXISTS asc_account_legacy_snapshots (
 subject TEXT PRIMARY KEY,
 revision TEXT NOT NULL UNIQUE,
 policy_cutoff INTEGER NOT NULL,
 first_participation_at INTEGER NOT NULL CHECK(first_participation_at<policy_cutoff),
 source_ref TEXT NOT NULL,
 approved INTEGER NOT NULL CHECK(approved IN (0,1)),
 payload TEXT NOT NULL CHECK(json_valid(payload))
);
CREATE TABLE IF NOT EXISTS asc_account_legacy_exclusions (
 subject TEXT PRIMARY KEY
);
CREATE TABLE IF NOT EXISTS asc_account_legacy_migrations (
 account_id TEXT PRIMARY KEY REFERENCES asc_accounts(id) ON DELETE CASCADE,
 subject TEXT NOT NULL UNIQUE REFERENCES asc_account_legacy_snapshots(subject),
 revision TEXT NOT NULL,
 cutoff INTEGER NOT NULL,
 source_ref TEXT NOT NULL,
 imported_at INTEGER NOT NULL,
 days_json TEXT NOT NULL CHECK(json_valid(days_json)),
 usage_floor INTEGER,
 previous_usage INTEGER NOT NULL,
 usage_after INTEGER NOT NULL,
 usage_merge TEXT NOT NULL CHECK(usage_merge IN ('native_only','non_overlapping','overlap_floor')),
 streak_after INTEGER NOT NULL,
 claim TEXT NOT NULL UNIQUE
);
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_legacy_prevent_snapshot_mutation
BEFORE UPDATE ON asc_account_legacy_snapshots
WHEN NEW.revision=OLD.revision
BEGIN
 SELECT RAISE(ABORT,'Legacy snapshot changes require a new revision');
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_legacy_deletion_clear_oauth
AFTER INSERT ON asc_account_deletions
BEGIN
 DELETE FROM asc_account_legacy_oauth WHERE account_id=NEW.account_id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_legacy_purge_linked_snapshot
BEFORE DELETE ON asc_account_verified_links
WHEN OLD.provider='roblox_oidc' AND EXISTS (SELECT 1 FROM asc_account_deletions WHERE account_id=OLD.account_id)
BEGIN
 DELETE FROM asc_account_legacy_migrations WHERE account_id=OLD.account_id;
 DELETE FROM asc_account_legacy_snapshots WHERE subject=OLD.subject;
END;
