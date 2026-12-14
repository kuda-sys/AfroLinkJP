/* AfroLink v0.34: independent, bounded, local ranking. No network calls. */
(function(global){
'use strict';
const VERSION=1, TTL=30*86400000, MAX=150;
const fresh=()=>({v:VERSION,home:{enabled:false,recent:false,topics:[],creators:{}},video:{enabled:false,recent:false,topics:[],creators:{}}});
const engines=['home','video'], clamp=(n,min,max)=>Math.max(min,Math.min(max,n));
const key=owner=>'afj34:ranking:'+owner;
let cache=new Map();
function normalize(raw){
 const out=fresh();
 for(const kind of engines){
  const x=raw?.[kind];if(!x)continue;
  const y=out[kind];y.enabled=x.enabled===true;y.recent=x.recent===true;
  y.topics=Array.isArray(x.topics)?[...new Set(x.topics.filter(t=>typeof t==='string').map(t=>t.trim().toLowerCase().slice(0,40)).filter(Boolean))].slice(0,10):[];
  if(y.enabled&&x.creators&&typeof x.creators==='object'){
   const now=Date.now();
   for(const [id,c] of Object.entries(x.creators).filter(([id,c])=>id.length<=100&&id!=='__proto__'&&c&&Number.isFinite(c.score)&&Number.isFinite(c.at)&&c.at<=now&&now-c.at<TTL).sort((a,b)=>b[1].at-a[1].at).slice(0,MAX)){
    Object.defineProperty(y.creators,id,{value:{score:clamp(c.score,-5,5),at:c.at},writable:true,configurable:true,enumerable:true});
   }
  }
 }
 return out;
}
function read(owner){
 if(!owner)return fresh();
 if(cache.has(owner))return cache.get(owner);
 let data;try{data=JSON.parse(global.localStorage.getItem(key(owner))||'null')}catch{}
 const clean=normalize(data);if(cache.size>=5)cache.delete(cache.keys().next().value);cache.set(owner,clean);return clean;
}
function store(owner,data){
 if(!owner)return false;
 const clean=normalize(data);cache.set(owner,clean);
 try{global.localStorage.setItem(key(owner),JSON.stringify(clean));return true}catch{return false}
}
function preferences(owner,kind){const x=read(owner)[kind];return {enabled:x.enabled,recent:x.recent,topics:[...x.topics]}}
function configure(owner,kind,config){
 if(!owner||!engines.includes(kind))return false;
 const d=read(owner), x=d[kind];
 x.enabled=config.enabled===true;x.recent=config.recent===true;
 x.topics=typeof config.topics==='string'?config.topics.split(','):Array.isArray(config.topics)?config.topics:[];
 if(!x.enabled)x.creators={};
 return store(owner,d);
}
function reset(owner,kind){if(!owner||!engines.includes(kind))return false;const d=read(owner);d[kind]=fresh()[kind];return store(owner,d)}
function clearMemory(){cache.clear()}
function event(owner,kind,author,weight){
 if(!owner||!author||author===owner||!engines.includes(kind)||!Number.isFinite(weight)||String(author).length>100||author==='__proto__')return false;
 const d=read(owner),x=d[kind];if(!x.enabled)return false;
 const old=Object.hasOwn(x.creators,author)?x.creators[author]:null,now=Date.now();
 const previous=old&&now-old.at<TTL?old.score*Math.exp(-(now-old.at)/(14*86400000)):0;
 Object.defineProperty(x.creators,author,{value:{score:clamp(previous+clamp(weight,-2,2),-5,5),at:now},enumerable:true,writable:true,configurable:true});
 return store(owner,d);
}
function watch(owner,author,seconds,duration){
 if(!Number.isFinite(seconds)||!Number.isFinite(duration)||seconds<0||duration<=0)return false;
 const ratio=clamp(seconds/duration,0,1);
 // Very short views are weak negative evidence. Replays do not multiply reward.
 const weight=seconds<2&&ratio<.25?-.35:ratio>=.8?1.25:ratio>=.4?.65:seconds>=8?.35:0;
 return weight?event(owner,'video',author,weight):false;
}
function rank(rows,owner,kind,options={}){
 const original=Array.isArray(rows)?rows.slice():[];
 try{
  if(!engines.includes(kind)||!owner||options.followingOnly)return original;
  const x=read(owner)[kind];if(x.recent)return original;
  const following=new Set(options.following||[]),now=Date.now();
  const likes=options.likes||[], comments=options.comments||[];
  const counts=new Map();
  if(kind==='home')for(const [items,w] of [[likes,.12],[comments,.2]])for(const item of items){counts.set(item.post_id,Math.min(1.5,(counts.get(item.post_id)||0)+w))}
  const ranked=original.map((p,i)=>{
   const age=Math.max(0,(now-Date.parse(p.created_at))/86400000);
   const freshness=Number.isFinite(age)?4*Math.exp(-age/(kind==='home'?7:4)):0;
   const body=String(p.body||'').toLowerCase(), topic=x.topics.some(t=>body.includes(t))?2:0;
   const c=x.enabled&&Object.hasOwn(x.creators,p.author_id)?x.creators[p.author_id]:null;
   const affinity=c&&now-c.at<TTL?c.score*Math.exp(-(now-c.at)/(14*86400000)):0;
   const score=freshness+(following.has(p.author_id)?(kind==='home'?2:1):0)+topic+affinity+(counts.get(p.id)||0);
   return {p,i,score};
  });
  ranked.sort((a,b)=>b.score-a.score||a.i-b.i);
  // Avoid three consecutive clips/posts by one creator when alternatives exist.
  const out=[];let last=null,streak=0;
  while(ranked.length){let index=0;if(streak>=2&&ranked[0].p.author_id===last){const alt=ranked.findIndex(z=>z.p.author_id!==last);if(alt>=0)index=alt}
   const [item]=ranked.splice(index,1);out.push(item.p);streak=item.p.author_id===last?streak+1:1;last=item.p.author_id;
  }
  return out;
 }catch{return original}
}
function show(owner,kind,onApply){
 if(!owner||!engines.includes(kind)||!global.App)return;
 const x=preferences(owner,kind);
 global.App.modal('<h2>Feed preferences</h2><div class="afj34-prefs"><p class="muted"></p><label><input type="checkbox" id="afj34-recent"> Prefer newest first</label><label><input type="checkbox" id="afj34-enable"> Learn from my activity on this device</label><label>Topics I want to see more often<input class="field" id="afj34-topics" maxlength="409" placeholder="Travel, food, music"></label><small>Optional keywords, separated by commas. Settings and creator preferences stay in this browser, separate for each account and feed. No watch history is sent to the server.</small><div class="afj34-actions"><button class="btn" id="afj34-apply">Apply</button><button class="soft" id="afj34-reset">Reset this feed</button></div></div>');
 const host=document.querySelector('#overlay .afj34-prefs');if(!host)return;
 host.querySelector('p').textContent=kind==='home'?'Home: freshness, followed creators, engagement and your preferences. Following remains separate.':'For You: freshness, followed creators and optional viewing preferences. Following remains separate.';
 const recent=host.querySelector('#afj34-recent'),enabled=host.querySelector('#afj34-enable'),topics=host.querySelector('#afj34-topics');
 recent.checked=x.recent;enabled.checked=x.enabled;topics.value=x.topics.join(', ');
 const finish=ok=>{if(global.App2?.getUser()?.id!==owner)return;global.App.close();global.App.toast(ok?'Feed preferences updated.':'Preferences updated for this session only; browser storage unavailable.');onApply?.()};
 host.querySelector('#afj34-apply').onclick=()=>{if(global.App2?.getUser()?.id===owner)finish(configure(owner,kind,{recent:recent.checked,enabled:enabled.checked,topics:topics.value}))};
 host.querySelector('#afj34-reset').onclick=()=>{if(global.App2?.getUser()?.id===owner)finish(reset(owner,kind))};
}
global.AfroRank={rank,watch,event,preferences,configure,reset,clearMemory,show};
})(typeof window!=='undefined'?window:globalThis);
