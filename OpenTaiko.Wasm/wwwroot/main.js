import { dotnet } from './_framework/dotnet.js';

const statusEl = document.getElementById('status');
const depsEl = document.getElementById('deps');
const statsEl = document.getElementById('stats');
const canvas = document.getElementById('canvas');

const loadingOverlay = document.getElementById('loading-overlay');
const bootLogEl = document.getElementById('boot-log');
const bootProgressLineEl = document.getElementById('boot-progress-line');

// Skin upload modal elements
const skinModal = document.getElementById('skin-upload-modal');
const skinZipInput = document.getElementById('skin-upload-zip');
const skinInput = document.getElementById('skin-upload-input');
const skinStatusEl = document.getElementById('skin-upload-status');
const skinCancelBtn = document.getElementById('skin-upload-cancel');
const skinConfirmBtn = document.getElementById('skin-upload-confirm');

function setStatus(text, cls = '') {
  if (statusEl) {
    statusEl.textContent = text;
    statusEl.className = cls;
  }
}

const bootStartMs = performance.now();
const MAX_BOOT_LOG_LINES = 400;
let bootOverlayActive = true;

function formatBootTime() {
  const s = ((performance.now() - bootStartMs) / 1000).toFixed(3);
  return `[${s.padStart(7, ' ')}s]`;
}

function appendBootLog(text, cls = '') {
  if (!bootLogEl || !bootOverlayActive) return;
  const line = document.createElement('div');
  if (cls) line.className = cls;
  line.textContent = `${formatBootTime()} ${text}`;
  bootLogEl.appendChild(line);
  while (bootLogEl.childElementCount > MAX_BOOT_LOG_LINES) {
    bootLogEl.removeChild(bootLogEl.firstChild);
  }
  bootLogEl.scrollTop = bootLogEl.scrollHeight;
}

// Mirror runtime console output (.NET, WebGL2, WebAudio, Skin, Lua, assets) into #boot-log during boot
{
  const origLog = console.log.bind(console);
  const origWarn = console.warn.bind(console);
  const origErr = console.error.bind(console);
  const stringify = (args) =>
    args
      .map((a) => {
        if (typeof a === 'string') return a;
        if (a instanceof Error) return a.stack || a.message;
        try { return JSON.stringify(a); } catch { return String(a); }
      })
      .join(' ');
  console.log = (...args) => {
    origLog(...args);
    if (bootOverlayActive) appendBootLog(stringify(args), 'log-dim');
  };
  console.warn = (...args) => {
    origWarn(...args);
    if (bootOverlayActive) appendBootLog(`WARN: ${stringify(args)}`, 'log-warn');
  };
  console.error = (...args) => {
    origErr(...args);
    if (bootOverlayActive) appendBootLog(`ERR:  ${stringify(args)}`, 'log-err');
  };
}

function setLoadingProgress(phase, pct, detail = '', file = '') {
  if (!bootProgressLineEl) return;
  const p = typeof pct === 'number' ? Math.max(0, Math.min(100, pct)) : null;
  const parts = [];
  if (p !== null) parts.push(`[${p.toFixed(0).padStart(3, ' ')}%]`);
  if (phase) parts.push(phase);
  if (detail) parts.push(detail);
  if (file) parts.push(file);
  bootProgressLineEl.textContent = parts.join('  ');
}

function hideLoadingOverlay() {
  bootOverlayActive = false;
  if (loadingOverlay && !loadingOverlay.classList.contains('hidden')) {
    loadingOverlay.classList.add('hidden');
  }
}

/**
 * Computes the actual 16:9 rendered game rectangle inside the canvas CSS box,
 * excluding any letterbox (top/bottom) or pillarbox (left/right) black bars.
 */
function getRenderedGameRect() {
  const rect = canvas.getBoundingClientRect();
  const boxW = rect.width || 0;
  const boxH = rect.height || 0;
  if (boxW <= 0 || boxH <= 0) {
    return { left: rect.left, top: rect.top, width: boxW, height: boxH };
  }
  const targetAspect = 16 / 9;
  const boxAspect = boxW / boxH;
  let width = boxW;
  let height = boxH;
  let offsetX = 0;
  let offsetY = 0;
  if (boxAspect > targetAspect) {
    // Pillarbox: black bars on left and right
    width = boxH * targetAspect;
    offsetX = (boxW - width) * 0.5;
  } else if (boxAspect < targetAspect) {
    // Letterbox: black bars on top and bottom
    height = boxW / targetAspect;
    offsetY = (boxH - height) * 0.5;
  }
  return {
    left: rect.left + offsetX,
    top: rect.top + offsetY,
    width,
    height,
  };
}

const DEFAULT_SKIN_NAME = 'OpenTaiko-Skin_TatsujinMod';
const DEFAULT_SKIN_MIGRATION_KEY = 'opentaiko.defaultSkinMigrated.tatsujin_v1';
const DEFAULT_LANG = 'ja';
const DEFAULT_LANG_MIGRATION_KEY = 'opentaiko.defaultLangMigrated.ja_v1';
const CONFIG_STORAGE_KEY = 'opentaiko.fs.Config.ini';
const CHART_META_EXTS = ['.tja', '.def', '.osu', '.bms', '.dtx', '.ini', '.json', '.png', '.jpg', '.jpeg', '.txt'];

function parseLangFromConfig(configText) {
  if (!configText) return null;
  const m = /^\s*Lang\s*=\s*(.+?)\s*$/mi.exec(configText);
  return m ? m[1].trim() : null;
}

function replaceLangInConfig(configText, lang) {
  const line = `Lang=${lang}`;
  if (!configText || !configText.trim()) {
    return `[System]\n${line}\n`;
  }
  if (/^\s*Lang\s*=/mi.test(configText)) {
    return configText.replace(/^\s*Lang\s*=.*$/mi, line);
  }
  if (/^\s*\[System\]\s*$/mi.test(configText)) {
    return configText.replace(/^\s*\[System\]\s*$/mi, `[System]\n${line}`);
  }
  return `[System]\n${line}\n\n${configText}`;
}

function parseSkinNameFromConfig(configText) {
  if (!configText) return null;
  const m = /^\s*SkinPath\s*=\s*(.+?)\s*$/mi.exec(configText);
  if (!m) return null;
  let raw = m[1].trim().replace(/\\/g, '/').replace(/\/+$/, '');
  if (!raw) return null;
  const parts = raw.split('/').filter((p) => p && p !== '.');
  if (parts.length === 0) return null;
  return parts[parts.length - 1];
}

function replaceSkinPathInConfig(configText, skinName) {
  const line = `SkinPath=./${skinName}/`;
  if (!configText || !configText.trim()) {
    return `[System]\n${line}\n`;
  }
  if (/^\s*SkinPath\s*=/mi.test(configText)) {
    return configText.replace(/^\s*SkinPath\s*=.*$/mi, line);
  }
  if (/^\s*\[System\]\s*$/mi.test(configText)) {
    return configText.replace(/^\s*\[System\]\s*$/mi, `[System]\n${line}`);
  }
  return `[System]\n${line}\n\n${configText}`;
}

function getAvailableSkins(manifest) {
  const set = new Set();
  for (const [p] of manifest.files || []) {
    if (!p.startsWith('System/')) continue;
    const rest = p.slice('System/'.length);
    const slash = rest.indexOf('/');
    if (slash <= 0) continue;
    const name = rest.slice(0, slash);
    const inner = rest.slice(slash + 1);
    if (inner === 'SkinConfig.ini') set.add(name);
  }
  return Array.from(set).sort();
}

function isSkinDescriptorFile(relPath) {
  if (!relPath.startsWith('System/')) return false;
  const rest = relPath.slice('System/'.length);
  const slash = rest.indexOf('/');
  if (slash <= 0) return false;
  const inner = rest.slice(slash + 1);
  return (
    inner === 'SkinConfig.ini' ||
    inner === 'Modules/Stages/_boot/Script.lua' ||
    inner === 'Modules/Stages/_title/Script.lua' ||
    inner === 'Graphics/1_Title/Background.png'
  );
}

function isSkinBootCritical(relPath, activeSkinName) {
  const skin = `System/${activeSkinName}/`;
  if (!relPath.startsWith(skin)) return false;
  const sub = relPath.slice(skin.length);
  if (!sub.includes('/')) return true;
  if (sub.startsWith('Locales/')) return true;
  if (
    sub.startsWith('Fonts/MPLUSRounded1c-') ||
    sub.startsWith('Fonts/ResourceHanRoundedKR-') ||
    sub === 'Fonts/Modified-DFPKanteiryu-XB.ttf'
  ) return true;
  if (sub.startsWith('Graphics/0_Startup/')) return true;
  if (sub.startsWith('Graphics/1_Title/')) return true;
  if (sub.startsWith('Graphics/2_Config/')) return true;
  if (sub.startsWith('Graphics/3_DaniSelect/')) return true;
  if (sub.startsWith('Graphics/8_TowerResult/')) return true;
  if (sub.startsWith('Graphics/5_Game/')) {
    const gsub = sub.slice('Graphics/5_Game/'.length);
    if (!gsub.includes('/')) return true;
    if (gsub === '5_Background/Presets.json') return true;
    for (const d of [
      '3_Mob/',
      '4_CourseSymbol/',
      '5_Background/Dan/',
      '5_Background/Normal/',
      '6_Taiko/',
      '7_Gauge/',
      '8_Footer/',
      '10_Effects/',
      '11_Balloon/',
      '12_Lane/',
      '13_GENRE/',
      '14_GameMode/',
      '17_DanC/',
      '19_Training/',
      '20_Tower/',
      '21_ModIcons/',
      '22_AIBattle/',
      'Judges Skin/',
      'Notes Skin (Taiko)/',
      'Notes Skin (Bongo)/',
    ]) {
      if (gsub.startsWith(d)) return true;
    }
  }
  if (sub.startsWith('Graphics/6_Result/') && !sub.slice('Graphics/6_Result/'.length).includes('/')) return true;
  if (sub.startsWith('Graphics/') && !sub.slice('Graphics/'.length).includes('/')) return true;
  if (sub.startsWith('Sounds/')) return true;
  if (sub.startsWith('Modules/')) {
    // Scripts & configs are tiny (~1.9 MB across all deferred modules) and must exist
    // on MEMFS during StartUp so every stage & ROActivity registers properly.
    if (/\.(lua|json|ini|txt)$/i.test(sub)) return true;
    for (const deferred of [
      'Modules/Stages/pagoda/',
      'Modules/Stages/secret_vault_rw/',
      'Modules/Stages/coin_shop/',
      'Modules/ROActivities/results_regular/Textures/Background/',
    ]) {
      if (sub.startsWith(deferred)) return false;
    }
    return true;
  }
  return false;
}

