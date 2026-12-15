# Starfall Command 2D 커스텀 에셋 요청 목록 (테라 연합 1차 진영 기준)

이 문서는 `AGENTS.md` 원칙에 따라 소유자가 직접 제작해 Roblox Creator Hub에 업로드한 2D 이미지 에셋의 정확한 슬롯 목록과 등록 상태를 기록한다. 모든 키는 `src/ReplicatedStorage/Shared/AssetCatalog.luau`의 `AssetCatalog.Assets` 구조와 **1:1로 일치**한다.

- **현재 상태**: **테라 연합 핵심 2D PNG 에셋 22종 전원 등록 완료** (`src/ReplicatedStorage/Shared/AssetCatalog.luau` 반영 완료).
- **자동 폴백(Fallback) 및 와이어프레임 연동**:
  - 별도 `Wireframe` 선화 슬롯이 `nil`인 경우에도 `AssetCatalog.getUnitWireframe` / `getBuildingWireframe`가 해당 유닛·건물의 등록된 `Icon` 에셋을 자동 폴백으로 사용해 클래식 StarCraft 체력 색조(초록 `>65%` → 노랑 `31~65%` → 빨강 `≤30%`) `ImageColor3` 틴트를 적용한다.
  - 미등록 선택 슬롯(`UI.BattleNetFrame`, `CommandIcons.Rally` 등)은 `nil`로 유지되어 Roblox 에셋 로드 오류가 발생하지 않는다.
- **적용 방법**: 추가 선택 슬롯을 Roblox Creator Hub에 업로드한 뒤 `src/ReplicatedStorage/Shared/AssetCatalog.luau`에 `"rbxassetid://<숫자ID>"`를 입력하고 `.\build-place.ps1`을 실행하면 PC 3분할 콘솔과 모바일 HUD에 즉시 반영된다.

## 공통 아트 디렉션 (Terra Federation SF Command Console)

- **배경/금속 팔레트**: Deep Void (`#050608`), Gunmetal Steel (`#1B1E24`), Weathered Bronze (`#3B352E` / `#554A3E`), Alert Crimson (`#8F1D1D` / `#D93838`)
- **강조 팔레트**: Tactical Cyan (`#38BDF8`), Amber Gold (`#FACC15`), Emerald Wireframe (`#22C55E` / `#4ADE80`)
- **스타일 지침**: 클래식 우주 SF RTS 감성의 선명한 실루엣과 높은 대비. 배경 이미지(`LobbyBackdrop`)는 `ScaleType.Crop` + 반투명 다크 스크림(`RGB(5, 7, 11)`, 투명도 `0.46`)으로 렌더링하고, 모든 아이콘·엠블럼·초상화·와이어프레임은 `ScaleType.Fit` + `BackgroundTransparency = 1`로 비율 깨짐이나 잘림 없이 렌더링한다.

---

## 1. UI 및 HUD 프레임 (`AssetCatalog.Assets.UI` — 핵심 5종 등록 완료 / 1종 선택)

| `AssetCatalog` 경로 | 상태 | 등록된 Asset ID | 용도 | 권장 해상도 (px) |
|---|---|---|---|---|
| `UI.LobbyBackdrop` | **등록 완료** | `rbxassetid://107726853143478` | Battle.net 화면 A~E(로비·채널·방 목록·방 생성·출격 대기실) 풀블리드 배경 | `1920x1080` |
| `UI.TerranEmblem` | **등록 완료** | `rbxassetid://82364004753400` | 테라 연합 공식 문장 — 좌상단 배틀넷 로고 배지, 출격 대기실 헤더·진영 슬롯, 인게임 미선택 스탠바이 콘솔 (레거시 별칭 `Emblems.TerranFederationEmblem`) | `512x512` |
| `UI.MineralsIcon` | **등록 완료** | `rbxassetid://133620194739080` | PC 우상단 자원 바 & 모바일 `MobileTopRibbon` 미네랄 아이콘 | `64x64` |
| `UI.GasIcon` | **등록 완료** | `rbxassetid://133691661987171` | PC 우상단 자원 바 & 모바일 `MobileTopRibbon` 가스 아이콘 | `64x64` |
| `UI.SupplyIcon` | **등록 완료** | `rbxassetid://125953228104883` | PC 우상단 자원 바 & 모바일 `MobileTopRibbon` 보급 아이콘 | `64x64` |
| `UI.BattleNetFrame` | 선택 (미등록) | `nil` (절차적 건메탈 아머 프레임 활성) | 배틀넷 아머 프레임 / 하단 콘솔 오버레이 | `1920x256` |

---

## 2. 테라 연합 유닛 (`AssetCatalog.Assets.TerraUnits` — 6종 등록 완료)

> 각 유닛의 업로드 PNG는 `Portrait`(중앙 HUD CRT 통신 초상화)와 `Icon`(PC 3×3 생산 카드·모바일 원형 메달리온)에 직접 연결되며, 별도 `Wireframe` 선화가 `nil`일 때 `AssetCatalog.getUnitWireframe`가 `Icon`을 체력 색조 틴트 와이어프레임으로 자동 폴백한다.

