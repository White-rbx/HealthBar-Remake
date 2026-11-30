CREATE TABLE IF NOT EXISTS asc_account_deletions (
 account_id TEXT PRIMARY KEY REFERENCES asc_accounts(id) ON DELETE CASCADE,
 scheduled_at INTEGER NOT NULL,
 delete_after INTEGER NOT NULL CHECK(delete_after=scheduled_at+2592000)
);
CREATE INDEX IF NOT EXISTS asc_account_deletion_due ON asc_account_deletions(delete_after);
CREATE TABLE IF NOT EXISTS asc_account_passkey_labels (
 credential_id TEXT PRIMARY KEY REFERENCES asc_account_passkeys(credential_id) ON DELETE CASCADE,
 label TEXT NOT NULL CHECK(length(label) BETWEEN 1 AND 40)
);
CREATE TABLE IF NOT EXISTS asc_account_security_flows (
 flow_hash TEXT PRIMARY KEY CHECK(length(flow_hash)=64),
 account_id TEXT NOT NULL REFERENCES asc_accounts(id) ON DELETE CASCADE,
 session_id TEXT REFERENCES asc_account_sessions(id) ON DELETE CASCADE,
 epoch INTEGER NOT NULL,
 challenge TEXT NOT NULL,
 payload TEXT NOT NULL,
 expires_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS asc_account_security_flows_expiry ON asc_account_security_flows(expires_at);
CREATE TABLE IF NOT EXISTS asc_account_moderation_retention (
 subject_digest TEXT PRIMARY KEY CHECK(length(subject_digest)=64),
 status TEXT NOT NULL CHECK(status IN ('restricted_mode','banned')),
 expires_at INTEGER NOT NULL
);
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_account_pending_session_lock
BEFORE INSERT ON asc_account_sessions
WHEN EXISTS (SELECT 1 FROM asc_account_deletions WHERE account_id=NEW.account_id)
BEGIN
 SELECT RAISE(IGNORE);
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_account_deletion_lock
AFTER INSERT ON asc_account_deletions
BEGIN
 UPDATE asc_accounts SET epoch=epoch+1,password_hash='passkey-only',totp=NULL,totp_pending=NULL,
  totp_pending_until=NULL,last_totp_step=-1 WHERE id=NEW.account_id;
 UPDATE asc_account_sessions SET revoked_at=COALESCE(revoked_at,NEW.scheduled_at),
  digest=lower(hex(randomblob(32))) WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_pairings WHERE account_id=NEW.account_id
  OR authorizing_session_id IN (SELECT id FROM asc_account_sessions WHERE account_id=NEW.account_id)
  OR claimed_session_id IN (SELECT id FROM asc_account_sessions WHERE account_id=NEW.account_id);
 DELETE FROM asc_account_recovery WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_passkey_recovery_codes WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_passkey_recovery_flows WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_passkey_backup_flows WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_passkey_actions WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_profile_review_actions WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_security_flows WHERE account_id=NEW.account_id;
 DELETE FROM asc_account_achievement_heartbeat WHERE session_id IN
  (SELECT id FROM asc_account_sessions WHERE account_id=NEW.account_id);
 DELETE FROM asc_account_profile_shares WHERE request_id IN
  (SELECT request_id FROM asc_account_profile_review WHERE account_id=NEW.account_id);
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_account_deletion_restrict_publication
BEFORE INSERT ON asc_account_profile_shares
WHEN EXISTS (SELECT 1 FROM asc_account_profile_review r JOIN asc_account_deletions d ON d.account_id=r.account_id
 WHERE r.request_id=NEW.request_id)
BEGIN
 SELECT RAISE(IGNORE);
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_account_purge_dependencies
BEFORE DELETE ON asc_accounts
WHEN EXISTS (SELECT 1 FROM asc_account_deletions WHERE account_id=OLD.id)
BEGIN
 DELETE FROM asc_account_pairings WHERE account_id=OLD.id OR authorizing_session_id IN
  (SELECT id FROM asc_account_sessions WHERE account_id=OLD.id) OR claimed_session_id IN
  (SELECT id FROM asc_account_sessions WHERE account_id=OLD.id);
 DELETE FROM asc_account_passkey_recovery_flows WHERE account_id=OLD.id;
 DELETE FROM asc_account_passkey_recovery_codes WHERE account_id=OLD.id;
 DELETE FROM asc_account_passkey_backup_flows WHERE account_id=OLD.id;
 DELETE FROM asc_account_passkey_actions WHERE account_id=OLD.id;
 DELETE FROM asc_account_profile_review_actions WHERE account_id=OLD.id;
 DELETE FROM asc_account_security_flows WHERE account_id=OLD.id;
 DELETE FROM asc_account_sessions WHERE account_id=OLD.id;
 DELETE FROM asc_account_passkeys WHERE account_id=OLD.id;
 DELETE FROM asc_account_recovery WHERE account_id=OLD.id;
 DELETE FROM asc_account_cases WHERE account_id=OLD.id;
 DELETE FROM asc_account_verified_links WHERE account_id=OLD.id;
 DELETE FROM asc_account_achievements WHERE account_id=OLD.id;
 DELETE FROM asc_account_achievement_activity WHERE account_id=OLD.id;
 DELETE FROM asc_account_profile_reports WHERE reporter_id=OLD.id;
 DELETE FROM asc_account_profile_review WHERE account_id=OLD.id;
 DELETE FROM asc_account_profile_bio_draft WHERE account_id=OLD.id;
 DELETE FROM asc_account_leaderboard_visibility WHERE account_id=OLD.id;
 DELETE FROM asc_account_passkey_flows WHERE username=OLD.username OR proposed_account_id=OLD.id;
END;
