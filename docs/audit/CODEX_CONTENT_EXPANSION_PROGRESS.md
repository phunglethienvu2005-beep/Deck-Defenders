# Deck Defenders — Tiến độ content expansion

Ngày 12/12/2026, giờ Asia/Bangkok. Nhánh `audit/full-project-review`.

| Giai đoạn | Trạng thái |
| --- | --- |
| A. Quest và Achievement | Đã triển khai catalog, trạng thái, snapshot và xác thực claim trong module độc lập. |
| B. Daily Rewards | Đã triển khai chu kỳ bảy ngày nhận thưởng. Bỏ lỡ ngày sẽ tạm dừng tiến độ. |
| B. Player Level và XP | Đã triển khai module XP và adapter thanh Level. Chờ nối hồ sơ và sự kiện server. |
| C. Unit Index | Đã triển khai snapshot từ Registry, dữ liệu sở hữu và tỷ lệ được cung cấp bởi Banner. |
| C. Match History | Đã triển khai hai vùng lịch sử Player/QA, bộ lọc và giao diện chi tiết độc lập. |
| D. Tutorial | Đã triển khai máy trạng thái chín bước và overlay. Chờ ánh xạ các nút có sẵn và lưu trạng thái. |
| E. Studio | BLOCKED theo phân quyền. Chờ bàn giao quyền sử dụng Studio từ Antigravity. |

## Thành phần mới

- `src/ServerScriptService/ProgressionCatalog.luau` chứa 6 Daily Quest, 5 Weekly Quest, 8 Achievement và bảng Gems đề xuất.
- `src/ServerScriptService/ProgressionState.luau` nhận sự kiện từ server, đặt lại Daily vào 00:00 UTC và Weekly vào 00:00 UTC thứ Hai, giữ thành tích dài hạn và từ chối yêu cầu claim trùng, thiếu tiến độ hoặc sai kỳ.
- `src/ServerScriptService/DailyAttendance.luau` cung cấp trạng thái 7 ngày, lần nhận tiếp theo và xác thực mỗi ngày UTC một lần.
- `src/ReplicatedStorage/Modules/ProgressionUnitIndex.luau` dùng dữ liệu Registry và hồ sơ được truyền vào. Unit chưa sở hữu hiện dấu hỏi, Mythic dùng màu Rainbow, All Might đọc rarity và tỷ lệ từ nguồn hiện có.
- `src/ReplicatedStorage/Modules/ProgressionPanel.luau` dựng panel cuộn với tiến độ, trạng thái và callback Claim. Panel nhận dữ liệu từ bên tích hợp.
- `tests/Progression.spec.luau` và `tests/run-progression.mjs` kiểm tra reset, claim trùng, chu kỳ điểm danh và dữ liệu Index.

## Tích hợp sau bàn giao

1. Nối `ProgressionState.record` vào các sự kiện đã được server xác nhận. Dedupe theo ID sự kiện hoặc giao dịch ở adapter trước khi tăng counter. Dùng biên nhận Summon thành công để cộng đúng 1 hoặc 10, và kết quả trận duy nhất để cộng hoàn thành và chiến thắng. Ghi kill và boss từ nguồn ghi nhận sát thương có thẩm quyền.
2. Cung cấp cho module thời gian UTC từ server. Truyền dữ liệu sở hữu có thẩm quyền vào `observeCollection`. Sử dụng snapshot từ server cho UI và dùng period của snapshot để từ chối claim cũ.
3. Khi duyệt phần thưởng, thực hiện claim trên bản sao trạng thái và ghi claim cùng cập nhật số dư trong một giao dịch hồ sơ. Chỉ áp dụng sau khi cả hai phần thành công. Module hiện trả mô tả thưởng và chưa cấp Gems hoặc ghi dữ liệu. Cần quyết định bảng thưởng trước khi bật.
4. Gắn `ProgressionPanel.mount` vào nút Quests hiện có và gắn các tab hoặc nút phù hợp cho điểm danh, thành tựu và Index. Render lại snapshot khi mở hoặc claim xong. Xác minh quyền, rate limit, hai người chơi, nút bấm, trạng thái hết kỳ và PC/Mobile.
5. Đọc Level và phần thưởng trận sau khi Antigravity bàn giao, rồi triển khai XP, Match History và Tutorial trên hợp đồng dữ liệu thật. Khi tích hợp, cập nhật manifest, tạo lại bundle và xác minh đúng RC.

