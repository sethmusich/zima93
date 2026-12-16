/* ---------- the land: hills, river and roads around the city ----------
   Only shapes and numbers here; 22-country.js turns them into things you see. Change the map by editing SITES, ROADL and RIVER.
   The city sits in the middle of it on flat ground at height 0. gy(x,z) is the height of the ground anywhere. */
const CS=68,LX0=-1224,LX1=748,LZ0=-1020,LZ1=1020,CITY={x0:-272,x1:272,z0:-204,z1:204},RIVY=-1.6,RIVW=24;
const smo=t=>t<=0?0:t>=1?1:t*t*(3-2*t);
const hash2=(i,j)=>{let n=Math.imul(i,374761393)+Math.imul(j,668265263)|0;n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296};
const vnoise=(x,z)=>{const i=Math.floor(x),j=Math.floor(z),u=smo(x-i),v=smo(z-j);return lp(lp(hash2(i,j),hash2(i+1,j),u),lp(hash2(i,j+1),hash2(i+1,j+1),u),v)};
const cityD=(x,z)=>hyp(Math.max(CITY.x0-x,0,x-CITY.x1),Math.max(CITY.z0-z,0,z-CITY.z1));
/* places with level ground: x, z, radius, name, line under the name. The small ones are found, not signposted */
const SITES={
 dacha:{x:-180,z:-760,r:72,n:'Sosnovka',s:'Summer houses. It isn’t summer.',big:1},
 rail:{x:560,z:-520,r:78,n:'Uzlovaya',s:'A railway town. Nothing has left since Monday.',big:1},
 fish:{x:500,z:410,r:58,n:'Ustye',s:'They fish through the ice and don’t say what they catch.',big:1},
 fact:{x:-980,z:60,r:92,n:'Zavodsk',s:'One factory, one street, one shift.',big:1},
 closed:{x:-800,z:760,r:80,n:'Object 9',s:'This town isn’t on the map. Now it is.',big:1},
 fork:{x:-40,z:470,r:16,n:'The fork',s:'East to the fishermen. West to a town nobody names.'},
 mast:{x:-560,z:-380,r:20,n:'Radio mast',s:'It is still sending.'},
 camp:{x:170,z:-560,r:34,n:'Pioneer camp “Dawn”',s:'Closed for the season, in 1986.'},
 lodge:{x:-600,z:440,r:18,n:'The lit house',s:'Somebody is home.'},
 farm:{x:300,z:395,r:26,n:'Kolkhoz yard',s:'The tractors left. The tracks didn’t.'},
 hut:{x:-720,z:-780,r:16,n:'Forester’s hut',s:'The stove is warm.'}};
