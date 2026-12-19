/* ---------- fight rules ----------
   Turn order, movement, hit chances, damage and what enemies decide. Nothing here draws or makes a sound:
   every action changes the fight at once and returns a list of events, which js/21-battle.js then plays out.
   tools/fights.js runs thousands of these in Node to check the balance. */
const FR={reach:2,long:2.5,face:2.6,hit:.85,foeHit:.74,crit:1.6,foeCrit:1.35,heavy:1.8,hurl:2,heavyCost:20,hurlCost:35,shove:3,bottle:11,away:14,dogRest:3,swing:1.7,charge:14};
const turnTo=(a,b)=>{let d=(b-a)%(2*Math.PI);if(d>Math.PI)d-=2*Math.PI;if(d<-Math.PI)d+=2*Math.PI;return d};

/* the ground around the fight, as half-metre squares; free(x,z) says whether a person can stand there */
const makeGrid=(free,cx,cz,half=20)=>{
  const s=.5,n=Math.round(half*2/s)+1,x0=cx-half,z0=cz-half,wall=new Uint8Array(n*n);
  for(let j=0;j<n;j++)for(let i=0;i<n;i++)wall[j*n+i]=free(x0+i*s,z0+j*s)?0:1;
  const at=(x,z)=>{const i=Math.round((x-x0)/s),j=Math.round((z-z0)/s);return i<0||j<0||i>=n||j>=n?-1:j*n+i},pos=k=>[x0+(k%n)*s,z0+Math.floor(k/n)*s];
  /* walking distance from a point to everywhere; people = [{x,z}] to walk around */
  const field=(x,z,people=[],max=1e9)=>{
    const d=new Float64Array(n*n).fill(1e9)/* not 32 bit: rounding makes long walks look shorter for ever */,prev=new Int32Array(n*n).fill(-1),shut=wall.slice(),heap=[];
    for(const p of people)for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++){const X=p.x+i*s,Z=p.z+j*s,k=at(X,Z);if(k<0)continue;const[a,b]=pos(k);if(Math.hypot(a-p.x,b-p.z)<.8)shut[k]=1}
    const push=(k,v)=>{let i=heap.length;heap.push([v,k]);while(i){const p=i-1>>1;if(heap[p][0]<=heap[i][0])break;[heap[p],heap[i]]=[heap[i],heap[p]];i=p}};
    const take=()=>{const r=heap[0],e=heap.pop();if(heap.length){heap[0]=e;let i=0;for(;;){let c=2*i+1;if(c>=heap.length)break;if(c+1<heap.length&&heap[c+1][0]<heap[c][0])c++;if(heap[c][0]>=heap[i][0])break;[heap[c],heap[i]]=[heap[i],heap[c]];i=c}}return r};
    const st=at(x,z);if(st<0)return{d,prev,shut};d[st]=0;push(st,0);
    while(heap.length){const[v,k]=take();if(v>d[k]||v>max)continue;const i=k%n,j=(k-i)/n;
      for(let b=-1;b<2;b++)for(let a=-1;a<2;a++){if(!a&&!b)continue;const I=i+a,J=j+b;if(I<0||J<0||I>=n||J>=n)continue;const q=J*n+I;if(shut[q]||a&&b&&(shut[j*n+I]||shut[J*n+i]))continue;const w=v+(a&&b?.7071:.5);if(w<d[q]-1e-6){d[q]=w;prev[q]=k;push(q,w)}}}
    return{d,prev,shut}};
  const clear=(x,z,X,Z,shut=wall)=>{const l=Math.hypot(X-x,Z-z),m=Math.ceil(l/.2);for(let i=1;i<=m;i++){const k=at(x+(X-x)*i/m,z+(Z-z)*i/m);if(k<0||shut[k])return false}return true};
  /* a path of corners, pulled tight */
  const path=(F,x,z,k)=>{const P=[];let q=k;while(q>=0){P.push(pos(q));q=F.prev[q]}P.reverse();P[0]=[x,z];const o=[P[0]];let i=0;while(i<P.length-1){let j=P.length-1;while(j>i+1&&!clear(...P[i],...P[j],F.shut))j--;o.push(P[j]);i=j}return o};
  return{n,s,x0,z0,half,wall,at,pos,field,clear,path}};
