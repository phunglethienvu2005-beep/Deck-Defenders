# Deck Defenders — Final QA & Stability

Ngày kiểm thử: 12/12/2026 (Asia/Bangkok). Nhánh `audit/full-project-review`.
Bản RC: `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl`. BuildVersion `hero-limits-v2`.
Bundle đầu vào: `c941298fc184733a2e10d9f8c712d92a71991140246f584675ba8c49584aa7e9`.

| Hạng mục | Trạng thái và bằng chứng |
| --- | --- |
| Level Up trong trận | **PASS runtime.** Play Test Act 1 dùng fixture 920 XP chỉ cho tài khoản dev trong bộ nhớ. Wave 1 cho 15 XP (25 · 935/940); wave 2 cho 15 XP (26 · 10/975). Bộ theo dõi nhận đúng hai lần đổi XP trong cửa sổ này. |
| Level Up UI | **PASS runtime.** Label thật hiển thị `Level 26 · 10 / 975 XP`. Tín hiệu TextColor3 ghi vàng RGB xấp xỉ 255/207/104 rồi chuyển dần về trắng. |
| Broly và Gojo | **PASS module/fixture Studio.** Dùng Source `sweepPurple` thật với tọa độ và frame giả lập theo từng kỹ năng. Hai mục tiêu trong vùng, mục tiêu lao nhanh và mục tiêu đi vào vùng đã quét nhận đúng một hit; sau trụ, ngoài bề rộng và ngoài tầm nhận 0 hit. **NOT RUN** ma trận kiểm chứng với quái thật trong trận, đặc biệt Gojo Lv.4. |
| Claim rời phiên và retry | **BLOCKED** kiểm chứng bền vững vì RC local không có môi trường lưu có session lock. Claim đồng thời và retry trong cùng phiên đã PASS ở Phase 4. Phiên này không suy ra hành vi reconnect từ adapter bộ nhớ. |
| Persistence | **BLOCKED**. PlaceId và GameId đều bằng 0. Không bật API Services, không publish, không ghi OriginalData1. Cần Experience QA cách ly được chỉ định và cấp quyền để kiểm tra reconnect. |
| DDA | **BLOCKED** runtime so sánh. Auto-review trước đó từ chối bật cờ DDA ở Edit Mode; Phase 5 không đổi cờ và không thử đường vòng. Thiết kế đối chứng bên dưới. |
| Bảo mật | **PASS trong phạm vi snapshot.** Edit Mode thấy script Teleport ngoài, Rotate, Spin vẫn tắt; snapshot Gameplay ở Intermission không có mẫu teleport ngoài, Recover, loadstring hoặc require số trong các container Towers, Enemies và VFX đang có. Chưa bắt đủ mọi mẫu clone ngay trong mọi kỹ năng. |
| Regression | **PASS module:** hai spec Progression trong Studio Server. **PASS regression:** 11/11 Node; `git diff --check`. |

## Mobile

Preset iPhone 6 Plus, viewport 735×413. Chỉ nghiệm thu những phần xuất hiện trong ảnh.

| Màn hình | Kết quả |
| --- | --- |
| Collection, Summon | **PASS visual cho khung/nhãn nhìn thấy.** Cả hai mở bằng nút Lobby; khung, nhãn chi phí, rarity và nút chính nằm trong viewport. Ô preview 3D trống trong ảnh, nên preview **chưa nghiệm thu**. Không chạy lượt roll trong ca này. |
| Daily Rewards, Achievement, Unit Index | **PASS visual cho vùng đầu mỗi panel.** Quan sát được Day 1 Available, Day 2 Locked, tiến độ thành tựu và All Might Secret 0,01%. Nội dung dài dùng vùng cuộn. |
| Battle HUD, Hotbar | **PASS visual cho ảnh wave 1.** 6 slot, Yen, Wave, Base HP và Enemy Count nằm trong viewport. |
| Player Statistics, Match History, Tutorial | **PASS visual cho vùng nhìn thấy.** Profile mở Statistics sau Return Lobby, History hiển thị hàng Victory/Fixed/Act 1/Wave 5, Tutorial mở được qua cuộn tab. Ký tự mũi tên của Tutorial hiện ô vuông; sửa thành nhãn `Next:` và xác minh lại trên preset iPhone 6 Plus bằng nút thật. |
| Upgrade Panel | **NOT RUN** visual. |

## Trận QA và kiểm tra cuối

