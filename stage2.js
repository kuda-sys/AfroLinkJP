/* AfroLinkJP v0.06 — Supabase account layer */
(()=>{
 const $=id=>document.getElementById(id);
 const url=window.AFROLINK_SUPABASE_URL||'',key=window.AFROLINK_SUPABASE_ANON_KEY||'';
 const configured=!!(window.supabase&&url.startsWith('https://')&&key&&!key.includes('YOUR_'));
 let client=null,user=null,profile=null,settings=null,mode='login',message='',error='',busy=false,sessionUserId=null;
 // Detect recovery before Supabase restores its session; INITIAL_SESSION must not send recovery users home.
 const recoveryFromUrl=(()=>{const q=new URLSearchParams(location.search),h=new URLSearchParams(location.hash.replace(/^#/,'').replace(/^\?/,''));return q.get('type')==='recovery'||h.get('type')==='recovery'||q.has('code')&&q.get('type')==='recovery'})();
 let recovery=recoveryFromUrl;
 if(configured){try{client=window.supabase.createClient(url,key,{auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}})}catch(e){console.error(e)}}
 const originalGo=window.App.go;
 const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
 const safeMediaUrl=v=>{try{const u=new URL(String(v??''),location.href);return ['https:','http:'].includes(u.protocol)?u.href:''}catch(_){return ''}};
 const root=$('authRoot');
 function shell(html){root.hidden=false;root.innerHTML=`<div class="auth-shell"><section class="auth-card"><div class="auth-brand"><img src="assets/afrolinkjp-icon.svg" alt=""><strong>AfroLink<span>JP</span></strong></div>${html}</section></div>`;document.querySelector('header.top').hidden=true;document.querySelector('.layout').hidden=true;document.querySelector('.mobile').hidden=true}
 function showApp(){root.hidden=true;document.querySelector('header.top').hidden=false;document.querySelector('.layout').hidden=false;document.querySelector('.mobile').hidden=false}
 function notice(){return error?`<div class="auth-alert error">${esc(error)}</div>`:message?`<div class="auth-alert">${esc(message)}</div>`:''}
 function renderAuth(){
  if(!configured){shell(`<h1>Connect your account</h1><p class="muted">Stage 2 account services are ready to connect. Add your Supabase project details to activate registration and sign-in.</p><div class="config-warning"><b>Setup required</b><br>Edit <code>supabase-config.js</code> and add your Supabase Project URL and public publishable/anon key. Then run <code>supabase/schema.sql</code> in the Supabase SQL Editor.</div><div class="auth-form"><button class="auth-primary" onclick="App2.close()">Continue in demo mode</button></div><div class="auth-foot"><span class="auth-status">Demo mode does not save real member accounts.</span></div>`);return}
  const views={
   login:`<h1>Welcome back</h1><p class="muted">Sign in to reconnect with your community.</p><form class="auth-form" onsubmit="App2.submit(event)"><label>Email address<input name="email" type="email" autocomplete="email" required placeholder="you@example.com"></label><label>Password<input name="password" type="password" autocomplete="current-password" required minlength="8" placeholder="Your password"></label><button class="auth-primary" ${busy?'disabled':''}>${busy?'Signing in…':'Sign in'}</button></form><div class="auth-foot"><button class="auth-link" onclick="App2.mode('forgot')">Forgot password?</button><button class="auth-link" onclick="App2.mode('signup')">Create an account</button></div>`,
   signup:`<h1>Join AfroLinkJP</h1><p class="muted">Create your account and meet Africans across Japan.</p><form class="auth-form" onsubmit="App2.submit(event)"><div class="settings-grid"><label>Display name<input name="display_name" required maxlength="60" autocomplete="name"></label><label>Country of origin<input name="country_of_origin" required maxlength="60" placeholder="e.g. Zimbabwe"></label><label>Prefecture in Japan<input name="prefecture" required maxlength="60" placeholder="e.g. Nagano"></label><label>Email address<input name="email" type="email" required autocomplete="email"></label></div><label>Password<input name="password" type="password" required minlength="8" autocomplete="new-password"></label><label>Confirm password<input name="confirm_password" type="password" required minlength="8" autocomplete="new-password"></label><button class="auth-primary" ${busy?'disabled':''}>${busy?'Creating account…':'Create account'}</button><span class="auth-status">You'll need to verify your email before signing in.</span></form><div class="auth-foot"><span class="auth-status">Already a member?</span><button class="auth-link" onclick="App2.mode('login')">Sign in</button></div>`,
   forgot:`<h1>Reset your password</h1><p class="muted">We'll email you a secure link to choose a new password.</p><form class="auth-form" onsubmit="App2.submit(event)"><label>Email address<input name="email" type="email" required autocomplete="email"></label><button class="auth-primary">Send reset email</button></form><div class="auth-foot"><button class="auth-link" onclick="App2.mode('login')">Back to sign in</button></div>`,
   update:`<h1>Choose a new password</h1><p class="muted">Enter and confirm your new password.</p><form class="auth-form" onsubmit="App2.submit(event)"><label>New password<input name="password" type="password" minlength="8" required autocomplete="new-password"></label><label>Confirm password<input name="confirm_password" type="password" minlength="8" required autocomplete="new-password"></label><button class="auth-primary">Update password</button></form>`
  };
  shell(`${notice()}${views[mode]||views.login}`);
 }
 function setMode(m){mode=m;message='';error='';renderAuth()}
 async function submit(e){
  e.preventDefault();if(!client)return;const f=new FormData(e.target);busy=true;message='';error='';renderAuth();
  try{
   if(mode==='signup'){
    if(f.get('password')!==f.get('confirm_password'))throw Error('Your passwords do not match.');
    const {error:e1}=await client.auth.signUp({email:f.get('email'),password:f.get('password'),options:{emailRedirectTo:location.origin+location.pathname,data:{display_name:f.get('display_name'),country_of_origin:f.get('country_of_origin'),prefecture:f.get('prefecture')}}});
    if(e1)throw e1;mode='login';message='Registration successful. Check your email and click the verification link before signing in.';
   }else if(mode==='login'){
    const {error:e1}=await client.auth.signInWithPassword({email:f.get('email'),password:f.get('password')});if(e1)throw e1;message='Signed in.';
   }else if(mode==='forgot'){
    const {error:e1}=await client.auth.resetPasswordForEmail(f.get('email'),{redirectTo:location.origin+location.pathname});if(e1)throw e1;message='If an account exists for that email, a password reset message has been sent.';
   }else if(mode==='update'){
    if(f.get('password')!==f.get('confirm_password'))throw Error('Your passwords do not match.');
    const {error:e1}=await client.auth.updateUser({password:f.get('password')});if(e1)throw e1;recovery=false;history.replaceState({},document.title,location.pathname);mode='login';message='Password updated successfully. Please sign in again.';await client.auth.signOut();
   }
  }catch(e1){error=e1.message||'Something went wrong. Please try again.'}
  busy=false;renderAuth();
 }
 async function loadData(){
  if(!user)return;
  const {data:p,error:e1}=await client.from('profiles').select('id,display_name,country_of_origin,prefecture,bio,interests,avatar_url,cover_url,updated_at').eq('id',user.id).maybeSingle();
  if(e1){console.error('AfroLinkJP could not load the signed-in profile:',e1);profile=null;return}
  profile=p;
  if(!profile){
   const m=user.user_metadata||{},row={id:user.id,display_name:m.display_name||(user.email||'member').split('@')[0],country_of_origin:m.country_of_origin||'',prefecture:m.prefecture||'',bio:''};
   const {data:d,error:e2}=await client.from('profiles').upsert(row).select('*').single();if(!e2)profile=d;else console.error('AfroLinkJP could not create the profile row:',e2);
  }
  const {data:st,error:settingsError}=await client.from('user_settings').select('*').eq('user_id',user.id).maybeSingle();
  if(settingsError)console.warn('AfroLinkJP could not load user settings:',settingsError);
  settings=st;
 }
 async function onSession(session,event){
  const nextUser=session?.user||null;
  if(event==='PASSWORD_RECOVERY')recovery=true;
  if(recovery){user=nextUser;mode='update';error='';message='';renderAuth();return}
  if(nextUser){
   const previousUserId=sessionUserId;
   user=nextUser;
   sessionUserId=nextUser.id;
   // Refreshes must not reload profile data or force the member back to Home.
   const shouldLoad=event==='INITIAL_SESSION'||event==='SIGNED_IN'||previousUserId!==nextUser.id;
   if(shouldLoad){try{await loadData()}catch(loadError){profile=null;settings=null;console.error('AfroLinkJP session data could not be loaded:',loadError)}}
   showApp();syncHeader();
   if(event==='SIGNED_IN'){
    if(window.App)originalGo('Home');
   }else if(event==='INITIAL_SESSION'&&window.App){
    let saved='Home';
    try{saved=sessionStorage.getItem('afj_current_page')||'Home'}catch(_){}
    const allowed=['Home','Discover','Communities','Messages','AfroJobs','AfroMarket','AfroBusiness','AfroDating','AfroEvents','AfroFood','Profile','Notifications','Settings','Saved'];
    originalGo(allowed.includes(saved)?saved:'Home');
   }
   if(shouldLoad||event==='SIGNED_IN')window.dispatchEvent(new CustomEvent('afrolink:session',{detail:{user,profile,settings,event}}));
  }else if(configured){
   const hadUser=!!sessionUserId;
   user=null;sessionUserId=null;profile=null;settings=null;syncHeader();
   if(hadUser||event==='INITIAL_SESSION'||event==='SIGNED_OUT')window.dispatchEvent(new CustomEvent('afrolink:session',{detail:{user:null,profile:null,settings:null,event}}));
   renderAuth();
  }
 }
 // One shared identity renderer for both profile bubbles. Always use the authenticated
 // profile record first, then auth metadata as a fallback; never show a demo member photo.
 function renderAvatar(target,name,avatarUrl){
  const el=$(target);if(!el)return;
  const fallback=(name||user?.email||'A').trim().charAt(0).toUpperCase()||'A';
  el.replaceChildren();
  el.style.overflow='hidden';
  el.style.position='relative';
  el.dataset.avatarLoaded='false';
  el.dataset.avatarUrl=avatarUrl||'';
  if(avatarUrl){
   const img=document.createElement('img');
   img.alt=`${name||'Your'} profile photo`;
   img.decoding='async';img.loading='eager';img.draggable=false;
   img.style.cssText='position:absolute;inset:0;display:block;width:100%;height:100%;max-width:none;max-height:none;object-fit:cover;border-radius:50%';
   img.onload=()=>{el.dataset.avatarLoaded='true'};
   img.onerror=()=>{el.dataset.avatarLoaded='false';el.replaceChildren();el.textContent=fallback;console.warn('AfroLinkJP avatar image failed to load',avatarUrl)};
   img.src=avatarUrl;el.appendChild(img);
  }else{el.textContent=fallback}
 }
 function syncHeader(){
  const meta=user?.user_metadata||{};
  const name=user?(profile?.display_name||meta.display_name||user.email?.split('@')[0]||'Member'):'Guest member';
  const photo=user?(profile?.avatar_url||meta.avatar_url||meta.picture||meta.photo_url||null):null;
  if($('accountLabel'))$('accountLabel').textContent=user?name.split(' ')[0]:'Sign in';
  if($('sideName'))$('sideName').textContent=name;
  if($('sideLocation'))$('sideLocation').textContent=user?((profile?.prefecture||'Japan')+' · Member'):'Connect your account';
  // Both bubbles are always painted by this one function from the same photo URL.
  renderAvatar('topAvatar',name,photo);
  renderAvatar('sideAvatar',name,photo);
  ['topAvatar','sideAvatar'].forEach(id=>{const el=$(id);if(el){el.setAttribute('role','img');el.setAttribute('aria-label',photo?`${name} profile photo`:`${name} profile initials`);el.dataset.profileUserId=user?.id||'';}});
 }
 async function saveProfile(){
  const row={id:user.id,display_name:$('s2Name').value.trim(),country_of_origin:$('s2Country').value.trim(),prefecture:$('s2Prefecture').value.trim(),bio:$('s2Bio').value.trim(),interests:$('s2Interests').value.split(',').map(x=>x.trim()).filter(Boolean),updated_at:new Date().toISOString()};
  if(!row.display_name)return alertToast('Please enter a display name.');
  const {data,error:e1}=await client.from('profiles').upsert(row).select().single();if(e1)return alertToast(e1.message);profile=data;syncHeader();account();alertToast('Profile saved.');
 }
 async function upload(kind){
  const input=$(kind==='avatar'?'s2Avatar':'s2Cover'),file=input?.files?.[0];
  if(!file)return alertToast('Choose an image first.');
  if(file.size>5*1024*1024)return alertToast('Please choose an image under 5 MB.');
  if(!['image/jpeg','image/png','image/webp'].includes(file.type))return alertToast('Use JPG, PNG or WebP.');
  const button=input.closest('.pe-photo-copy')?.querySelector('.pe-upload-button')||input.parentElement?.querySelector('.pe-upload-button');
  if(button){button.disabled=true;button.textContent='Uploading…'}
  try{
   const ext=file.type==='image/png'?'png':file.type==='image/webp'?'webp':'jpg';
   const path=`${user.id}/${kind}-${Date.now()}.${ext}`;
   const {error:uploadError}=await client.storage.from('profile-media').upload(path,file,{upsert:false,contentType:file.type,cacheControl:'3600'});
   if(uploadError)throw uploadError;
   const {data:publicData}=client.storage.from('profile-media').getPublicUrl(path);
   if(!publicData?.publicUrl)throw Error('The photo uploaded, but Supabase did not return a public photo URL.');
   const col=kind==='avatar'?'avatar_url':'cover_url';
   const {data:updated,error:updateError}=await client.from('profiles').update({[col]:publicData.publicUrl,updated_at:new Date().toISOString()}).eq('id',user.id).select('*').single();
   if(updateError)throw updateError;
   if(!updated?.[col])throw Error('The profile was updated, but the saved photo URL could not be confirmed.');
   profile=updated;
   if(kind==='avatar')syncHeader();
   // Re-render the editor, not the Home page, after a successful upload.
   account();
   alertToast(kind==='avatar'?'Profile picture updated successfully.':'Cover photo updated successfully.');
  }catch(err){
   console.error('AfroLinkJP profile photo upload failed:',err);
   alertToast('Photo upload failed: '+(err.message||'Please try again.'));
  }finally{
   const currentInput=$(kind==='avatar'?'s2Avatar':'s2Cover');
   const currentButton=currentInput?.closest('.pe-photo-copy')?.querySelector('.pe-upload-button')||currentInput?.parentElement?.querySelector('.pe-upload-button');
   if(currentButton){currentButton.disabled=false;currentButton.textContent=kind==='avatar'?'Upload avatar':'Upload cover'}
  }
 }
 async function saveSettings(){
  const row={user_id:user.id,private_account:$('s2Private').checked,email_updates:$('s2Email').checked,updated_at:new Date().toISOString()};
  const {data,error:e1}=await client.from('user_settings').upsert(row).select().single();if(e1)return alertToast(e1.message);settings=data;alertToast('Settings saved.');
 }
 function alertToast(t){if(window.App?.toast)App.toast(t);else alert(t)}
 function account(){
  if(!configured){renderAuth();return}
  if(!user){renderAuth();return}
  const p=profile||{},st=settings||{};
  showApp();const main=$('main');
  const photo=safeMediaUrl(p.avatar_url)||'assets/afrolinkjp-app-icon-512.png';
  const cover=safeMediaUrl(p.cover_url);
  main.innerHTML=`<div class="profile-editor">
   <header class="pe-heading"><div><div class="pe-eyebrow">YOUR SPACE · AFROLINKJP</div><h1 class="title">Edit profile</h1><p class="muted">Make your profile feel like you. Share a little about who you are and where you belong.</p></div><div class="pe-heading-actions"><button class="soft" onclick="App2.goProfile()">Preview profile</button><button class="btn" onclick="App2.saveProfile()">Save changes</button></div></header>
   <section class="pe-identity panel">
    <div class="pe-cover" style="${cover?`background-image:linear-gradient(90deg,rgba(12,24,55,.28),rgba(12,24,55,.05)),url('${esc(cover)}')`:''}"><span class="pe-cover-label">PROFILE COVER</span></div>
    <div class="pe-identity-body"><img class="pe-avatar" src="${esc(photo)}" alt="Profile photo"><div class="pe-identity-copy"><h2>${esc(p.display_name||'Your name')}</h2><p>${esc(p.prefecture||'Your prefecture')}${p.country_of_origin?' · '+esc(p.country_of_origin):''}</p><span class="pe-member-pill"><i></i> AfroLinkJP member</span></div><button class="soft pe-photo-quick" onclick="document.getElementById('s2Avatar').click()">Change photo</button></div>
   </section>
   <div class="pe-grid">
    <div class="pe-main-column">
     <section class="panel pe-card" id="pe-about"><div class="pe-card-heading"><div class="pe-step">01</div><div><h3>Basic information</h3><p>How people recognise and find you.</p></div></div>
      <div class="pe-fields"><label class="pe-field pe-full">Display name<span>Shown on your profile and beside your posts</span><input id="s2Name" maxlength="60" value="${esc(p.display_name)}" placeholder="Your name"></label><label class="pe-field">Country of origin<input id="s2Country" maxlength="60" value="${esc(p.country_of_origin)}" placeholder="e.g. Zimbabwe"></label><label class="pe-field">Prefecture in Japan<input id="s2Prefecture" maxlength="60" value="${esc(p.prefecture)}" placeholder="e.g. Nagano"></label><label class="pe-field pe-full">About you<span>A short introduction for the community · 300 characters maximum</span><textarea id="s2Bio" rows="4" maxlength="300" placeholder="Tell the community a little about yourself…">${esc(p.bio)}</textarea><small class="pe-hint">Keep it friendly. Let people know what makes you, you.</small></label><label class="pe-field pe-full">Interests<span>Separate each interest with a comma</span><input id="s2Interests" value="${esc((p.interests||[]).join(', '))}" placeholder="Food, travel, music, business"></label></div>
     </section>
     <section class="panel pe-card" id="pe-photos"><div class="pe-card-heading"><div class="pe-step">02</div><div><h3>Profile photos</h3><p>Add a face and a little personality to your page.</p></div></div>
      <div class="pe-photo-row"><img class="pe-photo-avatar" src="${esc(photo)}" alt="Current profile picture"><div class="pe-photo-copy"><b>Profile picture</b><p>This is the photo people see beside your name, posts and comments.</p><label class="pe-file-label" for="s2Avatar">Choose a new photo</label><input class="pe-file-input" id="s2Avatar" type="file" accept="image/png,image/jpeg,image/webp"><button class="soft pe-upload-button" onclick="App2.upload('avatar')">Upload profile picture</button></div></div>
      <div class="pe-cover-row"><div class="pe-cover-thumb" style="${cover?`background-image:url('${esc(cover)}')`:''}"><span>Cover image</span></div><div class="pe-photo-copy"><b>Cover photo</b><p>A wide image that gives your profile its own character.</p><label class="pe-file-label" for="s2Cover">Choose a cover photo</label><input class="pe-file-input" id="s2Cover" type="file" accept="image/png,image/jpeg,image/webp"><button class="soft pe-upload-button" onclick="App2.upload('cover')">Upload cover photo</button></div></div>
     </section>
    </div>
    <aside class="pe-side-column"><section class="panel pe-card pe-completion"><div class="pe-card-heading"><div class="pe-step">03</div><div><h3>Account preferences</h3><p>Choose how you stay connected.</p></div></div><label class="pe-toggle"><span><b>Private account</b><small>Keep this preference for your account.</small></span><input id="s2Private" type="checkbox" ${st.private_account?'checked':''}><i></i></label><label class="pe-toggle"><span><b>Email updates</b><small>Receive community and product updates.</small></span><input id="s2Email" type="checkbox" ${st.email_updates===false?'':'checked'}><i></i></label><button class="soft pe-save-pref" onclick="App2.saveSettings()">Save preferences</button></section>
     <section class="panel pe-card pe-account-card"><div class="pe-card-heading"><div class="pe-step">04</div><div><h3>Account security</h3><p>Manage your sign-in details.</p></div></div><div class="pe-email"><span>Email address</span><b>${esc(user.email)}</b></div><button class="soft pe-wide-button" onclick="App2.changePassword()">Change password</button><button class="pe-signout" onclick="App2.signOut()">Sign out of AfroLinkJP</button></section>
     <div class="pe-tip"><span>✦</span><div><b>Your profile, your story</b><p>Keep your details up to date so the community can get to know you.</p></div></div>
    </aside>
   </div>
   <div class="pe-bottom-actions"><button class="soft" onclick="App2.goProfile()">Cancel</button><button class="btn" onclick="App2.saveProfile()">Save profile changes</button></div>
  </div>`;
 }
 function changePassword(){mode='update';error='';message='';shell(`<h1>Change password</h1><p class="muted">Choose a new password for your account.</p><form class="auth-form" onsubmit="App2.submit(event)"><label>New password<input name="password" type="password" minlength="8" required></label><label>Confirm password<input name="confirm_password" type="password" minlength="8" required></label><button class="auth-primary">Update password</button><button type="button" class="auth-link" onclick="App2.open()">Cancel</button></form>`)}
 function open(){if(!configured){renderAuth();return}if(!user){renderAuth();return}account()}
 function close(){showApp();originalGo('Home')}
 function goProfile(){showApp();if(window.App?.openMyProfile)window.App.openMyProfile();else originalGo('Profile')}
 // One navigation gate only. Profile rendering itself reads App2's live profile; no DOM patching afterwards.
 function go(n){
  if(configured&&!user){renderAuth();return}
  if(n==='Account'){open();return}
  originalGo(n);
 }
 async function signOut(){try{const {error:e1}=await client.auth.signOut();if(e1)throw e1;mode='login';message='';error=''}catch(e1){alertToast(e1.message||'Unable to sign out. Please try again.')}}
 window.App2={open,close,go,goProfile,mode:setMode,submit,saveProfile,upload,saveSettings,changePassword,signOut,syncAvatars:syncHeader,getProfile:()=>profile,getUser:()=>user,getClient:()=>client,getSettings:()=>settings};
 if(configured){
  if(recovery){mode='update';renderAuth()}
  client.auth.onAuthStateChange((event,session)=>{setTimeout(()=>onSession(session,event),0)});
  if(!user)renderAuth();
 }
 // Re-sync after session changes; this is the same function used by profile save/upload.
 window.addEventListener("afrolink:session",syncHeader);
 // Install exactly one navigation wrapper for both configured and demo modes.
 window.App.go=go;
 syncHeader();
})();
