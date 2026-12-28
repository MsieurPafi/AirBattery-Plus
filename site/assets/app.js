{
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)],root=document.documentElement,still=matchMedia('(prefers-reduced-motion:reduce)').matches;
const RELEASES='https://github.com/MsieurPafi/AirBattery-Plus/releases';
const T={
fr:{pc:'\u00a0%',date:'fr-FR',page:'Cette page',case:'AirPods Pro (boîtier)',caseS:'AirPods (boîtier)',me:'Votre appareil, en vrai',office:'Bureau',living:'Salon',
 off:n=>n+' : débranché.',low:'Batterie faible',lowT:'Cette page est descendue à 10\u00a0%.',plug:'Brancher',full:'Charge terminée',fullT:'Cette page est pleine. Remontez, elle est toute verte.',
 h:'Vite, branchez-la',p:"Cette page est à 1\u00a0%. Téléchargez l'app et tout le monde repart.",h1:'Merci, ça va beaucoup mieux',p1:'La page se recharge. Au tour de votre Mac.',
 dl:'Télécharger',all:'Voir les versions sur GitHub',free:'Gratuit, pour macOS 12 ou plus récent',finding:'Recherche de la dernière version…',started:'Le téléchargement démarre. Sinon, prenez le DMG sur la page des versions.',fallback:'La page des versions va s\'ouvrir : prenez le DMG le plus récent.',copy:'Copier',copied:'Copié',sel:'Sélectionné',
 ok:["L'iPhone charge. Il vous en est reconnaissant.",'La Watch charge. Vos pas ne comptent plus.','Le boîtier charge.','Les écouteurs sont rentrés au boîtier.','La manette charge. Pause obligatoire.','La Magic Mouse charge. Sur le dos, évidemment.',"L'iPad charge.",'Le Vision Pro charge. Il était temps.']},
en:{pc:'%',date:'en-GB',page:'This page',case:'AirPods Pro (Case)',caseS:'AirPods (Case)',me:'Your device, for real',office:'Office',living:'Living room',
 off:n=>n+': unplugged.',low:'Low Battery',lowT:'This page is down to 10%.',plug:'Plug in',full:'Fully Charged',fullT:'This page is full. Scroll back up, it is all green.',
 h:'Quick, plug it in',p:'This page is at 1%. Download the app and everyone gets going again.',h1:'Thanks, much better',p1:"The page is charging. Your Mac's turn.",
 dl:'Download',all:'See all versions on GitHub',free:'Free, for macOS 12 or later',finding:'Looking for the latest version…',started:'Your download is starting. If not, get the DMG from the releases page.',fallback:'Opening the releases page: get the newest DMG there.',copy:'Copy',copied:'Copied',sel:'Selected',
 ok:['The iPhone is charging. It is grateful.',"The Watch is charging. Your steps don't count anymore.",'The case is charging.','The earbuds are back in their case.','The controller is charging. Mandatory break.','The Magic Mouse is charging. On its back, of course.','The iPad is charging.','The Vision Pro is charging. About time.']},
'zh-Hans':{pc:'%',date:'zh-CN',page:'此网页',case:'AirPods Pro（充电盒）',caseS:'AirPods（充电盒）',me:'你的真实设备',office:'书房',living:'客厅',
 off:n=>n+'：已断开电源。',low:'电量不足',lowT:'这个网页的电量已降至 10%。',plug:'充电',full:'充电完成',fullT:'这个网页已充满电。向上滚动看看，一片绿色。',
 h:'快，给它充电',p:'这个网页只剩 1% 的电量了。下载 App，让大家都恢复活力。',h1:'谢谢，好多了',p1:'网页正在充电。接下来轮到你的 Mac 了。',
 dl:'下载',all:'在 GitHub 上查看所有版本',free:'免费，适用于 macOS 12 或更高版本',finding:'正在查找最新版本…',started:'下载即将开始。如果没有开始，请前往版本发布页面下载 DMG。',fallback:'正在打开版本发布页面：请在其中下载最新的 DMG。',copy:'拷贝',copied:'已拷贝',sel:'已选中',
 ok:['iPhone 正在充电。它对你心怀感激。','Apple Watch 正在充电。现在走路可不计步了。','充电盒正在充电。','耳机已放回充电盒。','游戏控制器正在充电。强制休息时间到。','Magic Mouse 正在充电。当然，是肚皮朝天的姿势。','iPad 正在充电。','Vision Pro 正在充电。也该充了。']}
}[root.lang];
const pct=n=>Math.round(n)+T.pc,col=n=>n<=10?'#ea4e3d':n<=20?'#fcc70f':'#4ece51';
const I={
page:'<rect class="s" x="9" y="5" width="30" height="38" rx="5"/><path d="M16 15h16M16 23h16M16 31h9"/>',
mac:'<rect class="s" x="9" y="10" width="30" height="22" rx="3"/><path d="M4 37h40"/>',
phone:'<rect class="s" x="14" y="4" width="20" height="40" rx="5"/><path d="M21 9h6"/>',
watch:'<path class="f" d="m17 12 2-8h10l2 8zM17 36l2 8h10l2-8z"/><rect class="s" x="12" y="12" width="24" height="24" rx="7"/><path d="M39 21v5"/>',
pad:'<rect class="s" x="9" y="4" width="30" height="40" rx="4"/><path d="M20 39h8"/>',
pencil:'<path d="M38 8 14 34" stroke-width="6"/><path d="m10 39 2-5 3 3z"/>',
case:'<rect class="f" x="6" y="11" width="36" height="27" rx="10"/><path d="M7 21h34" stroke="var(--halo,#fff)" stroke-width="1.800"/><circle cx="24" cy="27" r="1.500" fill="var(--halo,#fff)" stroke="none"/>',
pods:'<circle class="f" cx="14" cy="16" r="6"/><path d="M17 18v18" stroke-width="5"/><circle class="f" cx="34" cy="16" r="6"/><path d="M31 18v18" stroke-width="5"/>',
pad2:'<path class="s" d="M15 13h18c6 0 8 5 10 14 1 6-1 9-4 9-4 0-5-7-9-7H18c-4 0-5 7-9 7-3 0-5-3-4-9 2-9 4-14 10-14z"/><path d="M16 18v6M13 21h6"/><circle class="f" cx="32" cy="21" r="1.500"/>',
mouse:'<rect class="s" x="13" y="5" width="22" height="38" rx="11"/><path d="M24 11v6"/>',
kb:'<rect class="s" x="4" y="13" width="40" height="22" rx="4"/><path d="M11 20h.1M18 20h.1M25 20h.1M32 20h.1M37 20h.1M15 28h18"/>',
vision:'<path class="s" d="M10 13h28c4 0 6 4 6 10 0 7-4 12-10 12-5 0-7-5-10-5s-5 5-10 5C8 35 4 30 4 23c0-6 2-10 6-10z"/>'};
const ic=(k,c='')=>`<svg class="i ${c}" viewBox="0 0 48 48" aria-hidden="true">${I[k]}</svg>`,bolt='<svg viewBox="0 0 16 22" aria-hidden="true"><use href="#bolt"/></svg>';
const D=[
{k:'phone',n:'iPhone',p:82},
{k:'watch',n:'Apple Watch',p:64,sub:1},
{k:'case',n:T.case,p:73},
{k:'pods',n:'AirPods Pro',p:48,sub:1},
{k:'pad2',n:'DualSense',p:36},
{k:'mouse',n:'Magic Mouse',p:18},
{k:'pad',n:'iPad',p:57},
{k:'vision',n:'Vision Pro',p:6}];
const arc=(id='')=>`<svg viewBox="0 0 116 116" aria-hidden="true"><path d="M23 93A50 50 0 1 1 93 93" stroke="#00000022"/><path ${id} pathLength="100" d="M23 93A50 50 0 1 1 93 93"/></svg>`;
const setArc=(a,p)=>{a.style.stroke=col(p);a.style.strokeDasharray=p+' 200'};