const pathLen=p=>p.reduce((a,q,i)=>i?a+Math.hypot(q[0]-p[i-1][0],q[1]-p[i-1][1]):0,0);

/* me: {x,z,ry,hp,mx,en,atk,ar,crit,str,move,reach,quick,nerve,dog,lv}; foes: [{x,z,ry,hp,mx,kind,dmg,r}] */
const makeBattle=({me,foes,grid,rand=Math.random,ambush=false})=>{
  const gap=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z)-Math.max(0,(b.r||.34)-.34)-Math.max(0,(a.r||.34)-.34),dir=(a,b)=>Math.atan2(b.x-a.x,b.z-a.z);
  const KIND={gop:{move:6,reach:FR.reach,quick:4},bat:{move:4.5,reach:FR.long,quick:1},boss:{move:5,reach:2.9,quick:2}};
  me.me=true;me.r=.34;me.dogCd=0;foes.forEach(f=>Object.assign(f,{...KIND[f.kind],...f,lost:ambush}));
  const E={me,foes,grid,over:null,rev:0,round:0};
  const live=()=>foes.filter(f=>!f.dead&&!f.fled),others=u=>[me,...live()].filter(o=>o!=u&&!o.dead);
  const roll=u=>rand()*12+(u.quick||0);E.queue=[me,...foes].map(u=>[ambush&&u==me?99:roll(u),u]).sort((a,b)=>b[0]-a[0]).map(q=>q[1]);
  Object.defineProperty(E,'turn',{get:()=>E.queue[0]});E.live=live;E.gap=gap;
  E.next=(n=8)=>{const q=E.queue.slice(),o=[],late=new Set(q.filter(u=>u.late));while(o.length<n&&q.length){const u=q.shift();o.push(u);const l=q[q.length-1];if(l&&late.has(l)){late.delete(l);q.splice(q.length-1,0,u)}else q.push(u)}return o};

  /* busy people do not turn round and do not hit you as you leave */
  const busy=u=>!!(u.lost||u.held||u.off||u.wind||u.stun||u.aim||u.dead);E.busy=busy;
  const behind=(a,t,x=a.x,z=a.z)=>!t.guard&&Math.abs(turnTo(t.ry,Math.atan2(x-t.x,z-t.z)))>1.95;E.behind=behind;
  const look=(t,a)=>{if(busy(t)||gap(a,t)>FR.face)return;if(t==me&&live().some(f=>f!=a&&gap(f,me)<FR.face&&Math.abs(turnTo(me.ry,dir(me,f)))<1))return;t.ry=dir(t,a)};
  E.chance=(a,t,o={},x,z)=>{let p=a==me?FR.hit:FR.foeHit;if(o.heavy)p-=.15;if(behind(a,t,x,z))p+=.2;if(a==me&&me.nerve<45)p-=.15;if(t.stun)p=1;return Math.min(.98,Math.max(.05,p))};
  E.damage=(a,t,m=1,o={},x,z)=>{const b=(a==me?me.atk*FR.swing:a.dmg)*m*(behind(a,t,x,z)?a==me?FR.crit:FR.foeCrit:1)*(t.stun?1.5:1);return Math.max(1,Math.round((b-(t==me?me.ar:0))*(t.guard?.5:1)))};
  const hurt=(t,d,ev)=>{t.hp-=d;if(t.hp<=0){t.hp=0;t.dead=true;E.queue=E.queue.filter(u=>u!=t);if(ev)ev.kill=true;if(t==me)E.over='lost';else if(t.kind=='boss'||!live().length)E.over='won'}};
  const strike=(a,t,m=1,o={})=>{const b=behind(a,t),p=E.chance(a,t,o);a.ry=dir(a,t);const e={t:o.t||'swing',a,b:t,behind:b,big:m>1.3,free:o.free};
    if(rand()>=p){e.miss=true;look(t,a);return e}
    const c=b||rand()<(a==me?me.crit:.05);e.crit=c;const raw=(a==me?me.atk*FR.swing:a.dmg)*m*(.9+rand()*.2)*(c?a==me?FR.crit:FR.foeCrit:1)*(t.stun?1.5:1);e.d=Math.max(1,Math.round((raw-(t==me?me.ar:0))*(t.guard?.5:1)));t.lost=false;hurt(t,e.d,e);if(!t.dead)look(t,a);return e};

  /* ---- walking ---- */
  let memo=null;const field=u=>{if(memo&&memo.u==u&&memo.rev==E.rev)return memo.F;const F=grid.field(u.x,u.z,others(u),u.mv+.8);memo={u,rev:E.rev,F};return F};E.field=()=>field(me);
  const walk=(u,p)=>{const ev=[],l=pathLen(p);if(l<.05)return ev;const end=p[p.length-1];
    for(const o of u==me?live():[me]){if(!o.react||busy(o)||gap(u,o)>(o.reach||2))continue;if(Math.hypot(end[0]-o.x,end[1]-o.z)<=(o.reach||2)+.2)continue;o.react=0;ev.push(strike(o,u,1,{free:true}));if(u.dead)return ev}
    u.mv=Math.max(0,u.mv-l);u.x=end[0];u.z=end[1];const q=p[p.length-2];u.ry=Math.atan2(end[0]-q[0],end[1]-q[1]);ev.push({t:'move',a:u,p});for(const o of others(u))look(o,u);E.rev++;
    if(u==me&&!E.over&&live().every(f=>Math.hypot(f.x-me.x,f.z-me.z)>FR.away))E.over='fled';return ev};
  E.pathTo=(u,x,z)=>{const F=field(u);let b=-1,e=1.2;const k0=grid.at(x,z);if(k0<0)return null;for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++){const k=grid.at(x+i*.5,z+j*.5);if(k<0||F.d[k]>u.mv)continue;const[a,c]=grid.pos(k),d=Math.hypot(a-x,c-z);if(d<e){e=d;b=k}}return b<0?null:grid.path(F,u.x,u.z,b)};
  /* the nearest square from which u can reach t; from behind when t cannot turn round */
  E.approach=(u,t,reach)=>{const ok=(x,z)=>Math.hypot(x-t.x,z-t.z)-Math.max(0,(t.r||.34)-.34)-Math.max(0,(u.r||.34)-.34)<=reach-.1&&grid.clear(x,z,t.x,t.z);const turns=t==me?!!t.guard||!live().some(f=>f!=u&&gap(f,me)<FR.face):!busy(t);
    if(ok(u.x,u.z)&&(turns||behind(u,t)||!u.mv))return[[u.x,u.z]];const F=field(u);let best=null,bs=1e9;const m=Math.ceil((reach+(t.r||.34))/.5)+1;
    for(let j=-m;j<=m;j++)for(let i=-m;i<=m;i++){const k=grid.at(t.x+i*.5,t.z+j*.5);if(k<0||F.d[k]>u.mv)continue;const[x,z]=grid.pos(k);if(!ok(x,z))continue;const v=F.d[k]-(!turns&&behind(u,t,x,z)?20:0);if(v<bs){bs=v;best=k}}
    if(ok(u.x,u.z)&&bs>=0)return[[u.x,u.z]];return best===null?null:grid.path(F,u.x,u.z,best)};

  /* ---- turns ---- */
  E.begin=()=>{const u=E.turn;u.mv=u.held?0:u.move;u.act=u.qk=1;u.guard=false;u.react=1;u.off=false;if(u==me){me.en=Math.min(60,me.en+5);me.dogCd=Math.max(0,me.dogCd-1);E.round++}E.rev++;return{t:'turn',a:u,next:E.next()}};
  E.end=()=>{const u=E.queue.shift(),l=E.queue[E.queue.length-1];u.held=false;if(l&&l.late){l.late=false;E.queue.splice(E.queue.length-1,0,u)}else E.queue.push(u);E.rev++};
  const delay=u=>{const i=E.queue.indexOf(u);if(i>0&&i<E.queue.length-1){E.queue[i]=E.queue[i+1];E.queue[i+1]=u}};

  /* ---- what you can do; each returns events, or a string saying why not ---- */
  const go=(t,reach,f)=>{const p=E.approach(me,t,reach);if(!p)return'Too far away';const ev=p.length>1?walk(me,p):[];if(!E.over)ev.push(...f());E.rev++;return ev};
  E.move=(x,z)=>{const p=E.pathTo(me,x,z);return p&&p.length>1?walk(me,p):'You can’t walk there'};
  E.attack=t=>{if(!me.act)return'You have used your action';return go(t,me.reach,()=>{me.act=0;me.en=Math.min(60,me.en+10);return[strike(me,t)]})};
  E.heavy=t=>{if(!me.act)return'You have used your action';if(me.en<FR.heavyCost)return'Not enough energy';return go(t,me.reach,()=>{me.act=0;me.en-=FR.heavyCost;me.late=true;return[strike(me,t,FR.heavy,{heavy:true})]})};
  E.guard=()=>{if(!me.act)return'You have used your action';me.act=0;me.guard=true;return[{t:'say',a:me,s:'Guard'}]};
  E.run=()=>{if(!me.act)return'You have used your action';me.act=0;me.mv+=me.move;E.rev++;return[{t:'say',a:me,s:'Run'}]};
  /* slide t away along a direction until something stops it */
  const slideTo=(t,a,len)=>{const sx=Math.sin(a),cz=Math.cos(a);let x=t.x,z=t.z,hit=null,l=0;while(l<len){const X=x+sx*.25,Z=z+cz*.25,k=grid.at(X,Z),o=others(t).find(q=>q!=me&&Math.hypot(q.x-X,q.z-Z)<.75);if(k<0||grid.wall[k]){hit='wall';break}if(o){hit=o;break}x=X;z=Z;l+=.25}const p=[[t.x,t.z],[x,z]];t.x=x;t.z=z;E.rev++;return{p,hit}};
  E.shove=t=>{if(!me.qk)return'You have used your quick action';if(t.kind=='boss')return'He doesn’t move';return go(t,FR.reach,()=>{me.qk=0;me.ry=dir(me,t);if(!busy(t)&&rand()>.85)return[{t:'shove',a:me,b:t,miss:true}];
      t.wind=t.lost=false;const s=slideTo(t,dir(me,t),FR.shove),e={t:'shove',a:me,b:t,p:s.p},ev=[e];if(s.hit){e.slam=true;e.d=Math.round(8+me.atk*.5+me.str*2);t.off=true;delay(t);hurt(t,e.d,e);if(s.hit!='wall'&&!E.over){const o=s.hit,d=Math.round(e.d/2),q={t:'bump',b:o,d};o.off=true;o.wind=false;hurt(o,d,q);ev.push(q)}}return ev})};
  E.hurl=t=>{if(!me.act)return'You have used your action';if(me.en<FR.hurlCost)return'Not enough energy';return go(t,FR.reach,()=>{me.act=0;me.en-=FR.hurlCost;const e=strike(me,t,FR.hurl,{t:'hurl'}),ev=[e];if(e.miss||t.kind=='boss')return ev;
      const o=live().filter(f=>f!=t&&Math.hypot(f.x-me.x,f.z-me.z)<6.5&&grid.clear(me.x,me.z,f.x,f.z)).sort((a,b)=>gap(me,a)-gap(me,b))[0],s=slideTo(t,o?dir(t,o):me.ry,o?Math.max(1,gap(t,o)-.6):3.5);e.p=s.p;t.off=true;t.wind=false;if(!t.dead)delay(t);
      for(const f of live())if(f!=t&&Math.hypot(f.x-t.x,f.z-t.z)<1.5){const q={t:'bump',b:f,d:Math.round((e.d||0)*.4)};f.off=true;f.wind=false;hurt(f,q.d,q);ev.push(q);if(E.over)break}return ev})};
  E.sees=t=>gap(me,t)<=FR.bottle&&grid.clear(me.x,me.z,t.x,t.z);
  E.bottle=t=>{if(!me.qk)return'You have used your quick action';if(gap(me,t)>FR.bottle)return'Too far away';if(!E.sees(t))return'Something is in the way';me.qk=0;me.ry=dir(me,t);const e={t:'bottle',a:me,b:t};if(rand()>=E.chance(me,t)){e.miss=true;return[e]}e.d=10+me.str*2+me.lv;t.lost=false;hurt(t,e.d,e);return[e]};
  /* guns. me.gun = {dmg, range, near, fall, hurtfall, spread}: from 'near' on, every metre costs 'fall' of the chance and 'hurtfall' of the damage; 'spread' also hits whoever stands that close to the target */
  E.gunChance=t=>{const g=me.gun,d=Math.max(0,gap(me,t)-g.near);let p=g.acc-d*g.fall;if(live().some(f=>!busy(f)&&gap(me,f)<1.9))p-=.2;if(me.nerve<45)p-=.12;if(behind(me,t))p+=.08;if(t.stun)p=1;return Math.min(.97,Math.max(.08,p))};
  E.gunDamage=t=>{const g=me.gun;return Math.max(4,Math.round((g.dmg+me.lv-Math.max(0,gap(me,t)-g.near)*g.hurtfall)*(t.stun?1.5:1)))};
  E.canShoot=t=>!me.gun?'You have no gun':!me.act?'You have used your action':me.ammo<1?'No '+me.gun.ammo:t&&gap(me,t)>me.gun.range?'Too far away':t&&!grid.clear(me.x,me.z,t.x,t.z)?'Something is in the way':'';
  E.shoot=t=>{const w=E.canShoot(t);if(w)return w;const g=me.gun,p=E.gunChance(t),d=E.gunDamage(t),e={t:'shot',a:me,b:t},ev=[e];me.act=0;me.ammo--;me.ry=dir(me,t);me.guard=false;E.rev++;
    if(rand()<p){const c=rand()<me.crit;e.crit=c;e.d=Math.round(d*(.9+rand()*.2)*(c?FR.crit:1));if(t.kind!='boss')t.wind=false;hurt(t,e.d,e)}else e.miss=true;
    if(g.spread)for(const f of live()){if(f==t||E.over||Math.hypot(f.x-t.x,f.z-t.z)>g.spread)continue;const q={t:'bump',b:f,d:Math.round(d*.5)};hurt(f,q.d,q);ev.push(q)}
    /* everybody hears it */for(const f of live())f.lost=false;return ev};
  E.dog=t=>{if(!me.dog)return'You have no dog';if(!me.qk)return'You have used your quick action';if(me.dogCd)return'Buster needs to catch his breath';me.qk=0;me.dogCd=FR.dogRest;const e={t:'dog',b:t,d:4+me.lv};t.lost=false;if(t.kind!='boss'){t.held=true;t.wind=false}hurt(t,e.d,e);E.rev++;return[e]};
  E.quick=()=>{if(!me.qk)return false;me.qk=0;return true};

  /* ---- what they do ---- */
  const closeIn=u=>{const F=field(u),D=grid.field(me.x,me.z);let b=-1,e=D.d[grid.at(u.x,u.z)];for(let k=0;k<F.d.length;k++)if(F.d[k]<=u.mv&&D.d[k]<e-.1){e=D.d[k];b=k}return b<0?[]:walk(u,grid.path(F,u.x,u.z,b))};
  const reachMe=(u,f)=>{const p=E.approach(u,me,u.reach);if(!p)return null;const ev=p.length>1?walk(u,p):[];if(!u.dead&&!E.over)ev.push(...f());return ev};
  const AI={
    gop(u){if(live().length==1&&u.hp<u.mx/3&&!u.held){const F=field(u);let b=-1,e=0;for(let k=0;k<F.d.length;k++)if(F.d[k]<=u.mv){const[x,z]=grid.pos(k),d=Math.hypot(x-me.x,z-me.z);if(d>e){e=d;b=k}}const ev=[{t:'say',a:u,s:'Runs for it'},...(b<0?[]:walk(u,grid.path(F,u.x,u.z,b)))];if(!u.dead&&e>11){u.fled=true;E.queue=E.queue.filter(q=>q!=u);E.over=E.over||'won';ev.push({t:'gone',a:u})}return ev}
      return reachMe(u,()=>[strike(u,me)])||closeIn(u)},
    bat(u){if(u.wind){u.mv=Math.min(u.mv,2);const ev=reachMe(u,()=>[strike(u,me,1.9)]);u.wind=false;return ev||[{t:'miss',a:u},...closeIn(u)]}
      const ev=reachMe(u,()=>[]),o=ev||closeIn(u);if(!u.dead&&!E.over&&gap(u,me)<6.5){u.wind=true;u.ry=dir(u,me);o.push({t:'wind',a:u})}return o},
    boss(u){if(u.stun){u.stun=false;u.rest=1;return[{t:'say',a:u,s:'Getting up'}]}
      const ev=[];if(!u.called&&u.hp<u.mx/2){u.called=1;const a=dir(me,u);const fresh=[-1,1].map(s=>{const x=u.x+Math.sin(a+s*1.2)*4,z=u.z+Math.cos(a+s*1.2)*4;const F=grid.field(u.x,u.z);let b=grid.at(u.x,u.z),e=1e9;for(let k=0;k<F.d.length;k++)if(F.d[k]<9){const[X,Z]=grid.pos(k),d=Math.hypot(X-x,Z-z);if(d<e){e=d;b=k}}const[X,Z]=grid.pos(b);const f={kind:'gop',x:X,z:Z,ry:a+Math.PI,hp:32,mx:32,dmg:7,r:.34,...KIND.gop};foes.push(f);E.queue.push(f);return f});ev.push({t:'call',a:u,fresh})}
      if(u.aim){const A=u.aim;u.aim=null;u.ry=A;const sx=Math.sin(A),cz=Math.cos(A),from=[u.x,u.z];let l=0,wall=false,struck=false;while(l<FR.charge){const X=u.x+sx*.25,Z=u.z+cz*.25,k=grid.at(X,Z);if(k<0){break}if(grid.wall[k]){wall=l>.5||true;break}u.x=X;u.z=Z;l+=.25;if(!struck&&Math.hypot(me.x-X,me.z-Z)<1.25)struck=true}
        const e={t:'charge',a:u,b:me,p:[from,[u.x,u.z]],struck,wall};if(struck){e.d=Math.max(1,Math.round((u.dmg*1.6-me.ar)*(me.guard?.5:1)));hurt(me,e.d,e);if(!me.dead){const side=turnTo(A,dir(u,me))>0?1:-1;let b=null;for(const a of[A+side*1.57,A-side*1.57,A+Math.PI])for(const r of[1.8,1.3]){const X=u.x+Math.sin(a)*r,Z=u.z+Math.cos(a)*r,k=grid.at(X,Z);if(!b&&k>=0&&!grid.wall[k]&&!live().some(f=>f!=u&&Math.hypot(f.x-X,f.z-Z)<.7))b=[X,Z]}if(b&&Math.hypot(me.x-u.x,me.z-u.z)<1.3){e.to=b;[me.x,me.z]=b}}}else if(wall){e.stun=true;u.stun=true}u.rest=2;E.rev++;return[...ev,e]}
      u.rest=(u.rest||0)-1;if(u.rest<=0&&grid.clear(u.x,u.z,me.x,me.z)){u.aim=dir(u,me);u.ry=u.aim;ev.push({t:'aim',a:u,ry:u.aim});return ev}
      return[...ev,...(reachMe(u,()=>[strike(u,me)])||closeIn(u))]}};
  E.foeTurn=()=>{const u=E.turn;if(u.lost){u.lost=false;u.ry=dir(u,me);return[{t:'say',a:u,s:'Surprised'}]}return AI[u.kind](u)};
  return E};
if(typeof module!='undefined')module.exports={FR,makeGrid,makeBattle,pathLen,turnTo};
