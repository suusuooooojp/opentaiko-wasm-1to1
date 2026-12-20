import { dotnet } from './_framework/dotnet.js';

const statusEl = document.getElementById('status');
const depsEl = document.getElementById('deps');
const statsEl = document.getElementById('stats');
const canvas = document.getElementById('canvas');

function setStatus(text, cls = '') {
  statusEl.textContent = text;
  statusEl.className = cls;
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

    // Pre-create data root in Emscripten MEMFS
    const dataRoot = '/opentaiko';
    try { Module.FS.mkdirTree(dataRoot); } catch {}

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
    function tick(now) {
      prog.RenderFrame(now);
      statsEl.textContent = `frame=${prog.GetFrameCount()} stage=${prog.GetCurrentStage()}`;
      requestAnimationFrame(tick);
    }
    requestAnimationFrame(tick);
  } catch (err) {
    console.error('[boot] Fatal error:', err);
    setStatus(`Fatal: ${err?.message || err}`, 'err');
  }
}

boot();
