-- Isolated QA only. Explicit review request does not publish a profile.
CREATE TABLE IF NOT EXISTS asc_account_profile_review (
 account_id TEXT PRIMARY KEY NOT NULL REFERENCES asc_accounts(id),
 request_id TEXT UNIQUE NOT NULL,
 nickname TEXT NOT NULL,
 profile_image TEXT,
 banner_image TEXT,
 banner_color TEXT,
 bio TEXT NOT NULL CHECK(length(bio)<=200),
 decision TEXT NOT NULL DEFAULT 'pending' CHECK(decision IN ('pending','approved','denied')),
 submitted_at INTEGER NOT NULL CHECK(submitted_at>=0)
);
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_profile_review_account_changed
AFTER UPDATE OF nickname,profile_image,banner_image,banner_color,profile_thumbnail,banner_thumbnail,status ON asc_accounts
WHEN OLD.nickname IS NOT NEW.nickname OR OLD.profile_image IS NOT NEW.profile_image
 OR OLD.banner_image IS NOT NEW.banner_image OR OLD.banner_color IS NOT NEW.banner_color
 OR OLD.profile_thumbnail IS NOT NEW.profile_thumbnail OR OLD.banner_thumbnail IS NOT NEW.banner_thumbnail
 OR OLD.status IS NOT NEW.status
BEGIN
 DELETE FROM asc_account_profile_review WHERE account_id=NEW.id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_profile_review_bio_inserted
AFTER INSERT ON asc_account_profile_bio_draft WHEN NEW.bio<>''
BEGIN
 DELETE FROM asc_account_profile_review WHERE account_id=NEW.account_id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_profile_review_bio_changed
AFTER UPDATE OF bio ON asc_account_profile_bio_draft WHEN OLD.bio IS NOT NEW.bio
BEGIN
 DELETE FROM asc_account_profile_review WHERE account_id=NEW.account_id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_profile_review_bio_deleted
AFTER DELETE ON asc_account_profile_bio_draft WHEN OLD.bio<>''
BEGIN
 DELETE FROM asc_account_profile_review WHERE account_id=OLD.account_id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_profile_review_visibility_changed
AFTER UPDATE OF listed,appearance ON asc_account_leaderboard_visibility
WHEN NEW.listed<>1 OR NEW.appearance<>1
BEGIN
 DELETE FROM asc_account_profile_review WHERE account_id=NEW.account_id;
END;
-- asc-statement
CREATE TRIGGER IF NOT EXISTS asc_profile_review_visibility_deleted
AFTER DELETE ON asc_account_leaderboard_visibility
BEGIN
 DELETE FROM asc_account_profile_review WHERE account_id=OLD.account_id;
END;
