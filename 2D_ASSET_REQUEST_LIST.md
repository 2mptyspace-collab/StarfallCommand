# Starfall Command 2D 커스텀 에셋 요청 목록 (테라 연합 1차 진영 기준)

이 문서는 `AGENTS.md` 원칙에 따라 소유자가 직접 제작하거나 Roblox에 업로드할 2D 이미지 에셋의 정확한 슬롯 목록을 정의한다. 모든 키는 `src/ReplicatedStorage/Shared/AssetCatalog.luau`의 `AssetCatalog.Assets` 구조와 **1:1로 일치**한다.

- **현재 상태**: 모든 슬롯은 `src/ReplicatedStorage/Shared/AssetCatalog.luau`에 `nil`로 비워져 있으며, 외부 대체 이미지를 임의로 생성하거나 커밋하지 않았다.
- **자동 폴백(Fallback)**: 에셋 ID가 비어(`nil` 또는 `""`) 있으면 Roblox가 에셋 로드 오류를 출력하지 않으며, `UITheme.luau`의 순수 Roblox 기하학 와이어프레임·CRT 초상화·아이콘 폴백이 자동으로 렌더링된다.
- **적용 방법**: Roblox Creator Hub에 PNG 이미지를 업로드해 숫자형 Asset ID를 얻은 뒤, `src/ReplicatedStorage/Shared/AssetCatalog.luau`의 `AssetCatalog.Assets` 해당 키에 `"rbxassetid://<숫자ID>"` 형식으로 입력하고 `.\build-place.ps1`을 실행하면 PC 3분할 콘솔과 모바일 HUD에 즉시 반영된다.

## 공통 아트 디렉션 (Terra Federation SF Command Console)

- **배경/금속 팔레트**: Deep Void (`#050608`), Gunmetal Steel (`#1B1E24`), Weathered Bronze (`#3B352E` / `#554A3E`), Alert Crimson (`#8F1D1D` / `#D93838`)
- **강조 팔레트**: Tactical Cyan (`#38BDF8`), Amber Gold (`#FACC15`), Emerald Wireframe (`#22C55E` / `#4ADE80`)
- **스타일 지침**: 클래식 우주 SF RTS 감성의 선명한 실루엣과 높은 대비. **배경 이미지(`LobbyBackdrop`)를 제외한 모든 아이콘·엠블럼·프레임·와이어프레임은 투명 배경 PNG(RGBA)**로 제작한다.
- **와이어프레임 제작 팁**: `Wireframe` 슬롯은 **순수 흰색(`#FFFFFF`) 선화 + 투명 배경 PNG**로 업로드하면 클라이언트 코드가 체력 비율에 따라 클래식 StarCraft 스타일의 초록(`>65%`) → 노랑(`31~65%`) → 빨강(`≤30%`) `ImageColor3` 틴트를 자동 적용한다.

---

## 1. UI 및 HUD 프레임 (`AssetCatalog.Assets.UI` — 6종)

| `AssetCatalog` 경로 | 용도 | 권장 해상도 (px) | 배경/스타일 메모 |
|---|---|---|---|
| `UI.LobbyBackdrop` | Battle.net 메인 로비 딥스페이스 사령부 배경 | `1920x1080` | 불투명 PNG/JPG, 어두운 궤도 우주·사령부 격벽(`#070B12`~`#11141A`), 중앙 UI 가독성을 위해 낮은 대비 유지 |
| `UI.BattleNetFrame` | 배틀넷 아머 프레임 및 인게임 하단 3분할 테란 금속 콘솔 오버레이 | `1920x256` | **투명 배경 PNG**, 브러시드 다크 건메탈 강철·브론즈 리벳·베벨 장갑 테두리 (중앙 콘솔 영역 투명) |
| `UI.TerranEmblem` | 테라 연합(1차 진영) 공식 문장 (헤더·대기실·스탠바이 HUD, 레거시 별칭 `Emblems.TerranFederationEmblem`) | `512x512` | **투명 배경 PNG**, 각진 날개·방패·별 모티프의 오리지널 SF 군사 문장(실버+시안/앰버) |
| `UI.MineralsIcon` | 상단 HUD 및 커맨드 카드 비용표 미네랄 아이콘 | `64x64` | **투명 배경 PNG**, 발광 시안 광물 결정 클러스터(`#38BDF8`) |
| `UI.GasIcon` | 상단 HUD 및 커맨드 카드 비용표 가스 아이콘 | `64x64` | **투명 배경 PNG**, 에메랄드 가압 가스 캐니스터(`#10B981`) |
| `UI.SupplyIcon` | 상단 HUD 및 커맨드 카드 비용표 보급 아이콘 | `64x64` | **투명 배경 PNG**, 테라 병사 헬멧·보급 심볼(`#E2E8F0`/`#FACC15`) |

