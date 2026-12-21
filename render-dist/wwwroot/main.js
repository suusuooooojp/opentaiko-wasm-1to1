import { dotnet } from './_framework/dotnet.js';

const statusEl = document.getElementById('status');
const depsEl = document.getElementById('deps');
const statsEl = document.getElementById('stats');
const canvas = document.getElementById('canvas');

const loadingOverlay = document.getElementById('loading-overlay');
const loadingPhaseEl = document.getElementById('loading-phase');
const loadingBarFillEl = document.getElementById('loading-bar-fill');
const loadingDetailEl = document.getElementById('loading-detail');
const loadingFileEl = document.getElementById('loading-file');

function setStatus(text, cls = '') {
  statusEl.textContent = text;
  statusEl.className = cls;
}

function setLoadingProgress(phase, pct, detail = '', file = '') {
  if (loadingPhaseEl && phase) loadingPhaseEl.textContent = phase;
  if (loadingBarFillEl && typeof pct === 'number') {
    const clamped = Math.max(0, Math.min(100, pct));
    loadingBarFillEl.style.width = `${clamped.toFixed(1)}%`;
  }
  if (loadingDetailEl) loadingDetailEl.textContent = detail;
  if (loadingFileEl) loadingFileEl.textContent = file;
}

function hideLoadingOverlay() {
  if (loadingOverlay && !loadingOverlay.classList.contains('hidden')) {
    loadingOverlay.classList.add('hidden');
  }
}

const CHART_META_EXTS = ['.tja', '.def', '.osu', '.bms', '.dtx', '.ini', '.json', '.png', '.jpg', '.jpeg', '.txt'];

function isBootCritical(relPath) {
  if (relPath === 'Saves.db3' || relPath === 'CharaScript.lua') return true;
  if (relPath.startsWith('Databases/')) return true;
  if (relPath.startsWith('Global/Modules/')) return true;
  if (relPath === 'Lang/font.ttf' || relPath.startsWith('Lang/en/')) return true;
  if (relPath.startsWith('Lang/') && relPath.endsWith('/lang.json')) return true;
  if (relPath.startsWith('Songs/')) {
    const low = relPath.toLowerCase();
    return CHART_META_EXTS.some((ext) => low.endsWith(ext));
  }
  const skin = 'System/Open-World Memories/';
  if (relPath.startsWith(skin)) {
    const sub = relPath.slice(skin.length);
    if (!sub.includes('/')) return true;
    if (sub.startsWith('Locales/')) return true;
    if (sub.startsWith('Fonts/MPLUSRounded1c-') || sub.startsWith('Fonts/ResourceHanRoundedKR-')) return true;
    if (sub.startsWith('Graphics/0_Startup/')) return true;
    if (sub.startsWith('Graphics/1_Title/')) return true;
    if (sub.startsWith('Graphics/2_Config/')) return true;
    if (sub.startsWith('Graphics/5_Game/')) {
      const gsub = sub.slice('Graphics/5_Game/'.length);
      if (!gsub.includes('/')) return true;
      for (const d of ['4_CourseSymbol/', '6_Taiko/', '7_Gauge/', '8_Footer/', '10_Effects/', '11_Balloon/', '12_Lane/', '17_DanC/', '21_ModIcons/', 'Judges Skin/', 'Notes Skin (Taiko)/']) {
        if (gsub.startsWith(d)) return true;
      }
    }
    if (sub.startsWith('Graphics/6_Result/') && !sub.slice('Graphics/6_Result/'.length).includes('/')) return true;
    if (sub.startsWith('Graphics/') && !sub.slice('Graphics/'.length).includes('/')) return true;
    if (sub.startsWith('Sounds/')) return true;
    if (sub.startsWith('Modules/')) {
      for (const deferred of [
        'Modules/Stages/pagoda/',
        'Modules/Stages/secret_vault_rw/',
        'Modules/Stages/coin_shop/',
        'Modules/ROActivities/results_regular/',
        'Modules/ROActivities/results_dan/',
      ]) {
        if (sub.startsWith(deferred)) return false;
      }
      return true;
    }
  }
  return false;
}

