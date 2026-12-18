# Deck Defenders v1.0 · Báo cáo chuẩn bị phát hành

**18/12/2026 · Chờ duyệt phát hành.** Nhánh `audit/full-project-review`, BuildVersion `hero-limits-v2`. SHA-256 của dữ liệu bundle do makeBundle tính là `63f8d50678d1d30275d8669104fffb70f7613cc6719ca4ad3e45f18fa1b77bad`. Đây là định danh của 45 đích và cấu hình đồng bộ, không phải hash toàn bộ RBXL.

## Đối chiếu trước và sau

[Đo đạc Carbon, mục 3](CARBON_OPTIMIZATION_PROGRESS.md) dùng 22 trụ thuộc 11 loại Unit, 30 quái di chuyển, cửa sổ 4,5 giây trong Studio. Các hàng còn lại có nguồn và mốc riêng.

| Chỉ số | Trước | Sau | Cách đọc |
|---|---:|---:|---|
| FPS trung bình server | 59,3 | 59,6 | +0,3 FPS. Thiếu FPS trung bình client |
| Frame time trung bình server | 16,86 ms | 16,79 ms | −0,07 ms |
| Frame time P95 server | 18,07 ms | 18,14 ms | **Tăng 0,07 ms**, đuôi phân phối chậm hơn ở mẫu này |
| Frame time P95 client | 68,03 ms | 67,67 ms | −0,36 ms. Không suy ra FPS trung bình từ P95 |
| Luau Heap server (KB) | 104 269 → 110 758 | 88 093 → 93 125 | Mức tăng 6 489 → 5 032 KB, giảm 1 457 KB (22,45% xấp xỉ). Không đo tổng RAM hay chứng minh hết rò rỉ |
| Lỗi gameplay và vòng đời Phase 1 | 8 mục | 8 có bản sửa | [BUG_REPORT](BUG_REPORT.md), DD-01–04, 09–11, 13 |
| Lỗi kiểm soát truy cập và lệnh Phase 1 | 4 mục | 4 có bản sửa | DD-05–07, 12. [Rà soát bảo mật](SECURITY_REPORT.md) |
| Test tự động Node | 7 PASS ở [mốc trước](RUNTIME_TEST_REPORT.md) | 11/11 PASS | Bộ test đã mở rộng. Không suy ra số lỗi giảm từ số test |
| Cleanup | DD-03 ghi nhận trụ và worker vượt vòng đời | 0 Enemy, 0 Tower, 0 VFX tại Victory và Intermission đầu khi Replay | [Final QA](FINAL_QA_REPORT.md), bộ đếm VFX có phạm vi. Sell Zuki dọn bản sao sau khoảng 49 ms |
| Fixed và DDA | Fixed giữ 1 | DDA đã quan sát 1 → 1,2452875 | Hai chế độ ở hai Act khác nhau. Không phải phép đo cải thiện trước và sau |

Số lỗi là cách phân nhóm 12 mục ghi “Đã sửa” trong Phase 1, mỗi ID tính một lần. Không tính các mục mở hay cộng thêm thay đổi Phase 2 vào cùng mẫu. Chưa có tổng lỗi tồn tại toàn game. Tổng sát thương trong hai mẫu Carbon khác nhau (2 706 và 2 775), số popup quan sát được cũng khác (0 và 240). Không coi đây là thử nghiệm đối chứng dài hạn.

### Bằng chứng DDA

[Telemetry lịch sử](RUNTIME_TEST_REPORT.md) thuộc build `sync-7a71189a55df`. Act 3 Normal Fixed, baseline `stone-path-v1`, thắng 15/15 wave, Boss 3 200 HP. Act 1 Normal DDA, baseline `void-legacy-v1`, thắng 5/5 wave. Hệ số áp dụng lần lượt 1 → 1,035 → 1,09275 → 1,1652875 → 1,2452875, giá trị kế tiếp 1,25. Không chuyển kết quả này thành PASS của RC mới. So sánh cùng Act trên RC vẫn **BLOCKED**. Chưa có bằng chứng về thay đổi tỷ lệ thắng của người chơi.

