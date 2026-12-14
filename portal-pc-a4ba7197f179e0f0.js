"use strict";
window.portalPC = (() => {
  const fine = matchMedia("(pointer:fine)").matches;
  const canvas = document.getElementById("canvas");
  const hint = document.getElementById("portal-mouse");
  const quality = new URLSearchParams(location.search).get("quality");
  const budgets = [1280*720, 960*540, 768*432];
  let tier = quality === "fast" ? 1 : 0;
  let wanted = false, software = null;
  let requestedAt = -Infinity;
  let timer = 0;
  let frame = 0, last = 0, windowStart = 0, frameCount = 0, slowWindows = 0;
  const supported = () => canvas.requestPointerLock && !matchMedia("(pointer:coarse)").matches;
  function showHint() {
    hint.hidden = !(wanted && supported() && document.hasFocus() &&
      document.pointerLockElement !== canvas && !document.getElementById("status"));
  }
  function acquire(manual = false) {
    if (!wanted || !supported() || document.pointerLockElement === canvas) return;
    if (!manual && performance.now() - requestedAt < 100) return;
    requestedAt = performance.now();
    clearTimeout(timer);
    try {
      const result = canvas.requestPointerLock();
      result?.catch(showHint);
      timer = setTimeout(showHint, 220);
    } catch (_) {showHint();}
  }
  function unlock() {
    wanted = false;
    clearTimeout(timer);
    hint.hidden = true;
    if (document.pointerLockElement === canvas) document.exitPointerLock();
  }
  function retry(ev) {
    if (!wanted || document.pointerLockElement === canvas || !ev.isTrusted || !supported()) return;
    if (ev.type === "pointerdown" && (ev.button !== 0 || ev.pointerType !== "mouse")) return;
    ev.preventDefault();
    ev.stopImmediatePropagation();
    canvas.focus({preventScroll:true});
    acquire(true);
  }
  // The game requests lock on resume. Escape itself doesn't always count as a
  // fresh activation; the next deliberate click completes that request.
  canvas.addEventListener("pointerdown", retry, true);
  hint.addEventListener("click", retry);
  document.addEventListener("pointerlockchange", showHint);
  document.addEventListener("pointerlockerror", showHint);
  window.addEventListener("blur", () => {hint.hidden = true;});
  window.addEventListener("focus", showHint);
  function timeFrame(now) {
    frame = requestAnimationFrame(timeFrame);
    if (document.hidden || document.getElementById("status") || !document.hasFocus()) {
      last = windowStart = frameCount = slowWindows = 0;
      return;
    }
    if (!last) {
      last = windowStart = now; frameCount = 0; return;
    }
    last = now;
    frameCount++;
    if (now - windowStart < 2200) return;
    const fps = frameCount * 1000 / (now - windowStart);
    windowStart = now;
    frameCount = 0;
    slowWindows = fps < (tier === 0 ? 37 : 26) ? slowWindows + 1 : 0;
    if (slowWindows >= 2 && tier < budgets.length - 1) {
      tier++;
      slowWindows = 0;
    }
    if (tier === budgets.length - 1) cancelAnimationFrame(frame);
  }
  if (fine && quality !== "native") frame = requestAnimationFrame(timeFrame);
  return {
    lock() { wanted = true; acquire(); },
    unlock,
    lowDetail() {
      if (!fine || quality === "native") return false;
      if (quality === "fast") return true;
      if (software === null) {
        try {
          const gl = canvas.getContext("webgl2");
          if (gl) {
            const info = gl.getExtension("WEBGL_debug_renderer_info");
            software = !!info && /swiftshader|llvmpipe|software renderer|basic render/i.test(
              gl.getParameter(info.UNMASKED_RENDERER_WEBGL));
          }
        } catch (_) {software = false;}
      }
      return software === true || tier >= 1;
    },
    ratio(base) {
      if (!fine || quality === "native") return base;
      return Math.min(base, Math.sqrt(budgets[tier] / (Math.max(1, innerWidth)*Math.max(1, innerHeight))));
    }
  };
})();
