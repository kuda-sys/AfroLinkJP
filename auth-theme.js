
(()=>{
 const slides=['assets/auth/hero-1.webp','assets/auth/hero-2.webp','assets/auth/hero-3.webp','assets/auth/hero-4.webp','assets/auth/hero-5.webp'];
 function esc(v){return String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
 function hero(opts={}){
  const title=opts.title||'Find your people in Japan.';
  const subtitle=opts.subtitle||'Join welcoming spaces, meaningful conversations, communities, dating and discovery built for Africans in Japan.';
  const tag=opts.tag||'AfroLinkJP · Connect • Share • Belong';
  const pills=(opts.pills||['Communities','Dating','Friends nearby']).map(x=>`<span>${esc(x)}</span>`).join('');
  const cards=opts.cards||[
   {t:'Smooth onboarding',d:'Create an account, check your email and continue without confusion.'},
   {t:'Private & secure',d:'Dedicated recovery and verification flows with clear next steps.'},
   {t:'Built for community',d:'Meet people, join rooms and discover what is happening around you.'},
   {t:'Designed to feel premium',d:'Modern curves, soft depth and warm, welcoming visuals.'}
  ];
  return `<aside class="auth-hero"><div class="auth-hero-slides">${slides.map(src=>`<div class="auth-hero-slide" style="background-image:url('${src}')"></div>`).join('')}</div><div class="auth-hero-overlay"><div class="auth-hero-tag">${esc(tag)}</div><div class="auth-hero-copy"><h2>${esc(title)}</h2><p>${esc(subtitle)}</p><div class="auth-hero-pills">${pills}</div><div class="auth-mini-grid">${cards.map(c=>`<div class="auth-mini-card"><b>${esc(c.t)}</b><p>${esc(c.d)}</p></div>`).join('')}</div></div></div></aside>`;
 }
 function wrap(opts={}){
  return `<div class="auth-shell auth-shell-modern"><div class="auth-frame"><section class="auth-panel">${opts.card||''}</section>${hero(opts.hero||{})}</div></div>`;
 }
 window.AfroAuthTheme={slides,hero,wrap,esc};
})();
