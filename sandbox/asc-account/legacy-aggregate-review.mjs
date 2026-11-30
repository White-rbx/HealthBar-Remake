// Reconcile selection and timing evidence without loading any participant-level data.
const counters={
 population:['subjects','opted_in','opted_out','current_visible','former_candidates','history_unknown','current_zero',
  'candidate_zero','current_seconds','candidate_seconds','orphan_masks'],
 totals:['n','lifetime_seconds','daily_seconds','yearly_seconds','lifetime_gt_day','lifetime_lt_day','lifetime_gt_year',
  'lifetime_lt_year','day_gt_year','day_lt_year','missing_daily_seconds','excess_daily_seconds','min_gap_seconds',
  'max_gap_seconds','current_with_daily_gap','gaps_year_matches_lifetime','gaps_year_matches_daily'],
 dates:['daily_rows','daily_subjects','first_day','last_day','zero_day_rows','negative_day_rows','credited_daily_subjects',
  'orphan_daily','orphan_yearly'],
 history:['invalid_subjects','avatar_without_mask','orphan_live','participants_missing_names','opted_out_with_names',
  'missing_daily','invalid_usage_type'],
};
const count=n=>Number.isSafeInteger(n)&&n>=0;
function record(value,fields){
 if(!value||typeof value!=='object'||Array.isArray(value)||Object.keys(value).length!==fields.length||
    !fields.every(k=>Object.hasOwn(value,k)))throw Error('Invalid aggregate fields');
 return value;
}
function validDay(day){
 return typeof day==='string'&&/^\d{4}-\d\d-\d\d$/.test(day)&&
  Number.isFinite(Date.parse(day))&&new Date(day).toISOString().slice(0,10)===day;
}
function limit(condition){
 if(!condition)throw Error('Aggregate consistency check failed');
}

export function reconcileAggregate(input){
 const manifest=record(input,['schemaVersion','source','approval','checks']);
 limit(manifest.schemaVersion===1);
 const source=record(manifest.source,['worker','database','auditDate','legacyDayZone']);
 limit(source.worker==='arcscriptcenter-api'&&source.database==='arcscriptcenter-db'&&
  source.legacyDayZone==='Asia/Bangkok'&&validDay(source.auditDate));
 const approval=record(manifest.approval,['cutoffUtc','exclusionSetRef','historyRef','ownershipReviewRef']);
 // This format attests to a read-only audit, and does not accept rollout approvals.
 limit(Object.values(approval).every(v=>v===null));
 const checks=record(manifest.checks,Object.keys(counters));
 for(const [group,fields] of Object.entries(counters)){
  const row=record(checks[group],['rows_written','changed_db','result']);
  limit(row.rows_written===0&&row.changed_db===false);
  const values=record(row.result,fields);
  for(const field of fields){
   const v=values[field];
   limit(field.endsWith('_day')&&group==='dates'?validDay(v):
    field==='min_gap_seconds'||field==='max_gap_seconds'?v===null||count(v):count(v));
  }
 }
 const {population:{result:p},totals:{result:t},dates:{result:d},history:{result:h}}=checks;
 limit(p.subjects===p.opted_in+p.opted_out&&p.opted_out===p.former_candidates+p.history_unknown&&
  p.current_visible<=p.opted_in&&p.current_zero<=p.opted_in&&p.candidate_zero>=p.current_zero&&
  p.candidate_zero<=p.opted_in+p.former_candidates&&p.candidate_seconds>=p.current_seconds&&
  t.n===p.subjects&&p.candidate_seconds<=t.lifetime_seconds);
 limit(t.lifetime_seconds-t.daily_seconds===t.missing_daily_seconds-t.excess_daily_seconds&&
  t.lifetime_gt_day+t.lifetime_lt_day<=t.n&&t.lifetime_gt_year+t.lifetime_lt_year<=t.n&&
  t.day_gt_year+t.day_lt_year<=t.n&&t.current_with_daily_gap<=Math.min(t.lifetime_gt_day,p.opted_in)&&
  t.gaps_year_matches_daily+t.gaps_year_matches_lifetime<=t.lifetime_gt_day&&
  ((t.lifetime_gt_day===0&&t.min_gap_seconds===null&&t.max_gap_seconds===null)||
   (t.lifetime_gt_day>0&&t.min_gap_seconds>0&&t.max_gap_seconds>=t.min_gap_seconds&&
    t.missing_daily_seconds>=t.min_gap_seconds*t.lifetime_gt_day&&t.missing_daily_seconds<=t.max_gap_seconds*t.lifetime_gt_day)));
 limit(d.first_day<=d.last_day&&d.daily_subjects<=d.daily_rows&&d.zero_day_rows+d.negative_day_rows<=d.daily_rows&&
  d.credited_daily_subjects<=d.daily_subjects&&d.orphan_daily<=d.daily_rows&&h.missing_daily<=p.opted_in);
 return {
  mode:'aggregate_only',confirmedEligible:null,
  population:{usageSubjects:p.subjects,currentParticipants:p.opted_in,currentPublicRoster:p.current_visible,
   retainedMarkerCandidates:p.former_candidates,withoutParticipationEvidence:p.history_unknown,
   provisionalCandidates:p.opted_in+p.former_candidates,currentOutsideTop50:Math.max(0,p.current_visible-50),
   currentZeroTime:p.current_zero,currentRecordedSeconds:p.current_seconds,candidateRecordedSeconds:p.candidate_seconds},
  usage:{lifetimeSeconds:t.lifetime_seconds,dailySeconds:t.daily_seconds,yearlySeconds:t.yearly_seconds,
   lifetimeAheadOfDaily:t.lifetime_gt_day,lifetimeBehindDaily:t.lifetime_lt_day,
   uncoveredLifetimeSeconds:t.missing_daily_seconds,yearMatchesDailyInGapCases:t.gaps_year_matches_daily,
   gapRangeSeconds:[t.min_gap_seconds,t.max_gap_seconds],sourceDayZone:source.legacyDayZone},
  holds:['cutoff_not_approved','exclusions_not_approved','historical_participation_unreconciled','ownership_not_verified'],
  rowsWritten:0,acceptedForImport:false,
 };
}
