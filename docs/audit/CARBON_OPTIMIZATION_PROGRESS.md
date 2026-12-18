# Deck Defenders — Carbon Optimization & System Polish Progress

Cập nhật: 12/12/2026 (Asia/Bangkok)
Branch: `audit/full-project-review` · RC: `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl` · `BuildVersion=hero-limits-v2`

---

## Giai đoạn A — Performance & Combat (COMPLETED)

### 1. Lỗi phát hiện & Nguyên nhân
1. **Server Heap churn cao & frame spike khi nhiều quái + trụ hoạt động đồng thời (`+6.489 KB` trong `4,5s`, spike `64,69 ms`)**:
   - `EnemyMover.luau` tạo 1 coroutine `while task.wait(0.03)` riêng cho từng quái, cấp phát `RaycastParams` mới mỗi quái, raycast mặt đất ở `33 Hz`/quái (`~1.000 raycasts/s` với 30 quái) và ghi lẻ từng `root.CFrame`, đồng thời không gọi `animTrack:Destroy()` khi dừng.
   - `TowerServer_server.luau` cho từng trụ quét `EnemyFolder:GetChildren()` + `FindFirstChildOfClass("Humanoid")` + `GetAttribute("DeckMatchId")` độc lập mỗi `0,1s`, quét lại `towerModel:GetDescendants()` để tìm `Motor6D` mỗi đòn đánh, và không hủy `Tween` khớp cũ khi tạo pose mới.
2. **Lỗi xuyên hitbox (Tunneling) ở Line AoE của Broly (`electricslam`) và Gojo (`Hollow Purple`)**:
   - `sweepPurple` chỉ kiểm tra dải `[previous, front]`. Quái đi **ngược chiều tiến về phía trụ** vượt qua mốc `front` giữa 2 frame khiến frame kế tiếp có `along < previous` và bị bỏ sót sát thương (`0 DMG`).
3. **Lỗi raycast mặt đất khi All Might nhảy (`Detroit Smash`)**:
   - `groundRay` không loại trừ `Character` của người chơi (All Might có thể đáp lên đầu người chơi đứng gần quái) và hủy lượt đánh (mất cooldown `8s`) nếu raycast hụt ở mép địa hình/Boss cao.
4. **Lỗi hiển thị giá nâng cấp, `minSPA` và listener trong `UnitInfoController.client.luau`**:
   - Hàm cục bộ `getUpgradeCost` hard-code giá gốc `500` cho 7/11 Unit (khiến UI hiện `¥400` thay vì giá thật của Server: Zuki `¥880`, All Might `¥960`, Broly `¥800`...), chỉ kiểm tra `minSPA` cho Zuki (bỏ sót All Might `minSPA = 8s`), và chỉ gắn `GetAttributeChangedSignal("Level")` cho Gojo/Farm.
5. **Lỗi Damage Numbers không hiển thị & lỗi chính tả API trong `HUD.client.luau`**:
   - `watchEnemy` lắng nghe attribute `HP`/`Health` không tồn tại trên quái (Server dùng `Humanoid.Health`) và gọi sai tên hàm `FindFirstChildWhichA("BasePart")` (thiếu `Is`).
6. **Watcher VFX polling `Heartbeat` 60 Hz & rủi ro trùng tên `Workspace.VFX`**:
   - `UnitSkillVFX.luau` dùng `RunService.Heartbeat` trên từng hiệu ứng `Broly`/`Zuki`/`AllMight`/`GojoImpact` chỉ để kiểm tra `GamePhase` và `IsDescendantOf(workspace)`.
   - Place hiện có 2 Folder cùng tên `Workspace.VFX` (1 folder rỗng runtime, 1 folder chứa `36` tài nguyên VFX mẫu `1.565` descendants). Xóa trắng `ClearAllChildren()` trên `Workspace.VFX` sẽ làm mất tài nguyên mẫu nếu không phân biệt cờ runtime.

