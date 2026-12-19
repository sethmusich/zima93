/* ---------- the land: Monmouth, Maine, traced from a real map at about 1 : 3.5 ----------
   Only shapes and numbers here; 22-country.js turns them into things you see, and 04-city.js lays out the buildings.
   Change the map by editing SITES, ROADL and LAKE. North is -z, east is +x. gy(x,z) is the height of the ground anywhere.
   Rooms you walk into are built far to the east, past INX, where the ground is flat at 0. */
/* the map is drawn in the real town's proportions and then squeezed: Main Street from Academy Road to Pleasant Street
   (x -760 to -540, z 300 to 560) keeps its size, and the rest is pulled in towards it, North Monmouth hardest */
const WX=x=>x<-760?-760+(x+760)*.6:x>-150?-345+(x+150)*.32:x>-540?-540+(x+540)*.5:x,WZ=z=>z>560?560+(z-560)*.55:z>=300?z:z>=100?300+(z-300)*.6:z>=-560?180+(z-100)*.12:z>=-700?101+(z+560)*.45:z>=-960?38+(z+700)*.8:-170+(z+960)*.45,WP=([x,z])=>[WX(x),WZ(z)];
const CS=68,LX0=Math.floor(WX(-1145)),LX1=Math.ceil(WX(1145)),LZ0=Math.floor(WZ(-986)),LZ1=Math.ceil(WZ(988)),INX=2500,ICEY=-1.6;
const smo=t=>t<=0?0:t>=1?1:t*t*(3-2*t);
const hash2=(i,j)=>{let n=Math.imul(i,374761393)+Math.imul(j,668265263)|0;n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296};
const vnoise=(x,z)=>{const i=Math.floor(x),j=Math.floor(z),u=smo(x-i),v=smo(z-j);return lp(lp(hash2(i,j),hash2(i+1,j),u),lp(hash2(i,j+1),hash2(i+1,j+1),u),v)};
/* places with level ground: x, z, radius, name, line under the name. The small ones are found, not signposted */
const SITES={
 center:{x:-640,z:425,r:118,n:'Monmouth',s:'Main Street. The name is on the sign. It means nothing to you.',big:1},
 north:{x:-470,z:-838,r:60,n:'North Monmouth',s:'The mill is dark. Somebody says it is never dark.',big:1},
 east:{x:796,z:398,r:44,n:'East Monmouth',s:'Between two lakes. The ice talks all night.',big:1},
 academy:{x:-782,z:200,r:46,n:'Monmouth Academy',s:'Closed for Christmas. The gym lights are on.',big:1},
 fair:{x:-676,z:236,r:42,n:'The fairgrounds',s:'The grandstand faces the track. Nobody faces the grandstand.'},
 beach:{x:-768,z:476,r:22,n:'Center Beach',s:'The lifeguard chair is out on the ice. Nobody carried it there.'},
 shacks:{x:-872,z:-756,r:20,n:'Ice shacks',s:'Smoke from one chimney. The door is padlocked from outside.'},
 launch:{x:420,z:-452,r:18,n:'The boat launch',s:'Tyre tracks run out onto the ice and stop.'},
 farm:{x:-470,z:712,r:30,n:'Dairy farm',s:'The cows are in. The lights are on. Nobody answers.'},
 camps:{x:905,z:700,r:30,n:'Summer camps',s:'Boarded up for winter, all but one.'},
 cemetery:{x:-596,z:344,r:20,keep:1,n:'Cemetery',s:'Fresh snow on every stone but one.'}};