## Kiểm thử

- PASS 11/11 regression Node hiện có và `git diff --check`.
- Spec Luau mới chưa chạy. Không tìm thấy compiler cục bộ trong PATH hoặc npm cache, truy cập registry npm trả `ENOTFOUND`. Runner dùng đường dẫn `luau-web/src/index.js` như bộ kiểm thử hiện có.
- Studio runtime, UI desktop/mobile, lưu hồ sơ và đồng bộ là NOT RUN. Không sửa file đang có thay đổi của Antigravity.

## Phase 2

Lobby hiện đọc Level từ hồ sơ và cập nhật `LevelLabel`. `StageResolver.DEMO_LEVEL` là mức dùng cho dữ liệu demo. Rà soát Source không thấy luồng cộng XP cho người chơi đã được tích hợp. `PlayerXP` tái sử dụng `Level` hiện có và nhận `XP` tiến độ của cấp hiện tại. Bảng thử nghiệm là 15 XP/wave, 40 XP/trận, 60 XP thưởng thêm cho thắng, 35 XP/boss và 25 XP/quest. Ngưỡng tăng 35 mỗi cấp từ 100 ở cấp 1, với trần thử nghiệm 500. Cấu hình chưa cấp XP hay Gems vào hồ sơ thật.

| Source Phase 2 | Hợp đồng |
| --- | --- |
| `src/ServerScriptService/PlayerXP.luau`, `PlayerXPConfig.luau` | `award(profile, kind, sequence, count)` cập nhật Level/XP và trả snapshot. Dùng sequence server liên tục theo loại sự kiện và phát lại cùng sequence khi retry. |
| `src/ServerScriptService/PlayerMatchHistory.luau` | `record(state, row)`, `query(state, source, outcome, mode)`. Tối đa 30 trận cho mỗi nguồn. Bản ghi giữ ID, thời gian, stage, kết quả, wave, kill, Damage nếu có, Unit, mode, hệ số DDA, thưởng và XP. |
| `src/ServerScriptService/PlayerStatistics.luau` | `record(state, field, amount, sequence)`, `snapshot(state, registry, owned)`. Tổng và tỷ lệ dựa trên kết quả thực, số Unit sở hữu lấy từ Registry/hồ sơ. |
| `src/ServerScriptService/ProgressionClaimDraft.luau` | `stage(content, group, id, period, now)` trả bản nháp và mô tả thưởng, không sửa trạng thái đang dùng và không chuyển Gems. Adapter phải commit claim cùng currency và XP trong cùng giao dịch. |
| `src/ReplicatedStorage/Modules/PlayerTutorial.luau` | `snapshot/advance/skip/replay` cho chín bước. Caller cung cấp sự kiện đã xác nhận. |
| `src/ReplicatedStorage/Modules/PlayerProgressionViews.luau` | `bindLevel` dùng label/fill sẵn có và callback tăng cấp. `mountHistory` lọc và mở chi tiết. `mountTutorial` nhận đúng target và callback Skip/Replay. |
| `tests/ProgressionPhase2.spec.luau`, `tests/Progression.spec.luau`, `tests/run-progression.mjs` | Test XP nhiều cấp, retry, giữ Level cũ, giới hạn/QA/lọc lịch sử, stats và tutorial, cùng các test claim và reset Phase 1. |

### Server events và giao diện mạng đề xuất