function createAssetStreamer(FS, dataRoot, manifest) {
  const loadedSet = new Set();
  const inFlight = new Map();
  let totalBytes = 0;
  let failedCount = 0;

  async function fetchAndWrite(relPath, retries = 2) {
    if (loadedSet.has(relPath)) return true;
    if (inFlight.has(relPath)) return inFlight.get(relPath);
    const url = './data/' + relPath.split('/').map(encodeURIComponent).join('/');
    const fullPath = `${dataRoot}/${relPath}`;
    const p = (async () => {
      for (let attempt = 0; attempt <= retries; attempt++) {
        try {
          const r = await fetch(url);
          if (!r.ok) {
            if (r.status === 404) return false;
            throw new Error(`HTTP ${r.status}`);
          }
          const buf = new Uint8Array(await r.arrayBuffer());
          const dir = fullPath.slice(0, fullPath.lastIndexOf('/'));
          try { FS.mkdirTree(dir); } catch {}
          FS.writeFile(fullPath, buf);
          loadedSet.add(relPath);
          totalBytes += buf.byteLength;
          return true;
        } catch (e) {
          if (attempt === retries) {
            failedCount++;
            console.warn('[assets] fetch fail:', relPath, e?.message || e);
            return false;
          }
        }
      }
      return false;
    })().finally(() => inFlight.delete(relPath));
    inFlight.set(relPath, p);
    return p;
  }

  async function loadBatch(entries, concurrency = 12, label = '', onProgress = null) {
    let idx = 0, ok = 0, done = 0;
    const total = entries.length || 1;
    async function worker() {
      while (idx < entries.length) {
        const i = idx++;
        const [relPath] = entries[i];
        if (await fetchAndWrite(relPath)) ok++;
        done++;
        if (onProgress && (done % 10 === 0 || done === entries.length)) {
          onProgress(done, total, totalBytes, relPath);
        }
      }
    }
    await Promise.all(Array.from({ length: concurrency }, worker));
    if (label) console.log(`[assets] ${label}: ${ok}/${entries.length} loaded (${(totalBytes / (1024 * 1024)).toFixed(1)} MB total)`);
    return ok;
  }

  const allFiles = manifest.files || [];
  return {
    totalFiles: allFiles.length,
    getStats: () => ({
      totalFiles: allFiles.length,
      loadedFiles: loadedSet.size,
      inFlight: inFlight.size,
      failedCount,
      loadedMB: Number((totalBytes / (1024 * 1024)).toFixed(2)),
    }),
    ensureFile: (relPath) => fetchAndWrite(relPath),
    ensurePrefix: (prefix, concurrency = 8) => {
      const subset = allFiles.filter(([p]) => p.startsWith(prefix) && !loadedSet.has(p));
      return loadBatch(subset, concurrency, `prefix:${prefix}`);
    },
    startBackgroundStreaming: () => {
      const tier2 = allFiles.filter(([p]) => {
        if (loadedSet.has(p)) return false;
        if (p.startsWith('Songs/')) return true;
        if (p.startsWith('System/Open-World Memories/Graphics/3_SongSelect/')) return true;
        if (p.startsWith('System/Open-World Memories/Graphics/5_Game/')) return true;
        if (p.startsWith('System/Open-World Memories/Fonts/ResourceHanRoundedCN-')) return true;
        if (p.startsWith('System/Open-World Memories/Modules/ROActivities/results_regular/')) return true;
        if (p.startsWith('System/Open-World Memories/Modules/ROActivities/results_dan/')) return true;
        if (p.startsWith('System/Open-World Memories/Modules/Stages/pagoda/')) return true;
        if (p.startsWith('System/Open-World Memories/Modules/Stages/secret_vault_rw/')) return true;
        if (p.startsWith('System/Open-World Memories/Modules/Stages/coin_shop/')) return true;
        return false;
      });
      if (tier2.length === 0) return;
      console.log(`[assets] Background streaming queued: ${tier2.length} files`);
      loadBatch(tier2, 2, 'tier2-bg');
    },
    loadBootTier: (onProgress = null) => {
      const critical = allFiles.filter(([p]) => isBootCritical(p));
      return loadBatch(critical, 8, 'tier1-boot', onProgress);
    },
  };
}

