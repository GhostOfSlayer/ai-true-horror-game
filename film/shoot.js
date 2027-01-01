// Βγάζει καρέ: node shoot.js <φάκελος> <πλάτος> <δείγματα> t1,t2,... | fps=24 [a-b]
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
(async()=>{ const [out,w,n,ts,rng]=process.argv.slice(2); fs.mkdirSync(out,{recursive:true}); const W=+w,H=Math.round(W*.45/2)*2;
 const b=await chromium.launch({args:['--use-angle=swiftshader','--use-gl=angle','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--disable-gpu-watchdog']}); const p=await b.newPage(); p.setDefaultTimeout(0); p.on('console',m=>{if(m.type()=='error')console.log(m.text().slice(0,3000))}); p.on('pageerror',e=>console.log('ERR',e.message));
 let t0=Date.now(); await p.goto('file://'+path.resolve(__dirname,'syndromitis-film.html')+'?off'); await p.evaluate(async([W,H])=>{await window.ready;size(W,H,W,H)},[W,H]); console.log('compile',Date.now()-t0);
 let L; if(ts.startsWith('fps=')){const f=+ts.slice(4),[a,z]=(rng||'0-99999').split('-').map(Number);L=[];for(let i=a;i<=z&&i/f<12;i++)L.push([i/f,String(i).padStart(4,'0'),1/f/2])} else L=ts.split(',').map(x=>[+x,(+x).toFixed(2).padStart(5,'0'),0]);
 for(const [t,name,sh] of L){ const f=path.join(out,name+'.png'); if(fs.existsSync(f))continue; t0=Date.now(); const d=await p.evaluate(([t,n,s,sh])=>{frame(t,n,s,110,1,sh);return cv.toDataURL('image/png')},[t,+n,Math.round(t*24)+1,sh]); fs.writeFileSync(f+'.tmp',Buffer.from(d.split(',')[1],'base64')); fs.renameSync(f+'.tmp',f); if(!ts.startsWith('fps')||L.indexOf(L.find(q=>q[1]==name))%10==0)console.log(name,Date.now()-t0,'ms'); }
 await b.close(); })();