/* curve through points, one sample every 4 m */
const curve=(P,st=4)=>{const o=[];for(let i=0;i<P.length-1;i++){const a=P[i-1]||P[i],b=P[i],c=P[i+1],d=P[i+2]||c,n=Math.max(2,Math.ceil(hyp(c[0]-b[0],c[1]-b[1])/st));for(let k=0;k<n;k++){const t=k/n,f=q=>.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t);o.push([f(0),f(1)])}}o.push(P[P.length-1].slice());return o};
const lineD=(L,x,z)=>{let m=1e9;for(let i=0;i<L.length-1;i++){const[a,b]=L[i],[c,d]=L[i+1],X=c-a,Z=d-b,t=cl(((x-a)*X+(z-b)*Z)/(X*X+Z*Z),0,1),e=(x-a-X*t)**2+(z-b-Z*t)**2;if(e<m)m=e}return Math.sqrt(m)};
const RIVER=curve([[-1500,440],[-1100,300],[-860,250],[-600,330],[-340,272],[-180,245],[0,245],[180,246],[330,270],[480,325],[640,290],[1000,330]],24);
/* how far the middle of the river is; rough when it is far away */
const riverD=(x,z)=>{if(z<20||z>680)return 240;/* the points run west to east, so only the near ones matter */let i=0,j=RIVER.length-1;while(j-i>1){const m=(i+j)>>1;RIVER[m][0]<x?i=m:j=m}return Math.min(240,lineD(RIVER.slice(Math.max(0,i-11),i+13),x,z))};
const hills=(x,z)=>{const h=(vnoise(x/330+11,z/330+7)-.34)*36+(vnoise(x/125+40,z/125)-.5)*12+(vnoise(x/44,z/44+90)-.5)*2.6;return(h>6?h:h>-6?(h+6)**2/24:0)+(vnoise(x/13,z/13)-.5)*.3};
/* hills, lower towards the city and in the river valley */
const valley=(x,z)=>{const r=riverD(x,z);return hills(x,z)*smo(cityD(x,z)/110)*(r<RIVW+200?.1+.9*smo((r-RIVW)/200):1)};
for(const k in SITES){const s=SITES[k];let h=0;for(let i=0;i<9;i++)h+=valley(s.x+(i%3-1)*s.r*.6,s.z+(Math.floor(i/3)-1)*s.r*.6)/9;s.h=Math.max(.4,h)}
const SITEL=Object.values(SITES);
const natural=(x,z)=>{const c=cityD(x,z);if(!c)return 0;let h=valley(x,z);for(const s of SITEL){const dx=x-s.x,dz=z-s.z;if(Math.abs(dx)<s.r+50&&Math.abs(dz)<s.r+50)h=lp(h,s.h,1-smo((hyp(dx,dz)-s.r)/46))}const r=riverD(x,z);if(r<RIVW+40)h=lp(RIVY,h,smo((r-RIVW)/38));return h*smo(c/14)};
/* roads: [width, points]. 8 m ones are asphalt, narrower ones are tracks in the snow. They start at gaps in the city wall and run in a ring through the towns */
const ROADL=[
 [8,[[82,-160],[84,-240],[40,-350],[60,-470],[-40,-600],[-150,-690],[-180,-760]]],
 [8,[[-214,-76],[-300,-80],[-420,-140],[-560,-130],[-690,-40],[-830,-20],[-980,60]]],
 [8,[[214,-76],[300,-84],[400,-170],[430,-300],[520,-400],[560,-520]]],
 [8,[[-82,178],[-84,240],[-90,310],[-50,390],[-40,470]]],
 [8,[[-40,470],[60,520],[200,500],[340,470],[500,410]]],
 [8,[[-40,470],[-160,560],[-330,570],[-470,660],[-640,690],[-800,760]]],
 [8,[[-180,-760],[-60,-840],[110,-850],[260,-760],[400,-660],[560,-520]]],
 [8,[[-180,-760],[-330,-730],[-470,-620],[-640,-560],[-800,-420],[-930,-200],[-980,60]]],
 [8,[[-980,60],[-1030,200],[-1060,360],[-960,540],[-880,680],[-800,760]]],
 [8,[[560,-520],[650,-380],[640,-180],[600,20],[640,180],[650,300],[600,390],[500,410]]],
 [4.6,[[-560,-130],[-590,-220],[-540,-300],[-560,-380]]],
 [4.6,[[60,-470],[120,-500],[170,-560]]],
 [4.6,[[-330,570],[-400,500],[-500,480],[-600,440]]],
 [4.6,[[200,500],[250,430],[300,395]]],
 [4.6,[[-640,-560],[-700,-660],[-720,-780]]]].map(([w,P])=>({w,P:curve(P),H:null}));