### 2. File đã sửa
- `src/ReplicatedStorage/Modules/EnemyMover.luau` — Gom toàn bộ quái về **1 vòng `RunService.Heartbeat` tập trung** (tự ngắt khi `0` quái), dùng chung 1 `RaycastParams`, giảm tần suất raycast mặt đất xuống `~7 Hz` kèm nội suy mượt theo trục Y, gom cập nhật vị trí qua `workspace:BulkMoveTo`, và gọi `animTrack:Destroy()` khi dừng.
- `src/ServerScriptService/TowerServer_server.luau` — Thêm snapshot quái hợp lệ dùng chung mỗi frame `Heartbeat` (`getEnemySnapshot`), cache `Motor6D` `O(1)` (`motorCache`), quản lý vòng đời `activeJointTweens` (`Cancel` + `Destroy`), sửa `sweepPurple` kiểm tra `[-1.0, front]` kết hợp `hit[enemy] = true` (chống xuyên hitbox và chống tính trùng sát thương), loại trừ `Character` người chơi + fallback mặt đất cho `AllMight`, gắn cờ `DeckRuntimeVFX = true` cho VFX server, phản hồi `RE_Upgrade` cho mọi Unit.
- `src/ReplicatedStorage/Modules/UnitSkillVFX.luau` — Thay polling `Heartbeat` bằng watcher hướng sự kiện (`AncestryChanged`, `GetAttributeChangedSignal("GamePhase" / "DeckMatchId")`) cho toàn bộ VFX kỹ năng, bổ sung `activeZukiVFX` chống chồng hiệu ứng Zuki, giữ nguyên 100% chất lượng Model/Texture/Particle/VFX gốc và `duration = 2.4s` của Zuki.
- `src/StarterGui/GameUI/HUD.client.luau` — Sửa `FindFirstChildWhichIsA("BasePart")` và nối `Humanoid.HealthChanged` tự dọn qua `Destroying:Once`.
- `src/StarterGui/UnitInfoGui/UnitInfoController.client.luau` — Đồng bộ `UnitLoadout.upgradeCost`, `config.minSPA`, `config.name` và listener `Level` cho đủ 11 Unit.
- `src/StarterPlayer/StarterPlayerScripts/PlacementClient.client.luau` — Tôn trọng cài đặt `Skill VFX` trong Battle Settings (mặc định `ON` giữ nguyên 100% VFX gốc) và cache `ghostParts` thay vì `GetDescendants()` lặp lại khi đặt trụ.
- `src/ServerScriptService/GameManager.server.luau` — Chỉ dọn Instance có `DeckRuntimeVFX == true` khi kết thúc trận, bảo toàn tuyệt đối folder VFX mẫu của người dùng.

### 3. Bằng chứng Trước & Sau (Play Test 22 Trụ đủ 11 Unit + 30 Quái di chuyển trong 4,5s)
- **Trước tối ưu**:
  - Server: `AvgFPS = 59.3 | AvgMs = 16.86 ms | P95Ms = 18.07 ms | Heap: 104.269 -> 110.758 KB (+6.489 KB) | TotalDmg = 2.706`
  - Client: `P95Ms = 68.03 ms | MaxMs = 91.47 ms | SawDamagePopups = 0`
- **Sau tối ưu**:
  - Server: `AvgFPS = 59.6 | AvgMs = 16.79 ms | P95Ms = 18.14 ms | Heap: 88.093 -> 93.125 KB (+5.032 KB, giảm 22,5% rác cấp phát Luau Heap) | TotalDmg = 2.775`
  - Client: `P95Ms = 67.67 ms | MaxMs = 88.44 ms (giảm 3,03 ms đỉnh frame) | SawDamagePopups = 240`

### 4. Kết quả kiểm thử Combat nâng cao (Studio Play Test)
- **11/11 Unit Registry, Model, Limits**: `4` mỗi Unit chiến đấu, `3` cho `Shigeo` (lần đặt thứ 4 trả đúng `HeroLimit`), tổng `8`/người chơi (`OwnerLimit`).
- **All Might (`Secret`)**: Tổng 8 tick DoT (`math.floor(dmg * i / 8) - math.floor(dmg * (i-1) / 8)`) khớp chính xác `100%` sát thương ở mọi cấp `Lv.0..Lv.8`, `SPA = 8s`, `minSPA = 8s`.
- **Broly (`electricslam` Line AoE)**: Quái lao trực diện ngược chiều tốc độ `26 studs/s` nhận đúng **1 lần `80 DMG`** (không xuyên hitbox, không tính trùng).
- **Gojo (`Lv.4 Hollow Purple` Line AoE)**: Quái lao trực diện ngược chiều nhận đúng **1 lần `140 DMG`** (không xuyên hitbox, không tính trùng).
- **Zuki (`Thunder God`)**: `SPA = 6.0s`, `minSPA = 6.0s`, quái chết giữa lúc lấy đà `0.25s` không gây lỗi; nâng cấp giữa kỹ năng lên `Lv.1` giữ `SPA = 6.0s`; bán trụ giữa lúc `ZukiOriginalVFX` đang phát hủy ngay lập tức VFX trên Client (`VFXAfterSell = nil`) và hoàn đúng `70%` tiền đầu tư (`+1.386 ¥` trên tổng `1.980 ¥`).

---

## Giai đoạn B, C, D — Kết quả kiểm chứng & Trạng thái phối hợp Codex

### 1. Summon & ProfileStore (Giai đoạn B)
- **PASS kiểm thử module `SummonTransaction` trong Studio**:
  - Tỷ lệ chính xác trên tổng trọng số `10.000`: Rare `65%`, Epic `25%`, Legendary `8,99%`, Mythic `1%` (`Gojo 0,5%`, `Zuki 0,5%`), Secret `0,01%` (`AllMight`).
  - Các ca biên PASS: `InvalidCount` (count=5), `NotEnoughGems` (`49` cho x1, `499` cho x10), kích hoạt đồng thời `LegendaryPity=49` & `MythicPity=199` (ưu tiên Mythic, reset cả hai về `0`, không bao giờ cấp nhầm Secret), trúng `Secret` tự nhiên ở `199` Pity (giữ nguyên `AllMight` và bảo toàn Pity `49/199`), tính bất biến của bảng `profile` trước khi commit (thoát giữa giao dịch không làm hỏng dữ liệu gốc), bảo toàn quyền sở hữu `AllMight` cũ.
  - Xác nhận `9.999.999.999` Gems chỉ cấp khi `RunService:IsStudio() and not persistentTest and player.UserId == [ID kiểm thử đã ẩn]`; `ProfileTemplate.Gems = 0`; store kiểm thử là `DeckDefenders_Test_V1` (không chạm `OriginalData1`).
