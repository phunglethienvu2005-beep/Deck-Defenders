# Summon Cinematic Redesign — Progress & Verification Report

- **Project:** `E:\Roblox Game ĐACN`
- **Branch:** `audit/full-project-review`
- **Target Studio RC:** `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl` (`BuildVersion=hero-limits-v2`)
- **Date:** 2026-12-11
- **Status:** **COMPLETE (Phases A, B, C, D verified in Roblox Studio Playtest with real 3D captures)**

---

## 1. Công việc đã hoàn thành

### Giai đoạn A — Character Reveal chuẩn bố cục tham khảo (Rare & Epic)
- **Model 3D thật ở chính giữa màn hình:** Clone an toàn từ `ReplicatedStorage.Towers[unitId]` (không sửa/scale/méo Model gốc), đặt trên sân khấu SUMMON gốc của `Workspace.MainLobby` (bệ tròn xanh + phông hồng).
- **Auto-framing Camera theo BoundingBox:** Tự tính khoảng cách Camera theo chiều cao `BoundingBox` (`FOV = 34°`) để mọi nhân vật hiển thị rõ từ đầu đến chân, không quá xa và không bị cắt.
- **Làm mờ hậu cảnh Lobby bằng `DepthOfFieldEffect` (`DeckSummonDOF`):** Hậu cảnh khu SUMMON gốc được làm mờ bokeh mượt mà, nhân vật 3D ở tiền cảnh sắc nét 100%, không dùng nền đen toàn màn hình che cảnh 3D.
- **Hào quang riêng phía sau nhân vật (`RarityRevealAura`):** Tách hoàn toàn khỏi VFX Combat gốc; đặt phía sau Model (`+Z`) gồm vòng tròn phát sáng, tia sáng xoay, vòng năng lượng và sao lấp lánh 4 cánh (`✦`).
  - **Rare:** Xanh cyan/dương, 1 vòng năng lượng, tia sáng và sao xanh.
  - **Epic:** Tím rực rỡ, 2 vòng năng lượng, tia sáng và sao tím.
- **Giao diện thông tin bên trái (`LeftUnitInfo`):**
  - Tên Unit lớn có `UIStroke`, thanh chia màu theo Rarity, nhãn Rarity + `NEW` / `DUPLICATE (+X Shards)`.
  - Đọc 100% chỉ số thật từ `UnitLoadout.units` (`DMG`, `SPA`, `Range`, `Yen Cost`, `Attack Type`, `Limit`) — không hard-code và không tự tạo Level/Grade/Element giả.
  - Riêng **Shigeo (Mob)** hiển thị chỉ số Farm thật (`+240 → 3,000 / Wave`, `550 Yen Cost`, `10.2 Range`, `Farm · Limit 3`).

### Giai đoạn B — Legendary, Mythic & Summon x10 tuần tự
- **Legendary:** Vàng kim rực rỡ, 2 vòng năng lượng lớn, 16 tia sáng, 12 sao vàng và flash công bố mạnh hơn.
- **Mythic:** Phối hồng-đỏ-tím-vàng đa lớp, 3 vòng năng lượng xoay ngược chiều, 20 tia sáng, 16 sao và âm thanh công bố Mythic riêng.
- **Tư thế xuất hiện đặc trưng nhẹ cho Unit hiếm:** `Gojo`, `Zuki`, `Broly`, `AllMight` có tư thế reveal ngắn gọn, rõ nét (không chạy VFX chiến đấu che khuất nhân vật).
- **Summon x10 tuần tự theo đúng thứ tự Server trả về:**
  - Thanh kết quả phía trên (`SummonProgressBar`) hiển thị tiến độ `Summon 1 / 10` → `10 / 10` với 10 ô theo đúng thứ tự (`LayoutOrder = 1..10`).
  - Mỗi ô khi tiết lộ sẽ cập nhật ảnh chân dung 3D (`ViewportFrame`), màu viền theo Rarity, tên nhân vật và nhãn `NEW`.
  - Hỗ trợ **Click anywhere to continue** (chuột / chạm Mobile / phím `Space`), **`[Q] Rotate Left`**, **`Rotate Right [E]`** và **`Skip All`**.
  - Kết thúc mở bảng tổng kết đầy đủ của `LobbyController` với `CONTINUE` và `SUMMON AGAIN ×10`.

### Giai đoạn C — Dimensional Portal Opening (5.2s dùng chung x1 & x10)
- Chạy **một lần duy nhất** cho cả x1 và x10 sau khi Server xác nhận kết quả hợp lệ (cho phép Skip):
  1. **Camera Transition:** Ẩn Banner/HUD, di chuyển Camera mượt vào khu SUMMON gốc.
  2. **Dimensional Portal:** Cổng không gian hình tròn màu đen mở rộng, 2 lớp vòng năng lượng Neon xoay ngược chiều, particle và ánh sáng hội tụ.
  3. **Energy Burst:** Camera lao vào tâm cổng, rung nhẹ có kiểm soát, bùng sáng chuyển mượt sang Character Reveal #1.

