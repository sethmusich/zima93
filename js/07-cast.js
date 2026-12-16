/* cast */
const P=person({m:'lyosha',x:-20,z:16,ry:PI,idle:'idle'});P.hero=1;
const N={
 nina:person({m:'nina',x:-15.4,z:16.6,ry:PI,s:.95,wear:{hat:['shawl','#7d3a38'],neck:['scarf','#8f8672']},idle:'fwait'}),
 marat:person({m:'marat',x:11.4,z:40.2,ry:PI,wear:{hat:['cap','#3a3138'],neck:['scarf','#a07a38']},idle:'nerv'}),
 misha:person({m:'misha',x:-121.5,z:72,ry:PI/2,wear:{hat:['ushanka','#4a4248','#5a4c48'],neck:['scarf','#4a4f58']},pose:'sit'}),
 sveta:person({m:'sveta',x:46,z:41.4,ry:PI-.3,wear:{neck:['scarf','#4f8f86'],hat:['beanie','#5c2f2c']},pose:'guitar'})};
{const g=new T.Group(),m=c=>new T.MeshLambertMaterial({color:c}),a=new T.Mesh(cyl(.17,.17,.09,10),m('#b9773a')),b=new T.Mesh(cyl(.13,.13,.09,10),m('#b9773a')),n=new T.Mesh(box(.6,.05,.04),m('#4b3026')),h=new T.Mesh(cyl(.05,.05,.1,8),m('#1c1620'));a.rotation.x=b.rotation.x=h.rotation.x=PI/2;a.position.x=-.12;b.position.x=.1;h.position.x=-.02;n.position.x=.45;g.add(a,b,n,h);g.position.set(-.02,.14,.21);g.rotation.z=.35;N.sveta.J.tor.add(g);
 const t=new T.Mesh(box(.9,.06,.9),m('#7f4d38'));t.position.set(-120.4,.75,72);S.add(t);const l=new T.Mesh(cyl(.07,.1,.75,6),m('#5b4f5d'));l.position.set(-120.4,.37,72);S.add(l);
 const bd=new T.Mesh(new T.PlaneGeometry(.66,.66),new T.MeshLambertMaterial({map:cv(64,64,g=>{for(let y=0;y<8;y++)for(let x=0;x<8;x++){g.fillStyle=(x+y)%2?'#5c3a2c':'#efe0c4';g.fillRect(x*8,y*8,8,8)}})}));bd.rotation.x=-PI/2;bd.position.set(-120.4,.785,72);S.add(bd);for(let i=0;i<11;i++){const q=new T.Mesh(cyl(.012,.03,.1+(i%3)*.03,6),m(i%2?'#2a1e22':'#f4ead8'));q.position.set(-120.4-.29+(i*5%8)*.083,.84,72-.29+(i*3%8)*.083);S.add(q)}
 const st=new T.Mesh(box(.5,.45,.5),m('#8d6a44'));st.position.set(-121.6,.22,72);S.add(st);round(-120.7,72,1)}
/* dog */
const dog=(()=>{const c={x:-31,z:-12,ry:1,sp:0,ph:0,cd:0,g:new T.Group(),r:.25};const r=rig('dog','dog',0);c.g.add(r.G);c.B=r.B;const sh=new T.Mesh(new T.PlaneGeometry(.8,1.3),blobM);sh.rotation.x=-PI/2;sh.position.y=.06;c.g.add(sh);S.add(c.g);return c})();
const XA=v3(1,0,0);const dogPose=(dt)=>{const B=dog.B,run=cl(dog.sp/6,0,1),A=dog.sp>.2?lp(.38,.75,run):0;dog.amp=lp(dog.amp||0,A,1-Math.exp(-9*dt));dog.g.updateMatrixWorld(true);dog.g.getWorldQuaternion(qd);const inv=qd.clone().invert(),t=(n,a,ax=XA)=>{const o=B[n];if(!o)return;o.quaternion.copy(o.rq);if(!a)return;qc.setFromAxisAngle(ax,a);spin(o,qd.clone().multiply(qc).multiply(inv))},p=dog.ph,a=dog.amp,g=run>.5?.5:PI;
 t('L_UpperArm',Math.sin(p)*a);t('R_UpperArm',Math.sin(p+g)*a);t('L_Forearm',-Math.max(0,Math.cos(p))*a*1.1);t('R_Forearm',-Math.max(0,Math.cos(p+g))*a*1.1);t('L_Thigh',Math.sin(p+PI)*a);t('R_Thigh',Math.sin(p+PI+g)*a);t('L_Calf',Math.max(0,Math.cos(p+PI))*a*.9);t('R_Calf',Math.max(0,Math.cos(p+PI+g))*a*.9);t('Spine1',Math.sin(p*1)*a*.1);
 t('Neck',-.25+Math.sin(clock*1.3)*.06-run*.2);t('Head',Math.sin(clock*.7)*.1);t('Tail',-.5+run*-.4);t('Tail1',Math.sin(clock*(G.dog?13:4))*.35,v3(0,1,0));dog.g.position.y=gy(dog.x,dog.z)+Math.abs(Math.sin(p))*a*.05};
