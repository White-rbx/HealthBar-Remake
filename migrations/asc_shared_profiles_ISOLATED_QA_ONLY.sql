-- Isolated QA only. Review and publication consent are separate.
CREATE TABLE IF NOT EXISTS asc_account_profile_shares (
 request_id TEXT PRIMARY KEY NOT NULL REFERENCES asc_account_profile_review(request_id) ON DELETE CASCADE,
 profile_key TEXT UNIQUE NOT NULL,
 shared_at INTEGER NOT NULL CHECK(shared_at>=0)
);
CREATE TABLE IF NOT EXISTS asc_account_profile_reports (
 id INTEGER PRIMARY KEY AUTOINCREMENT,
 request_id TEXT NOT NULL REFERENCES asc_account_profile_review(request_id) ON DELETE CASCADE,
 reporter_id TEXT NOT NULL REFERENCES asc_accounts(id),
 reason TEXT NOT NULL CHECK(reason IN ('personal_information','inappropriate_content','other')),
 created_at INTEGER NOT NULL CHECK(created_at>=0),
 reviewed_at INTEGER,
 UNIQUE(request_id,reporter_id)
);
CREATE INDEX IF NOT EXISTS asc_account_profile_open_reports
 ON asc_account_profile_reports(request_id,id) WHERE reviewed_at IS NULL;
