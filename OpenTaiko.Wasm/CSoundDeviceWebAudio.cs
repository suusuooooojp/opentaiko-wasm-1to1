using System.Runtime.InteropServices.JavaScript;
using FDK;
using ManagedBass;

namespace OpenTaiko.Wasm;

/// <summary>
/// Browser Web Audio API implementation of FDK's ISoundDevice and CSound.IBrowserSoundBackend.
/// Synchronizes master volume, per-voice playback, pause/resume, seek, and device timing directly with Web Audio AudioContext.
/// </summary>
[System.Runtime.Versioning.SupportedOSPlatform("browser")]
internal sealed partial class CSoundDeviceWebAudio : ISoundDevice, CSound.IBrowserSoundBackend {
	private int _masterVolume = 100;
	private bool _disposed;

	public CSoundDeviceWebAudio() {
		SystemTimer = new CTimer(CTimer.TimerType.GameTimeReal);
		InitAudioContext();
		CSound.BrowserBackend = this;
	}

	public ESoundDeviceType SoundDeviceType => ESoundDeviceType.Bass;

	public int nMasterVolume {
		get => _masterVolume;
		set {
			_masterVolume = Math.Clamp(value, 0, 100);
			try { SetMasterGain(_masterVolume / 100.0); } catch { }
		}
	}

	public long OutputDelay => GetOutputLatencyMs();
	public long BufferSize => 0;
	public long ElapsedTimeMs => (long)dbElapsedTimeMs;
	public double dbElapsedTimeMs {
		get {
			double t = GetCurrentTimeMs();
			return t >= 0 ? t : SystemTimer.SystemTimeMs_Double;
		}
	}
	public long UpdateSystemTimeMs => SystemTimer.SystemTimeMs;
	public double dbUpdateSystemTimeMs => SystemTimer.SystemTimeMs_Double;
	public CTimer SystemTimer { get; }
	public long nBytesPerSec => 48000 * 4;

	public void tCreateSound(string strFileName, CSound sound) {
		sound.FileName = strFileName;
		try {
			if (File.Exists(strFileName)) {
				byte[] data = File.ReadAllBytes(strFileName);
				PreloadSound(strFileName, data);
			}
		} catch (Exception ex) {
			Console.WriteLine($"[WebAudio] Preload failed for {strFileName}: {ex.Message}");
		}
	}

	public void tCreateUserSound(int frequency, int channels, double durationSeconds, StreamProcedure proc, CSound sound) {
		// Video audio streams are disabled when FFmpeg is unavailable in browser-wasm.
	}

	// CSound.IBrowserSoundBackend implementation
	int CSound.IBrowserSoundBackend.Play(string key, double volume, bool loop, double startOffsetSec, double rate, double pan)
		=> PlaySoundJs(key, volume, loop, startOffsetSec, rate, pan);

	void CSound.IBrowserSoundBackend.Stop(int voiceId) => StopVoiceJs(voiceId);
	void CSound.IBrowserSoundBackend.Pause(int voiceId) => PauseVoiceJs(voiceId);
	void CSound.IBrowserSoundBackend.Resume(int voiceId) => ResumeVoiceJs(voiceId);
	void CSound.IBrowserSoundBackend.SetVolume(int voiceId, double volume) => SetVoiceVolumeJs(voiceId, volume);
	void CSound.IBrowserSoundBackend.SetPan(int voiceId, double pan) => SetVoicePanJs(voiceId, pan);
	void CSound.IBrowserSoundBackend.SetRate(int voiceId, double rate) => SetVoiceRateJs(voiceId, rate);
	double CSound.IBrowserSoundBackend.GetPositionSec(int voiceId) => GetVoicePositionSecJs(voiceId);
	int CSound.IBrowserSoundBackend.GetDurationMs(string key) => GetSoundDurationMsJs(key);
	bool CSound.IBrowserSoundBackend.IsPlaying(int voiceId) => IsVoicePlayingJs(voiceId);
	void CSound.IBrowserSoundBackend.DisposeKey(string key) => DisposeSoundJs(key);

	public void Dispose() {
		if (_disposed) return;
		_disposed = true;
		if (ReferenceEquals(CSound.BrowserBackend, this)) CSound.BrowserBackend = null;
		try { CloseAudioContext(); } catch { }
		SystemTimer.Dispose();
	}

	[JSImport("globalThis.opentaikoAudio.init")]
	internal static partial bool InitAudioContext();

	[JSImport("globalThis.opentaikoAudio.resume")]
	internal static partial void ResumeAudioContext();

	[JSImport("globalThis.opentaikoAudio.close")]
	internal static partial void CloseAudioContext();

	[JSImport("globalThis.opentaikoAudio.setMasterGain")]
	internal static partial void SetMasterGain(double gain);

	[JSImport("globalThis.opentaikoAudio.getCurrentTimeMs")]
	internal static partial double GetCurrentTimeMs();

	[JSImport("globalThis.opentaikoAudio.getOutputLatencyMs")]
	internal static partial int GetOutputLatencyMs();

	[JSImport("globalThis.opentaikoAudio.preloadSound")]
	internal static partial void PreloadSound(string key, byte[] bytes);

	[JSImport("globalThis.opentaikoAudio.playSound")]
	internal static partial int PlaySoundJs(string key, double volume, bool loop, double startOffsetSec, double rate, double pan);

	[JSImport("globalThis.opentaikoAudio.stopVoice")]
	internal static partial void StopVoiceJs(int voiceId);

	[JSImport("globalThis.opentaikoAudio.pauseVoice")]
	internal static partial void PauseVoiceJs(int voiceId);

	[JSImport("globalThis.opentaikoAudio.resumeVoice")]
	internal static partial void ResumeVoiceJs(int voiceId);

	[JSImport("globalThis.opentaikoAudio.setVoiceVolume")]
	internal static partial void SetVoiceVolumeJs(int voiceId, double volume);

	[JSImport("globalThis.opentaikoAudio.setVoicePan")]
	internal static partial void SetVoicePanJs(int voiceId, double pan);

	[JSImport("globalThis.opentaikoAudio.setVoiceRate")]
	internal static partial void SetVoiceRateJs(int voiceId, double rate);

	[JSImport("globalThis.opentaikoAudio.getVoicePositionSec")]
	internal static partial double GetVoicePositionSecJs(int voiceId);

	[JSImport("globalThis.opentaikoAudio.getSoundDurationMs")]
	internal static partial int GetSoundDurationMsJs(string key);

	[JSImport("globalThis.opentaikoAudio.isVoicePlaying")]
	internal static partial bool IsVoicePlayingJs(int voiceId);

	[JSImport("globalThis.opentaikoAudio.disposeSound")]
	internal static partial void DisposeSoundJs(string key);
}
