"use strict";
const portalAssets = {"index-polish.bin":[[["index-polish-2c7fc0fa33c5988b.bin",506299,"2c7fc0fa33c5988b2d6cc023fd7e68f45ea932dcceab4b382e6b885a729c8107"]],528412,"application/octet-stream"],"index.wasm":[[["pm210-web2-wasm-1.bin",7340032,"04aecf48154142f55cf036c700cdf517a253a6283b139b634d1deeedc40a32c9"],["pm210-web2-wasm-2.bin",2774259,"c445fae24793295f69bc9c130c5c35ef1df200e4ad766b77f3a22e423a72e6b6"]],39514754,"application/wasm"],"pm-world-shared.pck":[[["pm-world-shared-69f0895951182782.bin",2050798,"69f0895951182782f49fd08ceb010ac2665bb1d6f2572c93021254e643a69e3f"]],2453212,"application/octet-stream"],"pm-world-1.pck":[[["pm-world-1-b2ab740e37b145d8.bin",7340032,"b2ab740e37b145d8debaf05d6ab04cce3f09c700d245a66d2e9ec45b7956dab7"],["pm-world-1-72aeb9548c94f6f8.bin",7340032,"72aeb9548c94f6f8e602941cfaf17ed8bcf43754c9a7f26bd5cf4399421a13d4"],["pm-world-1-5fdecfb8a8bbd77a.bin",87671,"5fdecfb8a8bbd77a1886afb79f8996d8a3d7716f302f76f05cf7b6ff4a4c49f1"]],15272144,"application/octet-stream"],"pm-world-2.pck":[[["pm-world-2-8e125a11a16d06ea.bin",27126,"8e125a11a16d06ead431deeedc6003d7945c80262292ae0593eba22346652810"]],37668,"application/octet-stream"],"pm-world-3.pck":[[["pm-world-3-720de535a2702e62.bin",47215,"720de535a2702e627ed67467abbb1f64bc9295339437e7cc943bfdaf872e4cd0"]],49396,"application/octet-stream"],"index-base.pck":[[["index-f2a4a8d472b11b92.bin",7340032,"f2a4a8d472b11b92cea0c6bb321ed10f3472e809e887748af84cdc56e9ad80dc"],["index-2a853c613f2b1cab.bin",7340032,"2a853c613f2b1caba832256fa182176e2131a242afb2997edd4d338cac8e90e2"],["index-a3cd6a7310dc5cbb.bin",2450832,"a3cd6a7310dc5cbb54cc806cb799c67f536c86d6ea0146071e17d01012be7e66"]],24358956,"application/octet-stream"],"index-update.bin":[[["index-shop-update-c923ced9d28df73b.bin",1307848,"c923ced9d28df73be6eee66f7cb9f3078776764e40ca68d4cf823527c6b5d6e6"]],1384427,"application/octet-stream"],"pm-world-5.pck":[[["pm-world-5-9b96316322be5ad5.bin",29281,"9b96316322be5ad5b8a5913fdecab6f87b8c9deeaa1850167ce3df3ca4a91c12"]],30048,"application/octet-stream"],"pm-world-6.pck":[[["pm-world-6-b182358fb91a2f9e.bin",28403,"b182358fb91a2f9eea88de853cc54027fdca8f7dc16fdb14e8c29da44807a39f"]],29216,"application/octet-stream"],"pm-world-7.pck":[[["pm-world-7-324555348a4e0777.bin",37169,"324555348a4e0777073e516230073a2b2e45094df47ad65f1e484badab570849"]],37328,"application/octet-stream"],"pm-world-8.pck":[[["pm-world-8-6f132b878e4cc631.bin",61220,"6f132b878e4cc6313b3f42af2edfa45c5444ff128484feb335e84150d92f5baf"]],62464,"application/octet-stream"],"pm-world-9.pck":[[["pm-world-9-2665ed7b641b028c.bin",74311,"2665ed7b641b028c080a5be5e8d61eabc5b2a72c59c42fc8d5062dc6f6a18629"]],75520,"application/octet-stream"],"pm-world-10.pck":[[["pm-world-10-8ddc53cab687dc1c.bin",72453,"8ddc53cab687dc1cad8a9f3d65711b3ce70d5829627172edf73064ae014cae8a"]],72688,"application/octet-stream"],"pm-world-11.pck":[[["pm-world-11-0578a7a5536c221a.bin",65748,"0578a7a5536c221aede185ad7c57a1c0bff259d3165e141b45430d5cdf2b0c07"]],67376,"application/octet-stream"],"index-ateliers.bin":[[["index-ateliers-1e3cf98cd961631a.bin",441766,"1e3cf98cd961631a9e1996272eb6837d33e0e85e018351b5ac1723b6f67780d0"]],464060,"application/octet-stream"]};
// A separate IndexedDB database keeps assets out of Godot's save storage.
const portalCache = new Promise(resolve => {
  if (!globalThis.indexedDB) { resolve(null); return; }
  let request;
  try { request = indexedDB.open("portal-market-asset-cache", 1); }
  catch (_) { resolve(null); return; }
  const timer = setTimeout(() => resolve(null), 1500);
  request.onupgradeneeded = () => {
    request.result.createObjectStore("chunks").createIndex("stored", "stored");
  };
  request.onsuccess = () => {
    clearTimeout(timer);
    request.result.onversionchange = () => request.result.close();
    resolve(request.result);
  };
  request.onerror = () => { clearTimeout(timer); resolve(null); };
  request.onblocked = () => { clearTimeout(timer); resolve(null); };
});
const portalBase = new URL(".", document.currentScript.src);