- `waveCompleted` cộng XP và tiến Tutorial. `matchFinalized` cộng số trận, thắng/thua, XP trận/thắng và ghi History một lần; điền Damage, thời gian chơi, hệ số DDA và thưởng từ nguồn đã đo, để trống khi thiếu.
- `enemyKilled`, `bossDefeated`, `placementAccepted`, `upgradeAccepted`, `summonCommitted`, `ownedUnitsChanged` cấp counter từ server. `rewardCommitted` xác nhận bước cuối Tutorial và claim quest cấp XP trong cùng giao dịch.
- Dự kiến RemoteFunction đọc snapshot có các mục Goals/Attendance/Index/XP/History/Statistics/Tutorial, và RemoteFunction cho claim gồm group/id/period. Tái sử dụng luồng Lobby nếu phù hợp. Server tự lấy hồ sơ, thời gian và nguồn Player/QA, không nhận số tiến độ, thưởng hoặc counter do client gửi.
- Tutorial có thao tác mở UI chỉ ảnh hưởng tiến độ hướng dẫn. Các bước Equip, Start, Place, Upgrade, Wave, Reward phải nối xác nhận sẵn có. Remote ghi Skip/Replay chỉ sửa trạng thái Tutorial. Server gửi snapshot mới hoặc client yêu cầu lại sau khi có xác nhận. Không cấp thưởng Tutorial.

### Schema và thứ tự tích hợp

1. Reconcile giữ `Level` đang có, thêm `XP`, `XPCursors` và `ContentProgression` gồm `goals`, `attendance`, `history.Player`, `history.QA`, `statistics` và `tutorial` (`step`, `skipped`). Tách thống kê QA ở hồ sơ test và không ghi QA vào tập nghiên cứu. Chỉ bổ sung schema sau khi Antigravity bàn giao.
2. Dùng ID sự kiện bất biến và serialize giao dịch theo người chơi. Adapter dedupe ID trước khi cấp sequence mới, tránh đếm lại event cũ sau khi history đã loại khỏi 30 hàng. Claim dùng snapshot kỳ hiện hành, stage trên bản nháp và commit claim/currency cùng nhau; xử lý retry bằng biên nhận idempotent.
3. Nối adapter server trước UI. Giữ bảng thưởng ở chế độ cách ly. Sau đó nối nút Quests, thanh Level, tab Profile và anchor Tutorial có sẵn, cập nhật manifest, sinh bundle, rồi kiểm tra đúng RC trong Studio.
4. Kiểm thử phiên mới/phiên cũ, mobile, mất kết nối khi claim, replay event, và quyền truy cập. Export lịch sử Player riêng; đánh dấu build và cohort trong dữ liệu nghiên cứu ở tầng telemetry khi triển khai.

### Xác minh Phase 2

- Regression Node và kiểm tra cú pháp runner đã chạy. Spec Luau vẫn BLOCKED vì không tìm thấy compiler sẵn trong phạm vi rà soát và npm không phân giải được registry.
- Studio, PC/Mobile, cấp thưởng, ghi hồ sơ và đồng bộ là NOT RUN theo phân quyền. Không chạy Studio MCP trong giai đoạn này.

## Phase 3 — Sẵn sàng tích hợp

- Mới: `src/ServerScriptService/ProgressionAdapter.luau` và `tests/ProgressionStudioRunner.luau`. Adapter chuẩn hóa sự kiện server, chặn replay sequence, giữ Level/Gems/Inventory hiện có khi tạo bản nháp, và stage claim với cập nhật Gems/XP cùng nhau khi host bật thưởng. Host chịu trách nhiệm commit đúng phiên hồ sơ.
- Sửa: `ProgressionState`, `ProgressionUnitIndex`, `PlayerStatistics` chấp nhận cả sở hữu dạng boolean cũ và số lượng mới. `ProgressionState` từ chối claim theo kỳ tương lai nếu đồng hồ lùi. `ProgressionPanel` khóa thao tác đang chờ, thay panel khi nhận snapshot mới và dọn panel cũ. `PlayerProgressionViews` bổ sung panel Statistics. Runner và spec kiểm tra migration, nguồn QA, duplicate claim và event trên bản nháp.
- Các module Phase 1–2 còn lại cung cấp catalog, attendance, Quest/Achievement, XP, Index, tutorial, history và UI độc lập. Chưa có Remote được đăng ký hoặc kết nối Lobby. Gojo và Zuki dùng accent Rainbow từ Mythic; All Might đọc Secret và rate từ Registry/Banner.

### Điểm nối đã đối chiếu Source