async function mountGameData(FS, dataRoot) {
  setStatus('Loading OpenTaiko game data manifest...');
  setLoadingProgress('Loading asset manifest...', 5, '5%');
  let resp;
  try { resp = await fetch('./fs-manifest.json'); }
  catch (e) { console.warn('[boot] fs-manifest.json fetch failed:', e); return null; }
  if (!resp.ok) { console.warn(`[boot] fs-manifest.json HTTP ${resp.status}`); return null; }
  const manifest = await resp.json();
  for (const dir of manifest.dirs) { try { FS.mkdirTree(`${dataRoot}/${dir}`); } catch {} }
  const streamer = createAssetStreamer(FS, dataRoot, manifest);
  window.__opentaikoAssets = streamer;
  setStatus('Preloading core OpenTaiko assets...');
  setLoadingProgress('Preloading core assets...', 8, '0 / ... files');
  await streamer.loadBootTier((done, total, bytes, relPath) => {
    const pct = 8 + (done / total) * 82;
    const mb = (bytes / (1024 * 1024)).toFixed(1);
    setLoadingProgress('Preloading core OpenTaiko assets...', pct, `${Math.round(pct)}% — ${done}/${total} files (${mb} MB)`, relPath);
    setStatus(`Preloading assets: ${done}/${total} (${mb} MB)`);
  });
  const s = streamer.getStats();
  console.log(`[boot] Preloaded ${s.loadedFiles}/${s.totalFiles} tier1 assets (${s.loadedMB.toFixed(1)} MB) into ${dataRoot}`);
  return streamer;
}

