/* plays many fights without drawing them, to check the rules and the balance: node tools/fights.js */
const{makeGrid,makeBattle}=require('../js/20-rules.js');const assert=require('assert');
let seed=1;const rand=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};
const HP={gop:[32,7,.34],bat:[54,11,.34],boss:[330,30,.5]};
const fight=(kinds,play,o={})=>{const walls=o.walls||((x,z)=>!(x>5&&x<6&&z>-6&&z<6)&&Math.abs(x)<17&&Math.abs(z)<17),g=makeGrid(walls,0,0);
 const me={x:0,z:0,ry:0,hp:80,mx:80,en:60,atk:8,ar:0,crit:.06,str:0,move:6,reach:2,quick:3,nerve:80,dog:0,lv:1,pies:2,bottles:1,...o.me};me.hp=me.mx;
 const foes=kinds.map((k,i)=>({kind:k,x:(i-(kinds.length-1)/2)*2.6,z:6.5+(i%2),ry:Math.PI,hp:HP[k][0],mx:HP[k][0],dmg:HP[k][1],r:HP[k][2]}));const E=makeBattle({me,foes,grid:g,rand,ambush:o.ambush});let n=0;
 while(!E.over){assert(++n<900,'a fight never ended');E.begin();if(E.turn==me)play(E,me);else E.foeTurn();for(const u of[me,...E.live()]){assert(isFinite(u.x+u.z+u.hp),'bad number');const k=g.at(u.x,u.z);assert(k>=0&&!g.wall[k],u.kind+' stands in a wall')}if(!E.over&&E.queue.length>1)E.end()}return{won:E.over=='won',hp:me.hp/me.mx,rounds:E.round}};
/* long walks through a maze must finish */{const g=makeGrid((x,z)=>Math.abs(z)<18&&!(Math.round(x)%4==0&&(Math.round(x)%8==0?z>-16:z<16)),0,0),t=Date.now(),F=g.field(-18,-17);let far=0;for(const v of F.d)if(v<1e8)far=Math.max(far,v);assert(far>120,'the maze should be long');assert(Date.now()-t<400,'pathfinding is slow')}
const near=E=>E.live().sort((a,b)=>E.gap(E.me,a)-E.gap(E.me,b));const ok=r=>Array.isArray(r);
const spam=E=>{for(const t of near(E)){if(ok(E.attack(t)))return}const t=near(E)[0];const F=E.field();let b,e=1e9;for(let k=0;k<F.d.length;k++)if(F.d[k]<=E.me.mv){const[x,z]=E.grid.pos(k),d=Math.hypot(x-t.x,z-t.z);if(d<e&&d>1){e=d;b=[x,z]}}if(b)E.move(...b)};
const careful=(E,me)=>{if(me.hp<me.mx*.5&&me.pies&&E.quick()){me.pies--;me.hp=Math.min(me.mx,me.hp+45)}const L=near(E);
 const bossAim=L.find(f=>f.aim!=null);if(bossAim){for(const s of[1,-1])if(ok(E.move(me.x+Math.cos(bossAim.aim)*3*s,me.z-Math.sin(bossAim.aim)*3*s)))break;return}
 const w=L.find(f=>f.wind);if(w&&!E.over)E.shove(w);if(!E.over&&me.dog)E.dog(near(E)[0]);if(E.over)return;
 const t=near(E).sort((a,b)=>(b.off||b.held||b.stun?1:0)-(a.off||a.held||a.stun?1:0)||a.hp-b.hp);for(const f of t){const r=L.length>1&&me.en>=35&&f.kind!='boss'?E.hurl(f):L.length>1&&me.en>=20?E.heavy(f):E.attack(f);if(ok(r))break}if(E.over)return;
 if(me.act)spam(E);if(E.over)return;if(me.qk&&me.bottles){const f=near(E)[0];if(f&&ok(E.bottle(f)))me.bottles--}if(!E.over&&me.qk){const f=near(E)[0];if(f&&E.gap(me,f)<2)E.shove(f)}};
const shooter=(E,me)=>{if(me.hp<me.mx*.5&&me.pies&&E.quick()){me.pies--;me.hp=Math.min(me.mx,me.hp+45)}const L=near(E);if(me.qk&&L[0]&&E.gap(me,L[0])<2)E.shove(L[0]);if(E.over)return;for(const t of near(E))if(ok(E.shoot(t)))return;spam(E)};
const table=(name,k,o)=>{const row=[name];for(const p of[spam,careful]){const R=Array.from({length:o&&o.n||1500},()=>fight(k,p,o)),w=R.filter(r=>r.won);row.push(`${p.name}: wins ${Math.round(w.length/R.length*100)}%, health left ${Math.round(w.reduce((a,r)=>a+r.hp,0)/(w.length||1)*100)}%, ${(R.reduce((a,r)=>a+r.rounds,0)/R.length).toFixed(1)} rounds`)}console.log(row.join('\n   '))};
table('1 thug',['gop']);table('2 thugs',['gop','gop']);table('3 thugs (first gang)',['gop','gop','gop']);table('3 thugs, ambush',['gop','gop','gop'],{ambush:true});
table('garages: 2 bats, 1 thug, level 3, pipe, dog',['bat','gop','bat'],{me:{mx:110,atk:17,lv:3,str:1,dog:1,reach:2.5}});
table('the big one, level 6, stick, armour, dog',['boss'],{n:400,me:{mx:180,atk:25,lv:6,str:2,ar:3,dog:1,reach:2.5}});
/* guns: they should help, and not settle everything while the rounds last */
const PM={dmg:23,acc:.9,range:18,near:4,fall:.035,hurtfall:.3,ammo:'rounds'},SAW={dmg:46,acc:.95,range:9,near:3,fall:.07,hurtfall:5,spread:1.7,ammo:'shells'};
for(const[n,k,o]of[['3 thugs, revolver, 12 rounds',['gop','gop','gop'],{me:{gun:PM,ammo:12}}],['3 thugs, revolver, 4 rounds',['gop','gop','gop'],{me:{gun:PM,ammo:4}}],['3 thugs, sawn-off, 4 shells',['gop','gop','gop'],{me:{gun:SAW,ammo:4}}],['garages, level 3, revolver',['bat','gop','bat'],{me:{mx:110,atk:13,lv:3,str:1,gun:PM,ammo:12}}],['the big one, level 6, revolver',['boss'],{n:300,me:{mx:180,atk:25,lv:6,str:2,ar:3,reach:2.5,gun:PM,ammo:12}}]]){const R=Array.from({length:o.n||1500},()=>fight(k,shooter,{...o,me:{...o.me}})),w=R.filter(r=>r.won);console.log(`${n}: wins ${Math.round(w.length/R.length*100)}%, health left ${Math.round(w.reduce((a,r)=>a+r.hp,0)/(w.length||1)*100)}%, ${(R.reduce((a,r)=>a+r.rounds,0)/R.length).toFixed(1)} rounds`)}
