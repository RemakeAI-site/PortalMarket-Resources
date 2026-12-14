"use strict";
const portalAssets = {"index.wasm":[[["pm210-web2-wasm-1.bin",7340032,"04aecf48154142f55cf036c700cdf517a253a6283b139b634d1deeedc40a32c9"],["pm210-web2-wasm-2.bin",2774259,"c445fae24793295f69bc9c130c5c35ef1df200e4ad766b77f3a22e423a72e6b6"]],39514754,"application/wasm"],"pm-world-shared.pck":[[["pm-world-shared-69f0895951182782.bin",2050798,"69f0895951182782f49fd08ceb010ac2665bb1d6f2572c93021254e643a69e3f"]],2453212,"application/octet-stream"],"pm-world-1.pck":[[["pm-world-1-b2ab740e37b145d8.bin",7340032,"b2ab740e37b145d8debaf05d6ab04cce3f09c700d245a66d2e9ec45b7956dab7"],["pm-world-1-72aeb9548c94f6f8.bin",7340032,"72aeb9548c94f6f8e602941cfaf17ed8bcf43754c9a7f26bd5cf4399421a13d4"],["pm-world-1-5fdecfb8a8bbd77a.bin",87671,"5fdecfb8a8bbd77a1886afb79f8996d8a3d7716f302f76f05cf7b6ff4a4c49f1"]],15272144,"application/octet-stream"],"pm-world-2.pck":[[["pm-world-2-8e125a11a16d06ea.bin",27126,"8e125a11a16d06ead431deeedc6003d7945c80262292ae0593eba22346652810"]],37668,"application/octet-stream"],"pm-world-3.pck":[[["pm-world-3-720de535a2702e62.bin",47215,"720de535a2702e627ed67467abbb1f64bc9295339437e7cc943bfdaf872e4cd0"]],49396,"application/octet-stream"],"index-base.pck":[[["index-f2a4a8d472b11b92.bin",7340032,"f2a4a8d472b11b92cea0c6bb321ed10f3472e809e887748af84cdc56e9ad80dc"],["index-2a853c613f2b1cab.bin",7340032,"2a853c613f2b1caba832256fa182176e2131a242afb2997edd4d338cac8e90e2"],["index-a3cd6a7310dc5cbb.bin",2450832,"a3cd6a7310dc5cbb54cc806cb799c67f536c86d6ea0146071e17d01012be7e66"]],24358956,"application/octet-stream"],"index-update.bin":[[["index-atlas-update-6831069a0d3e3600.bin",276978,"6831069a0d3e36004f69cad76ddaaf6a67ced8cd6b9825a9fe8c1d65a4b8768e"]],351484,"application/octet-stream"],"pm-world-5.pck":[[["pm-world-5-9b96316322be5ad5.bin",29281,"9b96316322be5ad5b8a5913fdecab6f87b8c9deeaa1850167ce3df3ca4a91c12"]],30048,"application/octet-stream"],"pm-world-6.pck":[[["pm-world-6-b182358fb91a2f9e.bin",28403,"b182358fb91a2f9eea88de853cc54027fdca8f7dc16fdb14e8c29da44807a39f"]],29216,"application/octet-stream"],"pm-world-7.pck":[[["pm-world-7-324555348a4e0777.bin",37169,"324555348a4e0777073e516230073a2b2e45094df47ad65f1e484badab570849"]],37328,"application/octet-stream"],"pm-world-8.pck":[[["pm-world-8-eb073175fea37d6e.bin",30607,"eb073175fea37d6e183d0dda33e5aabd4469902e7f0bb4ae2f87ba5dac3344bc"]],31296,"application/octet-stream"],"pm-world-9.pck":[[["pm-world-9-5995324e6cec58ae.bin",37216,"5995324e6cec58ae6ab531f3ce4ce77b077772604c690bb2b3cc738941dc8a07"]],37856,"application/octet-stream"],"pm-world-10.pck":[[["pm-world-10-6c9f2206623d4923.bin",36323,"6c9f2206623d4923e71ea3d5f5aa5a35940a403722af793b13d2d44648dd90aa"]],36480,"application/octet-stream"],"pm-world-11.pck":[[["pm-world-11-12e25f3e7e6f038b.bin",32957,"12e25f3e7e6f038b37171c057c9588a8dad90065fadf5a1314465bc8b603acdf"]],33808,"application/octet-stream"]};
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
    if (cache) await writeChunk(cache, digest, bytes);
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
  const packed = new ReadableStream({
    async pull(controller) {
      if (index >= parts.length) { controller.close(); return; }
      try {
        const bytes = await portalChunk(parts[index++]);
        if (!cancelled) controller.enqueue(new Uint8Array(bytes));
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

const atlasLength = 24487692;
const atlasSegments = [[1,0,112],[0,112,3281],[1,112,15],[0,3408,3249],[1,127,15],[0,6672,3258],[1,142,6],[0,9936,3249],[1,148,15],[0,13200,3586],[1,163,14],[0,16800,3263],[1,177,1],[0,20064,3419],[1,178,5],[0,23488,3304],[1,183,8],[0,26800,685],[1,191,3],[0,27488,3034],[1,194,6],[0,30528,3393],[1,200,15],[0,33936,8],[1,215,8],[0,33952,2470456],[1,223,8],[0,2504416,3331308],[1,231,4],[0,5835728,264019],[1,235,13],[0,6099760,349596],[1,248,4],[0,6449360,349596],[1,252,4],[0,6798960,87452],[1,256,4],[0,6886416,87452],[1,260,4],[0,6973872,809420],[1,264,4],[0,7783296,699116],[1,268,4],[0,8482416,699116],[1,272,4],[0,9181536,699116],[1,276,4],[0,9880656,174828],[1,280,4],[0,10055488,174828],[1,284,4],[0,10230320,699116],[1,288,4],[0,10929440,699116],[1,292,4],[0,11628560,699116],[1,296,4],[0,12327680,699116],[1,300,4],[0,13026800,349604],[1,304,12],[0,13376416,349604],[1,316,12],[0,13726032,174828],[1,328,4],[0,13900864,174828],[1,332,4],[0,14075696,699116],[1,336,4],[0,14774816,699116],[1,340,4],[0,15473936,174828],[1,344,4],[0,15648768,174828],[1,348,4],[0,15823600,699116],[1,352,4],[0,16522720,699116],[1,356,4],[0,17221840,1398180],[1,360,12],[0,18620032,1398180],[1,372,12],[0,20018224,174828],[1,384,4],[0,20193056,174828],[1,388,4],[0,20367888,349596],[1,392,4],[0,20717488,349596],[1,396,4],[0,21067088,87452],[1,400,4],[0,21154544,87452],[1,404,4],[0,21242000,30990],[1,408,2],[0,21272992,31364],[1,410,12],[0,21304368,39564],[1,422,4],[0,21343936,34761],[1,426,7],[0,21378704,11258],[1,433,6],[0,21389968,2978],[1,439,14],[0,21392960,10210],[1,453,14],[0,21403184,107417],[1,467,7],[0,21510608,100235],[1,474,5],[0,21610848,100866],[1,479,14],[0,21711728,50367],[1,493,1],[0,21762096,51988],[1,494,12],[0,21814096,48339],[1,506,13],[0,21862448,47498],[1,519,6],[0,21909952,52068],[1,525,12],[0,21962032,47620],[1,537,12],[0,22009664,47987],[1,549,13],[0,22057664,52634],[1,562,6],[0,22110304,51785],[1,568,7],[0,22162096,53644],[1,575,4],[0,22215744,49834],[1,579,6],[0,22265584,11038],[1,585,2],[0,22276624,3066],[1,587,6],[0,22279696,17110],[1,593,10],[0,22296816,3090],[1,603,14],[0,22299920,13550],[1,617,2],[0,22313472,7001],[1,619,7],[0,22320480,3695],[1,626,1],[0,22324176,34582],[1,627,10],[0,22358768,2787],[1,637,13],[0,22361568,1828],[1,650,12],[0,22363408,5804],[1,662,4],[0,22369216,142],[1,666,2],[0,22369360,17416],[1,668,8],[0,22386784,4676],[1,676,12],[0,22391472,6372],[1,688,12],[0,22397856,2959],[1,700,1],[0,22400816,699116],[1,701,4],[0,23099936,699116],[1,705,4],[0,23799056,4010],[1,709,6],[0,23803072,5887],[1,715,1],[0,23808960,11633],[1,716,15],[0,23820608,7661],[1,731,3],[0,23828272,2706],[1,734,9870],[0,23839888,97],[1,10604,15],[0,23840000,708],[1,10619,12],[0,23840720,197],[1,10631,11],[0,23840928,172],[1,10642,4],[0,23841104,171],[1,10646,5],[0,23841280,172],[1,10651,4],[0,23841456,172],[1,10655,4],[0,23841632,180],[1,10659,12],[0,23841824,104],[1,10671,8],[0,23841936,105],[1,10679,7],[0,23842048,193],[1,10686,15],[0,23842256,711],[1,10701,9],[0,23842976,203],[1,10710,5],[0,23843184,211],[1,10715,13],[0,23843408,175],[1,10728,1],[0,23843584,1060],[1,10729,12],[0,23844656,200],[1,10741,8],[0,23844864,614],[1,10749,10],[0,23845488,179],[1,10759,13],[0,23845680,534],[1,10772,10],[0,23846224,179],[1,10782,13],[0,23846416,173],[1,10795,3],[0,23846592,172],[1,10798,4],[0,23846768,901],[1,10802,11],[0,23847680,355],[1,10813,13],[0,23848048,180],[1,10826,12],[0,23848240,179],[1,10838,13],[0,23848432,180],[1,10851,12],[0,23848624,180],[1,10863,12],[0,23848816,179],[1,10875,13],[0,23849008,178],[1,10888,14],[0,23849200,178],[1,10902,14],[0,23849392,178],[1,10916,14],[0,23849584,354],[1,10930,14],[0,23849952,178],[1,10944,14],[0,23850144,178],[1,10958,14],[0,23850336,177],[1,10972,15],[0,23850528,354],[1,10987,14],[0,23850896,104],[1,11001,8],[0,23851008,104],[1,11009,8],[0,23851120,708],[1,11017,12],[0,23851840,197],[1,11029,11],[0,23852048,698],[1,11040,6],[0,23852752,196],[1,11046,12],[0,23852960,175],[1,11058,1],[0,23853136,168],[1,11059,8],[0,23853312,172],[1,11067,4],[0,23853488,179],[1,11071,13],[0,23853680,178],[1,11084,14],[0,23853872,173],[1,11098,3],[0,23854048,166],[1,11101,10],[0,23854224,706],[1,11111,14],[0,23854944,197],[1,11125,11],[0,23855152,168],[1,11136,8],[0,23855328,358],[1,11144,10],[0,23855696,2362],[1,11154,49894],[0,23889504,1667],[1,61048,13],[0,23891184,2066],[1,61061,5806],[0,23893920,529],[1,66867,15],[0,23894464,100300],[1,66882,4],[0,23994768,1149],[1,66886,3],[0,23995920,104],[1,66889,8],[0,23996032,109],[1,66897,3],[0,23996144,109],[1,66900,3],[0,23996256,103],[1,66903,9],[0,23996368,370],[1,66912,14],[0,23996752,376],[1,66926,8],[0,23997136,378],[1,66934,6],[0,23997520,382],[1,66940,2],[0,23997904,389],[1,66942,11],[0,23998304,388],[1,66953,12],[0,23998704,390],[1,66965,10],[0,23999104,369],[1,66975,15],[0,23999488,378],[1,66990,6],[0,23999872,377],[1,66996,7],[0,24000256,743],[1,67003,9],[0,24001008,375],[1,67012,9],[0,24001392,758],[1,67021,10],[0,24002160,382],[1,67031,2],[0,24002544,109],[1,67033,3],[0,24002656,105],[1,67036,791],[0,24003552,38],[1,67827,9338],[0,24012736,40],[1,77165,2744],[0,24015392,1015],[1,79909,9],[0,24016416,53],[1,79918,11],[0,24016480,8504],[1,79929,11512],[0,24024992,49],[1,91441,7759],[0,24032736,11044],[1,99200,11484],[0,24043792,49],[1,110684,15],[0,24043856,2813],[1,110699,3],[0,24046672,50],[1,110702,14414],[0,24050528,49],[1,125116,15],[0,24050592,9401],[1,125131,5207],[0,24060000,41],[1,130338,7],[0,24060048,3214],[1,130345,2],[0,24063264,44],[1,130347,4],[0,24063312,1914],[1,130351,2886],[0,24065232,45],[1,133237,55283],[0,24080672,50],[1,188520,14],[0,24080736,1852],[1,188534,4],[0,24082592,45],[1,188538,3],[0,24082640,3365],[1,188541,11],[0,24086016,45],[1,188552,3],[0,24086064,10099],[1,188555,13],[0,24096176,47],[1,188568,1],[0,24096224,3145],[1,188569,7],[0,24099376,2668],[1,188576,4],[0,24102048,44],[1,188580,4],[0,24102096,1118],[1,188584,2],[0,24103216,43],[1,188586,5],[0,24103264,4826],[1,188591,6],[0,24108096,3109],[1,188597,8587],[0,24111216,49],[1,197184,15],[0,24111280,4189],[1,197199,3],[0,24115472,8342],[1,197202,10],[0,24123824,49],[1,197212,15],[0,24123888,5384],[1,197227,1176],[0,24129280,39],[1,198403,28761],[0,24152176,44],[1,227164,4],[0,24152224,1656],[1,227168,8],[0,24153888,45],[1,227176,3],[0,24153936,3846],[1,227179,10],[0,24157792,957],[1,227189,3],[0,24158752,52],[1,227192,12],[0,24158816,13851],[1,227204,5],[0,24172672,45],[1,227209,3],[0,24172720,7405],[1,227212,3],[0,24180128,52],[1,227215,12],[0,24180192,6743],[1,227227,9],[0,24186944,45],[1,227236,3],[0,24186992,4100],[1,227239,12],[0,24191104,47],[1,227251,1],[0,24191152,5643],[1,227252,5],[0,24196800,39],[1,227257,1849],[0,24198608,39],[1,229106,23273],[0,24220832,45],[1,252379,3],[0,24220880,3690],[1,252382,6],[0,24224576,40],[1,252388,21288],[0,24244304,45],[1,273676,3],[0,24244352,7193],[1,273679,7],[0,24251552,40],[1,273686,8],[0,24251600,13561],[1,273694,7],[0,24265168,37],[1,273701,51403],[0,24314368,44],[1,325104,4],[0,24314416,1492],[1,325108,12],[0,24315920,49],[1,325120,15],[0,24315984,14697],[1,325135,7],[0,24330688,52],[1,325142,12],[0,24330752,3474],[1,325154,26330]];
async function atlasShopPack() {
  const updateResponse = await portalAssetFetch('index-update.bin');
  const update = new Uint8Array(await updateResponse.arrayBuffer());
  if (update.length !== portalAssets['index-update.bin'][1]) throw new Error('Incomplete atlas update');
  const oldResponse = await portalAssetFetch('index-base.pck');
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
            controller.enqueue(update.subarray(start, start + size));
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