| Tín hiệu cần lấy | Điểm nối sau bàn giao |
| --- | --- |
| EnemyKilled | `GameManager.handleEnemyFinish`, nhánh `reason == "Died"` sau khi loại model khỏi `activeEnemyRegistry`; loại leak/cleanup. Hiện thưởng Yen theo nhóm. Cần chọn quy tắc team hoặc bổ sung nguồn credit từ Combat trước khi công bố kill cá nhân. |
| BossKilled | Cùng điểm kết thúc, dựa vào loại quái từ `spawnSingleEnemy(enemyType, ...)` và cấu hình wave. Không dùng heuristic HP của EnemyService vì DDA có thể đổi HP. Phát cả kill thường và boss cho mỗi boss đã xác thực, mỗi loại có ID riêng. |
| UnitPlaced | `TowerServer_server.tryPlaceTower` trả `Placed`; hai Remote gọi chung `placeTower`. Dùng một điểm sau server commit, không nối riêng từng Remote và không dùng `UnitService.server.lua` làm writer song song. |
| UnitUpgraded | `TowerServer_server.RE_Upgrade.OnServerEvent`, sau cập nhật level/chi phí thành công ở cả nhánh thường và Farm. Dedupe bằng MatchId + tower identity + level mới. |
| WaveCompleted | `GameManager` tại `wave_end` có `complete = not reason`, sau xử lý thưởng wave. ID MatchId + wave; tránh cấp XP khi wave bị gián đoạn. |
| MatchCompleted, MatchVictory | `GameManager` tại `match_end` trước khi xóa participants. Dùng một `matchFinalized` cho Victory/Defeat; thắng cộng bonus cùng draft. Thu dữ liệu wave/HP/DDA thực, để trống damage, reward hoặc XP toàn trận nếu thiếu nguồn. |
| SummonCompleted, UnitAcquired | `LobbyService.summonRemote.OnServerInvoke` sau commit profile và trước trả receipt mới, loại nhánh trả `lastSummon` khi retry. Dùng sequence giao dịch, count đã xác nhận và `OwnedUnits` mới. Nguồn nhận Unit khác cập nhật snapshot sở hữu sau commit. |
| PlayerJoined, PlayerLeaving | `LobbyService` dùng `Players.PlayerAdded` để mở test profile qua `openTestProfile` và `PlayerRemoving` để `EndSession`. `ServerSource/Server/ProfileService.lua` có handlers riêng. Đăng ký callback sau một nguồn session có thẩm quyền; xóa khóa chờ, snapshot và kết nối khi session đóng. |

### Migration và checklist bàn giao

1. Xác minh profile host mà RC thực sự dùng. Giữ `Level`, `Gems`, `OwnedUnits`, Loadout và Pity; bổ sung `XP`, `XPCursors` và `ContentProgression.version = 1`. Đặt `goals` theo daily/weekly/achievements cùng claim flags, `attendance`, `history.Player/QA`, `statistics`, `tutorial`, `eventCursors` dưới namespace đó. Không tạo `ClaimedRewards` song song. Từ chối version mới hơn; test bản cũ với ownership boolean, reconnect và session lock. Dùng hồ sơ test cách ly, không dùng OriginalData1.
2. Gắn adapter vào đúng các điểm nối trên. Chuẩn hóa event ID từ MatchId/wave/tower/profile receipt và giữ ánh xạ ID → sequence khi retry. Chạy theo hàng đợi một writer mỗi hồ sơ; tái sử dụng draft hiện hành đã commit, không chuẩn bị hai giao dịch song song từ cùng snapshot. Dedupe upstream cho cả event cũ, kể cả khi bản ghi history đã rời cửa sổ 30 trận. Kiểm tra chi phí copy draft tại luồng kill dày trước khi tích hợp, ưu tiên gom hoặc sao chép nhánh thay đổi nếu profiling yêu cầu.
3. Nối RemoteFunction đọc snapshot và RemoteFunction claim theo `group/id/period`, cùng thao tác Tutorial Skip/Replay qua luồng Lobby hiện có nếu phù hợp. Rate limit và xác thực phiên. Chặn payload số thưởng, XP, source QA và counter từ client. Ghi claim flag cùng Gems/XP trong một commit; retry trả snapshot/biên nhận hoặc AlreadyClaimed, không cộng lại. Nếu ghi thất bại, bỏ draft. Adapter không tự ghi DataStore hay cấp Gems.
4. Gắn nút `Quests` với Daily/Weekly/Achievement và lối vào Daily Rewards; dùng nút `Profile` cho Match History và Statistics, mở Unit Index từ Collection, và giữ thanh Level dưới Hotbar. Ánh xạ các bước Tutorial vào nút thật và tín hiệu server. Refresh snapshot sau sự kiện/claim, kiểm tra pending UI, màn hình nhỏ và dọn controller khi đóng.
5. Khi có quyền Studio, gắn hai spec ModuleScript rồi gọi `ProgressionStudioRunner` với cả hai spec. Chạy thêm hai client, đăng nhập lại, claim đồng thời/timeout/retry, reset UTC, trận rời giữa chừng, QA tách biệt và UI Mobile. Chỉ sau khi xác minh mới cập nhật manifest, sinh bundle và kiểm thử đúng RC.

