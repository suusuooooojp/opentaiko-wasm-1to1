// Web Audio API bridge for OpenTaiko.Wasm
globalThis.opentaikoAudio = {
  ctx: null,
  masterGain: null,
  buffers: new Map(),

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
      console.log(`[WebAudio] AudioContext initialized (state=${this.ctx.state}, sampleRate=${this.ctx.sampleRate})`);
      return true;
    } catch (err) {
      console.warn('[WebAudio] Init failed:', err);
      return false;
    }
  },

  resume() {
    if (this.ctx && this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
  },

  close() {
    if (this.ctx) {
      this.ctx.close().catch(() => {});
      this.ctx = null;
      this.masterGain = null;
      this.buffers.clear();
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
    const copy = bytes.slice().buffer;
    this.ctx.decodeAudioData(copy).then((buf) => {
      this.buffers.set(key, buf);
    }).catch(() => {});
  }
};
