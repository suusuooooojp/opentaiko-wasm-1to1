// Web Audio API bridge for OpenTaiko.Wasm (Checkpoint 11 foundation)
// Supports decoded AudioBuffer cache, multi-voice mixing, volume, playback rate,
// pause/resume, seek, loop, output latency reporting, and user-gesture unlock.
globalThis.opentaikoAudio = {
  ctx: null,
  masterGain: null,
  buffers: new Map(),
  pending: new Map(),
  voices: new Map(),
  nextVoiceId: 1,
  unlockBound: false,
  stats: { decoded: 0, played: 0, failed: 0 },

  init() {
    try {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (!AudioCtx) return false;
      if (!this.ctx) {
        this.ctx = new AudioCtx({ latencyHint: 'interactive' });
        this.masterGain = this.ctx.createGain();
        this.masterGain.gain.value = 1.0;
        this.masterGain.connect(this.ctx.destination);
      }
      this.bindUnlockGestures();
      console.log(`[WebAudio] AudioContext initialized (state=${this.ctx.state}, sampleRate=${this.ctx.sampleRate})`);
      return true;
    } catch (err) {
      console.warn('[WebAudio] Init failed:', err);
      return false;
    }
  },

  bindUnlockGestures() {
    if (this.unlockBound) return;
    this.unlockBound = true;
    const unlock = () => {
      if (this.ctx && this.ctx.state === 'suspended') {
        this.ctx.resume().then(() => {
          console.log(`[WebAudio] AudioContext resumed via user gesture (state=${this.ctx.state})`);
        }).catch(() => {});
      }
    };
    window.addEventListener('pointerdown', unlock, { passive: true });
    window.addEventListener('touchstart', unlock, { passive: true });
    window.addEventListener('keydown', unlock, { passive: true });
  },

  resume() {
    if (this.ctx && this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
  },

  getState() {
    return this.ctx ? this.ctx.state : 'unavailable';
  },

  close() {
    if (this.ctx) {
      for (const id of Array.from(this.voices.keys())) this.stopVoice(id);
      this.ctx.close().catch(() => {});
      this.ctx = null;
      this.masterGain = null;
      this.buffers.clear();
      this.pending.clear();
    }
  },

  setMasterGain(gain) {
    if (this.masterGain) {
      this.masterGain.gain.value = Math.max(0, Math.min(1, gain));
    }
  },

  getCurrentTimeMs() {
    return this.ctx ? this.ctx.currentTime * 1000.0 : -1;
  },

  getOutputLatencyMs() {
    if (!this.ctx) return 0;
    const lat = (this.ctx.outputLatency || this.ctx.baseLatency || 0);
    return Math.round(lat * 1000);
  },

  preloadSound(key, bytes) {
    if (!this.ctx || !bytes) return;
    if (this.buffers.has(key) || this.pending.has(key)) return;
    const copy = bytes.slice().buffer;
    const p = this.ctx.decodeAudioData(copy).then((buf) => {
      this.buffers.set(key, buf);
      this.pending.delete(key);
      this.stats.decoded++;
      return buf;
    }).catch(() => {
      this.pending.delete(key);
      this.stats.failed++;
      return null;
    });
    this.pending.set(key, p);
  },

  playSound(key, volume = 1.0, loop = false, startOffsetSec = 0.0, rate = 1.0) {
    if (!this.ctx || !this.masterGain) return -1;
    const buf = this.buffers.get(key);
    if (!buf) return -1;
    this.resume();
    const voiceId = this.nextVoiceId++;
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    src.loop = !!loop;
    src.playbackRate.value = Math.max(0.25, Math.min(4.0, rate || 1.0));
    const gainNode = this.ctx.createGain();
    gainNode.gain.value = Math.max(0, Math.min(2, volume));
    src.connect(gainNode);
    gainNode.connect(this.masterGain);
    const safeOffset = Math.max(0, Math.min(buf.duration - 0.001, startOffsetSec || 0));
    const voice = { key, src, gain: gainNode, startedAt: this.ctx.currentTime, offsetSec: safeOffset, loop: !!loop, rate: src.playbackRate.value, paused: false, volume: gainNode.gain.value };
    this.voices.set(voiceId, voice);
    src.onended = () => { const cur = this.voices.get(voiceId); if (cur && cur.src === src && !cur.paused) this.voices.delete(voiceId); };
    src.start(0, safeOffset);
    this.stats.played++;
    return voiceId;
  },

  stopVoice(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v) return;
    this.voices.delete(voiceId);
    try { v.src.onended = null; v.src.stop(); v.src.disconnect(); } catch {}
    try { v.gain.disconnect(); } catch {}
  },

  pauseVoice(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v || v.paused || !this.ctx) return;
    v.offsetSec = this.getVoicePositionSec(voiceId);
    v.paused = true;
    try { v.src.onended = null; v.src.stop(); v.src.disconnect(); } catch {}
  },

  resumeVoice(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v || !v.paused || !this.ctx || !this.masterGain) return;
    const buf = this.buffers.get(v.key);
    if (!buf) return;
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    src.loop = v.loop;
    src.playbackRate.value = v.rate;
    src.connect(v.gain);
    const safeOffset = v.loop ? (v.offsetSec % buf.duration) : Math.max(0, Math.min(buf.duration - 0.001, v.offsetSec));
    v.src = src;
    v.startedAt = this.ctx.currentTime;
    v.paused = false;
    src.onended = () => { const cur = this.voices.get(voiceId); if (cur && cur.src === src && !cur.paused) this.voices.delete(voiceId); };
    src.start(0, safeOffset);
  },

  setVoiceVolume(voiceId, volume) {
    const v = this.voices.get(voiceId);
    if (!v) return;
    v.volume = Math.max(0, Math.min(2, volume));
    v.gain.gain.value = v.volume;
  },

  getVoicePositionSec(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v || !this.ctx) return 0;
    if (v.paused) return v.offsetSec;
    const buf = this.buffers.get(v.key);
    let pos = v.offsetSec + (this.ctx.currentTime - v.startedAt) * v.rate;
    if (buf && v.loop && buf.duration > 0) pos = pos % buf.duration;
    return Math.max(0, pos);
  },

  getSoundDurationMs(key) {
    const buf = this.buffers.get(key);
    return buf ? Math.round(buf.duration * 1000) : 0;
  },

  isVoicePlaying(voiceId) {
    const v = this.voices.get(voiceId);
    return !!v && !v.paused;
  },

  disposeSound(key) {
    for (const [id, v] of Array.from(this.voices.entries())) {
      if (v.key === key) this.stopVoice(id);
    }
    this.buffers.delete(key);
    this.pending.delete(key);
  },

  getStats() {
    return {
      state: this.getState(),
      sampleRate: this.ctx ? this.ctx.sampleRate : 0,
      cachedBuffers: this.buffers.size,
      activeVoices: this.voices.size,
      ...this.stats,
    };
  },
};
