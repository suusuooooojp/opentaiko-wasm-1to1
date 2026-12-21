using System.Runtime.InteropServices;
using Silk.NET.Core.Contexts;

namespace OpenTaiko.Wasm;

/// <summary>
/// IGLContext implementation for browser WebGL2 via Emscripten's EGL/GLES3 bridge.
/// Exposes real GLES3/WebGL2 function pointers to Silk.NET.OpenGLES via eglGetProcAddress.
/// </summary>
public sealed class WasmGLContext : IGLContext {
	private readonly int _handle;
	private bool _disposed;

	public WasmGLContext(string canvasSelector = "#canvas") {
		_handle = opentaiko_webgl2_init(canvasSelector);
		if (_handle <= 0) {
			throw new InvalidOperationException($"Failed to initialize WebGL2 context on '{canvasSelector}': code={_handle}");
		}
		IsCurrent = true;
	}

	public nint Handle => _handle;
	public IGLContextSource? Source => null;
	public bool IsCurrent { get; private set; }

	public nint GetProcAddress(string proc, int? slot = null) {
		return opentaiko_webgl2_get_proc_address(proc);
	}

	public bool TryGetProcAddress(string proc, out nint addr, int? slot = null) {
		addr = opentaiko_webgl2_get_proc_address(proc);
		return addr != nint.Zero;
	}

	public void SwapInterval(int interval) {
		// Driven by browser requestAnimationFrame.
	}

	public void SwapBuffers() {
		// Implicitly presented by WebGL2 at the end of requestAnimationFrame.
	}

	public void MakeCurrent() {
		if (_disposed) return;
		int res = opentaiko_webgl2_make_current();
		IsCurrent = res == 0;
	}

	public void Clear() {
		IsCurrent = false;
	}

	public bool IsContextLost() => opentaiko_webgl2_is_context_lost() != 0;

	public void Dispose() {
		if (_disposed) return;
		_disposed = true;
		IsCurrent = false;
		opentaiko_webgl2_destroy();
	}

	[DllImport("webgl2_bridge", EntryPoint = "opentaiko_webgl2_init")]
	private static extern int opentaiko_webgl2_init([MarshalAs(UnmanagedType.LPUTF8Str)] string selector);

	[DllImport("webgl2_bridge", EntryPoint = "opentaiko_webgl2_make_current")]
	private static extern int opentaiko_webgl2_make_current();

	[DllImport("webgl2_bridge", EntryPoint = "opentaiko_webgl2_destroy")]
	private static extern void opentaiko_webgl2_destroy();

	[DllImport("webgl2_bridge", EntryPoint = "opentaiko_webgl2_get_proc_address")]
	private static extern nint opentaiko_webgl2_get_proc_address([MarshalAs(UnmanagedType.LPUTF8Str)] string name);

	[DllImport("webgl2_bridge", EntryPoint = "opentaiko_webgl2_is_context_lost")]
	private static extern int opentaiko_webgl2_is_context_lost();
}
