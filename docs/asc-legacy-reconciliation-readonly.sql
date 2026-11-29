-- Run the statements as a single D1 batch against the confirmed legacy binding.
-- Returns aggregates only. No identity fields, samples, names, hashes or secret values.
-- Verify every response reports rows_written=0 and changed_db=false.
-- population
WITH roster AS (SELECT s.leaderboard_consent AS consent,s.username IS NOT NULL AS named,s.total_seconds AS seconds,i.actor_hash IS NOT NULL AS masked FROM asc_usage_subjects s LEFT JOIN asc_public_leaderboard_ids i USING(actor_hash))
SELECT COUNT(*) subjects,SUM(consent=1) opted_in,SUM(consent=0) opted_out,SUM(consent=1 AND named AND masked) current_visible,SUM(consent=0 AND masked) former_candidates,SUM(consent=0 AND NOT masked) history_unknown,SUM(consent=1 AND seconds=0) current_zero,SUM((consent=1 OR masked) AND seconds=0) candidate_zero,SUM(CASE WHEN consent=1 THEN seconds ELSE 0 END) current_seconds,SUM(CASE WHEN consent=1 OR masked THEN seconds ELSE 0 END) candidate_seconds,(SELECT COUNT(*) FROM asc_public_leaderboard_ids i LEFT JOIN asc_usage_subjects s USING(actor_hash) WHERE s.actor_hash IS NULL) orphan_masks FROM roster;

-- totals
WITH d AS (SELECT actor_hash,SUM(seconds) total FROM asc_usage_days GROUP BY actor_hash),y AS (SELECT actor_hash,SUM(seconds) total FROM asc_usage_years GROUP BY actor_hash), c AS (SELECT s.leaderboard_consent AS consent,s.total_seconds lifetime,COALESCE(d.total,0) daily,COALESCE(y.total,0) yearly FROM asc_usage_subjects s LEFT JOIN d USING(actor_hash) LEFT JOIN y USING(actor_hash))
SELECT COUNT(*) n,SUM(lifetime) lifetime_seconds,SUM(daily) daily_seconds,SUM(yearly) yearly_seconds,SUM(lifetime>daily) lifetime_gt_day,SUM(lifetime<daily) lifetime_lt_day,SUM(lifetime>yearly) lifetime_gt_year,SUM(lifetime<yearly) lifetime_lt_year,SUM(daily>yearly) day_gt_year,SUM(daily<yearly) day_lt_year,SUM(CASE WHEN lifetime>daily THEN lifetime-daily ELSE 0 END) missing_daily_seconds,SUM(CASE WHEN lifetime<daily THEN daily-lifetime ELSE 0 END) excess_daily_seconds,MIN(CASE WHEN lifetime>daily THEN lifetime-daily END) min_gap_seconds,MAX(CASE WHEN lifetime>daily THEN lifetime-daily END) max_gap_seconds,SUM(lifetime>daily AND consent=1) current_with_daily_gap,SUM(lifetime>daily AND yearly=lifetime) gaps_year_matches_lifetime,SUM(lifetime>daily AND yearly=daily) gaps_year_matches_daily FROM c;

-- dates
SELECT COUNT(*) daily_rows,COUNT(DISTINCT actor_hash) daily_subjects,MIN(day) first_day,MAX(day) last_day,SUM(seconds=0) zero_day_rows,SUM(seconds<0) negative_day_rows,COUNT(DISTINCT CASE WHEN seconds>0 THEN actor_hash END) credited_daily_subjects,(SELECT COUNT(*) FROM asc_usage_days d LEFT JOIN asc_usage_subjects s USING(actor_hash) WHERE s.actor_hash IS NULL) orphan_daily,(SELECT COUNT(*) FROM asc_usage_years y LEFT JOIN asc_usage_subjects s USING(actor_hash) WHERE s.actor_hash IS NULL) orphan_yearly FROM asc_usage_days;

-- history
SELECT (SELECT COUNT(*) FROM asc_usage_subjects WHERE first_seen_unix>last_seen_unix OR total_seconds<0) invalid_subjects,
(SELECT COUNT(*) FROM asc_public_leaderboard_avatars v LEFT JOIN asc_public_leaderboard_ids i USING(actor_hash) WHERE i.actor_hash IS NULL) avatar_without_mask,
(SELECT COUNT(*) FROM asc_usage_live_sessions l LEFT JOIN asc_usage_subjects s USING(actor_hash) WHERE s.actor_hash IS NULL) orphan_live,
(SELECT COUNT(*) FROM asc_usage_subjects WHERE leaderboard_consent=1 AND (username IS NULL OR display_name IS NULL)) participants_missing_names,
(SELECT COUNT(*) FROM asc_usage_subjects WHERE leaderboard_consent=0 AND (username IS NOT NULL OR display_name IS NOT NULL)) opted_out_with_names,
(SELECT COUNT(*) FROM asc_usage_subjects s WHERE leaderboard_consent=1 AND NOT EXISTS (SELECT 1 FROM asc_usage_days d WHERE d.actor_hash=s.actor_hash)) missing_daily,
(SELECT COUNT(*) FROM asc_usage_subjects WHERE typeof(total_seconds)<>'integer') invalid_usage_type;

