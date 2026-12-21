using System.Runtime.InteropServices;

namespace OpenTaiko.Wasm;

/// <summary>
/// Declares native P/Invoke signature hints so Mono WASM's ManagedToNativeGenerator emits
/// interp_to_native trampolines for every unmanaged function pointer signature invoked by
/// Silk.NET.OpenGLES (via eglGetProcAddress) in interpreter mode.
/// These methods are never called directly.
/// </summary>
internal static class GLES3Signatures {
	private const string Lib = "webgl2_bridge";

	// Void return (common GLES3 / WebGL2 signatures)
	[DllImport(Lib)] private static extern void _sig_v();
	[DllImport(Lib)] private static extern void _sig_vi(int a);
	[DllImport(Lib)] private static extern void _sig_vii(int a, int b);
	[DllImport(Lib)] private static extern void _sig_viii(int a, int b, int c);
	[DllImport(Lib)] private static extern void _sig_viiii(int a, int b, int c, int d);
	[DllImport(Lib)] private static extern void _sig_viiiii(int a, int b, int c, int d, int e);
	[DllImport(Lib)] private static extern void _sig_viiiiii(int a, int b, int c, int d, int e, int f);
	[DllImport(Lib)] private static extern void _sig_viiiiiii(int a, int b, int c, int d, int e, int f, int g);
	[DllImport(Lib)] private static extern void _sig_viiiiiiii(int a, int b, int c, int d, int e, int f, int g, int h);
	[DllImport(Lib)] private static extern void _sig_viiiiiiiii(int a, int b, int c, int d, int e, int f, int g, int h, int i);
	[DllImport(Lib)] private static extern void _sig_viiiiiiiiii(int a, int b, int c, int d, int e, int f, int g, int h, int i, int j);

	[DllImport(Lib)] private static extern void _sig_vf(float a);
	[DllImport(Lib)] private static extern void _sig_vff(float a, float b);
	[DllImport(Lib)] private static extern void _sig_vfff(float a, float b, float c);
	[DllImport(Lib)] private static extern void _sig_vffff(float a, float b, float c, float d);
	[DllImport(Lib)] private static extern void _sig_vif(int a, float b);
	[DllImport(Lib)] private static extern void _sig_viff(int a, float b, float c);
	[DllImport(Lib)] private static extern void _sig_vifff(int a, float b, float c, float d);
	[DllImport(Lib)] private static extern void _sig_viffff(int a, float b, float c, float d, float e);
	[DllImport(Lib)] private static extern void _sig_viif(int a, int b, float c);
	[DllImport(Lib)] private static extern void _sig_viiif(int a, int b, int c, float d);
	[DllImport(Lib)] private static extern void _sig_viiff(int a, int b, float c, float d);
	[DllImport(Lib)] private static extern void _sig_viifff(int a, int b, float c, float d, float e);
	[DllImport(Lib)] private static extern void _sig_viiffff(int a, int b, float c, float d, float e, float f);
	[DllImport(Lib)] private static extern void _sig_viifii(int a, int b, int c, int d);
	[DllImport(Lib)] private static extern void _sig_viiiiif(int a, int b, int c, int d, int e, float f);
	[DllImport(Lib)] private static extern void _sig_viiiiiii_p(int a, int b, int c, int d, int e, int f, int g, int h, nint p);
	[DllImport(Lib)] private static extern void _sig_viiiiiiip(int a, int b, int c, int d, int e, int f, int g, nint p);
	[DllImport(Lib)] private static extern void _sig_viiiiip(int a, int b, int c, int d, int e, nint p);
	[DllImport(Lib)] private static extern void _sig_viiiip(int a, int b, int c, int d, nint p);
	[DllImport(Lib)] private static extern void _sig_viiip(int a, int b, int c, nint p);
	[DllImport(Lib)] private static extern void _sig_viip(int a, int b, nint p);
	[DllImport(Lib)] private static extern void _sig_vip(int a, nint p);
	[DllImport(Lib)] private static extern void _sig_vp(nint p);
	[DllImport(Lib)] private static extern void _sig_vpl(nint a, long b);
	[DllImport(Lib)] private static extern void _sig_viili(int a, nint b, nint c, int d);
	[DllImport(Lib)] private static extern void _sig_viil(int a, nint b, long c);
	[DllImport(Lib)] private static extern void _sig_viilp(int a, nint b, nint c, nint d);

	// Mixed float/int matrix uniform setters
	[DllImport(Lib)] private static extern void _sig_viiip_f(int a, int b, int c, nint p, int e);
	[DllImport(Lib)] private static extern void _sig_viiiip_2(int a, int b, int c, int d, int e, nint p);
	[DllImport(Lib)] private static extern void _sig_viiiiiiii_2(int a, int b, int c, int d, int e, int f, int g, int h, int i, int j, int k);

	// Non-void return
	[DllImport(Lib)] private static extern int _sig_i();
	[DllImport(Lib)] private static extern int _sig_ii(int a);
	[DllImport(Lib)] private static extern int _sig_iii(int a, int b);
	[DllImport(Lib)] private static extern int _sig_iiii(int a, int b, int c);
	[DllImport(Lib)] private static extern int _sig_iip(int a, nint p);
	[DllImport(Lib)] private static extern int _sig_iiip(int a, int b, nint p);
	[DllImport(Lib)] private static extern int _sig_ip(nint p);
	[DllImport(Lib)] private static extern nint _sig_pi(int a);
	[DllImport(Lib)] private static extern nint _sig_pii(int a, int b);
	[DllImport(Lib)] private static extern nint _sig_piii(int a, int b, int c);
	[DllImport(Lib)] private static extern byte _sig_bi(int a);
	[DllImport(Lib)] private static extern uint _sig_ui();
	[DllImport(Lib)] private static extern uint _sig_uii(uint a, uint b);
}
