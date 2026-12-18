# Kiểm tra gói nhân vật trong Roblox Studio

Đọc qua Roblox Studio MCP ở Edit Mode của `DeckDefenders-hero-limits-v2-RC.rbxl`. `GameManager.BuildVersion` là `hero-limits-v2`. Kiểm tra này chỉ đọc. Chưa chạy Play Test.

## Cấu trúc và phân loại

- `Workspace.Model` có 8 nhóm. Kiểm kê 115 rig có Humanoid và một model nhân vật không có Humanoid.
- Cả 115 Humanoid báo R6. Cả 115 rig có `HumanoidRootPart` là BasePart và root đang `Anchored`. Mỗi rig có từ 5 đến 28 Motor6D. Không thấy Instance lớp `Accessory` trong gói rig. Các chi tiết nhìn thấy có thể là Part/MeshPart hoặc Weld, ví dụ tóc và kiếm của `aether`.
- Ưu tiên thử làm Unit gồm `xiao`, `d4c`, `king crimson`, `tusk act 4`. Chúng có đủ tên bộ phận R6, root và Motor6D có đủ hai đầu nối trong cùng model. `tusk act 4` có sẵn Animator.
- `the world` có bộ phận R6 chuẩn nhưng 22/28 Motor6D thiếu Part1. `shanks` có 5 Motor6D và thiếu tên Head chuẩn. Hai mẫu này cần rà khớp trước khi thử.
- 110 rig thiếu ít nhất một tên bộ phận chuẩn R6. Ví dụ `aether` dùng `hhead`. TowerServer hiện có nhánh tìm đúng `Head` và `HumanoidRootPart`. Hai template đang dùng `IceHero` và `CrimsonHero` đều là R15, nên các rig mới cần kiểm tra animation, vị trí gốc, va chạm và VFX trước khi tích hợp.
- `gold experience requiem` là một model riêng với 51 BasePart trực tiếp, 6 Motor6D và 44 Weld trong model. Thiếu Humanoid và `HumanoidRootPart`, cần dựng rig hoặc dùng làm mô hình trưng bày.

## Script trong gói

Chỉ thấy một `LuaSourceContainer`. `Workspace.Model.extra.drip goku.read then delete lol` là Script đang bật. Source 30 ký tự chỉ chứa một dòng chữ đùa không phải cú pháp Luau hợp lệ. Không thấy ModuleScript hoặc LocalScript trong gói. Đã đọc Source qua MCP và chưa chạy script.

## Kiểm kê theo nhóm

Cột **Humanoid / root** ghi nhận hai Instance. **Khớp lỗi** đếm Motor6D thiếu đầu nối hoặc trỏ ra ngoài rig. **Phần thiếu** là tên BasePart chuẩn R6 ở con trực tiếp. **Acc.** đếm Instance lớp Accessory.

### genshin impact

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| aether | Có / Có | R6 | 7 | 0 | 0 | Head |
| childe/tartaglia | Có / Có | R6 | 7 | 0 | 0 | Head |
| diluc | Có / Có | R6 | 7 | 0 | 0 | Head |
| ganyu | Có / Có | R6 | 8 | 0 | 0 | Head |
| jean | Có / Có | R6 | 7 | 0 | 0 | Head |
| lumine | Có / Có | R6 | 7 | 0 | 0 | Head |
| venti | Có / Có | R6 | 8 | 0 | 0 | Head |
| xiao | Có / Có | R6 | 7 | 0 | 0 | — |
| zhongli | Có / Có | R6 | 7 | 0 | 0 | Head |

### extra

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| adult gon | Có / Có | R6 | 6 | 0 | 0 | Head |
| black asta | Có / Có | R6 | 8 | 0 | 0 | Head |
| deku (100%) | Có / Có | R6 | 6 | 0 | 0 | Head |
| dio (greatest high) | Có / Có | R6 | 6 | 0 | 0 | Head |
| drip goku | Có / Có | R6 | 6 | 0 | 0 | Head |
| gilgamesh (full power) | Có / Có | R6 | 7 | 0 | 0 | Head |
| gojo (unblindfolded) | Có / Có | R6 | 6 | 0 | 0 | Head |
| grimmjow (cfyow) | Có / Có | R6 | 6 | 0 | 0 | Head |
| ichigo (bankai) | Có / Có | R6 | 7 | 0 | 0 | Head |
| killua (godspeed) | Có / Có | R6 | 6 | 0 | 0 | Head |
| paimon | Có / Có | R6 | 7 | 0 | 0 | Head |
| sanji (diable jambe) | Có / Có | R6 | 6 | 0 | 0 | Head |