/* The gauges and the menu bar list share the same state. */
$('.g').innerHTML=D.map((d,i)=>`<button data-i="${i}" aria-pressed="false"><span class="ga">${arc('class="a"')}${ic(d.k,d.k=='mouse'?'mouse':'')}<svg class="z" viewBox="0 0 16 22" aria-hidden="true"><use href="#bolt"/></svg><span class="num"></span></span>${d.n}</button>`).join('');
$('#pop ul').innerHTML=`<li><button id="me">${ic('page')}<span class="n">${T.page}</span><span class="num" data-n></span><span class="b" data-b></span></button></li>`+D.map((d,i)=>`<li class="${d.sub?'sub':''}"><button data-i="${i}" aria-pressed="false">${ic(d.k,d.k=='mouse'?'mouse':'')}<span class="n">${d.n}</span><span class="num"></span><span class="b"><i></i>${bolt}</span></button></li>`).join('');
$$('[data-b]').forEach(b=>b.innerHTML='<i></i>'+bolt);
const show=i=>{const d=D[i];$$(`[data-i="${i}"]`).forEach(b=>{b.classList.toggle('on',!!d.on);b.setAttribute('aria-pressed',!!d.on);b.querySelector('.num').textContent=pct(d.p);
 const a=b.querySelector('.a'),j=b.querySelector('.b');if(a)setArc(a,d.p);if(j){j.style.setProperty('--p',d.p);j.style.setProperty('--c',col(d.p))}})};
