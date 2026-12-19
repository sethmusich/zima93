/* ---------- story: empty, ready for a new one ---------- */
/* The steps of the story, in order, each ['What to do',()=>[x,z]]. G.q is the step you are on; the line under your health,
   the arrow and the map follow it by themselves, and setQ(n) moves to step n.
   Tools: talk(person,lines,then) for speech and choices (11-dialogue.js), split() for a camera cut, qte() for a reaction scene,
   foe(kind,x,z,group,{passive:1}) for somebody who waits (10-combat.js), ACT.push({o:{x,z},t:'Prompt',r:1.7,ok:()=>true,f(){}}) for anything to use,
   redW=1 for the red world and warm=.01 to bring the heating, and the clear sky, back. */
const OBJ=[];
const setQ=q=>{G.q=q;const t=OBJ[q];if(t)toast('',t[0]);hudU();save()};
const give=(t,s)=>{toast(t,s);sfx('coin')};
/* everything E can do, wherever it is; other files add to this */
const ACT=[{o:N.seller,t:'Buy something at the Kwik Shop',f:()=>shop()},
 {o:dog,t:'Feed the dog a hot dog',ok:()=>!G.dog,f(){if(!G.pie){toast('','You have no hot dogs.',1.5);return}G.pie--;G.dog=1;sfx('bark');nerve(20);toast('Buster follows you','He growls at things before you see them.');save()}}];
let cur=null,other=0,ow=0,redW=0,ghostT=20,hbT=0;
