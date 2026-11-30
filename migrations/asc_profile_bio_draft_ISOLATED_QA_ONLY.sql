-- Isolated QA: private draft only, not published profile content.
CREATE TABLE IF NOT EXISTS asc_account_profile_bio_draft (
 account_id TEXT PRIMARY KEY NOT NULL REFERENCES asc_accounts(id),
 bio TEXT NOT NULL CHECK(length(bio)<=200),
 updated_at INTEGER NOT NULL CHECK(updated_at>=0)
);
