// Offline reconciliation only. Reads a reviewed snapshot manifest, prints aggregate counts.
import {readFileSync} from 'node:fs';
import {planLegacy} from './legacy-account.mjs';
import {reconcileAggregate} from './legacy-aggregate-review.mjs';

function reconcile({cutoff,asOf,snapshots,excluded=[]}){
 if(!Number.isSafeInteger(cutoff)||cutoff<=0||!Number.isSafeInteger(asOf)||asOf<cutoff||
  !Array.isArray(snapshots)||!Array.isArray(excluded))throw Error('Invalid reviewed manifest');
 const report={rows:snapshots.length,eligible:0,excluded:0,duplicate:0,ineligible:0,
  overlapFloor:0,nonOverlapping:0,recordedTimeMissing:0,caseConflicts:0};
 const totals=new Map(),cases=new Set(),exclude=new Set(excluded);
 for(const item of snapshots)totals.set(item.subject,(totals.get(item.subject)||0)+1);
 for(const item of snapshots){
  if(exclude.has(item.subject)){report.excluded++;continue;}
  if(totals.get(item.subject)!==1){report.duplicate++;continue;}
  const plan=/^[1-9][0-9]{0,19}$/.test(item.subject||'')&&
   item.policy_cutoff===cutoff&&item.approved===1&&typeof item.source_ref==='string'&&item.source_ref
   && planLegacy(item,item.native||{status:'normal'},cutoff,asOf);
  if(!plan){report.ineligible++;continue;}
  report.eligible++;
  if(plan.usageMerge==='overlap_floor')report.overlapFloor++;
  if(plan.usageMerge==='non_overlapping')report.nonOverlapping++;
  if(plan.usage===null)report.recordedTimeMissing++;
  for(const c of plan.cases){
   const key=c.source+':'+c.id;
   if(cases.has(key))report.caseConflicts++;
   cases.add(key);
  }
 }
 return report;
}

function synthetic(){
 const cutoff=21000*86400;
 const snapshots=Array.from({length:65},(_,i)=>({
  subject:String(10000+i),approved:1,source_ref:'synthetic-full-ledger',policy_cutoff:cutoff,
  first_participation_at:cutoff-100,revision:(i+1).toString(16).padStart(64,'0'),
  payload:JSON.stringify({participation:i===64?'feedback_only':'historical_leaderboard',status:'normal',
   usageSeconds:i===0?0:i===62?null:120,days:[],awards:[],cases:[]}),
  native:{status:'normal',usage_seconds:30,account_created_at:i<10?cutoff:cutoff-200},
 }));
 return {cutoff,asOf:cutoff+100,snapshots,excluded:[snapshots[63].subject]};
}
const [, , arg, aggregateFile]=process.argv;
const readJSON=path=>JSON.parse(readFileSync(path,'utf8'));
try{
 if(arg==='--aggregate'&&aggregateFile&&process.argv.length===4){
  process.stdout.write(JSON.stringify(reconcileAggregate(readJSON(aggregateFile)),null,2)+'\n');
 }else if(arg&&arg!=='--aggregate'&&process.argv.length===3){
  const report=reconcile(arg==='--synthetic'?synthetic():readJSON(arg));
  process.stdout.write(JSON.stringify({...report,synthetic:arg==='--synthetic'},null,2)+'\n');
  if(report.duplicate||report.caseConflicts)process.exitCode=2;
 }else{
  process.stderr.write('Pass --synthetic, --aggregate <report.json>, or the path to a reviewed private manifest.\n');
  process.exitCode=1;
 }
}catch{
 // A malformed private input must never be echoed or included in exception output.
 process.stderr.write('Legacy dry-run input could not be validated.\n');
 process.exitCode=1;
}
