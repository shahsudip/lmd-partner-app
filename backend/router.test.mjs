import {test} from 'node:test';
import assert from 'node:assert/strict';
import {partnerRouter} from './router.mjs';
function setup(adapter={}){const routes={};const r={get:(p,...f)=>routes[p]=f,post:(p,...f)=>routes[p]=f};const noop=(q,s,n)=>n();partnerRouter({Router:()=>r,json:()=>noop,urlencoded:()=>noop},adapter,{fields:()=>noop});return routes;}
async function invoke(fn,req){let code=200,body;const res={sendStatus:n=>{code=n},status:n=>{code=n;return res},json:x=>{body=x}};await fn(req,res,e=>{if(e)throw e});return {code,body};}
test('password login rejects admin',async()=>{const r=setup({passwordSellerLogin:async()=>({role:'ADMIN',token:'x'})});assert.equal((await invoke(r['/password-login'].at(-1),{body:{email:'a',password:'b'}})).code,401)});
test('password login rejects missing fields',async()=>{const r=setup();assert.equal((await invoke(r['/password-login'].at(-1),{body:{}})).code,400)});
test('seller session rejects admin',async()=>{const r=setup({issueApprovedSellerSession:async()=>({role:'ADMIN',token:'x'})});assert.equal((await invoke(r['/seller-session'].at(-1),{partner:{}})).code,403)});
test('unverified identity rejected',async()=>{const r=setup({identity:async()=>({sub:'x',emailVerified:false})});assert.equal((await invoke(r['/session'][0],{})).code,401)});
test('incomplete submission rejected',async()=>{const r=setup();assert.equal((await invoke(r['/submit'].at(-1),{body:{}})).code,400)});
test('optional OTP disabled',async()=>{const r=setup();assert.equal((await invoke(r['/otp/send'].at(-1),{body:{}})).code,409)});
test('invalid Google token rejected by adapter',async()=>{const r=setup({mobileGoogleLogin:async()=>null});assert.equal((await invoke(r['/mobile-google'].at(-1),{body:{idToken:'bad'}})).code,401)});
