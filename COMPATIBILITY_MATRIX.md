# COMPATIBILITY_MATRIX

Last updated: Checkpoint 18–23 Audit (base `72c7385`)

| 機能 / モジュール | 状態 | 根拠 / メモ |
|---|---|---|
| .NET 10 browser-wasm / Emscripten 3.1.56 | 動作 (CP7–17 検証済み) | `dotnet publish -c Release -m:1` EXIT=0, `.NET 10.0.16` |
| Lua 5.4.7 (`liblua54.a`) | 動作 | `lua54=OK(Lua 5.4)` |
| NLua 1.7.3 (`vendor/NLua.Wasm/`) | 動作 | `NLua=OK(3)`, 29 `[MonoPInvokeCallback]`, 6 ABI shim 済み |
| LMDB 0.9.33 (`liblmdb.a`) | 動作 | `lmdb=OK(0.9.33)` |
| SQLite 3.53.0 (`e_sqlite3`) | 動作 | `e_sqlite3=OK(3053003)` |
| SkiaSharp 2.88.8 / HarfBuzzSharp 7.3.0.2 | 動作 | `SkiaSharp=OK(4x4)`, `HarfBuzzSharp=OK(len=2)` |
| WebGL2 描画 (`Silk.NET.OpenGLES`) | 動作 (エラー 0) | 全主要ステージで `webglErrors=0`（`ClampToBorder`→`ClampToEdge` 含む） |
| 実スキン (`Open-World Memories`) | 動作 | `Skin successfully initialized.` / 136/136 boot modules |
| StartUp → Language → Volume → Title | 動作 (CP9 検証済み) | `docs/screenshots/01`–`07` |
| Mode Select / Player Count | 動作 (CP11/16 検証済み) | `08_player_count.png`, `20_title_menu.png` |
| アセットストリーミング (Tier 1/2/3) | 動作 (CP10–14 検証済み) | Tier 1 必須 + Tier 2 背景ストリーミング + オンデマンド |
| Web Audio API (基本再生/停止/ポーズ/シーク) | 動作 (CP11–17 検証済み) | `state=running`, `sampleRate=44100`, `failed=0` |
| Web Audio パン / クランプ / 診断 / Prefix 解放 | 実装済み・単体テスト済み (CP18/23) | `web-audio.js` `WEB_AUDIO_UNIT_TEST_OK`（実機 WASM 再ビルド待ち） |
| 選曲 / 難易度選択 / Mod Select (`.tja`) | 動作 (CP13–17 検証済み) | `Katharsis` 実譜面、`09`–`12`, `16_mod_select.png` |
| 演奏画面 (`CStagePlayDrumsScreen`) | 動作 (CP14–17 検証済み) | ノーツ・判定・スコア・ゲージ・`Fuseroll`・ダンサー・`Auto` 完奏 |
| `Pause` (Resume / Restart / Quit) | 動作 (CP16 検証済み) | `17`–`22` スクリーンショット |
| `Results` → `regular_song_select` 復帰 | 動作 (CP17 検証済み) | `Auto` 完奏後に `MAX!` クリア → 選曲復帰 |
| `e.repeat` 抑止 / `visibilitychange` キー解放 / Numpad | 実装済み (CP18) | `main.js`, `CInputKeyboard_Wasm.cs`（実機 WASM 再ビルド待ち） |
| `Config.ini` / `Saves.db3` 永続化 | 実装済み (CP19) | `localStorage` + `IndexedDB` 自動復元/フラッシュ（実機再ビルド待ち） |
| Multi-Touch 太鼓ゾーン / 1P・2P Gamepad API | 実装済み (CP20) | 1P=`D/F/J/K`, 2P=`C/B/N/Comma`（`CConfigIni.cs` 準拠・実機再ビルド待ち） |
| The Fox Dojo (`dan_select`) | 遷移確認済み (CP16) | 障子スライド遷移確認。コース完走は未検証 (CP21) |
| AI Battle Mode (`ai_battle_song_select`) | 選曲画面確認済み (CP16) | 対戦完走・勝敗判定は未検証 (CP21) |
| Taiko Towers (`Survival Mode`) | 未検証 (CP21) | — |
| ハングル / 中国語フォント読み込み | 修正済み (CP22) | 同梱 `ResourceHanRoundedKR-*` を Tier 1、`CN-*` を Tier 2 へ追加（実機再ビルド待ち） |
| 選曲画面 `Length - ?:??` | 既知制約 | 非同期 `decodeAudioData` 完了前は長さ未確定 |
| 動画デコード (`FFmpeg.AutoGen`) | ブラウザ無効化 | `CVideoDecoder.LibraryDisabled = true` |
| DiscordRPC / HttpEventReporter / bs1770gain | ブラウザ無効化 | `OperatingSystem.IsBrowser()` ガード |
