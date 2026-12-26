# Miku_All — Master Animation Library (`01 - Miku-chan`)

Kho lưu trữ trung tâm (Single Source of Truth) chứa toàn bộ hoạt ảnh đã chỉnh sửa của Miku.
Khi vẽ cải thiện hoặc bổ sung frame, chỉ cần sửa trong các thư mục `01_` → `08_` rồi chạy:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Miku_All\sync_from_master.ps1"
```

OpenTaiko chỉ nạp các thư mục khai báo tường minh trong `Script.lua`, nên `Miku_All` hoàn toàn không ảnh hưởng VRAM hay tốc độ tải game.

## Cấu trúc thư mục Master

| Thư mục trong `Miku_All` | Kích thước | Số frame | Tự động đồng bộ tới các folder |
|---|---|---|---|
| `01_Dance_Right` | `675×345` | 7f (`0–5` múa phải, `6` nháy mắt) | `Normal`, `Clear`, `Clear_Max`, `Menu_Loop`, `Menu_Wait`, `Title_Normal`, `Result_Normal`, `Result_Clear`, `Tower_Char/Standing,Running,Climbing`, `Kusudama_Idle`, `Kusudama_Breaking` |
| `02_GoGo_Dance` | `675×345` | 16f (căn giữa `cx≈323`, `Script.lua` tự lướt `+80px`) | `GoGo`, `GoGo_Max` |
| `03_Jump_10Combo` | `675×345` | 16f (`0–9` nhảy neutral để `Script.lua` nội suy 120fps, `10–12` chùng gối, `13–15` đứng thẳng) | `10combo`, `Clearin`, `Menu_Select`, `Menu_Start`, `Title_Entry`, `Tower_Char/Clear`, `Kusudama_Broke` |
| `04_Spin_360` | `675×345` | 24f (đủ 9 pose xoay 360° bám đất `y=329`, trục `x≈333`) | `10combo_Max`, `Cleared`, `GoGoStart`, `GoGoStart_Clear`, `GoGoStart_Max`, `Soulin` |
| `05_Sad_Loop` | `675×345` | 16f (thở buồn bám đất `y=329`) | `Failed`, `Miss`, `MissDown`, `Result_Failed`, `Tower_Char/*_Tired`, `Tower_Char/Fail`, `Kusudama_Miss` |
| `06_Sad_In` | `675×345` | 12f (tụt tinh thần bám đất `y=329`) | `ClearOut`, `SoulOut`, `MissIn`, `MissDownIn`, `Result_Failed_In` |
| `07_Return` | `675×345` | 16f (nhảy hồi phục bám đất + nháy mắt chuẩn) | `Return`, `Tower_Char/Clear_Tired` |
| `08_Balloon` | `1214×646` | `Breaking` (14f), `Broke` (10f), `Miss` (24f) | `Balloon_Breaking`, `Balloon_Broke`, `Balloon_Miss` |
| `09_Unique_Keyframes` | `675×345` & `1214×646` | Các pose gốc độc nhất đặt tên rõ ràng (dùng để mở vẽ/tham khảo nhanh) | Không sync trực tiếp (chỉ để tra cứu/vẽ mẫu) |
