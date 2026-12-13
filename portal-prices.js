"use strict";
const portalAssets = {"index.wasm": [["pm210-web2-wasm-1.bin", "pm210-web2-wasm-2.bin"], 39514754, "application/wasm"], "index.pck": [["pm210-prices-pck-1.bin", "pm210-prices-pck-2.bin", "pm210-prices-pck-3.bin", "pm210-prices-pck-4.bin", "pm210-prices-pck-5.bin"], 43037892, "application/octet-stream"]};
async function portalAssetFetch(file) {
 const spec = portalAssets[new URL(file, location.href).pathname.split('/').pop()];
 if (!spec) return fetch(file);
 const [names, size, mime] = spec;
 let i = 0, reader;
 const packed = new ReadableStream({
   async pull(controller) {
     try {
       while (true) {
         if (!reader) {
           if (i === names.length) { controller.close(); return; }
           const response = await fetch(names[i++]);
           if (!response.ok || !response.body) throw new Error('Не удалось загрузить часть игры: ' + response.status);
           reader = response.body.getReader();
         }
         const result = await reader.read();
         if (!result.done) { controller.enqueue(result.value); return; }
         reader.releaseLock(); reader = undefined;
       }
     } catch (error) { controller.error(error); }
   },
   async cancel(reason) { if (reader) await reader.cancel(reason); }
 });
 return new Response(packed.pipeThrough(new DecompressionStream('gzip')), {
    headers: {'Content-Type': mime, 'Content-Length': String(size)}
 });
}
