# Deck Defenders

**Game thủ thành 3D trên Roblox với cơ chế điều chỉnh độ khó động (DDA)**
Đồ án chuyên ngành CMP436 · Khoa Công nghệ thông tin · HUTECH · HK1 2026–2027

Người chơi chọn đội hình sáu vị trí, bố trí Unit dọc đường đi và dùng Yen để nâng cấp phòng tuyến. Đề tài nghiên cứu cách điều chỉnh HP của đợt quái tiếp theo dựa trên kết quả chơi, đồng thời giữ một chế độ Fixed làm đối chứng.

[Video gameplay · MP4, 12 giây](docs/gameplay.mp4) · [Kết quả và giới hạn v1.0](docs/audit/FINAL_RELEASE_REPORT.md) · [Quy trình thực nghiệm](docs/audit/EXPERIMENT_PROTOCOL.md)

![Đòn tấn công diện rộng trên đường đi của quái trong Act 1](docs/combat.jpg)

Ảnh và video trích từ các lượt QA trong Studio. Video đã bỏ âm thanh. HUD có thể khác bản hiện tại. **Chưa có liên kết trải nghiệm Roblox được xác minh**. Bản RC cục bộ có PlaceId và GameId bằng 0.

## Chạy thử trong Roblox Studio

1. Cài Roblox Studio và Node.js 24. Lấy mã nguồn từ [repository](https://github.com/phunglethienvu2005-beep/Deck-Defenders) và dùng nhánh `audit/full-project-review` trong lúc chờ phát hành. README và tài liệu v1.0 được công bố trước để phục vụ đánh giá. Mã nguồn trên GitHub có thể ở mốc trước RC đã nghiệm thu; đối chiếu fingerprint trong báo cáo trước khi chạy Verify.
2. Xin bản RC đã được cấp quyền từ nhóm đồ án. Mở **File → Open from File** và chọn `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl`. RC nằm ngoài Git. Bản gốc `TowerDefense_DoAn.rbxl` là đầu vào cho công cụ đối chiếu. Chỉ clone repo chưa đủ để dựng lại bản đồ, rig và VFX hiện hành.
3. Trong Edit Mode, kiểm tra `ServerScriptService.GameManager` có BuildVersion `hero-limits-v2`. Để kiểm tra Source, chạy lệnh dưới tại thư mục gốc bằng PowerShell, rồi dán vào Command Bar của **đúng RC**. Đây là bước Verify. Nếu sai đích hoặc Source, dừng và đối chiếu [manifest](tools/studio-sync-manifest.json).

```powershell
node tools/generate-studio-sync.mjs
if ($LASTEXITCODE -eq 0) { Get-Content -Raw -Encoding UTF8 tools/generated/studio-verify.luau | Set-Clipboard }
```

4. Giữ `DeckUsePersistentTestProfiles` tắt và dùng hồ sơ bộ nhớ. Không cần bật API Services. Nhấn **F5**, mở **Collection**, trang bị Unit, chọn **Play → Story → World 1 → Act 1 → Normal → Select Stage → Start**.
5. Chọn Unit trên Hotbar, đặt cạnh đường đi, quan sát Yen và HP căn cứ. Chọn trụ để nâng cấp hoặc bán. Khi trận kết thúc, thử Replay hoặc Return. Nhấn **Stop** để trở lại Edit Mode.

![Góc nhìn người chơi, HP căn cứ, số wave, Yen và sáu ô Hotbar](docs/act-1.jpg)

## Đội hình và tiến trình

| Độ hiếm | Xác suất cơ sở của nhóm | Unit trong Standard Banner |
|---|---:|---|
| Rare | 65% | Ice Hero, Crimson Hero |
| Epic | 25% | Xiao, D4C, Shigeo (Mob) |
| Legendary | 8,99% | King Crimson, Flame (Ace), Broly (LSSJ) |
| Mythic | 1% | Gojo Satoru, Zuki |
| Secret | 0,01% | All Might |

- **Summon** dùng 50 Gems cho một lượt hoặc 500 Gems cho mười lượt. Server xử lý [xác suất, Shards và Pity](src/ServerScriptService/ServerSource/Server/SummonTransaction.lua). Mốc Legendary là 50, Mythic là 200. Pity không cấp Secret.
- **Collection** quản lý Unit sở hữu, Equip và Unequip. Sáu vị trí đội hình độc lập với giới hạn đặt từng loại trong trận. [UnitLoadout](src/ReplicatedStorage/Modules/UnitLoadout.luau) là nguồn cấu hình chung.
- **Combat** gồm tấn công theo đường thẳng, vùng tròn, làm chậm và sát thương theo thời gian. Shigeo hỗ trợ kinh tế. Server xác thực vị trí, chủ sở hữu, số dư Yen, nâng cấp và bán.
- **Player Progression** gồm XP, Level, Quest ngày và tuần, Achievement, Daily Rewards, Unit Index, thống kê, lịch sử trận và hướng dẫn chín bước. Phần thưởng trong hồ sơ QA chưa phải bảng thưởng chính thức.

## Kiến trúc

Roblox Studio chạy Luau theo mô hình client–server. Client hiển thị giao diện, nhận thao tác và dựng hiệu ứng. Server quyết định kết quả trận, giao dịch và tiến trình.

```mermaid
flowchart LR
  C[StarterGui và StarterPlayer] <-->|RemoteEvent / RemoteFunction| L[LobbyService]
  C <-->|Lệnh đặt và nâng cấp| T[TowerServer]
  L --> G[GameManager]
  G --> E[EnemyService và wave]
  G <--> D[DifficultyController]
  T --> E
  G --> P[Progression]
  L --> P
  L --> S[SummonTransaction]
  L --> H[Hồ sơ bộ nhớ hoặc ProfileStore]
  H -. QA cách ly .-> DS[(Roblox DataStore)]
  G --> A[Telemetry và CSV]
```

| Thư mục | Điểm bắt đầu |
|---|---|
| [src/ReplicatedStorage](src/ReplicatedStorage) | Module dùng chung, cấu hình, giao diện, VFX và thư viện |
| [src/ServerScriptService](src/ServerScriptService) | Lobby, trận, giao dịch, tiến trình và DDA |
| [src/StarterGui](src/StarterGui) và [src/StarterPlayer](src/StarterPlayer) | HUD, menu và điều khiển |
| [tools](tools) và [tests](tests) | Đọc RBXL, đồng bộ có kiểm tra, phân tích log và kiểm thử |
| [docs/audit](docs/audit) | Báo cáo theo từng mốc. Dùng ngày và fingerprint để phân biệt các phiên bản |

## Chạy kiểm thử bằng Docker

Container chạy bộ kiểm thử tự động (biên dịch Luau, spec DDA, đặt trụ, loadout, dash, telemetry, studio-sync). Bản place `.rbxl` vẫn chạy trong Roblox Studio.

```bash
docker build -t deck-defenders-test .
docker run --rm deck-defenders-test
```

GitHub Actions chạy cùng bộ kiểm thử và bước docker build/run ở mỗi lần push (`.github/workflows/ci.yml`).

## Fixed và DDA

**Fixed** giữ hệ số bằng 1. **DDA** cũng khởi đầu ở 1. Sau wave hợp lệ, [DifficultyController](src/ServerScriptService/DifficultyController.luau) tính điểm từ tỷ lệ hạ quái (55%), tỷ lệ HP căn cứ (30%) và tốc độ hoàn thành (15%). Điểm làm mượt bắt đầu ở 0,75 và nhận 35% trọng số từ mẫu mới.

Khi sai lệch so với 0,75 vượt 0,05, hệ số thay đổi bằng 0,4 lần sai lệch, tối đa ±0,08 mỗi wave, trong khoảng 0,80–1,25. [GameManager](src/ServerScriptService/GameManager.server.luau) tính HP khi spawn bằng `max(1, round(HP gốc × hệ số độ khó × hệ số wave))`.

Log QA đã ghi nhận DDA tăng trong Act 1. Cần thử cùng Act, build, đội hình và điều kiện đầu trận để đánh giá tác động đến tỷ lệ thắng. Xem [bảng trước và sau](docs/audit/FINAL_RELEASE_REPORT.md) và [log được tổng hợp](docs/audit/RUNTIME_TEST_REPORT.md).

## Kết quả trước và sau tối ưu

[Phép đo Carbon](docs/audit/CARBON_OPTIMIZATION_PROGRESS.md) dùng 22 trụ thuộc 11 loại và 30 quái di chuyển trong 4,5 giây ở Studio.

| Chỉ số | Trước | Sau |
|---|---:|---:|
| FPS trung bình server | 59,3 | 59,6 |
| Frame time P95 server | 18,07 ms | 18,14 ms |
| Frame time P95 client | 68,03 ms | 67,67 ms |
| Mức tăng Luau Heap server | 6 489 KB | 5 032 KB |

Mức tăng heap thấp hơn khoảng 22,45% trong hai mẫu ngắn. P95 phía server tăng nhẹ. Chưa có cơ sở kết luận về rò rỉ bộ nhớ dài hạn. [Báo cáo phát hành](docs/audit/FINAL_RELEASE_REPORT.md) phân loại 12 lỗi đã sửa trong Phase 1 và trình bày bằng chứng về cleanup, Fixed, DDA và regression.

## Kiểm thử

Tại thư mục gốc, chạy bằng Node.js 24 và Git. Hai bộ test bao phủ đồng bộ Studio và xử lý telemetry.

```sh
node --test tests/studio-sync.test.mjs tests/telemetry.test.mjs
git diff --check
```

Nếu đã có bản luau-web 1.4.0 được rà soát, truyền đường dẫn thật đến tệp JS cho runner. Lệnh cuối chỉ dùng khi có log QA cục bộ.

```sh
node tests/run-luau.mjs ./node_modules/luau-web/src/index.js
node tests/run-progression.mjs ./node_modules/luau-web/src/index.js --final-only
node tools/analyze-telemetry.mjs reports/local/input.log reports/local/act3.csv 3 world_1
```

Xem [kết quả QA](docs/audit/FINAL_QA_REPORT.md) để phân biệt test mô phỏng, Play Test và kiểm tra trực quan. Không đưa log thô hoặc hồ sơ người chơi lên Git.

## Quyền sử dụng và công cụ

Xem [LICENSE](LICENSE) và [nguồn tài nguyên bên thứ ba](THIRD_PARTY_NOTICES.md). ChatGPT, Codex và Google Antigravity hỗ trợ phân tích, lập trình, kiểm thử và biên soạn tài liệu. Quyền đối với model, nhân vật, animation và VFX được xét riêng.