D.forEach((d,i)=>show(i));
setInterval(()=>D.forEach((d,i)=>{if(d.on&&d.p<100){d.p=Math.min(100,d.p+1);show(i)}}),140);
document.addEventListener('click',e=>{const b=e.target.closest('[data-i]');if(!b)return;const i=+b.dataset.i,d=D[i];d.on=!d.on;show(i);$('.say').textContent=d.on?T.ok[i]:T.off(d.n)});

/* Mac screen */
$('.mb').innerHTML+=[['phone',82,'new'],['pods',48,'']].map(([k,p,c])=>`<span class="p ${c}">${ic(k)}<span class="num">${pct(p)}</span></span>`).join('')+'<span class="k"><span class="b" style="--p:78;--c:#4ece51"><i></i></span></span>';
$('.ml ul').innerHTML=[['mac','MacBook',78],['phone','iPhone',82],['watch','Apple Watch',64,1],['case',T.caseS,73],['pods','AirPods',48,1],['mouse','Magic Mouse',18]].map(([k,n,p,u])=>`<li class="${u?'sub':''}">${ic(k)}<span>${n}</span><span class="num">${pct(p)}</span><span class="b" style="--p:${p};--c:${col(p)}"><i></i></span>${k=='phone'?'<span class="pn"><svg viewBox="0 0 15 17"><path d="M4 1h7v1.500l-1 1V7l2.500 2.500V11H8.300L7.500 16.500 6.700 11H2.500V9.500L5 7V3.500l-1-1z"/></svg></span>':''}</li>`).join('');
$('.wg').innerHTML=[['mac',78],['phone',82],['watch',64],['case',73],['pods',48],['pad2',36],['mouse',18],['vision',6]].map(([k,p])=>`<div>${arc(`style="stroke:${col(p)};stroke-dasharray:${p} 200"`)}${ic(k)}<small>${pct(p)}</small></div>`).join('');
$('.dk span:nth-child(3)').innerHTML=arc('style="stroke:#4ece51;stroke-dasharray:78 200"')+ic('mac');
const li=([n,p,c])=>p==null?`<li class="t">${n}</li>`:`<li class="${c||''}"><span>${n}</span><span class="b" style="--p:${p};--c:${col(p)}" title="${p} %"><i></i></span></li>`;
$('#m1').innerHTML=[['MacBook',78],['iPhone',82],[T.living],['iPad',57,'o'],['DualSense',36,'o']].map(li).join('');
$('#m2').innerHTML=[['iPad',57],['DualSense',36],[T.office],['MacBook',78,'o'],['iPhone',82,'o']].map(li).join('');

/* The page is a battery: scrolling drains it. */
let plug=false,lvl=100,raf=0,told='';
const stops=[[100,[141,239,178]],[66,[141,239,178]],[50,[214,232,92]],[36,[252,204,40]],[24,[255,166,56]],[13,[244,112,82]],[0,[238,100,76]]];
const mix=n=>{for(let i=1;i<stops.length;i++){const [a,A]=stops[i-1],[b,B]=stops[i];if(n>=b){const t=(a-n)/(a-b);return`rgb(${A.map((v,j)=>Math.round(v+(B[j]-v)*t))})`}}};
const target=()=>{const s=$('#install'),end=Math.max(1,s.offsetTop-innerHeight*.45);return Math.max(1,100-99*Math.min(1,Math.max(0,scrollY)/end))};
const notify=(k,t,s,b,f)=>{if(told==k||!$('#pop').hidden)return;told=k;const a=$('#al');a.querySelector('strong').textContent=t;a.querySelector('span').textContent=s;const x=a.querySelector('button');x.textContent=b;x.onclick=()=>{a.hidden=true;f&&f()};a.hidden=false;if(k=='full')setTimeout(()=>{if(told=='full')a.hidden=true},6000)};
const paint=()=>{const n=Math.round(lvl);root.style.setProperty('--page',mix(lvl));root.style.setProperty('--lvl',col(n));root.style.setProperty('--n',lvl);
 $$('[data-n]').forEach(e=>e.textContent=pct(n));$('.pile .n').textContent=n;
 $$('[data-b]').forEach(e=>{e.style.setProperty('--p',n);e.style.setProperty('--c',col(n));e.classList.toggle('on',plug)});
 const row=(d,l,t)=>`<span class="col">${d}</span>`+l+'  '+t+'\n',lv=String(n).padStart(3)+'%';
 $('pre').innerHTML='<b>$</b> abtp\n'+row('Device','Level ','Status')+row('-------','------','-------')+row(T.page,(n<=10?`<em>${lv}</em>`:lv)+'  ',plug?'+':'-')+row('iPhone',' 82%  ','-')+row('Magic Mouse',' 18%  ','-');
 if(!plug){if(n<=10&&n>1)notify('low',T.low,T.lowT,T.plug,()=>{$('#install').scrollIntoView();setPlug(true)});
  else if(n>12||n<=1){$('#al').hidden=true;if(n>12)told=''}}
 else if(n==100)notify('full',T.full,T.fullT,'OK');};