const DEFAULT_CHARACTER_NAME = '02 - Don-chan';
const AI_BATTLE_CHARACTER_NAME = '03 - AI-san';
const ACTIVE_CHARACTERS_STORAGE_KEY = 'opentaiko.activeCharacters';
const CHARA_STUB_FILES = new Set([
  'Metadata.json',
  'CharaConfig.txt',
  'Effects.json',
  'Unlock.json',
  'Portrait.png',
  'Preview.png',
  'Render.png',
]);

function getCharacterNameFromPath(relPath) {
  if (!relPath.startsWith('Global/Characters/')) return null;
  const rest = relPath.slice('Global/Characters/'.length);
  const slash = rest.indexOf('/');
  if (slash <= 0) return null;
  return rest.slice(0, slash);
}

function isCharacterDescriptorFile(relPath) {
  const chara = getCharacterNameFromPath(relPath);
  if (!chara) return false;
  const inner = relPath.slice(`Global/Characters/${chara}/`.length);
  return CHARA_STUB_FILES.has(inner);
}

function getAvailableCharacters(manifest) {
  const set = new Set();
  for (const [p] of manifest.files || []) {
    const c = getCharacterNameFromPath(p);
    if (c) set.add(c);
  }
  return Array.from(set).sort();
}

function getAvailablePuchiChara(manifest) {
  const set = new Set();
  for (const [p] of manifest.files || []) {
    if (!p.startsWith('Global/PuchiChara/')) continue;
    const rest = p.slice('Global/PuchiChara/'.length);
    const slash = rest.indexOf('/');
    if (slash > 0) set.add(rest.slice(0, slash));
  }
  return Array.from(set).sort();
}

function resolveInitialCharacters(availableCharacters) {
  const pickMatch = (name) => {
    if (!name) return null;
    return availableCharacters.find((c) => c.toLowerCase() === String(name).trim().toLowerCase()) || null;
  };
  const active = new Set();
  const none = pickMatch('00 - None');
  if (none) active.add(none);
  const def = pickMatch(DEFAULT_CHARACTER_NAME);
  if (def) active.add(def);

  try {
    const saved = JSON.parse(localStorage.getItem(ACTIVE_CHARACTERS_STORAGE_KEY) || '[]');
    if (Array.isArray(saved)) {
      for (const s of saved) {
        const m = pickMatch(s);
        if (m) active.add(m);
      }
    }
  } catch {}

  try {
    const q = new URLSearchParams(location.search).get('chara');
    if (q) {
      for (const part of q.split(',')) {
        const m = pickMatch(part);
        if (m) active.add(m);
      }
    }
  } catch {}

  return Array.from(active).sort();
}

function isBootCritical(relPath, activeSkinName, activeCharacterSet) {
  if (relPath === 'Saves.db3' || relPath === 'CharaScript.lua') return true;
  if (relPath.startsWith('Databases/')) return true;
  if (relPath.startsWith('Global/Modules/')) return true;
  if (relPath.startsWith('Global/Characters/')) {
    // Only preload full assets for the active character(s); all others stay as lightweight stubs until selected.
    const chara = getCharacterNameFromPath(relPath);
    if (!chara) return false;
    if (activeCharacterSet && activeCharacterSet.has(chara)) return true;
    return isCharacterDescriptorFile(relPath);
  }
  if (relPath.startsWith('Global/PuchiChara/')) return true; // All 52 PuchiChara are ~5.5 MB total.
  if (relPath.startsWith('Global/HitSounds/')) return true;
  if (relPath === 'Lang/font.ttf' || relPath.startsWith('Lang/en/') || relPath.startsWith('Lang/ja/')) return true;
  if (relPath.startsWith('Lang/') && relPath.endsWith('/lang.json')) return true;
  if (relPath.startsWith('Songs/')) return true;
  // Keep lightweight descriptor stubs for ALL skins so inactive skins stay selectable in Theme settings.
  if (isSkinDescriptorFile(relPath)) return true;
  return isSkinBootCritical(relPath, activeSkinName);
}

function createAssetStreamer(FS, dataRoot, manifest, activeSkinName, activeCharacterSet = new Set()) {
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
      // Prioritize strictly by player journey for the ACTIVE skin only (inactive skins stay as stubs until selected).
      // Other characters (except AI battle's 03 - AI-san) stay strictly on-demand until selected.
      const skinPrefix = `System/${activeSkinName}/`;
      const aiCharaPrefix = `Global/Characters/${AI_BATTLE_CHARACTER_NAME}/`;
      const p1GameCore = [];   // Normal bg + Dancers + AI/Dan bg
      const p2Songs = [];      // Remaining bundled song audio (Dan-i Dojo, Taiko Towers)
      const p3Results = [];    // Results screens + End animations
      const p4Rest = [];       // Tower bg, SongSelect extras, OnlineLounge, CJK CN font, side modules, AI-san
      for (const entry of allFiles) {
        const p = entry[0];
        if (loadedSet.has(p)) continue;
        if (p.startsWith('Songs/')) {
          p2Songs.push(entry);
          continue;
        }
        if (p.startsWith(aiCharaPrefix)) {
          p4Rest.push(entry);
          continue;
        }
        if (!p.startsWith(skinPrefix)) continue;
        const sub = p.slice(skinPrefix.length);
        if (
          sub.startsWith('Graphics/5_Game/5_Background/Normal/') ||
          sub.startsWith('Graphics/5_Game/2_Dancer/') ||
          sub.startsWith('Graphics/5_Game/5_Background/AI/') ||
          sub.startsWith('Graphics/5_Game/5_Background/Dan/')
        ) {
          p1GameCore.push(entry);
        } else if (
          sub.startsWith('Modules/ROActivities/results_regular/Textures/Background/') ||
          sub.startsWith('Graphics/5_Game/9_End/')
        ) {
          p3Results.push(entry);
        } else if (
          sub.startsWith('Graphics/5_Game/') ||
          sub.startsWith('Graphics/3_SongSelect/') ||
          sub.startsWith('Graphics/12_OnlineLounge/') ||
          sub.startsWith('Fonts/ResourceHanRoundedCN-') ||
          sub.startsWith('Modules/Stages/pagoda/') ||
          sub.startsWith('Modules/Stages/secret_vault_rw/') ||
          sub.startsWith('Modules/Stages/coin_shop/')
        ) {
          p4Rest.push(entry);
        }
      }
      const tier2 = [...p1GameCore, ...p2Songs, ...p3Results, ...p4Rest];
      if (tier2.length === 0) return;
      console.log(`[assets] Background streaming queued (${activeSkinName}): ${tier2.length} files (gameCore=${p1GameCore.length}, songs=${p2Songs.length}, results=${p3Results.length}, rest=${p4Rest.length})`);
      loadBatch(tier2, 6, 'tier2-bg');
    },
    loadBootTier: (onProgress = null) => {
      const critical = allFiles.filter(([p]) => isBootCritical(p, activeSkinName, activeCharacterSet));
      return loadBatch(critical, 8, `tier1-boot:${activeSkinName}`, onProgress);
    },
    ensureCharacterLoaded: async (charaName, onProgress = null) => {
      const prefix = `Global/Characters/${charaName}/`;
      const subset = allFiles.filter(([p]) => p.startsWith(prefix) && !loadedSet.has(p));
      if (subset.length === 0) {
        activeCharacterSet.add(charaName);
        return 0;
      }
      const ok = await loadBatch(subset, 8, `chara:${charaName}`, onProgress);
      activeCharacterSet.add(charaName);
      return ok;
    },
    ensurePuchiCharaLoaded: async (name, onProgress = null) => {
      const prefix = `Global/PuchiChara/${name}/`;
      const subset = allFiles.filter(([p]) => p.startsWith(prefix) && !loadedSet.has(p));
      if (subset.length === 0) return 0;
      return loadBatch(subset, 8, `puchichara:${name}`, onProgress);
    },
    isCharacterFullyLoaded: (charaName) => {
      const prefix = `Global/Characters/${charaName}/`;
      return allFiles.every(([p]) => !p.startsWith(prefix) || loadedSet.has(p));
    },
  };
}

function resolveInitialSkinName(availableSkins) {
  const pickIfValid = (name) => {
    if (!name) return null;
    const match = availableSkins.find((s) => s.toLowerCase() === name.toLowerCase());
    return match || null;
  };

  // 1. Optional URL override (?skin=Open-World Memories)
  try {
    const q = new URLSearchParams(location.search).get('skin');
    const qMatch = pickIfValid(q);
    if (qMatch) {
      let existingCfg = '';
      try { existingCfg = localStorage.getItem(CONFIG_STORAGE_KEY) || ''; } catch {}
      try { localStorage.setItem(CONFIG_STORAGE_KEY, replaceSkinPathInConfig(existingCfg, qMatch)); } catch {}
      return qMatch;
    }
  } catch {}

  // 2. Existing persisted Config.ini (with one-time migration to TatsujinMod default)
  let savedCfg = '';
  try { savedCfg = localStorage.getItem(CONFIG_STORAGE_KEY) || ''; } catch {}
  const migrated = (() => {
    try { return Boolean(localStorage.getItem(DEFAULT_SKIN_MIGRATION_KEY)); } catch { return true; }
  })();

  const langMigrated = (() => {
    try { return Boolean(localStorage.getItem(DEFAULT_LANG_MIGRATION_KEY)); } catch { return true; }
  })();

  if (!savedCfg) {
    const def = pickIfValid(DEFAULT_SKIN_NAME) || availableSkins[0] || DEFAULT_SKIN_NAME;
    try {
      localStorage.setItem(CONFIG_STORAGE_KEY, replaceLangInConfig(replaceSkinPathInConfig('', def), DEFAULT_LANG));
      localStorage.setItem(DEFAULT_SKIN_MIGRATION_KEY, '1');
      localStorage.setItem(DEFAULT_LANG_MIGRATION_KEY, '1');
    } catch {}
    return def;
  }

  // One-time default language migration to Japanese (subsequent manual choices are preserved).
  if (!langMigrated) {
    try {
      localStorage.setItem(DEFAULT_LANG_MIGRATION_KEY, '1');
      const curLang = parseLangFromConfig(savedCfg);
      if (!curLang || curLang.toLowerCase() === 'en') {
        savedCfg = replaceLangInConfig(savedCfg, DEFAULT_LANG);
        localStorage.setItem(CONFIG_STORAGE_KEY, savedCfg);
      }
    } catch {}
  }

  const savedSkin = pickIfValid(parseSkinNameFromConfig(savedCfg));
  if (!migrated) {
    try { localStorage.setItem(DEFAULT_SKIN_MIGRATION_KEY, '1'); } catch {}
    const def = pickIfValid(DEFAULT_SKIN_NAME);
    if (def && (!savedSkin || savedSkin === 'Open-World Memories')) {
      try { localStorage.setItem(CONFIG_STORAGE_KEY, replaceSkinPathInConfig(savedCfg, def)); } catch {}
      return def;
    }
  }

  if (savedSkin) return savedSkin;
  const fallback = pickIfValid(DEFAULT_SKIN_NAME) || availableSkins[0] || DEFAULT_SKIN_NAME;
  try { localStorage.setItem(CONFIG_STORAGE_KEY, replaceSkinPathInConfig(savedCfg, fallback)); } catch {}
  return fallback;
}