### Bảng thưởng đề xuất, chưa bật

| Nhóm | Gems theo thứ tự catalog | XP theo từng mục |
| --- | --- | --- |
| Daily: kill, trận, thắng, đặt, nâng cấp, Summon | 20 / 20 / 25 / 15 / 15 / 20 | 25 / 25 / 25 / 25 / 25 / 25 |
| Weekly: kill, thắng, trận, Summon, boss | 100 / 125 / 125 / 100 / 100 | 25 / 25 / 25 / 25 / 25 |
| Achievement: First Victory, Defender, Tower Master, Collector, Mythic Hunter, Secret Awakening, Veteran, Boss Slayer | 25 / 50 / 50 / 100 / 50 / 100 / 100 / 75 | 0 mỗi mục |
| Daily Rewards ngày 1–7 | 10 / 15 / 20 / 25 / 30 / 40 / 60 | 0 mỗi ngày |
| Tutorial | 0 | 0 |

Trần lặp lại là 115 Gems từ Daily mỗi ngày, thêm 10–60 từ điểm danh. Một tuần hoàn tất mọi mục đem lại 805 Daily + 550 Weekly + 200 điểm danh = **1.555 Gems và 1.175 XP nhiệm vụ**, tương đương tối đa 31 lượt ở giá 50 hoặc 3 lượt x10 ở giá 500, còn 55. Achievement thêm tối đa 550 Gems một lần. Đây là gross, chưa trừ chi phí nhiệm vụ Summon: 100 lượt mỗi tuần tốn 5.000 Gems và có thể chồng với mục Daily 10 lượt/ngày. Nếu bỏ toàn bộ nhiệm vụ Summon, trần còn 1.315 Gems/tuần. Nên duyệt riêng mục tiêu Summon trước khi bật để tránh yêu cầu chi lớn hơn nguồn thưởng dự kiến.

Ở giá hiện tại, 50 lượt tốn 2.500 Gems và 200 lượt tốn 10.000 Gems. Các mốc Legendary/Mythic là cơ chế pity hiện có, không bảo đảm All Might Secret. Source giữ Secret 0,01% trong bảng roll, và pity không cấp Secret. Phép tính dùng phần thưởng đề xuất, không dùng Gems tài khoản test.

## Phase 4 — Bản vá tích hợp và kiểm thử module