### Model

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| akame | Có / Có | R6 | 7 | 0 | 0 | Head |
| archer (EMIYA) | Có / Có | R6 | 8 | 0 | 0 | Head |
| asta | Có / Có | R6 | 8 | 0 | 0 | Head |
| boruto | Có / Có | R6 | 6 | 0 | 0 | Head |
| chad eren | Có / Có | R6 | 6 | 0 | 0 | Head |
| deku | Có / Có | R6 | 6 | 0 | 0 | Head |
| edward | Có / Có | R6 | 6 | 0 | 0 | Head |
| eren | Có / Có | R6 | 6 | 0 | 0 | Head |
| genos | Có / Có | R6 | 6 | 0 | 0 | Head |
| gilgamesh | Có / Có | R6 | 6 | 0 | 0 | Head |
| gintoki | Có / Có | R6 | 6 | 0 | 0 | Head |
| gojo | Có / Có | R6 | 6 | 0 | 0 | Head |
| gon | Có / Có | R6 | 6 | 0 | 0 | Head |
| kaneki | Có / Có | R6 | 6 | 0 | 0 | Head |
| killua | Có / Có | R6 | 6 | 0 | 0 | Head |
| kirito | Có / Có | R6 | 8 | 0 | 0 | Head |
| levi | Có / Có | R6 | 6 | 0 | 0 | Head |
| light yagami | Có / Có | R6 | 7 | 0 | 0 | Head |
| meliodas | Có / Có | R6 | 6 | 0 | 0 | Head |
| natsu | Có / Có | R6 | 6 | 0 | 0 | Head |
| rengoku | Có / Có | R6 | 7 | 0 | 0 | Head |
| saber | Có / Có | R6 | 7 | 0 | 0 | Head |
| saitama | Có / Có | R6 | 6 | 0 | 0 | Head |
| shigeo (mob) | Có / Có | R6 | 6 | 0 | 0 | Head |
| shinra | Có / Có | R6 | 6 | 0 | 0 | Head |
| shirou | Có / Có | R6 | 8 | 0 | 0 | Head |
| tanjiro | Có / Có | R6 | 7 | 0 | 0 | Head |
| todoroki | Có / Có | R6 | 6 | 0 | 0 | Head |
| yuji | Có / Có | R6 | 6 | 0 | 0 | Head |
| yusuke | Có / Có | R6 | 6 | 0 | 0 | Head |

### jojo's bizarre adventure

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| crazy diamond | Có / Có | R6 | 6 | 0 | 0 | Head |
| d4c | Có / Có | R6 | 7 | 0 | 0 | — |
| diavolo | Có / Có | R6 | 6 | 0 | 0 | Head |
| dio | Có / Có | R6 | 6 | 0 | 0 | Head |
| funny valentine | Có / Có | R6 | 6 | 0 | 0 | Head |
| giorno | Có / Có | R6 | 6 | 0 | 0 | Head |
| gold experience | Có / Có | R6 | 6 | 0 | 0 | Head |
| johnny | Có / Có | R6 | 6 | 0 | 0 | Head |
| jonathan | Có / Có | R6 | 6 | 0 | 0 | Head |
| joseph | Có / Có | R6 | 6 | 0 | 0 | Head |
| josuke | Có / Có | R6 | 6 | 0 | 0 | Head |
| jotaro | Có / Có | R6 | 6 | 0 | 0 | Head |
| king crimson | Có / Có | R6 | 6 | 0 | 0 | — |
| star platinum | Có / Có | R6 | 6 | 0 | 0 | Head |
| the world | Có / Có | R6 | 28 | 22 | 0 | — |
| tusk act 4 | Có / Có | R6 | 6 | 0 | 0 | — |
| gold experience requiem | Thiếu / Thiếu | Chưa xác định | 6 | Chưa đối chiếu | 0 | Cần dựng rig |

