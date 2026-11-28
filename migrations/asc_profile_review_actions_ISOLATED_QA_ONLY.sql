-- Isolated QA, additive. No changes to existing Passkey actions.
CREATE TABLE IF NOT EXISTS asc_account_profile_review_actions (
 flow_hash TEXT PRIMARY KEY NOT NULL CHECK(length(flow_hash)=64),
 account_id TEXT NOT NULL REFERENCES asc_accounts(id),
 session_id TEXT NOT NULL REFERENCES asc_account_sessions(id),
 challenge TEXT NOT NULL,
 action TEXT NOT NULL CHECK(action='review_profile'),
 payload TEXT NOT NULL,
 expires_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS asc_account_profile_review_actions_expiry ON asc_account_profile_review_actions(expires_at);
