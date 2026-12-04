"""Real browser WebRTC signaling and synthetic media; in-memory RPC fixture, not live Supabase. Network ICE candidates may be unavailable in restricted environments."""
from playwright.sync_api import sync_playwright
from pathlib import Path
import json, time, uuid
root=Path(__file__).resolve().parents[1]
peers={}; host=None; messages=[]; seq=0

def broker(source, args):
 global host,seq,messages
 uid=args.pop('_uid')
 action=args['p_action']; peer=args.get('p_peer');
 def response():
  return {'active':bool(host),'host':host,'count':len(peers),'peers':list(peers.values()),'signals':[m for m in messages if m['recipient']==peer]}
 if action=='status':return {'data':response()}
 if action in ('join','start'):
  if action=='start':host=uid
  peers[peer]={'id':peer,'user_id':uid,'name':uid,'audio':False,'video':False}
 elif action=='poll':
  if peer not in peers:return {'error':{'message':'Session ended'}}
  peers[peer].update(audio=args.get('p_audio',False),video=args.get('p_video',False));messages=[m for m in messages if not(m['recipient']==peer and m['id'] in args.get('p_ack',[]))]
 elif action=='signal':
  seq+=1;messages.append({'id':seq,'recipient':args['p_target'],'sender':peer,'payload':args['p_payload']});return {'data':{'active':True}}
 elif action=='leave':
  if peer in peers:
   if peers[peer]['user_id']==host:host=None;peers.clear();messages.clear()
   else:peers.pop(peer,None)
  return {'data':{'active':False}}
 return {'data':response()}
