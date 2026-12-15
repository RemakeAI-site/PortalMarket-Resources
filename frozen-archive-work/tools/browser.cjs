const {chromium}=require('playwright');
const fs=require('node:fs');
const http=require('node:http');
const p=require('node:path');
const dir=p.join(__dirname,'..','browser-fixture');
const qa=p.join(__dirname,'..','qa');
const wasm={'.html':'text/html; charset=utf-8','.js':'application/javascript','.png':'image/png','.webp':'image/webp','.bin':'application/octet-stream'};
const server=http.createServer((req,res)=>{
 let pathname;
 try{pathname=decodeURIComponent(new URL(req.url,'http://127.0.0.1').pathname);}catch{res.writeHead(400).end();return;}
 const name=p.basename(pathname)||'index.html';
 const file=p.join(dir,name);
 if(!fs.existsSync(file)){res.writeHead(404).end();return;}
 res.writeHead(200,{'Content-Type':wasm[p.extname(name)]||'application/octet-stream','Content-Length':fs.statSync(file).size});
 fs.createReadStream(file).pipe(res);
});
(async()=>{
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
 const base='http://127.0.0.1:'+server.address().port+'/';
 const browser=await chromium.launch({executablePath:process.env.PORTAL_CHROME||p.join(__dirname,'..','..','school-diary-android','tooling','chrome-headless-shell-linux64','chrome-headless-shell'),headless:true,args:['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader','--disable-features=GamepadMultitouch,GamepadButtonAxisEvents,GamepadVibration']});
 try{
  const c=await browser.newContext({viewport:{width:844,height:390},hasTouch:true,deviceScaleFactor:1});
  await c.addInitScript(()=>{Object.defineProperty(Navigator.prototype,'getGamepads',{configurable:true,value:()=>[]});});
  const page=await c.newPage(),errors=[],failed=[],fetches=[];
  page.on('pageerror',e=>errors.push(String(e)));
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
  page.on('requestfailed',r=>failed.push([r.url(),r.failure()?.errorText]));
  page.on('response',r=>{if(r.status()>=400)failed.push([r.url(),r.status()]);});
  page.on('request',r=>fetches.push(new URL(r.url()).pathname));
  await page.goto(base+'?mode=survey&quality=fast',{waitUntil:'domcontentloaded'});
  await page.waitForFunction(()=>window.__pmMenuReady===true,null,{timeout:85000});
  if(fetches.some(x=>x.includes('pm29-frozen-')))throw new Error('world 5 pack fetched from menu');
  await page.screenshot({path:p.join(qa,'browser-title.jpg')});
  console.log('WEB_MENU_READY',await page.evaluate(()=>performance.getEntriesByName('pm-menu-rendered')[0]?.startTime));
  if(process.argv.includes('--world')){
   await page.touchscreen.tap(230,271);
   await page.waitForFunction(()=>window.__pmPlayReady===true,null,{timeout:70000});
   console.log('WEB_SHOP_READY',await page.evaluate(()=>performance.getEntriesByName('pm-play-rendered')[0]?.startTime));
   await page.keyboard.press('Escape');
   await page.waitForTimeout(500);
   await page.touchscreen.tap(330,132);
   const cdp=await c.newCDPSession(page);
   const maxWait=new Promise((_,reject)=>setTimeout(()=>reject(new Error('map capture stalled')),20000));
   try{
    const img=await Promise.race([cdp.send('Page.captureScreenshot',{format:'jpeg',quality:90,captureBeyondViewport:false}),maxWait]);
    fs.writeFileSync(p.join(qa,'browser-map.jpg'),Buffer.from(img.data,'base64'));
   }catch(e){console.warn(String(e));}
   if(process.argv.includes('--frost')){
    const ij=(process.env.PORTAL_MAP_COORD||'335,266').split(',').map(Number);
    await page.touchscreen.tap(...ij);
    await page.waitForFunction(()=>performance.getEntriesByName('pm:frozen-controls-ready').length>0,null,{timeout:85000});
    console.log('WEB_FROZEN_READY',await page.evaluate(()=>performance.measure('frozen-entry','pm:frozen-travel-requested','pm:frozen-controls-ready').duration));
   }
  }
  const metrics=await page.evaluate(()=>({marks:performance.getEntriesByType('mark').map(x=>[x.name,x.startTime]),stage:document.documentElement.dataset.portalStage,revision:document.querySelector('script[src*=loading-frozen]')?.getAttribute('src')}));
  console.log(JSON.stringify({metrics,errors,failed,fetches},null,2));
  if(errors.length||failed.length)process.exitCode=1;
 }catch(e){let z=browser.contexts()[0]?.pages()[0]; if(z&&!z.isClosed()) await z.screenshot({path:p.join(qa,"browser-timeout.jpg"),timeout:5000}).catch(()=>{}); throw e;}finally{await browser.close();server.close();}
})().catch(err=>{console.error(err); server.close(); process.exitCode=1;});
