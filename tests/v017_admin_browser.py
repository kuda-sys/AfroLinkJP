from pathlib import Path
from playwright.sync_api import sync_playwright
from bs4 import BeautifulSoup
import json
root=Path(__file__).resolve().parents[1]
mock='''window.__admin=true;window.__aal='aal2';window.__calls=[];window.__uid='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';window.AFROLINK_SUPABASE_URL='https://mock.invalid';window.AFROLINK_SUPABASE_ANON_KEY='mock';window.supabase={createClient:()=>({auth:{getUser:async()=>({data:{user:{id:__uid}}}),onAuthStateChange(){},mfa:{getAuthenticatorAssuranceLevel:async()=>({data:{currentLevel:__aal}}),listFactors:async()=>({data:{totp:[{id:'factor',status:'verified'}]}}),challengeAndVerify:async()=>{__aal='aal2';return {data:{}}}},signOut:async()=>({})},rpc:async(n,a)=>{__calls.push([n,a]);return {data:n==='afj_is_admin'?__admin:n==='afj_admin_action'?null:a.p_view==='overview'?{members:42,posts:20}:a.p_view==='publishers'?[{user_id:__uid,category:'AfroMarket',organisation:'<img src=x onerror=alert(1)>',status:'pending',display_name:'Fixture'}]:[]}}})}'''
results=[]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox','--disable-dev-shm-usage']);p=b.new_page();p.set_default_timeout(3000)
 def setup(admin=True,aal='aal2'):
  soup=BeautifulSoup((root/'admin.html').read_text(),'html.parser');[x.decompose() for x in soup.find_all('script')];p.set_content(str(soup));p.evaluate(mock);p.evaluate(f'__admin={str(admin).lower()};__aal={json.dumps(aal)}');p.evaluate((root/'admin.js').read_text())
 def t(n,fn):
  try:fn();results.append({'test':n,'result':'PASS'})
  except Exception as e:results.append({'test':n,'result':'FAIL','error':str(e)[:300]})
 def deny():
  setup(False);p.get_by_text('Access denied',exact=True).wait_for();assert p.locator('#workspace').is_hidden();assert p.evaluate("!__calls.some(x=>x[0]==='afj_admin_page')")
 def mfa():
  setup(True,'aal1');p.get_by_text('Six-digit authenticator code').wait_for();assert p.locator('#workspace').is_hidden();p.locator('#gate input').fill('123456');p.get_by_role('button',name='Verify',exact=True).click();p.get_by_text('42',exact=True).wait_for()
 def action():
  setup();p.get_by_text('42',exact=True).wait_for();p.get_by_role('button',name='Publishers',exact=True).click();p.get_by_role('button',name='Approve publisher',exact=True).wait_for();assert p.locator('#results img').count()==0;p.get_by_role('button',name='Approve publisher',exact=True).click();p.locator('#reason').fill('Independent evidence reviewed');p.get_by_role('button',name='Confirm decision').click();p.wait_for_function("__calls.some(x=>x[0]==='afj_admin_action' && x[1].p_action==='approve_publisher')")
 t('Non-admin denied before any data request',deny);t('MFA gate before admin data request',mfa);t('Dashboard renders totals, escapes content, submits reasoned action',action);b.close()
print(json.dumps(results,indent=2));(root/'QA-RESULTS-v0.17-admin.json').write_text(json.dumps(results,indent=2))