async function mountGameData(FS, dataRoot) {
  setStatus('Loading OpenTaiko game data manifest...');
  appendBootLog('[fs] Fetching asset manifest ./fs-manifest.json ...', 'log-dim');
  setLoadingProgress('manifest', 5, 'reading fs-manifest.json');
  let resp;
  try { resp = await fetch('./fs-manifest.json'); }
  catch (e) {
    console.warn('[boot] fs-manifest.json fetch failed:', e);
    appendBootLog(`[fs] ERROR: fs-manifest.json fetch failed: ${e}`, 'log-err');
    return null;
  }
  if (!resp.ok) {
    console.warn(`[boot] fs-manifest.json HTTP ${resp.status}`);
    appendBootLog(`[fs] ERROR: fs-manifest.json HTTP ${resp.status}`, 'log-err');
    return null;
  }
  const manifest = await resp.json();
  const availableSkins = getAvailableSkins(manifest);
  const activeSkinName = resolveInitialSkinName(availableSkins);
  const availableCharacters = getAvailableCharacters(manifest);
  const activeCharacters = resolveInitialCharacters(availableCharacters);
  const activeCharacterSet = new Set(activeCharacters);
  const availablePuchiChara = getAvailablePuchiChara(manifest);
  appendBootLog(`[skin] Available: ${availableSkins.join(', ')}`, 'log-dim');
  appendBootLog(`[skin] Active skin: ${activeSkinName}`, 'log-ok');
  appendBootLog(`[chara] Active: ${activeCharacters.join(', ')} (${availableCharacters.length} total, others on-demand)`, 'log-ok');
  appendBootLog(`[puchi] ${availablePuchiChara.length} PuchiChara available`, 'log-dim');
  console.log(`[skin] Available skins: [${availableSkins.join(', ')}] | Active: ${activeSkinName}`);
  console.log(`[chara] Active characters: [${activeCharacters.join(', ')}] | On-demand pool: ${availableCharacters.length} total | PuchiChara: ${availablePuchiChara.length}`);

  for (const dir of manifest.dirs) { try { FS.mkdirTree(`${dataRoot}/${dir}`); } catch {} }
  appendBootLog(`[fs] Mounted ${manifest.dirs.length} dirs, ${manifest.files.length} files`, 'log-ok');
  const streamer = createAssetStreamer(FS, dataRoot, manifest, activeSkinName, activeCharacterSet);
  window.__opentaikoAssets = streamer;
  setStatus(`Preloading ${activeSkinName} assets...`);
  setLoadingProgress('preload', 8, `0/? files (${activeSkinName})`);
  await streamer.loadBootTier((done, total, bytes, relPath) => {
    const pct = 8 + (done / total) * 82;
    const mb = (bytes / (1024 * 1024)).toFixed(1);
    setLoadingProgress('preload', pct, `${done}/${total} (${mb} MB)`, relPath);
    setStatus(`Preloading assets: ${done}/${total} (${mb} MB)`);
    if (done % 25 === 0 || done === total) {
      appendBootLog(`[fs] OK   ${String(done).padStart(4, ' ')}/${total} (${mb.padStart(5, ' ')} MB)  ${relPath}`, 'log-dim');
    }
  });
  const s = streamer.getStats();
  appendBootLog(`[fs] Tier 1 ready (${activeSkinName}): ${s.loadedFiles}/${s.totalFiles} files (${s.loadedMB.toFixed(1)} MB)`, 'log-ok');
  console.log(`[boot] Preloaded ${s.loadedFiles}/${s.totalFiles} tier1 assets (${s.loadedMB.toFixed(1)} MB) for skin "${activeSkinName}" into ${dataRoot}`);
  return { streamer, activeSkinName, availableSkins, availableCharacters, activeCharacters, availablePuchiChara };
}

function decodeZipFilename(bytes, isUtf8) {
  if (isUtf8) {
    return new TextDecoder('utf-8').decode(bytes);
  }
  // Try strict UTF-8 first, then fall back to Shift-JIS for legacy Japanese skin zips
  try {
    return new TextDecoder('utf-8', { fatal: true }).decode(bytes);
  } catch {
    try {
      return new TextDecoder('shift_jis').decode(bytes);
    } catch {
      return new TextDecoder('utf-8').decode(bytes);
    }
  }
}

function parseZipEntries(arrayBuffer) {
  const view = new DataView(arrayBuffer);
  const bytes = new Uint8Array(arrayBuffer);
  // Find End of Central Directory record (EOCD: 0x06054b50)
  const minEocd = Math.max(0, bytes.length - 65557);
  let eocdOffset = -1;
  for (let i = bytes.length - 22; i >= minEocd; i--) {
    if (view.getUint32(i, true) === 0x06054b50) {
      eocdOffset = i;
      break;
    }
  }
  if (eocdOffset < 0) {
    throw new Error('Invalid ZIP file (missing end-of-central-directory record).');
  }
  const totalEntries = view.getUint16(eocdOffset + 10, true);
  const cdOffset = view.getUint32(eocdOffset + 16, true);
  const entries = [];
  let ptr = cdOffset;
  for (let i = 0; i < totalEntries; i++) {
    if (ptr + 46 > bytes.length || view.getUint32(ptr, true) !== 0x02014b50) {
      throw new Error('Invalid ZIP file (corrupt central directory entry).');
    }
    const flags = view.getUint16(ptr + 8, true);
    const method = view.getUint16(ptr + 10, true);
    const compSize = view.getUint32(ptr + 20, true);
    const uncompSize = view.getUint32(ptr + 24, true);
    const nameLen = view.getUint16(ptr + 28, true);
    const extraLen = view.getUint16(ptr + 30, true);
    const commentLen = view.getUint16(ptr + 32, true);
    const localHeaderOffset = view.getUint32(ptr + 42, true);
    const rawName = bytes.subarray(ptr + 46, ptr + 46 + nameLen);
    const name = decodeZipFilename(rawName, (flags & 0x0800) !== 0).replace(/\\/g, '/');
    ptr += 46 + nameLen + extraLen + commentLen;

    if (!name || name.endsWith('/')) continue;
    if (name.startsWith('__MACOSX/') || name.includes('/__MACOSX/')) continue;
    const parts = name.split('/').filter(Boolean);
    if (parts.length === 0 || parts.some((p) => p === '..')) continue;

    entries.push({
      name: parts.join('/'),
      method,
      compSize,
      uncompSize,
      localHeaderOffset,
      bytes,
      view,
    });
  }
  return entries;
}

async function extractZipEntry(entry) {
  const { view, bytes, localHeaderOffset, compSize, method } = entry;
  if (localHeaderOffset + 30 > bytes.length || view.getUint32(localHeaderOffset, true) !== 0x04034b50) {
    throw new Error(`Corrupt local header for ${entry.name}`);
  }
  const nameLen = view.getUint16(localHeaderOffset + 26, true);
  const extraLen = view.getUint16(localHeaderOffset + 28, true);
  const dataStart = localHeaderOffset + 30 + nameLen + extraLen;
  const compressed = bytes.subarray(dataStart, dataStart + compSize);
  if (method === 0) {
    return compressed.slice();
  }
  if (method === 8) {
    if (typeof DecompressionStream === 'undefined') {
      throw new Error('This browser does not support DecompressionStream("deflate-raw").');
    }
    const ds = new DecompressionStream('deflate-raw');
    const writer = ds.writable.getWriter();
    writer.write(compressed);
    writer.close();
    const outBuf = await new Response(ds.readable).arrayBuffer();
    return new Uint8Array(outBuf);
  }
  throw new Error(`Unsupported ZIP compression method (${method}) for ${entry.name}`);
}