for(const k in SITES){const s=SITES[k];if(!s.keep)[s.x,s.z]=WP([s.x,s.z])}
/* the Academy stands inside the loop of Academy Road; the fairgrounds are across the road, on the lake side */
{const a=SITES.academy,f=SITES.fair,t=[a.x,a.z];a.x=f.x;a.z=f.z;[f.x,f.z]=t}
/* curve through points, one sample every 4 m */
const curve=(P,st=4)=>{const o=[];for(let i=0;i<P.length-1;i++){const a=P[i-1]||P[i],b=P[i],c=P[i+1],d=P[i+2]||c,n=Math.max(2,Math.ceil(hyp(c[0]-b[0],c[1]-b[1])/st));for(let k=0;k<n;k++){const t=k/n,f=q=>.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t);o.push([f(0),f(1)])}}o.push(P[P.length-1].slice());return o};
const lineD=(L,x,z)=>{let m=1e9;for(let i=0;i<L.length-1;i++){const[a,b]=L[i],[c,d]=L[i+1],X=c-a,Z=d-b,t=cl(((x-a)*X+(z-b)*Z)/(X*X+Z*Z),0,1),e=(x-a-X*t)**2+(z-b-Z*t)**2;if(e<m)m=e}return Math.sqrt(m)};
/* the lakes, frozen: Cochnewagon, Wilson Pond, Annabessacook, Cobbosseecontee and the mill pond. ISLE are islands in them */
const LAKE={coch:[[-942,486],[-919,478],[-896,470],[-873,464],[-851,460],[-830,457],[-811,457],[-794,459],[-771,470],[-754,487],[-744,507],[-740,527],[-742,556],[-744,581],[-747,601],[-750,619],[-753,635],[-761,665],[-769,690],[-777,711],[-786,728],[-794,743],[-804,765],[-814,785],[-824,803],[-833,820],[-841,836],[-848,851],[-856,876],[-864,900],[-871,924],[-877,946],[-883,968],[-888,988],[-909,988],[-931,988],[-952,988],[-973,988],[-994,988],[-1016,988],[-1037,988],[-1033,964],[-1028,940],[-1023,916],[-1018,893],[-1013,871],[-1010,851],[-1007,825],[-1005,801],[-1002,778],[-1000,755],[-998,733],[-997,711],[-996,689],[-994,664],[-992,640],[-991,617],[-989,594],[-986,573],[-983,554],[-976,531],[-968,512],[-957,497],[-942,486]],
 wilson:[[-1091,-986],[-1052,-986],[-1013,-986],[-973,-986],[-934,-986],[-895,-986],[-856,-986],[-817,-986],[-777,-986],[-738,-986],[-699,-986],[-702,-953],[-707,-927],[-713,-905],[-735,-876],[-762,-854],[-791,-837],[-821,-824],[-849,-802],[-875,-783],[-902,-770],[-930,-770],[-958,-774],[-983,-783],[-1004,-806],[-1023,-829],[-1037,-851],[-1059,-879],[-1077,-905],[-1091,-932]],
 anna:[[475,-635],[489,-660],[502,-683],[516,-705],[530,-726],[544,-745],[558,-763],[572,-780],[585,-796],[598,-810],[610,-824],[628,-845],[646,-865],[663,-884],[679,-902],[696,-918],[712,-934],[728,-947],[745,-959],[766,-970],[786,-978],[806,-983],[829,-985],[853,-986],[876,-986],[899,-986],[922,-986],[946,-986],[969,-986],[992,-986],[1015,-986],[1017,-962],[1018,-937],[1019,-913],[1019,-889],[1018,-866],[1017,-845],[1015,-824],[1011,-806],[1006,-786],[1000,-765],[994,-743],[989,-720],[983,-696],[977,-673],[972,-649],[968,-626],[964,-603],[961,-581],[961,-560],[963,-539],[966,-517],[969,-495],[973,-472],[978,-449],[984,-426],[990,-403],[996,-379],[1002,-356],[1009,-333],[1015,-311],[1019,-287],[1022,-263],[1024,-239],[1026,-216],[1026,-193],[1026,-171],[1024,-151],[1022,-131],[1019,-112],[1015,-95],[1001,-76],[985,-62],[968,-52],[950,-45],[934,-41],[915,-43],[895,-49],[875,-57],[855,-67],[836,-78],[817,-87],[799,-95],[780,-95],[760,-91],[740,-85],[720,-77],[699,-68],[678,-58],[657,-49],[637,-41],[615,-34],[591,-27],[566,-22],[541,-18],[516,-15],[491,-14],[469,-13],[448,-14],[426,-25],[407,-39],[390,-56],[377,-75],[367,-95],[356,-119],[347,-139],[342,-157],[340,-176],[343,-203],[347,-228],[351,-252],[356,-274],[361,-294],[367,-311],[377,-339],[388,-363],[400,-385],[412,-404],[424,-420],[436,-434],[448,-446],[452,-474],[456,-500],[459,-526],[462,-551],[465,-575],[468,-597],[471,-617],[475,-635]],
 _cove:[[367,-250],[347,-253],[326,-257],[306,-260],[285,-262],[264,-264],[242,-266],[220,-268],[197,-269],[174,-270],[151,-270],[129,-262],[130,-250],[151,-250],[173,-250],[195,-250],[218,-248],[240,-246],[262,-244],[285,-241],[307,-237],[329,-233],[350,-228]],
 cobb:[[1145,419],[1115,409],[1088,400],[1065,391],[1045,381],[1029,373],[1015,365],[1002,386],[990,407],[978,428],[967,449],[957,470],[948,490],[941,509],[934,527],[921,550],[909,572],[898,593],[887,613],[877,633],[868,652],[860,671],[853,689],[853,716],[854,742],[856,767],[860,792],[864,816],[869,838],[874,859],[880,878],[890,900],[904,919],[919,937],[936,954],[953,967],[971,979],[988,988],[1010,988],[1033,988],[1055,988],[1078,988],[1100,988],[1123,988],[1145,988]],
 mill:[[-580,-804],[-565,-806],[-554,-811],[-550,-818],[-554,-825],[-565,-830],[-580,-832],[-595,-830],[-606,-825],[-610,-818],[-606,-811],[-595,-806]]},ISLE=[[[772,-303],[781,-308],[789,-321],[794,-341],[796,-365],[794,-389],[789,-409],[781,-422],[772,-427],[763,-422],[755,-409],[750,-389],[748,-365],[750,-341],[755,-321],[763,-308]]];
