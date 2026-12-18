# Nguồn và quyền sử dụng

Rà soát ngày 18/12/2026 cho bản dự kiến v1.0. [LICENSE](LICENSE) chỉ bao phủ phần nguyên gốc. Nhóm phát triển phụ trách tích hợp luật trận, DDA, vòng đời Unit, giao dịch, UI, telemetry, kiểm thử và công cụ đồng bộ. Việc viết bộ phát VFX hoặc controller không xác lập quyền sở hữu tài nguyên mà chúng gọi.

## Roblox và tài nguyên đồ họa

[Điều khoản Creator Store](https://en.help.roblox.com/hc/en-us/articles/21308223046932-Creator-Store-Terms) quy định phạm vi sử dụng trong Roblox Studio. [Quyền truy cập asset](https://create.roblox.com/docs/projects/assets/privacy) còn phụ thuộc loại tài nguyên và quyền cấp cho người tạo hoặc trải nghiệm. Việc một đối tượng tải được trong RC không chứng minh quyền đóng gói nó lên GitHub hay quyền sử dụng nhân vật gốc.

| Thành phần | Nguồn nhận diện | Kết quả rà soát |
|---|---|---|
| Bản đồ, Lobby, rig, mesh, texture, phụ kiện | Place gốc và model đã nhập vào Studio. Có [kiểm kê model](docs/audit/ANIME_MODEL_INSPECTION.md) | Chưa đủ liên kết Creator Store, tên tác giả và chứng từ cho từng model. Không phát hành lại bộ model. |
| Nhân vật và hình tượng anime | [Registry 11 Unit](src/ReplicatedStorage/Modules/UnitLoadout.luau) | Tên dùng để mô tả chức năng. Chưa xác minh quyền sở hữu trí tuệ đối với từng hình tượng. |
| Animation | Instance Animation trong RC, ví dụ `rbxassetid://3683231351`, `rbxassetid://3445715100`. Xem trường animations của `tools/inspect-place.mjs` | Đây là ID tham chiếu trong place, chưa chứng minh đang dùng ở trận hay có quyền chuyển giao. |
| VFX nhập qua Studio | [UnitSkillVFX](src/ReplicatedStorage/Modules/UnitSkillVFX.luau), gồm electricslam, Thunder God, stark, FireMegaExplosion, WindBig, Orb và bộ Red/Blue/PURPLE | Tên Instance giúp đối chiếu nội bộ. Cần xác nhận ID gói, người đăng, quyền dùng và các phụ thuộc. |
| Nhạc, âm thanh, icon và ảnh UI | Tham chiếu trong Source và place, gồm [SummonCinematic](src/ReplicatedStorage/Modules/SummonCinematic.luau) | Chưa xác minh toàn bộ quyền phát hành. Video demo đã loại track âm thanh. |
| Minh họa README | `docs/act-1.jpg` từ DeckCombatStress-Act1, `docs/combat.jpg` và `docs/gameplay.mp4` từ Broly-Zuki-AllMight-VFX-Gameplay, trích đoạn từ giây 18 | Ghi hình QA trong Studio. Rà quyền công bố hình ảnh chứa tài nguyên nhập trước khi đưa lên kênh công khai. |

Trước khi phân phối, đối chiếu từng gói với trang nguồn, chủ sở hữu, lịch sử nhận tài nguyên, phạm vi cấp phép và quyền trên Experience đích. Ghi nhận bằng chứng riêng cho nội dung được nhúng trong RBXL và phương tiện truyền thông. Tạm giữ ngoài gói phát hành mọi tài nguyên thiếu bằng chứng. Bản RBXL nền đã được Git theo dõi từ trước cần được xử lý riêng.

## Mã bên thứ ba

| Thư viện | Tham chiếu và tình trạng |
|---|---|
| MAD STUDIO / loleris, ProfileStore | [Bản tích hợp](src/ServerScriptService/ServerSource/Externals/ProfileStore.lua), [dự án upstream](https://github.com/MadStudioRoblox/ProfileStore) công bố Apache-2.0. Cần ghép đúng phiên bản, giữ LICENSE, NOTICE nếu có và ghi rõ thay đổi trước khi phân phối. ProfileService.lua ở cùng thư mục là lớp tương thích. |
| evaera/promise 4.0.0 | [MIT, Eryn L. K.](src/ReplicatedStorage/Packages/_Index/evaera_promise@4.0.0/promise/LICENSE). Giữ các giấy phép lồng trong TestEZ và Lemur. |
| sleitnick/comm 1.0.1, option 1.0.5, signal 2.0.3 | Các manifest Wally trong [Packages](src/ReplicatedStorage/Packages/_Index) khai báo MIT. Cần kiểm tra đủ thông báo tác quyền của từng bản trước khi phát hành. |
| Knit | Thư mục `superbullet_knit@0.0.1` chứa [manifest](src/ReplicatedStorage/Packages/_Index/superbullet_knit@0.0.1/knit/wally.toml) ghi sleitnick/knit 1.7.0, MIT. Chưa xác minh khác biệt của bản đóng gói. |
| Công cụ phát triển | Node.js và luau-web dùng để kiểm thử. [Danh mục Agent Skills](docs/audit/AGENT_SKILLS_SETUP.md) ghi nguồn của các skill đã cài tại thời điểm lập báo cáo. Giữ giấy phép đi kèm từng thư mục. |

## Công cụ AI

ChatGPT hỗ trợ phân tích và trình bày. Codex hỗ trợ lập trình, kiểm thử và lập tài liệu. Google Antigravity hỗ trợ cải tiến giao diện và tối ưu hệ thống. Nhóm đồ án chịu trách nhiệm rà soát kết quả và xin phép sử dụng tài nguyên.
