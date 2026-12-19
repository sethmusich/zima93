/* ---------- foes ---------- */
const bars=c=>{const a=new T.Sprite(new T.SpriteMaterial({color:'#1c1226',depthTest:false})),b=new T.Sprite(new T.SpriteMaterial({color:'#d6303a',depthTest:false}));a.scale.set(.84,.11,1);b.scale.set(.8,.07,1);a.position.y=b.position.y=2.15;a.renderOrder=5;b.renderOrder=6;a.visible=b.visible=false;c.root.add(a,b);c.b0=a;c.b1=b};
const foe=(kind,x,z,grp,o={})=>{const bat=kind=='bat',v=Math.random();const c=person(kind=='boss'?{m:'stoker',x,z,s:1.2,bulk:1.2,blank:1,furn:1,weapon:'shovel'}:bat?{m:'cold2',x,z,s:1.03,blank:1,weapon:'bat'}:{m:v<.6?'cold1':'cold3',x,z,s:rr(.96,1.03),blank:1,tint:pick(['#fff','#c9d2dc','#b9bfb4','#d8c8c4']),wear:v<.3?{hat:['beanie','#3a3d42']}:{}});
 c.kind=kind;c.hp=c.mx=kind=='boss'?330:bat?54:32;c.dmg=kind=='boss'?17:bat?11:7;c.hx=x;c.hz=z;c.grp=grp;c.cd=rr(.4,1.4);c.ry=rr(0,6);c.boss=kind=='boss'?c:null;if(kind!='boss')bars(c);Object.assign(c,o);foes.push(c);return c};
const GR={play:{x:5,z:3,f:()=>[['gop',3,3],['gop',8,1],['gop',6,5]]},path:{x:-28,z:-35,f:()=>[['gop',-27,-34],['gop',-31,-36]]},gar:{x:-55,z:-35,f:()=>[['bat',-53,-35],['gop',-56,-33.5],['bat',-58,-36.5]]},yard:{x:16,z:-47,f:()=>[['bat',14,-45],['gop',16,-49],['bat',19,-46]]}};
const spawn=n=>{GR[n].f().forEach(([k,x,z])=>foe(k,x,z,n));GR[n].t=0};
const alive=g=>foes.some(f=>f.grp==g&&f.st!='ko');
const setup=()=>{if(bt){const m=mode;mode='';endBattle();mode=m}graceT=0;$('#bs').hidden=true;foes.slice().forEach(gone);foes=[];drops.forEach(d=>S.remove(d.m));drops=[];boss=null;for(const n in GR)if(!GR[n].lazy)spawn(n);else GR[n].up=0;if(drv){drv.vx=drv.vz=0;drv.sp=0;lightsOn(drv,false);drv=null;P.root.visible=true;$('#hud').classList.remove('car')}fare=null;inside=null;P.sit=0;P.o.pose=0;P.clip=0;applyWear();warm=0;M.wd.emissiveIntensity=warm;dog.x=G.dog?-19:-31;dog.z=G.dog?13:-12;
 P.x=-20;P.z=12;P.ry=PI;P.st='idle';camY=0;hp=maxHp();en=60;hudU()};
