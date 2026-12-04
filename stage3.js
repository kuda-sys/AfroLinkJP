/* v0.25 Nearby Discovery: standard 12-hour visibility, foreground only, location opt-in. */
(()=>{
 const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
 const client=()=>window.App2?.getClient?.();
 let user=null,enabled=false,busy=false,epoch=0,rows=[],status='',timer=null,lastTick=0,lastSaved=0,receivedAt=0;
 const btn=(action,label)=>`<button type="button" class="soft nearby-action" ${busy?'disabled':''} onclick="AfroNearby.${action}()">${label}</button>`;
 const age=r=>Math.max(0,Number(r.location_age_minutes)+Math.floor(Math.max(0,Date.now()-receivedAt)/60000));
 function ageLabel(n){if(n<1)return 'Just now';if(n<60)return `${n} minute${n===1?'':'s'} ago`;const h=Math.floor(n/60);return `${h} hour${h===1?'':'s'} ago`}
 const ageMarkup=r=>{const n=age(r);return `<span class="nearby-age${n<1?' nearby-fresh':''}" title="Last successful location update, not online status">${ageLabel(n)}</span>`};
 const avatar=r=>`<img class="nearby-avatar" src="${esc(window.AfroMedia.safe(r.avatar_url)||window.AfroMedia.fallback)}" alt="" loading="lazy">`;
 function paint(){
  const visible=enabled?rows.filter(r=>Number.isFinite(age(r))&&age(r)<720):[];
  const empty=`<p class="nearby-status">${enabled?(busy?'Looking for nearby members…':'No nearby members to show.'):'Nearby Discovery is off. Enable it in Settings → Privacy → Location.'}</p>`;
  const list=visible.length?visible.map(r=>`<div class="nearby-person">${avatar(r)}<div class="grow"><button type="button" class="s15-link" data-nearby-member="${esc(r.member_id)}"><b>${esc(r.display_name||'Member')}</b></button><div class="muted">${esc(r.country_of_origin||'African community')} · ${esc(r.prefecture||'Japan')}</div>${ageMarkup(r)}</div><span class="nearby-distance">${esc(r.distance_band)}</span></div>`).join(''):empty;
  const tiles=visible.length?visible.map(r=>`<button type="button" class="nearby-tile" data-nearby-member="${esc(r.member_id)}" aria-label="View ${esc(r.display_name||'Member')}, ${esc(r.distance_band)}, last location ${ageLabel(age(r))}">${avatar(r)}<span class="nearby-name">${esc(r.display_name||'Member')}</span><span class="nearby-distance">${esc(r.distance_band)}</span>${ageMarkup(r)}</button>`).join(''):empty;
  document.querySelectorAll('[data-nearby-panel]').forEach(el=>{const html=el.dataset.nearbyPanel==='carousel'?tiles:list;if(el._nearbyMarkup!==html){const left=el.scrollLeft;el.innerHTML=html;el._nearbyMarkup=html;el.scrollLeft=left}});
  document.querySelectorAll('[data-nearby-settings]').forEach(el=>{const html=`<p>Nearby Discovery is <b>${enabled?'on':'off'}</b>. When enabled, AfroLinkJP updates your location and searches within 100 km about once a minute while the app is visible. Other eligible members see approximate distance bands and elapsed time since your last location update, not your exact coordinates or online status. Your last known location can remain discoverable for up to 12 hours even after closing the app. No travel history is stored. Turning this off deletes your saved location.</p><p><b>Standard visibility: 12 hours</b> after the last successful update.</p><p class="nearby-status" role="status">${esc(status||'')}</p>${lastSaved?`<p class="muted">Last saved in this session: ${esc(new Date(lastSaved).toLocaleTimeString())}</p>`:''}<div class="s15-actions">${enabled?btn('updateLocation','Update location')+btn('refresh','Refresh members')+btn('disable','Turn off Nearby Discovery'):btn('enable','Enable & request location')}</div>`;if(el._nearbyMarkup!==html){el.innerHTML=html;el._nearbyMarkup=html}});
 }
 document.addEventListener('click',e=>{const b=e.target.closest?.('[data-nearby-member]');if(b&&enabled&&user&&rows.some(r=>r.member_id===b.dataset.nearbyMember&&age(r)<720))window.Social?.profile(b.dataset.nearbyMember)});
 function position(){return new Promise((resolve,reject)=>{if(!window.isSecureContext)return reject(Error('Open AfroLinkJP over HTTPS or localhost to use location.'));if(!navigator.geolocation)return reject(Error('Location is not supported by this browser.'));navigator.geolocation.getCurrentPosition(resolve,reject,{enableHighAccuracy:false,maximumAge:0,timeout:25000})})}
 function stop(){clearInterval(timer);timer=null}
 function start(){stop();if(enabled&&user&&!document.hidden)timer=setInterval(()=>{if(!document.hidden&&enabled)operation('auto')},60000)}
 function explain(e){return e.code===1?'Location permission denied. Allow location in your browser and device settings, then try again.':e.code===2?'Device location unavailable.':e.code===3?'Location request timed out.':/afrolink_.*v24|schema cache/i.test(e.message||'')?'Install the v0.25 Nearby SQL migration before using this feature.':e.message||'Nearby Discovery could not refresh.'}
 async function operation(kind){
  if(!user||!client()||busy||(kind==='auto'&&document.hidden))return;
  const ticket=epoch,c=client(),owner=user.id,current=()=>ticket===epoch&&user?.id===owner;
  busy=true;status=kind==='disable'?'Turning off…':kind==='refresh'?'Refreshing nearby members…':'Updating location…';paint();
  try{
   if(kind==='disable'){
    const r=await c.rpc('afrolink_set_nearby_visibility_v24',{p_enabled:false});if(r.error||r.data!==true)throw r.error||Error('Server did not confirm the change.');if(!current())return;
    enabled=false;rows=[];lastSaved=receivedAt=0;stop();App2.updateNearbySetting(false,false);status='Discovery disabled. Saved location deleted.';return;
   }
   if(kind!=='refresh'){
    const pos=await position();if(!current()||(kind==='auto'&&document.hidden))return;
    const {latitude,longitude,accuracy}=pos.coords;if(!Number.isFinite(latitude)||!Number.isFinite(longitude)||!Number.isFinite(accuracy)||accuracy>10000)throw Error('Location reading is too imprecise. Try another location or check device settings.');
    if(kind==='enable'&&!enabled){
     const r=await c.rpc('afrolink_set_nearby_visibility_v24',{p_enabled:true});if(r.error||r.data!==true)throw r.error||Error('Server did not confirm opt-in.');if(!current())return;enabled=true;App2.updateNearbySetting(true,true);start();
    }
    if(!enabled)return;
    const r=await c.rpc('afrolink_update_my_location',{p_latitude:latitude,p_longitude:longitude});if(!current())return;if(r.error)throw r.error;
    if(r.data===true){lastSaved=Date.now();status='Location saved.'}else if(r.data===false)status='Using your recent saved location (server update interval).';else throw Error('Server did not confirm the location update.');lastTick=Date.now();
   }
   if(!enabled||document.hidden)return;
   const r=await c.rpc('afrolink_nearby_members_v24');if(!current())return;if(r.error)throw r.error;
   receivedAt=Date.now();rows=!document.hidden&&Array.isArray(r.data)?r.data:[];if(kind==='refresh')status='Nearby members refreshed.';
  }catch(e){if(!current())return;rows=[];status=explain(e);console.warn('Nearby Discovery:',e.code||e.message)}finally{if(current()){busy=false;paint()}}
 }
 window.AfroNearby={paint,enable:()=>operation('enable'),disable:()=>operation('disable'),updateLocation:()=>operation('update'),refresh:()=>operation('refresh'),refreshPanel:paint,getStatus:()=>status};
 document.addEventListener('visibilitychange',()=>{if(document.hidden){stop();rows=[];paint()}else if(user&&enabled){start();if(Date.now()-lastTick>=55000)operation('auto');else operation('refresh')}});
 window.addEventListener('afrolink:session',e=>{epoch++;stop();busy=false;user=e.detail?.user||null;enabled=!!e.detail?.settings?.nearby_enabled;rows=[];lastSaved=lastTick=receivedAt=0;status=enabled?'Automatic location updates are on.':'Enable Nearby Discovery here if you want to appear to other opted-in members.';paint();if(user){window.App.refreshStories().catch(e=>console.warn('Stories refresh failed',e));if(enabled&&!document.hidden){start();operation('auto')}}});paint();
})();
