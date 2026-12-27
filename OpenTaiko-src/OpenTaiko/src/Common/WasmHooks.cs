namespace OpenTaiko;

public static class WasmHooks {
	public static Func<string, Task<bool>>? EnsureChartReadyAsync;
	public static Func<string, Task<bool>>? EnsurePreviewAudioAsync;
}
