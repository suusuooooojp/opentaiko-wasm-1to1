import { dotnet } from './_framework/dotnet.js';

const statusEl = document.getElementById('status');
const depsEl = document.getElementById('deps');
const statsEl = document.getElementById('stats');
const canvas = document.getElementById('canvas');

function setStatus(text, cls = '') {
  statusEl.textContent = text;
  statusEl.className = cls;
}

const CHART_META_EXTS = ['.tja', '.osu', '.bms', '.dtx', '.ini', '.json', '.png', '.jpg', '.jpeg', '.txt'];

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
    if (sub.startsWith('Fonts/MPLUSRounded1c-')) return true;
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
    if (sub.startsWith('Modules/')) return true;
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

  async function loadBatch(entries, concurrency = 12, label = '') {
    let idx = 0, ok = 0;
    async function worker() {
      while (idx < entries.length) {
        const i = idx++;
        const [relPath] = entries[i];
        if (await fetchAndWrite(relPath)) ok++;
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
        return false;
      });
      if (tier2.length === 0) return;
      console.log(`[assets] Background streaming queued: ${tier2.length} files`);
      loadBatch(tier2, 4, 'tier2-bg');
    },
    loadBootTier: () => {
      const critical = allFiles.filter(([p]) => isBootCritical(p));
      return loadBatch(critical, 16, 'tier1-boot');
    },
  };
}

async function mountGameData(FS, dataRoot) {
  setStatus('Loading OpenTaiko game data manifest...');
  let resp;
  try { resp = await fetch('./fs-manifest.json'); }
  catch (e) { console.warn('[boot] fs-manifest.json fetch failed:', e); return null; }
  if (!resp.ok) { console.warn(`[boot] fs-manifest.json HTTP ${resp.status}`); return null; }
  const manifest = await resp.json();
  for (const dir of manifest.dirs) { try { FS.mkdirTree(`${dataRoot}/${dir}`); } catch {} }
  const streamer = createAssetStreamer(FS, dataRoot, manifest);
  window.__opentaikoAssets = streamer;
  setStatus('Preloading core OpenTaiko assets...');
  await streamer.loadBootTier();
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

    setStatus('Initializing OpenTaiko WebGL2 engine...');
    const initResult = prog.InitEngine(canvas.width, canvas.height, dataRoot);
    console.log('[boot] InitEngine:', initResult);
    setStatus(initResult === 'OK' ? 'Running (WebGL2 + Web Audio)' : `InitEngine: ${initResult}`, initResult === 'OK' ? 'ok' : 'err');

    const noBgStream = new URLSearchParams(location.search).has('noBgStream');
    if (streamer && !noBgStream) setTimeout(() => streamer.startBackgroundStreaming(), 500);

    window.__opentaiko = {
      depsReport,
      initResult,
      getFrameCount: () => prog.GetFrameCount(),
      getCurrentStage: () => prog.GetCurrentStage(),
      getAssetStats: () => streamer ? streamer.getStats() : null,
      getAudioStats: () => globalThis.opentaikoAudio ? globalThis.opentaikoAudio.getStats() : null,
    };

    const PREVENT_CODES = new Set(['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space', 'Tab']);
    const heldKeys = new Set();
    window.addEventListener('keydown', (e) => {
      if (PREVENT_CODES.has(e.code)) e.preventDefault();
      heldKeys.add(e.code);
      prog.OnKeyEvent(e.code, true);
    });
    window.addEventListener('keyup', (e) => {
      heldKeys.delete(e.code);
      prog.OnKeyEvent(e.code, false);
    });
    window.addEventListener('blur', () => {
      for (const code of heldKeys) prog.OnKeyEvent(code, false);
      heldKeys.clear();
    });
    window.addEventListener('resize', () => {
      const rect = canvas.getBoundingClientRect();
      if (rect.width > 0 && rect.height > 0) {
        const w = Math.round(rect.width), h = Math.round(rect.height);
        canvas.width = w; canvas.height = h;
        prog.Resize(w, h);
      }
    });

    const maxFrames = Number(new URLSearchParams(location.search).get('maxFrames') || 0);
    let lastStage = '';
    function tick(now) {
      const t0 = performance.now();
      prog.RenderFrame(now);
      const dt = (performance.now() - t0).toFixed(1);
      const fc = prog.GetFrameCount();
      const stage = prog.GetCurrentStage();
      statsEl.textContent = `frame=${fc} stage=${stage}`;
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