function readChunk(db, key) {
  return new Promise(resolve => {
    try {
      const req = db.transaction("chunks").objectStore("chunks").get(key);
      req.onsuccess = () => resolve(req.result?.bytes);
      req.onerror = () => resolve(null);
    } catch (_) { resolve(null); }
  });
}

function writeChunk(db, key, bytes) {
  return new Promise(resolve => {
    try {
      const tx = db.transaction("chunks", "readwrite");
      tx.oncomplete = tx.onabort = tx.onerror = () => resolve();
      const store = tx.objectStore("chunks");
      store.put({ bytes, stored: Date.now() }, key);
      // The largest transfer chunk is 7 MiB. Keep a bounded number of
      // entries across versions without ever touching the save database.
      const count = store.count();
      count.onsuccess = () => {
        let surplus = count.result - 30;
        if (surplus <= 0) return;
        const old = store.index("stored").openKeyCursor();
        old.onsuccess = () => {
          const cursor = old.result;
          if (!cursor || surplus <= 0) return;
          if (cursor.primaryKey !== key) { store.delete(cursor.primaryKey); surplus--; }
          cursor.continue();
        };
      };
    } catch (_) { resolve(); }
  });
}

async function portalChunk(part) {
  const [name, size, digest] = part;
  const url = new URL(name, portalBase);
  const cache = await portalCache;
  if (cache) {
    const bytes = await readChunk(cache, digest);
    if (bytes && bytes.byteLength === size) return bytes;
  }
  const abort = new AbortController();
  const timer = setTimeout(() => abort.abort(), 45000);
  try {
    const response = await fetch(url, { signal: abort.signal });
    if (!response.ok) throw new Error("HTTP " + response.status + " for " + name);
    const bytes = await response.arrayBuffer();
    if (bytes.byteLength !== size) throw new Error("Incomplete game chunk: " + name);
    if (globalThis.crypto?.subtle) {
      const hash = [...new Uint8Array(await crypto.subtle.digest("SHA-256", bytes))]
        .map(n => n.toString(16).padStart(2, "0")).join("");
      if (hash !== digest) throw new Error("Corrupt game chunk: " + name);
    }
    if (cache) void writeChunk(cache, digest, bytes);
    return bytes;
  } finally { clearTimeout(timer); }
}

