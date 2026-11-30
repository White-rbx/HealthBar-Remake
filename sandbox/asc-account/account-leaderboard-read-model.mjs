// Offline QA read-model contract: no D1 access, routes or publication.
// Only a separately authorized and reviewed exact profile revision may enter
// this projection. Existing visibility drafts are never treated as consent.
import {projectCompactCard} from './leaderboard-visibility-candidate.mjs';
import {parseBioDraft} from './profile-bio-draft-candidate.mjs';
export function projectReviewedProfile(row,review,earned=[]){
 if(!row||!review||row.status!=='normal'||row.listed!==1||
  row.shareConsent!==true||review.decision!=='approved'||
  !Number.isSafeInteger(row.profileRevision)||row.profileRevision<1||
  review.profileRevision!==row.profileRevision||
  !row.snapshot||typeof row.snapshot!=='object'||
  !review.snapshot||typeof review.snapshot!=='object')return null;
 const fields=['nickname','profile_image','banner_image','banner_color','bio'];
 if(!fields.every(k=>Object.hasOwn(row.snapshot,k)&&Object.hasOwn(review.snapshot,k)&&
  row.snapshot[k]===review.snapshot[k]&&row[k]===row.snapshot[k]))return null;
 const bio=parseBioDraft({bio:row.bio});
 if(typeof bio!=='string'||bio!==row.bio)return null;
 const card=projectCompactCard({...row,appearance:1},earned);
 if(!card)return null;
 // No rank or duration until a separate trustworthy metric and privacy review.
 return {...card,bio};
}
