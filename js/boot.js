/* loads the library, the character data and then the game, in order, showing progress on the title screen */
{const A=['anims','lyosha','nina','marat','misha','sveta','kostya','cold1','cold2','cold3','stoker','ped1','ped2','ped3','ped4','ped5','ped6','dog'].map(n=>'assets/'+n+'.js'),
J=['01-core','02-textures','03-district','04-city','05-world','06-people','07-cast','08-state','09-sound','10-combat','11-dialogue','12-story','13-ui','14-input','15-sim','16-cars','17-view','18-sandbox','19-main'].map(n=>'js/'+n+'.js'),
L=['js/three.min.js',...A,...J],b=document.querySelector('#new');let n=0,bad=0;
const go=()=>{for(const u of L){const s=document.createElement('script');s.src=u;s.async=false;s.onload=()=>{n++;if(!bad&&b.disabled)b.textContent=n<L.length?'Loading '+Math.round(n/L.length*100)+'%':b.textContent};s.onerror=()=>{bad=1;b.textContent='A file failed to load. Refresh to try again.'};document.body.append(s)}};
Promise.race([Promise.all([document.fonts.load('20px "Stalinist One"'),document.fonts.load('20px "PT Sans Narrow"')]),new Promise(r=>setTimeout(r,2500))]).then(go,go)}
