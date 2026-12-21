using System.Runtime.InteropServices.JavaScript;
using FDK;
using ManagedBass;

namespace OpenTaiko.Wasm;

/// <summary>
/// Browser Web Audio API implementation of FDK's ISoundDevice.
/// Synchronizes master volume and device timing directly with Web Audio AudioContext.
/// </summary>
[System.Runtime.Versioning.SupportedOSPlatform("browser")]
internal sealed partial class CSoundDeviceWebAudio : ISoundDevice {
	private int _masterVolume = 100;
	private bool _disposed;

	public CSoundDeviceWebAudio() {
		SystemTimer = new CTimer(CTimer.TimerType.GameTimeReal);
		InitAudioContext();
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

	public void Dispose() {
		if (_disposed) return;
		_disposed = true;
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
}
