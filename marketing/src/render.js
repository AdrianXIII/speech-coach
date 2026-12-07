const {chromium}=require('playwright-core');const fs=require('fs');
const [,,html,out,fps='30',only]=process.argv;
(async()=>{
 const b=await chromium.launch({executablePath:process.env.HOME+'/.cache/ms-playwright/chromium-1243/chrome-linux64/chrome'});
 const pg=await b.newPage({viewport:{width:1080,height:1920}});
 await pg.goto('file://'+require('path').resolve(html));await pg.waitForTimeout(300);
 const D=await pg.evaluate(()=>DURATION);fs.mkdirSync(out,{recursive:true});
 const times=only?only.split(',').map(Number):[...Array(Math.round(D*fps)).keys()].map(i=>i/fps);
 for(let i=0;i<times.length;i++){await pg.evaluate(t=>render(t),times[i]);
   await pg.screenshot({path:`${out}/f${String(i).padStart(5,'0')}.${only?'png':'jpg'}`,...(only?{type:'png'}:{type:'jpeg',quality:95})});}
 await b.close();})();