- **Persistence thực tế với DataStore (`ProfileStore`)**: `BLOCKED` cho báo cáo PASS persistence cuối nếu chưa bật phiên kiểm thử DataStore tách biệt sau khi Codex hoàn tất tích hợp `LobbyService.server.luau`.

### 2. Bảo mật (Giai đoạn C)
- **Đã gia cố**: `src/ServerScriptService/LobbyManager.server.luau` (`TeleportToBattle` chặn người chơi đang ở trong trận `DeckMatchId ~= nil` hoặc có `DeckLoadout` rỗng `LoadoutEmpty`, đồng bộ với `LobbyService`).
- **Quét bảo mật `145` Script trong Place Studio**:
  - `Recover = 0`, không có `loadstring`, `getfenv`/`setfenv`, hoặc `require(assetId)` lạ.
  - **Phát hiện cần dọn trong Edit Mode sau khi Codex hoàn tất phiên đồng bộ**:
    1. `Workspace.The Void.Model.Part.Script` (`Enabled`, nằm tại `(781.2, 31.5, -595.3)` trong vùng Battle) gọi `TeleportService:Teleport(11125800394, player)` sang Place ngoài. Cần đặt `Disabled = true` (giữ Instance theo manifest nhưng tắt thực thi).
    2. `Workspace.Model.extra.drip goku.read then delete lol` gây lỗi cú pháp dòng 1 khi khởi động Server.
    3. `Workspace.Vfx.Some sort of thing.Rotate` & `Spin` chạy 2 vòng `while true do ... wait() end` vô hạn trên Server trong gói VFX trưng bày.

### 3. DDA & Regression (Giai đoạn D)
- **PASS kiểm thử `DifficultyController` & `StageResolver` trong Studio**:
  - `Fixed Mode` luôn giữ hệ số `1.0` ở mọi mức hiệu suất.
  - `DDA` chỉ tính ở `wave_end` cho Wave kế tiếp, không sửa HP quái đang sống.
  - `EMA` (`alpha = 0.35`), `Deadband` (`|error| <= 0.05` giữ nguyên hệ số), `Clamp` chặt trong `[0.80, 1.25]`, từ chối `NaN`/`Inf`/dữ liệu âm.
  - `Act 1` (`5` waves, `void-legacy-v1`) và `Act 3` (`15` waves, `stone-path-v1`, Boss ở wave 15) hoạt động đúng.
- **PASS Regression Node**:
  - `node tests/studio-sync.test.mjs`: **7/7 PASS**
  - `node tests/telemetry.test.mjs`: **4/4 PASS**
  - `git diff --check`: **PASS**

---

## Công việc còn lại & Trạng thái Tạm dừng An toàn (Codex Guard)

- **Lý do tạm dừng ghi thêm vào `LobbyService.server.luau` và tạm hoãn `save_place` ở bước cuối**:
  - Phát hiện **Codex đang hoạt động đồng thời trên workspace lúc `21:33 – 21:36`** (cập nhật `LobbyService.server.luau`, `LobbyController.client.luau`, `GameManager.server.luau`, `TowerServer_server.luau`, `tools/studio-sync-manifest.json` cho Content Expansion).
  - Toàn bộ tối ưu Giai đoạn A của phiên này trong `EnemyMover.luau`, `TowerServer_server.luau`, `UnitSkillVFX.luau`, `HUD.client.luau`, `UnitInfoController.client.luau`, `PlacementClient.client.luau`, `GameManager.server.luau` và `LobbyManager.server.luau` **đã được bảo toàn nguyên vẹn 100%** trên đĩa và qua `7/7` `studio-sync.test.mjs`.
  - Theo đúng quy tắc **"Không làm việc đồng thời với Codex / Không sửa cùng file với Codex"**, phiên này dừng ghi file dùng chung để tránh xung đột.
- **Bước tiếp theo ngay khi Codex kết thúc**:
  1. Chạy `tools/generated/studio-one-click-sync.luau` (hoặc đồng bộ MCP) để nạp bản gộp cuối cùng vào `DeckDefenders-hero-limits-v2-RC.rbxl`.
  2. Tắt `Disabled = true` cho `Workspace.The Void.Model.Part.Script`, `Rotate`, `Spin` và xóa script rác `read then delete lol` trong Edit Mode, quét lại bằng `tools/studio-security-scan.luau`.
  3. Bổ sung hàm sanitize dữ liệu persistent bị hỏng vào `refreshPersistentLobby` trong `LobbyService.server.luau` và lưu `DeckDefenders-hero-limits-v2-RC.rbxl`.
