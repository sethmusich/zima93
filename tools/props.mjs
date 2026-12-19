/* Turns downloaded Poly Haven models and textures (CC0) into the script files the game loads.
   The game has to run from a double-clicked index.html, where fetch() is blocked, so everything is packed as base64 inside .js.
   Usage: node tools/props.mjs <folder with gltf/ and texdl/> <output folder>
   Needs: npm i sharp @gltf-transform/core @gltf-transform/extensions meshoptimizer (anywhere on the module path) */
import fs from 'fs';import path from 'path';import{createRequire}from'module';import{pathToFileURL}from'url';
const rq=createRequire(path.join(process.cwd(),'x.js')),im=async n=>import(pathToFileURL(rq.resolve(n)));
const{NodeIO}=await im('@gltf-transform/core'),{ALL_EXTENSIONS}=await im('@gltf-transform/extensions'),{MeshoptSimplifier:MS}=await im('meshoptimizer'),sharp=(await im('sharp')).default;
await MS.ready;const[,,D,OUT]=process.argv,io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
/* name, model, which parts (regular expression), triangles, texture size, options */
const L=[
['drum','barrel_03','',900,512],['drumr','barrel_stove','',1400,512],['lampold','street_lamp_01','',2200,256],['can','metal_trash_can','can_rust',2200,512],['canl','metal_trash_can','can(_handle.*|_lid)?$',2200,256],['bag','trashbag','',900,512],
['crate','wooden_crate_02','',1700,512],['mil','old_military_crate','_b$',2600,512],['carton','cardboard_box_01','',900,512],['barr','concrete_road_barrier','',900,512],['barr2','concrete_road_barrier_02','',900,512],['tarp','covered_car','',4200,1024],
['bench','modular_street_seating','^(crossbar|legs_single|back_support|arm_rest|seat|seat_back)(_[rl]|_01)?$',2600,512],['pew','painted_wooden_bench','',630,512],['ubox','utility_box_01','',1800,512],['ubox2','utility_box_02','',2200,512],['fuse','power_box_01','_box$',900,256],
['gate','large_iron_gate','',7000,512],['pipeA','modular_industrial_pipes_01','pipe02',500,512],['pipeB','modular_industrial_pipes_01','pipe03',800,512],['valve','modular_industrial_pipes_01','pipe08',1500,512],
['wlamp','industrial_wall_lamp','',900,256],['phone','korean_public_payphone_01','',3500,512],['hatch','water_manhole_cover','',900,512],['tyre','old_tyre','',900,512],['rim','rusted_wheel_rim_01','',1400,256],['jerry','metal_jerrycan','',1600,512],
['branch','dry_branches_medium_01','_a$',900,256],['branch2','dry_branches_medium_01','_b$',700,256],['stump','tree_stump_01','',1500,512],['gas','propane_tank','',1200,256],['ladder','ladder_sectioned_01','section',2600,256],['cement','cement_bag','',500,512],
['pcrate','plastic_crate_02','',1700,512,{mask:1}],['shut','rollershutter_door','door$',552,512],['shutg','rollershutter_door','graffiti',552,512],['shutw','rollershutter_window_01','_01$',552,512],['shutwg','rollershutter_window_01','graffiti',552,512],
['stairs','modular_fire_escape','_stairs',2600,512],['plat','modular_fire_escape','platform_middle|platform_bottom',1800,512],['rail','modular_fire_escape','railing_middle',800,512],['drain','modular_metal_gutter','gutter_section',500,256],['drainb','modular_metal_gutter','_outlet',600,256],
['mesh','modular_chainlink_fence','fence_double$',1500,512,{mask:1}],['mpost','modular_chainlink_fence','fence_post$',300,512],
['sofa','sofa_02','',2600,512],['tv','Television_01','',1918,512],['ltable','WoodenTable_01','',952,512],['chest','WoodenTable_03','',1800,512],['chair','painted_wooden_chair_01','',724,512],['dtable','painted_wooden_table','',600,512],['stool','bar_chair_round_01','',1800,512],
['stove','electric_stove','',3600,512],['till','CashRegister_01','',4200,512],['clock','wall_clock','',900,256],['teapot','tea_set_01','teapot',2400,512],['cup','tea_set_01','cup_small_01|saucer_circular_04',700,512],['plate','tea_set_01','large_circular_03',500,512],
['chess','chess_set','',9000,256],['boom','boombox','',3200,512],['salt','russian_food_cans_01','salt',44,512],['milk','russian_food_cans_01','cond',120,512],['fish','russian_food_cans_01','fish',120,512],
['rack','steel_frame_shelves_01','',1600,512,{scale:.1}],['books','wooden_bookshelf_worn','',2200,512],['bed','old_bed_frame','',6500,512],['wineA','wine_bottles_01','bordeaux',520,256],['wineB','wine_bottles_01','alsace',520,256],['wineC','wine_bottles_01','champagne',520,256],
['pot','pot_enamel_01','',1800,512],['kettle','vintage_electric_kettle','',2400,256],['caseA','vintage_suitcase','01_',2600,512],['caseB','vintage_suitcase','02_',2400,512],['dresser','vintage_cabinet_01','',8000,512],['cupboard','painted_wooden_cabinet','',1800,512],['jug','jug_01','',1200,256],['schair','SchoolChair_01','',1600,256],
['cigs','cigarette_pack','',700,512],['med','medical_box','',1500,512],['tools','metal_toolbox','',2800,512],['watch','pocket_watch','',2400,256],['walk','portable_cassette_player','player(_lid)?$',2600,512],['tape','portable_cassette_player','casette',900,512],['bar','crowbar_01','',700,256],['bat','baseball_bat','',500,256],
['tin','can_rusted','',320,256],['rock','rock_07','',500,256],['fir','fir_sapling','_a$',9000,512,{err:1}]];
/* a second, smaller pack added later: EXTRA=1 node tools/props.mjs <folder> <out> writes only models2.js and skins4.js */
const EX=process.env.EXTRA;if(EX){L.length=0;L.push(['ptable','wooden_picnic_table','',1400,512],['hydr','fire_hydrant','^fire_hydrant(_cap_0[123])?$',1600,512],['clink','modular_chainlink_fence','^modular_chainlink_fence$',1200,512,{mask:1}],['trunk','dead_tree_trunk','',2500,512],['htruck','hand_truck','',1500,256],['genr','portable_generator','',2200,512])}
const mats={},geos={},b64=a=>Buffer.from(a.buffer,a.byteOffset,a.byteLength).toString('base64');
const webp=async(buf,n,o={})=>(await sharp(buf).resize(n,n,{fit:'fill',withoutEnlargement:true}).webp({quality:o.q||78,alphaQuality:80,smartSubsample:true,effort:6}).toBuffer()).toString('base64');
const cache={};let sum=[];
for(const[id,model,re,tris,size,o={}]of L){const d=cache[model]||(cache[model]=await io.read(`${D}/gltf/${model}/${model}.gltf`)),R=new RegExp(re),P={};
 for(const s of d.getRoot().listScenes())s.traverse(n=>{const m=n.getMesh();if(!m)return;let t=n;while(t&&!R.test(t.getName()))t=t.getParentNode?.();if(!t)return;const W=n.getWorldMatrix();
  for(const p of m.listPrimitives()){const mt=p.getMaterial(),al=mt.getAlphaMode(),tex=mt.getBaseColorTexture(),glass=al=='BLEND'&&!o.mask,key=glass?'gz':'p_'+mt.getName().replace(/[^A-Za-z0-9_]/g,'');
   if(!glass&&!mats[key])mats[key]={mt,size,mask:al!='OPAQUE'};else if(!glass)mats[key].size=Math.max(size,mats[key].size);
   const g=P[key]||(P[key]={p:[],n:[],u:[],i:[]}),b=g.p.length/3,a=p.getAttribute('POSITION'),N=p.getAttribute('NORMAL'),U=p.getAttribute('TEXCOORD_0'),e=[0,0,0],I=p.getIndices();
   for(let k=0;k<a.getCount();k++){a.getElement(k,e);g.p.push(W[0]*e[0]+W[4]*e[1]+W[8]*e[2]+W[12],W[1]*e[0]+W[5]*e[1]+W[9]*e[2]+W[13],W[2]*e[0]+W[6]*e[1]+W[10]*e[2]+W[14]);N.getElement(k,e);const x=W[0]*e[0]+W[4]*e[1]+W[8]*e[2],y=W[1]*e[0]+W[5]*e[1]+W[9]*e[2],z=W[2]*e[0]+W[6]*e[1]+W[10]*e[2],l=Math.hypot(x,y,z)||1;g.n.push(x/l,y/l,z/l);if(U){U.getElement(k,e);g.u.push(e[0],e[1])}else g.u.push(0,0)}
   for(let k=0;k<(I?I.getCount():a.getCount());k++)g.i.push(b+(I?I.getScalar(k):k))}});
 let total=0;for(const k in P)total+=P[k].i.length/3;if(!total){console.log('EMPTY',id);continue}
 const lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9],sc=o.scale||1;for(const k in P){const p=P[k].p;for(let i=0;i<p.length;i++){p[i]*=sc;lo[i%3]=Math.min(lo[i%3],p[i]);hi[i%3]=Math.max(hi[i%3],p[i])}}
 const off=[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2];geos[id]={b:[+(hi[0]-lo[0]).toFixed(3),+(hi[1]-lo[1]).toFixed(3),+(hi[2]-lo[2]).toFixed(3)],m:[]};let out=0;
 for(const k in P){const g=P[k];let pos=new Float32Array(g.p),ix=new Uint32Array(g.i);const want=Math.max(12,Math.floor(tris*(ix.length/3)/total));
  /* weld first so that the simplifier can see across split vertices with the same normal and uv */
  if(ix.length/3>want*1.05){const at=new Float32Array(pos.length/3*5);for(let i=0;i<pos.length/3;i++)at.set([g.n[i*3]*.5,g.n[i*3+1]*.5,g.n[i*3+2]*.5,g.u[i*2],g.u[i*2+1]],i*5);
   let r=MS.simplifyWithAttributes(ix,pos,3,at,5,[.5,.5,.5,.8,.8],null,want*3,o.err||.06,[]);if(r[0].length/3>want*1.5)r=MS.simplify(ix,pos,3,want*3,.12,[]);if(r[0].length/3>want*1.6){const q=MS.simplifySloppy?MS.simplifySloppy(ix,pos,3,null,want*3,.1):r;if(q[0].length>want)r=q}ix=r[0]}
  const map=new Map(),v=[];const I2=new Uint32Array(ix.length);ix.forEach((a,i)=>{let n=map.get(a);if(n===undefined){n=v.length;map.set(a,n);v.push(a)}I2[i]=n});
  const n=v.length,Q=new Uint16Array(n*3),N=new Int8Array(n*3),U=new Uint16Array(n*2),mn=[0,1,2].map(c=>Math.min(...[0]&&[v.reduce((s,a)=>Math.min(s,pos[a*3+c]),1e9)])),mx=[0,1,2].map(c=>v.reduce((s,a)=>Math.max(s,pos[a*3+c]),-1e9)),un=[0,1].map(c=>v.reduce((s,a)=>Math.min(s,g.u[a*2+c]),1e9)),ux=[0,1].map(c=>v.reduce((s,a)=>Math.max(s,g.u[a*2+c]),-1e9));
  v.forEach((a,i)=>{for(let c=0;c<3;c++){Q[i*3+c]=Math.round((pos[a*3+c]-mn[c])/((mx[c]-mn[c])||1)*65535);N[i*3+c]=Math.round(g.n[a*3+c]*127)}for(let c=0;c<2;c++)U[i*2+c]=Math.round((g.u[a*2+c]-un[c])/((ux[c]-un[c])||1)*65535)});
  const r=x=>+x.toFixed(5);geos[id].m.push({k,o:[0,1,2].map(c=>r(mn[c]-off[c])),s:[0,1,2].map(c=>r(mx[c]-mn[c])),t:[...un,...[0,1].map(c=>ux[c]-un[c])].map(r),p:b64(Q),n:b64(N),u:b64(U),i:n<65536?b64(new Uint16Array(I2)):null,c:ix.length/3});out+=ix.length/3}
 sum.push(`${id}:${total|0}>${out}`)}