### Giai đoạn D — Camera, Cleanup, Studio Sync & Regression
- Lưu và khôi phục 100% `CameraType`, `CameraSubject`, `CFrame`, `FieldOfView`, `Focus`, `DepthOfFieldEffect` cũ, `WalkSpeed`/`JumpPower`, `LocalTransparencyModifier` của nhân vật người chơi và toàn bộ `ScreenGui` trong `PlayerGui`.
- Dọn sạch `Workspace.DeckSummonPresentation`, `PlayerGui.DeckSummonCinematic`, `Lighting.DeckSummonDOF`, `Lighting.DeckSummonMood`, toàn bộ `Tween`, `Connection` và `BindToRenderStep("DeckSummonCamera")` khi hoàn tất, `Skip All`, Respawn hoặc vào trận (`DeckMatchId`).
- Bảo toàn 100% Backend Summon (Standard Banner 11 Unit, tỷ lệ 65/25/9/1%, 50/500 Gems, Pity 50/200, Duplicate Shards, ProfileStore, Server Authority), DDA, Combat và VFX Gameplay.

---

## 2. File đã chỉnh sửa

- `src/ReplicatedStorage/Modules/SummonCinematic.luau` — Viết lại hệ thống Portal Opening + Character Reveal + Rarity Aura + x10 Sequential Progress Bar + Rotate/Skip/Cleanup + Studio-only `Cinematic.preview` / `next` / `showIndex` / `skipAll` / `stop`.
- `src/StarterGui/LobbyUI/LobbyController.client.luau` — Truyền toàn bộ mảng `entries` theo đúng thứ tự Server trả về vào `cinematic.play(entries, units, animationMode, finish, ...)`.
- `tools/generated/studio-one-click-sync.luau` — Sinh lại bundle đồng bộ Studio mới nhất.
- `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl` — Đã đồng bộ Source trực tiếp trong Edit Mode và lưu lại.

---

## 3. Kết quả kiểm thử (Roblox Studio Playtest + Node Regression)

| Hạng mục kiểm thử | Kết quả | Bằng chứng |
| --- | --- | --- |
| Rare Character Reveal (`IceHero`) + 1/10 bar | **PASS** | 3D capture `Redesign_0_Portal_Or_Reveal1`: Model 3D rõ giữa màn hình, hào quang xanh cyan, nền Lobby mờ DOF, chỉ số thật bên trái |
| Epic Character Reveal (`Xiao`) + Duplicate badge + 3/10 | **PASS** | 3D capture `Redesign_FixedOrder_3of10`: Hào quang tím, thứ tự ô 1→2→3 liền mạch, chỉ số thật |
| Farm Unit Reveal (`Shigeo (Mob)`) + 5/10 | **PASS** | 3D capture `Redesign_3_Shigeo_Farm_5of10`: Hiển thị `+240 → 3,000 / Wave`, `550 Yen Cost`, `Farm · Limit 3` |
| Legendary Character Reveal (`All Might`) + 8/10 | **PASS** | 3D capture `Redesign_4_Legendary_AllMight_8of10`: Hào quang vàng kim nhiều lớp, tư thế anh hùng, `110 DMG`, `8s SPA` |
| Mythic Character Reveal (`Gojo Satoru`) + 10/10 | **PASS** | 3D capture `Redesign_5_Mythic_Gojo_10of10`: Hào quang đa sắc 3 vòng, đủ 10/10 chân dung 3D có viền Rarity |
| Summon x1 + Click Continue | **PASS** | `x1TopBarHidden=true`, `x1FinishedOnClick=true` |
| Skip All & Camera / DOF / HUD / Avatar Cleanup | **PASS** | `CamType=Custom`, `FOV=70.0`, `Stage=nil`, `Gui=nil`, `DOF=nil`, `Mood=nil`, `WalkSpeed=16.0`, `HeadLTM=0.00`, `LobbyHud=true` |
| Security Scan (`Recover`) | **PASS** | `Recover=0` trong bản RC |
| Node Regression (`studio-sync.test.mjs`, `telemetry.test.mjs`) | **PASS** | 7/7 + 4/4 tests passed |

---

## 4. Công việc đang dang dở & Bước tiếp theo

- Không có hạng mục nào bị treo trong phạm vi Summon Animation Redesign.
- **Gợi ý kiểm thử thủ công bổ sung (tùy chọn):** Người dùng có thể bấm trực tiếp **Summon ×1** và **Summon ×10** tại khu SUMMON trong Lobby để cảm nhận toàn bộ nhịp chuyển cảnh 5.2s của cổng không gian và thử xoay nhân vật bằng phím `Q`/`E` hoặc chạm trên Mobile.
