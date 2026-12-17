/* cast */
const P=person({m:'lyosha',x:-20,z:16,ry:PI,idle:'idle'});P.hero=1;
/* The kiosk seller is the only person with a fixed place in the street. Add characters here; talk(N.name,[['Name','Line']]) makes them speak */
const N={
 seller:person({m:'marat',x:11.4,z:40.2,ry:PI,wear:{hat:['cap','#4a3f3c'],neck:['scarf','#a07a38',1],coat:['#75502f','#cfc0a0',2],gloves:['#3a3430',1]},idle:'nerv'})};
for(let i=0;i<12;i++)rnd();/* the world is built from one run of random numbers: this keeps the city laid out as it always was */
/* dog */
const dog=(()=>{const c={x:-31,z:-12,ry:1,sp:0,ph:0,cd:0,g:new T.Group(),r:.25};const r=rig('dog','dog',0);c.g.add(r.G);c.B=r.B;const sh=new T.Mesh(new T.PlaneGeometry(.8,1.3),blobM);sh.rotation.x=-PI/2;sh.position.y=.06;c.g.add(sh);S.add(c.g);return c})();
const XA=v3(1,0,0);const dogPose=(dt)=>{const B=dog.B,run=cl(dog.sp/6,0,1),A=dog.sp>.2?lp(.38,.75,run):0;dog.amp=lp(dog.amp||0,A,1-Math.exp(-9*dt));dog.g.updateMatrixWorld(true);dog.g.getWorldQuaternion(qd);const inv=qd.clone().invert(),t=(n,a,ax=XA)=>{const o=B[n];if(!o)return;o.quaternion.copy(o.rq);if(!a)return;qc.setFromAxisAngle(ax,a);spin(o,qd.clone().multiply(qc).multiply(inv))},p=dog.ph,a=dog.amp,g=run>.5?.5:PI;
 t('L_UpperArm',Math.sin(p)*a);t('R_UpperArm',Math.sin(p+g)*a);t('L_Forearm',-Math.max(0,Math.cos(p))*a*1.1);t('R_Forearm',-Math.max(0,Math.cos(p+g))*a*1.1);t('L_Thigh',Math.sin(p+PI)*a);t('R_Thigh',Math.sin(p+PI+g)*a);t('L_Calf',Math.max(0,Math.cos(p+PI))*a*.9);t('R_Calf',Math.max(0,Math.cos(p+PI+g))*a*.9);t('Spine1',Math.sin(p*1)*a*.1);
 t('Neck',-.25+Math.sin(clock*1.3)*.06-run*.2);t('Head',Math.sin(clock*.7)*.1);t('Tail',-.5+run*-.4);t('Tail1',Math.sin(clock*(G.dog?13:4))*.35,v3(0,1,0));dog.g.position.y=gy(dog.x,dog.z)+Math.abs(Math.sin(p))*a*.05};