- Source cục bộ có kết nối progression giới hạn Studio trong LobbyService, GameManager và TowerServer, với UI độc lập gắn vào LobbyController. Summon ghi tiến độ trên bản nháp trước luồng commit có sẵn. Claim gom trạng thái nhận thưởng và số dư trên một bản nháp; nhánh lưu test chờ revision được ghi. Cần kiểm tra đồng thời, lỗi lưu và reconnect trong Play Test trước khi nghiệm thu.
- Module mới `ProgressionEvents` giữ callback server đồng bộ; `ProgressionLobbyView` quản lý các tab và nối thanh Level. History hiện ghi kết quả, thời điểm, stage, wave, số kill cả đội và hệ số wave hoàn thành. Damage, phần thưởng trận, tổng XP và Unit đã dùng chưa được nối đủ. Tutorial còn cần xác minh bước xem thưởng và các nút Neo UI thực tế.
- Daily Summon đổi thành 1 lượt / 25 Gems, Weekly thành 10 lượt / 150 Gems. Trần progression dự thảo là 120 Gems Daily mỗi ngày, 600 Weekly và 200 điểm danh mỗi chu kỳ, tổng **1.640 Gems/tuần** khi hoàn tất. Mười lượt tốn 500 Gems và có thể đồng thời đáp ứng các mục Daily. Đây là tổng các nguồn progression đã cấu hình; chưa có số liệu thưởng toàn game đủ tin cậy để chốt kinh tế chính thức. Thưởng chính thức chưa bật.
- `CARBON_OPTIMIZATION_PROGRESS.md` không có tại đường dẫn được giao. RC và repository có thêm drift ở các Source Carbon. Không cập nhật toàn bundle vào RC vì có thể ghi đè thay đổi hợp lệ.
- **PASS module:** Hai spec progression chạy thành công trên các ModuleScript trong Studio Edit Mode. **PASS regression:** 11/11 Node. **BLOCKED:** Auto-review từ chối áp dụng các hunk LobbyService có claim/lưu hồ sơ và hunk sự kiện trong GameManager/TowerServer. Bản vá vẫn ở repository; hook LobbyController đã hoàn nguyên trong Edit Mode. Không dùng bundle để vượt chặn.
- **NOT RUN:** Play Test thực tế, hai client, claim đồng thời qua Remote, visual PC/Mobile và persistence/reconnect. RC trên đĩa chưa lưu Phase 4.

## Phase 4 — Áp dụng sau phê duyệt Studio

- Sau phê duyệt cụ thể, auto-review chấp nhận bốn bản vá theo hunk vào LobbyService, GameManager, TowerServer và LobbyController. Đã đọc báo cáo Carbon mới xuất hiện. Xác minh Source đang chạy giữ Heartbeat/BulkMoveTo, enemy snapshot, Motor6D cache, quản lý tween, chống chồng Zuki với mốc 2,4 giây và cờ dọn DeckRuntimeVFX. Ba Script được xác nhận từ báo cáo Carbon (script Teleport ngoài, Rotate và Spin) đã được tắt trước Play Test, giữ nguyên Instance và tài nguyên VFX.
- **PASS module:** Cả hai spec progression Phase 1–3 chạy trong Studio Server; bao gồm migration fixture và tăng nhiều cấp. **PASS regression:** 11/11 Node và `git diff --check`. Output không có dòng lỗi khớp bộ lọc progression trong phiên kiểm thử.
- **PASS runtime, adapter bộ nhớ:** Hai yêu cầu điểm danh đồng thời cho kết quả OK và Busy, tổng cộng đúng 10 Gems. Retry trả AlreadyClaimed. Claim sai kỳ trả StalePeriod, claim chưa đủ điều kiện trả Incomplete. Snapshot Index có 11/11 Unit trên tài khoản QA. Skip và Replay Tutorial hoạt động qua Remote; Replay quay về collectionOpened.
- **PASS runtime, Act 1 Normal Fixed:** Match `0ffc9dcc-35ea-4ce1-94b7-4f48adfaa21d` Victory wave 5, 91 kill, 2 lượt đặt (IceHero và CrimsonHero), 175 XP (5 wave × 15, trận 40, thắng 60). Match History lưu nguồn QA, hệ số 1 mỗi wave và danh sách Unit đã đặt. Wave 5 có Boss sống đến cuối đường nên không ghi boss kill. Damage và thưởng tổng trận để trống vì chưa nối nguồn đo đáng tin.
- **PASS visual phạm vi Desktop:** Đã bấm nút Quests hiện có trong Lobby, ảnh Studio cho thấy tiến độ 91/100, 1/3 trận, 1/2 thắng, 2/10 lượt đặt và Level 25 · 175/940 XP. Mobile và toàn bộ tab chưa nghiệm thu.
- **BLOCKED persistence:** RC local có PlaceId/GameId bằng 0. Không bật DataStore, không ghi OriginalData1. **NOT RUN:** Level Up trong trận thật, hoàn thành chín bước Tutorial, reconnect hồ sơ lưu, thoát giữa claim, Boss kill, và Defeat. Fixture module không xác nhận các luồng runtime này.
- Đã thoát Play và lưu đúng `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl`. Cả 45/45 Source của manifest trong RC khớp Edit Mode. 38/45 khớp repository. Giữ bảy Source chênh lệch trong RC khi chưa có bản hợp nhất được xác minh: BattleUITheme, LobbyManager, PlacementClient, BattleStartController, HUD, SummonTransaction và SummonCinematic. Bundle repository 45 Source đã sinh lại; chưa chạy Apply toàn bộ. SHA-256 TowerDefense_DoAn.rbxl vẫn khớp mốc gốc.
- Kinh tế: Source có biên nhận Yen từ kill/wave, còn dữ liệu thưởng Gems trong UI chưa đủ để xác nhận có giao dịch Gems gameplay trên server. Không dùng số dư QA để suy ra thu nhập chính thức. Các khoản progression dự thảo chỉ chạy trong Studio.

