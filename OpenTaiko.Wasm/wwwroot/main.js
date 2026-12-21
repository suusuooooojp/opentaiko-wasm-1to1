import { dotnet } from './_framework/dotnet.js';

const statusEl = document.getElementById('status');
const depsEl = document.getElementById('deps');
const statsEl = document.getElementById('stats');
const canvas = document.getElementById('canvas');

function setStatus(text, cls = '') {
  statusEl.textContent = text;
  statusEl.className = cls;
}

function isBootCritical(relPath) {
  if (relPath === 'Saves.db3' || relPath === 'CharaScript.lua') return true;
  if (relPath.startsWith('Databases/')) return true;
  if (relPath.startsWith('Global/Modules/')) return true;
  if (relPath === 'Lang/font.ttf' || relPath.startsWith('Lang/en/')) return true;
  if (relPath.startsWith('Lang/') && relPath.endsWith('/lang.json')) return true;
  const skin = 'System/Open-World Memories/';
  if (relPath.startsWith(skin)) {
    const sub = relPath.slice(skin.length);
    if (!sub.includes('/')) return true; // *.ini, ThemeSettings.json, etc.
    if (sub.startsWith('Locales/')) return true;
    if (sub.startsWith('Fonts/MPLUSRounded1c-')) return true;
    if (sub.startsWith('Graphics/0_Startup/')) return true;
    if (sub.startsWith('Graphics/1_Title/')) return true;
    if (sub.startsWith('Graphics/2_Config/')) return true;
    if (sub.startsWith('Graphics/') && !sub.slice('Graphics/'.length).includes('/')) return true;
    if (sub.startsWith('Sounds/')) return true;
    if (sub.startsWith('Modules/Lib/')) return true;
    if (sub.startsWith('Modules/Stages/_boot/')) return true;
    if (sub.startsWith('Modules/Stages/_title/')) return true;
    if (sub.startsWith('Modules/Activities/')) return true;
    if (sub.startsWith('Modules/Transitions/')) return true;
  }
  return false;
}

async function mountGameData(FS, dataRoot) {
  setStatus('Loading OpenTaiko game data manifest...');
  let resp;
  try {
    resp = await fetch('./fs-manifest.json');
  } catch (e) {
    console.warn('[boot] fs-manifest.json fetch failed, booting without data:', e);
    return;
  }
  if (!resp.ok) {
    console.warn(`[boot] fs-manifest.json HTTP ${resp.status}, booting without data.`);
    return;
  }
  const manifest = await resp.json();
  for (const dir of manifest.dirs) {
    try { FS.mkdirTree(`${dataRoot}/${dir}`); } catch {}
  }

  const critical = manifest.files.filter(([p]) => isBootCritical(p));
  let loaded = 0;
  let totalBytes = 0;
  const concurrency = 16;
  let idx = 0;

  async function worker() {
    while (idx < critical.length) {
      const i = idx++;
      const [relPath] = critical[i];
      const url = './data/' + relPath.split('/').map(encodeURIComponent).join('/');
      try {
        const r = await fetch(url);
        if (!r.ok) continue;
        const buf = new Uint8Array(await r.arrayBuffer());
        const fullPath = `${dataRoot}/${relPath}`;
        FS.writeFile(fullPath, buf);
        loaded++;
        totalBytes += buf.byteLength;
      } catch (e) {
        console.warn('[boot] preload fail:', relPath, e?.message || e);
      }
    }
  }

  setStatus(`Preloading ${critical.length} core OpenTaiko assets...`);
  await Promise.all(Array.from({ length: concurrency }, worker));
  console.log(`[boot] Preloaded ${loaded}/${critical.length} core assets (${(totalBytes / (1024 * 1024)).toFixed(1)} MB) into ${dataRoot}`);
}

async function boot() {
  try {
    setStatus('Loading .NET 10 runtime...');
    const { getAssemblyExports, getConfig, runMain, Module } = await dotnet
      .withDiagnosticTracing(false)
      .create();

    const config = getConfig();
    const exports = await getAssemblyExports(config.mainAssemblyName);
    const prog = exports.OpenTaiko.Wasm.Program;

    await runMain(config.mainAssemblyName, []);

    // Verify all native dependencies (lua54, lmdb, e_sqlite3, SkiaSharp, HarfBuzzSharp)
    const depsReport = prog.VerifyNativeDeps();
    depsEl.textContent = depsReport;
    console.log('[boot] VerifyNativeDeps:', depsReport);

    // Pre-create data root and mount OpenTaiko game data (System, Lang, Global, Databases, Songs)
    const dataRoot = '/opentaiko';
    try { Module.FS.mkdirTree(dataRoot); } catch {}
    await mountGameData(Module.FS, dataRoot);

    // Initialize OpenTaiko engine with WebGL2 + Web Audio
    setStatus('Initializing OpenTaiko WebGL2 engine...');
    const initResult = prog.InitEngine(canvas.width, canvas.height, dataRoot);
    console.log('[boot] InitEngine:', initResult);
    if (initResult !== 'OK') {
      setStatus(`InitEngine: ${initResult}`, 'err');
    } else {
      setStatus('Running (WebGL2 + Web Audio)', 'ok');
    }

    // Expose diagnostics for automated verification
    window.__opentaiko = {
      depsReport,
      initResult,
      getFrameCount: () => prog.GetFrameCount(),
      getCurrentStage: () => prog.GetCurrentStage(),
    };

    // Keyboard input wiring
    window.addEventListener('keydown', (e) => {
      prog.OnKeyEvent(e.code, true);
    });
    window.addEventListener('keyup', (e) => {
      prog.OnKeyEvent(e.code, false);
    });

    // Resize wiring
    window.addEventListener('resize', () => {
      const rect = canvas.getBoundingClientRect();
      if (rect.width > 0 && rect.height > 0) {
        const w = Math.round(rect.width);
        const h = Math.round(rect.height);
        canvas.width = w;
        canvas.height = h;
        prog.Resize(w, h);
      }
    });

    // Main requestAnimationFrame loop
    const maxFrames = Number(new URLSearchParams(location.search).get('maxFrames') || 0);
    let lastStage = '';
    function tick(now) {
      const t0 = performance.now();
      prog.RenderFrame(now);
      const dt = (performance.now() - t0).toFixed(1);
      const fc = prog.GetFrameCount();
      const stage = prog.GetCurrentStage();
      statsEl.textContent = `frame=${fc} stage=${stage}`;
      if (fc <= 10 || fc % 30 === 0 || stage !== lastStage) {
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