/* a road is smoother than the ground it crosses, but meets towns, the city and the ice exactly */
ROADL.forEach((r,n)=>{const L=r.P,pin=L.map(([x,z])=>!cityD(x,z)||riverD(x,z)<RIVW+1||SITEL.some(s=>hyp(x-s.x,z-s.z)<s.r));let H=L.map(([x,z])=>natural(x,z));if(r.w<8){let b=1e9;for(const q of ROADL.slice(0,n))q.P.forEach(([x,z],i)=>{const d=hyp(x-L[0][0],z-L[0][1]);if(d<b){b=d;H[0]=q.H[i]}})}pin[0]=pin[L.length-1]=true;for(let k=0;k<420;k++)H=H.map((h,i)=>pin[i]?h:h*.5+(H[i-1]+H[i+1])*.25);r.H=H});
const ckey=(i,j)=>i*4096+j,SEGS=new Map();ROADL.forEach(r=>{for(let i=0;i<r.P.length-1;i++){const[a,b]=r.P[i],[c,d]=r.P[i+1],g={a,b,c:c-a,d:d-b,l:(c-a)**2+(d-b)**2,h:r.H[i],k:r.H[i+1]-r.H[i],w:r.w/2};for(let I=Math.floor((Math.min(a,c)-26)/CS);I<=Math.floor((Math.max(a,c)+26)/CS);I++)for(let J=Math.floor((Math.min(b,d)-26)/CS);J<=Math.floor((Math.max(b,d)+26)/CS);J++){const k=ckey(I,J);SEGS.has(k)?SEGS.get(k).push(g):SEGS.set(k,[g])}}});
/* nearest road: e metres from its edge (negative on it), h its height there, k how much it has levelled the ground, w half its width */
const RI={e:99,h:0,k:0,w:4};const roadInfo=(x,z)=>{let e=99,s=0,h=0,k=0,w=4;const L=SEGS.get(ckey(Math.floor(x/CS),Math.floor(z/CS)));if(L)for(const g of L){const X=x-g.a,Z=z-g.b,t=cl((X*g.c+Z*g.d)/g.l,0,1),d=(X-g.c*t)**2+(Z-g.d*t)**2,q=Math.sqrt(d)-g.w;if(q>20)continue;if(q<e){e=q;w=g.w}const m=1-smo((q-1.4)/17);if(m>0){const y=m*m/(d*d+.02);s+=y;h+=y*(g.h+g.k*t);if(m>k)k=m}}RI.e=e;RI.k=k;RI.h=s?h/s:0;RI.w=w;return RI};
const roadE=(x,z)=>roadInfo(x,z).e;
const rawH=(x,z)=>{if(!cityD(x,z))return 0;const n=natural(x,z),r=roadInfo(x,z);let h=r.k?lp(n,r.h,r.k):n;/* ploughed banks */if(r.e>.5&&r.e<4&&h>RIVY+.3)h+=(r.w>3?.5:.16)*smo((r.e-.5)/1.1)*smo((4-r.e)/2)*(.45+vnoise(x/5,z/5))*smo(cityD(x,z)/20);return h};
/* heights are worked out once per tile, every 2 m, and the ground you see uses the same numbers */
const HN=37,HGRID=new Map();const heightsOf=(i,j)=>{const k=ckey(i,j);let g=HGRID.get(k);if(!g){g=new Float32Array(HN*HN);for(let b=0;b<HN;b++)for(let a=0;a<HN;a++)g[b*HN+a]=rawH(i*CS+(a-1)*2,j*CS+(b-1)*2);HGRID.set(k,g)}return g};
const gy=(x,z)=>{if(x>900||x>=CITY.x0&&x<=CITY.x1&&z>=CITY.z0&&z<=CITY.z1)return 0;const i=Math.floor(x/CS),j=Math.floor(z/CS),g=heightsOf(i,j),u=(x-i*CS)/2+1,v=(z-j*CS)/2+1,a=Math.min(HN-2,Math.floor(u)),b=Math.min(HN-2,Math.floor(v)),p=u-a,q=v-b,k=b*HN+a;return p+q<1?g[k]+(g[k+1]-g[k])*p+(g[k+HN]-g[k])*q:g[k+HN+1]+(g[k+HN]-g[k+HN+1])*(1-p)+(g[k+1]-g[k+HN+1])*(1-q)};
const onIce=(x,z)=>z>180&&riverD(x,z)<RIVW;
const inLand=(x,z,m=8)=>x>LX0+m&&x<LX1-m&&z>LZ0+m&&z<LZ1-m;
/* how wooded it is, 0 to 1 */
const forest=(x,z)=>{const e=Math.min(x-LX0,LX1-x,z-LZ0,LZ1-z),c=cityD(x,z);if(c<16)return 0;let f=smo((vnoise(x/175+50,z/175+20)*.68+vnoise(x/58,z/58+5)*.32-.36)/.17);f=Math.max(f,1-smo(e/70));for(const s of SITEL)f*=smo((hyp(x-s.x,z-s.z)-s.r-2)/16);return f*smo((riverD(x,z)-RIVW-6)/14)*smo((c-16)/40)};