- **PASS runtime Victory và Return Lobby**: Act 1 Normal Fixed, MatchId bắt đầu bằng 09d63052, 5 wave, 92 kill, 1 Boss, 18.059 HP sát thương, 3.885 Yen thưởng và 210 XP trong 149 giây. Sau kết quả quan sát 0 Enemy và 0 Tower. Return đưa nhân vật về Lobby, nút Profile hoạt động. Không đo FPS/Memory trong hai trận với cùng điều kiện. Replay, Defeat, Sell đang phát VFX và audit vòng đời Connection/Tween **NOT RUN** trong Phase 5.
- Fixture 920 XP đã được hoàn nguyên trước lần khởi chạy cuối. Snapshot sạch trả Level 25, XP 0, ngưỡng 940. Không lưu dữ liệu fixture. Source thay đổi duy nhất là nhãn hướng dẫn trong `PlayerProgressionViews.luau` thuộc phạm vi game.
- **PASS module DDA:** Studio chạy `DifficultyController.spec.luau` với Fixed, wave dễ/khó, giới hạn, wave rỗng và reset trạng thái Replay. Kết quả không thay cho đối chứng DDA thực tế.
- **PASS Source:** 45/45 Source Edit Mode khớp repository trước khi lưu RC. Bundle sau sửa UI `93d7fc75f8bfda9a3afaaeca09d9358d01be587cf2e3661f8d649a1c16d3fe3a`. Bản lưu cuối ở Edit Mode, tắt Device Simulator.

## Đối chứng Fixed và DDA

Dùng đúng RC và fingerprint trên cho cả hai lượt. Chọn Act 1 Normal, cùng số người, đội hình và điểm đặt, cùng quy tắc nâng cấp, mục tiêu, skip và mức đồ họa. Chỉ biến đổi DifficultyMode bằng một cấu hình kiểm thử được phê duyệt. Ghi `match_start`, `wave_end`, `match_end`, HP quái mới và dữ liệu FPS/frame time theo cùng cửa sổ ở cùng wave; đánh dấu mọi lượt là QA. Fixed phải giữ hệ số 1; DDA phải bắt đầu 1 và chỉ áp dụng hệ số tiếp theo lên quái mới. Thử Act 3 sau khi có hai lượt Act 1 hợp lệ. Dùng cùng kịch bản Replay và Return để đo snapshot trước trận, tại wave đã chọn và sau cleanup. Không dùng mẫu thời gian ngắn để kết luận về leak.

## Bàn giao backend trong lúc Antigravity dùng Studio — 13/12/2026

- **PASS runtime, lượt trước:** Replay sau Victory Act 1 mở MatchId mới. Snapshot tại Victory và tại Intermission đầu của Replay đều có 0 Enemy, 0 Tower, 0 VFX theo bộ đếm `DeckRuntimeVFX` và `*OriginalVFX`. Sell Zuki trong lúc `ZukiOriginalVFX` chạy dọn bản sao sau khoảng 49 ms và trụ được xóa.
- **FAIL visual trên RC hiện lưu:** Upgrade Panel ở preset iPhone 6 Plus bị Battle HUD che và nút đóng bị cắt cạnh trên. Repository đã có bản sửa compact cục bộ trong `UnitInfoController.client.luau`; Source của file này trong RC đĩa chưa có bản sửa. Chờ đối chiếu với Antigravity trước khi áp dụng và chụp lại. Không ghi lại kết quả này thành 45/45 Source khớp hiện tại.
- **BLOCKED:** Persistence, ca ngắt kết nối giữa claim có session lock và Fixed–DDA runtime. Lượt trước bộ duyệt tự động không thực thi fixture Defeat vì hết hạn mức. Defeat → Return Lobby vẫn chưa có bằng chứng; Return sau Victory đã PASS trước đó.
- **NOT RUN:** Hitbox Gojo/Broly với quái thật ngoài biên, Connection/Tween/Memory qua nhiều trận và claim qua UI mới. Kết quả cleanup Instance ở trên không đo vòng đời connection.
- Fixture mới `tests/FinalBackendQA.spec.luau` kiểm tra hai nhánh retry khi mất phản hồi (bản nháp chưa lưu và bản đã commit), Gems/XP chỉ cộng một lần, sequence Summon trùng, reset Daily/Weekly đúng biên UTC, vòng điểm danh 7 ngày và loại sát thương trễ từ trận cũ sau Replay. Chạy riêng bằng `node tests/run-progression.mjs <luau-web/src/index.js> --final-only`. **BLOCKED thực thi Luau cục bộ:** không tìm thấy compiler/luau-web. Đây là fixture trạng thái, chưa mô phỏng ProfileStore thật. `node --check` runner và `git diff --check` PASS. Giữ bằng chứng regression 11/11 đã có, không chạy lại.