console.log(sum.join(' '));
const MO={};for(const k in mats){const{mt,size,mask}=mats[k],bc=mt.getBaseColorTexture(),nt=mt.getNormalTexture(),rt=mt.getMetallicRoughnessTexture(),f=mt.getBaseColorFactor();MO[k]={mask:mask?1:0,c:f.slice(0,3).map(x=>+x.toFixed(3)),r:mt.getRoughnessFactor(),me:mt.getMetallicFactor(),d:bc&&await webp(bc.getImage(),size,{q:80}),n:nt&&await webp(nt.getImage(),size,{q:82}),a:rt&&await webp(rt.getImage(),Math.max(256,size/2),{q:70})}}
/* surface textures. grey: keep only light and shade, normalised, so that the game can tint it */
const TX={snow:['snow_02',1024,[.32,226]],slush:['asphalt_snow',768,[.75,165]],clump:['snow_03',768,[.4,205]],tar:['asphalt_02',1024,0],conc:['concrete_wall_006',1024,1],slab:['concrete_wall_008',1024,1],rough:['dirty_concrete',768,1],plas:['painted_plaster_wall',1024,1],worn:['worn_plaster_wall',768,1],brick:['red_brick',1024,0],corr:['rusty_corrugated_iron',768,1],cont:['container_side',768,1],sheet:['rusty_painted_metal',768,1],iron:['green_metal_rust',768,1],tile:['interior_tiles',768,0],paper:['decrepit_wallpaper',768,0],plank:['oak_wood_planks',1024,0],board:['distressed_painted_planks',768,1],pave:['concrete_pavement',768,0],bark:['bark_platanus',512,1],carpet:['dirty_carpet',512,0]};
const TO={};if(!EX)for(const k in TX){const[id,n,grey]=TX[k],f=x=>`${D}/texdl/${id}/${x}.jpg`;let buf=fs.readFileSync(f('Diffuse'));if(Array.isArray(grey)){/* evened out: less contrast, set brightness */const st=await sharp(buf).stats(),m=st.channels.reduce((a,c)=>a+c.mean,0)/3;buf=await sharp(buf).linear(grey[0],grey[1]-m*grey[0]).png().toBuffer()}else if(grey){const s=await sharp(buf).stats(),m=s.channels.reduce((a,c)=>a+c.mean,0)/3,g=190/m;buf=await sharp(buf).modulate({saturation:.22}).linear(g,0).png().toBuffer()}
 TO[k]={d:await webp(buf,n,{q:74}),n:await webp(fs.readFileSync(f('nor_gl')),n,{q:76}),a:await webp(fs.readFileSync(f('arm')),512,{q:68})}}
const w=(f,n,o)=>{const s=`/* Poly Haven, CC0. Built by tools/props.mjs */\n(window.${n}=window.${n}||{},Object.assign(window.${n},${JSON.stringify(o)}));\n`;fs.writeFileSync(path.join(OUT,f),s);console.log(f,(s.length/1e6).toFixed(2),'MB')};
if(EX){w('models2.js','GEOP',geos);w('skins4.js','MATP',MO);process.exit(0)}
const tk=Object.keys(TO),h=Math.ceil(tk.length/3),pk=(o,a)=>Object.fromEntries(a.map(k=>[k,o[k]]));for(let i=0;i<3;i++)w(`tex${i+1}.js`,'TEXP',pk(TO,tk.slice(i*h,i*h+h)));
w('models.js','GEOP',geos);const mk=Object.keys(MO),q=Math.ceil(mk.length/3);for(let i=0;i<3;i++)w(`skins${i+1}.js`,'MATP',pk(MO,mk.slice(i*q,i*q+q)));
