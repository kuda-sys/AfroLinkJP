from pathlib import Path
from playwright.sync_api import sync_playwright
from bs4 import BeautifulSoup
import json,re
root=Path(__file__).resolve().parents[1]
old=(root/'tests/v016_browser.py').read_text();mock=old.split("mock=r'''",1)[1].split("'''",1)[0]
extra='''Object.assign(__client.auth,{onAuthStateChange(cb){window.__emit=(event,user=null)=>cb(event,user?{user}:null);setTimeout(()=>__emit('INITIAL_SESSION'),5)},signUp:async a=>{__calls.push(['signup',a.email]);return {data:{user:__user,session:null}}},verifyOtp:async a=>{__calls.push(['verifyOtp',a]);if(a.token!=='123456')return {error:{message:'Invalid code'}};__emit('SIGNED_IN',__user);return {data:{session:{user:__user}}}},resend:async a=>{__calls.push(['resend',a]);return {data:{}}},resetPasswordForEmail:async (e,a)=>{__calls.push(['reset',e,a]);return {data:{}}},updateUser:async a=>{__calls.push(['update',!!a.password]);return {data:{}}}});'''
results=[]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox','--disable-dev-shm-usage']);p=b.new_page();p.set_default_timeout(4000)
 def setup():
  soup=BeautifulSoup((root/'index.html').read_text(),'html.parser');scripts=soup.find_all('script');inline=[x.string or '' for x in scripts if not x.get('src')];[x.decompose() for x in scripts];p.set_content(str(soup));p.evaluate('(()=>{'+mock+extra+'})()');p.evaluate((root/'core-media.js').read_text());[p.evaluate(x) for x in inline];[p.evaluate((root/x).read_text()) for x in ['social.js','stage2.js','stage3.js','live-community.js']];p.wait_for_timeout(100)
 def t(n,fn):
  try:fn();results.append({'test':n,'result':'PASS'})
  except Exception as e:results.append({'test':n,'result':'FAIL','error':str(e)[:400]})
 def signup():
  setup();p.get_by_role('button',name='Create an account').click();
  for name,v in {'display_name':'Fixture','country_of_origin':'Zimbabwe','prefecture':'Nagano','email':'test@example.invalid','password':'pass1234','confirm_password':'pass1234'}.items():p.locator(f'input[name={name}]').fill(v)
  p.get_by_role('button',name='Create account',exact=True).click();p.get_by_role('heading',name='Confirm your email').wait_for();assert p.locator('input[name=email]').input_value()=='test@example.invalid'
  p.get_by_role('button',name='Resend confirmation').click();p.wait_for_function("__calls.some(x=>x[0]==='resend')");p.locator('input[name=token]').fill('999999');p.get_by_role('button',name='Verify email').click();p.get_by_text('Invalid code',exact=True).wait_for();p.locator('input[name=token]').fill('123456');p.get_by_role('button',name='Verify email').click();p.wait_for_function('App2.canRender()');assert p.evaluate("__calls.some(x=>x[0]==='verifyOtp'&&x[1].type==='email')")
 def recovery():
  global p; p.close();p=b.new_page();p.set_default_timeout(4000);setup();p.get_by_role('button',name='Forgot password?').click();p.locator('input[name=email]').fill('test@example.invalid');p.get_by_role('button',name='Send reset email').click();p.wait_for_function("__calls.some(x=>x[0]==='reset')");p.evaluate("__emit('PASSWORD_RECOVERY',__user)");p.get_by_role('heading',name='Choose a new password').wait_for();p.locator('input[name=password]').fill('newpass1234');p.locator('input[name=confirm_password]').fill('newpass1234');p.get_by_role('button',name='Update password').click();p.wait_for_function("__calls.some(x=>x[0]==='update')");p.get_by_role('heading',name='Welcome back').wait_for()
 t('Signup code screen, resend, invalid code, valid confirmation and session',signup);t('Password reset request, recovery event and password update',recovery);b.close()
print(json.dumps(results,indent=2));(root/'QA-RESULTS-v0.17-auth.json').write_text(json.dumps(results,indent=2))
