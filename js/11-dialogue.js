/* ---------- dialogue ---------- */
let D=null;
const talk=(n,lines,cb)=>{D={n,lines,i:0,c:0,cb};mode='talk';document.body.classList.add('cine');P.sp=0;P.st='idle';if(n){P.ry=Math.atan2(n.x-P.x,n.z-P.z);n.talk=1;n.lk=0;n.la=cl(ang(n.ry,P.ry+PI),-1.15,1.15);if(n.o.pose!='sit'&&!n.o.pose)n.ry=Math.atan2(P.x-n.x,P.z-n.z)}$('#hud').hidden=true;$('#dl').hidden=false;line()};
const line=()=>{const L=D.lines[D.i],me=L[0]=='Lyosha';$('#dl h2').textContent=L[0];D.txt=L[1];D.c=0;D.me=me;if(D.n)D.n.talk=me?0:1;P.talk=me?1:0;$('#dl p').textContent='';const g=$('#dl .go');g.replaceChildren();const b=(t,f,s)=>{const e=document.createElement('button');e.className='btn'+(s?' s':'');e.textContent=t;e.onclick=x=>{x.stopPropagation();f()};g.append(e);return e};if(L[2]){unlock();L[2].forEach((o,i)=>b((i+1)+'. '+o[0],()=>{endT();o[1]()},i));D.tm=D.t0=L[3]||0}else{D.tm=D.t0=0;b('Continue  E',adv)}$('#tm').style.width=D.t0?'100%':'0'};
const adv=()=>{if(!D)return;if(D.c<D.txt.length){D.c=D.txt.length;$('#dl p').textContent=D.txt;return}if(D.lines[D.i][2])return;if(++D.i<D.lines.length)line();else{const c=D.cb;endT();c&&c()}};
const endT=()=>{if(D&&D.n)D.n.talk=0;P.talk=0;D=null;$('#dl').hidden=true;$('#hud').hidden=false;mode='play';P.inv=1;document.body.classList.remove('cine');hudU();save();setTimeout(()=>mode=='play'&&lock(),0)};
$('#dl').onclick=adv;
/* ---------- cuts and reaction scenes ---------- */
let cut=null,Q=null;
const split=(s,f,cb)=>{cut={t:s,f,cb};mode='cut';P.sp=0;P.st='idle';$('#hud').hidden=true};
const DIR=['ArrowUp','ArrowRight','ArrowDown','ArrowLeft'],WA=['KeyW','KeyD','KeyS','KeyA'];
const qte=(n,t,cb)=>{Q={n,i:0,bad:0,cb,d:-1,t:0};mode='qte';P.sp=0;P.st='idle';$('#hud').hidden=true;$('#qt').hidden=false;$('#qt p').textContent=t;nextQ()};
const nextQ=()=>{let d;do d=Math.floor(Math.random()*4);while(d==Q.d);Q.d=d;Q.t=Q.m=1.5;document.querySelectorAll('#qt button').forEach((b,i)=>b.classList.toggle('on',i==d));$('#qt h2').textContent=(Q.n-Q.i)+' left'};
const hitQ=d=>{if(!Q)return;if(d==Q.d){Q.i++;sfx('tick');shake=.25;if(Q.i>=Q.n){const c=Q.cb;Q=null;$('#qt').hidden=true;$('#hud').hidden=false;mode='play';P.inv=1.5;c();return}}else{Q.bad++;Q.i=Math.max(0,Q.i-1);hp=Math.max(1,hp-6);G.nerve=Math.max(8,G.nerve-6);shake=.5;sfx('hurt')}nextQ()};
document.querySelectorAll('#qt button').forEach((b,i)=>b.onpointerdown=e=>{e.preventDefault();hitQ(i)});
