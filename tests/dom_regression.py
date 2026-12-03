from playwright.sync_api import sync_playwright
from pathlib import Path
import mimetypes,json
root=Path(__file__).resolve().parents[1]
mock='''window.__user={id:'test-a',email:'test@example.invalid',user_metadata:{display_name:"O'Neil <test>"}};window.__throttle=false;window.__profile={id:'test-a',display_name:"O'Neil <test>",prefecture:'Nagano',avatar_url:'assets/missing.png',bio:'<b>not markup</b>'};window.supabase={createClient:()=>({auth:{onAuthStateChange(cb){window.__emit=(event,user=window.__user)=>cb(event,user?{user}:null);setTimeout(()=>window.__emit('INITIAL_SESSION'),10)},signOut:async()=>{window.__emit('SIGNED_OUT',null);return {error:null}}},from(table){let q={select:()=>q,eq:()=>q,gt:()=>q,order:()=>q,limit:()=>q,maybeSingle:async()=>({data:table==='profiles'?window.__profile:{nearby_enabled:false}}),then(resolve){resolve({data:[],error:null})}};return q},rpc:async(n,a)=>({data:n==='afrolink_nearby_members'?[]:n==='afrolink_update_my_location'?!window.__throttle:true,error:null}),channel(){let q={on:()=>q,subscribe:()=>q,presenceState:()=>({}),unsubscribe:async()=>{},send:async()=>{},track:async()=>{}};return q},removeChannel:async()=>{}})};'''
results=[]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=__import__('os').environ.get('CHROMIUM_PATH') or None,headless=True,args=['--no-sandbox','--disable-dev-shm-usage','--use-fake-device-for-media-stream','--use-fake-ui-for-media-stream']);c=b.new_context(permissions=['geolocation','camera','microphone'],geolocation={'latitude':36.65,'longitude':138.18,'accuracy':20},viewport={'width':1440,'height':900});page=c.new_page();page.set_default_timeout(2500);errors=[];page.on('pageerror',lambda e:errors.append(str(e)))
 def route(r):
  if 'cdn.jsdelivr.net' in r.request.url:return r.fulfill(body=mock,content_type='application/javascript')
  if r.request.url.startswith('https://afj.test/'):
   f=root/(r.request.url.split('https://afj.test/')[1].split('?')[0] or 'index.html');return r.fulfill(path=str(f),content_type=mimetypes.guess_type(f)[0] or 'application/octet-stream') if f.is_file() else r.fulfill(status=404,body='missing')
  return r.abort()
 c.route('**/*',route)
 def t(name,fn):
  try:fn();results.append({'test':name,'result':'PASS'})
  except Exception as e:results.append({'test':name,'result':'FAIL','error':str(e)[:350]})
 def check(js):assert page.evaluate(js),js
 def go(r):page.evaluate('(r)=>App.go(r)',r)
 def has(s):assert page.locator(s).count(),s
 try:
  from bs4 import BeautifulSoup
  soup=BeautifulSoup((root/'index.html').read_text(),'html.parser');scripts=soup.find_all('script');inline=[x.string or '' for x in scripts if not x.get('src')];[x.decompose() for x in scripts];page.set_content(str(soup));page.evaluate(mock);page.evaluate("window.AFROLINK_SUPABASE_URL='https://mock.invalid';window.AFROLINK_SUPABASE_ANON_KEY='mock';Object.defineProperty(window,'isSecureContext',{value:true});Object.defineProperty(navigator,'geolocation',{value:{getCurrentPosition(cb){cb({coords:{latitude:36.65,longitude:138.18,accuracy:20}})}}});Object.defineProperty(navigator,'mediaDevices',{value:{async getUserMedia(){const c=document.createElement('canvas');return c.captureStream(1)}}});");page.evaluate((root/'core-media.js').read_text());[page.evaluate(x) for x in inline];[page.evaluate((root/x).read_text()) for x in ['stage2.js','stage3.js','live-community.js']];page.wait_for_function('window.App2?.canRender()')
  t('Home initial render and escaped identity',lambda:(has('.composer'),check("document.querySelector('.composer-prompt').textContent.includes(\"O'Neil\")")))
  t('All 15 routes render',lambda:[(go(r),check(f"App.getPage()==='{r}' && document.querySelector('#main').innerHTML.length>10")) for r in ['Home','Discover','Live-Community','Messages','AfroJobs','AfroMarket','AfroBusiness','AfroDating','AfroEvents','AfroFood','Profile','Notifications','Settings','Saved','Account']])
  def stable():
   go('Messages');page.evaluate("__emit('TOKEN_REFRESHED');__emit('SIGNED_IN')");page.wait_for_timeout(80);check("App.getPage()==='Messages' && !!document.querySelector('.messages-page')")
  t('Repeated sign-in and token refresh preserve route',stable)
  def hist():
   go('Live-Community');has('#lcxSearch');go('Discover');page.evaluate("dispatchEvent(new PopStateEvent('popstate',{state:{afj:true,page:'Live-Community'}}))");page.wait_for_timeout(80);check("App.getPage()==='Live-Community'");has('#lcxSearch');page.evaluate("dispatchEvent(new PopStateEvent('popstate',{state:{afj:true,page:'Discover'}}))");page.wait_for_timeout(80);check("App.getPage()==='Discover'")
  t('Simulated history popstate route handling',hist)
  t('Global search',lambda:(page.evaluate("App.search('Nagano')"),check("document.querySelector('#discoverSearch').value==='Nagano'")))
  def nearby():
   page.set_viewport_size({'width':390,'height':844});go('Discover');page.locator('.nearby-discover button').first.click();page.wait_for_function("AfroNearby.getStatus().startsWith('Location saved')");check("!!document.querySelector('.nearby-discover').offsetWidth");page.evaluate('__throttle=true');page.locator('.nearby-discover button').filter(has_text='Update location').click();page.wait_for_function("AfroNearby.getStatus().includes('15 minutes')")
  t('Mobile nearby and throttle feedback',nearby)
  def broken():
   go('Profile');page.evaluate("document.querySelector('.profile-large-avatar img').dispatchEvent(new Event('error'))");page.wait_for_function("document.querySelector('.profile-large-avatar img')?.dataset.mediaFailed==='true'");check("document.querySelector('.profile-large-avatar img').src.includes('afrolinkjp-app-icon')")
  t('Image fallback',broken)
  def inject():
   go('Home');page.evaluate('App.compose()');page.locator('#posttext').fill('<img src=x onerror=alert(1)>');page.evaluate('App.publish()');check("document.querySelector('.post-copy').textContent.includes('<img') && !document.querySelector('.post-copy img')");go('Messages');page.locator('#chatinput').fill('<b>unsafe</b>');page.locator('#chatinput').press('Enter');check("document.querySelector('.message-row.mine').textContent.includes('<b>unsafe</b>') && !document.querySelector('.message-row.mine b')")
  t('Post/message escaping',inject)
  def camera():
   go('Live-Community');page.locator('[data-enter]').first.click();page.locator('#lcxCamera').click();page.wait_for_function("!!document.querySelector('#lcxStage video')?.srcObject");page.evaluate("window.__tracks=[...document.querySelector('#lcxStage video').srcObject.getTracks()];document.querySelector('#lcxCamera').click()");check("document.querySelectorAll('#lcxStage video').length===1");go('Discover');check("__tracks.every(t=>t.readyState==='ended')")
  t('Camera duplication and route cleanup',camera)
  def logout():
   go('Live-Community');page.locator('[data-enter]').first.click();page.locator('#lcxCamera').click();page.wait_for_function("!!document.querySelector('#lcxStage video')?.srcObject");page.evaluate("window.__tracks=[...document.querySelector('#lcxStage video').srcObject.getTracks()];__emit('SIGNED_OUT',null)");page.wait_for_function("!App2.canRender()");check("__tracks.every(t=>t.readyState==='ended') && !document.querySelector('#authRoot').hidden")
  t('Logout stops tracks',logout)
  def second_account():
   page.evaluate("window.__profile={id:'test-b',display_name:'Second member',prefecture:'Tokyo',avatar_url:null};__emit('SIGNED_IN',{id:'test-b',email:'second@example.invalid'})");page.wait_for_function("App2.canRender() && App2.getUser()?.id==='test-b'");go('Home');check("document.querySelector('.composer-prompt').textContent.includes('Second') && !document.querySelector('.post-copy').textContent.includes('<img')");go('Messages');check("!document.querySelector('.message-row.mine')");go('Account');page.evaluate('App.refreshStories()');page.wait_for_timeout(80);check("App.getPage()==='Account' && !!document.querySelector('.profile-editor')")
  t('Second mocked account isolation and async story refresh',second_account)
  t('Invalid route falls back safely',lambda:(go('NotARealRoute'),check("App.getPage()==='Home'")))
  results.append({'test':'Browser page errors','result':'PASS' if not errors else 'FAIL','errors':errors})
 except Exception as e:results.append({'test':'Browser fixture setup','result':'BLOCKED','error':str(e)[:500]})
 b.close()
print(json.dumps(results,indent=2));(root/'QA-RESULTS.json').write_text(json.dumps(results,indent=2))