const step=()=>{raf=0;const t=plug?100:target(),d=t-lvl;lvl=still||Math.abs(d)<.3?t:plug?Math.min(100,lvl+1.1):lvl+d*.22;paint();if(lvl!=t)raf=requestAnimationFrame(step)};
const kick=()=>{if(!raf)raf=requestAnimationFrame(step)};
let got=false,note='free';
const texts=()=>{$('#it').textContent=plug?T.h1:T.h;$('#ip').textContent=plug?T.p1:T.p;$('#go span').textContent=got?T.all:T.dl;$('#note').textContent=T[note];$('#off').hidden=!plug;$('.pr').setAttribute('aria-pressed',plug)};
const setPlug=v=>{plug=v;told='';$('#al').hidden=true;root.classList.toggle('plein',v);texts();kick()};
/* Every release is a pre-release for now, so GitHub's /releases/latest answers 404: ask the API
   for the newest DMG when the visitor clicks, and fall back to the releases page. */
const download=async()=>{let url=RELEASES;note='finding';texts();try{const r=await fetch('https://api.github.com/repos/MsieurPafi/AirBattery-Plus/releases?per_page=10',{signal:AbortSignal.timeout(4000)});if(r.ok)for(const v of await r.json()){const d=!v.draft&&/^v\d+\.\d+\.\d+$/.test(v.tag_name)&&v.assets.find(a=>a.name.endsWith('.dmg'));if(d){url=d.browser_download_url;break}}}catch{}note=url==RELEASES?'fallback':'started';texts();location.href=url};
$('#go').addEventListener('click',e=>{if(got||e.metaKey||e.ctrlKey||e.shiftKey)return;e.preventDefault();got=true;setPlug(true);download()});
$('.pr').addEventListener('click',()=>setPlug(!plug));$('#off').addEventListener('click',()=>setPlug(false));
$('#me').addEventListener('click',()=>setPlug(!plug));
addEventListener('scroll',kick,{passive:true});addEventListener('resize',kick);

/* Menu bar */
const pop=$('#pop'),mb=$('#mbtn'),open=v=>{pop.hidden=!v;mb.setAttribute('aria-expanded',v);if(v)$('#al').hidden=true;else paint()};
mb.addEventListener('click',()=>open(pop.hidden));$('#pop .x').addEventListener('click',()=>{open(false);mb.focus()});
document.addEventListener('click',e=>{if(!pop.hidden&&!e.target.closest('#pop,#mbtn'))open(false)});
addEventListener('keydown',e=>{if(e.key=='Escape'&&!pop.hidden){open(false);mb.focus()}});
const clock=()=>$('#clk').textContent=new Date().toLocaleString(T.date,{weekday:'short',day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'});clock();setInterval(clock,10000);
$('#cp').addEventListener('click',async()=>{try{await navigator.clipboard.writeText($('#cmd').textContent);$('#cp').textContent=T.copied}catch{getSelection().selectAllChildren($('#cmd'));$('#cp').textContent=T.sel}setTimeout(()=>$('#cp').textContent=T.copy,2000)});

/* The visitor's real battery, in browsers that expose it (Chrome, Edge). It stays in the page. */
try{navigator.getBattery?.().then(b=>{if(b.charging&&b.level==1)return;const l=document.createElement('li');l.innerHTML=`<button type="button">${ic('mac')}<span class="n">${T.me}</span><span class="num"></span><span class="b"><i></i>${bolt}</span></button>`;$('#pop li').after(l);
 const up=()=>{const p=Math.round(b.level*100),j=l.querySelector('.b');l.querySelector('.num').textContent=pct(p);j.style.setProperty('--p',p);j.style.setProperty('--c',col(p));j.classList.toggle('on',b.charging)};up();b.onlevelchange=b.onchargingchange=up}).catch(()=>{})}catch{}
texts();lvl=target();paint();
}
