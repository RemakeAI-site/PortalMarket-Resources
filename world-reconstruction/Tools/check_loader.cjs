/** Test the generated loader itself with real gzip, SHA-256, streams and exact delivered
 * assets. Unlike the browser test this does not start Godot; its FS sink is observed. */
const path=require("node:path"), fs=require("node:fs"), vm=require("node:vm"), assert=require("node:assert/strict");
const web=path.resolve(process.argv[2]), proof=path.resolve(process.argv[3]);
const file=(dir,name)=>fs.readFileSync(path.join(dir,name));
const html=file(web,'index.html').toString();
const loaderName=html.match(/src="(portal-loading-reconstruction-[^"]+\.js)"/)[1];
const source=file(web,loaderName).toString();
function runtime(variant,access="disabled",broken=/^$/) {
  const calls=[],writes=[],progress=[],errors=[];
  const h={ReadableStream,Response,DecompressionStream,ArrayBuffer,Uint8Array,DataView,
    Object,Error,URL,AbortController,performance,crypto,console:{warn:(...x)=>errors.push(x)},
    setInterval,clearInterval,setTimeout,clearTimeout,requestAnimationFrame:setImmediate,queueMicrotask,
    navigator:{onLine:true},location:{href:"https://test.invalid/games/?v=abc&mode=survey"},
    document:{currentScript:{src:"https://test.invalid/games/"+loaderName}},
    indexedDB:{open(){if(access==="disabled")throw new Error("Storage denied"); return {}}},
    engine:{copyToFS(name,bytes){assert.deepEqual(Buffer.from(bytes),file(proof,name.slice(1))); writes.push(name);}},
    async fetch(url,options){
      assert(!url.search && url.pathname.startsWith("/games/"));
      const n=path.basename(url.pathname);
      calls.push([n,options.cache]);
      if(broken.test(n))return new Response(null,{status:503});
      return new Response(file(web,n));
    }
  };
  h.window=h;
  vm.runInNewContext(source,h);
  h.portalLoading.selectGraphics({getExtension:n=>variant==="s3tc"?n!=="WEBGL_compressed_texture_etc":variant==="etc2"?n==="WEBGL_compressed_texture_etc":false});
  h.portalLoading.watch(event=>progress.push(event));
  return {h,calls,progress,writes,errors};
}
async function load(r,variant) {
  const {h,calls,progress,writes}=r;
  const [wasm,raw]=await Promise.all([h.portalAssetFetch('index.wasm').then(r=>r.arrayBuffer()),h.portalLoading.loadPack()]);
  assert.equal(wasm.byteLength,39514754);
  assert.deepEqual(Buffer.from(raw),file(proof,variant+'.pck'));
  assert.equal(h.portalLoading.packSize,raw.byteLength);
  await new Promise(setImmediate);
  const end=progress.at(-1), names=calls.map(c=>c[0]);
  assert(end.total===end.verified && end.loaded===end.total && end.fromCache===0 && end.total>0);
  assert(names.length===new Set(names).size && names.every(x=>!x.startsWith("pm-world-") && !x.startsWith("pm-recon-world-")));
  const request=id=>new Promise(resolve=>h.portalWorlds.request(id,(n,ok)=>resolve([n,ok])));
  const worlds=[1,2,3,5,6,7,8,9,10,11,1,3,4,0,9];
  assert.deepEqual(await Promise.all(worlds.map(request)),worlds.map(n=>[n,n!==4&&n!==0]));
  assert.equal(writes.length,11);
  assert.equal(new Set(writes).size,11);
  assert.equal(new Set(calls.map(c=>c[0])).size,calls.length);
  assert.deepEqual(r.errors,[]);
  console.log(variant,'PASS',end.total,'bytes. All 10 world buffers + shared pack exactly match native proofs.');
}
(async()=>{
  for(const variant of Object.keys(JSON.parse(file(proof,"manifest.json")).packs))await load(runtime(variant,variant==="both"?"hung":"disabled"),variant);
  const r=runtime("s3tc","disabled",/^pm-recon-world-1-/);
  const first=await new Promise(resolve=>r.h.portalWorlds.request(1,(_,ok)=>resolve(ok)));
  const retry=r.calls.filter(c=>c[0].startsWith('pm-recon-world-1-'));
  assert.equal(first,false);assert.equal(r.h.portalLoading.error,null);
  assert.deepEqual(retry.map(c=>c[1]),['default','reload']);
  assert.deepEqual(r.writes,['/pm-world-shared.pck']);
  console.log('World failure bounded and never mounted a partial world.');
})().catch(err=>{console.error(err);process.exitCode=1;});
