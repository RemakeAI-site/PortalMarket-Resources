const GODOT_CONFIG = {
  args: new URLSearchParams(location.search).get("mode")==="survey" ? ["--","--portal-survey"] : [],
  canvasResizePolicy: 2, emscriptenPoolSize: 8, executable: "index", experimentalVK: false,
  fileSizes: {"index.pck":27124528,"index.wasm":39514754},
  focusCanvas: true, gdextensionLibs: [], godotPoolSize: 4
};
const GODOT_THREADS_ENABLED = false;
let engine;
(function () {
  const overlay = document.getElementById("status");
  const progress = document.getElementById("status-progress");
  const notice = document.getElementById("status-notice");
  const label = document.getElementById("status-label");
  const percent = document.getElementById("status-percent");
  const retry = document.getElementById("status-retry");
  const motion = matchMedia("(prefers-reduced-motion: reduce)");
  retry.addEventListener("click", () => location.reload());
  let phase = "loading", unsubscribe, bootTimer, progressFrame, latest;
  const setLabel = (t) => { if (label.textContent !== t) label.textContent = t; };
  function fail(message, error) {
    if (phase !== "loading") return;
    phase = "failed";
    clearTimeout(bootTimer);
    unsubscribe?.();
    cancelAnimationFrame(progressFrame || 0);
    if (error) console.error(error);
    overlay.dataset.mode = "notice";
    progress.hidden = true;
    notice.hidden = false;
    retry.hidden = false;
    percent.textContent = "";
    setLabel("Портал не открылся");
    notice.textContent = message;
    retry.focus();
  }
  function finish() {
    if (phase !== "loading") return;
    phase = "menu";
    clearTimeout(bootTimer);
    unsubscribe?.();
    cancelAnimationFrame(progressFrame || 0);
    performance.mark("pm-menu-rendered");
    document.documentElement.dataset.portalStage = "menu";
    if (motion.matches) overlay.remove();
    else {
      overlay.setAttribute("aria-hidden", "true");
      overlay.classList.add("pm-open");
      setTimeout(() => overlay.remove(), 220);
    }
  }
  function drawProgress() {
    progressFrame = 0;
    if (phase !== "loading" || !latest) return;
    const {loaded, total, verified, retrying} = latest;
    if (total > 0 && verified >= total) {
      progress.removeAttribute("value");
      percent.textContent = "";
      setLabel("Открываем меню…");
      return;
    }
    const measurable = Number.isFinite(total) && total > 0 && loaded > 0;
    if (measurable) {
      const shown = Math.min(99, Math.floor(100 * loaded / total));
      progress.max = 100;
      progress.value = shown;
      percent.textContent = shown + "%";
    } else {
      progress.removeAttribute("value");
      percent.textContent = "";
    }
    setLabel(retrying > 0 ? "Повторяем загрузку файла…" : "Загружаем файлы игры…");
  }
  window.addEventListener("pm:menu-ready", () => {
    if (phase === "menu") document.documentElement.dataset.portalStage = "menu";
    else finish();
  });
  window.addEventListener("pm:play-ready", () => {
    performance.mark("pm-play-rendered");
    document.documentElement.dataset.portalStage = "playing";
  });
  document.documentElement.dataset.portalStage = "loading";
  function paintOnce() {
    // Don't wait for frames in background tabs. This is a render opportunity,
    // not an intro timer; slow or throttled rAF never prevents initialization.
    if (document.hidden || typeof requestAnimationFrame !== "function") return Promise.resolve();
    return new Promise((resolve) => {
      let raf1, raf2;
      const timer = setTimeout(done, 120);
      function done() {
        clearTimeout(timer);
        cancelAnimationFrame(raf1);
        cancelAnimationFrame(raf2);
        resolve();
      }
      raf1 = requestAnimationFrame(() => { raf2 = requestAnimationFrame(done); });
    });
  }
  function boot() {
    try {
      if (typeof Engine !== "function" || !window.portalLoading) {
        fail("Не удалось получить файлы запуска. Проверь соединение и попробуй ещё раз.");
        return;
      }
      if (Engine.getMissingFeatures({threads: GODOT_THREADS_ENABLED}).length) {
        fail("Для игры нужен WebGL 2. Проверь аппаратное ускорение или открой игру в актуальном Safari или Chrome.");
        return;
      }
      if (typeof DecompressionStream !== "function") {
        fail("Браузер не умеет распаковывать файлы игры. Обнови Safari или Chrome.");
        return;
      }
      GODOT_CONFIG.fileSizes["index.pck"] = window.portalLoading.packSize || GODOT_CONFIG.fileSizes["index.pck"];
      engine = new Engine(GODOT_CONFIG);
      unsubscribe = window.portalLoading.watch((data) => {
        latest = data;
        if (!progressFrame) progressFrame = requestAnimationFrame(drawProgress);
      });
      // startGame calls this only after the WASM and pack are ready. Give the
      // real phase change one paint before Godot initializes on the same thread.
      const start = engine.start.bind(engine);
      engine.start = (...args) => {
        progress.removeAttribute("value");
        percent.textContent = "";
        setLabel("Открываем меню…");
        return paintOnce().then(() => start(...args));
      };
      engine.startGame().then(() => {
        if (phase !== "loading") return;
        performance.mark("pm-engine-started");
        if (window.__pmMenuReady) { finish(); return; }
        // A loaded runtime with no rendered menu should never leave a permanent overlay.
        bootTimer = setTimeout(() => fail("Движок загрузился, но не смог открыть меню. Попробуй ещё раз."), 45000);
      }, (e) => fail(window.portalLoading.error || "Проверь соединение и попробуй снова.", e));
    } catch (e) {
      fail("Не удалось запустить игру в этом браузере. Попробуй обновить страницу.", e);
    }
  }
  // Rasterize the inline artwork before probing the GPU.
  paintOnce().then(boot);

}());
