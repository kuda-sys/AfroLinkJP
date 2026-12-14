from pathlib import Path
from playwright.sync_api import sync_playwright
from bs4 import BeautifulSoup
import json, os
root=Path(__file__).resolve().parents[1]
from io import BytesIO
from PIL import Image
image=BytesIO();Image.new('RGB',(60,40),'#5577aa').save(image,format='PNG');test_png=image.getvalue()
mock=r'''window.__uid='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';window.__other='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';window.__user={id:__uid,email:'a@example.invalid'};window.__profile={id:__uid,display_name:'Test A',prefecture:'Nagano',avatar_url:null};window.__otherProfile={id:__other,display_name:'Test B',prefecture:'Tokyo',avatar_url:null};window.__calls=[];window.__community='cccccccc-cccc-4ccc-8ccc-cccccccccccc';window.__post='dddddddd-dddd-4ddd-8ddd-dddddddddddd';window.__db={profiles:[__profile,__otherProfile],user_settings:[{user_id:__uid,nearby_enabled:false}],afj_posts:[{id:__post,author_id:__other,body:'<b>Example post</b>',created_at:'2026-12-01T00:00:00Z'}],afj_likes:[],afj_comments:[],afj_comment_reactions:[],afj_follows:[],afj_saved:[],afj_threads:[],afj_messages:[],afj_verifications:[],afj_listings:[],afj_dating:[],stories:[],communities:[{id:__community,name:'Test community',description:'Example',category:'General',privacy:'public',owner_id:__uid}],community_members:[{community_id:__community,user_id:__uid,role:'owner',status:'approved'}],afj_room_messages:[]};window.__client={auth:{onAuthStateChange(cb){window.__emit=(event,user=__user)=>cb(event,user?{user}:null);setTimeout(()=>__emit('INITIAL_SESSION'),5)},signOut:async()=>{__emit('SIGNED_OUT',null);return {error:null}}},from(t){let filters=[],mode='select',value,one=false;const q={select:()=>q,eq:(k,v)=>{filters.push(r=>r[k]===v);return q},gt:()=>q,neq:(k,v)=>{filters.push(r=>r[k]!==v);return q},is:(k,v)=>{filters.push(r=>(r[k]??null)===v);return q},in:(k,v)=>{filters.push(r=>v.includes(r[k]));return q},order:()=>q,limit:()=>q,range:()=>q,or:(expr)=>{const ids=[...expr.matchAll(/(?:sender_id|recipient_id)\.eq\.([0-9a-f-]+)/g)].map(x=>x[1]);filters.push(r=>ids.includes(r.sender_id)&&ids.includes(r.recipient_id));return q},maybeSingle:()=>{one=true;return q},single:()=>{one=true;return q},insert:v=>{mode='insert';value=v;return q},update:v=>{mode='update';value=v;return q},upsert:v=>{mode='insert';value=v;return q},delete:()=>{mode='delete';return q},then(resolve){__calls.push([t,mode,value]);const a=__db[t]||(__db[t]=[]);let out=a.filter(r=>filters.every(f=>f(r)));if(mode==='insert'){const r={id:crypto.randomUUID?.()||'mock-id',created_at:new Date().toISOString(),...(t==='afj_dating'?{dating_id:'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee'}:{}),...value};a.push(r);out=[r]}if(mode==='update')out.forEach(r=>Object.assign(r,value));if(mode==='delete')__db[t]=a.filter(r=>!out.includes(r));resolve({data:one?(out[0]||null):out,error:null})}};return q},rpc:async(n,a)=>{__calls.push([n,a]);if(n==='afrolink_nearby_members_v24')return {data:window.__nearbyRows||[],error:null};if(n==='afrolink_set_nearby_visibility_v24'){Object.assign(__db.user_settings[0],{nearby_enabled:a.p_enabled,nearby_extended_visibility:a.p_enabled});return {data:true,error:null}};if(n==='afj_live_room'){const action=a.p_action;if(action==='status')return {data:{active:!!window.__livePeer,count:window.__livePeer?1:0},error:null};if(action==='start'||action==='join')window.__livePeer=a.p_peer;if(action==='leave'||action==='end'){window.__livePeer=null;return {data:{active:false},error:null}}return {data:{active:true,host:__uid,peers:[{id:__livePeer,user_id:__uid,name:'Test A',audio:!!a.p_audio,video:!!a.p_video}],signals:[]},error:null}};if(n==='afj_dating_directory')return {data:window.__datingPeers||[],error:null};if(n==='afj_dating_public_profile')return {data:(window.__datingPeers||[]).filter(x=>x.dating_id===a.p_id),error:null};return {data:n==='afrolink_nearby_members'||n==='afj_dating_discover'||n==='afj_dating_directory'?[]:n==='afrolink_my_nearby_status'?'ready':n==='afrolink_update_my_location'?!window.__throttle:true,error:null}},storage:{from:()=>({createSignedUrl:async(path)=>({data:{signedUrl:path?'https://mock.invalid/'+path:''}}),getPublicUrl:path=>({data:{publicUrl:'https://mock.invalid/'+path}}),upload:async(path)=>{__calls.push(['upload',path]);return {data:{},error:window.__uploadFail?{message:'Bucket not found'}:null}},remove:async()=>({data:[],error:null})})}};window.supabase={createClient:()=>__client};window.AFROLINK_SUPABASE_URL='https://mock.invalid';window.AFROLINK_SUPABASE_ANON_KEY='mock';crypto.randomUUID=crypto.randomUUID||(()=>Array.from(crypto.getRandomValues(new Uint8Array(16)),x=>x.toString(16).padStart(2,'0')).join(''));Object.defineProperty(window,'isSecureContext',{value:true});Object.defineProperty(navigator,'geolocation',{value:{getCurrentPosition(cb){window.__locCalls=(window.__locCalls||0)+1;cb({coords:{latitude:36.65,longitude:138.18,accuracy:20}})}}});window.__tracks=[];Object.defineProperty(navigator,'mediaDevices',{value:{async getUserMedia(constraints){window.__mediaConstraints=constraints;let track={kind:constraints.audio?'audio':'video',stop(){this.readyState='ended'},readyState:'live'};__tracks.push(track);return {getTracks:()=>[track]}}}});window.MediaStream=class{constructor(){this.tracks=[]}getTracks(){return this.tracks}getAudioTracks(){return this.tracks.filter(x=>x.kind==='audio')}getVideoTracks(){return this.tracks.filter(x=>x.kind==='video')}addTrack(t){this.tracks.push(t)}removeTrack(t){this.tracks=this.tracks.filter(x=>x!==t)}};'''
results=[]