async function portalAssetFetch(file) {
  const name = new URL(file, location.href).pathname.split("/").pop();
  if (name === "index.pck") return atlasShopPack();
  const spec = portalAssets[name];
  if (!spec) return fetch(file);
  const [parts, size, mime] = spec;
  let index = 0;
  let cancelled = false;
  const inflight = new Map();
  function prefetch(i) {
    if (i < parts.length && !inflight.has(i)) {
      // Attach rejection handler immediately: the other part may still be in flight.
      inflight.set(i, portalChunk(parts[i]).then(bytes => ({bytes}), error => ({error})));
    }
  }
  // Lumoria is split into three transfers. Begin all three together instead of
  // paying for the last transfer after the first chunk, even on a cold entrance.
  const windowSize = name === "pm-world-1.pck" ? 3 : 2;
  for (let i = 0; i < windowSize; i++) prefetch(i);
  const packed = new ReadableStream({
    async pull(controller) {
      if (index >= parts.length) { controller.close(); return; }
      try {
        const i = index++;
        const {bytes, error} = await inflight.get(i);
        inflight.delete(i);
        if (error) throw error;
        if (!cancelled) {
          prefetch(i + windowSize);
          controller.enqueue(new Uint8Array(bytes));
        }
      } catch (error) {
        if (!cancelled) controller.error(error);
      }
    },
    cancel() { cancelled = true; }
  });
  return new Response(packed.pipeThrough(new DecompressionStream("gzip")), {
    headers: { "Content-Type": mime, "Content-Length": String(size) }
  });
}

window.portalWorlds = (() => {
  const staged = new Map();
  function stage(key) {
    if (staged.has(key)) return staged.get(key);
    const file = `pm-world-${key}.pck`;
    const task = portalAssetFetch(file).then(async response => {
      const size = portalAssets[file][1];
      // Allocate the known pack size once rather than retain every decompressed
      // chunk until concat. Keep the validated bytes in MEMFS, never in the save FS.
      const bytes = new Uint8Array(size);
      const reader = response.body.getReader();
      let offset = 0;
      try {
        for (;;) {
          const {done, value} = await reader.read();
          if (done) break;
          if (offset + value.byteLength > size) throw new Error("Oversized world pack");
          bytes.set(value, offset);
          offset += value.byteLength;
        }
      } catch (error) {
        try { await reader.cancel(); } catch (_) {}
        throw error;
      } finally { reader.releaseLock(); }
      if (offset !== size) throw new Error("Incomplete world pack");
      engine.copyToFS("/" + file, bytes.buffer);
    }).catch(error => {
      staged.delete(key);
      throw error;
    });
    staged.set(key, task);
    return task;
  }
  return {
    request(world, callback) {
      if (![1,2,3,5,6,7,8,9,10,11].includes(world)) {
        queueMicrotask(() => callback(world, false));
        return;
      }
      const keys = world === 1 || world === 3 ? ["shared", world] : [world];
      Promise.all(keys.map(stage)).then(
        () => callback(world, true),
        error => { console.warn("Portal world load:", error.message); callback(world, false); }
      );
    }
  };
})();

