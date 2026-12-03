from pathlib import Path
from playwright.sync_api import sync_playwright
from bs4 import BeautifulSoup
import json, os
root=Path(__file__).resolve().parents[1]
from io import BytesIO
from PIL import Image
image=BytesIO();Image.new('RGB',(60,40),'#5577aa').save(image,format='PNG');test_png=image.getvalue()
mock=r'''window.__uid='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';window.__other='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';window.__user={id:__uid,email:'a@example.invalid'};window.__profile={id:__uid,display_name:'Test A',prefecture:'Nagano',avatar_url:null};window.__otherProfile={id:__other,display_name:'Test B',prefecture:'Tokyo',avatar_url:null};window.__calls=[];window.__community='cccccccc-cccc-4ccc-8ccc-cccccccccccc';window.__post='dddddddd-dddd-4ddd-8ddd-dddddddddddd';window.__db={profiles:[__profile,__otherProfile],user_settings:[{user_id:__uid,nearby_enabled:false}],afj_posts:[{id:__post,author_id:__other,body:'<b>Example post</b>',created_at:'2026-12-01T00:00:00Z'}],afj_likes:[],afj_comments:[],afj_comment_reactions:[],afj_follows:[],afj_saved:[],afj_threads:[],afj_messages:[],afj_verifications:[],afj_listings:[],afj_dating:[],stories:[],communities:[{id:__community,name:'Test community',description:'Example',category:'General',privacy:'public',owner_id:__uid}],community_members:[{community_id:__community,user_id:__uid,role:'owner',status:'approved'}],afj_room_messages:[]};window.__client={auth:{onAuthStateChange(cb){window.__emit=(event,user=__user)=>cb(event,user?{user}:null);setTimeout(()=>__emit('INITIAL_SESSION'),5)},signOut:async()=>{__emit('SIGNED_OUT',null);return {error:null}}},from(t){let filters=[],mode='select',value,one=false;const q={select:()=>q,eq:(k,v)=>{filters.push(r=>r[k]===v);return q},gt:()=>q,order:()=>q,limit:()=>q,maybeSingle:()=>{one=true;return q},single:()=>{one=true;return q},insert:v=>{mode='insert';value=v;return q},update:v=>{mode='update';value=v;return q},upsert:v=>{mode='insert';value=v;return q},delete:()=>{mode='delete';return q},then(resolve){__calls.push([t,mode,value]);const a=__db[t]||(__db[t]=[]);let out=a.filter(r=>filters.every(f=>f(r)));if(mode==='insert'){const r={id:crypto.randomUUID?.()||'mock-id',created_at:new Date().toISOString(),...(t==='afj_dating'?{dating_id:'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee'}:{}),...value};a.push(r);out=[r]}if(mode==='update')out.forEach(r=>Object.assign(r,value));if(mode==='delete')__db[t]=a.filter(r=>!out.includes(r));resolve({data:one?(out[0]||null):out,error:null})}};return q},rpc:async(n,a)=>{__calls.push([n,a]);return {data:n==='afrolink_nearby_members'||n==='afj_dating_discover'?[]:n==='afrolink_my_nearby_status'?'ready':n==='afrolink_update_my_location'?!window.__throttle:true,error:null}},storage:{from:()=>({createSignedUrl:async()=>({data:{signedUrl:''}}),getPublicUrl:path=>({data:{publicUrl:'https://mock.invalid/'+path}}),upload:async(path)=>{__calls.push(['upload',path]);return {data:{},error:window.__uploadFail?{message:'Bucket not found'}:null}},remove:async()=>({data:[],error:null})})}};window.supabase={createClient:()=>__client};window.AFROLINK_SUPABASE_URL='https://mock.invalid';window.AFROLINK_SUPABASE_ANON_KEY='mock';Object.defineProperty(window,'isSecureContext',{value:true});Object.defineProperty(navigator,'geolocation',{value:{getCurrentPosition(cb){window.__locCalls=(window.__locCalls||0)+1;cb({coords:{latitude:36.65,longitude:138.18,accuracy:20}})}}});window.__tracks=[];Object.defineProperty(navigator,'mediaDevices',{value:{async getUserMedia(constraints){window.__mediaConstraints=constraints;let track={kind:constraints.audio?'audio':'video',stop(){this.readyState='ended'},readyState:'live'};__tracks.push(track);return {getTracks:()=>[track]}}}});window.MediaStream=class{constructor(){this.tracks=[]}getTracks(){return this.tracks}getAudioTracks(){return this.tracks.filter(x=>x.kind==='audio')}getVideoTracks(){return this.tracks.filter(x=>x.kind==='video')}addTrack(t){this.tracks.push(t)}removeTrack(t){this.tracks=this.tracks.filter(x=>x!==t)}};'''
results=[]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH','/usr/bin/chromium'),headless=True,args=['--no-sandbox','--disable-dev-shm-usage']);p=b.new_page(viewport={'width':1440,'height':900});p.set_default_timeout(4000);errors=[];p.on('pageerror',lambda e:errors.append(str(e)))
 def t(n,fn):
  try: fn();results.append({'test':n,'result':'PASS'})
  except Exception as e:results.append({'test':n,'result':'FAIL','error':str(e)[:450]})
 def go(r):p.evaluate('(r)=>App.go(r)',r)
 def wait(s):p.wait_for_selector(s,state='attached')
 def check(s):assert p.evaluate(s),s
 try:
  soup=BeautifulSoup((root/'index.html').read_text(),'html.parser');scripts=soup.find_all('script');inline=[x.string or '' for x in scripts if not x.get('src')];[x.decompose() for x in scripts];p.set_content(str(soup));p.add_style_tag(content=(root/'social.css').read_text());p.evaluate('(()=>{'+mock+'})()');p.evaluate((root/'core-media.js').read_text());[p.evaluate(x) for x in inline];[p.evaluate((root/x).read_text()) for x in ['social.js','stage2.js','stage3.js','live-community.js']];p.wait_for_function('window.App2?.canRender()');wait('.s15-counts')
  t('Home uses real feed fixture and escapes body; Back hidden',lambda:check("document.querySelector('.post-copy').textContent==='<b>Example post</b>' && !document.querySelector('.post-copy b') && document.querySelector('#appBackButton').hidden"))
  def routes():
   for r in ['Discover','Messages','AfroJobs','AfroMarket','AfroBusiness','AfroDating','AfroEvents','AfroFood','Live-Community','Profile','Saved']:
    go(r);p.wait_for_function("document.querySelector('#s15content') && !document.querySelector('#s15content').textContent.includes('Loading…')");check(f"App.getPage()==='{r}' && !document.querySelector('#s15content').textContent.includes('is not a function')")
  t('Eleven persistent feature routes render',routes)
  def auth():
   go('Messages');wait('#s15inbox');p.evaluate("__emit('TOKEN_REFRESHED');__emit('SIGNED_IN')");p.wait_for_timeout(100);check("App.getPage()==='Messages' && !!document.querySelector('#s15inbox')")
  t('Token refresh preserves current route',auth)
  def nearby():
   go('Discover');wait('.nearby-discover button');p.locator('.nearby-discover button').first.click();p.wait_for_function("AfroNearby.getStatus().startsWith('Location saved')");check('__locCalls===1');p.evaluate('__throttle=true');p.locator('.nearby-discover button').filter(has_text='Update location').click();p.wait_for_function("AfroNearby.getStatus().includes('15 minutes')")
  t('Explicit location request and throttled result',nearby)
  def follow():
   p.evaluate('Social.follow(__other)');p.wait_for_function('__db.afj_follows.length===1');go('Profile');wait('.s15-profile');check("document.querySelector('.s15-profile').textContent.includes('1 Following')")
  t('Follow stored and own following count updated',follow)
  def comment():
   go('Home');wait('.s15-counts');p.evaluate('Social.comments(__post)');wait('#s15comment');p.locator('#s15comment').fill('Hello');p.evaluate("Social.emoji('s15comment','❤️')");p.evaluate('Social.sendComment(__post)');p.wait_for_function('__db.afj_comments.length===1');check("__db.afj_comments[0].body==='Hello❤️'");p.evaluate('App.close()')
  t('Comment and emoji saved',comment)
  def sharing():
   p.evaluate('Social.share(__post)');check("document.querySelector('#overlay').textContent.includes('Repost to AfroLinkJP') && document.querySelector('#overlay').textContent.includes('Send in a message')");p.evaluate('App.close()')
  t('Share opens internal/external choices',sharing)
  def listings():
   go('AfroJobs');wait('.s15-market-head');check("document.querySelector('#main').textContent.includes('Apply to publish') && !document.querySelector('#main').textContent.includes('Create listing')")
  t('Unverified job publisher cannot access create UI',listings)
  def dating():
   go('AfroDating');wait('.s15-dating-hero');check("document.querySelector('#main').textContent.includes('off by default')");p.evaluate('Social.datingForm()');wait('#s15adult');check("!document.querySelector('#s15adult').checked && !!document.querySelector('#s15datingphoto')");p.evaluate('App.close()')
  t('Dating opt-in and separate photo',dating)
  def mic():
   go('Live-Community');wait('.s15-community');p.evaluate('Social.enterRoom(__community)');wait('#s15mic');p.evaluate("Social.toggleTrack('audio')");p.wait_for_function("document.querySelector('#s15mic').textContent.includes('on (local)')");check('__mediaConstraints.audio===true && __mediaConstraints.video===false');go('Discover');check("__tracks.every(t=>t.readyState==='ended')")
  t('Audio-only permission and track cleanup',mic)
  def photos():
   go('Account');wait('#s2Avatar');p.locator('#s2Name').fill('Unsaved draft');p.locator('#s2Avatar').set_input_files({'name':'avatar.png','mimeType':'image/png','buffer':test_png});p.wait_for_function("document.querySelector('#photo-status-avatar').textContent==='Saved successfully.'");check("__db.profiles[0].avatar_url.includes('/avatar-') && App2.getProfile().avatar_url===__db.profiles[0].avatar_url && document.querySelector('#s2Name').value==='Unsaved draft'");p.locator('#s2Cover').set_input_files({'name':'cover.png','mimeType':'image/png','buffer':test_png});p.wait_for_function("document.querySelector('#photo-status-cover').textContent==='Saved successfully.'");check("__db.profiles[0].cover_url.includes('/cover-')");p.evaluate('__uploadFail=true');p.locator('#s2Avatar').set_input_files({'name':'bad.png','mimeType':'image/png','buffer':test_png});p.wait_for_function("document.querySelector('#photo-status-avatar').textContent.includes('Bucket not found')");check("document.querySelector('#photo-status-avatar').dataset.error==='true' && __db.profiles[0].avatar_url.includes('/avatar-')");p.evaluate('__uploadFail=false');go('Profile');wait('.v16-profile-hero');check("document.querySelector('.v16-cover').style.backgroundImage.includes('/cover-')")
  t('File selection auto-saves both photos; failure preserves saved photo and draft',photos)
  def picker():
   go('Home');wait('.v16-home-hero');p.evaluate('Social.compose()');wait('.v16-emoji');check("!document.querySelector('.v16-emoji').open");p.locator('.v16-emoji summary').click();check("document.querySelector('.v16-emoji').open");p.locator('.v16-emoji-pop button').first.click();check("document.querySelector('#s15body').value==='❤️' && !document.querySelector('.v16-emoji').open");p.evaluate('App.close()');p.evaluate('Social.comments(__post)');wait('#s15comment');check("[...document.querySelectorAll('.v16-emoji')].every(x=>!x.open)");p.evaluate('App.close()')
  t('Composer and comment emoji choices are hidden until requested',picker)
  def datingnew():
   go('AfroDating');wait('.v16-dating-hero');check("document.querySelectorAll('.v16-dating-slides img').length===3");p.locator('.v16-slide-toggle').click();check("document.querySelector('.v16-dating-hero').classList.contains('is-paused')");p.evaluate('Social.datingForm()');wait('#s15alias');p.locator('#s15alias').fill('Test Alias');p.locator('#s15age').fill('29');p.locator('[data-interest="Travel"]').click();p.locator('[data-interest="Cooking"]').click();check("document.querySelector('#s15interests').value==='Travel, Cooking'");p.locator('#s15adult').check();p.locator('button').filter(has_text='Save and activate').click();p.wait_for_function("__db.afj_dating[0]?.enabled===true && !!document.querySelector('.v16-dating-hero') && document.querySelector('.v16-dating-hero').textContent.includes('My dating profile')");check("__db.afj_dating[0].interests==='Travel, Cooking'");p.evaluate('Social.viewDating()');wait('.v16-date-form');check("document.querySelector('.v16-date-form').textContent.includes('Test Alias') && document.querySelector('.v16-date-form').textContent.includes('Cooking')");p.evaluate('App.close()')
  t('Dating carousel pause, selectable interests persisted and saved profile preview',datingnew)
  def mobile():
   p.set_viewport_size({'width':390,'height':844});go('Account');wait('.v16-editor');check("document.querySelector('.v16-editor').scrollWidth<=document.querySelector('.v16-editor').clientWidth+2");go('AfroDating');wait('.v16-dating-hero');check("document.querySelector('.v16-dating-hero').scrollWidth<=document.querySelector('.v16-dating-hero').clientWidth+2");p.set_viewport_size({'width':1440,'height':900})
  t('Responsive profile and dating fit mobile viewport',mobile)
  t('No uncaught browser errors',lambda: (_ for _ in ()).throw(AssertionError(errors)) if errors else None)
 except Exception as e:results.append({'test':'Fixture startup','result':'BLOCKED','error':str(e)[:600]})
 b.close()
print(json.dumps(results,indent=2));(root/'QA-RESULTS-v0.17-regression.json').write_text(json.dumps(results,indent=2))
