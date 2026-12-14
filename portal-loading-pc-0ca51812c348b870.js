"use strict";
const portalAssets = {"index-polish.bin":[[["index-polish-2c7fc0fa33c5988b.bin",506299,"2c7fc0fa33c5988b2d6cc023fd7e68f45ea932dcceab4b382e6b885a729c8107"]],528412,"application/octet-stream"],"index.wasm":[[["pm210-web2-wasm-1.bin",7340032,"04aecf48154142f55cf036c700cdf517a253a6283b139b634d1deeedc40a32c9"],["pm210-web2-wasm-2.bin",2774259,"c445fae24793295f69bc9c130c5c35ef1df200e4ad766b77f3a22e423a72e6b6"]],39514754,"application/wasm"],"pm-world-shared.pck":[[["pm-world-shared-69f0895951182782.bin",2050798,"69f0895951182782f49fd08ceb010ac2665bb1d6f2572c93021254e643a69e3f"]],2453212,"application/octet-stream"],"pm-world-1.pck":[[["pm-world-1-b2ab740e37b145d8.bin",7340032,"b2ab740e37b145d8debaf05d6ab04cce3f09c700d245a66d2e9ec45b7956dab7"],["pm-world-1-72aeb9548c94f6f8.bin",7340032,"72aeb9548c94f6f8e602941cfaf17ed8bcf43754c9a7f26bd5cf4399421a13d4"],["pm-world-1-5fdecfb8a8bbd77a.bin",87671,"5fdecfb8a8bbd77a1886afb79f8996d8a3d7716f302f76f05cf7b6ff4a4c49f1"]],15272144,"application/octet-stream"],"pm-world-2.pck":[[["pm-world-2-8e125a11a16d06ea.bin",27126,"8e125a11a16d06ead431deeedc6003d7945c80262292ae0593eba22346652810"]],37668,"application/octet-stream"],"pm-world-3.pck":[[["pm-world-3-720de535a2702e62.bin",47215,"720de535a2702e627ed67467abbb1f64bc9295339437e7cc943bfdaf872e4cd0"]],49396,"application/octet-stream"],"index-base.pck":[[["index-f2a4a8d472b11b92.bin",7340032,"f2a4a8d472b11b92cea0c6bb321ed10f3472e809e887748af84cdc56e9ad80dc"],["index-2a853c613f2b1cab.bin",7340032,"2a853c613f2b1caba832256fa182176e2131a242afb2997edd4d338cac8e90e2"],["index-a3cd6a7310dc5cbb.bin",2450832,"a3cd6a7310dc5cbb54cc806cb799c67f536c86d6ea0146071e17d01012be7e66"]],24358956,"application/octet-stream"],"index-update.bin":[[["index-shop-update-c923ced9d28df73b.bin",1307848,"c923ced9d28df73be6eee66f7cb9f3078776764e40ca68d4cf823527c6b5d6e6"]],1384427,"application/octet-stream"],"pm-world-5.pck":[[["pm-world-5-9b96316322be5ad5.bin",29281,"9b96316322be5ad5b8a5913fdecab6f87b8c9deeaa1850167ce3df3ca4a91c12"]],30048,"application/octet-stream"],"pm-world-6.pck":[[["pm-world-6-b182358fb91a2f9e.bin",28403,"b182358fb91a2f9eea88de853cc54027fdca8f7dc16fdb14e8c29da44807a39f"]],29216,"application/octet-stream"],"pm-world-7.pck":[[["pm-world-7-324555348a4e0777.bin",37169,"324555348a4e0777073e516230073a2b2e45094df47ad65f1e484badab570849"]],37328,"application/octet-stream"],"pm-world-8.pck":[[["pm-world-8-eb073175fea37d6e.bin",30607,"eb073175fea37d6e183d0dda33e5aabd4469902e7f0bb4ae2f87ba5dac3344bc"]],31296,"application/octet-stream"],"pm-world-9.pck":[[["pm-world-9-5995324e6cec58ae.bin",37216,"5995324e6cec58ae6ab531f3ce4ce77b077772604c690bb2b3cc738941dc8a07"]],37856,"application/octet-stream"],"pm-world-10.pck":[[["pm-world-10-6c9f2206623d4923.bin",36323,"6c9f2206623d4923e71ea3d5f5aa5a35940a403722af793b13d2d44648dd90aa"]],36480,"application/octet-stream"],"pm-world-11.pck":[[["pm-world-11-12e25f3e7e6f038b.bin",32957,"12e25f3e7e6f038b37171c057c9588a8dad90065fadf5a1314465bc8b603acdf"]],33808,"application/octet-stream"]};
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
  if (new URL(file, location.href).pathname.split("/").pop() === "index.pck") return atlasShopPack();
  const spec = portalAssets[new URL(file, location.href).pathname.split("/").pop()];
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
  prefetch(0);
  prefetch(1);
  const packed = new ReadableStream({
    async pull(controller) {
      if (index >= parts.length) { controller.close(); return; }
      try {
        const i = index++;
        const {bytes, error} = await inflight.get(i);
        inflight.delete(i);
        if (error) throw error;
        if (!cancelled) {
          prefetch(i + 2);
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
      const bytes = await response.arrayBuffer();
      if (bytes.byteLength !== portalAssets[file][1]) throw new Error("Incomplete world pack");
      // MEMFS, never the IDBFS directory that contains saves.
      engine.copyToFS("/" + file, bytes);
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

// Supplement only the two scripts and pack directory; reuse all cached graphics.
const pcPackTail = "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";
const pcPackLength = 26009706;
async function atlasShopPack() {
  const compressed = Uint8Array.from(atob(pcPackTail), ch => ch.charCodeAt(0));
  const tail = new Uint8Array(await new Response(
    new Blob([compressed]).stream().pipeThrough(new DecompressionStream("gzip"))
  ).arrayBuffer());
  const source = (await atlasShopPackOriginal()).body.getReader();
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
