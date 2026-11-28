-- Isolated account QA only. Existing accounts have no consent row by default.
CREATE TABLE IF NOT EXISTS asc_account_achievement_activity (
 account_id TEXT PRIMARY KEY NOT NULL REFERENCES asc_accounts(id),
 opted_in INTEGER NOT NULL DEFAULT 0 CHECK(opted_in IN (0,1)),
 consent_since INTEGER NOT NULL CHECK(consent_since>=0),
 last_day INTEGER,
 streak_days INTEGER NOT NULL DEFAULT 0 CHECK(streak_days>=0),
 usage_seconds INTEGER NOT NULL DEFAULT 0 CHECK(usage_seconds>=0),
 credited_through INTEGER NOT NULL DEFAULT 0 CHECK(credited_through>=0)
);
CREATE TABLE IF NOT EXISTS asc_account_achievement_heartbeat (
 session_id TEXT PRIMARY KEY NOT NULL REFERENCES asc_account_sessions(id) ON DELETE CASCADE,
 sequence INTEGER NOT NULL CHECK(sequence>0),
 observed_at INTEGER NOT NULL CHECK(observed_at>=0),
 expires_at INTEGER NOT NULL CHECK(expires_at>observed_at)
);
CREATE INDEX IF NOT EXISTS asc_account_achievement_heartbeat_expiry
 ON asc_account_achievement_heartbeat(expires_at);
