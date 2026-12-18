# Deck Defenders

Project Roblox Studio và Luau cho tower defense 3D và nghiên cứu DDA. Giữ các thay đổi trong phạm vi được yêu cầu và bảo toàn thay đổi đang có của người dùng.

## Khi dùng skill

| Công việc | Skill và quy tắc |
| --- | --- |
| Sửa lỗi | Dùng `systematic-debugging`, `roblox-luau` và `roblox-testing`. Xác minh nguyên nhân bằng chứng trước khi sửa. |
| Giao diện và input | Dùng `roblox-ui`, `roblox-game-ux` và `roblox-input` cho HUD, Hotbar, Yen, Shop, Lobby, Victory và Defeat. Kiểm tra Desktop và Mobile khi có môi trường phù hợp. |
| Gameplay | Dùng `roblox-game-systems`, `roblox-game-design` và `genre-tower-defense` cho Hero, Enemy, Wave, Combat, Economy và DDA. Chỉ áp dụng nguyên lý thiết kế Tower Defense phù hợp Roblox và dùng API Roblox/Luau. |
| Client–server | Dùng `roblox-networking` và `roblox-security`. Server quyết định số tiền, sát thương, quyền sở hữu và giới hạn Hero. |
| Tối ưu | Dùng `roblox-performance`. Đo trước khi tối ưu và chỉ báo cáo FPS, RAM cùng các số liệu có bằng chứng. |
| Animation và VFX | Ưu tiên `roblox-vfx`, `roblox-animation`, `roblox-animation-vfx`, `game-feel`, `roblox-animation-audio-feedback`, `roblox-characters-animation`, `roblox-performance` và `roblox-studio-mcp`. Dùng nguyên tắc chung của `create-game-vfx` nếu đã rà soát và có sẵn. Chỉ áp dụng API Roblox. Căn nhịp hình ảnh theo mốc sát thương của server, kiểm tra quyền asset, giới hạn chi tiết và xác minh dọn hiệu ứng trong Studio. |
| Đồng bộ Studio | Dùng `roblox-studio-mcp` và `roblox-tooling`. Xác minh đúng bản sao RBXL, Source thực tế và BuildVersion. Khi MCP không khả dụng, dùng `tools/generated/studio-one-click-sync.luau` trong Edit Mode của bản sao RC. |
| Kiểm thử và nghiệm thu | Dùng `test-driven-development`, `roblox-testing`, `requesting-code-review` và `verification-before-completion`. Chỉ đánh dấu runtime PASS khi đã chạy trong Studio và có bằng chứng. Dùng checklist review tại chỗ nếu không có quyền điều phối reviewer. |
| Nghiên cứu DDA | Dùng `experimental-design` và `roblox-analytics-liveops`. Tách rõ dữ liệu mô phỏng, QA và dữ liệu thực nghiệm người chơi thật. |
| Công việc bổ sung | Dùng `writing-plans` cho thay đổi nhiều bước, `roblox-architecture` khi thay đổi ranh giới hệ thống và `roblox-characters-animation` khi xử lý nhân vật hoặc animation. |

## Phạm vi và quyền truy cập

- Skill nằm trong `.agents/skills/`. Khi skill chưa có hoặc chưa được Codex nhận diện, áp dụng quy tắc của dự án và ghi rõ giới hạn đó.
- Ví dụ cài công cụ, chạy script, cấu hình MCP, dùng Open Cloud hoặc tải dữ liệu lên chỉ là tài liệu tham khảo. Kiểm tra mã và quyền hiện có trước khi thực hiện. Giữ mã nguồn, secret và thông tin cá nhân trong môi trường được phép. Tránh in tên hoặc giá trị secret vào log.
- Giữ nguyên RBXL gốc. Đồng bộ và kiểm thử trên bản sao đã xác nhận. Chỉ push, merge, publish hoặc gửi dữ liệu ra ngoài khi người dùng đã cho phép hành động đó.

## Quy tắc phát triển Deck Defenders