### Hợp đồng hiện có cho UI

| Dữ liệu | Cách đọc |
| --- | --- |
| Quest và Achievement | `snapshot.goals.daily/weekly/achievements` có `rows`, `period`, và `resetsAt` cho Daily/Weekly. Hàng có `id/title/description/icon/progress/target/claimed/reward`. Achievement không có giờ reset. Claim khả dụng khi đủ target và chưa claimed. |
| Daily Rewards | `snapshot.attendance` có `period`, 7 hàng `day/reward/status` và `nextClaimAt` khi cần đợi. Dùng `status` để phân biệt Claimed, Available, Locked. |
| Unit Index | `snapshot.index` có `rows/collected/total`. Tôn trọng `owned` và dùng giá trị dự phòng khi chỉ số hoặc tỷ lệ vắng mặt. |
| Statistics và History | `snapshot.stats` là bộ đếm server; `winRate` và `playSeconds` có thể vắng mặt. `snapshot.history` trong Studio là QA. Hiển thị N/A nếu thiếu Damage, thưởng, XP hoặc hệ số. |
| Claim và Level | Gọi `DeckProgression("claim", group, id, period)` với kỳ của snapshot. Thành công trả snapshot đầy đủ; thất bại trả `{error = ...}`. Sau Busy/SavePending hoặc reconnect, tải snapshot lại thay vì tự cộng Gems/XP. `xp` có `level/xp/required`, với `required=0` ở trần cấp. |

`resetsAt` và `nextClaimAt` là Unix giây. `period` là khóa kỳ dùng để gửi lại server, không dùng làm timestamp hiển thị. Sau bàn giao, ưu tiên tái hiện Defeat → Return, kiểm tra lại Upgrade Panel và claim bằng UI thật, rồi đối chiếu Source theo từng file trước khi đồng bộ RC. Không thay đổi interface, gameplay, Studio hoặc RBXL trong phiên làm việc song song.

## Nghiệm thu sau bàn giao UI — 13/12/2026

- **PASS module:** `FinalBackendQA.spec.luau` chạy trên các module thật trong Studio Server. Fixture ban đầu trả `InvalidRequest` vì tuần UTC thử nghiệm có khóa kỳ âm ở mốc Unix. Dời fixture một tuần và giữ nguyên validation game.
- **PASS runtime, Defeat → Return:** Hồ sơ Studio bộ nhớ. Kích hoạt Defeat bằng cách đặt BaseHealth về 0 trong Play Test, để server tự xử lý kết quả. History ghi Defeat, Enemy/Tower/VFX đều bằng 0 sau trận, avatar về Lobby (X≈460 từ X≈702).
- **PASS runtime, Claim qua Quest UI mới:** Claim Collector thành công ổn định ở phía server, cộng đúng 100 Gems vào hồ sơ bộ nhớ và đặt đúng ID `collector` thành claimed. Đã đối chiếu tab Daily (0/100, 20 Gems), Weekly (0/2.000, 100 Gems) và Achievement (First Victory 0/1, 25 Gems), cùng countdown Daily/Weekly. Snapshot server cho Day 1 Available; Daily Rewards visual và các tab Index/Stats/History/Guide chưa xác minh lại trực tiếp trong lượt này. Mở/đóng modal hoạt động và blur đã dọn.
- **PASS visual, Mobile Upgrade:** iPhone 6 Plus 735×413, chọn IceHero trong trận. Nút đóng, Sell và Upgrade nằm trong khung; HUD không che các nút. Giữ bản sửa responsive của Antigravity, không chồng thêm bản cục bộ.
- **PASS regression:** Node 11/11 và git diff --check. Hợp nhất hai Source UI chỉ khác chú thích, tạo bundle `63f8d50678d1d30275d8669104fffb70f7613cc6719ca4ad3e45f18fa1b77bad`. Lưu đúng RC ở Edit Mode. Gameplay, interface và thiết kế UI giữ nguyên.
- **NOT RUN:** Hitbox ngoài biên Broly/Gojo với quái thật và kiểm tra trực tiếp Connection/Tween sau Sell/Victory/Defeat/Replay. Số lượng Instance bằng 0 không chứng minh đã giải phóng mọi connection/tween. Replay và Sell Zuki giữ bằng chứng đã PASS trước. Persistence và Fixed–DDA vẫn BLOCKED.
