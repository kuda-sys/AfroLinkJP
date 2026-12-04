/* AfroLinkJP v0.20 — Supabase account layer */
(()=>{
 const $=id=>document.getElementById(id);
 const url=window.AFROLINK_SUPABASE_URL||'',key=window.AFROLINK_SUPABASE_ANON_KEY||'';
 let configured=!!(window.supabase&&url.startsWith('https://')&&key&&!key.includes('YOUR_'));
 let client=null,user=null,profile=null,settings=null,mode='login',message='',error='',busy=false,ready=false,epoch=0; 
 // Detect recovery before Supabase restores its session; INITIAL_SESSION must not send recovery users home.
 const recoveryFromUrl=(()=>{const q=new URLSearchParams(location.search),h=new URLSearchParams(location.hash.replace(/^#/,'').replace(/^\?/,' '));return q.get('type')==='recovery'||h.get('type')==='recovery'||q.has('code')&&q.get('type')==='recovery'})();
 let recovery=recoveryFromUrl, pendingEmail='', lastResend=0;
 const pageUrl=(file='index.html',params={})=>{const u=new URL(file, location.href);Object.entries(params||{}).forEach(([k,v])=>{if(v!==undefined&&v!==null&&v!=='')u.searchParams.set(k,v)});return u.toString()};
 const redirect=(file='index.html')=>pageUrl(file);
 if(configured){try{client=window.supabase.createClient(url,key,{auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}})}catch(e){configured=false;console.error(e)}}
 const App=window.App;
 const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
 const root=$('authRoot');
 function shell(html){closeMenu();root.hidden=false;root.innerHTML=html;document.querySelector('header.top').hidden=true;document.querySelector('.layout').hidden=true;document.querySelector('.mobile').hidden=true}
 function showApp(){root.hidden=true;document.querySelector('header.top').hidden=false;document.querySelector('.layout').hidden=false;document.querySelector('.mobile').hidden=false}
 function notice(){return error?`<div class="auth-alert error">${esc(error)}</div>`:message?`<div class="auth-alert">${esc(message)}</div>`:''}
 function renderAuth(){
  if(!configured){shell(`<div class="auth-shell auth-shell-modern"><div class="auth-stage"><section class="auth-card-xl auth-card-split"><div class="auth-split-form"><div class="auth-brand-dark"><img src="assets/afrolink-simple-icon.webp" alt=""><strong><span class="afro">Afro</span><span class="link">Link</span></strong></div><div class="auth-top-chip">Setup required</div><div class="auth-form-head"><h1>Connect Supabase first</h1><p>Account services are ready to connect. Add your Supabase project details to activate registration and sign-in.</p></div><div class="config-warning" style="margin-top:20px"><b>Setup required</b><br>Edit <code>supabase-config.js</code> and add your Supabase Project URL and public anon key. Then run <code>supabase/schema.sql</code> in the Supabase SQL Editor.</div><div class="auth-actions-stack" style="margin-top:20px"><button class="auth-btn-grad" onclick="App2.close()">Continue in demo mode</button></div></div><div class="auth-side-visual"><div class="auth-side-bg" style="background-image:url('assets/auth/hero-3.webp')"></div><div class="auth-side-curve"></div></div></section></div></div>`);return}
  const I=window.AfroAuthTheme?.icons||{};
  const input=window.AfroAuthTheme?.input;
  const noticeBlock=notice();
  const signInForm=`<h2>Sign In</h2><form class="auth-form-stack" onsubmit="App2.submit(event)"><label class="auth-field"><span>Email address</span>${input({type:'email',name:'email',placeholder:'Enter your email',auto:'email',icon:I.mail})}</label><label class="auth-field"><span>Password</span>${input({type:'password',name:'password',placeholder:'Enter your password',auto:'current-password',icon:I.lock,extra:I.eyeOff,minlength:'8'})}</label><button class="auth-btn-grad" ${busy?'disabled':''}>${busy?'Signing in…':'Sign in'}</button></form>`;
  const glassFooter=`<button class="auth-link" onclick="App2.mode('signup')">Create account</button><span class="divider"></span><button class="auth-link" onclick="App2.openReset()">Forgot password?</button><button class="auth-link" onclick="App2.openVerify()">Verify my email</button>`;
  const signupForm=`<div class="auth-brand-dark"><img src="assets/afrolink-simple-icon.webp" alt=""><strong><span class="afro">Afro</span><span class="link">Link</span></strong></div>${noticeBlock}<div class="auth-top-chip">Join AfroLinkJP</div><div class="auth-form-head"><h1>Create your account</h1><p>Meet Africans across Japan through stories, communities, discovery and dating.</p></div><form class="auth-white-form" onsubmit="App2.submit(event)"><div class="auth-two-col"><label class="auth-field"><span class="auth-field-title dark">Display name</span>${input({name:'display_name',placeholder:'Your name',auto:'name',dark:true})}</label><label class="auth-field"><span class="auth-field-title dark">Country of origin</span>${input({name:'country_of_origin',placeholder:'e.g. Zimbabwe',dark:true})}</label><label class="auth-field"><span class="auth-field-title dark">Prefecture in Japan</span>${input({name:'prefecture',placeholder:'e.g. Nagano',dark:true})}</label><label class="auth-field"><span class="auth-field-title dark">Email address</span>${input({type:'email',name:'email',placeholder:'you@example.com',auto:'email',icon:I.mail,dark:true})}</label></div><label class="auth-field"><span class="auth-field-title dark">Password</span>${input({type:'password',name:'password',placeholder:'Create a password',auto:'new-password',icon:I.lock,extra:I.eyeOff,minlength:'8',dark:true})}</label><label class="auth-field"><span class="auth-field-title dark">Confirm password</span>${input({type:'password',name:'confirm_password',placeholder:'Confirm your password',auto:'new-password',icon:I.lock,minlength:'8',dark:true})}</label><button class="auth-btn-grad" ${busy?'disabled':''}>${busy?'Creating account…':'Create account'}</button></form><div class="auth-subtle-note">After registration, we’ll move you straight to a dedicated email verification screen with clear next steps.</div><div class="auth-help-links"><span class="auth-tiny">Already a member?</span><button onclick="App2.mode('login')">Back to sign in</button></div>`;
  const forgotForm=`<div class="auth-brand-dark"><img src="assets/afrolink-simple-icon.webp" alt=""><strong><span class="afro">Afro</span><span class="link">Link</span></strong></div>${noticeBlock}<div class="auth-top-chip">Reset password</div><div class="auth-form-head"><h1>Recover your account</h1><p>Enter your email address and we’ll send you to a secure password recovery page.</p></div><form class="auth-white-form" onsubmit="App2.submit(event)"><label class="auth-field"><span class="auth-field-title dark">Email address</span>${input({type:'email',name:'email',placeholder:'you@example.com',auto:'email',icon:I.mail,dark:true})}</label><button class="auth-btn-grad">Send reset email</button></form><div class="auth-help-links"><span></span><button onclick="App2.mode('login')">Back to sign in</button></div>`;
  const updateForm=`<div class="auth-brand-dark"><img src="assets/afrolink-simple-icon.webp" alt=""><strong><span class="afro">Afro</span><span class="link">Link</span></strong></div>${noticeBlock}<div class="auth-top-chip">Choose a new password</div><div class="auth-form-head"><h1>Create a fresh password</h1><p>Enter and confirm your new password below.</p></div><form class="auth-white-form" onsubmit="App2.submit(event)"><label class="auth-field"><span class="auth-field-title dark">New password</span>${input({type:'password',name:'password',placeholder:'Enter new password',auto:'new-password',icon:I.lock,dark:true,minlength:'8'})}</label><label class="auth-field"><span class="auth-field-title dark">Confirm new password</span>${input({type:'password',name:'confirm_password',placeholder:'Confirm new password',auto:'new-password',icon:I.lock,dark:true,minlength:'8'})}</label><button class="auth-btn-grad">Update password</button></form><div class="auth-help-links"><span></span><button onclick="App2.mode('login')">Back to sign in</button></div>`;
  const confirmForm=`<div class="auth-brand-dark"><img src="assets/afrolink-simple-icon.webp" alt=""><strong><span class="afro">Afro</span><span class="link">Link</span></strong></div>${noticeBlock}<div class="auth-top-chip">Confirm your account</div><div class="auth-form-head"><h1>Verify your email</h1><p>Enter the code from your registration email to finish setting up your account.</p></div><form class="auth-white-form" onsubmit="App2.submit(event)"><label class="auth-field"><span class="auth-field-title dark">Email address</span>${input({type:'email',name:'email',value:pendingEmail,auto:'email',icon:I.mail,dark:true})}</label><label class="auth-field"><span class="auth-field-title dark">Confirmation code</span>${input({type:'text',name:'token',placeholder:'Enter the 6-digit code',auto:'one-time-code',icon:I.shield,pattern:'[0-9]{6,10}',maxlength:'10',dark:true})}</label><button class="auth-btn-grad" ${busy?'disabled':''}>Verify email</button></form><div class="auth-help-links"><button class="left" onclick="App2.resend((this.closest('.auth-split-form').querySelector('input[name=email]')||{}).value||'')"><span class="auth-icon-left">${I.refresh||''}</span><span>Resend code</span></button><button onclick="App2.mode('login')">Back to sign in</button></div>`;
  if(mode==='login'){
    shell(window.AfroAuthTheme.loginPage({bg:'assets/auth/hero-4.webp',sideBg:'assets/auth/hero-5.webp',titleHtml:'Welcome<br>Back',copy:'Sign in to AfroLinkJP and reconnect with a vibrant community of Africans in Japan and around the world.',notice:error?`<div class="auth-alert error">${esc(error)}</div>`:'',form:signInForm,footer:glassFooter,}));
    return;
  }
  const splitMap={signup:{form:signupForm,bg:'assets/auth/hero-2.webp'},confirm:{form:confirmForm,bg:'assets/auth/hero-5.webp'},forgot:{form:forgotForm,bg:'assets/auth/hero-3.webp'},update:{form:updateForm,bg:'assets/auth/hero-1.webp'}};
  const active=splitMap[mode]||splitMap.signup;
  shell(window.AfroAuthTheme.splitPage(active));
 }

 async function resend(email){if(busy)return;email=String(email||'').trim();if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)){error='Enter a valid email address.';return renderAuth()}if(Date.now()-lastResend<60000){error='Please wait at least 60 seconds before requesting another code.';return renderAuth()}pendingEmail=email;busy=true;lastResend=Date.now();error='';message='';try{const r=await client.auth.resend({type:'signup',email,options:{emailRedirectTo:redirect('verify-email.html')}});if(r.error)throw r.error;message='If the account needs confirmation, a new email has been requested.'}catch(e){error=e.message||'Could not resend.'}finally{busy=false;renderAuth()}}
 function setMode(m){mode=m;message='';error='';renderAuth()}
 async function submit(e){
  e.preventDefault();if(!client||busy)return;const f=new FormData(e.target);busy=true;message='';error='';renderAuth();
  try{
   if(mode==='signup'){
    if(f.get('password')!==f.get('confirm_password'))throw Error('Your passwords do not match.');
    const {data:signupData,error:e1}=await client.auth.signUp({email:f.get('email'),password:f.get('password'),options:{emailRedirectTo:redirect('verify-email.html'),data:{display_name:f.get('display_name'),country_of_origin:f.get('country_of_origin'),prefecture:f.get('prefecture')}}});
    if(e1)throw e1;pendingEmail=String(f.get('email')).trim();if(signupData?.session){mode='login';message='Signed in. Email confirmation is not required by the server.';}else{window.location.href=pageUrl('verify-email.html',{email:pendingEmail,sent:1});return;}
   }else if(mode==='confirm'){
    pendingEmail=String(f.get('email')).trim();const {error:e1}=await client.auth.verifyOtp({email:pendingEmail,token:String(f.get('token')).trim(),type:'email'});if(e1)throw e1;mode='login';message='Email verified.';
   }else if(mode==='login'){
    pendingEmail=String(f.get('email')).trim();const {error:e1}=await client.auth.signInWithPassword({email:f.get('email'),password:f.get('password')});if(e1){if(e1.code==='email_not_confirmed'||/email not confirmed/i.test(e1.message)){window.location.href=pageUrl('verify-email.html',{email:pendingEmail,sent:1});return;}throw e1;}message='Signed in.';
   }else if(mode==='forgot'){
    pendingEmail=String(f.get('email')).trim();const {error:e1}=await client.auth.resetPasswordForEmail(f.get('email'),{redirectTo:redirect('reset-password.html')});if(e1)throw e1;window.location.href=pageUrl('reset-password.html',{email:pendingEmail,sent:1});return;
   }else if(mode==='update'){
    if(f.get('password')!==f.get('confirm_password'))throw Error('Your passwords do not match.');
    const {error:e1}=await client.auth.updateUser({password:f.get('password')});if(e1)throw e1;recovery=false;try{history.replaceState({},document.title,location.pathname)}catch(_){}mode='login';message='Password updated successfully. Please sign in again.';await client.auth.signOut();
   }
  }catch(e1){error=/fetch|network/i.test(e1.message||'')?'Cannot reach Supabase. Check your connection and whether the project is active.':e1.message||'Something went wrong. Please try again.'}
  busy=false;if(!ready||recovery||mode!=='login')renderAuth();
 }
 async function loadData(target){
  let p=null,st=null;const id=target.id;
  const result=await client.from('profiles').select('id,display_name,country_of_origin,prefecture,bio,interests,avatar_url,cover_url,updated_at').eq('id',id).maybeSingle();
  if(result.error)throw result.error;p=result.data;
  if(!p){const m=target.user_metadata||{};const row={id,display_name:m.display_name||(target.email||'member').split('@')[0],country_of_origin:m.country_of_origin||'',prefecture:m.prefecture||'',bio:''};const r=await client.from('profiles').upsert(row).select('*').single();if(r.error)throw r.error;p=r.data}
  const r=await client.from('user_settings').select('*').eq('user_id',id).maybeSingle();if(r.error)throw r.error;st=r.data;if(!st){const created=await client.from('user_settings').upsert({user_id:id},{onConflict:'user_id',ignoreDuplicates:true});if(created.error)throw created.error;const reread=await client.from('user_settings').select('*').eq('user_id',id).single();if(reread.error)throw reread.error;st=reread.data}return {p,st};
 }
 async function onSession(session,event){
  const next=session?.user||null,previous=user?.id||null;
  if(event==='PASSWORD_RECOVERY'){recovery=true;ready=false;App.resetSession(true);user=next;mode='update';renderAuth();return}
  if(recovery&&next){user=next;mode='update';renderAuth();return}
  if(next&&previous===next.id&&ready){user=next;return} // same-account SIGNED_IN and TOKEN_REFRESHED are not navigation events
  const ticket=++epoch;closeMenu();$('accountAdminLink').hidden=true;ready=false;user=next;profile=null;settings=null;
  App.resetSession(!!next);
  if(!next){if(event==='INITIAL_SESSION'&&!previous&&!recovery)return;recovery=false;mode='login';busy=false;pendingEmail='';lastResend=0;closeMenu();$('accountAdminLink').hidden=true;$('main').replaceChildren();$('search').value='';root.replaceChildren();try{sessionStorage.removeItem('afj_current_page');sessionStorage.removeItem('afj_scroll_y');history.replaceState({afj:true,page:'Home',otherProfile:null,depth:0},'',location.pathname)}catch(_){}syncHeader();window.dispatchEvent(new CustomEvent('afrolink:session',{detail:{user:null,profile:null,settings:null,event}}));renderAuth();return}
  try{const {p,st}=await loadData(next);if(ticket!==epoch)return;profile=p;settings=st}catch(err){if(ticket!==epoch)return;console.warn('Account data unavailable:',err);error='Account data could not load. Check your connection or contact support. '+(err.message||'');mode='login';renderAuth();return}
  if(ticket!==epoch)return;ready=true;showApp();syncHeader();if(previous&&previous!==next.id)App.go('Home',{historyMode:'replace'});else App.render();window.dispatchEvent(new CustomEvent('afrolink:session',{detail:{user,profile,settings,event}}));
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
  avatarUrl=window.AfroMedia.safe(avatarUrl);if(avatarUrl){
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
  renderAvatar('sideAvatar',name,photo);renderAvatar('menuAvatar',name,photo);if($('menuName'))$('menuName').textContent=user?name:'Your profile';
  ['topAvatar','sideAvatar'].forEach(id=>{const el=$(id);if(el){el.setAttribute('role','img');el.setAttribute('aria-label',photo?`${name} profile photo`:`${name} profile initials`);el.dataset.profileUserId=user?.id||'';}});
 }
 async function saveProfile(){
  const target=user?.id;if(!target)return;if([...photoBusy].some(k=>k.startsWith(target+':')))return alertToast('Please finish saving your photo first.');const row={id:target,display_name:$('s2Name').value.trim(),country_of_origin:$('s2Country').value.trim(),prefecture:$('s2Prefecture').value.trim(),bio:$('s2Bio').value.trim(),interests:$('s2Interests').value.split(',').map(x=>x.trim()).filter(Boolean),updated_at:new Date().toISOString()};
  if(!row.display_name)return alertToast('Please enter a display name.');
  const {data,error:e1}=await client.from('profiles').upsert(row).select().single();if(e1)return alertToast(e1.message);if(user?.id!==target)return;profile=data;syncHeader();if(App.getPage()==='Account')account();alertToast('Profile saved.');
 }
 const photoBusy=new Set();
 function photoStatus(kind,text,failed=false){const el=$('photo-status-'+kind);if(el){el.textContent=text;el.dataset.error=String(failed)}if(failed)alertToast(text)}
 async function editProfilePhoto(kind,input){const owner=user?.id,f=input.files?.[0];input.value='';if(!owner||!f)return;try{const result=await MediaStudio.edit(f,{aspect:kind==='avatar'?'1:1':'3:1',max:5*1024*1024,video:false});if(result&&user?.id===owner&&input.isConnected)await upload(kind,input,result)}catch(e){photoStatus(kind,e.message,true)}}
 async function upload(kind,input,editedFile){
  if(!['avatar','cover'].includes(kind))return;const target=user?.id;if(!target)return;
  input=input||$(kind==='avatar'?'s2Avatar':'s2Cover');const file=editedFile||input?.files?.[0];if(!file)return;
  if(!['image/jpeg','image/png','image/webp'].includes(file.type)||file.size>5*1024*1024||!file.size){photoStatus(kind,'Choose a JPG, PNG or WebP image, up to 5 MB.',true);input.value='';return}
  const key=target+':'+kind;if(photoBusy.has(key))return;photoBusy.add(key);input.disabled=true;
  let path='',stored=false,committed=false,phase='Storage upload';
  photoStatus(kind,'Uploading image…');
  try{
   const ext=file.type==='image/png'?'png':file.type==='image/webp'?'webp':'jpg';
   const unique=globalThis.crypto?.randomUUID?.()||Array.from(crypto.getRandomValues(new Uint8Array(16)),b=>b.toString(16).padStart(2,'0')).join('');
   path=`${target}/${kind}-${unique}.${ext}`;
   const bucket=client.storage.from('profile-media');const result=await bucket.upload(path,file,{upsert:false,contentType:file.type,cacheControl:'3600'});if(result.error)throw result.error;stored=true;
   if(user?.id!==target)throw Error('Account changed during upload.');
   phase='Public image URL';const {data}=bucket.getPublicUrl(path);const photo=window.AfroMedia.safe(data?.publicUrl);if(!photo)throw Error('No valid public image URL returned.');
   phase='Profile database save';photoStatus(kind,'Saving image to your profile…');const col=kind==='avatar'?'avatar_url':'cover_url';
   const {data:updated,error:updateError}=await client.from('profiles').update({[col]:photo,updated_at:new Date().toISOString()}).eq('id',target).select('*').single();
   if(updateError)throw updateError;if(!updated||updated[col]!==photo)throw Error('Profile row or saved URL could not be confirmed.');committed=true;
   if(user?.id!==target)return;profile={...(profile||{}),[col]:updated[col],updated_at:updated.updated_at};syncHeader();
   document.querySelectorAll('[data-profile-photo="'+kind+'"]').forEach(el=>{if(el.tagName==='IMG'){delete el.dataset.mediaFailed;el.src=photo}else el.style.backgroundImage=`url("${window.AfroMedia.css(photo)}")`});
   photoStatus(kind,'Saved successfully.');alertToast(kind==='avatar'?'Profile picture saved.':'Cover photo saved.');
  }catch(err){if(stored&&!committed&&user?.id===target){try{await client.storage.from('profile-media').remove([path])}catch(_){} }if(user?.id===target){const msg=err?.message||String(err);photoStatus(kind,phase+' failed: '+msg+(/bucket|policy|permission|row.level|403|not found/i.test(msg)?' — run PROFILE-REPAIR-v0.16.sql in Supabase.':''),true)}}
  finally{photoBusy.delete(key);input.disabled=false;input.value=''}
 }
 async function saveSettings(){
  const target=user?.id;if(!target)return;const row={user_id:target,private_account:$('s2Private').checked,email_updates:$('s2Email').checked,updated_at:new Date().toISOString()};
  const {data,error:e1}=await client.from('user_settings').upsert(row).select().single();if(e1)return alertToast(e1.message);if(user?.id!==target)return;settings=data;alertToast('Settings saved.');
 }
 function alertToast(t){if(window.App?.toast)App.toast(t);else alert(t)}
 function account(){
  if(!configured){renderAuth();return}
  if(!user){renderAuth();return}
  const p=profile||{},st=settings||{};
  showApp();const main=$('main');
  const photo=window.AfroMedia.safe(p.avatar_url)||'assets/afrolinkjp-app-icon-512.png';
  const cover=window.AfroMedia.css(p.cover_url);
  main.innerHTML=`<div class="profile-editor v16-editor">
   <header class="v16-editor-head"><div><span class="v16-kicker">YOUR AFROLINKJP SPACE</span><h1>Edit your profile</h1><p>Make it unmistakably yours.</p></div><button class="soft" onclick="App2.goProfile()">View profile</button></header>
   <section class="v16-profile-hero"><div class="v16-cover" data-profile-photo="cover" style="${cover?`background-image:url('${esc(cover)}')`:''}"><button class="v16-glass" onclick="document.getElementById('s2Cover').click()">＋ Change cover</button></div><div class="v16-identity"><img data-profile-photo="avatar" class="v16-avatar" src="${esc(photo)}" alt="Profile picture"><div><h2>${esc(p.display_name||'Your name')}</h2><p>${esc(p.prefecture||'Japan')} ${p.country_of_origin?' · '+esc(p.country_of_origin):''}</p></div><button class="soft" onclick="document.getElementById('s2Avatar').click()">Change photo</button></div><div class="v16-photo-feedback"><input hidden id="s2Avatar" type="file" accept="image/jpeg,image/png,image/webp" onchange="App2.editProfilePhoto('avatar',this)"><input hidden id="s2Cover" type="file" accept="image/jpeg,image/png,image/webp" onchange="App2.editProfilePhoto('cover',this)"><p id="photo-status-avatar" role="status">Profile photo · crop and adjust before saving</p><p id="photo-status-cover" role="status">Cover photo · JPG, PNG or WebP, up to 5 MB</p></div></section>
   <div class="v16-editor-grid"><section class="v16-card"><span class="v16-kicker">01 / ABOUT YOU</span><h2>Personal information</h2><div class="pe-fields"><label class="pe-field pe-full">Display name<input id="s2Name" maxlength="60" value="${esc(p.display_name)}"></label><label class="pe-field">Country of origin<input id="s2Country" maxlength="60" value="${esc(p.country_of_origin)}"></label><label class="pe-field">Prefecture<input id="s2Prefecture" maxlength="60" value="${esc(p.prefecture)}"></label><label class="pe-field pe-full">Bio<textarea id="s2Bio" rows="4" maxlength="300">${esc(p.bio)}</textarea></label><label class="pe-field pe-full">Interests<input id="s2Interests" value="${esc((p.interests||[]).join(', '))}" placeholder="Food, travel, music"></label></div><button class="btn" onclick="App2.saveProfile()">Save personal information</button></section>
   <aside class="v16-stack"><section class="v16-card"><span class="v16-kicker">02 / PREFERENCES</span><h2>Account settings</h2><label class="pe-toggle"><span><b>Private account</b><small>Preference only: public profile media remains public.</small></span><input id="s2Private" type="checkbox" ${st.private_account?'checked':''}><i></i></label><label class="pe-toggle"><span><b>Email updates</b></span><input id="s2Email" type="checkbox" ${st.email_updates===false?'':'checked'}><i></i></label><button class="soft" onclick="App2.saveSettings()">Save preferences</button></section><section class="v16-card"><span class="v16-kicker">03 / SECURITY</span><h2>Sign-in</h2><p class="v16-email">${esc(user.email)}</p><button class="soft" onclick="App2.changePassword()">Change password</button><button class="pe-signout" onclick="App2.signOut()">Sign out</button><a href="admin.html" class="soft" style="display:inline-block;margin-top:12px">Administration portal</a></section></aside></div></div>`;

 }
 function changePassword(){mode='update';error='';message='';renderAuth()}
 function open(){if(!configured||!ready){renderAuth();return}App.go('Account')}
 function close(){if(configured&&!ready)return renderAuth();showApp();App.go('Home')}
 function goProfile(){App.go('Profile')}
 let signingOut=false,menuTicket=0;
 function closeMenu(){menuTicket++;if($('accountMenu'))$('accountMenu').hidden=true;if($('accountMenuButton'))$('accountMenuButton').setAttribute('aria-expanded','false')}
 async function toggleMenu(){if(!user||!ready){open();return}const menu=$('accountMenu');if(!menu.hidden){closeMenu();return}menu.hidden=false;$('accountMenuButton').setAttribute('aria-expanded','true');$('accountAdminLink').hidden=true;const id=user.id,ticket=++menuTicket;try{const r=await client.rpc('afj_is_admin');if(ticket===menuTicket&&user?.id===id&&!r.error&&r.data===true)$('accountAdminLink').hidden=false}catch(_){} }
 document.addEventListener('click',e=>{if(!e.target.closest('#accountMenuWrap'))closeMenu();const item=e.target.closest('[data-account-route]');if(item){closeMenu();App.go(item.dataset.accountRoute)}});
 document.addEventListener('keydown',e=>{if(e.key==='Escape'&&!$('accountMenu').hidden){closeMenu();$('accountMenuButton').focus()}});
 async function signOut(){if(!client||signingOut)return;signingOut=true;const button=$('accountLogout'),label=$('accountLogoutLabel');if(button)button.disabled=true;if(label)label.textContent='Logging out…';try{const {error:e}=await client.auth.signOut({scope:'local'});if(e)throw e;if(user)await onSession(null,'SIGNED_OUT');closeMenu();error='';message='';renderAuth()}catch(e){alertToast('Could not log out: '+(e.message||'Please try again.'))}finally{signingOut=false;if(button)button.disabled=false;if(label)label.textContent='Log out'}}
 function openVerify(){window.location.href=pageUrl('verify-email.html')}
 function openReset(){window.location.href=pageUrl('reset-password.html')}
 window.App2={resend,open,close,go:App.go,goProfile,mode:setMode,submit,saveProfile,upload,editProfilePhoto,saveSettings,changePassword,signOut,syncAvatars:syncHeader,getProfile:()=>profile,getUser:()=>user,getClient:()=>client,getSettings:()=>settings,updateNearbySetting:(v,extended=v)=>{settings={...(settings||{}),nearby_enabled:v,nearby_extended_visibility:extended}},canRender:()=>!configured||ready,showSignIn:()=>{if(!ready)renderAuth()},renderAccount:account,openVerify,openReset,toggleMenu,closeMenu};
 if(configured){renderAuth();client.auth.onAuthStateChange((event,session)=>{setTimeout(()=>onSession(session,event),0)})}
 syncHeader();
})();
