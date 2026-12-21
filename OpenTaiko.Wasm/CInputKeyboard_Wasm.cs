using System.Collections.Concurrent;
using FDK;
using SlimDXKeys;

namespace OpenTaiko.Wasm;

/// <summary>
/// Browser keyboard/touch input device implementing FDK CInputButtonsBase.
/// Maps DOM KeyboardEvent.code values directly to SlimDXKeys.Key.
/// </summary>
public sealed class CInputKeyboard_Wasm : CInputButtonsBase {
	private readonly ConcurrentQueue<(Key key, bool down, long tick)> _queued = new();

	public CInputKeyboard_Wasm() : base(145) {
		this.CurrentType = InputDeviceType.Keyboard;
		this.Name = "WebAssembly Keyboard";
		this.GUID = "wasm-keyboard";
		this.ID = 0;
	}

	public new Silk.NET.Input.IInputDevice? Device => null;

	public void OnKeyEvent(string code, bool down) {
		Key key = DomCodeToSlimDXKey(code);
		if (key != Key.Unknown) {
			_queued.Enqueue((key, down, Environment.TickCount64));
		}
	}

	public void FlushQueuedKeys() {
		long now = Environment.TickCount64;
		while (_queued.TryDequeue(out var e)) {
			if (now - e.tick > 2000) continue;
			if ((int)e.key >= this.ButtonStates.Length) continue;
			if (e.down) base.ButtonDown((int)e.key);
			else base.ButtonUp((int)e.key);
		}
	}

	public void ReleaseAllKeys() {
		while (_queued.TryDequeue(out _)) { }
		for (int i = 0; i < this.ButtonStates.Length; i++) {
			if (this.ButtonStates[i].isPressed != 0)
				base.ButtonUp(i);
		}
	}

	private static Key DomCodeToSlimDXKey(string code) => code switch {
		"KeyA" => Key.A, "KeyB" => Key.B, "KeyC" => Key.C, "KeyD" => Key.D, "KeyE" => Key.E,
		"KeyF" => Key.F, "KeyG" => Key.G, "KeyH" => Key.H, "KeyI" => Key.I, "KeyJ" => Key.J,
		"KeyK" => Key.K, "KeyL" => Key.L, "KeyM" => Key.M, "KeyN" => Key.N, "KeyO" => Key.O,
		"KeyP" => Key.P, "KeyQ" => Key.Q, "KeyR" => Key.R, "KeyS" => Key.S, "KeyT" => Key.T,
		"KeyU" => Key.U, "KeyV" => Key.V, "KeyW" => Key.W, "KeyX" => Key.X, "KeyY" => Key.Y, "KeyZ" => Key.Z,
		"Digit0" => Key.D0, "Digit1" => Key.D1, "Digit2" => Key.D2, "Digit3" => Key.D3, "Digit4" => Key.D4,
		"Digit5" => Key.D5, "Digit6" => Key.D6, "Digit7" => Key.D7, "Digit8" => Key.D8, "Digit9" => Key.D9,
		"Numpad0" => Key.NumberPad0, "Numpad1" => Key.NumberPad1, "Numpad2" => Key.NumberPad2,
		"Numpad3" => Key.NumberPad3, "Numpad4" => Key.NumberPad4, "Numpad5" => Key.NumberPad5,
		"Numpad6" => Key.NumberPad6, "Numpad7" => Key.NumberPad7, "Numpad8" => Key.NumberPad8,
		"Numpad9" => Key.NumberPad9, "NumpadEnter" => Key.NumberPadEnter,
		"NumpadAdd" => Key.NumberPadPlus, "NumpadSubtract" => Key.NumberPadMinus,
		"NumpadMultiply" => Key.NumberPadStar, "NumpadDivide" => Key.NumberPadSlash,
		"NumpadDecimal" => Key.NumberPadPeriod,
		"Enter" => Key.Return,
		"Escape" => Key.Escape,
		"Backspace" => Key.Backspace,
		"Tab" => Key.Tab,
		"Space" => Key.Space,
		"ArrowUp" => Key.UpArrow,
		"ArrowDown" => Key.DownArrow,
		"ArrowLeft" => Key.LeftArrow,
		"ArrowRight" => Key.RightArrow,
		"ShiftLeft" => Key.LeftShift,
		"ShiftRight" => Key.RightShift,
		"ControlLeft" => Key.LeftControl,
		"ControlRight" => Key.RightControl,
		"AltLeft" => Key.LeftAlt,
		"AltRight" => Key.RightAlt,
		"F1" => Key.F1, "F2" => Key.F2, "F3" => Key.F3, "F4" => Key.F4,
		"F5" => Key.F5, "F6" => Key.F6, "F7" => Key.F7, "F8" => Key.F8,
		"F9" => Key.F9, "F10" => Key.F10, "F11" => Key.F11, "F12" => Key.F12,
		"Minus" => Key.Minus, "Equal" => Key.Equals,
		"BracketLeft" => Key.LeftBracket, "BracketRight" => Key.RightBracket,
		"Semicolon" => Key.Semicolon, "Quote" => Key.Apostrophe,
		"Comma" => Key.Comma, "Period" => Key.Period, "Slash" => Key.Slash,
		"Backquote" => Key.Grave, "Backslash" => Key.Backslash,
		"Delete" => Key.Delete, "Insert" => Key.Insert,
		"Home" => Key.Home, "End" => Key.End,
		"PageUp" => Key.PageUp, "PageDown" => Key.PageDown,
		_ => Key.Unknown,
	};
}