## Kiểm tra phát hành

- **PASS Source ngày 18/12**. Đọc đúng `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl`. Parser xác minh 45/45 đường dẫn duy nhất, lớp và nội dung sau chuẩn hóa xuống dòng và bỏ newline cuối. So sánh thô trước chuẩn hóa không khớp tuyệt đối. MCP Edit Mode so khớp 45/45 theo fingerprint của công cụ (độ dài UTF-8 và hai checksum). GameManager ghi `hero-limits-v2`, EnableDDA tắt. Không chạy Apply hay lưu đè place.
- **PASS regression Node** trên Node 24.22.1. Hai bộ test đồng bộ và telemetry. [Spec Luau và runtime](FINAL_QA_REPORT.md) là kết quả đợt QA trước, không chạy lại Play Test trong lượt làm tài liệu.
- **PASS có giới hạn ở đợt QA trước**. Victory, Replay, Return, Defeat bằng fixture HP, Claim Collector trong bộ nhớ, Level Up và Upgrade Panel trên iPhone 6 Plus mô phỏng. Kiểm thử hitbox dùng fixture.
- **NOT RUN** với ma trận quái thật ngoài biên Broly/Gojo, đếm Connection/Tween qua nhiều trận và rà hết các tab tiến trình trên thiết bị thật.
- **BLOCKED** với persistence và kiểm tra session lock sau reconnect. PlaceId và GameId bằng 0, hồ sơ QA trong bộ nhớ. Không bật dịch vụ API, không ghi kho chính thức. Không thử vượt cơ chế duyệt DDA.

## Điều kiện trước khi đưa lên GitHub

Kiểm tra ngày 18/12 cho thấy `git diff --check` sạch. Tất cả 25 liên kết và ảnh trong README có đích cục bộ đúng tên hoặc repository đã xác nhận qua GitHub. Kết quả kiểm tra được ghi nhận trước khi công bố tài liệu. Việc kiểm tra này không xác nhận quyền phát hành tài nguyên.

1. Kho GitHub công khai. Nhánh đang có nhiều chỉnh sửa và tệp mới từ các đợt phát triển trước. Chưa stage. Đối chiếu từng hunk, đặc biệt các module và báo cáo Antigravity. Không dùng `git add .`.
2. Quét theo mẫu token phổ biến, khóa riêng, Bearer và khóa gán trực tiếp trên tệp Git cùng tệp mới không bị ignore không phát hiện chuỗi khớp trong lượt rà soát. Đây không phải kiểm toán toàn lịch sử hay nội dung nén. **Chưa thông qua quyền riêng tư** vì UserId kiểm thử nằm ở `LobbyService.server.luau`. Định danh tương ứng đã được ẩn trong báo cáo Carbon trước khi đưa tài liệu lên GitHub. Tách định danh khỏi Source công khai, ẩn thông tin trong bản tài liệu phát hành và kiểm tra lại bundle sau khi có thay đổi. README mới bỏ thông tin cá nhân. Cần kiểm tra lịch sử đã công khai riêng.
3. `.superbullet-port` và RBXL nền đã được theo dõi trước đó. Ignore chỉ có hiệu lực với tệp chưa theo dõi. Cần ngừng theo dõi tệp cổng cục bộ trước khi chốt và xử lý quyền của RBXL nền mà không làm hỏng đầu vào regression. Không đưa RC, bundle sinh tự động, log hoặc profile thật lên Git.
4. Hoàn tất [đối chiếu quyền](../../THIRD_PARTY_NOTICES.md) cho thư viện, nhân vật, asset và ảnh/video. Bổ sung link trải nghiệm khi chủ dự án cung cấp URL đã xác minh. Chưa có quyền phân phối RC kèm release.
5. Sau khi xử lý các điểm trên, kiểm tra lại diff đã stage, regression, fingerprint và đúng commit đích. Chỉ tạo tag trên commit đã duyệt. Cần xác nhận riêng trước merge, push hoặc publish.