with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox','--disable-dev-shm-usage'])
 p=b.new_page(viewport={'width':390,'height':844});p.set_default_timeout(2500)
 errors=[];p.on('pageerror',lambda e:errors.append(str(e)))
 import tempfile, subprocess
 with tempfile.TemporaryDirectory() as tmp:
  sample=Path(tmp)/'fixture.mp4'
  subprocess.run(['ffmpeg','-y','-f','lavfi','-i','color=c=0x3a4565:s=160x284:r=24','-t','2','-c:v','libx264','-pix_fmt','yuv420p','-movflags','+faststart',str(sample)],check=True,capture_output=True)
  video_bytes=sample.read_bytes()
 p.route('**/*',lambda route:route.fulfill(status=200,content_type='video/mp4',body=video_bytes) if route.request.url.startswith('https://mock.invalid/test') else route.abort())
 soup=BeautifulSoup((root/'index.html').read_text(),'html.parser')
 scripts=soup.find_all('script');inline=[x.string or '' for x in scripts if not x.get('src')];[x.decompose() for x in scripts]
 p.set_content(str(soup))
 for f in ['social.css','auth-theme.css','media-studio.css','live-community.css','afro-rebuild.css','video-experience.css','afro-social31.css']:p.add_style_tag(content=(root/f).read_text())
 p.evaluate('(()=>{'+mock+'})()');p.evaluate((root/'core-media.js').read_text());p.evaluate((root/'afro-design.js').read_text());[p.evaluate(x) for x in inline]
 for f in ['auth-theme.js','media-studio.js','photo-viewer.js','afro-ranking34.js','social.js','stage2.js','stage3.js','live-community.js','interaction.js','video-experience.js']:p.evaluate((root/f).read_text())
 p.wait_for_function('window.App2?.canRender()');p.wait_for_selector('.s15-counts',state='attached')
 def check(name,expr):
  try: p.wait_for_function(expr);results.append({'test':name,'result':'PASS'})
  except Exception as e:results.append({'test':name,'result':'FAIL','error':str(e)[:250]})
 check('Home composer and original real-data fixture post', "!!document.querySelector('.composer') && document.querySelector('.afj-copy p')?.textContent==='<b>Example post</b>' && !document.querySelector('.afj-copy b')")
 check('Six mobile SVG navigation buttons', "document.querySelectorAll('#mobile button svg').length===6")
 p.evaluate("Social.homeFilter('following')")
 check('Following excludes non-followed author', "!document.querySelector('.post') && document.querySelector('#s15content').textContent.includes('Follow members')")
 p.evaluate("Social.homeFilter('all');App.openNavMenu()")
 check('Menu preserves legacy routes', "document.querySelector('.afj-menu-grid').textContent.includes('AfroFood')")
 p.evaluate("App.close();__db.afj_posts[0].media_type='video';__db.afj_posts[0].media_path='test.mp4';__db.afj_posts.push({...__db.afj_posts[0],id:'video-2',media_path:'test2.mp4'},{...__db.afj_posts[0],id:'video-3',media_path:'test3.mp4'});App.go('Live-Community')")
 check('Direct video entry', "!!document.querySelector('.afj-video-overlay')")
 check('Five distinct Live navigation SVGs', "document.querySelectorAll('.afj-video-bottom button svg').length===5")
 check('Video sourced from existing posts table', "document.querySelectorAll('.afj-video-card').length===3")
 check('Actual video decode and first frame', "document.querySelector('.afj-video-card video')?.readyState>=2 && !document.querySelector('.afj-video-card video')?.paused")
 check('Only current and adjacent media have sources', "[...document.querySelectorAll('.afj-video-card video')].filter(v=>v.hasAttribute('src')).length<=2")
 p.evaluate("document.querySelector('.afj-video-actions .afj-like').click()")
 check('Like writes existing table', "__db.afj_likes.length===1")
 p.evaluate("document.querySelector('.afj-video-actions [aria-label=Comments]').click()")
 check('Comments stay over video feed', "!!document.querySelector('.afj-video-overlay') && !!document.querySelector('#overlay .modalbg')")
 p.evaluate("App.close();document.querySelector('.afj-video-bottom button[aria-label=Rooms]').click()")
 check('Rooms exit video without losing directory', "!document.querySelector('.afj-video-overlay') && !!document.querySelector('.s15-community')")
 for r in ['Messages','Discover','AfroMarket','AfroDating','Profile','Saved','AfroJobs','AfroBusiness','AfroEvents','AfroFood']:
  p.evaluate('(r)=>App.go(r)',r)
  check('Route '+r, "App.getPage()==="+json.dumps(r)+" && !!document.querySelector('#s15content') && !document.querySelector('#s15content').textContent.includes('Loading…')")

 p.evaluate("App.go('Discover')")
 check('Discover filters and people cards', "!!document.querySelector('[data-people-filter=all]') && !!document.querySelector('.afj31-person')")
 p.evaluate("Social.peopleFilter('following')")
 check('Following filter excludes nonfollowed', "!document.querySelector('.afj31-person')")
 p.evaluate("Social.peopleFilter('all');document.querySelector('#s15search').value='nonsense';Social.searchPeople()")
 check('Member search filters results', "!document.querySelector('.afj31-person')")
 p.evaluate("document.querySelector('#s15search').value='Test B';Social.searchPeople()")
 check('Member search returns matching profile', "document.querySelector('.afj31-person-info')?.textContent.includes('Test B')")
 p.evaluate("Social.profile(__other)")
 check('Profile redesigned actions and tabs', "!!document.querySelector('.afj31-profile-tabs') && document.querySelector('.afj31-profile h1')?.textContent==='Test B'")
 p.evaluate("Social.profileMediaTab('About')")
 check('About tab populated', "!!document.querySelector('.afj31-about')")
 p.evaluate("Social.profileMediaTab('Photos')")
 check('Photos empty state', "!!document.querySelector('#afjProfileTiles')")
 p.evaluate("Social.profileMediaTab('Posts')")
 check('Profile posts remain visible', "!!document.querySelector('#afjProfileContent .post')")
 p.evaluate("App.go('Home')")
 check('Home restored', "!!document.querySelector('#storyPanel')")
 p.evaluate("__db.stories=[{id:'story-1',user_id:__other,media_path:'story.png',caption:'Hello story',created_at:new Date().toISOString(),expires_at:new Date(Date.now()+3600000).toISOString(),profiles:{display_name:'Test B'}}];App.refreshStories()")
 check('Unseen story tile', "!!document.querySelector('.afj31-unseen')")
 p.evaluate("App.story(__other)")
 check('Story viewer segmented progress and controls', "!!document.querySelector('.afj31-story-progress') && !!document.querySelector('.afj31-story-next')")
 check('Seen state updates', "!!document.querySelector('.afj31-seen')")
 p.evaluate("App.toggleStoryPause()")
 check('Pause control toggles', "document.querySelector('#storyPauseButton')?.textContent.includes('Resume')")
 p.evaluate("App.storyStep(1)")
 check('Last story closes', "!document.body.classList.contains('afj31-story-open')")
 p.evaluate("__db.afj_notifications=[{id:'notice-1',recipient:__uid,actor:__other,target:__post,kind:'like',created_at:new Date().toISOString(),read_at:null},{id:'notice-2',recipient:__uid,actor:__other,target:__post,kind:'comment',created_at:new Date().toISOString(),read_at:new Date().toISOString()}];App.go('Notifications')")
 check('Notification groups and badges', "document.querySelectorAll('.afj-notice').length===2 && document.querySelector('.notification-btn')?.getAttribute('aria-label').includes('1 unread')")
 p.evaluate("document.querySelector('[data-notice-filter=unread]').click()")
 check('Unread notifications filter', "document.querySelectorAll('.afj-notice').length===1")
 p.evaluate("document.querySelector('#afjMarkAll').click()")
 check('Mark all read updates backend and badge', "__db.afj_notifications.every(n=>!!n.read_at) && !document.querySelector('.notification-btn').classList.contains('has-unread')")
 check('No uncaught browser errors', 'true')
 if errors:results[-1]={'test':'No uncaught browser errors','result':'FAIL','errors':errors}
 b.close()
print(json.dumps(results,indent=2))
(root/'QA-RESULTS-v0.31.json').write_text(json.dumps(results,indent=2))
