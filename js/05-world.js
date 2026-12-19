/* defined out here so that it holds on to nothing */
function dropA(){this.array=null}
/* Triangles that are both thin and short (icicles, small fittings) go last in their piece of the city. From far away they would
   be about a pixel, so chunkLod() in 15-sim.js simply stops drawing before it reaches them. Long thin things, such as lamp
   posts, always stay. THIN is [metres away, width, length] */
const THIN=[[26,.045,.5],[55,.14,.8]],triC=(p,i)=>{const a=hyp(p[i+3]-p[i],p[i+4]-p[i+1],p[i+5]-p[i+2]),b=hyp(p[i+6]-p[i+3],p[i+7]-p[i+4],p[i+8]-p[i+5]),c=hyp(p[i]-p[i+6],p[i+1]-p[i+7],p[i+2]-p[i+8]),s=(a+b+c)/2,L=Math.max(a,b,c,1e-6),w=2*Math.sqrt(Math.max(0,s*(s-a)*(s-b)*(s-c)))/L;return w<THIN[0][1]&&L<THIN[0][2]?2:w<THIN[1][1]&&L<THIN[1][2]?1:0};
const CHUNKS=[];for(const k in B){const b=B[k],cells={},cls=new Uint8Array(b.p.length/9);for(let i=0;i<cls.length;i++)cls[i]=triC(b.p,i*9);for(let i=0;i<b.p.length;i+=9){const x=(b.p[i]+b.p[i+3]+b.p[i+6])/3,z=(b.p[i+2]+b.p[i+5]+b.p[i+8])/3,q=Math.floor(x/24)+','+Math.floor(z/24);(cells[q]||(cells[q]=[])).push(i/9)}
 for(const q in cells){const t=cells[q].sort((x,y)=>cls[x]-cls[y]),P=new Float32Array(t.length*9),N=new Float32Array(t.length*9),U=new Float32Array(t.length*6),K=new Float32Array(t.length*9);t.forEach((f,i)=>{for(let e=0;e<9;e++){P[i*9+e]=b.p[f*9+e];N[i*9+e]=b.n[f*9+e];K[i*9+e]=b.c[f*9+e]}for(let e=0;e<6;e++)U[i*6+e]=b.u[f*6+e]});
  texel(k,P,N,U,K);const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(P,3));g.setAttribute('normal',new T.BufferAttribute(N,3));g.setAttribute('uv',new T.BufferAttribute(U,2));g.setAttribute('color',new T.BufferAttribute(K,3));g.computeBoundingSphere();/* the graphics card has its own copy after the first draw */for(const a in g.attributes)g.attributes[a].onUpload(dropA);const m=new T.Mesh(g,M[k]);m.receiveShadow=true;m.castShadow=k!='gz'&&k!='ro';m.matrixAutoUpdate=false;m.cuts=[t.length*3,...[2,1].map(q=>{let n=t.length;while(n&&cls[t[n-1]]>=q)n--;return n*3})];CHUNKS.push(m);S.add(m)}B[k]=null}
const GLOW=GS.slice();for(const m of FAR_)FAR.push(m);
/* tree lights */
const bulbM=['#ff5a4a','#ffc04a','#5ac8ff','#7aff8a'].map(c=>new T.MeshBasicMaterial({color:c})),bulbS=BULBS.map(([x,y,z,k])=>{const m=new T.Mesh(new T.SphereGeometry(.09,8,6),bulbM[k]);m.position.set(x,y,z);m.k=k;S.add(m);FAR.push(m);return m});
/* sky, with a line of pines on the hills */
const sky=new T.Mesh(new T.CylinderGeometry(260,260,200,24,1,true),new T.MeshBasicMaterial({fog:false,side:T.BackSide,transparent:true,opacity:0,depthWrite:false,map:cv(1024,256,(g,w,h)=>{const r=g.createLinearGradient(0,0,0,h);r.addColorStop(0,'#4b3f63');r.addColorStop(.35,'#7d6988');r.addColorStop(.62,'#c48f90');r.addColorStop(.72,FOG);r.addColorStop(1,FOG);g.fillStyle=r;g.fillRect(0,0,w,h);
 g.fillStyle='rgba(230,180,170,.14)';for(let i=0;i<60;i++){g.beginPath();g.ellipse(rnd()*w,30+rnd()*110,40+rnd()*90,3+rnd()*8,0,0,7);g.fill()}
 g.fillStyle='#7d6b88';for(let x=0;x<w;x+=3+rnd()*5){const H=8+rnd()*14+Math.sin(x*.013)*6;g.beginPath();g.moveTo(x-4,190);g.lineTo(x,190-H-14);g.lineTo(x+4,190);g.fill()}g.fillRect(0,186,w,30)})}));
sky.material.map.repeat.set(2,1);sky.position.y=62;sky.renderOrder=-1;S.add(sky);
/* falling snow */
const SN=2400,sp=new Float32Array(SN*3);for(let i=0;i<SN;i++){sp[i*3]=rr(-18,18);sp[i*3+1]=rr(0,14);sp[i*3+2]=rr(-18,18)}
const snG=new T.BufferGeometry();snG.setAttribute('position',new T.BufferAttribute(sp,3));const snow=new T.Points(snG,new T.PointsMaterial({map:glowT,size:.062,transparent:true,depthWrite:false,color:'#fff',opacity:.62}));snow.frustumCulled=false;S.add(snow);
/* chimney smoke, only once the boiler runs */
const smoke=[...Array(9)].map((_,i)=>{const s=sprite('#e8dbe6',3,0,0);s.k=i/9;S.add(s);return s});