delete LAKE._cove;for(const k in LAKE)LAKE[k]=LAKE[k].map(WP);ISLE.forEach((p,i)=>ISLE[i]=p.map(WP));
/* wetD: metres from the nearest shore, below 0 out on the ice. Worked out once on a 4 m grid: which cells are water, then how far each is from the other kind */
const WGR=4,WNX=Math.ceil((LX1-LX0)/WGR)+1,WNZ=Math.ceil((LZ1-LZ0)/WGR)+1,WETG=new Float32Array(WNX*WNZ);
{const ins=new Uint8Array(WNX*WNZ);for(const p of[...Object.values(LAKE),...ISLE])for(let j=0;j<WNZ;j++){const z=LZ0+j*WGR+.01,xs=[];for(let i=0;i<p.length;i++){const[a,b]=p[i],[c,d]=p[(i+1)%p.length];if((b<=z)!=(d<=z))xs.push(a+(z-b)/(d-b)*(c-a))}xs.sort((a,b)=>a-b);for(let k=0;k+1<xs.length;k+=2){const i0=Math.max(0,Math.ceil((xs[k]-LX0)/WGR)),i1=Math.min(WNX-1,Math.floor((xs[k+1]-LX0)/WGR));for(let i=i0;i<=i1;i++)ins[j*WNX+i]^=1}}
 const N=Math.max(WNX,WNZ),f=new Float64Array(N),d=new Float64Array(N),v=new Int32Array(N),q=new Float64Array(N+1);
 const pass=n=>{let k=0;v[0]=0;q[0]=-1e20;q[1]=1e20;for(let a=1;a<n;a++){let s=((f[a]+a*a)-(f[v[k]]+v[k]*v[k]))/(2*a-2*v[k]);while(s<=q[k]){k--;s=((f[a]+a*a)-(f[v[k]]+v[k]*v[k]))/(2*a-2*v[k])}k++;v[k]=a;q[k]=s;q[k+1]=1e20}k=0;for(let a=0;a<n;a++){while(q[k+1]<a)k++;d[a]=(a-v[k])*(a-v[k])+f[v[k]]}};
 const edt=w=>{const g=new Float64Array(WNX*WNZ);for(let k=0;k<g.length;k++)g[k]=ins[k]==w?0:1e10;for(let i=0;i<WNX;i++){for(let j=0;j<WNZ;j++)f[j]=g[j*WNX+i];pass(WNZ);for(let j=0;j<WNZ;j++)g[j*WNX+i]=d[j]}for(let j=0;j<WNZ;j++){for(let i=0;i<WNX;i++)f[i]=g[j*WNX+i];pass(WNX);for(let i=0;i<WNX;i++)g[j*WNX+i]=d[i]}return g};
 const wet=edt(1),dry=edt(0);for(let k=0;k<WETG.length;k++)WETG[k]=ins[k]?-(Math.sqrt(dry[k])-.5)*WGR:(Math.sqrt(wet[k])-.5)*WGR}
