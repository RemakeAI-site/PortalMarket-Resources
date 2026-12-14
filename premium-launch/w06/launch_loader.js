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
