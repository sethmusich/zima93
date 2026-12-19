const $=s=>document.querySelector(s),T=window.THREE,TEST=location.hash==='#test';
const fail=m=>{$('#new').textContent=m};
let R;try{R=new T.WebGLRenderer({canvas:$('#c'),antialias:true,powerPreference:'high-performance'})}catch(e){fail('3D graphics are not available here');throw e}
R.toneMapping=T.ACESFilmicToneMapping;R.toneMappingExposure=1.5;R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;
/* ---------- helpers ---------- */
let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647,rr=(a,b)=>a+rnd()*(b-a),pick=a=>a[Math.floor(rnd()*a.length)];
const cl=(v,a,b)=>v<a?a:v>b?b:v,lp=(a,b,t)=>a+(b-a)*t,hyp=Math.hypot,PI=Math.PI;
const ang=(a,b)=>{let d=(b-a)%(2*PI);if(d>PI)d-=2*PI;if(d<-PI)d+=2*PI;return d};
const cv=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=16;return t};
const noise=(g,w,h,n,a)=>{for(let i=0;i<n;i++){g.fillStyle=`rgba(${rnd()<.5?'0,0,0':'255,255,255'},${rnd()*a})`;g.fillRect(rnd()*w,rnd()*h,1+rnd()*3,1+rnd()*3)}};
const S=new T.Scene(),cam=new T.PerspectiveCamera(55,1,.1,400);
const FOG='#94809a';S.fog=new T.Fog('#7b8283',2,32);S.background=new T.Color('#7b8283');
const hemi=new T.HemisphereLight('#b9c6ca','#5b5f60',1.2);S.add(hemi);
const torch=new T.SpotLight('#fff0cf',55,20,.46,.65,1.35);S.add(torch,torch.target);torch.castShadow=true;torch.shadow.mapSize.set(1024,1024);torch.shadow.camera.near=.35;torch.shadow.camera.far=20;torch.shadow.bias=-.0006;torch.shadow.normalBias=.03;torch.shadow.radius=3;
const sun=new T.DirectionalLight('#e8e2d6',.85);sun.position.set(-30,42,40);S.add(sun,sun.target);{const c=sun.shadow.camera;c.left=c.bottom=-42;c.right=c.top=42;c.near=1;c.far=140;sun.shadow.bias=-.0008;sun.shadow.normalBias=.06;sun.shadow.radius=5}
