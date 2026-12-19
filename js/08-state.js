/* ---------- settings ---------- */
const KEYS=[['W A S D','Move'],['← →','Turn the camera'],['Click','Start a fight'],['Shift','Run'],['X','Jog or walk'],['E','Talk, open, drive'],['Q','Eat'],['G','Throw a bottle'],['B','Bag'],['F','Flashlight'],['C','Clothes'],['M','Map'],['J','Journal'],['Esc','Menu']];
const ST=Object.assign({cam:1,inv:0,hud:1,left:0,txt:1,map:1,shk:1,fov:56,view:1.2,exp:1.5,grain:0,vol:.8,follow:1,jog:0,hint:1,ps2:1,gho:.25,scan:0},(()=>{try{const o=JSON.parse(localStorage.getItem('zima93-pc'))||{};/* settings from before the clean picture: start from the new look, with the camera following */if(!o.v)for(const k of['ps2','scan','grain','follow'])delete o[k];/* the cheap PS2 picture is the default now, so the world can be drawn further */if((o.v||0)<3)delete o.ps2;/* and sharp, without the smear */if((o.v||0)<4)delete o.gho;return o}catch(e){return{}}})(),{v:4});
const setST=()=>{try{localStorage.setItem('zima93-pc',JSON.stringify(ST))}catch(e){}document.documentElement.style.setProperty('--ui',ST.hud);$('#mm').hidden=!ST.map;$('#grain').hidden=!ST.grain||!!ST.ps2;$('#crt').hidden=!ST.scan;document.body.classList.toggle('ps2',!!ST.ps2);R.toneMappingExposure=ST.exp};
/* ---------- game state ---------- */
const KEY_S='zima93-save-4';
/* q is the step of the story you are on: an index into OBJ in 12-story.js */
const fresh=()=>({q:0,lv:1,xp:0,pt:0,str:0,sta:0,sav:0,nerve:80,cash:2000,pie:2,kvas:1,items:{},took:{},gear:{body:'jacket',hand:'fists'},bag:['jacket','fists'],own:[],loot:{},dog:0,kos:0,t:0,inf:1,seen:[],car:null});
let G=fresh(),hp=80,en=60,mode='title',foes=[],drops=[],boss=null,tgt=null,shake=0,hitstop=0,clock=0,camY=PI,camP=.24,camIdle=9,dist=5.2,fightT=0,warm=0;
const maxHp=()=>80+G.sta*18+(G.lv-1)*6+gsum('hp'),atk=()=>8+G.str*3+(G.lv-1)+gsum('atk'),def=()=>gsum('ar'),need=()=>50+G.lv*35;
/* the last car you drove is remembered where you left it, so you are never stranded */
const save=()=>{const c=drv||CARS[G.lastCar];if(c&&!c.path&&G.own.includes(c.id))G.car=[c.id,c.x,c.z,c.ry];G.pos=inside?inside.back.slice():drv?[drv.x+Math.sin(drv.ry)*2.1,drv.z+Math.cos(drv.ry)*2.1,P.ry]:[P.x,P.z,P.ry];try{localStorage.setItem(KEY_S,JSON.stringify(G))}catch(e){}},load=()=>{try{return JSON.parse(localStorage.getItem(KEY_S))}catch(e){return null}};
/* money is kept in cents and shown in dollars */
const cost=c=>Math.round(c*(1-G.sav*.05)*(1-gsum('disc'))/5)*5,fmt=n=>Math.round(n).toLocaleString('en-US'),money=n=>'$'+(Math.round(n)/100).toFixed(2);
let toT=0;const toast=(a,b='',s=2.6)=>{const e=$('#to');e.textContent=b;const h=document.createElement('b');h.textContent=a;e.prepend(h);e.style.opacity=1;toT=s;h.hidden=!a};
const tmp=v3(0,0,0);const proj=(x,y,z)=>{tmp.set(x,y,z).project(cam);return[(tmp.x+1)/2*innerWidth,(1-tmp.y)/2*innerHeight,tmp.z<1]};
const pop=(c,t,color)=>{const[x,y,ok]=proj(c.x,gy(c.x,c.z)+2*(c.o.s||1),c.z);if(!ok)return;const e=document.createElement('span');e.className='dm';e.textContent=t;e.style.cssText=`left:${x-12+Math.random()*24}px;top:${y}px;color:${color}`;$('#dms').append(e);setTimeout(()=>e.remove(),800)};
const sparks=[...Array(26)].map(()=>{const s=sprite('#ffd9a0',.3,0);s.l=0;S.add(s);return s});let si=0;
const burst=(x,y,z,n,c,v=4)=>{while(n--){const s=sparks[si++%26];s.material.color.set(c);s.position.set(x,gy(x,z)+y,z);s.v=[(Math.random()-.5)*v,Math.random()*v*.7,(Math.random()-.5)*v];s.l=.4;s.scale.setScalar(.35)}};
const ring=new T.Mesh(new T.RingGeometry(.5,.6,20),new T.MeshBasicMaterial({color:'#d6303a',transparent:true,opacity:.9,depthWrite:false}));ring.rotation.x=-PI/2;ring.visible=false;S.add(ring);
