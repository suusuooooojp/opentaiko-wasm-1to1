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
      'Modules/ROActivities/results_regular/',
      'Modules/ROActivities/results_dan/',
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
          sub.startsWith('Modules/ROActivities/results_regular/') ||
          sub.startsWith('Modules/ROActivities/results_dan/') ||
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

    function setupTaikoAsiaModal() {
      const openBtn = document.getElementById('taiko-asia-btn');
      const modal = document.getElementById('taiko-asia-modal');
      const closeBtn = document.getElementById('ta-close-btn');
      const searchInput = document.getElementById('ta-search');
      const categorySel = document.getElementById('ta-category');
      const savedOnlyCb = document.getElementById('ta-saved-only');
      const countEl = document.getElementById('ta-count');
      const listEl = document.getElementById('ta-list');
      const previewAudio = document.getElementById('ta-preview-audio');
      const previewToggle = document.getElementById('ta-preview-toggle');
      const previewLabel = document.getElementById('ta-preview-label');
      const previewVol = document.getElementById('ta-preview-vol');
      const statusEl = document.getElementById('ta-status');
      const reloadBtn = document.getElementById('ta-reload-btn');
      if (!modal || !listEl || !previewAudio) return;

      let songs = null;
      let loadingSongs = false;
      let filtered = [];
      let renderLimit = 100;
      let selectedId = null;
      let downloadingId = null;
      let pendingReload = false;
      const savedMap = new Map(); // songId -> { id, folder, audioFile, title }

      previewAudio.volume = Number(previewVol ? previewVol.value : 0.65);

      function setTaStatus(msg, cls = '') {
        if (!statusEl) return;
        statusEl.textContent = msg;
        statusEl.className = cls;
      }

      function stopPreview() {
        try { previewAudio.pause(); } catch {}
        if (previewToggle) previewToggle.textContent = '▶ 試聴';
      }

      function folderForSong(id) {
        const shortId = String(id).replace(/[^A-Za-z0-9_-]/g, '').slice(0, 24) || 'song';
        return `taiko-asia-${shortId}`;
      }

      function rewriteTjaWave(tjaText, audioFile, song) {
        let text = tjaText.replace(/^\uFEFF/, '');
        const hasWave = /^WAVE\s*:/im.test(text);
        if (hasWave) {
          text = text.replace(/^WAVE\s*:.*$/im, `WAVE:${audioFile}`);
        } else {
          text = `WAVE:${audioFile}\n${text}`;
        }
        if (song.titleJa && !/^TITLEJA\s*:/im.test(text)) {
          if (/^TITLE\s*:/im.test(text)) {
            text = text.replace(/^(TITLE\s*:.*)$/im, `$1\nTITLEJA:${song.titleJa}`);
          } else {
            text = `TITLEJA:${song.titleJa}\n${text}`;
          }
        }
        if (song.subtitleJa && !/^SUBTITLEJA\s*:/im.test(text)) {
          if (/^SUBTITLE\s*:/im.test(text)) {
            text = text.replace(/^(SUBTITLE\s*:.*)$/im, `$1\nSUBTITLEJA:${song.subtitleJa}`);
          }
        }
        return text;
      }

      async function loadSavedIndex() {
        const db = await openPersistDb();
        if (!db) return;
        try {
          const items = await new Promise((resolve) => {
            const tx = db.transaction(SAVES_STORE, 'readonly');
            const req = tx.objectStore(SAVES_STORE).get('taiko-asia:index');
            req.onsuccess = () => resolve(req.result || []);
            req.onerror = () => resolve([]);
          });
          savedMap.clear();
          if (Array.isArray(items)) {
            for (const it of items) {
              if (it && it.id && it.folder) savedMap.set(it.id, it);
            }
          }
        } catch {}
      }

      async function saveIndexToDb() {
        const db = await openPersistDb();
        if (!db) return;
        const arr = Array.from(savedMap.values());
        await new Promise((resolve) => {
          const tx = db.transaction(SAVES_STORE, 'readwrite');
          tx.objectStore(SAVES_STORE).put(arr, 'taiko-asia:index');
          tx.oncomplete = () => resolve(true);
          tx.onerror = () => resolve(false);
        });
      }

      async function fetchBytesWithProgress(url, label) {
        const r = await fetch(url);
        if (!r.ok) throw new Error(`${label} HTTP ${r.status}`);
        const total = Number(r.headers.get('content-length') || 0);
        if (!r.body) {
          return new Uint8Array(await r.arrayBuffer());
        }
        const reader = r.body.getReader();
        const chunks = [];
        let got = 0;
        while (true) {
          const { done, value } = await reader.read();
          if (done) break;
          chunks.push(value);
          got += value.byteLength;
          if (total > 0) {
            const pct = Math.min(100, Math.round((got / total) * 100));
            setTaStatus(`${label} ダウンロード中... ${pct}% (${(got / 1048576).toFixed(2)} / ${(total / 1048576).toFixed(2)} MB)`);
          } else {
            setTaStatus(`${label} ダウンロード中... ${(got / 1048576).toFixed(2)} MB`);
          }
        }
        const out = new Uint8Array(got);
        let offset = 0;
        for (const c of chunks) {
          out.set(c, offset);
          offset += c.byteLength;
        }
        return out;
      }

      function playPreview(song) {
        const displayTitle = song.titleJa || song.title;
        const ext = song.musicType || 'ogg';
        const url = `/api/taiko-asia/songs/${encodeURIComponent(song.id)}/main.${encodeURIComponent(ext)}`;
        selectedId = song.id;
        if (previewLabel) previewLabel.textContent = `♪ ${displayTitle}`;
        if (previewToggle) previewToggle.disabled = false;

        // Re-highlight selected row
        for (const el of listEl.querySelectorAll('.ta-row.selected')) {
          el.classList.remove('selected');
        }
        const activeRow = listEl.querySelector(`.ta-row[data-id="${CSS.escape(song.id)}"]`);
        if (activeRow) activeRow.classList.add('selected');

        const startSec = Number(song.preview || 0);
        const onMeta = () => {
          previewAudio.removeEventListener('loadedmetadata', onMeta);
          if (startSec > 0 && Number.isFinite(previewAudio.duration) && startSec < previewAudio.duration) {
            try { previewAudio.currentTime = startSec; } catch {}
          }
        };
        try { previewAudio.pause(); } catch {}
        previewAudio.removeEventListener('loadedmetadata', onMeta);
        previewAudio.addEventListener('loadedmetadata', onMeta);
        previewAudio.src = url;
        previewAudio.volume = Number(previewVol ? previewVol.value : 0.65);
        previewAudio.play().then(() => {
          if (previewToggle) previewToggle.textContent = '⏸ 停止';
          setTaStatus(`♪ 試聴中: ${displayTitle}`);
        }).catch((e) => {
          if (previewToggle) previewToggle.textContent = '▶ 試聴';
          setTaStatus(`試聴再生エラー: ${e && e.message || e}`, 'err');
        });
      }

      async function downloadSong(song) {
        if (downloadingId) return;
        downloadingId = song.id;
        stopPreview();
        renderList();
        const displayTitle = song.titleJa || song.title;
        const ext = song.musicType || 'ogg';
        const audioFile = `main.${ext}`;
        const folder = folderForSong(song.id);
        const baseUrl = `/api/taiko-asia/songs/${encodeURIComponent(song.id)}`;

        try {
          setTaStatus(`譜面を取得中: ${displayTitle}...`);
          const tjaRes = await fetch(`${baseUrl}/main.tja`);
          if (!tjaRes.ok) throw new Error(`main.tja HTTP ${tjaRes.status}`);
          const rawTja = await tjaRes.text();
          const fixedTja = rewriteTjaWave(rawTja, audioFile, song);
          const tjaBytes = new TextEncoder().encode(fixedTja);

          const audioBytes = await fetchBytesWithProgress(`${baseUrl}/${audioFile}`, '音源');

          // Write into MEMFS right away
          const dir = `${dataRoot}/Songs/L3 Downloaded Songs/${folder}`;
          try { Module.FS.mkdirTree(dir); } catch {}
          Module.FS.writeFile(`${dir}/main.tja`, tjaBytes);
          Module.FS.writeFile(`${dir}/${audioFile}`, audioBytes);

          // Persist in IndexedDB so it appears in L3 Downloaded Songs after reload
          const db = await openPersistDb();
          if (db) {
            await new Promise((resolve, reject) => {
              const tx = db.transaction(SAVES_STORE, 'readwrite');
              const store = tx.objectStore(SAVES_STORE);
              store.put(tjaBytes, `taiko-asia:file:${folder}/main.tja`);
              store.put(audioBytes, `taiko-asia:file:${folder}/${audioFile}`);
              tx.oncomplete = () => resolve(true);
              tx.onerror = () => reject(tx.error || new Error('IndexedDB write failed'));
            });
          }

          savedMap.set(song.id, {
            id: song.id,
            folder,
            audioFile,
            title: displayTitle,
            savedAt: Date.now(),
          });
          await saveIndexToDb();

          pendingReload = true;
          if (reloadBtn) reloadBtn.classList.add('show');
          setTaStatus(`✓ 保存完了: ${displayTitle}（「ダウンロード楽曲」に反映するには再読み込みしてください）`, 'ok');
        } catch (e) {
          setTaStatus(`ダウンロード失敗: ${e && e.message || e}`, 'err');
        } finally {
          downloadingId = null;
          renderList();
        }
      }

      async function deleteSong(song) {
        const entry = savedMap.get(song.id);
        if (!entry) return;
        const db = await openPersistDb();
        if (db) {
          await new Promise((resolve) => {
            const tx = db.transaction(SAVES_STORE, 'readwrite');
            const store = tx.objectStore(SAVES_STORE);
            store.delete(`taiko-asia:file:${entry.folder}/main.tja`);
            store.delete(`taiko-asia:file:${entry.folder}/${entry.audioFile}`);
            tx.oncomplete = () => resolve(true);
            tx.onerror = () => resolve(false);
          });
        }
        savedMap.delete(song.id);
        await saveIndexToDb();
        setTaStatus(`削除しました: ${song.titleJa || song.title}`);
        applyFilter();
      }

      function formatBpm(s) {
        const a = Math.round(s.bpmMin || 0);
        const b = Math.round(s.bpmMax || 0);
        if (!a && !b) return '';
        return a === b ? `BPM ${a}` : `BPM ${a}-${b}`;
      }

      function renderList() {
        listEl.textContent = '';
        if (!songs) return;
        const show = filtered.slice(0, renderLimit);
        const frag = document.createDocumentFragment();
        const diffMeta = [
          ['easy', '易'],
          ['normal', '普'],
          ['hard', '難'],
          ['oni', '鬼'],
          ['ura', '裏'],
        ];

        for (const s of show) {
          const row = document.createElement('div');
          row.className = 'ta-row' + (s.id === selectedId ? ' selected' : '');
          row.dataset.id = s.id;

          const meta = document.createElement('div');
          meta.className = 'ta-meta';

          const titleEl = document.createElement('div');
          titleEl.className = 'ta-title';
          titleEl.textContent = s.titleJa || s.title;
          meta.appendChild(titleEl);

          const subText = s.subtitleJa || s.subtitle || (s.titleJa && s.title !== s.titleJa ? s.title : '');
          if (subText) {
            const subEl = document.createElement('div');
            subEl.className = 'ta-sub';
            subEl.textContent = subText;
            meta.appendChild(subEl);
          }

          const badges = document.createElement('div');
          badges.className = 'ta-badges';
          if (s.category) {
            const b = document.createElement('span');
            b.className = 'ta-badge';
            b.textContent = s.category;
            badges.appendChild(b);
          }
          const bpmStr = formatBpm(s);
          if (bpmStr) {
            const b = document.createElement('span');
            b.className = 'ta-badge';
            b.textContent = bpmStr;
            badges.appendChild(b);
          }
          for (const [k, label] of diffMeta) {
            const c = s.courses && s.courses[k];
            if (c && c.stars) {
              const b = document.createElement('span');
              b.className = `ta-badge ${k}`;
              b.textContent = `${label}★${c.stars}`;
              badges.appendChild(b);
            }
          }
          meta.appendChild(badges);

          const actions = document.createElement('div');
          actions.className = 'ta-actions';
          const isSaved = savedMap.has(s.id);
          const isBusy = downloadingId === s.id;

          const playBtn = document.createElement('button');
          playBtn.type = 'button';
          playBtn.className = 'ta-btn ' + (isSaved ? 'saved' : 'play');
          playBtn.disabled = Boolean(downloadingId);
          playBtn.textContent = isBusy ? '取得中...' : (isSaved ? '✓ 保存済み' : 'プレイ');
          playBtn.addEventListener('click', (ev) => {
            ev.stopPropagation();
            downloadSong(s);
          });
          actions.appendChild(playBtn);

          if (isSaved) {
            const delBtn = document.createElement('button');
            delBtn.type = 'button';
            delBtn.className = 'ta-btn del';
            delBtn.title = '削除';
            delBtn.textContent = '🗑';
            delBtn.addEventListener('click', (ev) => {
              ev.stopPropagation();
              deleteSong(s);
            });
            actions.appendChild(delBtn);
          }

          row.appendChild(meta);
          row.appendChild(actions);
          row.addEventListener('click', () => playPreview(s));
          frag.appendChild(row);
        }

        if (filtered.length > renderLimit) {
          const moreBtn = document.createElement('button');
          moreBtn.id = 'ta-more-btn';
          moreBtn.type = 'button';
          moreBtn.textContent = `さらに表示（残り ${filtered.length - renderLimit} 曲）`;
          moreBtn.addEventListener('click', () => {
            renderLimit += 100;
            renderList();
          });
          frag.appendChild(moreBtn);
        }

        listEl.appendChild(frag);
        if (countEl) {
          countEl.textContent = `${filtered.length} / ${songs.length} 曲（保存済み: ${savedMap.size} 曲）`;
        }
      }

      function applyFilter() {
        if (!songs) return;
        const q = (searchInput ? searchInput.value : '').trim().toLowerCase();
        const cat = categorySel ? categorySel.value : '';
        const savedOnly = Boolean(savedOnlyCb && savedOnlyCb.checked);
        renderLimit = 100;
        filtered = songs.filter((s) => {
          if (savedOnly && !savedMap.has(s.id)) return false;
          if (cat && s.category !== cat) return false;
          if (!q) return true;
          const hay = `${s.titleJa} ${s.title} ${s.subtitleJa} ${s.subtitle} ${s.category}`.toLowerCase();
          return hay.includes(q);
        });
        renderList();
      }

      async function ensureSongsLoaded() {
        if (songs || loadingSongs) return;
        loadingSongs = true;
        if (countEl) countEl.textContent = 'taiko.asia から曲一覧を取得中...';
        try {
          await loadSavedIndex();
          const r = await fetch('/api/taiko-asia/songs');
          if (!r.ok) throw new Error(`HTTP ${r.status}`);
          songs = await r.json();
          // Populate category dropdown
          const cats = Array.from(new Set(songs.map((s) => s.category).filter(Boolean))).sort();
          if (categorySel) {
            for (const c of cats) {
              const opt = document.createElement('option');
              opt.value = c;
              opt.textContent = c;
              categorySel.appendChild(opt);
            }
          }
          applyFilter();
        } catch (e) {
          if (countEl) countEl.textContent = '取得に失敗しました';
          setTaStatus(`曲一覧の取得エラー: ${e && e.message || e}`, 'err');
        } finally {
          loadingSongs = false;
        }
      }

      function openModal() {
        releaseAllInputs();
        modal.classList.add('open');
        ensureSongsLoaded();
      }

      function closeModal() {
        stopPreview();
        modal.classList.remove('open');
      }

      globalThis.__opentaikoTaikoAsiaOpen = openModal;
      globalThis.__opentaikoTaikoAsiaClose = closeModal;

      if (openBtn) openBtn.addEventListener('click', openModal);
      if (closeBtn) closeBtn.addEventListener('click', closeModal);
      modal.addEventListener('click', (ev) => {
        if (ev.target === modal) closeModal();
      });
      if (searchInput) {
        let timer = null;
        searchInput.addEventListener('input', () => {
          clearTimeout(timer);
          timer = setTimeout(applyFilter, 120);
        });
      }
      if (categorySel) categorySel.addEventListener('change', applyFilter);
      if (savedOnlyCb) savedOnlyCb.addEventListener('change', applyFilter);
      if (previewVol) {
        previewVol.addEventListener('input', () => {
          previewAudio.volume = Number(previewVol.value);
        });
      }
      if (previewToggle) {
        previewToggle.addEventListener('click', () => {
          if (!previewAudio.src) return;
          if (previewAudio.paused) {
            previewAudio.play().then(() => { previewToggle.textContent = '⏸ 停止'; }).catch(() => {});
          } else {
            stopPreview();
          }
        });
      }
      previewAudio.addEventListener('ended', () => {
        if (previewToggle) previewToggle.textContent = '▶ 試聴';
      });
      if (reloadBtn) {
        reloadBtn.addEventListener('click', () => {
          stopPreview();
          location.reload();
        });
      }
      // Show reload button if user saved a song
      if (pendingReload && reloadBtn) reloadBtn.classList.add('show');
    }

    setupTaikoAsiaModal();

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

    function isModalOpen() {
      const taModal = document.getElementById('taiko-asia-modal');
      return (skinModal && skinModal.classList.contains('open')) || (taModal && taModal.classList.contains('open'));
    }

    window.addEventListener('keydown', (e) => {
      if (isModalOpen()) {
        if (e.code === 'Escape') {
          const taModal = document.getElementById('taiko-asia-modal');
          if (taModal && taModal.classList.contains('open') && globalThis.__opentaikoTaikoAsiaClose) {
            globalThis.__opentaikoTaikoAsiaClose();
          } else if (skinCancelBtn && !skinCancelBtn.disabled) {
            skinCancelBtn.click();
          }
        }
        return;
      }
      if (PREVENT_CODES.has(e.code)) e.preventDefault();
      if (e.repeat) return; // Prevent OS key-repeat double hits
      heldKeys.add(e.code);
      prog.OnKeyEvent(e.code, true);
    });
    window.addEventListener('keyup', (e) => {
      if (isModalOpen()) return;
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
      openTaikoAsiaModal: () => globalThis.__opentaikoTaikoAsiaOpen && globalThis.__opentaikoTaikoAsiaOpen(),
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
      if (fc >= 1) hideLoadingOverlay();
      let bgText = '';
      if (streamer) {
        const st = streamer.getStats();
        if (st.inFlight > 0 || st.loadedFiles < st.totalFiles) {
          const pct = Math.round((st.loadedFiles / Math.max(1, st.totalFiles)) * 100);
          bgText = ` | bg=${st.loadedFiles}/${st.totalFiles} (${pct}%)`;
        }
      }
      if (statsEl) statsEl.textContent = `frame=${fc} stage=${stage}${bgText}`;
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
