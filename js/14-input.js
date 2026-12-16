/* ---------- input: mouse and keyboard, with gamepad support in 18-sandbox ---------- */
const K={};let jx=0,jy=0,jid=null,torchOn=true;
const pad=$('#pad');
/* the mouse only clicks: the camera follows you, and the arrow keys turn it */
pad.onmousedown=e=>{e.preventDefault();if(mode=='talk'){adv();return}if(mode=='battle'){battleClick(e);return}if(mode=='play'&&e.button==0)act.hit()};
const rel=()=>{jx=jy=0};
const fullscreen=()=>{try{const r=document.fullscreenElement?document.exitFullscreen():document.documentElement.requestFullscreen();if(r&&r.catch)r.catch(()=>toast('','Full screen isn’t available here. Press F11 instead.'))}catch(e){}};
const PAGE={KeyM:'map',Tab:'map',KeyB:'bag',KeyC:'wear',KeyJ:'log',Escape:'me',KeyP:'me'};
addEventListener('keydown',e=>{const k=e.code;if(e.ctrlKey||e.metaKey||e.altKey)return;if(mode!='panel'&&mode!='title'&&/^(Arrow|Space|Tab|Quote|Slash)/.test(k))e.preventDefault();if(e.repeat)return;K[k]=1;
 if((mode=='title'||mode=='panel'||mode=='talk')&&(k=='ArrowUp'||k=='ArrowDown')){const b=[...document.querySelectorAll(mode=='title'?'#ti button':mode=='talk'?'#dl .go button':'#pn button,#pn input')].filter(b=>!b.disabled&&b.offsetParent),i=b.indexOf(document.activeElement);if(b.length){e.preventDefault();b[(i+(k=='ArrowDown'?1:-1)+b.length)%b.length].focus();sfx('click')}return}if(mode=='qte'){const d=Math.max(DIR.indexOf(k),WA.indexOf(k));if(d>=0)hitQ(d);return}
 if(mode=='talk'){const b=document.querySelectorAll('#dl .go button'),n=/^(?:Digit|Numpad)([1-9])$/.exec(k);if(n&&D.lines[D.i][2]&&b[n[1]-1])b[n[1]-1].click();else if(k=='KeyE'||k=='Space'||k=='Enter'&&document.activeElement.tagName!='BUTTON')adv();return}
 if(mode=='panel'){if(k!='Tab'&&PAGE[k]){if(k=='Escape'||lastTab==PAGE[k]||!$('#pn .tb'))close();else{lastTab=PAGE[k];TABS[lastTab]()}}else if(k=='KeyE'&&!$('#pn .tb')&&!$('#pn .row'))close();return}
 if(mode=='battle'){battleKey(k);return}if(mode!='play')return;if(PAGE[k]){lastTab=PAGE[k];menu();return}if(k=='KeyE'){act.talk();return}if(drv){if(k=='KeyH')act.thr();return}
 if(k=='KeyX'){ST.jog=ST.jog?0:1;setST();toast('',ST.jog?'Jogging until you press X again':'Walking',1.4)}if(k=='KeyQ')act.eat();if(k=='KeyF'){torchOn=!torchOn;sfx('click')}if(k=='KeyG')throwB()});
addEventListener('keyup',e=>K[e.code]=0);addEventListener('blur',()=>{for(const k in K)K[k]=0;rel();if(mode=='play'&&!TEST){lastTab='me';menu()}});addEventListener('contextmenu',e=>e.preventDefault());
const moveDir=()=>{let x=jx+(K.KeyD?1:0)-(K.KeyA?1:0),y=jy+(K.KeyS?1:0)-(K.KeyW?1:0),l=hyp(x,y);if(l<.14)return null;const m=Math.min(1,l);x/=l;y/=l;const s=Math.sin(camY),c=Math.cos(camY);return[x*c+y*s,-x*s+y*c,m]};
/* the action box, bottom right: whatever you can do right now */
let hintT='';const hints=()=>{const c=cur&&(typeof cur.t=='function'?cur.t():cur.t),eat=G.pie+G.kvas,L=drv?[['W S','Gas, brake'],['A D','Steer'],['Space','Handbrake'],['H','Horn'],['E','Get out']]:bt?[]:inside?[['Esc','Menu']]:[...(ST.jog?[['X','Walk']]:[['Shift','Jog']]),['Space','Run'],['F','Flashlight'],['Q','Eat ('+eat+')'],['B','Bag'],['M','Map'],['Esc','Menu']];const r=([k,t],m)=>`<div class="${m?'now':''}">${t}<kbd>${k}</kbd></div>`,h=(c?r(['E',c],1):'')+(!drv&&!inside&&!bt&&prey()?r(['Click','Jump them'],1):'')+(ST.hint?L.map(x=>r(x)).join(''):'');if(h!=hintT){hintT=h;$('#ks').innerHTML=h;$('#ks').hidden=!h}};