async function boot() {
  try {
    setStatus('Loading .NET 10 runtime...');
    const { getAssemblyExports, getConfig, runMain, Module } = await dotnet.withDiagnosticTracing(false).create();
    const config = getConfig();
    const exports = await getAssemblyExports(config.mainAssemblyName);
    const prog = exports.OpenTaiko.Wasm.Program;
    await runMain(config.mainAssemblyName, []);

    const depsReport = prog.VerifyNativeDeps();
    depsEl.textContent = depsReport;
    console.log('[boot] VerifyNativeDeps:', depsReport);

    const dataRoot = '/opentaiko';
    try { Module.FS.mkdirTree(dataRoot); } catch {}
    const streamer = await mountGameData(Module.FS, dataRoot);

    // Checkpoint 19: Real browser persistence for Config.ini (localStorage) and Saves.db3 (IndexedDB)
    const CONFIG_KEY = 'opentaiko.fs.Config.ini';
    const SAVES_DB_NAME = 'opentaiko-persist';
    const SAVES_STORE = 'files';
    const persistStats = { configRestored: false, savesRestored: false, configSaves: 0, savesSaves: 0, lastError: null };
    let lastConfigMtime = 0, lastSavesMtime = 0, lastSavesSize = 0;

    function openPersistDb() {
      return new Promise((resolve) => {
        if (!('indexedDB' in window)) return resolve(null);
        try {
          const req = indexedDB.open(SAVES_DB_NAME, 1);
          req.onupgradeneeded = () => { try { req.result.createObjectStore(SAVES_STORE); } catch {} };
          req.onsuccess = () => resolve(req.result);
          req.onerror = () => resolve(null);
        } catch { resolve(null); }
      });
    }

    async function restorePersistentFiles() {
      try {
        const cfg = localStorage.getItem(CONFIG_KEY);
        if (cfg && cfg.length > 0) {
          Module.FS.writeFile(`${dataRoot}/Config.ini`, cfg);
          persistStats.configRestored = true;
          try { lastConfigMtime = Module.FS.stat(`${dataRoot}/Config.ini`).mtime.getTime(); } catch {}
          console.log(`[persist] Restored Config.ini (${cfg.length} chars) from localStorage`);
        }
      } catch (e) { persistStats.lastError = String(e); }

      const db = await openPersistDb();
      if (!db) return;
      try {
        const bytes = await new Promise((resolve) => {
          const tx = db.transaction(SAVES_STORE, 'readonly');
          const req = tx.objectStore(SAVES_STORE).get('Saves.db3');
          req.onsuccess = () => resolve(req.result || null);
          req.onerror = () => resolve(null);
        });
        if (bytes && bytes.byteLength > 0) {
          const arr = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
          Module.FS.writeFile(`${dataRoot}/Saves.db3`, arr);
          persistStats.savesRestored = true;
          lastSavesSize = arr.byteLength;
          try { lastSavesMtime = Module.FS.stat(`${dataRoot}/Saves.db3`).mtime.getTime(); } catch {}
          console.log(`[persist] Restored Saves.db3 (${arr.byteLength} bytes) from IndexedDB`);
        }
      } catch (e) { persistStats.lastError = String(e); }
    }

    async function flushPersistence(force = false) {
      try {
        const cfgPath = `${dataRoot}/Config.ini`;
        const st = Module.FS.analyzePath(cfgPath);
        if (st.exists) {
          const mt = Module.FS.stat(cfgPath).mtime.getTime();
          if (force || mt !== lastConfigMtime) {
            const text = Module.FS.readFile(cfgPath, { encoding: 'utf8' });
            localStorage.setItem(CONFIG_KEY, text);
            lastConfigMtime = mt;
            persistStats.configSaves++;
          }
        }
      } catch (e) { persistStats.lastError = String(e); }

      try {
        const dbPath = `${dataRoot}/Saves.db3`;
        const st = Module.FS.analyzePath(dbPath);
        if (st.exists) {
          const stat = Module.FS.stat(dbPath);
          const mt = stat.mtime.getTime();
          if (force || mt !== lastSavesMtime || stat.size !== lastSavesSize) {
            const db = await openPersistDb();
            if (db) {
              const data = Module.FS.readFile(dbPath);
              await new Promise((resolve) => {
                const tx = db.transaction(SAVES_STORE, 'readwrite');
                tx.objectStore(SAVES_STORE).put(new Uint8Array(data), 'Saves.db3');
                tx.oncomplete = () => resolve(true);
                tx.onerror = () => resolve(false);
              });
              lastSavesMtime = mt;
              lastSavesSize = stat.size;
              persistStats.savesSaves++;
            }
          }
        }
      } catch (e) { persistStats.lastError = String(e); }
    }

    await restorePersistentFiles();

    setStatus('Initializing OpenTaiko WebGL2 engine...');
    setLoadingProgress('Initializing WebGL2 & Lua engine...', 94, '94% — Starting OpenTaiko...');
    const initResult = prog.InitEngine(canvas.width, canvas.height, dataRoot);
    console.log('[boot] InitEngine:', initResult);
    setStatus(initResult === 'OK' ? 'Running (WebGL2 + Web Audio)' : `InitEngine: ${initResult}`, initResult === 'OK' ? 'ok' : 'err');
    if (initResult === 'OK') {
      setLoadingProgress('Ready!', 100, '100%');
    } else {
      setLoadingProgress(`InitEngine failed: ${initResult}`, 100, 'Error');
    }

    const noBgStream = new URLSearchParams(location.search).has('noBgStream');
    if (streamer && !noBgStream) setTimeout(() => streamer.startBackgroundStreaming(), 500);

    // Periodic persistence flush for Config.ini & Saves.db3
    setInterval(() => { flushPersistence(false); }, 3000);
    window.addEventListener('pagehide', () => { flushPersistence(true); });

    const connectedGamepads = new Set();
    window.addEventListener('gamepadconnected', (e) => {
      connectedGamepads.add(e.gamepad.index);
      console.log(`[gamepad] connected index=${e.gamepad.index} id="${e.gamepad.id}"`);
    });
    window.addEventListener('gamepaddisconnected', (e) => {
      connectedGamepads.delete(e.gamepad.index);
      console.log(`[gamepad] disconnected index=${e.gamepad.index}`);
    });

    const PREVENT_CODES = new Set(['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space', 'Tab']);
    const heldKeys = new Set();
    const activeTouches = new Map(); // touch.identifier -> domCode
    const padHeld = new Map(); // `${padIdx}:${btnIdx}` -> domCode

    function releaseAllInputs() {
      for (const code of heldKeys) prog.OnKeyEvent(code, false);
      heldKeys.clear();
      for (const code of activeTouches.values()) prog.OnKeyEvent(code, false);
      activeTouches.clear();
      for (const code of padHeld.values()) prog.OnKeyEvent(code, false);
      padHeld.clear();
    }

    window.addEventListener('keydown', (e) => {
      if (PREVENT_CODES.has(e.code)) e.preventDefault();
      if (e.repeat) return; // Checkpoint 18: Prevent OS key-repeat double hits
      heldKeys.add(e.code);
      prog.OnKeyEvent(e.code, true);
    });
    window.addEventListener('keyup', (e) => {
      heldKeys.delete(e.code);
      prog.OnKeyEvent(e.code, false);
    });
    window.addEventListener('blur', releaseAllInputs);
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) {
        releaseAllInputs();
        flushPersistence(true);
      }
    });

    // Checkpoint 20: Multi-touch Taiko drum zones (1P default: D=LBlue, F=LRed, J=RRed, K=RBlue)
    function touchToCode(clientX) {
      const rect = canvas.getBoundingClientRect();
      const nx = rect.width > 0 ? (clientX - rect.left) / rect.width : 0.5;
      if (nx < 0.20) return 'KeyD';
      if (nx < 0.50) return 'KeyF';
      if (nx < 0.80) return 'KeyJ';
      return 'KeyK';
    }
    canvas.addEventListener('touchstart', (e) => {
      e.preventDefault();
      if (globalThis.opentaikoAudio) globalThis.opentaikoAudio.resume();
      for (const t of e.changedTouches) {
        const code = touchToCode(t.clientX);
        activeTouches.set(t.identifier, code);
        prog.OnKeyEvent(code, true);
      }
    }, { passive: false });
    canvas.addEventListener('touchend', (e) => {
      e.preventDefault();
      for (const t of e.changedTouches) {
        const code = activeTouches.get(t.identifier);
        if (code) { activeTouches.delete(t.identifier); prog.OnKeyEvent(code, false); }
      }
    }, { passive: false });
    canvas.addEventListener('touchcancel', (e) => {
      for (const t of e.changedTouches) {
        const code = activeTouches.get(t.identifier);
        if (code) { activeTouches.delete(t.identifier); prog.OnKeyEvent(code, false); }
      }
    }, { passive: true });

    // Checkpoint 20: Gamepad polling matching OpenTaiko default 1P (D/F/J/K) and 2P (C/B/N/Comma) keys
    const PAD_MAPS = [
      // 1P controller (index 0)
      { 0: 'KeyF', 1: 'KeyJ', 2: 'KeyD', 3: 'KeyK', 4: 'KeyD', 5: 'KeyK', 6: 'KeyF', 7: 'KeyJ', 8: 'Escape', 9: 'Enter', 12: 'ArrowUp', 13: 'ArrowDown', 14: 'ArrowLeft', 15: 'ArrowRight' },
      // 2P controller (index 1)
      { 0: 'KeyB', 1: 'KeyN', 2: 'KeyC', 3: 'Comma', 4: 'KeyC', 5: 'Comma', 6: 'KeyB', 7: 'KeyN', 8: 'Escape', 9: 'Enter', 12: 'ArrowUp', 13: 'ArrowDown', 14: 'ArrowLeft', 15: 'ArrowRight' },
    ];
    function pollGamepads() {
      if (typeof navigator.getGamepads !== 'function') return;
      const pads = navigator.getGamepads();
      for (let pi = 0; pi < Math.min(pads.length, PAD_MAPS.length); pi++) {
        const pad = pads[pi];
        const map = PAD_MAPS[pi];
        if (!pad) continue;
        for (const [biStr, code] of Object.entries(map)) {
          const bi = Number(biStr);
          const pressed = !!(pad.buttons[bi] && (pad.buttons[bi].pressed || pad.buttons[bi].value > 0.5));
          const key = `${pi}:${bi}`;
          const wasPressed = padHeld.has(key);
          if (pressed && !wasPressed) { padHeld.set(key, code); prog.OnKeyEvent(code, true); }
          else if (!pressed && wasPressed) { padHeld.delete(key); prog.OnKeyEvent(code, false); }
        }
      }
    }

    function syncCanvasResolution() {
      const rect = canvas.getBoundingClientRect();
      if (rect.width > 0 && rect.height > 0) {
        const dpr = Math.min(window.devicePixelRatio || 1, 2);
        const w = Math.min(2560, Math.max(1280, Math.round(rect.width * dpr)));
        const h = Math.min(1440, Math.max(720, Math.round(rect.height * dpr)));
        if (canvas.width !== w || canvas.height !== h) {
          canvas.width = w;
          canvas.height = h;
          prog.Resize(w, h);
        }
      }
    }
    syncCanvasResolution();
    window.addEventListener('resize', syncCanvasResolution);

    window.__opentaiko = {
      depsReport,
      initResult,
      getFrameCount: () => prog.GetFrameCount(),
      getCurrentStage: () => prog.GetCurrentStage(),
      getAssetStats: () => streamer ? streamer.getStats() : null,
      getAudioStats: () => globalThis.opentaikoAudio ? globalThis.opentaikoAudio.getStats() : null,
      getTimingDiagnostics: () => ({
        perfNowMs: Number(performance.now().toFixed(2)),
        frameCount: prog.GetFrameCount(),
        stage: prog.GetCurrentStage(),
        audio: globalThis.opentaikoAudio ? globalThis.opentaikoAudio.getTimingDiagnostics() : null,
      }),
      getPersistenceStats: () => ({ ...persistStats }),
      flushPersistence: () => flushPersistence(true),
      getConnectedGamepads: () => Array.from(connectedGamepads),
      getMemoryStats: () => ({
        wasmHeapBytes: Module.HEAPU8 ? Module.HEAPU8.byteLength : 0,
        jsHeapUsedMB: performance.memory ? Number((performance.memory.usedJSHeapSize / (1024 * 1024)).toFixed(2)) : null,
      }),
    };

    const maxFrames = Number(new URLSearchParams(location.search).get('maxFrames') || 0);
    let lastStage = '';
    function tick(now) {
      pollGamepads();
      const t0 = performance.now();
      prog.RenderFrame(now);
      const dt = (performance.now() - t0).toFixed(1);
      const fc = prog.GetFrameCount();
      const stage = prog.GetCurrentStage();
      if (fc >= 1) hideLoadingOverlay();
      let bgText = '';
      if (streamer) {
        const st = streamer.getStats();
        if (st.inFlight > 0 || st.loadedFiles < st.totalFiles) {
          const pct = Math.round((st.loadedFiles / Math.max(1, st.totalFiles)) * 100);
          bgText = ` | bg=${st.loadedFiles}/${st.totalFiles} (${pct}%)`;
        }
      }
      statsEl.textContent = `frame=${fc} stage=${stage}${bgText}`;
      if (fc <= 5 || fc % 60 === 0 || stage !== lastStage) {
        console.log(`[frame] #${fc} stage=${stage} dt=${dt}ms`);
        lastStage = stage;
      }
      if (maxFrames > 0 && fc >= maxFrames) {
        console.log(`[boot] Stopped after ${fc} frames (stage=${stage})`);
        return;
      }
      requestAnimationFrame(tick);
    }
    requestAnimationFrame(tick);
  } catch (err) {
    console.error('[boot] Fatal error:', err?.stack || err);
    setStatus(`Fatal: ${err?.message || err}`, 'err');
  }
}

boot();