const drop=(x,z,rub,usd,pie)=>{const m=new T.Group(),k=new T.Mesh(pie?new T.SphereGeometry(.13,7,5):box(.26,.04,.13),new T.MeshLambertMaterial({color:pie?'#d99a4e':usd?'#7fae7c':'#d08a7c',emissive:'#33221a'}));const s=sprite(usd?'#9fffb0':'#ffd08a',.9,.6);m.add(k,s);m.position.set(x,gy(x,z)+.4,z);S.add(m);drops.push({m,rub,usd,pie,t:0})};
/* ---------- combat ---------- */
const hurtFoe=(f,d,kx,kz,big)=>{if(f.st=='ko'||f.gone)return;const cr=Math.random()<.06+G.sav*.05+gsum('crit');d=Math.round(d*(cr?1.8:1)*(.9+Math.random()*.2)*(f.st=='stun'?1.5:1));if(f.passive)wake(f);landHit(f,d,kx,kz,big,cr)};
/* everything that happens when a blow lands, whoever worked out the number */
const landHit=(f,d,kx,kz,big,cr)=>{f.hp-=d;f.fl=.09;pop(f,cr?d+'!':d,cr?'#ffc489':'#d9dcd6');burst(f.x,1.3,f.z,big?8:5,f.boss?'#ff8a3a':'#dfe8ea',big?7:4);hitstop=big?.09:.05;shake=Math.max(shake,big?.25:.1);sfx(big?'big':'hit');f.vx=kx;f.vz=kz;fightT=5;
 if(f.b0){f.b0.visible=f.b1.visible=true;const r=Math.max(.01,f.hp/f.mx);f.b1.scale.x=.8*r;f.b1.center.x=.5/r}
 if(f.hp<=0){f.st='ko';f.k=0;if(f.b0)f.b0.visible=f.b1.visible=false;G.kos++;nerve(3);gain(f.kind=='boss'?180:f.kind=='bat'?30:18);if(f.kind!='boss'){const r=Math.random();drop(f.x+.4,f.z,Math.round(rr(100,400)/5)*5,0);if(f.kind=='bat'&&r<.75)drop(f.x-.4,f.z+.3,Math.round(rr(300,900)/5)*5,0);else if(r<.35)drop(f.x-.4,f.z,0,0,1);if(G.gear.gun&&Math.random()<(f.kind=='bat'?.5:.2)){const k=GEAR[G.gear.gun].gun.item,n=k=='shells'?1:3;G.items[k]=(G.items[k]||0)+n;setTimeout(()=>toast('',`+${n} ${THING[k].p}`,1.6),700)}}onKo(f)}
 else if(!f.boss||big&&f.st!='charge'&&f.st!='stun'&&Math.random()<.35){if(f.st!='stun'){f.st='hurt';f.k=0;f.dur=big?.55:.3}}};
const wake=f=>{foes.forEach(o=>{if(o.grp==f.grp)o.passive=0})};
const faint=(a,b)=>{P.st='ko';P.k=0;mode='ko';toast(a,b,3);setTimeout(()=>{if(mode=='ko')revive()},TEST?0:3200)};
const nerve=n=>{if(warm&&n<0)return;if(n<0)n*=1-Math.min(.7,gsum('nv'));G.nerve=cl(G.nerve+n,0,100);if(G.nerve<=0&&mode=='play')faint('Your nerve breaks')};
const revive=()=>{const l=Math.round(G.cash*.2);G.cash-=l;G.nerve=Math.max(G.nerve,50);setup();mode='play';toast('Back at your own door',l?`Your pockets are lighter: −${money(l)}`:'');save()};
const gain=n=>{G.xp+=n;while(G.xp>=need()){G.xp-=need();G.lv++;G.pt++;hp=maxHp();en=60;setTimeout(()=>{toast('Level '+G.lv,'Spend your point in the menu.',3);sfx('lvl')},500)}};
const onKo=f=>{if(f.boss){fightT=0;foes.forEach(o=>{if(o!=f&&o.grp=='boss'&&o.st!='ko'){o.st='ko';o.k=0;if(o.b0)o.b0.visible=o.b1.visible=false}})}};
const near=(r)=>{let b=null,d=r;for(const f of foes){if(f.st=='ko'||f.passive)continue;const e=hyp(f.x-P.x,f.z-P.z)-f.r;if(e<d){d=e;b=f}}return b};
const act={hit(){if(mode!='play'||drv)return;stand();if(P.st!='idle')return;const t=inside?null:prey();if(t&&startBattle(t.grp,{ambush:!t.ag}))return;P.cb=P.k2>0?(P.cb+1)%3:0;P.st='atk';P.k=0;P.dur=P.cb==2?.46:.34;P.ry=camY+PI;sfx('whoosh')},
 thr(){if(drv){sfx('horn');PEDS.forEach(c=>{if(hyp(c.x-drv.x,c.z-drv.z)<12)c.scare=2})}},
 eat(){if(mode!='play'||drv)return;if(hp>=maxHp()&&en>=60){toast('','You are full.',1.2);return}if(G.pie>0&&hp<maxHp()){G.pie--;hp=Math.min(maxHp(),hp+45);pop(P,'+45','#8fe6a0');sfx('eat')}else if(G.kvas>0){G.kvas--;en=60;nerve(12);hp=Math.min(maxHp(),hp+12);pop(P,'Energy','#4fc4b8');sfx('eat')}else toast('','No food left. Leone’s and the Kwik Shop sell hot dogs.',1.8)},
 talk(){if(mode!='play')return;if(drv){leave();return}if(cur)cur.f()}};