const wetD=(x,z)=>{const u=(x-LX0)/WGR,v=(z-LZ0)/WGR;if(u<0||v<0||u>=WNX-1||v>=WNZ-1)return 300;const i=Math.floor(u),j=Math.floor(v),a=u-i,b=v-j,k=j*WNX+i;return lp(lp(WETG[k],WETG[k+1],a),lp(WETG[k+WNX],WETG[k+WNX+1],a),b)};
const hills=(x,z)=>{const h=(vnoise(x/330+11,z/330+7)-.34)*30+(vnoise(x/125+40,z/125)-.5)*11+(vnoise(x/44,z/44+90)-.5)*2.6;return(h>6?h:h>-6?(h+6)**2/24:0)+(vnoise(x/13,z/13)-.5)*.3};
/* hills, lower towards the lakes */
const valley=(x,z)=>{const r=wetD(x,z);return hills(x,z)*(r<200?.1+.9*smo(r/200):1)};
for(const k in SITES){const s=SITES[k];let h=0;for(let i=0;i<9;i++)h+=valley(s.x+(i%3-1)*s.r*.6,s.z+(Math.floor(i/3)-1)*s.r*.6)/9;s.h=Math.max(.4,h)}
const SITEL=Object.values(SITES);
const natural=(x,z)=>{let h=valley(x,z);for(const s of SITEL){const dx=x-s.x,dz=z-s.z;if(Math.abs(dx)<s.r+50&&Math.abs(dz)<s.r+50)h=lp(h,s.h,1-smo((hyp(dx,dz)-s.r)/46))}const r=wetD(x,z);if(r<38)h=lp(ICEY,h,smo(r/38));return h};
/* roads: [width, points], from the map; all of them paved and ploughed. The order matters: a road that starts or ends on an earlier one takes its height there */
const ROADL=[
 [8,[[-1145,-181],[-1114,-204],[-1082,-227],[-1052,-250],[-1021,-272],[-991,-295],[-962,-316],[-932,-338],[-904,-358],[-875,-378],[-843,-401],[-811,-424],[-779,-445],[-747,-466],[-716,-484],[-687,-501],[-658,-515],[-632,-527],[-600,-539],[-568,-546],[-536,-551],[-505,-554],[-471,-557],[-437,-561],[-403,-563],[-369,-565],[-335,-567],[-302,-573],[-271,-580],[-241,-587],[-213,-594],[-177,-610],[-144,-627],[-114,-643],[-88,-659],[-65,-675],[-39,-701],[-16,-727],[6,-751],[25,-774],[43,-797],[70,-833],[94,-867],[115,-899],[134,-929],[151,-959],[167,-977],[192,-986]]], // r202
 [8,[[-686,988],[-684,948],[-683,909],[-681,870],[-679,832],[-677,795],[-675,759],[-674,724],[-672,689],[-670,650],[-667,615],[-665,583],[-662,554],[-659,527],[-654,493],[-648,458],[-643,425],[-638,394],[-632,365],[-624,328],[-616,293],[-608,262],[-599,232],[-591,203],[-581,167],[-570,133],[-559,101],[-548,71],[-537,41],[-529,1],[-521,-37],[-514,-73],[-507,-108],[-502,-143],[-497,-176],[-489,-213],[-481,-247],[-473,-279],[-464,-309],[-456,-338],[-466,-378],[-476,-414],[-483,-446],[-492,-487],[-499,-523],[-505,-554]]], // main
 [8,[[-505,-554],[-502,-582],[-500,-612],[-498,-644],[-497,-678],[-497,-716],[-503,-760],[-510,-796],[-517,-826],[-524,-851],[-531,-883],[-538,-920],[-545,-960]]], // blais
 [8,[[-620,305],[-555,309],[-524,314],[-496,319],[-470,324],[-430,339],[-395,354],[-363,368],[-334,381],[-308,392],[-265,403],[-231,412],[-200,419],[-162,427],[-124,435],[-85,444],[-45,452],[-6,461],[34,469],[73,477],[112,485],[150,493],[187,500],[224,507],[259,513],[289,500],[316,484],[342,465],[367,446],[404,424],[441,403],[479,385],[515,369],[550,358],[583,351],[617,353],[651,355],[687,358],[723,360],[760,363],[799,365],[835,340],[871,319],[904,302],[934,290],[961,284],[995,262],[1027,239],[1058,215],[1088,192],[1117,170],[1145,149]]], // berry
 [8,[[-659,545],[-626,561],[-596,577],[-570,595],[-546,615],[-524,635],[-498,666],[-474,695],[-452,721],[-432,746],[-416,770],[-399,806],[-382,843],[-368,880],[-355,917],[-344,953],[-335,988]]], // maple
 [8,[[786,364],[780,429],[774,466],[769,501],[765,536],[762,569],[760,603],[759,635],[759,676],[760,718],[761,758],[762,798],[763,838],[764,876],[765,914],[766,952],[767,988]]], // sanborn
 [8,[[-281,-581],[-250,-576],[-216,-570],[-181,-564],[-144,-557],[-106,-550],[-67,-543],[-28,-535],[12,-527],[51,-520],[90,-512],[128,-504],[165,-497],[200,-490],[245,-482],[283,-474],[315,-468],[343,-463],[367,-459]]], // Annabessacook Road, off 202
 [8,[[-534,-900],[-519,-879],[-493,-857],[-466,-834],[-438,-810],[-410,-785],[-382,-759],[-355,-733],[-327,-707],[-300,-680],[-272,-652],[-248,-628],[-228,-609],[-213,-594]]], // nmain
 [8,[[-527,-862],[-601,-856],[-635,-852],[-671,-849],[-709,-845],[-749,-841],[-790,-837],[-832,-834],[-875,-830]]], // wpond
 [8,[[-650,494],[-690,492],[-722,486],[-718,530],[-716,580],[-722,640],[-742,700],[-762,750],[-790,810],[-812,860],[-838,920],[-858,988]]], // beach
 [8,[[-629,351],[-665,332],[-695,305],[-717,271],[-730,230],[-726,189],[-709,156],[-680,131],[-640,115],[-599,112],[-570,118]]], // academy
 [8,[[-656,512],[-610,516],[-560,522],[-505,534]]], // pleasant
 [8,[[367,-459],[320,-400],[296,-300],[296,-100],[330,60],[440,180],[620,283],[786,364]]], // Waugan Road, from Annabessacook Road down to East Monmouth
 [7,[[-634,376],[-662,372],[-695,362],[-730,351],[-765,341],[-800,335]]], // 13 Blue Road, west off Main opposite Cumston Hall
 [6,[[-730,351],[-740,378],[-756,398],[-772,410]]], // 14 Thompson Drive, off Blue Road towards the lake
 [7,[[-667,622],[-635,630],[-600,645],[-565,665],[-535,690]]], // 15 Welch Avenue, east off Main below Maple Street
 [7,[[-505,534],[-503,580],[-500,625],[-498,666]]], // 16 Gray Mill Road, from Pleasant Street down to Maple Street
 [7,[[-410,-785],[-438,-771],[-470,-763],[-503,-760]]], // 17 Back Street, North Monmouth: North Main across to Blaisdell Road
 [7,[[-327,-707],[-302,-738],[-284,-778],[-272,-830]]], // 18 Norris Hill Road, north off North Main
].map(([w,P])=>({w,P:curve(P.map(WP)),H:null}));
/* a road is smoother than the ground it crosses, but meets towns, the ice and the roads it joins exactly */
ROADL.forEach((r,n)=>{const L=r.P,pin=L.map(([x,z])=>wetD(x,z)<1||SITEL.some(s=>hyp(x-s.x,z-s.z)<s.r));let H=L.map(([x,z])=>natural(x,z));for(const e of[0,L.length-1]){let b=10;for(const q of ROADL.slice(0,n))q.P.forEach(([x,z],i)=>{const d=hyp(x-L[e][0],z-L[e][1]);if(d<b){b=d;H[e]=q.H[i]}})}pin[0]=pin[L.length-1]=true;for(let k=0;k<420;k++)H=H.map((h,i)=>pin[i]?h:h*.5+(H[i-1]+H[i+1])*.25);r.H=H});
const ckey=(i,j)=>i*4096+j,SEGS=new Map();ROADL.forEach(r=>{for(let i=0;i<r.P.length-1;i++){const[a,b]=r.P[i],[c,d]=r.P[i+1],g={a,b,c:c-a,d:d-b,l:(c-a)**2+(d-b)**2,h:r.H[i],k:r.H[i+1]-r.H[i],w:r.w/2};for(let I=Math.floor((Math.min(a,c)-26)/CS);I<=Math.floor((Math.max(a,c)+26)/CS);I++)for(let J=Math.floor((Math.min(b,d)-26)/CS);J<=Math.floor((Math.max(b,d)+26)/CS);J++){const k=ckey(I,J);SEGS.has(k)?SEGS.get(k).push(g):SEGS.set(k,[g])}}});
/* nearest road: e metres from its edge (negative on it), h its height there, k how much it has levelled the ground, w half its width */
const RI={e:99,h:0,k:0,w:4};const roadInfo=(x,z)=>{let e=99,s=0,h=0,k=0,w=4;const L=SEGS.get(ckey(Math.floor(x/CS),Math.floor(z/CS)));if(L)for(const g of L){const X=x-g.a,Z=z-g.b,t=cl((X*g.c+Z*g.d)/g.l,0,1),d=(X-g.c*t)**2+(Z-g.d*t)**2,q=Math.sqrt(d)-g.w;if(q>20)continue;if(q<e){e=q;w=g.w}const m=1-smo((q-1.4)/17);if(m>0){const y=m*m/(d*d+.02);s+=y;h+=y*(g.h+g.k*t);if(m>k)k=m}}RI.e=e;RI.k=k;RI.h=s?h/s:0;RI.w=w;return RI};
const roadE=(x,z)=>roadInfo(x,z).e;
const rawH=(x,z)=>{const n=natural(x,z),r=roadInfo(x,z);let h=r.k?lp(n,r.h,r.k):n;/* ploughed banks */if(r.e>.5&&r.e<4&&h>ICEY+.3)h+=(r.w>3?.5:.16)*smo((Math.hypot(x-SITES.center.x,z-SITES.center.z)-105)/25)*smo((r.e-.5)/1.1)*smo((4-r.e)/2)*(.45+vnoise(x/5,z/5));return h};
/* heights are worked out once per tile, every 2 m, and the ground you see uses the same numbers */
const HN=37,HGRID=new Map();const heightsOf=(i,j)=>{const k=ckey(i,j);let g=HGRID.get(k);if(!g){g=new Float32Array(HN*HN);for(let b=0;b<HN;b++)for(let a=0;a<HN;a++)g[b*HN+a]=rawH(i*CS+(a-1)*2,j*CS+(b-1)*2);HGRID.set(k,g)}return g};
const gy=(x,z)=>{if(x>INX)return 0;const i=Math.floor(x/CS),j=Math.floor(z/CS),g=heightsOf(i,j),u=(x-i*CS)/2+1,v=(z-j*CS)/2+1,a=Math.min(HN-2,Math.floor(u)),b=Math.min(HN-2,Math.floor(v)),p=u-a,q=v-b,k=b*HN+a;return p+q<1?g[k]+(g[k+1]-g[k])*p+(g[k+HN]-g[k])*q:g[k+HN+1]+(g[k+HN]-g[k+HN+1])*(1-p)+(g[k+1]-g[k+HN+1])*(1-q)};
const onIce=(x,z)=>wetD(x,z)<0;
const inLand=(x,z,m=8)=>x>LX0+m&&x<LX1-m&&z>LZ0+m&&z<LZ1-m;
/* how wooded it is, 0 to 1. Maine is mostly woods */
const forest=(x,z)=>{const e=Math.min(x-LX0,LX1-x,z-LZ0,LZ1-z);let f=smo((vnoise(x/175+50,z/175+20)*.68+vnoise(x/58,z/58+5)*.32-.42)/.17)*smo((roadInfo(x,z).e-14)/26);f=Math.max(f,1-smo(e/70));for(const s of SITEL)f*=smo((hyp(x-s.x,z-s.z)-s.r-2)/16);return f*smo((wetD(x,z)-6)/14)};
