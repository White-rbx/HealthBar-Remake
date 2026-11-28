// The independent staging Worker uses the provisioning handler until the
// operator enables the Passkey rollout. It never serves password-based login.
import locked, {EDGE_QA_ORIGIN} from './eslogin-independent-edge-qa.mjs';
import {createAccountWorker} from './worker.mjs';
import {accountSecurityEnabled,purgeExpiredAccounts} from './account-security.mjs';

export const ISOLATED_ESLOGIN_ORIGIN = EDGE_QA_ORIGIN;

export function createIsolatedESLoginCandidate() {
 const accounts = createAccountWorker({origin: EDGE_QA_ORIGIN});
 return {
  async scheduled(event,env) {
   if(!accountSecurityEnabled(env)||env.ASC_ACCOUNT_LAUNCH_STATE!=='isolated-test-enabled'||
      env.ASC_ACCOUNT_DELETION_CRON!=='isolated-qa-enabled'||event.cron!=='*/15 * * * *')return;
   await purgeExpiredAccounts(env.ACCOUNT_DB,env.ACCOUNT_TOTP_KEY,Math.floor(Date.now()/1000));
  },
  fetch(request, env) {
   if (env.ASC_ACCOUNT_MODE !== 'isolated-qa' ||
       env.ASC_ACCOUNT_AUTH_MODE !== 'passkey' ||
       env.ASC_ACCOUNT_LAUNCH_STATE !== 'isolated-test-enabled') {
    return locked.fetch(request);
   }
   return accounts.fetch(request, env);
  },
 };
}

export default createIsolatedESLoginCandidate();