const atlasLength = 26007676;
const atlasSegments = [[2,0,112],[0,112,3281],[1,112,15],[0,3408,3249],[1,127,15],[0,6672,3258],[1,142,6],[0,9936,3249],[1,148,15],[0,13200,3586],[1,163,14],[0,16800,3263],[1,177,1],[0,20064,3419],[1,178,5],[0,23488,3304],[1,183,8],[0,26800,685],[1,191,3],[0,27488,3034],[1,194,6],[0,30528,3393],[1,200,15],[0,33936,8],[1,215,8],[0,33952,2470456],[1,223,8],[0,2504416,3331308],[1,231,4],[0,5835728,264019],[1,235,13],[0,6099760,349596],[1,248,4],[0,6449360,349596],[1,252,4],[0,6798960,87452],[1,256,4],[0,6886416,87452],[1,260,4],[0,6973872,809420],[1,264,4],[0,7783296,699116],[1,268,4],[0,8482416,699116],[1,272,4],[0,9181536,699116],[1,276,4],[0,9880656,174828],[1,280,4],[0,10055488,174828],[1,284,4],[0,10230320,699116],[1,288,4],[0,10929440,699116],[1,292,4],[0,11628560,699116],[1,296,4],[0,12327680,699116],[1,300,4],[0,13026800,349604],[1,304,12],[0,13376416,349604],[1,316,12],[0,13726032,174828],[1,328,4],[0,13900864,174828],[1,332,4],[0,14075696,699116],[1,336,4],[0,14774816,699116],[1,340,4],[0,15473936,174828],[1,344,4],[0,15648768,174828],[1,348,4],[0,15823600,699116],[1,352,4],[0,16522720,699116],[1,356,4],[0,17221840,1398180],[1,360,12],[0,18620032,1398180],[1,372,12],[0,20018224,174828],[1,384,4],[0,20193056,174828],[1,388,4],[0,20367888,349596],[1,392,4],[0,20717488,349596],[1,396,4],[0,21067088,87452],[1,400,4],[0,21154544,87452],[1,404,4],[0,21242000,30990],[1,408,2],[0,21272992,31364],[1,410,12],[0,21304368,39564],[1,422,4],[0,21343936,34761],[1,426,7],[0,21378704,11258],[1,433,6],[0,21389968,2978],[1,439,14],[0,21392960,10210],[1,453,14],[0,21403184,107417],[1,467,7],[0,21510608,100235],[1,474,5],[0,21610848,100866],[1,479,14],[0,21711728,50367],[1,493,1],[0,21762096,51988],[1,494,12],[0,21814096,48339],[1,506,13],[0,21862448,47498],[1,519,6],[0,21909952,52068],[1,525,12],[0,21962032,47620],[1,537,12],[0,22009664,47987],[1,549,13],[0,22057664,52634],[1,562,6],[0,22110304,51785],[1,568,7],[0,22162096,53644],[1,575,4],[0,22215744,49834],[1,579,6],[0,22265584,11038],[1,585,2],[0,22276624,3066],[1,587,6],[0,22279696,17110],[1,593,10],[0,22296816,3090],[1,603,14],[0,22299920,13550],[1,617,2],[0,22313472,7001],[1,619,7],[0,22320480,3695],[1,626,1],[0,22324176,34582],[1,627,10],[0,22358768,2787],[1,637,13],[0,22361568,1828],[1,650,12],[0,22363408,5804],[1,662,4],[0,22369216,142],[1,666,2],[0,22369360,17416],[1,668,8],[0,22386784,4676],[1,676,12],[0,22391472,6372],[1,688,12],[0,22397856,2959],[1,700,981457],[0,22400816,699116],[1,982157,4],[0,23099936,699116],[1,982161,4164],[0,23799056,4010],[1,986325,6],[0,23803072,5887],[1,986331,1],[0,23808960,11633],[1,986332,15],[0,23820608,7661],[1,986347,3],[0,23828272,2706],[1,986350,9870],[0,23839888,97],[1,996220,15],[0,23840000,708],[1,996235,12],[0,23840720,197],[1,996247,11],[0,23840928,172],[1,996258,4],[0,23841104,171],[1,996262,5],[0,23841280,172],[1,996267,4],[0,23841456,172],[1,996271,4],[0,23841632,180],[1,996275,12],[0,23841824,104],[1,996287,8],[0,23841936,105],[1,996295,7],[0,23842048,193],[1,996302,15],[0,23842256,711],[1,996317,9],[0,23842976,203],[1,996326,5],[0,23843184,211],[1,996331,13],[0,23843408,175],[1,996344,1],[0,23843584,1060],[1,996345,12],[0,23844656,200],[1,996357,8],[0,23844864,614],[1,996365,10],[0,23845488,179],[1,996375,13],[0,23845680,534],[1,996388,10],[0,23846224,179],[1,996398,13],[0,23846416,173],[1,996411,3],[0,23846592,172],[1,996414,4],[0,23846768,901],[1,996418,11],[0,23847680,355],[1,996429,13],[0,23848048,180],[1,996442,12],[0,23848240,179],[1,996454,13],[0,23848432,180],[1,996467,12],[0,23848624,180],[1,996479,12],[0,23848816,179],[1,996491,13],[0,23849008,178],[1,996504,14],[0,23849200,178],[1,996518,14],[0,23849392,178],[1,996532,14],[0,23849584,354],[1,996546,14],[0,23849952,178],[1,996560,14],[0,23850144,178],[1,996574,14],[0,23850336,177],[1,996588,15],[0,23850528,354],[1,996603,14],[0,23850896,104],[1,996617,8],[0,23851008,104],[1,996625,8],[0,23851120,708],[1,996633,12],[0,23851840,197],[1,996645,11],[0,23852048,698],[1,996656,6],[0,23852752,196],[1,996662,12],[0,23852960,175],[1,996674,1],[0,23853136,168],[1,996675,8],[0,23853312,172],[1,996683,4],[0,23853488,179],[1,996687,13],[0,23853680,178],[1,996700,14],[0,23853872,173],[1,996714,3],[0,23854048,166],[1,996717,10],[0,23854224,706],[1,996727,14],[0,23854944,197],[1,996741,11],[0,23855152,168],[1,996752,8],[0,23855328,358],[1,996760,10],[0,23855696,2362],[1,996770,49894],[0,23889504,1667],[1,1046664,13],[0,23891184,2066],[1,1046677,5806],[0,23893920,529],[1,1052483,15],[0,23894464,100300],[1,1052498,4],[0,23994768,1149],[1,1052502,3],[0,23995920,104],[1,1052505,8],[0,23996032,109],[1,1052513,3],[0,23996144,109],[1,1052516,3],[0,23996256,103],[1,1052519,9],[0,23996368,370],[1,1052528,14],[0,23996752,376],[1,1052542,8],[0,23997136,378],[1,1052550,6],[0,23997520,382],[1,1052556,2],[0,23997904,389],[1,1052558,11],[0,23998304,388],[1,1052569,12],[0,23998704,390],[1,1052581,10],[0,23999104,369],[1,1052591,15],[0,23999488,378],[1,1052606,6],[0,23999872,377],[1,1052612,7],[0,24000256,743],[1,1052619,649],[0,24001008,375],[1,1053268,9],[0,24001392,758],[1,1053277,10],[0,24002160,382],[1,1053287,2],[0,24002544,109],[1,1053289,3],[0,24002656,105],[1,1053292,791],[0,24003552,38],[1,1054083,9674],[0,24012736,40],[1,1063757,2744],[0,24015392,1015],[1,1066501,9],[0,24016416,53],[1,1066510,11],[0,24016480,8504],[1,1066521,11512],[0,24024992,49],[1,1078033,7759],[0,24032736,11044],[1,1085792,11484],[0,24043792,49],[1,1097276,15],[0,24043856,2813],[1,1097291,3],[0,24046672,50],[1,1097294,14414],[0,24050528,49],[1,1111708,15],[0,24050592,9401],[1,1111723,5207],[0,24060000,41],[1,1116930,7],[0,24060048,3214],[1,1116937,2],[0,24063264,44],[1,1116939,4],[0,24063312,1914],[1,1116943,2886],[0,24065232,45],[1,1119829,66979],[0,24080672,50],[1,1186808,14],[0,24080736,1852],[1,1186822,4],[0,24082592,45],[1,1186826,3],[0,24082640,3365],[1,1186829,11],[0,24086016,45],[1,1186840,3],[0,24086064,10099],[1,1186843,13],[0,24096176,47],[1,1186856,1],[0,24096224,3145],[1,1186857,7],[0,24099376,2668],[1,1186864,4],[0,24102048,44],[1,1186868,4],[0,24102096,1118],[1,1186872,2],[0,24103216,43],[1,1186874,5],[0,24103264,4826],[1,1186879,6],[0,24108096,3109],[1,1186885,8587],[0,24111216,49],[1,1195472,15],[0,24111280,4189],[1,1195487,3],[0,24115472,8342],[1,1195490,10],[0,24123824,49],[1,1195500,15],[0,24123888,5384],[1,1195515,1176],[0,24129280,39],[1,1196691,28777],[0,24152176,44],[1,1225468,4],[0,24152224,1656],[1,1225472,8],[0,24153888,45],[1,1225480,3],[0,24153936,3846],[1,1225483,10],[0,24157792,957],[1,1225493,3],[0,24158752,52],[1,1225496,13948],[0,24172672,45],[1,1239444,3],[0,24172720,7405],[1,1239447,3],[0,24180128,52],[1,1239450,12],[0,24180192,6743],[1,1239462,9],[0,24186944,45],[1,1239471,3],[0,24186992,4100],[1,1239474,12],[0,24191104,47],[1,1239486,1],[0,24191152,5643],[1,1239487,5],[0,24196800,39],[1,1239492,1849],[0,24198608,39],[1,1241341,32121],[0,24220832,45],[1,1273462,3],[0,24220880,3690],[1,1273465,6],[0,24224576,40],[1,1273471,21288],[0,24244304,45],[1,1294759,3],[0,24244352,7193],[1,1294762,7],[0,24251552,40],[1,1294769,8],[0,24251600,13561],[1,1294777,7],[0,24265168,37],[1,1294784,51403],[0,24314368,44],[1,1346187,4],[0,24314416,1492],[1,1346191,12],[0,24315920,49],[1,1346203,15],[0,24315984,14697],[1,1346218,7],[0,24330688,52],[1,1346225,12],[0,24330752,3474],[1,1346237,10782],[2,112,528300]];
async function atlasShopPackOriginal() {
  async function patch(file) {
    const response = await portalAssetFetch(file);
    const bytes = new Uint8Array(await response.arrayBuffer());
    if (bytes.length !== portalAssets[file][1]) throw new Error('Incomplete game update: ' + file);
    return bytes;
  }
  const [update, polish, oldResponse] = await Promise.all([
    patch('index-update.bin'), patch('index-polish.bin'), portalAssetFetch('index-base.pck')
  ]);
  const reader = oldResponse.body.getReader();
  let oldOffset = 0, pending = new Uint8Array(0), idx = 0, consumed = 0;
  let ended = false;
  async function refill() {
    const {value, done} = await reader.read();
    if (done) throw new Error('Incomplete base game pack');
    pending = value;
  }
  const combined = new ReadableStream({
    async pull(controller) {
      try {
        while (idx < atlasSegments.length) {
          const [source, start, size] = atlasSegments[idx];
          if (source) {
            controller.enqueue((source === 1 ? update : polish).subarray(start, start + size));
            idx++; return;
          }
          while (oldOffset < start) {
            if (!pending.length) await refill();
            const skip = Math.min(start - oldOffset, pending.length);
            pending = pending.subarray(skip);
            oldOffset += skip;
          }
          if (!pending.length) await refill();
          const take = Math.min(size - consumed, pending.length);
          controller.enqueue(pending.subarray(0, take));
          pending = pending.subarray(take);
          oldOffset += take; consumed += take;
          if (consumed === size) { idx++; consumed = 0; }
          return;
        }
        ended = true;
        await reader.cancel();
        controller.close();
      } catch (error) {
        controller.error(error); if (!ended) void reader.cancel().catch(() => {});
      }
    },
    cancel() { return reader.cancel(); }
  });
  return new Response(combined, {headers: {'Content-Type':'application/octet-stream','Content-Length':String(atlasLength)}});
}