## Final Recovery — 12/12/2026

- **PASS Source:** Áp dụng từng hunk cho bảy Source chênh lệch, giữ Phase 4 và các tối ưu Carbon. RC được lưu lại ở Edit Mode sau hai mốc ổn định. Bundle 45 Source `c941298fc184733a2e10d9f8c712d92a71991140246f584675ba8c49584aa7e9`. Chi tiết hợp nhất và Toolbox ở ANTIGRAVITY_HANDOVER.md.
- **PASS runtime trong Act 1:** IceHero và CrimsonHero mỗi loại phát một sự kiện VFX được quan sát. Bộ theo dõi Workspace không thấy TextLabel Glacial Burst hoặc Crimson Slash. Hai lệnh tạo SkillLabel đã bị bỏ; cấu hình tên kỹ năng và nhãn Gojo giữ nguyên.
- **PASS runtime, Match History và Tutorial:** Trận QA `d81a26fd-8321-46ae-80fe-8e971d82b623` Act 1 Normal Fixed, Victory, 5 wave, 92 kill, 1 Boss, Broly/IceHero/CrimsonHero, 17.119 HP thực tế bị trừ, 3.885 Yen server cấp và 210 XP. Yen chỉ tính thưởng phát qua server, không gộp tiền đầu trận hoặc hoàn tiền bán trụ. Tutorial đi qua đủ chín bước và hoàn tất từ biên nhận XP kết thúc trận. Cleanup sau trận: 0 Enemy và 0 Tower. Kết quả QA trước đó giữ nguyên.
- **PASS visual giới hạn:** Mở, tải nội dung và đóng bảng Quests bằng preset iPhone 6 Plus, viewport 735×413. Tab có thể cuộn ngang. PC 1920×1080, laptop 1366×768, tablet, và toàn bộ panel chưa nghiệm thu lại.
- **Quan sát hiệu năng:** Trận QA khoảng 215 giây. Mẫu 7 giây ở wave 2: server median/p95 16,90/18,14 ms, 42.648 Instance, Stats memory 2.777,30 → 2.782,34 MB; client 16,68/17,97 ms, 40.335 Instance, 2.800,55 → 2.808,38 MB. Mẫu 7 giây ở wave 4–5: server 16,94/18,12 ms, 42.469 Instance, 2.806,47 → 2.807,30 MB; client 66,62/67,83 ms, 40.726 Instance, 2.799,94 → 2.805,44 MB. Các cửa sổ có tải và nhịp render khác nhau, chưa đủ để kết luận rò rỉ hoặc quy mức giảm frame rate cho VFX. Chưa đo toàn bộ Particle/Tween/Connection/AnimationTrack hoặc cleanup qua Replay.
- **PASS module:** Spec progression chạy trong Studio Server, có thêm fixture giữ Damage, Boss, Yen và XP. **PASS regression:** 11/11 Node và git diff --check. **BLOCKED:** Auto-review từ chối bật DDA trong Edit Mode cho bài so sánh. Thuật toán và cờ Fixed của RC giữ nguyên. Persistence vẫn BLOCKED vì PlaceId/GameId bằng 0. **NOT RUN:** Level Up trực tiếp, XP claim Quest trong trận thật, thoát giữa giao dịch, test tái đăng nhập hồ sơ lưu, Act 3 DDA và kiểm tra hitbox ngoài biên bằng trận thực.
