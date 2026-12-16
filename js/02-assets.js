/* ---------- photo surfaces and scanned models (Poly Haven, CC0), unpacked from assets/ ---------- */
const photo=(s,srgb,flip)=>{const t=new T.Texture(),i=new Image();t.flipY=!!flip;t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=8;if(srgb)t.colorSpace=T.SRGBColorSpace;i.onload=()=>{t.image=i;t.needsUpdate=true};i.src='data:image/webp;base64,'+s;return t};
/* PH.brick = {map,normalMap,aoMap,roughnessMap}; AO, roughness and metalness share one picture */
const PH={};for(const k in window.TEXP){const a=window.TEXP[k],r=photo(a.a,0,1);PH[k]={map:photo(a.d,1,1),normalMap:photo(a.n,0,1),aoMap:r,roughnessMap:r}}window.TEXP=null;
const bin=(s,K)=>{const b=atob(s),u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);return new K(u.buffer)};
/* scan('drum') gives [{k:material key,p,n,u}] as plain triangles, sitting on the ground at the origin */
const SCAN={};const scan=id=>{if(SCAN[id])return SCAN[id];const g=window.GEOP[id];return SCAN[id]=g.m.filter(m=>!m.k.startsWith('p_wine_bottles_01_wine')).map(m=>{const P=bin(m.p,Uint16Array),N=bin(m.n,Int8Array),U=bin(m.u,Uint16Array),I=bin(m.i,Uint16Array),p=new Float32Array(I.length*3),n=new Float32Array(I.length*3),u=new Float32Array(I.length*2);
 I.forEach((a,i)=>{for(let c=0;c<3;c++){p[i*3+c]=P[a*3+c]/65535*m.s[c]+m.o[c];n[i*3+c]=N[a*3+c]/127}u[i*2]=U[a*2]/65535*m.t[2]+m.t[0];u[i*2+1]=U[a*2+1]/65535*m.t[3]+m.t[1]});return{k:m.k,p,n,u}})};