| 유닛 (한글/영문) | `AssetCatalog` 경로 | 상태 | 등록된 Asset ID | 적용 위치 |
|---|---|---|---|---|
| **테라 일꾼 (SCV)** | `TerraUnits.Worker.Portrait` / `Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://100443772720381` | 중앙 선택 CRT 초상화·체력 와이어프레임·2×6 다중 선택·PC 생산 카드·모바일 `TRAIN` 메달리온 |
| **테라 해병 (마린)** | `TerraUnits.Marine.Portrait` / `Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://129754428415336` | 중앙 선택 CRT 초상화·체력 와이어프레임·2×6 다중 선택·PC 생산 카드·모바일 `TRAIN` 및 좌하단 `병력` 메달리온 |
| **시즈 탱크** | `TerraUnits.SiegeTank.Portrait` / `Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://129151526703182` | 중앙 선택 CRT 초상화·체력 와이어프레임·2×6 다중 선택·PC 생산 카드·모바일 `TRAIN` 메달리온 |
| **드랍십** | `TerraUnits.Dropship.Portrait` / `Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://103544769903493` | `AssetCatalog` 정식 등록 (선택 초상화·와이어프레임·생산 슬롯 즉시 연동) |
| **발키리** | `TerraUnits.Valkyrie.Portrait` / `Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://83541492273138` | 중앙 선택 CRT 초상화·체력 와이어프레임·2×6 다중 선택·PC 생산 카드·모바일 `TRAIN` 메달리온 |
| **배틀크루저** | `TerraUnits.Battlecruiser.Portrait` / `Icon` (`TerraUnits.Battlecruiser.Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://70794491735295` | `AssetCatalog` 정식 등록 (선택 초상화·와이어프레임·생산 슬롯 즉시 연동) |

---

## 3. 테라 연합 건물 (`AssetCatalog.Assets.TerraBuildings` — 3종 등록 완료)

> 각 건물의 업로드 PNG는 `Icon`(PC 3×3 건설 카드·모바일 `BUILD` 메달리온·중앙 선택 초상화)에 연결되며, 별도 `Wireframe` 선화가 `nil`일 때 `AssetCatalog.getBuildingWireframe`가 `Icon`을 체력 색조 틴트 와이어프레임으로 자동 폴백한다.

| 건물 (한글/영문) | `AssetCatalog` 경로 | 상태 | 등록된 Asset ID | 적용 위치 |
|---|---|---|---|---|
| **커맨드 센터** | `TerraBuildings.CommandCenter.Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://113132030478803` | PC `BUILD` 카드·모바일 `BUILD` 및 좌하단 `기지` 메달리온·중앙 선택 초상화/와이어프레임 |
| **서플라이 디포** | `TerraBuildings.SupplyDepot.Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://91520928043705` | PC `BUILD` 카드·모바일 `BUILD` 메달리온·중앙 선택 초상화/와이어프레임 |
| **배럭** | `TerraBuildings.Barracks.Icon` (`Wireframe` 자동 폴백) | **등록 완료** | `rbxassetid://109110057423366` | PC `BUILD` 카드·모바일 `BUILD` 메달리온·중앙 선택 초상화/와이어프레임 |

---

## 4. 3×3 커맨드 카드 핵심 명령 아이콘 (`AssetCatalog.Assets.CommandIcons` — 핵심 8종 등록 완료 / 1종 선택)

| `AssetCatalog` 경로 | 상태 | 등록된 Asset ID | 단축키 | 적용 위치 |
|---|---|---|---|---|
| `CommandIcons.Move` | **등록 완료** | `rbxassetid://88366658184048` | `M` | PC 3×3 커맨드 카드 & 모바일 `MobileActionDock` `이동` |
| `CommandIcons.Stop` | **등록 완료** | `rbxassetid://78463243057466` | `S` | PC 3×3 커맨드 카드 & 모바일 `MobileActionDock` `정지` |
| `CommandIcons.Hold` | **등록 완료** | `rbxassetid://81698073215984` | `H` / `D` | PC 3×3 커맨드 카드 & 모바일 `MobileActionDock` `방어` |
| `CommandIcons.Attack` | **등록 완료** | `rbxassetid://113896098607655` | `A` | PC 3×3 커맨드 카드 & 모바일 `MobileActionDock` `공격` |
| `CommandIcons.Gather` | **등록 완료** | `rbxassetid://81690926592400` | `G` | PC 3×3 커맨드 카드 & 모바일 `MobileActionDock` `채집` |
| `CommandIcons.Build` | **등록 완료** | `rbxassetid://94059025768975` | `B` / `E` | PC 3×3 커맨드 카드 `건설`/`배치` & 모바일 `BUILD` `배치` |
| `CommandIcons.Train` | **등록 완료** | `rbxassetid://117503822100745` | `Q` / `T` | PC 3×3 커맨드 카드 `일꾼` 생산 슬롯 |
| `CommandIcons.Cancel` | **등록 완료** | `rbxassetid://83175694366593` | `C` | PC 3×3 커맨드 카드 `취소`·`TRAIN` `취소` & 모바일 `TRAIN` `취소`·좌하단 `해제` |
| `CommandIcons.Rally` | 선택 (미등록) | `nil` (`⇄` 글리프 폴백) | `P` | PC 3×3 커맨드 카드 & 모바일 `순찰` |

---

## 적용 요약

- **총 등록 완료**: 22 / 22 핵심 테라 연합 2D 에셋 (UI/배경/엠블럼/자원 5종 + 테라 유닛 6종 + 테라 건물 3종 + 커맨드 아이콘 8종)
- **검증 스크립트**: `tests/smoke_check.ps1`에서 22종 모든 정확한 `rbxassetid://` 문자열이 `src/ReplicatedStorage/Shared/AssetCatalog.luau` 및 빌드된 `StarfallCommand.rbxlx`에 모두 포함되어 있는지 자동 검증한다.