---

## 2. 테라 연합 유닛 (`AssetCatalog.Assets.TerraUnits` — 6종 × 3슬롯 = 18개)

> 각 유닛은 `Portrait`(중앙 HUD 통신 초상화), `Icon`(커맨드 카드·모바일 메달리온 생산 버튼), `Wireframe`(중앙 HUD 단일/다중 선택 체력 와이어프레임) 3종 슬롯을 가진다.

| 유닛 (한글/영문) | `AssetCatalog` 경로 | 용도 | 권장 해상도 (px) | 배경/스타일 메모 |
|---|---|---|---|---|
| **테라 일꾼 (SCV)** | `TerraUnits.Worker.Portrait` | 중앙 HUD 통신 초상화 | `256x256` | 산업용 바이저 헬멧 파일럿 통신 화면 (투명 또는 어두운 CRT 배경 PNG) |
| **테라 일꾼 (SCV)** | `TerraUnits.Worker.Icon` | 생산 카드·모바일 아이콘 | `128x128` | **투명 배경 PNG**, 고대비 아이소메트릭 테라 작업용 메카 실루엣 |
| **테라 일꾼 (SCV)** | `TerraUnits.Worker.Wireframe` | 선택/다중선택 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **테라 해병 (마린)** | `TerraUnits.Marine.Portrait` | 중앙 HUD 통신 초상화 | `256x256` | 강화 전투복 바이저 해병 통신 화면 (PNG) |
| **테라 해병 (마린)** | `TerraUnits.Marine.Icon` | 생산 카드·모바일 아이콘 | `128x128` | **투명 배경 PNG**, 시안 바이저 강화복 보병 실루엣 |
| **테라 해병 (마린)** | `TerraUnits.Marine.Wireframe` | 선택/다중선택 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **시즈 탱크** | `TerraUnits.SiegeTank.Portrait` | 중앙 HUD 통신 초상화 | `256x256` | 전차 포탑 내부 장갑 지휘관 통신 화면 (PNG) |
| **시즈 탱크** | `TerraUnits.SiegeTank.Icon` | 생산 카드·모바일 아이콘 | `128x128` | **투명 배경 PNG**, 중장갑 공성 전차 포탑 실루엣 |
| **시즈 탱크** | `TerraUnits.SiegeTank.Wireframe` | 선택/다중선택 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **드랍십** | `TerraUnits.Dropship.Portrait` | 중앙 HUD 통신 초상화 | `256x256` | 전술 수송선 조종사 통신 화면 (PNG) |
| **드랍십** | `TerraUnits.Dropship.Icon` | 생산 카드·모바일 아이콘 | `128x128` | **투명 배경 PNG**, 이중 추력기 테라 전술 수송선 실루엣 |
| **드랍십** | `TerraUnits.Dropship.Wireframe` | 선택/다중선택 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **발키리** | `TerraUnits.Valkyrie.Portrait` | 중앙 HUD 통신 초상화 | `256x256` | 비행 헬멧·조준 HUD 전투기 파일럿 통신 화면 (PNG) |
| **발키리** | `TerraUnits.Valkyrie.Icon` | 생산 카드·모바일 아이콘 | `128x128` | **투명 배경 PNG**, 후퇴익 전술 전투기 + 시안 애프터버너 실루엣 |
| **발키리** | `TerraUnits.Valkyrie.Wireframe` | 선택/다중선택 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **배틀크루저** | `TerraUnits.Battlecruiser.Portrait` | 중앙 HUD 통신 초상화 | `256x256` | 함교 제독 지휘관 통신 화면 (PNG) |
| **배틀크루저** | `TerraUnits.Battlecruiser.Icon` | 생산 카드·모바일 아이콘 | `128x128` | **투명 배경 PNG**, 망치형 함수의 테라 초대형 우주 전함 실루엣 |
| **배틀크루저** | `TerraUnits.Battlecruiser.Wireframe` | 선택/다중선택 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |

---

## 3. 테라 연합 건물 (`AssetCatalog.Assets.TerraBuildings` — 3종 × 2슬롯 = 6개)

| 건물 (한글/영문) | `AssetCatalog` 경로 | 용도 | 권장 해상도 (px) | 배경/스타일 메모 |
|---|---|---|---|---|
| **커맨드 센터** | `TerraBuildings.CommandCenter.Icon` | 건설 그리드·선택·모바일 기지 아이콘 | `128x128` | **투명 배경 PNG**, 궤도 사령부 돔과 레이더가 있는 장갑 본진 |
| **커맨드 센터** | `TerraBuildings.CommandCenter.Wireframe` | 중앙 HUD 건물 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **서플라이 디포** | `TerraBuildings.SupplyDepot.Icon` | 건설 그리드·선택 아이콘 | `128x128` | **투명 배경 PNG**, 발광 에너지 셀이 탑재된 보급고 벙커 |
| **서플라이 디포** | `TerraBuildings.SupplyDepot.Wireframe` | 중앙 HUD 건물 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |
| **배럭** | `TerraBuildings.Barracks.Icon` | 건설 그리드·선택 아이콘 | `128x128` | **투명 배경 PNG**, 점등된 출입구와 강철 장갑의 보병 병영 |
| **배럭** | `TerraBuildings.Barracks.Wireframe` | 중앙 HUD 건물 와이어프레임 | `128x128` | **투명 배경 PNG**, 순수 흰색(`#FFFFFF`) 선화 (체력 틴트 자동 적용) |

---

## 4. 3×3 커맨드 카드 핵심 명령 아이콘 (`AssetCatalog.Assets.CommandIcons` — 8종 + 취소/집결)

| `AssetCatalog` 경로 | 단축키 | 용도 | 권장 해상도 (px) | 배경/스타일 메모 |
|---|---|---|---|---|
| `CommandIcons.Move` | `M` | 이동 명령 | `96x96` | **투명 배경 PNG**, 선명한 시안/녹색 방향 화살표 |
| `CommandIcons.Stop` | `S` | 정지 명령 | `96x96` | **투명 배경 PNG**, 팔각 정지 심볼(스틸/앰버) |
| `CommandIcons.Hold` | `H` / `D` | 위치 사수·방어 명령 | `96x96` | **투명 배경 PNG**, 강철 전술 방패 심볼 |
| `CommandIcons.Attack` | `A` | 공격 / 공격 이동 명령 | `96x96` | **투명 배경 PNG**, 크림슨/앰버 정밀 조준선 |
| `CommandIcons.Gather` | `G` | 미네랄 채집 명령 | `96x96` | **투명 배경 PNG**, 광물 결정 + 채취 빔 심볼 |
| `CommandIcons.Build` | `B` / `E` | 건물 건설·배치 명령 | `96x96` | **투명 배경 PNG**, 앰버 블루프린트·건설 렌치 심볼 |
| `CommandIcons.Train` | `Q` / `T` | 유닛 생산 명령 | `96x96` | **투명 배경 PNG**, 시안 병력 양성·기어 심볼 |
| `CommandIcons.Rally` | `P` | 순찰 / 집결지 지정 | `96x96` | **투명 배경 PNG**, 전술 깃발·집결 웨이포인트 심볼 |
| `CommandIcons.Cancel` | `C` | 생산 취소 (선택/보조) | `96x96` | **투명 배경 PNG**, 선명한 크림슨 X 취소 심볼 |

---

## 적용 예시 (`src/ReplicatedStorage/Shared/AssetCatalog.luau`)

```luau
AssetCatalog.Assets = {
	UI = {
		LobbyBackdrop = "rbxassetid://1234567890",
		TerranEmblem = "rbxassetid://1234567891",
		-- 아직 업로드하지 않은 슬롯은 그대로 nil 유지
	},
	TerraUnits = {
		Marine = {
			Portrait = "rbxassetid://1234567892",
			Icon = "rbxassetid://1234567893",
			Wireframe = "rbxassetid://1234567894",
		},
	},
	TerraBuildings = {
		CommandCenter = {
			Icon = "rbxassetid://1234567895",
			Wireframe = "rbxassetid://1234567896",
		},
	},
	CommandIcons = {
		Move = "rbxassetid://1234567897",
	},
}
```