results=[]
with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox','--use-fake-device-for-media-stream','--use-fake-ui-for-media-stream','--autoplay-policy=no-user-gesture-required','--disable-dev-shm-usage'])
 pages=[];errors=[]
 try:
  for uid in ['Host','Guest']:
   p=browser.new_page(viewport={'width':1000,'height':700});p.set_default_timeout(20000);p.on('pageerror',lambda e:errors.append(str(e)));p.expose_binding('liveBroker',broker);p.set_content('<div id="room"></div>');p.evaluate('''uid=>{window.uid=uid;crypto.randomUUID=crypto.randomUUID||(()=>Array.from(crypto.getRandomValues(new Uint8Array(16)),x=>x.toString(16).padStart(2,'0')).join(''));Object.defineProperty(window,'isSecureContext',{value:true});window.App={getPage:()=> 'Live-Community'};window.AFROLINK_LIVE_ICE_SERVERS=[];window.App2={getUser:()=>({id:uid}),getClient:()=>({rpc:(n,a)=>liveBroker({...a,_uid:uid})})};window.__tracks=[];Object.defineProperty(navigator,'mediaDevices',{value:{getUserMedia:async c=>{window.__constraints=c;const s=new MediaStream();if(c.audio){const ac=new AudioContext(),osc=ac.createOscillator(),dest=ac.createMediaStreamDestination();osc.connect(dest);osc.start();await ac.resume();s.addTrack(dest.stream.getAudioTracks()[0]);window.__audio=ac}if(c.video){const cv=document.createElement('canvas');cv.width=320;cv.height=240;const x=cv.getContext('2d');x.fillStyle='red';x.fillRect(0,0,320,240);const st=cv.captureStream(10);s.addTrack(st.getVideoTracks()[0]);setInterval(()=>{x.fillStyle='rgb('+Math.floor(Math.random()*255)+',80,120)';x.fillRect(0,0,320,240)},100)}__tracks.push(...s.getTracks());return s}}});window.__pcs=[];const Real=RTCPeerConnection;window.RTCPeerConnection=class extends Real{constructor(...a){super(...a);__pcs.push(this)}}}''',uid)
   p.add_script_tag(content=(root/'live-community.js').read_text());p.evaluate("document.querySelector('#room').innerHTML=AfroLive.html();AfroLive.mount('test-community')");pages.append(p)
  a,b=pages;a.get_by_role('button',name='Start live',exact=True).click();a.wait_for_selector('#s15mic');b.get_by_role('button',name='Refresh',exact=True).click();b.get_by_role('button',name='Join live',exact=True).click();b.wait_for_selector('#s15mic');a.wait_for_function("__pcs.length===1 && __pcs[0].signalingState==='stable' && !!__pcs[0].remoteDescription && __pcs[0].iceGatheringState==='complete'",timeout=16000);b.wait_for_function("__pcs.length===1 && __pcs[0].signalingState==='stable' && !!__pcs[0].remoteDescription && __pcs[0].iceGatheringState==='complete'",timeout=16000);results.append('PASS: Two browser peers exchange actual WebRTC offer and answer through RPC fixture');
  if not all(p.evaluate("(__pcs[0].localDescription.sdp.match(/a=candidate:/g)||[]).length>0") for p in pages):
   results.append('BLOCKED: No ICE candidates in this browser environment; remote audio/video transmission not verified.');raise SystemExit(0)
  a.wait_for_function("__pcs[0].connectionState==='connected'",timeout=16000);b.wait_for_function("__pcs[0].connectionState==='connected'",timeout=16000);results.append('PASS: Two browser peers connected')
  a.locator('#s15mic').click();a.get_by_role('button',name='Mic on',exact=True).wait_for();assert a.evaluate('__constraints.video===false && __tracks[0].kind==="audio"');b.wait_for_function("async()=>[...(await __pcs[0].getStats()).values()].some(x=>x.type==='inbound-rtp'&&x.kind==='audio'&&x.bytesReceived>0)");results.append('Audio-only capture and remote inbound RTP bytes')
  a.locator('#s15cam').click();a.get_by_role('button',name='Camera on',exact=True).wait_for();b.wait_for_function("async()=>[...(await __pcs[0].getStats()).values()].some(x=>x.type==='inbound-rtp'&&x.kind==='video'&&x.framesDecoded>0)",timeout=16000);results.append('Camera can be enabled independently; guest receives decoded video')
  b.locator('#s15cam').click();b.get_by_role('button',name='Camera on',exact=True).wait_for();a.wait_for_function("async()=>[...(await __pcs[0].getStats()).values()].some(x=>x.type==='inbound-rtp'&&x.kind==='video'&&x.framesDecoded>0)",timeout=16000);results.append('Reverse video stream: guest to host')
  a.locator('#s15cam').click();a.get_by_role('button',name='Camera off',exact=True).wait_for();assert a.evaluate("__tracks.filter(x=>x.kind==='video').every(x=>x.readyState==='ended') && __tracks.some(x=>x.kind==='audio'&&x.readyState==='live')");results.append('Turning camera off stops capture without stopping microphone')
  a.get_by_role('button',name='End live',exact=True).click();b.wait_for_function("!document.querySelector('#s15cam') && __tracks.every(t=>t.readyState==='ended')");assert a.evaluate("__tracks.every(t=>t.readyState==='ended')");results.append('Host ends room and both browsers release camera/mic')
  assert not errors,errors;results.append('No uncaught browser exceptions')
 except Exception as e:
  print("DEBUG",errors,[(p.locator("body").inner_text(),p.evaluate("({pcs:__pcs.map(x=>({connection:x.connectionState,signal:x.signalingState,ice:x.iceConnectionState,gather:x.iceGatheringState,candidates:(x.localDescription?.sdp?.match(/a=candidate:/g)||[]).length,remote:!!x.remoteDescription}))})")) for p in pages]);print("BROKER",host,peers,"signals",[(m["id"],m["payload"]["type"]) for m in messages]);results.append("BLOCKED: "+str(e).splitlines()[0]);raise
 finally:
  browser.close()
  print(json.dumps(results,indent=2));(root/'QA-RESULTS-v0.23-live.json').write_text(json.dumps(results,indent=2))
