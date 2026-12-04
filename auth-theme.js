
(()=>{
 const slides=['assets/auth/hero-1.webp','assets/auth/hero-2.webp','assets/auth/hero-3.webp','assets/auth/hero-4.webp','assets/auth/hero-5.webp'];
 function esc(v){return String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
 const iconMail=`<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="3"></rect><path d="M4 7l8 6 8-6"></path></svg>`;
 const iconLock=`<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="11" width="16" height="10" rx="2"></rect><path d="M8 11V8a4 4 0 118 0v3"></path></svg>`;
 const iconEyeOff=`<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3l18 18"></path><path d="M10.6 10.53a2 2 0 102.84 2.8"></path><path d="M9.88 5.09A10.94 10.94 0 0112 5c5.05 0 9.27 3.11 10.5 7-1.01 3.18-4 5.84-7.69 6.67"></path><path d="M6.61 6.61C4.62 7.86 3.15 9.71 2.5 12c.66 2.11 2.06 3.9 3.93 5.13"></path></svg>`;
 const iconShield=`<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l7 4v5c0 5-3.5 8-7 9-3.5-1-7-4-7-9V7l7-4z"></path></svg>`;
 const iconRefresh=`<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M21 2v6h-6"></path><path d="M3 12a9 9 0 0115.54-6.36L21 8"></path><path d="M3 22v-6h6"></path><path d="M21 12a9 9 0 01-15.54 6.36L3 16"></path></svg>`;
 function loginPage(opts={}){
   const notice=opts.notice||'';
   return `<div class="auth-shell auth-shell-modern"><div class="auth-stage"><div class="auth-showcase"><section class="auth-card-xl auth-hero-login"><div class="auth-hero-bg" style="background-image:url('${esc(opts.bg||slides[0])}')"></div><div class="auth-brand-top"><img src="assets/afrolinkjp-icon.svg" alt="AfroLinkJP"><strong>AfroLink<span>JP</span></strong></div><div class="auth-copy-left"><h1>${opts.titleHtml||'Welcome<br>Back'}</h1><div class="auth-copy-bar"></div><p>${esc(opts.copy||'Sign in to AfroLinkJP and reconnect with a vibrant community of Africans in Japan and around the world.')}</p></div><div class="auth-glass-panel">${notice}${opts.form||''}<div class="auth-glass-footer">${opts.footer||''}</div></div><div class="auth-wave-left"></div></section><section class="auth-card-xl auth-card-split"><div class="auth-split-form">${opts.secondary||''}</div><div class="auth-side-visual"><div class="auth-side-bg" style="background-image:url('${esc(opts.sideBg||slides[4])}')"></div><div class="auth-side-curve"></div></div></section></div></div></div>`;
 }
 function splitPage(opts={}){
   return `<div class="auth-shell auth-shell-modern"><div class="auth-stage"><section class="auth-card-xl auth-card-split"><div class="auth-split-form">${opts.form||''}</div><div class="auth-side-visual"><div class="auth-side-bg" style="background-image:url('${esc(opts.bg||slides[4])}')"></div><div class="auth-side-curve"></div></div></section></div></div>`;
 }
 function input({type='text',name='',placeholder='',value='',auto='',icon='',extra='',pattern='',maxlength='',required=true,dark=false,minlength=''}){
   return `<div class="auth-input-wrap${dark?' dark':''}">${icon?`<span class="auth-icon-left">${icon}</span>`:''}<input type="${type}" name="${name}" ${auto?`autocomplete="${auto}"`:''} ${placeholder?`placeholder="${esc(placeholder)}"`:''} ${value!==undefined?`value="${esc(value)}"`:''} ${pattern?`pattern="${pattern}"`:''} ${maxlength?`maxlength="${maxlength}"`:''} ${minlength?`minlength="${minlength}"`:''} ${required?'required':''}>${extra?`<span class="auth-icon-right">${extra}</span>`:''}</div>`;
 }
 window.AfroAuthTheme={slides,esc,icons:{mail:iconMail,lock:iconLock,eyeOff:iconEyeOff,shield:iconShield,refresh:iconRefresh},loginPage,splitPage,input};
})();
