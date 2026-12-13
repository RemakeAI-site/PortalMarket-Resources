"use strict";
const portalAssets = {"index.wasm": [[["pm210-web2-wasm-1.bin", 7340032, "04aecf48154142f55cf036c700cdf517a253a6283b139b634d1deeedc40a32c9"], ["pm210-web2-wasm-2.bin", 2774259, "c445fae24793295f69bc9c130c5c35ef1df200e4ad766b77f3a22e423a72e6b6"]], 39514754, "application/wasm"], "index.pck": [[["index-f2a4a8d472b11b92.bin", 7340032, "f2a4a8d472b11b92cea0c6bb321ed10f3472e809e887748af84cdc56e9ad80dc"], ["index-2a853c613f2b1cab.bin", 7340032, "2a853c613f2b1caba832256fa182176e2131a242afb2997edd4d338cac8e90e2"], ["index-a3cd6a7310dc5cbb.bin", 2450832, "a3cd6a7310dc5cbb54cc806cb799c67f536c86d6ea0146071e17d01012be7e66"]], 24358956, "application/octet-stream"], "pm-world-shared.pck": [[["pm-world-shared-69f0895951182782.bin", 2050798, "69f0895951182782f49fd08ceb010ac2665bb1d6f2572c93021254e643a69e3f"]], 2453212, "application/octet-stream"], "pm-world-1.pck": [[["pm-world-1-b2ab740e37b145d8.bin", 7340032, "b2ab740e37b145d8debaf05d6ab04cce3f09c700d245a66d2e9ec45b7956dab7"], ["pm-world-1-72aeb9548c94f6f8.bin", 7340032, "72aeb9548c94f6f8e602941cfaf17ed8bcf43754c9a7f26bd5cf4399421a13d4"], ["pm-world-1-5fdecfb8a8bbd77a.bin", 87671, "5fdecfb8a8bbd77a1886afb79f8996d8a3d7716f302f76f05cf7b6ff4a4c49f1"]], 15272144, "application/octet-stream"], "pm-world-2.pck": [[["pm-world-2-8e125a11a16d06ea.bin", 27126, "8e125a11a16d06ead431deeedc6003d7945c80262292ae0593eba22346652810"]], 37668, "application/octet-stream"], "pm-world-3.pck": [[["pm-world-3-720de535a2702e62.bin", 47215, "720de535a2702e627ed67467abbb1f64bc9295339437e7cc943bfdaf872e4cd0"]], 49396, "application/octet-stream"]};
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
        let surplus = count.result - 18;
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
      if (![1,2,3].includes(world)) {
        queueMicrotask(() => callback(world, false));
        return;
      }
      const keys = world === 2 ? [world] : ["shared", world];
      Promise.all(keys.map(stage)).then(
        () => callback(world, true),
        error => { console.warn("Portal world load:", error.message); callback(world, false); }
      );
    }
  };
})();