- Chỉ làm việc tại `E:\Roblox Game ĐACN\` trên nhánh `audit/full-project-review`. Bản Studio duy nhất dùng để đồng bộ là `reports/local/DeckDefenders-hero-limits-v2-RC.rbxl`. Áp dụng các quy tắc này cho mọi nhiệm vụ tiếp theo.
- Chỉnh trực tiếp Source của project hiện tại. Tái sử dụng Script, ModuleScript, Controller và RemoteEvent hiện có. Giới hạn thay đổi trong phạm vi nhiệm vụ và bảo toàn chức năng ổn định. Dùng 22 skill đã cài theo bảng trên và Git để theo dõi, đối chiếu và hỗ trợ rollback.
- Giữ nguyên cấu trúc thư mục, project, workspace và repository. Chỉ tạo nhánh khi người dùng yêu cầu. Không viết lại toàn bộ project, dựng hệ thống hoặc Script trùng, tạo tài liệu trùng lặp, tạo thêm RBXL hay bản RC v3, v4 hoặc premium-play-ui-v1.
- Khi Source đổi, cập nhật manifest và sinh lại `tools/generated/studio-one-click-sync.luau`. Đồng bộ trong Edit Mode vào đúng RC hiện tại. Giữ `BuildVersion=hero-limits-v2` và dùng fingerprint Source của bundle để phân biệt từng lần cập nhật. Khi cần thao tác thủ công, cung cấp đúng một lệnh PowerShell để chép bundle.
- Chạy regression trước khi báo hoàn thành. Giữ nguyên RBXL gốc và tránh mọi thao tác tự động push, merge hoặc publish.

## Phạm vi redesign Play UI

- Trước khi xây khu chức năng trong Lobby, kiểm tra các công trình và Model có sẵn trong Roblox Studio. Ưu tiên khu vực người dùng đã thiết kế và chỉ bổ sung chức năng cần thiết. Áp dụng cho Summon, Shop, Traits, Evolution, Trading, Quests, Daily Rewards, Events và Play Portal.

- Chỉ nâng cấp Play Menu, Story, World Selection, Act Selection và Party Lobby dựa trên video tham chiếu. Tập trung vào bố cục, typography, gradient, banner, thumbnail, hiệu ứng và trải nghiệm người chơi.
- Giữ nguyên gameplay, Hero, Yen Economy, combat, wave, multiplayer, DDA và telemetry. Dùng lại các controller và luồng server sẵn có.

## Mandatory New Unit Integration Checklist

Áp dụng mỗi khi tạo, nhập hoặc phát triển Unit mới.

- [ ] Kiểm tra Model, Rig và Script lạ trong tài nguyên nhập. Giữ nguyên các biện pháp cách ly bảo mật.
- [ ] Chuẩn hóa kích thước nhân vật.
- [ ] Đăng ký UnitData và Unit Registry qua nguồn dữ liệu dùng chung.
- [ ] Tích hợp Idle Animation, Skill Animation và VFX gốc.
- [ ] Tích hợp Combat, Damage, SPA, Range, Placement Limit và AoE Indicator.
- [ ] Xác minh Upgrade và Sell.
- [ ] Hiển thị trong Collection với Model 3D trong ViewportFrame.
- [ ] Tích hợp Equip, Unequip, Hotbar và Party Lobby qua dữ liệu sở hữu do server quản lý.
- [ ] Cấp Unit cho tài khoản kiểm thử trong môi trường Developer Testing.
- [ ] Khai báo Rarity trong Unit Registry. Sau khi nghiệm thu runtime, bật `summonable` và xác minh Unit xuất hiện trong Banner, có tỷ lệ đúng và nhận được qua Summon. Áp dụng mặc định cho Unit mới trừ khi người dùng yêu cầu Unit độc quyền. UI và server đọc cùng registry, không duy trì danh sách riêng.
- [ ] Kiểm thử trực tiếp trong trận đấu.
- [ ] Đồng bộ Source giữa Studio và repository, rồi lưu đúng bản RC hiện tại.

Chỉ nghiệm thu Unit khi có bằng chứng trong Studio rằng Unit xuất hiện trong Collection, trang bị được, đặt được và sử dụng đúng kỹ năng trong trận.

Với kỹ năng có VFX dài, kiểm tra cùng lúc animation, mốc sát thương, SPA ở mọi cấp nâng cấp và cleanup khi bán trụ hoặc kết thúc trận. Xác minh kỹ năng không chồng lên lần tung trước.

Unit mới dùng cinematic mặc định theo Rarity khi chưa có preset riêng. Chỉ trình diễn kết quả Summon đã được server xác nhận. Kiểm tra Skip và phục hồi camera, HUD, model, VFX và âm thanh trước khi nghiệm thu.

Unit Registry là nguồn dữ liệu chung cho Collection, Inventory, Equip, Hotbar, Combat, Upgrade, Sell và AoE Indicator. Banner chỉ nhận Unit đã nghiệm thu và được bật quyền triệu hồi trong registry. Quyền sở hữu và kết quả triệu hồi do server quyết định.

Kho hồ sơ chính thức dự kiến là `OriginalData1`, sau khi xác minh tương thích với dữ liệu đang vận hành. Dùng hồ sơ kiểm thử cách ly trong Studio. Nếu tải hồ sơ thất bại, từ chối giao dịch và giữ nguyên dữ liệu đã lưu.

## Rà soát tài nguyên nhập

- Khi tích hợp VFX người dùng cung cấp, kiểm tra toàn bộ cấu trúc gồm Model cha, Model con, Instance cùng cấp và tham chiếu phụ thuộc. Giữ hình dạng, kích thước, màu, mật độ và trình tự phát theo cấu hình gốc. Chỉ loại bỏ hoặc thay đổi thành phần được người dùng yêu cầu rõ ràng. Nghiệm thu cả Combat và hình ảnh trong trận.

- Trước khi dùng Model, Unit hoặc VFX từ Toolbox hoặc Creator Store, chọn bản nhập và chạy `tools/studio-security-scan.luau` trong Edit Mode. Rà soát toàn bộ Script, LocalScript và ModuleScript lồng nhau, kể cả script đang tắt, trước khi Play Test.
- Loại bỏ script không cần thiết khỏi template chỉ chứa Model hoặc VFX. Không tải hoặc chạy mã bên ngoài chưa được rà soát.
- Sau khi xử lý mã độc, quét lại bản RC đã lưu và quét sau đồng bộ. Giữ nguyên RBXL gốc.