## GitHub Release Notes · Bản nháp

**Deck Defenders v1.0 — Phòng thủ theo đội hình và thử nghiệm DDA**

Chọn sáu Unit từ bộ sưu tập 11 nhân vật, xây phòng tuyến và quản lý Yen qua từng wave. Standard Banner hỗ trợ triệu hồi một hoặc mười lượt. Theo dõi hành trình qua Level, Quest, Achievement, Daily Rewards, Unit Index và lịch sử trận.

Bản này sửa lỗi đồng bộ Yen và kết thúc trận, ràng buộc quyền đặt và bán trụ, cải thiện cleanup khi Replay và bố cục nâng cấp trên màn hình nhỏ. Công cụ telemetry giúp đối chiếu Fixed với DDA theo từng wave.

**Giới hạn**. Cần bản RC được cấp quyền để chơi đủ nội dung. Chưa nghiệm thu lưu liên phiên, so sánh Fixed–DDA cùng điều kiện và hiệu năng dài hạn. [Hướng dẫn và demo](../../README.md) · [Kết quả QA](FINAL_QA_REPORT.md).

| Thành phần Git | Dự kiến |
|---|---|
| Commit | `Release Deck Defenders v1.0` |
| Tag có chú thích | `v1.0` trên commit phát hành đã duyệt |
| Trạng thái | Chưa tạo commit phát hành Source, tag, merge hoặc publish. Tài liệu được phép commit và push riêng trên nhánh kiểm toán. |

---

## Tư liệu lịch sử trước v1.0

Các trạng thái bên dưới chỉ áp dụng tại thời điểm ghi nhận của từng giai đoạn.

# Deck Defenders — Phase 4 Final Release Report

## Rà soát theo skill

- Sửa CSV Analyzer sau khi test tái hiện bản ghi JSON giống nhau nhưng khác thứ tự trường bị phân loại là xung đột. Nguyên nhân là so sánh chuỗi JSON. So sánh dữ liệu JSON đã parse giữ đúng một bản ghi trùng và tiếp tục loại hồ sơ xung đột thật. Thay đổi nằm trong `tools/analyze-telemetry.mjs` và `tests/telemetry.test.mjs`.
- Kiểm tra tĩnh các luồng Lobby/Act, wave, combat, Yen, remotes, UI và vòng đời trận cùng hồi quy mô phỏng. Chưa có số đo làm căn cứ tối ưu Heartbeat, RenderStepped, raycast, tween, VFX hay animation. Đường đặt trụ vẫn dựa trên con trỏ và cần Device Emulator để xác minh touch.
- RC hiện tại mang build `hero-limits-v2` và khớp 17/17 Source. Log mới xác minh Apply/Verify cùng một lượt Act 3 Fixed dừng ở wave 1. Giữ riêng bằng chứng runtime, mô phỏng và thực nghiệm. [Chi tiết runtime và ca còn thiếu](RUNTIME_TEST_REPORT.md)
- Trước bảo vệ, chạy đủ Act 3 Fixed/DDA cùng baseline, kiểm tra Hero/Yen và vòng đời trận trên hai client, thử touch, đo Boss và 10 trận liên tiếp rồi mới chốt build nghiên cứu.

## Hero-limits-v2 — sửa lỗi chạy nhầm build

