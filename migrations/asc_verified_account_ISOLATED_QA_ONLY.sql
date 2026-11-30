-- Isolated Account QA. Review evidence is imported privately, never from an HTTP request.
CREATE TABLE IF NOT EXISTS asc_verification_legacy_evidence (
 roblox_user_id TEXT PRIMARY KEY,
 roblox_username TEXT NOT NULL COLLATE NOCASE,
 source_ref TEXT NOT NULL CHECK(length(source_ref) BETWEEN 1 AND 160),
 participated_before_cutoff INTEGER NOT NULL CHECK(participated_before_cutoff IN (0,1))
);
CREATE TABLE IF NOT EXISTS asc_verification_requests (
 account_id TEXT NOT NULL REFERENCES asc_accounts(id) ON DELETE CASCADE,
 id TEXT NOT NULL,
 submission_hash TEXT NOT NULL,
 roblox_user_id TEXT NOT NULL,
 roblox_username TEXT NOT NULL,
 support TEXT NOT NULL CHECK(length(support)<=1000),
 status TEXT NOT NULL CHECK(status IN ('pending','reviewing','additional_information','approved','denied','revoked')),
 revision INTEGER NOT NULL DEFAULT 1,
 followups INTEGER NOT NULL DEFAULT 0 CHECK(followups BETWEEN 0 AND 3),
 created_at INTEGER NOT NULL,
 updated_at INTEGER NOT NULL,
 actor_id TEXT NOT NULL,
 last_action TEXT NOT NULL,
 public_message TEXT NOT NULL DEFAULT '' CHECK(length(public_message)<=1000),
 denied_at INTEGER,
 restricted_until INTEGER,
 PRIMARY KEY(account_id,id)
);
CREATE UNIQUE INDEX IF NOT EXISTS asc_verification_one_active
 ON asc_verification_requests(account_id)
 WHERE status IN ('pending','reviewing','additional_information','approved');
CREATE UNIQUE INDEX IF NOT EXISTS asc_verification_one_grant_per_profile
 ON asc_verification_requests(roblox_user_id) WHERE status='approved';
CREATE INDEX IF NOT EXISTS asc_verification_created ON asc_verification_requests(created_at);
CREATE INDEX IF NOT EXISTS asc_verification_queue ON asc_verification_requests(status,updated_at);
CREATE TABLE IF NOT EXISTS asc_verification_history (
 account_id TEXT NOT NULL,
 request_id TEXT NOT NULL,
 revision INTEGER NOT NULL,
 actor_id TEXT NOT NULL,
 action TEXT NOT NULL,
 status TEXT NOT NULL,
 message TEXT NOT NULL,
 happened_at INTEGER NOT NULL,
 PRIMARY KEY(account_id,request_id,revision),
 FOREIGN KEY(account_id,request_id) REFERENCES asc_verification_requests(account_id,id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS asc_verification_blocked (
 utc_day INTEGER PRIMARY KEY,
 total INTEGER NOT NULL CHECK(total>=0)
);
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_verification_record_submission
AFTER INSERT ON asc_verification_requests
BEGIN
 INSERT INTO asc_verification_history(account_id,request_id,revision,actor_id,action,status,message,happened_at)
 VALUES(NEW.account_id,NEW.id,NEW.revision,NEW.actor_id,NEW.last_action,NEW.status,'',NEW.updated_at);
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_verification_record_decision
AFTER UPDATE ON asc_verification_requests
BEGIN
 INSERT INTO asc_verification_history(account_id,request_id,revision,actor_id,action,status,message,happened_at)
 VALUES(NEW.account_id,NEW.id,NEW.revision,NEW.actor_id,NEW.last_action,NEW.status,NEW.public_message,NEW.updated_at);
END;