### dragon ball

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| broly (lssj) | Có / Có | R6 | 6 | 0 | 0 | Head |
| cell | Có / Có | R6 | 6 | 0 | 0 | Head |
| frieza | Có / Có | R6 | 7 | 0 | 0 | Head |
| gogeta | Có / Có | R6 | 6 | 0 | 0 | Head |
| gohan (cell saga) | Có / Có | R6 | 6 | 0 | 0 | Head |
| goku | Có / Có | R6 | 6 | 0 | 0 | Head |
| jiren | Có / Có | R6 | 6 | 0 | 0 | Head |
| krillin | Có / Có | R6 | 6 | 0 | 0 | Head |
| piccolo | Có / Có | R6 | 6 | 0 | 0 | Head |
| trunks | Có / Có | R6 | 6 | 0 | 0 | Head |
| vegeta | Có / Có | R6 | 6 | 0 | 0 | Head |
| vegito | Có / Có | R6 | 6 | 0 | 0 | Head |

### one piece

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| ARLONG ARLONG ARLONG | Có / Có | R6 | 6 | 0 | 0 | Head |
| ace | Có / Có | R6 | 6 | 0 | 0 | Head |
| crocodile | Có / Có | R6 | 6 | 0 | 0 | Head |
| doflamingo | Có / Có | R6 | 6 | 0 | 0 | Head |
| kurohige | Có / Có | R6 | 6 | 0 | 0 | Head |
| law | Có / Có | R6 | 8 | 0 | 0 | Head |
| luffy | Có / Có | R6 | 6 | 0 | 0 | Head |
| sabo | Có / Có | R6 | 6 | 0 | 0 | Head |
| sanji | Có / Có | R6 | 6 | 0 | 0 | Head |
| shanks | Có / Có | R6 | 5 | 0 | 0 | Head, Left Arm |
| shirohige | Có / Có | R6 | 7 | 0 | 0 | Head |
| zoro | Có / Có | R6 | 9 | 0 | 0 | Head |

### naruto shippuden

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| itachi | Có / Có | R6 | 6 | 0 | 0 | Head |
| kakashi | Có / Có | R6 | 6 | 0 | 0 | Head |
| madara | Có / Có | R6 | 6 | 0 | 0 | Head |
| minato | Có / Có | R6 | 6 | 0 | 0 | Head |
| naruto | Có / Có | R6 | 6 | 0 | 0 | Head |
| neji | Có / Có | R6 | 6 | 0 | 0 | Head |
| obito | Có / Có | R6 | 6 | 0 | 0 | Head |
| orochimaru | Có / Có | R6 | 6 | 0 | 0 | Head |
| pain | Có / Có | R6 | 6 | 0 | 0 | Head |
| rock lee | Có / Có | R6 | 6 | 0 | 0 | Head |
| sakura | Có / Có | R6 | 6 | 0 | 0 | Head |
| sasuke | Có / Có | R6 | 6 | 0 | 0 | Head |

### bleach

| Nhân vật | Humanoid / root | Rig | Motor6D | Khớp lỗi | Acc. | Phần thiếu |
| --- | --- | --- | ---: | ---: | ---: | --- |
| aizen | Có / Có | R6 | 7 | 0 | 0 | Head |
| byakuya | Có / Có | R6 | 7 | 0 | 0 | Head |
| gin | Có / Có | R6 | 7 | 0 | 0 | Head |
| grimmjow | Có / Có | R6 | 7 | 0 | 0 | Head |
| hitsugaya | Có / Có | R6 | 6 | 0 | 0 | Head |
| ichigo | Có / Có | R6 | 7 | 0 | 0 | Head |
| kisuke | Có / Có | R6 | 7 | 0 | 0 | Head |
| rukia | Có / Có | R6 | 7 | 0 | 0 | Head |
| shinji | Có / Có | R6 | 7 | 0 | 0 | Head |
| shunsui | Có / Có | R6 | 8 | 0 | 0 | Head |
| starrk res | Có / Có | R6 | 8 | 0 | 0 | Head |
| yamamoto | Có / Có | R6 | 7 | 0 | 0 | Head |