// Load only the revised scripts and pack directory; keep the cached shop assets.
const pcPackLength = 26441548;
async function atlasShopPack() {
  const [patch, original] = await Promise.all([
    portalAssetFetch('index-ateliers.bin'),
    atlasShopPackOriginal()
  ]);
  const tail = new Uint8Array(await patch.arrayBuffer());
  if (tail.length !== portalAssets['index-ateliers.bin'][1]) {
    void original.body.cancel().catch(() => {});
    throw new Error('Incomplete visual upgrade patch');
  }
  const source = original.body.getReader();
  let pos = 0;
  let headerSent = false;
  const cut = 25977600;
  const stream = new ReadableStream({
    async pull(controller) {
      if (!headerSent) {
        headerSent = true;
        controller.enqueue(tail.subarray(0, 112));
        return;
      }
      try {
        if (pos >= cut) {
          controller.enqueue(tail.subarray(112));
          controller.close();
          void source.cancel().catch(() => {});
          return;
        }
        while (true) {
          const {value,done} = await source.read();
          if (done) throw new Error("Incomplete game pack");
          const start = pos;
          pos += value.byteLength;
          if (pos <= 112) continue;
          controller.enqueue(value.subarray(Math.max(0,112-start), Math.min(value.byteLength,cut-start)));
          return;
        }
      } catch (err) { controller.error(err); void source.cancel().catch(() => {}); }
    },
    cancel(reason) { return source.cancel(reason); }
  });
  return new Response(stream, {headers: {"Content-Type":"application/octet-stream","Content-Length":String(pcPackLength)}});
}
