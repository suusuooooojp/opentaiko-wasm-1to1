using System.Globalization;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.JavaScript;
using System.Text;
using FDK;
using Silk.NET.OpenGLES;
using SkiaSharp;

namespace OpenTaiko.Wasm;

public static partial class Program {
	private static WasmGLContext? _glContext;
	private static global::OpenTaiko.OpenTaiko? _game;
	private static CInputKeyboard_Wasm? _input;
	private static int _canvasW = 1280;
	private static int _canvasH = 720;
	private static uint _fbo, _fboTex, _fboDepth;
	private static int _fboW, _fboH;
	private static bool _initialized;
	private static bool _initFailed;
	private static double _lastTimeMs;
	private static int _frameCount;

	public static void Main(string[] args) {
		CultureInfo.DefaultThreadCurrentCulture = CultureInfo.InvariantCulture;
		CultureInfo.CurrentCulture = CultureInfo.InvariantCulture;
		Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);

		RegisterNativeResolvers();

		Console.WriteLine("[OpenTaiko.Wasm] .NET 10 browser-wasm runtime booted.");
		Console.WriteLine($"[OpenTaiko.Wasm] Runtime: {RuntimeInformation.FrameworkDescription}, OS: {RuntimeInformation.OSDescription}, Arch: {RuntimeInformation.ProcessArchitecture}");
	}

	private static void RegisterNativeResolvers() {
		if (OperatingSystem.IsBrowser()) {
			// .NET 10 browser-wasm resolves static <NativeFileReference> symbols through the generated
			// pinvoke.c table; NativeLibrary.GetMainProgramHandle() throws on browser-wasm.
			return;
		}
		nint mainHandle = NativeLibrary.GetMainProgramHandle();
		DllImportResolver staticResolver = (libraryName, assembly, searchPath) => {
			string lower = libraryName.ToLowerInvariant();
			if (lower.Contains("lua54") || lower.Contains("lua5.4") || lower == "lua")
				return mainHandle;
			if (lower.Contains("lmdb"))
				return mainHandle;
			if (lower.Contains("e_sqlite3") || lower.Contains("sqlite3"))
				return mainHandle;
			if (lower.Contains("libegl") || lower.Contains("egl"))
				return mainHandle;
			if (lower.Contains("skiasharp") || lower.Contains("harfbuzz"))
				return mainHandle;
			return IntPtr.Zero;
		};

		TryRegisterResolver(typeof(KeraLua.Lua).Assembly, staticResolver);
		TryRegisterResolver(typeof(LightningDB.Native.Lmdb).Assembly, staticResolver);
		TryRegisterResolver(typeof(SQLitePCL.raw).Assembly, staticResolver);
		TryRegisterResolver(typeof(SKBitmap).Assembly, staticResolver);
		TryRegisterResolver(typeof(HarfBuzzSharp.Buffer).Assembly, staticResolver);
		TryRegisterResolver(typeof(Program).Assembly, staticResolver);
		TryRegisterResolver(typeof(global::OpenTaiko.OpenTaiko).Assembly, staticResolver);
		TryRegisterResolver(typeof(FDK.Game).Assembly, staticResolver);
	}

	private static void TryRegisterResolver(Assembly asm, DllImportResolver resolver) {
		try {
			NativeLibrary.SetDllImportResolver(asm, resolver);
		} catch (InvalidOperationException) {
			// Resolver already registered for this assembly.
		}
	}

	[JSExport]
	public static string VerifyNativeDeps() {
		var results = new List<string>();

		// 1. Lua 5.4
		try {
			using var lua = new KeraLua.Lua();
			lua.DoString("return _VERSION");
			string? ver = lua.ToString(-1);
			results.Add($"lua54=OK({ver})");
		} catch (Exception ex) {
			results.Add($"lua54=ERR({ex.GetType().Name}:{ex.Message})");
		}

		// 1b. NLua (tests managed-to-native + Lua C callback reverse P/Invoke)
		try {
			using var nlua = new NLua.Lua();
			var res = nlua.DoString("return 1 + 2");
			results.Add($"NLua=OK({res?[0]})");
		} catch (Exception ex) {
			results.Add($"NLua=ERR({ex.GetType().Name}:{ex.Message})");
		}

		// 2. LMDB
		try {
			nint verPtr = LightningDB.Native.Lmdb.mdb_version(out int maj, out int min, out int pat);
			string? ver = Marshal.PtrToStringUTF8(verPtr);
			results.Add($"lmdb=OK({maj}.{min}.{pat} {ver})");
		} catch (Exception ex) {
			results.Add($"lmdb=ERR({ex.GetType().Name}:{ex.Message})");
		}

		// 3. e_sqlite3
		try {
			SQLitePCL.raw.SetProvider(new SQLitePCL.SQLite3Provider_e_sqlite3());
			int rc = SQLitePCL.raw.sqlite3_libversion_number();
			results.Add($"e_sqlite3=OK({rc})");
		} catch (Exception ex) {
			results.Add($"e_sqlite3=ERR({ex.GetType().Name}:{ex.Message})");
		}

		// 4. SkiaSharp 2.88.8
		try {
			using var bmp = new SKBitmap(4, 4);
			results.Add($"SkiaSharp=OK({bmp.Width}x{bmp.Height})");
		} catch (Exception ex) {
			results.Add($"SkiaSharp=ERR({ex.GetType().Name}:{ex.Message})");
		}

		// 5. HarfBuzzSharp 7.3.0.2
		try {
			using var buf = new HarfBuzzSharp.Buffer();
			buf.AddUtf8("太鼓");
			results.Add($"HarfBuzzSharp=OK(len={buf.Length})");
		} catch (Exception ex) {
			results.Add($"HarfBuzzSharp=ERR({ex.GetType().Name}:{ex.Message})");
		}

		string summary = string.Join(" | ", results);
		Console.WriteLine($"[OpenTaiko.Wasm] NativeDeps: {summary}");
		return summary;
	}

	[JSExport]
	public static string InitEngine(int width, int height, string dataRoot) {
		if (_initialized) return "ALREADY_INITIALIZED";
		try {
			_canvasW = Math.Max(1, width);
			_canvasH = Math.Max(1, height);

			Directory.CreateDirectory(dataRoot);
			Directory.CreateDirectory(Path.Combine(dataRoot, "Songs"));
			Directory.CreateDirectory(Path.Combine(dataRoot, "System"));
			Directory.CreateDirectory(Path.Combine(dataRoot, "Global"));
			Directory.CreateDirectory(Path.Combine(dataRoot, "Lang"));
			Directory.CreateDirectory(Path.Combine(dataRoot, "Databases"));
			Directory.CreateDirectory(Path.Combine(dataRoot, ".init"));
			Directory.SetCurrentDirectory(dataRoot);
			System.Diagnostics.Trace.Listeners.Add(new System.Diagnostics.ConsoleTraceListener());

			// Hook Web Audio API sound device before OpenTaiko initializes SoundManager.
			SoundManager.BrowserSoundDeviceFactory = () => new CSoundDeviceWebAudio();

			// Hook keyboard input before InitWithExternalContext.
			_input = new CInputKeyboard_Wasm();
			global::OpenTaiko.OpenTaiko.ExternalInputDevices = new List<IInputDevice> { _input };

			// Hook browser skin upload modal from Settings -> Appearance -> Theme.
			global::OpenTaiko.CConfigOptionBuilder.BrowserSkinUploadRequested = () => {
				try {
					OpenSkinUploadModal();
				} catch (Exception ex) {
					Console.Error.WriteLine($"[OpenTaiko.Wasm] __opentaikoSkinUpload error: {ex.Message}");
				}
			};

			// Hook on-demand chart & preview audio downloads (taiko.asia native song integration).
			global::OpenTaiko.WasmHooks.EnsurePreviewAudioAsync = async (audioPath) => {
				try {
					return await TaikoAsiaEnsureAudio(audioPath);
				} catch (Exception ex) {
					Console.Error.WriteLine($"[OpenTaiko.Wasm] __taikoAsiaEnsureAudio error: {ex.Message}");
					return false;
				}
			};
			global::OpenTaiko.WasmHooks.EnsureChartReadyAsync = async (tjaPath) => {
				try {
					return await TaikoAsiaEnsureSong(tjaPath);
				} catch (Exception ex) {
					Console.Error.WriteLine($"[OpenTaiko.Wasm] __taikoAsiaEnsureSong error: {ex.Message}");
					return false;
				}
			};

			// Hook on-demand chart & preview audio downloads (taiko.asia native song integration).
			global::OpenTaiko.WasmHooks.EnsurePreviewAudioAsync = async (audioPath) => {
				try {
					return await TaikoAsiaEnsureAudio(audioPath);
				} catch (Exception ex) {
					Console.Error.WriteLine($"[OpenTaiko.Wasm] __taikoAsiaEnsureAudio error: {ex.Message}");
					return false;
				}
			};
			global::OpenTaiko.WasmHooks.EnsureChartReadyAsync = async (tjaPath) => {
				try {
					return await TaikoAsiaEnsureSong(tjaPath);
				} catch (Exception ex) {
					Console.Error.WriteLine($"[OpenTaiko.Wasm] __taikoAsiaEnsureSong error: {ex.Message}");
					return false;
				}
			};

			// Create WebGL2 context.
			Console.WriteLine("[OpenTaiko.Wasm] Step 1: Creating WasmGLContext...");
			_glContext = new WasmGLContext("#canvas");
			_glContext.MakeCurrent();
			Console.WriteLine($"[OpenTaiko.Wasm] Step 2: WasmGLContext handle={_glContext.Handle} lost={_glContext.IsContextLost()}");

			FDK.Game.HostExitRequested = () => {
				Console.WriteLine("[OpenTaiko.Wasm] Game requested exit.");
			};

			Console.WriteLine("[OpenTaiko.Wasm] Step 3: Testing eglGetProcAddress('glClear')...");
			nint pClear = _glContext.GetProcAddress("glClear");
			Console.WriteLine($"[OpenTaiko.Wasm] Step 3b: glClear=0x{pClear:X}");

			Console.WriteLine("[OpenTaiko.Wasm] Step 3c: Calling GL.GetApi(_glContext)...");
			var testGl = GL.GetApi(_glContext);
			Console.WriteLine("[OpenTaiko.Wasm] Step 3d: Calling testGl.Enable(Blend)...");
			testGl.Enable(GLEnum.Blend);
			Console.WriteLine("[OpenTaiko.Wasm] Step 3e: Calling testGl.ClearColor(...)...");
			testGl.ClearColor(0.15f, 0.05f, 0.25f, 1.0f);
			Console.WriteLine("[OpenTaiko.Wasm] Step 3f: Calling testGl.Clear(...)...");
			testGl.Clear(ClearBufferMask.ColorBufferBit);
			Console.WriteLine("[OpenTaiko.Wasm] Step 3g: Calling testGl.GetStringS(Version)...");
			string glVer = testGl.GetStringS(GLEnum.Version) ?? "null";
			string glRen = testGl.GetStringS(GLEnum.Renderer) ?? "null";
			Console.WriteLine($"[OpenTaiko.Wasm] WebGL2 OK: Version='{glVer}' Renderer='{glRen}'");

			Console.WriteLine("[OpenTaiko.Wasm] Step 4: Constructing OpenTaiko...");
			_game = new global::OpenTaiko.OpenTaiko();
			Console.WriteLine("[OpenTaiko.Wasm] Step 5: Calling InitWithExternalContext...");
			_game.InitWithExternalContext(_glContext, _canvasW, _canvasH);

			_initialized = true;
			Console.WriteLine($"[OpenTaiko.Wasm] OpenTaiko InitWithExternalContext complete ({_canvasW}x{_canvasH}).");
			return "OK";
		} catch (Exception ex) {
			_initFailed = true;
			Console.Error.WriteLine($"[OpenTaiko.Wasm] InitEngine failed: {ex}");
			return $"ERR:{ex.GetType().Name}:{ex.Message}";
		}
	}

	[JSExport]
	public static void RenderFrame(double nowMs) {
		if (!_initialized || _initFailed || _game == null || _glContext == null) return;
		if (_glContext.IsContextLost()) return;

		double delta = _lastTimeMs > 0 ? Math.Clamp((nowMs - _lastTimeMs) / 1000.0, 0.0001, 0.1) : (1.0 / 60.0);
		_lastTimeMs = nowMs;

		try {
			_input?.FlushQueuedKeys();

			int lw = Math.Max(1, FDK.GameWindowSize.Width);
			int lh = Math.Max(1, FDK.GameWindowSize.Height);
			EnsureRenderTarget(lw, lh);

			_game.HostRenderTargetFbo = _fbo;
			_game.RenderHostedFrame(delta);

			// Aspect-fit blit of logical-resolution render target to default WebGL2 canvas framebuffer.
			var gl = FDK.Game.Gl;
			gl.BindFramebuffer(GLEnum.ReadFramebuffer, _fbo);
			gl.BindFramebuffer(GLEnum.DrawFramebuffer, 0);
			gl.Viewport(0, 0, (uint)_canvasW, (uint)_canvasH);
			gl.ClearColor(0f, 0f, 0f, 1f);
			gl.Clear(ClearBufferMask.ColorBufferBit);

			double scale = Math.Min((double)_canvasW / _fboW, (double)_canvasH / _fboH);
			int dw = (int)(_fboW * scale), dh = (int)(_fboH * scale);
			int dx = (_canvasW - dw) / 2, dy = (_canvasH - dh) / 2;
			gl.BlitFramebuffer(0, 0, _fboW, _fboH, dx, dy, dx + dw, dy + dh,
				ClearBufferMask.ColorBufferBit, BlitFramebufferFilter.Linear);

			_frameCount++;
			if (_frameCount == 1 || _frameCount == 60) {
				string stage = global::OpenTaiko.OpenTaiko.rCurrentStage?.eStageID.ToString() ?? "None";
				Console.WriteLine($"[OpenTaiko.Wasm] Rendered frame #{_frameCount} (stage={stage})");
			}
		} catch (Exception ex) {
			_initFailed = true;
			Console.Error.WriteLine($"[OpenTaiko.Wasm] RenderFrame failed at frame #{_frameCount}: {ex}");
		}
	}

	[JSExport]
	public static void Resize(int width, int height) {
		_canvasW = Math.Max(1, width);
		_canvasH = Math.Max(1, height);
		_game?.ResizeViewport(_canvasW, _canvasH);
	}

	[JSExport]
	public static void OnKeyEvent(string code, bool down) {
		if (down) {
			try { CSoundDeviceWebAudio.ResumeAudioContext(); } catch { }
		}
		_input?.OnKeyEvent(code, down);
	}

	[JSImport("globalThis.__opentaikoSkinUpload")]
	internal static partial void OpenSkinUploadModal();

	[JSImport("globalThis.__taikoAsiaEnsureAudio")]
	internal static partial Task<bool> TaikoAsiaEnsureAudio(string audioPath);

	[JSImport("globalThis.__taikoAsiaEnsureSong")]
	internal static partial Task<bool> TaikoAsiaEnsureSong(string tjaPath);

	[JSExport]
	public static string RescanSongs() {
		try {
			var sm = global::OpenTaiko.OpenTaiko.SongManager;
			if (sm == null) return "ERR:NOT_INITIALIZED";
			sm.UpdateDownloadBox();
			return "OK";
		} catch (Exception ex) {
			Console.Error.WriteLine($"[OpenTaiko.Wasm] RescanSongs failed: {ex}");
			return $"ERR:{ex.GetType().Name}:{ex.Message}";
		}
	}

	[JSExport]
	public static string RefreshAndSelectSkin(string skinName) {
		try {
			var skin = global::OpenTaiko.OpenTaiko.Skin;
			var cfg = global::OpenTaiko.OpenTaiko.ConfigIni;
			if (skin == null || cfg == null) return "ERR:NOT_INITIALIZED";

			skin.ReloadSkinPaths();
			var folders = skin.strSystemSkinSubfolders ?? Array.Empty<string>();
			string? matched = null;
			foreach (var f in folders) {
				string trimmed = f.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
				string dirName = Path.GetFileName(trimmed);
				if (string.Equals(dirName, skinName, StringComparison.OrdinalIgnoreCase)) {
					matched = f;
					break;
				}
			}
			if (matched == null) {
				return $"ERR:NOT_FOUND({skinName})";
			}

			cfg.strSystemSkinSubfolderFullName = matched;
			skin.SetCurrentSkinSubfolderFullName(matched, true);
			try {
				cfg.tExport(global::OpenTaiko.OpenTaiko.strEXEFolder + "Config.ini");
			} catch (Exception ex) {
				Console.Error.WriteLine($"[OpenTaiko.Wasm] Config.ini export warning: {ex.Message}");
			}
			Console.WriteLine($"[OpenTaiko.Wasm] RefreshAndSelectSkin: selected '{matched}'");
			return $"OK:{matched}";
		} catch (Exception ex) {
			Console.Error.WriteLine($"[OpenTaiko.Wasm] RefreshAndSelectSkin failed: {ex}");
			return $"ERR:{ex.GetType().Name}:{ex.Message}";
		}
	}

	[JSExport]
	public static int GetFrameCount() => _frameCount;

	[JSExport]
	public static string GetCurrentStage() =>
		global::OpenTaiko.OpenTaiko.rCurrentStage?.eStageID.ToString() ?? "None";

	[JSExport]
	public static string GetCurrentStageName() =>
		global::OpenTaiko.OpenTaiko.rCurrentStage?.customStageName ?? "";

	[JSExport]
	public static string SearchSongs(string query) {
		try {
			var sf = global::OpenTaiko.OpenTaiko.SaveFileInstances?[0];
			if (sf == null) return "ERR:NO_SAVEFILE";
			var stores = global::OpenTaiko.OpenTaiko.GlobalStores;
			if (stores == null) return "ERR:NO_STORES";
			stores.SharedStrings["ss_title"] = query ?? "";
			stores.SharedStrings["ss_subtitle"] = "";
			stores.SharedStrings["ss_charter"] = "";
			stores.SharedStrings["ss_wasm_search_count"] = "";
			sf.tSetGlobalCounter("ss_diff", -1);
			sf.tSetGlobalCounter("ss_levelFrom", -1);
			sf.tSetGlobalCounter("ss_levelTo", -1);
			sf.tSetGlobalCounter("ss_levelToOE", 0);
			sf.tSetGlobalCounter("ss_wasm_search_root", 1);
			sf.tSetGlobalCounter("ss_search_ready", 1);
			return "OK";
		} catch (Exception ex) {
			Console.Error.WriteLine($"[OpenTaiko.Wasm] SearchSongs failed: {ex}");
			return $"ERR:{ex.GetType().Name}:{ex.Message}";
		}
	}

	[JSExport]
	public static string GetLastSearchCount() {
		var stores = global::OpenTaiko.OpenTaiko.GlobalStores;
		if (stores != null && stores.SharedStrings.TryGetValue("ss_wasm_search_count", out var cnt)) {
			return cnt;
		}
		return "";
	}

	private static void EnsureRenderTarget(int w, int h) {
		if (_fbo != 0 && _fboW == w && _fboH == h) return;
		var gl = FDK.Game.Gl;
		if (_fbo != 0) {
			gl.DeleteFramebuffer(_fbo);
			gl.DeleteTexture(_fboTex);
			gl.DeleteRenderbuffer(_fboDepth);
		}
		_fboTex = gl.GenTexture();
		gl.BindTexture(TextureTarget.Texture2D, _fboTex);
		unsafe {
			gl.TexImage2D(TextureTarget.Texture2D, 0, (int)InternalFormat.Rgba8, (uint)w, (uint)h, 0, PixelFormat.Rgba, PixelType.UnsignedByte, null);
		}
		gl.TexParameter(TextureTarget.Texture2D, TextureParameterName.TextureMinFilter, (int)TextureMinFilter.Linear);
		gl.TexParameter(TextureTarget.Texture2D, TextureParameterName.TextureMagFilter, (int)TextureMagFilter.Linear);

		_fboDepth = gl.GenRenderbuffer();
		gl.BindRenderbuffer(RenderbufferTarget.Renderbuffer, _fboDepth);
		gl.RenderbufferStorage(RenderbufferTarget.Renderbuffer, InternalFormat.Depth24Stencil8, (uint)w, (uint)h);

		_fbo = gl.GenFramebuffer();
		gl.BindFramebuffer(FramebufferTarget.Framebuffer, _fbo);
		gl.FramebufferTexture2D(FramebufferTarget.Framebuffer, FramebufferAttachment.ColorAttachment0, TextureTarget.Texture2D, _fboTex, 0);
		gl.FramebufferRenderbuffer(FramebufferTarget.Framebuffer, FramebufferAttachment.DepthStencilAttachment, RenderbufferTarget.Renderbuffer, _fboDepth);
		_fboW = w;
		_fboH = h;
	}
}