Log đặt 5 IceHero thuộc trận `4eb900a9-47ad-4a22-8e47-fe51a4e77c5b` của build `sync-7a71189a55df`. RC v1 lưu riêng có mã kiểm giới hạn. Đã tạo bản sao RC v2 từ RC v1 để chạy bundle mới. Play Test v2 chưa xác minh. Xem [bằng chứng và ca hồi quy](RUNTIME_TEST_REPORT.md#hero-limits-v2--điều-tra-đặt-icehero-thứ-năm).

## Hero-limits-v1 — Release Candidate

Đã chuẩn bị bản sao `reports/local/DeckDefenders-hero-limits-v1-RC.rbxl` và sinh lại bundle gồm 17 đích Source. **RC đang chờ Apply/Verify trong Studio.** Bản sao có cùng SHA-256 với RBXL đầu vào (`7E360CAE42D2F3ADE9B982FCEA91B433527E3E2D8D8AEEFED2F0509D454816D4`). Apply sẽ cập nhật BuildVersion thành `hero-limits-v1` và giữ EnableDDA hiện có. Không ghi vào bản gốc. Kiểm tra `tools/list` của Studio MCP hết thời gian chờ dù proxy đã phản hồi khởi tạo.

### Apply và Verify

1. Mở đúng bản RC trong **Edit Mode**. Chạy `game:SetAttribute("DeckSyncCopy", true)` trong Command Bar.
2. Chạy lần lượt `tools/generated/studio-preflight.luau`, `studio-sync.luau`, `studio-verify.luau` trong cùng phiên. Chờ PASS từng bước. Sau Verify, kiểm tra `ServerScriptService.GameManager.BuildVersion` bằng `hero-limits-v1`, xóa dấu xác nhận bằng `game:SetAttribute("DeckSyncCopy", nil)` và lưu **bản RC**. [Hướng dẫn chi tiết](STUDIO_SYNC_GUIDE.md)

### Phiên nghiệm thu còn lại

1. Solo Act 3 Normal Fixed rồi DDA, cùng build và baseline. Gắn `studio-dda-diagnostics.luau` một lần mỗi phiên Play. Lấy log 15 wave, spawn Boss/MaxHealth, Victory và mẫu DDA tăng/giảm. Thử Defeat, Return và Replay trong các lượt riêng. Với Replay, giữ nguyên phiên Play để đối chiếu MatchId mới và hệ số wave 1 bằng 1. Chụp số enemy/tower ngay sau kết thúc và trước khi thao tác nút.
2. Start Server với hai client. Mỗi người tích lũy Yen và đặt đủ 4 IceHero + 4 CrimsonHero. Kiểm tra ô 4/4, Hero thứ năm bị chặn và Yen không giảm, rồi bán một trụ và đặt lại. Kiểm tra giới hạn độc lập, nâng cấp và reset sau Replay. Lặp các thao tác cảm ứng trên điện thoại dọc/ngang trong Device Emulator.
3. Dùng Performance Stats và MicroProfiler ở server/client với cùng máy và cấu hình. Lưu chuỗi frame time cùng độ dài cho trận thường, multiplayer và Boss wave; tính median/p95 theo từng trace, ghi FPS/RAM và số trụ/quái đi kèm. Chụp RAM, Instance và số enemy/tower sau cleanup của từng trận trong 10 trận liên tiếp. Nếu đo sát mốc 50 trụ, dùng ít nhất 7 người, mỗi người vẫn ≤8 Hero.

**Quyết định RC:** tiếp tục nghiệm thu trên build mới. Các ca Studio của RC vẫn **NOT RUN** theo bằng chứng truy cập được. Điểm 75/100 giữ nguyên; chưa publish hoặc thu số liệu nghiên cứu.

**Trạng thái:** ứng viên nghiệm thu kỹ thuật, chưa chốt release hoặc bắt đầu thu mẫu nghiên cứu. Điểm đánh giá giữ **75/100**. Nhánh `audit/full-project-review`. Build đồng bộ hiện tại `hero-limits-v1`; log Studio đối chiếu được dùng build trước `sync-7a71189a55df`. Studio MCP trả phản hồi khởi tạo nhưng không cung cấp công cụ từ phiên Studio trong thời gian kiểm tra. Đối chiếu runtime dùng file log đã lưu.

## Kiến trúc và tính năng

- **Lobby và stage:** Play Menu, LobbyManager/LobbyService và StageResolver chọn màn; GameManager giữ stage, roster và trạng thái trận phía server.
- **Gameplay:** GameManager chạy wave và quản lý căn cứ, Yen và cleanup. TowerServer cùng PlacementRules xác thực đặt, bán, nâng cấp và chọn mục tiêu. IceHero và CrimsonHero có giới hạn 4 mỗi loại / người, tổng 8 / người, tối đa 50 / trận.
- **DDA:** cùng cấu hình wave Fixed và DDA, cập nhật HP quái mới ở ranh giới wave. Giữ nguyên công thức, giá, sát thương và phần thưởng. Studio diagnostics lấy mẫu HP thực tế.
- **Nghiệm thu:** manifest Studio hỗ trợ Dry Run, Apply, Verify và rollback. Telemetry analyzer xuất CSV theo build, stage, chế độ, độ khó và baseline.

[Kiến trúc chi tiết](ARCHITECTURE.md) · [Manifest](SOURCE_SYNC_MANIFEST.md)

## Lỗi đã xử lý và hồi quy

Các mục DD-01–DD-19 và bản sửa idle trưng bày được theo dõi trong [báo cáo lỗi](BUG_REPORT.md), [Phase 3](PHASE3_ACCEPTANCE_REPORT.md) và [Changelog](CHANGELOG.md). Phase 4 sửa hai vấn đề trong công cụ QA:

- Diagnostics cũ đưa cảnh báo animation từ lịch sử Output vào kết luận của phiên đang theo dõi. Bản mới ghi riêng lịch sử và lỗi trực tiếp sau lúc attach. Cần kiểm tra Output khởi động và chuyển động idle bằng lượt Studio mới.
- Analyzer thiếu hai thống kê wave và có thể đưa hồ sơ thiếu wave trước khi kết thúc vào mẫu số. Bản mới thêm số wave hoàn thành trung bình, hệ số áp dụng trung bình và kiểm tra dữ liệu wave đầy đủ.

| Kiểm thử | Kết quả |
| --- | --- |
| Luau Compilation | **PASS** — 53 file, gồm công cụ đã sinh, và 26 nguồn nhúng RBXL |
| Unit / integration khả dụng | **PASS** — spec DDA, Phase 2, HeroPlacement, diagnostics mô phỏng và Studio Sync mock qua Luau CLI |
| Telemetry và manifest | **PASS** — 8 test Node, CSV xuất trên log Studio thật |
| Security validation | **PASS trong phạm vi unit test và rà Source** — loại payload/MatchId sai, giữ Yen khi từ chối, chỉ chủ trụ được sửa, giới hạn theo chủ sở hữu và cooldown dùng chung hai remote. Multiplayer/thử tải live chưa có trace đối chiếu |
| Git diff check | **PASS** — không thay đổi RBXL trong lượt này. SHA-256 `7E360CAE42D2F3ADE9B982FCEA91B433527E3E2D8D8AEEFED2F0509D454816D4` |

## Runtime và hiệu năng thực tế

Log của `sync-7a71189a55df` xác nhận **Act 3 Normal Fixed 15/15 wave**. Wave 15 hạ 47/47 quái, căn cứ còn 20/20, một Victory. DeckDDA đo Boss **3.200 MaxHealth**, Fixed multiplier 1 và handoff PASS. Trận Act 1 DDA hoàn thành 5/5 wave, có bằng chứng chiều tăng và bước lớn nhất 0,08. Chưa có log đối chiếu độc lập cho Act 3 DDA, chiều giảm hoặc HP dưới DDA.

Người kiểm thử báo đã hoàn thành 13/16 mục. Báo cáo runtime ghi riêng các mục Defeat, Replay, Return, cleanup, multiplayer và idle chưa đối chiếu đủ bằng chứng. Chưa tìm thấy match_start của `hero-limits-v1`; kết quả giới hạn Hero hiện đến từ handler chạy với fixture Roblox mô phỏng. [Đối chiếu đầy đủ](RUNTIME_TEST_REPORT.md)

**Hiệu năng thực tế: NOT RUN.** Chưa có FPS, RAM, CPU, server frame time, hoặc trace thể hiện rò rỉ. Không áp dụng tối ưu thiếu số liệu. Đo cùng máy, chế độ đồ họa, build và baseline cho các ca sau:

| Ca đo | Điều kiện và bằng chứng |
| --- | --- |
| Trận thường và Boss | Solo, đo trước trận, một khoảng cố định trong combat và wave 15; ghi FPS, bộ nhớ, CPU/frame time client và server, median/p95, số quái/trụ |
| Multiplayer | Ít nhất 2 client cho luồng đồng đội; ít nhất 7 người nếu đo đủ 50 trụ. Mỗi người ≤4 IceHero và ≤4 CrimsonHero |
| 10 trận liên tiếp | Chụp sau warm-up và cùng thời điểm sau mỗi cleanup. Đối chiếu xu hướng RAM, số Instance, trụ/quái và callback nếu có trace |
| Phân tích điểm nghẽn | Tách EnemyMover, chọn mục tiêu, raycast, tween, animation và VFX trong MicroProfiler. Chỉ kết luận leak khi xu hướng giữ tài nguyên lặp lại sau cleanup |

## Mobile

**NOT RUN trên Device Emulator hoặc thiết bị thật.** Rà tĩnh thấy đặt trụ/preview vẫn dùng con trỏ và các nút có đường xử lý input khác nhau. Đây là các vị trí cần kiểm tra; giữ UI Desktop cho đến khi tái hiện được lỗi touch hoặc bố cục.

- Kiểm tra một viewport điện thoại dọc, một ngang và một máy tính bảng. Xác nhận HUD, Hotbar, nút hành động và kết quả trong vùng an toàn.
- Tap chọn Hero, quan sát preview, tap đặt hợp lệ và không hợp lệ. Thử thao tác xoay camera/chạm UI để xác nhận không vô tình đặt trụ.
- Chạm Upgrade, Sell, Start, Skip, Return và Replay. Xác nhận Victory và Defeat hiển thị rõ. Sau bất kỳ bản sửa touch nào, chạy lại desktop bằng chuột/phím.

## Cách chạy và checklist trước bảo vệ

1. Tạo bản sao RBXL. Trong Edit Mode chạy Dry Run → Apply → Verify, xác nhận BuildVersion `hero-limits-v1`. Sau đó Play Solo Act 3 Normal và dùng Start Server cho hai client. [Đồng bộ Studio](STUDIO_SYNC_GUIDE.md)
2. Ghi lại build và MatchId đối với các lượt Act 3 Fixed/DDA. Xác nhận 15 wave, Boss, HP tăng/giảm, Defeat, Replay, Return và folder rỗng sau kết thúc.
3. Xác minh Hotbar 4/4, Hero thứ năm, bán để đặt lại, nâng cấp, hai người chơi và reset qua Replay trên build hiện tại.
4. Chạy mobile, đo thường/multiplayer/Boss và lặp 10 trận. Lưu evidence ngoài Git.
5. Khi tất cả mục bắt buộc có bằng chứng, chốt build cho hai nhóm, chạy pilot riêng rồi thu mẫu thật. Chỉ tổng hợp các trận đúng build, baseline và điều kiện đã đăng ký. [Bảng và protocol Fixed/DDA](EXPERIMENT_PROTOCOL.md)

CSV kỹ thuật `reports/local/phase4-act3-technical.csv` chỉ dùng kiểm tra analyzer. Bảng nghiên cứu chưa có dữ liệu. Không commit, push, merge hoặc publish trong lượt này.
