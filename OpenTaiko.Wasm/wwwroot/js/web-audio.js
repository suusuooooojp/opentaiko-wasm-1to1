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
    if (bytes.byteLength === 0) {
      console.warn(`[WebAudio] Skipping empty audio buffer: ${key}`);
      return;
    }
    if (this.buffers.has(key) || this.pending.has(key)) return;
    const copy = bytes.slice().buffer;
    const p = this.ctx.decodeAudioData(copy).then((buf) => {
      this.buffers.set(key, buf);
      this.pending.delete(key);
      this.stats.decoded++;
      // Auto-start any voices queued while this key was decoding
      for (const [vid, v] of Array.from(this.voices.entries())) {
        if (v.key === key && v.isPending && !v.stopped) {
          this._startVoiceSource(vid, v, buf);
        }
      }
      return buf;
    }).catch((err) => {
      this.pending.delete(key);
      this.stats.failed++;
      console.warn(`[WebAudio] decodeAudioData failed for ${key} (${bytes.byteLength} bytes):`, err);
      for (const [vid, v] of Array.from(this.voices.entries())) {
        if (v.key === key && v.isPending) {
          console.warn(`[WebAudio] Dropping pending voice ${vid} due to decode failure: ${key}`);
          this.voices.delete(vid);
        }
      }
      return null;
    });
    this.pending.set(key, p);
  },

  _startVoiceSource(voiceId, v, buf) {
    if (!this.ctx || !this.masterGain || v.stopped) return;
    const elapsedSec = v.pendingSince != null ? Math.max(0, this.ctx.currentTime - v.pendingSince) : 0;
    const desiredOffset = v.offsetSec + (v.paused ? 0 : elapsedSec * v.rate);
    const safeOffset = v.loop
      ? (buf.duration > 0 ? (desiredOffset % buf.duration) : 0)
      : Math.max(0, Math.min(Math.max(0, buf.duration - 0.001), desiredOffset));
    v.offsetSec = safeOffset;
    v.isPending = false;
    v.pendingSince = null;
    if (v.paused) return;

    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    src.loop = v.loop;
    src.playbackRate.value = v.rate;
    const gainNode = this.ctx.createGain();
    gainNode.gain.value = v.volume;
    src.connect(gainNode);
    let panner = null;
    if (typeof this.ctx.createStereoPanner === 'function') {
      panner = this.ctx.createStereoPanner();
      panner.pan.value = v.pan;
      gainNode.connect(panner);
      panner.connect(this.masterGain);
    } else {
      gainNode.connect(this.masterGain);
    }
    v.src = src;
    v.gain = gainNode;
    v.panner = panner;
    v.startedAt = this.ctx.currentTime;
    src.onended = () => {
      const cur = this.voices.get(voiceId);
      if (cur && cur.src === src && !cur.paused) this.voices.delete(voiceId);
    };
    src.start(0, safeOffset);
    this.stats.played++;
  },

  playSound(key, volume = 1.0, loop = false, startOffsetSec = 0.0, rate = 1.0, pan = 0.0) {
    if (!this.ctx || !this.masterGain) return -1;
    const buf = this.buffers.get(key);
    const isPending = !buf && this.pending.has(key);
    if (!buf && !isPending) return -1;
    this.resume();
    const voiceId = this.nextVoiceId++;
    const voice = {
      key,
      src: null,
      gain: null,
      panner: null,
      startedAt: this.ctx.currentTime,
      offsetSec: Math.max(0, startOffsetSec || 0),
      loop: !!loop,
      rate: Math.max(0.25, Math.min(4.0, rate || 1.0)),
      paused: false,
      volume: Math.max(0, Math.min(2, volume)),
      pan: Math.max(-1, Math.min(1, pan || 0)),
      isPending,
      pendingSince: isPending ? this.ctx.currentTime : null,
      stopped: false,
    };
    this.voices.set(voiceId, voice);
    if (buf) {
      this._startVoiceSource(voiceId, voice, buf);
    }
    return voiceId;
  },

  stopVoice(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v) return;
    v.stopped = true;
    this.voices.delete(voiceId);
    if (v.src) {
      try { v.src.onended = null; v.src.stop(); v.src.disconnect(); } catch {}
    }
    if (v.gain) { try { v.gain.disconnect(); } catch {} }
    if (v.panner) { try { v.panner.disconnect(); } catch {} }
  },

  pauseVoice(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v || v.paused || !this.ctx) return;
    v.offsetSec = this.getVoicePositionSec(voiceId);
    v.paused = true;
    if (v.src) {
      try { v.src.onended = null; v.src.stop(); v.src.disconnect(); } catch {}
      v.src = null;
    }
  },

  resumeVoice(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v || !v.paused || !this.ctx || !this.masterGain) return;
    v.paused = false;
    if (v.isPending) {
      v.pendingSince = this.ctx.currentTime;
      return;
    }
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
    src.onended = () => { const cur = this.voices.get(voiceId); if (cur && cur.src === src && !cur.paused) this.voices.delete(voiceId); };
    src.start(0, safeOffset);
  },

  setVoiceVolume(voiceId, volume) {
    const v = this.voices.get(voiceId);
    if (!v) return;
    v.volume = Math.max(0, Math.min(2, volume));
    if (v.gain) v.gain.gain.value = v.volume;
  },

  setVoicePan(voiceId, pan) {
    const v = this.voices.get(voiceId);
    if (!v) return;
    v.pan = Math.max(-1, Math.min(1, pan || 0));
    if (v.panner) v.panner.pan.value = v.pan;
  },

  setVoiceRate(voiceId, rate) {
    const v = this.voices.get(voiceId);
    if (!v || !this.ctx) return;
    const newRate = Math.max(0.25, Math.min(4.0, rate || 1.0));
    if (Math.abs(newRate - v.rate) < 1e-6) return;
    // Preserve accurate playback position across rate changes
    if (!v.paused) {
      if (v.isPending) {
        const elapsed = v.pendingSince != null ? Math.max(0, this.ctx.currentTime - v.pendingSince) : 0;
        v.offsetSec = Math.max(0, v.offsetSec + elapsed * v.rate);
        v.pendingSince = this.ctx.currentTime;
      } else {
        v.offsetSec = this.getVoicePositionSec(voiceId);
        v.startedAt = this.ctx.currentTime;
      }
    }
    v.rate = newRate;
    if (v.src && v.src.playbackRate) {
      v.src.playbackRate.value = newRate;
    }
  },

  getVoicePositionSec(voiceId) {
    const v = this.voices.get(voiceId);
    if (!v || !this.ctx) return 0;
    if (v.paused) return v.offsetSec;
    if (v.isPending) {
      const elapsed = v.pendingSince != null ? Math.max(0, this.ctx.currentTime - v.pendingSince) : 0;
      return Math.max(0, v.offsetSec + elapsed * v.rate);
    }
    const buf = this.buffers.get(v.key);
    let pos = v.offsetSec + (this.ctx.currentTime - v.startedAt) * v.rate;
    if (buf && buf.duration > 0) {
      pos = v.loop ? (pos % buf.duration) : Math.min(buf.duration, pos);
    }
    return Math.max(0, pos);
  },

  getSoundDurationMs(key) {
    const buf = this.buffers.get(key);
    return buf ? Math.round(buf.duration * 1000) : 0;
  },

  isVoicePlaying(voiceId) {
    const v = this.voices.get(voiceId);
    return !!v && !v.paused && !v.stopped;
  },

  disposeSound(key) {
    for (const [id, v] of Array.from(this.voices.entries())) {
      if (v.key === key) this.stopVoice(id);
    }
    this.buffers.delete(key);
    this.pending.delete(key);
  },

  disposeByPrefix(prefix) {
    let count = 0;
    for (const key of Array.from(this.buffers.keys())) {
      if (key.startsWith(prefix)) {
        this.disposeSound(key);
        count++;
      }
    }
    return count;
  },

  getTimingDiagnostics() {
    const voices = [];
    for (const [id, v] of this.voices.entries()) {
      voices.push({ id, key: v.key, posSec: Number(this.getVoicePositionSec(id).toFixed(4)), paused: v.paused, rate: v.rate, loop: v.loop });
    }
    return {
      state: this.getState(),
      sampleRate: this.ctx ? this.ctx.sampleRate : 0,
      audioTimeMs: this.ctx ? Number((this.ctx.currentTime * 1000.0).toFixed(2)) : -1,
      baseLatencyMs: this.ctx ? Number(((this.ctx.baseLatency || 0) * 1000.0).toFixed(2)) : 0,
      outputLatencyMs: this.ctx ? Number(((this.ctx.outputLatency || 0) * 1000.0).toFixed(2)) : 0,
      activeVoices: this.voices.size,
      voices,
    };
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
