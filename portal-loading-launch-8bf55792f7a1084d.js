"use strict";
const portalAssets = {"index.wasm":[[["pm210-web2-wasm-1.bin",7340032,"04aecf48154142f55cf036c700cdf517a253a6283b139b634d1deeedc40a32c9"],["pm210-web2-wasm-2.bin",2774259,"c445fae24793295f69bc9c130c5c35ef1df200e4ad766b77f3a22e423a72e6b6"]],39514754,"application/wasm"],"pm-world-shared.pck":[[["pm-world-shared-69f0895951182782.bin",2050798,"69f0895951182782f49fd08ceb010ac2665bb1d6f2572c93021254e643a69e3f"]],2453212,"application/octet-stream"],"pm-world-1.pck":[[["pm-world-1-b2ab740e37b145d8.bin",7340032,"b2ab740e37b145d8debaf05d6ab04cce3f09c700d245a66d2e9ec45b7956dab7"],["pm-world-1-72aeb9548c94f6f8.bin",7340032,"72aeb9548c94f6f8e602941cfaf17ed8bcf43754c9a7f26bd5cf4399421a13d4"],["pm-world-1-5fdecfb8a8bbd77a.bin",87671,"5fdecfb8a8bbd77a1886afb79f8996d8a3d7716f302f76f05cf7b6ff4a4c49f1"]],15272144,"application/octet-stream"],"pm-world-2.pck":[[["pm-world-2-8e125a11a16d06ea.bin",27126,"8e125a11a16d06ead431deeedc6003d7945c80262292ae0593eba22346652810"]],37668,"application/octet-stream"],"pm-world-3.pck":[[["pm-world-3-720de535a2702e62.bin",47215,"720de535a2702e627ed67467abbb1f64bc9295339437e7cc943bfdaf872e4cd0"]],49396,"application/octet-stream"],"pm-world-5.pck":[[["pm-world-5-9b96316322be5ad5.bin",29281,"9b96316322be5ad5b8a5913fdecab6f87b8c9deeaa1850167ce3df3ca4a91c12"]],30048,"application/octet-stream"],"pm-world-6.pck":[[["pm-world-6-b182358fb91a2f9e.bin",28403,"b182358fb91a2f9eea88de853cc54027fdca8f7dc16fdb14e8c29da44807a39f"]],29216,"application/octet-stream"],"pm-world-7.pck":[[["pm-world-7-324555348a4e0777.bin",37169,"324555348a4e0777073e516230073a2b2e45094df47ad65f1e484badab570849"]],37328,"application/octet-stream"],"pm-world-8.pck":[[["pm-world-8-6f132b878e4cc631.bin",61220,"6f132b878e4cc6313b3f42af2edfa45c5444ff128484feb335e84150d92f5baf"]],62464,"application/octet-stream"],"pm-world-9.pck":[[["pm-world-9-2665ed7b641b028c.bin",74311,"2665ed7b641b028c080a5be5e8d61eabc5b2a72c59c42fc8d5062dc6f6a18629"]],75520,"application/octet-stream"],"pm-world-10.pck":[[["pm-world-10-8ddc53cab687dc1c.bin",72453,"8ddc53cab687dc1cad8a9f3d65711b3ce70d5829627172edf73064ae014cae8a"]],72688,"application/octet-stream"],"pm-world-11.pck":[[["pm-world-11-0578a7a5536c221a.bin",65748,"0578a7a5536c221aede185ad7c57a1c0bff259d3165e141b45430d5cdf2b0c07"]],67376,"application/octet-stream"],"world-1-forest":[[["pm-world-1-forest-f525dc8e0dc07d5b.bin",6078367,"f525dc8e0dc07d5b439852b8ab1c05eaa58bd7ed6ced15011a72765e7acfadf0"]],6181968,"application/octet-stream"],"both-app":[[["pm-both-app-16631e8ae63797ac.bin",674573,"16631e8ae63797ac3f2f831cb7c308dd93f6d23150f1829c7f8401e887396641"]],1252656,"application/octet-stream"],"common":[[["pm-common-6857982f68d9e6b1.bin",2406800,"6857982f68d9e6b1ed40788a99ebefd76b093a4e1a4a7846cdbff1bdd89bcdd6"]],2589264,"application/octet-stream"],"s3tc":[[["pm-s3tc-75a8c076ae530ecf.bin",4981094,"75a8c076ae530ecff6c27471188b52da97902addb2dcdb01a71d0c841749af8b"]],8215088,"application/octet-stream"],"etc2":[[["pm-etc2-515a631388bf8a47.bin",4532396,"515a631388bf8a4789656ab2785a497388ef9501eb79efae8a7f92681aeb2f0f"]],8215088,"application/octet-stream"],"both-index":[[["pm-both-index-b9bf02085391a243.bin",14905,"b9bf02085391a243ccbf74965264ae2e356fe28f9ca1ff28bc5c4f932fa17b80"]],33216,"application/octet-stream"],"s3tc-app":[[["pm-s3tc-app-7e41bfbe830227a1.bin",674444,"7e41bfbe830227a1e2a7cfa9c5107f308037d88dd30910a2cde63fb4932758ee"]],1250720,"application/octet-stream"],"s3tc-index":[[["pm-s3tc-index-60ffa911129d9ce9.bin",14380,"60ffa911129d9ce99f6d0ef5bf947a7f32fa22b2aa8dd9f3082ca3e5076c5118"]],31024,"application/octet-stream"],"etc2-app":[[["pm-etc2-app-cea0b621e4b741bf.bin",674444,"cea0b621e4b741bfe43ce16a02832ec7b36c3c2d1f54c16750f63ed2af1bbc76"]],1250720,"application/octet-stream"],"etc2-index":[[["pm-etc2-index-d87c25faaf002de5.bin",14384,"d87c25faaf002de5f4cacfad3e919fc48e4b2c135b6afb5a42239220eaa180d0"]],31024,"application/octet-stream"]};
const portalPacks = {"both":{"files":["both-app","common","s3tc","etc2","both-index"],"size":20305312},"s3tc":{"files":["s3tc-app","common","s3tc","s3tc-index"],"size":12086096},"etc2":{"files":["etc2-app","common","etc2","etc2-index"],"size":12086096}};
const portalForest = {"file":"world-1-forest","directory":21449072};
// The generated manifest above is immutable. A version on the page URL must not
// bust unchanged chunks. Nothing here opens or evicts the player's /userfs DB.
const portalLoading = window.portalLoading = (() => {
  const baseURL = new URL(".", document.currentScript.src);
  const transfers = new Map();
  const startup = new Map();
  const observers = new Set();
  const activeDownloads = new Set();
  let selected = portalPacks.both;
  let errorText = null;
  let scheduled = 0;
  let started = false;

  function selectGraphics(gl) {
    if (started || !portalPacks.s3tc || !portalPacks.etc2) return;
    try {
      // The desktop normal maps require RGTC in addition to S3TC. If a probe
      // is inconclusive, retain both original Godot remaps and let it decide.
      if (gl.getExtension("WEBGL_compressed_texture_s3tc") &&
          gl.getExtension("EXT_texture_compression_rgtc")) {
        selected = portalPacks.s3tc;
      } else if (gl.getExtension("WEBGL_compressed_texture_etc")) {
        selected = portalPacks.etc2;
      }
    } catch (_) { selected = portalPacks.both; }
  }

  function begin() {
    if (started) return;
    started = true;
    for (const file of ["index.wasm", ...selected.files]) {
      for (const [,size,hash] of portalAssets[file][0]) {
        startup.set(hash, {size, loaded:0, verified:false, cache:false, retrying:false});
      }
    }
  }
  function snapshot() {
    const report = {loaded:0, total:0, verified:0, fromCache:0, retrying:0};
    for (const part of startup.values()) {
      report.total += part.size;
      report.loaded += part.loaded;
      if (part.verified) report.verified += part.size;
      if (part.cache) report.fromCache += part.size;
      if (part.retrying) report.retrying++;
    }
    return report;
  }
  function changed() {
    if (!observers.size || scheduled) return;
    scheduled = requestAnimationFrame(() => {
      scheduled = 0;
      const report = snapshot();
      for (const fn of observers) fn(report);
    });
  }
  function watch(fn) {
    begin();
    observers.add(fn);
    fn(snapshot());
    return () => observers.delete(fn);
  }

  // Bounded waits are important on mobile Safari, including blocked/private
  // storage. Never wait for cache writes before letting WebAssembly run.
  let cache;
  function openCache() {
    // Arm the fallback only at first use, after WebGL probing. Otherwise a
    // blocked main thread could discard a healthy cache before its first read.
    if (!cache) cache = new Promise(resolve => {
      let request;
      try { request = indexedDB.open("portal-market-asset-cache", 1); }
      catch (_) { resolve(null); return; }
      let finished = false;
      function end(db) {
        if (finished) { if (db) db.close(); return; }
        finished = true;
        clearTimeout(timer);
        resolve(db);
      }
      const timer = setTimeout(() => end(null), 1800);
      request.onupgradeneeded = () => {
        request.result.createObjectStore("chunks").createIndex("stored", "stored");
      };
      request.onsuccess = () => {
        const db = request.result;
        db.onversionchange = () => db.close();
        end(db);
      };
      request.onerror = request.onblocked = () => end(null);
    });
    return cache;
  }
  function read(db, key) {
    return new Promise(resolve => {
      const timer = setTimeout(() => resolve(null), 2800);
      function end(bytes) { clearTimeout(timer); resolve(bytes); }
      try {
        const get = db.transaction("chunks").objectStore("chunks").get(key);
        get.onsuccess = () => end(get.result?.bytes);
        get.onerror = () => end(null);
      } catch (_) { end(null); }
    });
  }
  function write(db, key, bytes) {
    try {
      const tx = db.transaction("chunks", "readwrite");
      tx.onerror = event => event.preventDefault();
      const store = tx.objectStore("chunks");
      const put = store.put({bytes, stored:Date.now()}, key);
      put.onsuccess = () => {
        const count = store.count();
        count.onsuccess = () => {
          let excess = count.result - 30;
          if (excess <= 0) return;
          const previous = store.index("stored").openKeyCursor();
          previous.onsuccess = () => {
            const item = previous.result;
            if (!item || excess <= 0) return;
            if (!startup.has(item.primaryKey) && item.primaryKey !== key) {
              store.delete(item.primaryKey);
              excess--;
            }
            item.continue();
          };
        };
      };
    } catch (_) { /* Optional, including when storage is disabled. */ }
  }

  async function valid(bytes, size, hash) {
    if (!(bytes instanceof ArrayBuffer) || bytes.byteLength !== size) return false;
    const sum = await crypto.subtle.digest("SHA-256", bytes);
    return Array.from(new Uint8Array(sum), n => n.toString(16).padStart(2, "0")).join("") === hash;
  }
  function badData(name) {
    const error = new Error("Invalid game file: " + name);
    error.corrupt = true;
    return error;
  }
  async function download([name,size,hash], item, attempt) {
    const stop = new AbortController();
    if (item) activeDownloads.add(stop);
    // Only interrupt a stalled reader. A big transfer on a slow connection can
    // legitimately last much longer than 18 seconds when data is still flowing.
    let last = performance.now();
    const watchdog = setInterval(() => {
      if (performance.now() - last >= 18000) stop.abort();
    }, 2000);
    const deadline = setTimeout(() => stop.abort(), 150000);
    try {
      const response = await fetch(new URL(name, baseURL), {
        signal:stop.signal, cache:attempt ? "reload" : "default"
      });
      if (!response.ok || !response.body) {
        if (response.body) void response.body.cancel().catch(() => {});
        throw new Error("HTTP " + response.status + " for " + name);
      }
      const bytes = new Uint8Array(size);
      const reader = response.body.getReader();
      let offset = 0;
      try {
        for (;;) {
          const {value,done} = await reader.read();
          if (done) break;
          last = performance.now();
          if (offset + value.byteLength > size) throw badData(name);
          bytes.set(value, offset);
          offset += value.byteLength;
          if (item && offset > item.loaded) {
            // Account at most once for bytes that arrive again on a retry.
            item.loaded = Math.min(offset, size - 1);
            changed();
          }
        }
      } catch (error) {
        void reader.cancel().catch(() => {});
        throw error;
      } finally { reader.releaseLock(); }
      if (offset !== size || !await valid(bytes.buffer, size, hash)) throw badData(name);
      return bytes.buffer;
    } finally {
      clearInterval(watchdog);
      clearTimeout(deadline);
      if (item) activeDownloads.delete(stop);
    }
  }
  function fail(error) {
    if (errorText) return;
    errorText = navigator.onLine === false ? "Нет подключения к сети. Проверь интернет и повтори загрузку."
      : error.corrupt ? "Файл игры загрузился с ошибкой. Попробуй загрузить его ещё раз."
      : error.name === "AbortError" ? "Сервер долго не отвечает. Проверь соединение и повтори загрузку."
      : "Не удалось получить файлы игры. Проверь соединение и попробуй снова.";
    for (const request of activeDownloads) request.abort();
  }
  async function getPart(part) {
    const [,size,key] = part;
    const item = startup.get(key);
    const db = await openCache();
    const local = db && await read(db, key);
    let bytes = null;
    if (local && await valid(local, size, key)) {
      bytes = local;
      if (item) item.cache = true;
    } else {
      for (let attempt = 0; attempt < 2; attempt++) {
        if (item && errorText) throw new Error(errorText);
        try {
          bytes = await download(part, item, attempt);
          break;
        } catch (error) {
          if (attempt || (item && errorText) || navigator.onLine === false) {
            if (item) fail(error);
            throw error;
          }
          if (item) { item.retrying = true; changed(); }
          await new Promise(resolve => setTimeout(resolve, 450));
        }
      }
      if (db) write(db, key, bytes);
    }
    if (item) {
      item.loaded = size;
      item.verified = true;
      item.retrying = false;
      changed();
    }
    return bytes;
  }
  function partRequest(part) {
    const key = part[2];
    if (!transfers.has(key)) {
      transfers.set(key, getPart(part).finally(() => transfers.delete(key)));
    }
    return transfers.get(key);
  }

  function unpack(name) {
    const [parts,size,mime] = portalAssets[name];
    // Start independent transfers now, but feed each gzip stream in order.
    // The rejection handler is attached even for a not-yet-consumed chunk.
    const queued = parts.map(p => partRequest(p).then(bytes => ({bytes}), error => ({error})));
    const compressed = new ReadableStream({
      async pull(controller) {
        if (!queued.length) { controller.close(); return; }
        const {bytes,error} = await queued.shift();
        if (error) controller.error(error);
        else controller.enqueue(new Uint8Array(bytes));
      },
      cancel() { queued.length = 0; }
    });
    return new Response(compressed.pipeThrough(new DecompressionStream("gzip")), {
      headers:{"Content-Type":mime,"Content-Length":String(size)}
    });
  }
  async function fill(name, target, offset) {
    const end = offset + portalAssets[name][1];
    const reader = unpack(name).body.getReader();
    try {
      for (;;) {
        const {done, value} = await reader.read();
        if (done) break;
        if (offset + value.byteLength > end) throw badData(name);
        target.set(value, offset);
        offset += value.byteLength;
      }
      if (offset !== end) throw badData(name);
    } catch (error) {
      void reader.cancel().catch(() => {});
      throw error;
    } finally { reader.releaseLock(); }
  }
  async function assemble(files, size) {
    const buffer = new Uint8Array(size);
    let offset = 0;
    const jobs = files.map(file => {
      const start = offset;
      offset += portalAssets[file][1];
      return fill(file, buffer, start);
    });
    await Promise.all(jobs);
    if (offset !== size) throw badData("PCK");
    return buffer.buffer;
  }
  async function loadPack() {
    begin();
    try {
      const pack = await assemble(selected.files, selected.size);
      performance.mark("pm:pack-ready");
      return pack;
    } catch (error) { fail(error); throw error; }
  }
  function assetFetch(file) {
    const name = new URL(file, location.href).pathname.split("/").pop();
    if (name === "index.wasm") begin();
    if (name === "index.pck") return loadPack().then(bytes => new Response(bytes));
    if (Object.hasOwn(portalAssets, name)) return Promise.resolve(unpack(name));
    return fetch(file);
  }

  const staged = new Map();
  function stage(key) {
    if (staged.has(key)) return staged.get(key);
    const file = "pm-world-" + key + ".pck";
    const files = key === 1 ? [file, portalForest.file] : [file];
    const size = files.reduce((total,x) => total + portalAssets[x][1], 0);
    const job = assemble(files, size).then(buffer => {
      if (key === 1) new DataView(buffer).setUint32(32, portalForest.directory, true);
      // A single write to MEMFS, never /userfs. Keep only the resolved flag.
      engine.copyToFS("/" + file, buffer);
    }).catch(error => {
      staged.delete(key);
      throw error;
    });
    staged.set(key, job);
    return job;
  }
  window.portalWorlds = {
    request(world, callback) {
      if (![1,2,3,5,6,7,8,9,10,11].includes(world)) {
        queueMicrotask(() => callback(world, false));
        return;
      }
      const keys = world === 1 || world === 3 ? ["shared",world] : [world];
      Promise.all(keys.map(stage)).then(
        () => callback(world, true),
        error => { console.warn("Portal world load:", error.message); callback(world, false); }
      );
    }
  };
  return {
    selectGraphics, watch, loadPack, assetFetch,
    get packSize() { return selected.size; },
    get error() { return errorText; }
  };
})();
function portalAssetFetch(file) { return portalLoading.assetFetch(file); }
