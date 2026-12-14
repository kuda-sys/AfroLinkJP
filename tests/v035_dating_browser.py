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
 p.route('**/*',lambda route:route.abort())
 soup=BeautifulSoup((root/'index.html').read_text(),'html.parser')
 scripts=soup.find_all('script');inline=[x.string or '' for x in scripts if not x.get('src')];[x.decompose() for x in scripts]
 p.set_content(str(soup))
 for f in ['social.css','auth-theme.css','media-studio.css','live-community.css','afro-rebuild.css','video-experience.css','afro-social31.css','afro-market33.css','afro-ranking34.css','afro-dating35.css']:p.add_style_tag(content=(root/f).read_text())
 p.evaluate('(()=>{'+mock+'})()');p.evaluate("Object.defineProperty(window,'localStorage',{value:{_:{},getItem(k){return this._[k]??null},setItem(k,v){this._[k]=String(v)},removeItem(k){delete this._[k]}}})");p.evaluate("""(()=>{const original=__client.from;window.__failTables=[];__client.from=function(t){const q=original.call(this,t),then=q.then;q.then=function(resolve){if(__failTables.includes(t))return resolve({data:null,error:{message:'Simulated permission error: '+t}});return then.call(q,resolve)};return q};const orig=__client.storage.from;__client.storage.from=function(b){const a=orig.call(this,b);const f=a.createSignedUrl;a.createSignedUrl=async path=>{if(path==='broken.jpg')throw Error('Simulated media failure');return f(path)};return a}})()""");p.evaluate((root/'core-media.js').read_text());p.evaluate((root/'afro-design.js').read_text());[p.evaluate(x) for x in inline]
 for f in ['auth-theme.js','media-studio.js','photo-viewer.js','afro-ranking34.js','social.js','stage2.js','stage3.js','live-community.js','interaction.js','video-experience.js']:p.evaluate((root/f).read_text())
 p.wait_for_function('window.App2?.canRender()');p.wait_for_selector('.s15-counts',state='attached')
 def check(name,expr):
  try: p.wait_for_function(expr);results.append({'test':name,'result':'PASS'})
  except Exception as e:results.append({'test':name,'result':'FAIL','error':str(e)[:250]})



 p.evaluate("""(()=>{const mine='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';__db.afj_dating=[{user_id:__uid,dating_id:mine,enabled:true,alias:'Me',age:30}];window.__datingPeers=[{dating_id:'11111111-1111-4111-8111-111111111111',alias:'Maya',age:29,gender:'Woman',bio:'Travel',interests:'Music, Travel',compatible:true,interested:false,mutual:false},{dating_id:'22222222-2222-4222-8222-222222222222',alias:'Alex',age:30,gender:'Man',bio:'Cooking',interests:'Food',compatible:false,interested:false,mutual:false}];const rpc=__client.rpc;__client.rpc=async(n,a)=>{if(n==='afj_dating_directory')return {data:a.p_offset?[]:__datingPeers.map(x=>({...x,interested:!!(__db.afj_dating_interests||[]).find(y=>y.target_id===x.dating_id),mutual:x.alias==='Maya'&&!!(__db.afj_dating_interests||[]).find(y=>y.target_id===x.dating_id)})),error:null};return rpc(n,a)}})();App.go('AfroDating')""")
 check('Suggested filter respects compatibility',"document.querySelectorAll('.afj35-card').length===1 && document.querySelector('.afj35-card').textContent.includes('Maya')")
 p.get_by_role('button',name='Everyone',exact=True).click()
 check('Everyone displays both',"document.querySelectorAll('.afj35-card').length===2")
 p.get_by_role('button',name='Pass Maya',exact=True).click()
 check('Pass hides without database write',"document.querySelectorAll('.afj35-card').length===1 && !(__db.afj_dating_interests||[]).length")
 p.get_by_role('button',name='Undo pass',exact=True).click()
 check('Undo pass restores card',"document.querySelectorAll('.afj35-card').length===2")
 p.get_by_role('button',name='Single card',exact=True).click()
 check('Single card optional',"document.querySelectorAll('.afj35-card').length===1")
 p.get_by_role('button',name='Like Maya',exact=True).click()
 check('Like saved via existing interest table',"__db.afj_dating_interests?.length===1")
 check('Mutual confirmation displayed',"document.body.textContent.includes(\"It's a match!\")")
 p.get_by_role('button',name='Keep discovering',exact=True).click()
 p.get_by_role('button',name='Matches',exact=True).click()
 check('Matches uses server mutual flag',"document.querySelectorAll('.afj35-card').length===1 && document.querySelector('.afj35-card').textContent.includes('Maya')")
 check('Match message action exists',"!!document.querySelector('.afj35-message')")
 p.get_by_role('button',name='Sent likes',exact=True).click()
 check('Sent likes visible',"document.querySelectorAll('.afj35-card').length===1 && document.querySelector('.afj35-card').textContent.includes('Remove like')")
 p.get_by_role('button',name='Remove like',exact=True).click()
 check('Remove like persists',"!__db.afj_dating_interests.length")
 p.evaluate("App.go('Home')")
 check('Home feed still displays',"document.querySelector('.post')?.textContent.includes('Example post')")
 p.evaluate("App.go('Live-Community')")
 check('Live navigation remains',"document.querySelector('.afj-video-bottom')?.textContent.includes('Rooms')")
 results.append({'test':'No uncaught browser errors','result':'FAIL' if errors else 'PASS','errors':errors})
 b.close()
print(json.dumps(results,indent=2))
(root/'QA-RESULTS-v0.35-browser.json').write_text(json.dumps(results,indent=2))