function setupSkinUploadModal(FS, dataRoot, prog) {
  let selectedFiles = [];
  let selectedZipEntries = [];
  let selectedZipBaseName = '';
  let sourceMode = 'none'; // 'zip' | 'folder' | 'none'

  function detectSkinRoot(paths, fallbackName = 'CustomSkin') {
    let configInfo = null;
    for (const relRaw of paths) {
      const rel = relRaw.replace(/\\/g, '/');
      const parts = rel.split('/').filter(Boolean);
      const fname = parts[parts.length - 1];
      if (fname && fname.toLowerCase() === 'skinconfig.ini') {
        if (!configInfo || parts.length < configInfo.depth) {
          configInfo = { parts, depth: parts.length };
        }
      }
    }
    if (!configInfo) return null;
    const baseParts = configInfo.parts.slice(0, -1);
    const skinName = baseParts.length > 0 ? baseParts[baseParts.length - 1] : (fallbackName || 'CustomSkin');
    const prefix = baseParts.length > 0 ? baseParts.join('/') + '/' : '';
    return { skinName, prefix };
  }

  function validateSkinCompat(relPaths, skinConfigText) {
    const issues = [];
    const exactSet = new Set(relPaths.map((p) => p.replace(/\\/g, '/')));

    // 1. Exact case check for SkinConfig.ini (Linux MEMFS is case-sensitive)
    if (!exactSet.has('SkinConfig.ini')) {
      issues.push('Missing exact-case "SkinConfig.ini" at skin root (case-sensitive filesystem).');
    } else if (typeof skinConfigText === 'string') {
      let foundVersion = null;
      for (const line of skinConfigText.split(/\r?\n/)) {
        const idx = line.indexOf('=');
        if (idx < 0) continue;
        const k = line.slice(0, idx).trim();
        const v = line.slice(idx + 1).trim();
        if (k !== 'Version') continue;
        const m = /^(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:\.(\d+))?/.exec(v);
        if (m) {
          foundVersion = [
            Number(m[1] || 0),
            Number(m[2] || 0),
            Number(m[3] || 0),
            Number(m[4] || 0),
          ];
        } else {
          foundVersion = null;
        }
      }
      if (!foundVersion) {
        issues.push('SkinConfig.ini is missing a valid "Version=" entry (requires 0.7.0.0 or newer).');
      } else {
        const isOlder = foundVersion[0] < 0
          || (foundVersion[0] === 0 && foundVersion[1] < 7);
        if (isOlder) {
          issues.push(`This skin is for an older OpenTaiko version (Version=${foundVersion.join('.')}). OpenTaiko 0.7.0.28 requires Version 0.7.0.0 or newer.`);
        }
      }
    }

    // 2. OpenTaiko 0.7+ core Lua stages required by CSkin.bIsValid()
    const missingStages = [];
    for (const st of ['_boot', '_title']) {
      const req = `Modules/Stages/${st}/Script.lua`;
      if (!exactSet.has(req)) missingStages.push(req);
    }
    if (missingStages.length > 0) {
      issues.push(`Missing required 0.7+ core stage script(s): ${missingStages.join(', ')}.`);
    }
    return issues;
  }

  function formatCompatError(skinName, issues) {
    return `Cannot load "${skinName}":\n- ${issues.join('\n- ')}\nPlease use a skin made for OpenTaiko 0.7.0.0 or newer.`;
  }

  function resetSelection() {
    selectedFiles = [];
    selectedZipEntries = [];
    selectedZipBaseName = '';
    sourceMode = 'none';
    if (skinZipInput) skinZipInput.value = '';
    if (skinInput) skinInput.value = '';
  }

  function closeModal() {
    if (skinModal) skinModal.classList.remove('open');
    resetSelection();
    if (skinConfirmBtn) skinConfirmBtn.disabled = true;
    if (skinStatusEl) { skinStatusEl.textContent = ''; skinStatusEl.className = ''; }
    canvas.focus();
  }

  function openModal() {
    if (!skinModal) return;
    skinModal.classList.add('open');
    if (skinStatusEl) {
      skinStatusEl.textContent = 'Choose a .zip skin archive or a folder containing SkinConfig.ini (OpenTaiko 0.7.0.0+).';
      skinStatusEl.className = '';
    }
    if (skinConfirmBtn) skinConfirmBtn.disabled = true;
  }

  if (skinCancelBtn) skinCancelBtn.addEventListener('click', closeModal);
  if (skinModal) {
    skinModal.addEventListener('click', (e) => {
      if (e.target === skinModal) closeModal();
    });
  }

  if (skinZipInput) {
    skinZipInput.addEventListener('change', async () => {
      const zipFile = skinZipInput.files && skinZipInput.files[0];
      selectedFiles = [];
      if (skinInput) skinInput.value = '';
      selectedZipEntries = [];
      selectedZipBaseName = '';
      sourceMode = 'none';
      if (!zipFile) {
        if (skinConfirmBtn) skinConfirmBtn.disabled = true;
        if (skinStatusEl) { skinStatusEl.textContent = ''; skinStatusEl.className = ''; }
        return;
      }
      if (skinConfirmBtn) skinConfirmBtn.disabled = true;
      if (skinStatusEl) {
        skinStatusEl.textContent = `Reading ${zipFile.name}...`;
        skinStatusEl.className = '';
      }
      try {
        const buf = await zipFile.arrayBuffer();
        const entries = parseZipEntries(buf);
        const baseName = zipFile.name.replace(/\.zip$/i, '').trim() || 'CustomSkin';
        const detected = detectSkinRoot(entries.map((e) => e.name), baseName);
        if (!detected) {
          if (skinStatusEl) {
            skinStatusEl.textContent = 'SkinConfig.ini not found inside the selected .zip file.';
            skinStatusEl.className = 'err';
          }
          return;
        }
        const { skinName, prefix } = detected;
        const relPaths = entries
          .map((e) => e.name.replace(/\\/g, '/'))
          .filter((p) => !prefix || p.startsWith(prefix))
          .map((p) => (prefix ? p.slice(prefix.length) : p));
        const cfgEntry = entries.find((e) => {
          const p = e.name.replace(/\\/g, '/');
          return (!prefix || p.startsWith(prefix)) && (prefix ? p.slice(prefix.length) : p) === 'SkinConfig.ini';
        });
        let cfgText = null;
        if (cfgEntry) {
          cfgText = new TextDecoder('utf-8').decode(await extractZipEntry(cfgEntry));
        }
        const issues = validateSkinCompat(relPaths, cfgText);
        if (issues.length > 0) {
          if (skinStatusEl) {
            skinStatusEl.textContent = formatCompatError(skinName, issues);
            skinStatusEl.className = 'err';
          }
          return;
        }
        selectedZipEntries = entries;
        selectedZipBaseName = baseName;
        sourceMode = 'zip';
        if (skinConfirmBtn) skinConfirmBtn.disabled = false;
        if (skinStatusEl) {
          skinStatusEl.textContent = `Detected compatible ZIP skin "${skinName}" (${relPaths.length} files). Ready to import.`;
          skinStatusEl.className = 'ok';
        }
      } catch (e) {
        console.error('[skin-upload] zip parse error:', e);
        if (skinStatusEl) {
          skinStatusEl.textContent = `Failed to read ZIP: ${e?.message || e}`;
          skinStatusEl.className = 'err';
        }
      }
    });
  }

  if (skinInput) {
    skinInput.addEventListener('change', async () => {
      selectedZipEntries = [];
      selectedZipBaseName = '';
      if (skinZipInput) skinZipInput.value = '';
      selectedFiles = Array.from(skinInput.files || []);
      sourceMode = 'none';
      if (selectedFiles.length === 0) {
        if (skinConfirmBtn) skinConfirmBtn.disabled = true;
        if (skinStatusEl) { skinStatusEl.textContent = ''; skinStatusEl.className = ''; }
        return;
      }
      const detected = detectSkinRoot(selectedFiles.map((f) => f.webkitRelativePath || f.name));
      if (!detected) {
        if (skinConfirmBtn) skinConfirmBtn.disabled = true;
        if (skinStatusEl) {
          skinStatusEl.textContent = 'SkinConfig.ini not found in selected folder.';
          skinStatusEl.className = 'err';
        }
        return;
      }
      const { skinName, prefix } = detected;
      const relPaths = selectedFiles
        .map((f) => (f.webkitRelativePath || f.name).replace(/\\/g, '/'))
        .filter((p) => !prefix || p.startsWith(prefix))
        .map((p) => (prefix ? p.slice(prefix.length) : p));
      const cfgFile = selectedFiles.find((f) => {
        const p = (f.webkitRelativePath || f.name).replace(/\\/g, '/');
        return (!prefix || p.startsWith(prefix)) && (prefix ? p.slice(prefix.length) : p) === 'SkinConfig.ini';
      });
      let cfgText = null;
      if (cfgFile) {
        cfgText = await cfgFile.text();
      }
      const issues = validateSkinCompat(relPaths, cfgText);
      if (issues.length > 0) {
        if (skinConfirmBtn) skinConfirmBtn.disabled = true;
        if (skinStatusEl) {
          skinStatusEl.textContent = formatCompatError(skinName, issues);
          skinStatusEl.className = 'err';
        }
        return;
      }
      sourceMode = 'folder';
      if (skinConfirmBtn) skinConfirmBtn.disabled = false;
      if (skinStatusEl) {
        skinStatusEl.textContent = `Detected compatible skin "${skinName}" (${relPaths.length} files). Ready to import.`;
        skinStatusEl.className = 'ok';
      }
    });
  }

  if (skinConfirmBtn) {
    skinConfirmBtn.addEventListener('click', async () => {
      const paths = sourceMode === 'zip'
        ? selectedZipEntries.map((e) => e.name)
        : sourceMode === 'folder'
          ? selectedFiles.map((f) => f.webkitRelativePath || f.name)
          : [];
      if (paths.length === 0) return;

      const detected = detectSkinRoot(paths, sourceMode === 'zip' ? selectedZipBaseName : 'CustomSkin');
      if (!detected) return;

      skinConfirmBtn.disabled = true;
      if (skinCancelBtn) skinCancelBtn.disabled = true;
      const { skinName, prefix } = detected;
      const safeSkinName = skinName.replace(/[<>:"/\\|?*]/g, '_').trim() || 'CustomSkin';
      const targetRoot = `${dataRoot}/System/${safeSkinName}`;
      try { FS.mkdirTree(targetRoot); } catch {}

      let written = 0;
      let totalBytes = 0;
      try {
        const totalCount = sourceMode === 'zip' ? selectedZipEntries.length : selectedFiles.length;
        for (let i = 0; i < totalCount; i++) {
          const rawPath = (sourceMode === 'zip'
            ? selectedZipEntries[i].name
            : (selectedFiles[i].webkitRelativePath || selectedFiles[i].name)).replace(/\\/g, '/');
          if (prefix && !rawPath.startsWith(prefix)) continue;
          const rel = prefix ? rawPath.slice(prefix.length) : rawPath;
          if (!rel || rel.endsWith('/')) continue;
          const fullPath = `${targetRoot}/${rel}`;
          const dir = fullPath.slice(0, fullPath.lastIndexOf('/'));
          try { FS.mkdirTree(dir); } catch {}
          const buf = sourceMode === 'zip'
            ? await extractZipEntry(selectedZipEntries[i])
            : new Uint8Array(await selectedFiles[i].arrayBuffer());
          FS.writeFile(fullPath, buf);
          written++;
          totalBytes += buf.byteLength;
          if (written % 25 === 0 || i === totalCount - 1) {
            if (skinStatusEl) {
              skinStatusEl.textContent = `Writing ${written}/${totalCount} files (${(totalBytes / (1024 * 1024)).toFixed(1)} MB)...`;
              skinStatusEl.className = '';
            }
          }
        }
        const res = prog.RefreshAndSelectSkin(safeSkinName);
        console.log('[skin-upload] RefreshAndSelectSkin:', res);
        if (typeof res === 'string' && res.startsWith('OK:')) {
          if (skinStatusEl) {
            skinStatusEl.textContent = `Imported "${safeSkinName}" (${written} files). Exit Settings to apply the new skin.`;
            skinStatusEl.className = 'ok';
          }
          setTimeout(closeModal, 1200);
        } else if (typeof res === 'string' && res.startsWith('ERR:NOT_FOUND(')) {
          if (skinStatusEl) {
            skinStatusEl.textContent = `Skin "${safeSkinName}" was rejected by OpenTaiko 0.7.0.28.\nRequires SkinConfig.ini with Version >= 0.7.0.0 and Modules/Stages/_boot & _title/Script.lua.`;
            skinStatusEl.className = 'err';
          }
        } else {
          if (skinStatusEl) {
            skinStatusEl.textContent = `Import warning: ${res}`;
            skinStatusEl.className = 'err';
          }
        }
      } catch (e) {
        console.error('[skin-upload] error:', e);
        if (skinStatusEl) {
          skinStatusEl.textContent = `Import failed: ${e?.message || e}`;
          skinStatusEl.className = 'err';
        }
      } finally {
        if (skinCancelBtn) skinCancelBtn.disabled = false;
      }
    });
  }

  globalThis.__opentaikoSkinUpload = openModal;
  return { openModal, closeModal };
}

async function boot() {
  try {
    appendBootLog('OpenTaiko WebAssembly Loader', 'log-ok');
    appendBootLog('----------------------------------------', 'log-dim');
    appendBootLog(`[sys] Platform: ${navigator.platform || 'unknown'} | Lang: ${navigator.language || 'unknown'} | Cores: ${navigator.hardwareConcurrency || '?'}`, 'log-dim');
    appendBootLog(`[sys] Viewport: ${window.innerWidth}x${window.innerHeight} | DPR: ${window.devicePixelRatio || 1} | COOP/COEP isolated: ${Boolean(window.crossOriginIsolated)}`, 'log-dim');
    appendBootLog(`[sys] APIs: WebGL2=${typeof WebGL2RenderingContext !== 'undefined'} WebAudio=${typeof (window.AudioContext || window.webkitAudioContext) !== 'undefined'} IndexedDB=${'indexedDB' in window} Gamepad=${typeof navigator.getGamepads === 'function'}`, 'log-dim');
    appendBootLog(`[sys] UA: ${navigator.userAgent}`, 'log-dim');
    appendBootLog('[rt] Loading .NET 10 browser-wasm runtime...', 'log-dim');
    setStatus('Loading .NET 10 runtime...');
    setLoadingProgress('runtime', 2, 'loading dotnet.js');

    const { getAssemblyExports, getConfig, runMain, Module } = await dotnet.withDiagnosticTracing(false).create();
    const config = getConfig();
    const exports = await getAssemblyExports(config.mainAssemblyName);
    const prog = exports.OpenTaiko.Wasm.Program;
    await runMain(config.mainAssemblyName, []);
    appendBootLog(`[rt] .NET runtime started (${config.mainAssemblyName})`, 'log-ok');

    const depsReport = prog.VerifyNativeDeps();
    if (depsEl) depsEl.textContent = depsReport;
    appendBootLog(`[deps] ${depsReport}`, 'log-ok');
    console.log('[boot] VerifyNativeDeps:', depsReport);

    const dataRoot = '/opentaiko';
    try { Module.FS.mkdirTree(dataRoot); } catch {}
    const mountResult = await mountGameData(Module.FS, dataRoot);
    const streamer = mountResult ? mountResult.streamer : null;
    const activeSkinName = mountResult ? mountResult.activeSkinName : DEFAULT_SKIN_NAME;
    const availableSkins = mountResult ? mountResult.availableSkins : [DEFAULT_SKIN_NAME];
    const availableCharacters = mountResult ? mountResult.availableCharacters : [DEFAULT_CHARACTER_NAME];
    const activeCharacters = mountResult ? mountResult.activeCharacters : [DEFAULT_CHARACTER_NAME];
    const availablePuchiChara = mountResult ? mountResult.availablePuchiChara : [];
    let skinSwitching = false;

    // Wire skin upload modal before InitEngine / Config screen can call it
    setupSkinUploadModal(Module.FS, dataRoot, prog);

    // Real browser persistence for Config.ini (localStorage) and Saves.db3 (IndexedDB)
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
          appendBootLog(`[persist] Restored Config.ini (${cfg.length} chars)`, 'log-dim');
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
          const DONCHAN_MIGRATION_KEY = 'opentaiko.defaultSavesMigrated.donchan_v1';
          let skipOldSave = false;
          try {
            if (!localStorage.getItem(DONCHAN_MIGRATION_KEY)) {
              localStorage.setItem(DONCHAN_MIGRATION_KEY, '1');
              const ascii = new TextDecoder('utf-8', { fatal: false }).decode(arr);
              if (!ascii.includes('02 - Don-chan')) {
                skipOldSave = true;
                appendBootLog('[persist] Migrating old Saves.db3 -> default Don-chan save', 'log-ok');
                console.log('[persist] One-time migration: old cached Saves.db3 lacked 02 - Don-chan; using bundled Don-chan Saves.db3');
              }
            }
          } catch {}
          if (!skipOldSave) {
            Module.FS.writeFile(`${dataRoot}/Saves.db3`, arr);
            persistStats.savesRestored = true;
            lastSavesSize = arr.byteLength;
            try { lastSavesMtime = Module.FS.stat(`${dataRoot}/Saves.db3`).mtime.getTime(); } catch {}
            appendBootLog(`[persist] Restored Saves.db3 (${arr.byteLength} bytes)`, 'log-dim');
            console.log(`[persist] Restored Saves.db3 (${arr.byteLength} bytes) from IndexedDB`);
          }
        } else {
          try { localStorage.setItem('opentaiko.defaultSavesMigrated.donchan_v1', '1'); } catch {}
        }
      } catch (e) { persistStats.lastError = String(e); }

      // Restore taiko.asia downloaded songs into Songs/L3 Downloaded Songs/
      try {
        const indexRaw = await new Promise((resolve) => {
          const tx = db.transaction(SAVES_STORE, 'readonly');
          const req = tx.objectStore(SAVES_STORE).get('taiko-asia:index');
          req.onsuccess = () => resolve(req.result || null);
          req.onerror = () => resolve(null);
        });
        const items = Array.isArray(indexRaw) ? indexRaw : [];
        let restoredSongs = 0;
        for (const item of items) {
          if (!item || !item.folder || !item.audioFile) continue;
          const tjaKey = `taiko-asia:file:${item.folder}/main.tja`;
          const audKey = `taiko-asia:file:${item.folder}/${item.audioFile}`;
          const [tjaBuf, audBuf] = await new Promise((resolve) => {
            const tx = db.transaction(SAVES_STORE, 'readonly');
            const store = tx.objectStore(SAVES_STORE);
            const r1 = store.get(tjaKey);
            const r2 = store.get(audKey);
            let v1 = null, v2 = null, done = 0;
            const fin = () => { if (++done === 2) resolve([v1, v2]); };
            r1.onsuccess = () => { v1 = r1.result || null; fin(); };
            r1.onerror = fin;
            r2.onsuccess = () => { v2 = r2.result || null; fin(); };
            r2.onerror = fin;
          });
          if (!tjaBuf || !audBuf) continue;
          const dir = `${dataRoot}/Songs/L3 Downloaded Songs/${item.folder}`;
          try { Module.FS.mkdirTree(dir); } catch {}
          Module.FS.writeFile(`${dir}/main.tja`, tjaBuf instanceof Uint8Array ? tjaBuf : new Uint8Array(tjaBuf));
          Module.FS.writeFile(`${dir}/${item.audioFile}`, audBuf instanceof Uint8Array ? audBuf : new Uint8Array(audBuf));
          restoredSongs++;
        }
        if (restoredSongs > 0) {
          appendBootLog(`[taiko.asia] Restored ${restoredSongs} downloaded song(s)`, 'log-dim');
          console.log(`[taiko.asia] Restored ${restoredSongs} downloaded song(s) from IndexedDB`);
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

    // Native taiko.asia song integration (no custom HTML UI)
    const taikoAsiaByShortId = new Map();
    const taikoAsiaPathsByShortId = new Map(); // shortId -> Set<dir>
    const taikoAsiaHydratedCharts = new Set();
    const taikoAsiaAudioInFlight = new Map();
    const taikoAsiaSongInFlight = new Map();

    function taikoAsiaShortId(id) {
      const safe = String(id || '').replace(/[^A-Za-z0-9_-]/g, '_');
      if (safe.length <= 24) return safe;
      let h = 2166136261;
      for (let i = 0; i < id.length; i++) {
        h ^= id.charCodeAt(i);
        h = Math.imul(h, 16777619);
      }
      return `${safe.slice(0, 14)}_${(h >>> 0).toString(36)}`;
    }

    function taikoAsiaGenreJa(cat) {
      const raw = String(cat || 'Other').trim();
      const k = raw.toLowerCase();
      const map = {
        'pop': 'ポップス',
        'j-pop': 'ポップス',
        'jpop': 'ポップス',
        'pops': 'ポップス',
        'anime': 'アニメ',
        'vocaloid': 'ボーカロイド™曲',
        'variety': 'バラエティ',
        'classic': 'クラシック',
        'classical': 'クラシック',
        'game': 'ゲームミュージック',
        'game music': 'ゲームミュージック',
        'namco': 'ナムコオリジナル',
        'namco original': 'ナムコオリジナル',
        'kids': 'キッズ',
        'other': 'その他',
      };
      return map[k] || raw.replace(/[\\/:*?"<>|]/g, '_') || 'その他';
    }

    function taikoAsiaCourseName(key) {
      const k = String(key || '').toLowerCase();
      if (k === 'easy') return 'Easy';
      if (k === 'normal') return 'Normal';
      if (k === 'hard') return 'Hard';
      if (k === 'oni') return 'Oni';
      if (k === 'edit' || k === 'ura') return 'Edit';
      return null;
    }

    function taikoAsiaMaxStar(courses) {
      let max = 0;
      if (courses && typeof courses === 'object') {
        for (const v of Object.values(courses)) {
          const lv = Number(v && typeof v === 'object' ? (v.level ?? v.stars ?? 0) : v);
          if (Number.isFinite(lv) && lv > max) max = Math.floor(lv);
        }
      }
      if (max < 1) return 1;
      if (max > 10) return 10;
      return max;
    }

    function taikoAsiaEnsureUtf8BomBytes(bytes) {
      if (!(bytes instanceof Uint8Array)) bytes = new Uint8Array(bytes || 0);
      if (bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF) {
        return bytes;
      }
      const out = new Uint8Array(bytes.length + 3);
      out[0] = 0xEF;
      out[1] = 0xBB;
      out[2] = 0xBF;
      out.set(bytes, 3);
      return out;
    }

    function taikoAsiaDecodeTjaBytes(bytes) {
      if (!(bytes instanceof Uint8Array)) bytes = new Uint8Array(bytes || 0);
      const hasBom = bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF;
      const body = hasBom ? bytes.subarray(3) : bytes;
      try {
        return new TextDecoder('utf-8', { fatal: true }).decode(body);
      } catch {
        try {
          return new TextDecoder('shift_jis').decode(body);
        } catch {
          return new TextDecoder('utf-8').decode(body);
        }
      }
    }

    function taikoAsiaBuildStubTja(song, ext) {
      const title = song.title || song.titleJa || song.id;
      const titleJa = song.titleJa || title;
      const subtitle = song.subtitle || song.subtitleJa || '';
      const subtitleJa = song.subtitleJa || subtitle;
      const bpm = song.bpmMax || song.bpmMin || 120;
      const demo = typeof song.preview === 'number' && Number.isFinite(song.preview) ? song.preview : 0;
      const lines = [
        `TITLE:${title}`,
        `TITLEJA:${titleJa}`,
      ];
      if (subtitle) lines.push(`SUBTITLE:--${subtitle}`);
      if (subtitleJa) lines.push(`SUBTITLEJA:--${subtitleJa}`);
      lines.push(
        `BPM:${bpm}`,
        `WAVE:main.${ext}`,
        `DEMOSTART:${demo}`,
        `OFFSET:0`,
        ''
      );
      const courses = song.courses && typeof song.courses === 'object' ? song.courses : {};
      let added = 0;
      for (const [k, v] of Object.entries(courses)) {
        const cn = taikoAsiaCourseName(k);
        if (!cn) continue;
        const lv = Number(v && typeof v === 'object' ? (v.level ?? v.stars ?? 0) : v);
        if (!Number.isFinite(lv) || lv <= 0) continue;
        lines.push(`COURSE:${cn}`, `LEVEL:${Math.floor(lv)}`, '#START', '#END', '');
        added++;
      }
      if (added === 0) {
        lines.push('COURSE:Oni', 'LEVEL:5', '#START', '#END', '');
      }
      return '\uFEFF' + lines.join('\n') + '\n';
    }

    function taikoAsiaNormalizeTja(rawText, song, ext) {
      let text = String(rawText || '').replace(/^\uFEFF/, '').replace(/\r\n/g, '\n');
      const waveLine = `WAVE:main.${ext}`;
      if (/^WAVE\s*:/im.test(text)) {
        text = text.replace(/^WAVE\s*:.*$/gim, waveLine);
      } else {
        text = `${waveLine}\n${text}`;
      }
      if (song && song.titleJa && !/^TITLEJA\s*:/im.test(text)) {
        if (/^TITLE\s*:.*$/im.test(text)) {
          text = text.replace(/^(TITLE\s*:.*)$/im, `$1\nTITLEJA:${song.titleJa}`);
        } else {
          text = `TITLEJA:${song.titleJa}\n${text}`;
        }
      }
      if (song && song.subtitleJa && !/^SUBTITLEJA\s*:/im.test(text)) {
        const subVal = song.subtitleJa.startsWith('--') ? song.subtitleJa : `--${song.subtitleJa}`;
        if (/^SUBTITLE\s*:.*$/im.test(text)) {
          text = text.replace(/^(SUBTITLE\s*:.*)$/im, `$1\nSUBTITLEJA:${subVal}`);
        } else if (/^TITLEJA\s*:.*$/im.test(text)) {
          text = text.replace(/^(TITLEJA\s*:.*)$/im, `$1\nSUBTITLEJA:${subVal}`);
        }
      }
      return '\uFEFF' + text;
    }

    function taikoAsiaExtractShortId(filePath) {
      if (!filePath) return null;
      const m = /(?:^|[\\/])ta-([A-Za-z0-9_-]+)(?:[\\/]|$)/.exec(String(filePath));
      return m ? m[1] : null;
    }

    async function taikoAsiaIdbGet(key) {
      try {
        const db = await openPersistDb();
        if (!db) return null;
        return await new Promise((resolve) => {
          const tx = db.transaction(SAVES_STORE, 'readonly');
          const req = tx.objectStore(SAVES_STORE).get(key);
          req.onsuccess = () => resolve(req.result || null);
          req.onerror = () => resolve(null);
        });
      } catch {
        return null;
      }
    }

    async function taikoAsiaIdbPut(key, val) {
      try {
        const db = await openPersistDb();
        if (!db) return;
        await new Promise((resolve) => {
          const tx = db.transaction(SAVES_STORE, 'readwrite');
          tx.objectStore(SAVES_STORE).put(val, key);
          tx.oncomplete = () => resolve(true);
          tx.onerror = () => resolve(false);
        });
      } catch {}
    }

    function taikoAsiaWriteToAllDirs(shortId, fileName, bytes, fallbackPath) {
      const dirs = taikoAsiaPathsByShortId.get(shortId);
      const written = new Set();
      if (dirs) {
        for (const d of dirs) {
          try {
            Module.FS.mkdirTree(d);
            const full = `${d}/${fileName}`;
            Module.FS.writeFile(full, bytes);
            written.add(full);
          } catch {}
        }
      }
      if (fallbackPath && !written.has(fallbackPath)) {
        try {
          const idx = fallbackPath.lastIndexOf('/');
          if (idx > 0) Module.FS.mkdirTree(fallbackPath.slice(0, idx));
          Module.FS.writeFile(fallbackPath, bytes);
        } catch {}
      }
    }

    globalThis.__taikoAsiaEnsureAudio = async (audioPath) => {
      try {
        if (!audioPath) return false;
        try {
          const st = Module.FS.analyzePath(audioPath);
          if (st.exists && Module.FS.stat(audioPath).size > 0) return true;
        } catch {}
        const shortId = taikoAsiaExtractShortId(audioPath);
        if (!shortId) return false;
        const song = taikoAsiaByShortId.get(shortId);
        if (!song) return false;
        if (taikoAsiaAudioInFlight.has(shortId)) {
          return await taikoAsiaAudioInFlight.get(shortId);
        }
        const task = (async () => {
          const ext = song.musicType || 'ogg';
          const fileName = `main.${ext}`;
          const cached = await taikoAsiaIdbGet(`taiko-asia:audio:${shortId}`);
          if (cached) {
            const bytes = cached instanceof Uint8Array ? cached : new Uint8Array(cached);
            if (bytes.byteLength > 0) {
              taikoAsiaWriteToAllDirs(shortId, fileName, bytes, audioPath);
              return true;
            }
          }
          const url = `/api/taiko-asia/songs/${encodeURIComponent(song.id)}/main.${encodeURIComponent(ext)}`;
          const ctrl = new AbortController();
          const timer = setTimeout(() => ctrl.abort(), 20000);
          let r;
          try {
            r = await fetch(url, { signal: ctrl.signal });
          } finally {
            clearTimeout(timer);
          }
          if (!r.ok) {
            console.warn(`[taiko.asia] Audio fetch HTTP ${r.status}: ${song.id}`);
            return false;
          }
          const bytes = new Uint8Array(await r.arrayBuffer());
          if (bytes.byteLength === 0) return false;
          taikoAsiaWriteToAllDirs(shortId, fileName, bytes, audioPath);
          taikoAsiaIdbPut(`taiko-asia:audio:${shortId}`, bytes);
          return true;
        })();
        taikoAsiaAudioInFlight.set(shortId, task);
        try {
          return await task;
        } finally {
          taikoAsiaAudioInFlight.delete(shortId);
        }
      } catch (e) {
        console.warn('[taiko.asia] __taikoAsiaEnsureAudio error:', e);
        return false;
      }
    };

    function taikoAsiaHasChartNotes(rawText) {
      if (!rawText) return false;
      const lines = String(rawText).split(/\r?\n/);
      let inStart = false;
      for (const raw of lines) {
        const line = raw.replace(/\/\/.*$/, '').trim();
        if (!line) continue;
        const upper = line.toUpperCase();
        if (upper.startsWith('#START')) { inStart = true; continue; }
        if (upper.startsWith('#END')) { inStart = false; continue; }
        if (inStart && !line.startsWith('#') && /[0-9A-Za-z,]/.test(line)) {
          return true;
        }
      }
      return false;
    }

    function taikoAsiaShowToast(msg, isError = false) {
      try {
        if (typeof showSongSearchToast === 'function') {
          showSongSearchToast(msg, isError);
        }
      } catch {}
    }

    globalThis.__taikoAsiaEnsureSong = async (tjaPath) => {
      try {
        if (!tjaPath) return false;
        const shortId = taikoAsiaExtractShortId(tjaPath);
        if (!shortId) return true; // Non-taiko.asia (bundled) song: already local
        const song = taikoAsiaByShortId.get(shortId);
        if (!song) {
          console.warn(`[taiko.asia] Unknown shortId '${shortId}' for path: ${tjaPath}`);
          return false;
        }
        if (taikoAsiaSongInFlight.has(shortId)) {
          return await taikoAsiaSongInFlight.get(shortId);
        }
        const task = (async () => {
          const ext = song.musicType || 'ogg';
          const dir = tjaPath.slice(0, tjaPath.lastIndexOf('/'));
          const audioPath = `${dir}/main.${ext}`;

          const audioPromise = globalThis.__taikoAsiaEnsureAudio(audioPath);

          let tjaOk = false;
          if (taikoAsiaHydratedCharts.has(shortId)) {
            try {
              const st = Module.FS.analyzePath(tjaPath);
              if (st.exists && Module.FS.stat(tjaPath).size > 0) {
                const existing = taikoAsiaDecodeTjaBytes(Module.FS.readFile(tjaPath));
                if (taikoAsiaHasChartNotes(existing)) {
                  tjaOk = true;
                } else {
                  console.warn(`[taiko.asia] Existing MEMFS chart looks empty/stub, re-fetching: ${song.id}`);
                  taikoAsiaHydratedCharts.delete(shortId);
                }
              }
            } catch {}
          }

          if (!tjaOk) {
            const cachedTja = await taikoAsiaIdbGet(`taiko-asia:tja:${shortId}`);
            if (cachedTja) {
              const rawBytes = cachedTja instanceof Uint8Array ? cachedTja : new Uint8Array(cachedTja);
              if (rawBytes.byteLength > 0) {
                const rawText = taikoAsiaDecodeTjaBytes(rawBytes);
                if (taikoAsiaHasChartNotes(rawText)) {
                  const bytes = taikoAsiaEnsureUtf8BomBytes(rawBytes);
                  taikoAsiaWriteToAllDirs(shortId, 'main.tja', bytes, tjaPath);
                  taikoAsiaHydratedCharts.add(shortId);
                  tjaOk = true;
                  console.log(`[taiko.asia] Loaded chart from IDB cache: ${song.id} (${bytes.byteLength} bytes)`);
                } else {
                  console.warn(`[taiko.asia] Ignoring empty/stub cached TJA: ${song.id}`);
                }
              }
            }
          }

          if (!tjaOk) {
            const url = `/api/taiko-asia/songs/${encodeURIComponent(song.id)}/main.tja`;
            console.log(`[taiko.asia] Fetching chart: ${url}`);
            const ctrl = new AbortController();
            const timer = setTimeout(() => ctrl.abort(), 20000);
            let r;
            try {
              r = await fetch(url, { signal: ctrl.signal });
            } finally {
              clearTimeout(timer);
            }
            if (!r.ok) {
              console.warn(`[taiko.asia] TJA fetch HTTP ${r.status}: ${song.id}`);
              taikoAsiaShowToast(`譜面の取得に失敗しました (HTTP ${r.status})`, true);
              await audioPromise;
              return false;
            }
            const rawBytes = new Uint8Array(await r.arrayBuffer());
            if (rawBytes.byteLength === 0) {
              console.warn(`[taiko.asia] Empty TJA payload: ${song.id}`);
              taikoAsiaShowToast('譜面データが空のため読み込めません', true);
              await audioPromise;
              return false;
            }
            const rawText = taikoAsiaDecodeTjaBytes(rawBytes);
            if (!taikoAsiaHasChartNotes(rawText)) {
              console.warn(`[taiko.asia] Downloaded TJA contains no chart notes: ${song.id}`);
              taikoAsiaShowToast('譜面にノーツが見つかりませんでした', true);
              await audioPromise;
              return false;
            }
            const normalized = taikoAsiaNormalizeTja(rawText, song, ext);
            const bytes = new TextEncoder().encode(normalized);
            taikoAsiaWriteToAllDirs(shortId, 'main.tja', bytes, tjaPath);
            taikoAsiaHydratedCharts.add(shortId);
            taikoAsiaIdbPut(`taiko-asia:tja:${shortId}`, bytes);
            console.log(`[taiko.asia] Hydrated chart: ${song.id} (${bytes.byteLength} bytes)`);
            tjaOk = true;
          }

          const audOk = await audioPromise;
          if (!audOk) {
            console.warn(`[taiko.asia] Audio unavailable for ${song.id}, continuing with chart`);
            taikoAsiaShowToast('音源の取得に失敗しました（譜面のみ再生）', true);
          }
          return tjaOk;
        })();
        taikoAsiaSongInFlight.set(shortId, task);
        try {
          return await task;
        } finally {
          taikoAsiaSongInFlight.delete(shortId);
        }
      } catch (e) {
        console.warn('[taiko.asia] __taikoAsiaEnsureSong error:', e);
        taikoAsiaShowToast('楽曲のダウンロードに失敗しました', true);
        return false;
      }
    };

    async function setupTaikoAsiaNativeSongs() {
      const t0 = performance.now();
      let songs = [];
      try {
        const ctrl = new AbortController();
        const timer = setTimeout(() => ctrl.abort(), 15000);
        const r = await fetch('/api/taiko-asia/songs', { signal: ctrl.signal });
        clearTimeout(timer);
        if (!r.ok) throw new Error(`HTTP ${r.status}`);
        const data = await r.json();
        if (Array.isArray(data)) songs = data;
      } catch (e) {
        console.warn('[taiko.asia] Failed to load song catalog:', e);
        appendBootLog(`[taiko.asia] catalog skipped (${e && e.message || e})`, 'log-dim');
        return;
      }
      if (songs.length === 0) return;

      const genreRoot = `${dataRoot}/Songs/TA1 ジャンル別 (taiko.asia)`;
      const diffRoot = `${dataRoot}/Songs/TA2 難易度別 (taiko.asia)`;
      const encoder = new TextEncoder();
      const writeBoxDef = (dir, title, backColor = '#1c2433', foreColor = '#ffffff') => {
        try {
          Module.FS.mkdirTree(dir);
          const content = `\uFEFF#TITLE:${title}\n#GENRE:${title}\n#FORECOLOR:${foreColor}\n#BACKCOLOR:${backColor}\n#BOXEXPLANATION1:taiko.asia オンライン楽曲\n`;
          Module.FS.writeFile(`${dir}/box.def`, encoder.encode(content));
        } catch {}
      };

      writeBoxDef(genreRoot, 'taiko.asia ジャンル別', '#2a1f3d', '#ffffff');
      writeBoxDef(diffRoot, 'taiko.asia 難易度別', '#1f2d3d', '#ffffff');

      const createdGenres = new Set();
      const createdStars = new Set();
      let count = 0;

      for (const song of songs) {
        if (!song || !song.id) continue;
        const shortId = taikoAsiaShortId(song.id);
        const ext = String(song.musicType || 'ogg').toLowerCase().replace(/[^a-z0-9]/g, '') || 'ogg';
        taikoAsiaByShortId.set(shortId, { ...song, musicType: ext });

        const genreJa = taikoAsiaGenreJa(song.category);
        const genreDir = `${genreRoot}/${genreJa}`;
        if (!createdGenres.has(genreJa)) {
          writeBoxDef(genreDir, genreJa, '#2a2240', '#ffffff');
          createdGenres.add(genreJa);
        }

        const star = taikoAsiaMaxStar(song.courses);
        const starLabel = `★${String(star).padStart(2, '0')}`;
        const starDir = `${diffRoot}/${starLabel}`;
        if (!createdStars.has(starLabel)) {
          writeBoxDef(starDir, `難易度 ${starLabel}`, '#1d3247', '#ffffff');
          createdStars.add(starLabel);
        }

        const folderName = `ta-${shortId}`;
        const gSongDir = `${genreDir}/${folderName}`;
        const dSongDir = `${starDir}/${folderName}`;
        let dirs = taikoAsiaPathsByShortId.get(shortId);
        if (!dirs) {
          dirs = new Set();
          taikoAsiaPathsByShortId.set(shortId, dirs);
        }
        dirs.add(gSongDir);
        dirs.add(dSongDir);

        const stubBytes = encoder.encode(taikoAsiaBuildStubTja(song, ext));
        try {
          Module.FS.mkdirTree(gSongDir);
          Module.FS.writeFile(`${gSongDir}/main.tja`, stubBytes);
          Module.FS.mkdirTree(dSongDir);
          Module.FS.writeFile(`${dSongDir}/main.tja`, stubBytes);
          count++;
        } catch {}
      }

      const elapsed = Math.round(performance.now() - t0);
      console.log(`[taiko.asia] Mounted ${count} native stub songs (${createdGenres.size} genres, ${createdStars.size} star folders) in ${elapsed}ms`);
      appendBootLog(`[taiko.asia] ${count} songs mounted (${createdGenres.size} genres / ${createdStars.size} levels)`, 'log-ok');
    }

    await setupTaikoAsiaNativeSongs();

    setStatus('Initializing OpenTaiko WebGL2 engine...');
    appendBootLog('[gl] Initializing WebGL2 + Lua + Web Audio engine...', 'log-dim');
    setLoadingProgress('init', 94, 'starting OpenTaiko');
    const initResult = prog.InitEngine(canvas.width, canvas.height, dataRoot);
    console.log('[boot] InitEngine:', initResult);
    setStatus(initResult === 'OK' ? 'Running (WebGL2 + Web Audio)' : `InitEngine: ${initResult}`, initResult === 'OK' ? 'ok' : 'err');
    if (initResult === 'OK') {
      appendBootLog('[init] InitEngine: OK', 'log-ok');
      setLoadingProgress('ready', 100, 'starting frame loop');
    } else {
      appendBootLog(`[init] ERROR: ${initResult}`, 'log-err');
      setLoadingProgress('error', 100, initResult);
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

    const songSearchModal = document.getElementById('song-search-modal');
    const songSearchForm = document.getElementById('song-search-form');
    const songSearchInput = document.getElementById('song-search-input');
    const songSearchCount = document.getElementById('song-search-count');
    const songSearchClear = document.getElementById('song-search-clear');
    const songSearchCancel = document.getElementById('song-search-cancel');
    const songSearchToast = document.getElementById('song-search-toast');
    let pendingSearchCountPoll = 0;
    let lastSearchQuery = '';
    let searchToastTimer = null;

    function showSongSearchToast(text, isEmpty = false) {
      if (!songSearchToast) return;
      songSearchToast.textContent = text;
      songSearchToast.classList.toggle('empty', !!isEmpty);
      songSearchToast.classList.add('visible');
      if (searchToastTimer) clearTimeout(searchToastTimer);
      searchToastTimer = setTimeout(() => {
        songSearchToast.classList.remove('visible');
      }, 3000);
    }

    function isSongSearchModalOpen() {
      return !!(songSearchModal && songSearchModal.classList.contains('open'));
    }

    function isSongSearchFocused() {
      return isSongSearchModalOpen() || !!(songSearchInput && document.activeElement === songSearchInput);
    }

    function updateSongSearchClearBtn() {
      if (!songSearchClear || !songSearchInput) return;
      songSearchClear.classList.toggle('visible', songSearchInput.value.length > 0);
    }

    function openSongSearchModal() {
      if (!songSearchModal || !songSearchInput) return;
      releaseAllInputs();
      songSearchModal.classList.add('open');
      if (songSearchCount) songSearchCount.textContent = '全曲から検索（Enterで決定 / Escでキャンセル）';
      updateSongSearchClearBtn();
      setTimeout(() => {
        try {
          songSearchInput.focus();
          songSearchInput.select();
        } catch {}
      }, 20);
    }

    function closeSongSearchModal() {
      if (!songSearchModal) return;
      songSearchModal.classList.remove('open');
      if (songSearchInput) songSearchInput.blur();
      canvas.focus();
    }

    function updateSongSearchBarLayout(visible) {
      if (!visible && isSongSearchModalOpen()) {
        closeSongSearchModal();
      }
    }

    function triggerNativeSongSearch(query) {
      const q = String(query || '').trim();
      if (!q) {
        closeSongSearchModal();
        return;
      }
      lastSearchQuery = q;
      if (typeof prog.SearchSongs === 'function') {
        const res = prog.SearchSongs(q);
        console.log(`[search] query="${q}" -> ${res}`);
        pendingSearchCountPoll = 120;
      }
      closeSongSearchModal();
    }

    if (songSearchForm && songSearchInput) {
      songSearchForm.addEventListener('submit', (e) => {
        e.preventDefault();
        triggerNativeSongSearch(songSearchInput.value);
      });
      songSearchInput.addEventListener('input', () => {
        updateSongSearchClearBtn();
      });
      songSearchInput.addEventListener('keydown', (e) => {
        e.stopPropagation();
        if (e.isComposing) return;
        if (e.key === 'Escape') {
          e.preventDefault();
          closeSongSearchModal();
        }
      });
      songSearchInput.addEventListener('keyup', (e) => {
        e.stopPropagation();
      });
      if (songSearchClear) {
        songSearchClear.addEventListener('click', () => {
          songSearchInput.value = '';
          updateSongSearchClearBtn();
          songSearchInput.focus();
        });
      }
      if (songSearchCancel) {
        songSearchCancel.addEventListener('click', () => closeSongSearchModal());
      }
      if (songSearchModal) {
        songSearchModal.addEventListener('click', (e) => {
          if (e.target === songSearchModal) closeSongSearchModal();
        });
      }
    }

    function isModalOpen() {
      return !!(skinModal && skinModal.classList.contains('open')) || isSongSearchModalOpen();
    }

    window.addEventListener('keydown', (e) => {
      if (isModalOpen()) {
        if (e.code === 'Escape' && skinCancelBtn && !skinCancelBtn.disabled) {
          skinCancelBtn.click();
        }
        return;
      }
      if (isSongSearchFocused()) return;
      if (PREVENT_CODES.has(e.code)) e.preventDefault();
      if (e.repeat) return; // Prevent OS key-repeat double hits
      heldKeys.add(e.code);
      prog.OnKeyEvent(e.code, true);
    });
    window.addEventListener('keyup', (e) => {
      if (isModalOpen() || isSongSearchFocused()) return;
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

    // Multi-touch Taiko drum zones using actual 16:9 rendered rect (ignores letterbox/pillarbox bars)
    function touchToCode(clientX, clientY) {
      const rect = getRenderedGameRect();
      if (rect.width <= 0 || rect.height <= 0) return null;
      if (clientX < rect.left || clientX > rect.left + rect.width ||
          clientY < rect.top || clientY > rect.top + rect.height) {
        return null;
      }
      const nx = (clientX - rect.left) / rect.width;
      if (nx < 0.20) return 'KeyD';
      if (nx < 0.50) return 'KeyF';
      if (nx < 0.80) return 'KeyJ';
      return 'KeyK';
    }
    canvas.addEventListener('touchstart', (e) => {
      e.preventDefault();
      if (globalThis.opentaikoAudio) globalThis.opentaikoAudio.resume();
      for (const t of e.changedTouches) {
        const code = touchToCode(t.clientX, t.clientY);
        if (!code) continue;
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

    // Gamepad polling matching OpenTaiko default 1P (D/F/J/K) and 2P (C/B/N/Comma) keys
    const PAD_MAPS = [
      { 0: 'KeyF', 1: 'KeyJ', 2: 'KeyD', 3: 'KeyK', 4: 'KeyD', 5: 'KeyK', 6: 'KeyF', 7: 'KeyJ', 8: 'Escape', 9: 'Enter', 12: 'ArrowUp', 13: 'ArrowDown', 14: 'ArrowLeft', 15: 'ArrowRight' },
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
    window.addEventListener('orientationchange', () => setTimeout(syncCanvasResolution, 150));

    let lastCheckedConfigMtime = lastConfigMtime;
    function triggerSkinSwitch(targetSkinName, alreadyWrittenToConfig = false) {
      if (skinSwitching) return false;
      const match = availableSkins.find((s) => s.toLowerCase() === String(targetSkinName || '').toLowerCase());
      if (!match) {
        console.warn('[skin-switch] Unknown skin:', targetSkinName);
        return false;
      }
      if (match === activeSkinName) return false;
      skinSwitching = true;
      console.log(`[skin-switch] Replacing "${activeSkinName}" -> "${match}" (downloading on reload)...`);
      try {
        const cfgPath = `${dataRoot}/Config.ini`;
        let cfgText = '';
        if (alreadyWrittenToConfig && Module.FS.analyzePath(cfgPath).exists) {
          cfgText = Module.FS.readFile(cfgPath, { encoding: 'utf8' });
        } else {
          try { cfgText = localStorage.getItem(CONFIG_STORAGE_KEY) || ''; } catch {}
          cfgText = replaceSkinPathInConfig(cfgText, match);
          Module.FS.writeFile(cfgPath, cfgText);
        }
        const updated = replaceSkinPathInConfig(cfgText, match);
        localStorage.setItem(CONFIG_STORAGE_KEY, updated);
        localStorage.setItem(DEFAULT_SKIN_MIGRATION_KEY, '1');
      } catch (e) {
        console.error('[skin-switch] persist error:', e);
      }
      try { flushPersistence(true); } catch {}
      if (loadingOverlay) {
        bootOverlayActive = true;
        loadingOverlay.classList.remove('hidden');
      }
      appendBootLog(`[skin] Switching skin: ${activeSkinName} -> ${match}`, 'log-ok');
      appendBootLog(`[skin] Downloading "${match}" and replacing active skin...`, 'log-dim');
      setLoadingProgress('skin', 0, `switching to ${match}`);
      setStatus(`Switching skin to ${match}...`);
      setTimeout(() => {
        const url = new URL(location.href);
        url.searchParams.delete('skin');
        location.replace(url.toString());
      }, 150);
      return true;
    }

    function checkConfigSkinSwitch() {
      if (skinSwitching) return false;
      try {
        const cfgPath = `${dataRoot}/Config.ini`;
        const st = Module.FS.analyzePath(cfgPath);
        if (!st.exists) return false;
        const mt = Module.FS.stat(cfgPath).mtime.getTime();
        if (mt === lastCheckedConfigMtime) return false;
        lastCheckedConfigMtime = mt;
        const text = Module.FS.readFile(cfgPath, { encoding: 'utf8' });
        const selected = parseSkinNameFromConfig(text);
        if (selected && selected.toLowerCase() !== activeSkinName.toLowerCase()) {
          const isManifestSkin = availableSkins.some((s) => s.toLowerCase() === selected.toLowerCase());
          if (isManifestSkin) {
            return triggerSkinSwitch(selected, true);
          }
        }
      } catch {}
      return false;
    }

    window.__opentaiko = {
      depsReport,
      initResult,
      getFrameCount: () => prog.GetFrameCount(),
      getCurrentStage: () => prog.GetCurrentStage(),
      getCurrentStageName: () => (typeof prog.GetCurrentStageName === 'function' ? prog.GetCurrentStageName() : ''),
      searchSongs: (q) => (typeof prog.SearchSongs === 'function' ? prog.SearchSongs(String(q || '')) : 'ERR:MISSING'),
      openSearchModal: () => openSongSearchModal(),
      getRenderedGameRect,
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
      openSkinUploadModal: () => globalThis.__opentaikoSkinUpload && globalThis.__opentaikoSkinUpload(),
      rescanSongs: () => prog.RescanSongs(),
      getDefaultSkin: () => DEFAULT_SKIN_NAME,
      getActiveSkin: () => activeSkinName,
      getAvailableSkins: () => [...availableSkins],
      switchSkin: (skinName) => triggerSkinSwitch(skinName, false),
      getAvailableCharacters: () => [...availableCharacters],
      getLoadedCharacters: () => availableCharacters.filter((c) => streamer && streamer.isCharacterFullyLoaded(c)),
      getAvailablePuchiChara: () => [...availablePuchiChara],
      loadCharacter: async (charaName) => {
        if (!streamer) return false;
        const match = availableCharacters.find((c) => c.toLowerCase() === String(charaName || '').trim().toLowerCase());
        if (!match) {
          console.warn('[chara] Unknown character:', charaName);
          return false;
        }
        const loaded = await streamer.ensureCharacterLoaded(match);
        try {
          const prev = JSON.parse(localStorage.getItem(ACTIVE_CHARACTERS_STORAGE_KEY) || '[]');
          const next = Array.from(new Set([...(Array.isArray(prev) ? prev : []), match]));
          localStorage.setItem(ACTIVE_CHARACTERS_STORAGE_KEY, JSON.stringify(next));
        } catch {}
        if (!activeCharacters.includes(match)) activeCharacters.push(match);
        console.log(`[chara] On-demand loaded "${match}" (${loaded} new files)`);
        return true;
      },
      getMemoryStats: () => ({
        wasmHeapBytes: Module.HEAPU8 ? Module.HEAPU8.byteLength : 0,
        jsHeapUsedMB: performance.memory ? Number((performance.memory.usedJSHeapSize / (1024 * 1024)).toFixed(2)) : null,
      }),
    };

    const maxFrames = Number(new URLSearchParams(location.search).get('maxFrames') || 0);
    let lastStage = '';
    function tick(now) {
      if (skinSwitching) return;
      pollGamepads();
      const t0 = performance.now();
      prog.RenderFrame(now);
      if (checkConfigSkinSwitch()) return;
      const dt = (performance.now() - t0).toFixed(1);
      const fc = prog.GetFrameCount();
      const stage = prog.GetCurrentStage();
      const stageName = (typeof prog.GetCurrentStageName === 'function') ? prog.GetCurrentStageName() : '';
      const inSongSelect = stage === 'SongSelect'
        || stageName === 'regular_song_select'
        || stageName === 'training_song_select'
        || stageName === 'ai_battle_song_select';
      updateSongSearchBarLayout(inSongSelect);
      if (inSongSelect && typeof prog.ConsumeOpenSearchRequest === 'function' && prog.ConsumeOpenSearchRequest()) {
        openSongSearchModal();
      }
      if (pendingSearchCountPoll > 0 && typeof prog.GetLastSearchCount === 'function') {
        const cntStr = prog.GetLastSearchCount();
        if (cntStr !== '') {
          pendingSearchCountPoll = 0;
          const cnt = Number(cntStr);
          if (songSearchCount) {
            songSearchCount.textContent = `${cntStr}曲`;
            songSearchCount.classList.add('visible');
          }
          if (Number.isFinite(cnt) && cnt > 0) {
            showSongSearchToast(`「${lastSearchQuery}」の検索結果: ${cnt}曲`, false);
          } else {
            showSongSearchToast(`「${lastSearchQuery}」に一致する曲が見つかりませんでした`, true);
          }
        } else {
          pendingSearchCountPoll--;
        }
      }
      if (fc >= 1) hideLoadingOverlay();
      let bgText = '';
      if (streamer) {
        const st = streamer.getStats();
        if (st.inFlight > 0 || st.loadedFiles < st.totalFiles) {
          const pct = Math.round((st.loadedFiles / Math.max(1, st.totalFiles)) * 100);
          bgText = ` | bg=${st.loadedFiles}/${st.totalFiles} (${pct}%)`;
        }
      }
      if (statsEl) statsEl.textContent = `frame=${fc} stage=${stage}${stageName ? `(${stageName})` : ''}${bgText}`;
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
    appendBootLog(`[FATAL] ${err?.stack || err}`, 'log-err');
    setStatus(`Fatal: ${err?.message || err}`, 'err');
  }
}

boot();
