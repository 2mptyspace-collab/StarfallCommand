# Starfall Command 2D 커스텀 에셋 요청 목록

이 문서는 `AGENTS.md` 원칙에 따라 소유자가 직접 제작하거나 Roblox에 업로드할 선택적 2D 이미지 에셋의 정확한 슬롯 목록을 정의한다.

- **현재 상태**: 모든 슬롯은 `src/ReplicatedStorage/Shared/AssetCatalog.luau`에 `nil`로 비워져 있으며, 외부 대체 이미지를 임의로 생성하거나 커밋하지 않았다.
- **자동 폴백(Fallback)**: 에셋 ID가 비어(`nil` 또는 `""`) 있으면 Roblox가 잘못된 에셋 로드 오류를 출력하지 않으며, `UITheme.luau`의 순수 Roblox 프레임·기하학 벡터·타이포그래피 SF 콘솔 폴백이 자동으로 렌더링된다.
- **적용 방법**: Roblox Creator Hub에 PNG 이미지를 업로드해 숫자형 Asset ID를 얻은 뒤, `src/ReplicatedStorage/Shared/AssetCatalog.luau`의 `AssetCatalog.Assets` 해당 키에 `"rbxassetid://<숫자ID>"` 형식으로 입력하고 `.\build-place.ps1`을 다시 실행하면 별도 UI 수정 없이 자동으로 `ImageLabel`이 표시된다.

## 공통 아트 디렉션(Terran Federation SF Command Console)

- **배경/금속 팔레트**: Deep Space Void (`#070B12`), Dark Console Slate (`#0E1522`), Brushed Terran Steel (`#182334`), Bevel Rim (`#2D4361`)
- **강조 팔레트**: Tactical Cyan (`#38BDF8`), Amber Gold (`#F59E0B`), Emerald Gas (`#10B981`), Alert Crimson (`#EF4444`)
- **스타일 지침**: 오리지널 클래식 SF RTS(우주군 사령부 금속 콘솔) 감성, 선명한 실루엣과 높은 대비, 아이콘/엠블럼류는 투명 배경 PNG 권장. 기존 상용 IP의 로고·아트워크를 복제하지 않는 오리지널 디자인으로 제작한다.

---

## 1. 배경 및 콘솔 텍스처 (`Backdrop`)

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `Backdrop.LobbyBackdrop` | 메인 로비 딥스페이스 사령부 배경 | `1920x1080` | 어두운 궤도 우주 지평선(`#070B12`~`#0E1522`), 은은한 시안 림라이트, 중앙 UI 가독성을 위해 낮은 대비 유지 |
| `Backdrop.WaitingRoomBackdrop` | 경기 전 대기실 전술 브리핑 배경 | `1920x1080` | 어두운 브러시드 스틸 사령부 격벽 + 미세 시안 전술 그리드 |
| `Backdrop.MatchConsoleTexture` | 하단 3분할 RTS 콘솔 금속 베젤 오버레이 | `1920x256` | 타일/배너형 건메탈 강철 텍스처, 리벳·베벨 디테일, 투명 배경 PNG |

## 2. 진영 엠블럼 및 로고 (`Emblems`)

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `Emblems.TerranFederationEmblem` | 상단 헤더·대기실·스탠바이 HUD Terran Federation 문장 | `512x512` | 각진 날개·방패·별 모티프의 오리지널 SF 문장(실버+시안 `#38BDF8`), 투명 PNG |
| `Emblems.StarfallWordmark` | `STARFALL COMMAND` 스타일 워드마크 배너 | `1024x256` | 금속 베벨 처리된 SF 타이틀 타이포그래피 + 은은한 시안 글로우, 투명 PNG |
| `Emblems.ArcaEmblem` | 대기실 잠금 진영(Arca Civilization) 아이콘 | `256x256` | 기하학 크리스탈 골드/블루 문장, 투명 PNG |
| `Emblems.NekraEmblem` | 대기실 잠금 진영(Nekra Legion) 아이콘 | `256x256` | 생체-기계풍 크림슨/바이올렛 문장, 투명 PNG |

## 3. 유닛 아이콘 (`UnitIcons`) — 커맨드 카드 & 다중 선택 타일

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `UnitIcons["terra-worker"]` | Worker(Engineer) 생산·선택 아이콘 | `128x128` | 다크 슬레이트 배경 위 고대비 아이소메트릭 작업용 메카 아이콘 |
| `UnitIcons["terra-assault-infantry"]` | Assault Infantry 생산·선택 아이콘 | `128x128` | 시안 바이저 강조 강화복 보병 실루엣 |
| `UnitIcons["terra-heavy-infantry"]` | Heavy Infantry 생산·선택 아이콘 | `128x128` | 양어깨 캐논 장착 중장갑 엑소슈트 실루엣 |
| `UnitIcons["terra-recon-vehicle"]` | Recon Vehicle 생산·선택 아이콘 | `128x128` | 고속 정찰 호버 버기 실루엣 + 레이더 안테나 |
| `UnitIcons["terra-tank"]` | Tank 생산·선택 아이콘 | `128x128` | 중장갑 공성 전차 포탑 실루엣 |
| `UnitIcons["terra-fighter-aircraft"]` | Fighter Aircraft 생산·선택 아이콘 | `128x128` | 후퇴익 전술 전투기 + 시안 애프터버너 |

## 4. 유닛 초상화 (`UnitPortraits`) — 중앙 HUD 통신창

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `UnitPortraits["terra-worker"]` | Worker 선택 시 중앙 HUD 초상화 | `256x256` | 산업용 바이저 헬멧 파일럿 통신 화면 스타일 |
| `UnitPortraits["terra-assault-infantry"]` | Assault Infantry 선택 시 초상화 | `256x256` | 시안 HUD 반사가 비치는 장갑 보병 통신 화면 |
| `UnitPortraits["terra-heavy-infantry"]` | Heavy Infantry 선택 시 초상화 | `256x256` | 중장갑 강화 바이저 엑소 병사 통신 화면 |
| `UnitPortraits["terra-recon-vehicle"]` | Recon Vehicle 선택 시 초상화 | `256x256` | 전술 고글 정찰 파일럿 조종석 통신 화면 |
| `UnitPortraits["terra-tank"]` | Tank 선택 시 초상화 | `256x256` | 전차 포탑 내부 장갑 지휘관 통신 화면 |
| `UnitPortraits["terra-fighter-aircraft"]` | Fighter Aircraft 선택 시 초상화 | `256x256` | 비행 헬멧·조준 HUD 전투기 파일럿 통신 화면 |

## 5. 건물 아이콘 및 초상화 (`BuildingIcons`, `BuildingPortraits`)

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `BuildingIcons["terra-command-center"]` | Command Center 건설·선택 아이콘 | `128x128` | 돔과 레이더가 있는 장갑 궤도 사령부 |
| `BuildingIcons["terra-barracks"]` | Barracks 건설·선택 아이콘 | `128x128` | 점등된 출입구와 강철 장갑의 병영 건물 |
| `BuildingIcons["terra-supply-depot"]` | (확장/선택) Supply Depot 아이콘 | `128x128` | 에너지 셀이 빛나는 소형 보급고 벙커 |
| `BuildingPortraits["terra-command-center"]` | Command Center 선택 시 초상화 | `256x256` | 궤도 작전 참모 또는 홀로그램 사령부 표시 |
| `BuildingPortraits["terra-barracks"]` | Barracks 선택 시 초상화 | `256x256` | 병영 작전실 블루프린트/지휘관 통신 화면 |
| `BuildingPortraits["terra-supply-depot"]` | (확장/선택) Supply Depot 초상화 | `256x256` | 전력/보급 그리드 진단 화면 |

## 6. 커맨드 카드 명령 아이콘 (`CommandIcons`)

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `CommandIcons.Move` | 3×3 카드 이동(`M`) | `96x96` | 선명한 시안/아이스 화이트 방향 화살표, 투명 PNG |
| `CommandIcons.Stop` | 3×3 카드 정지(`S`) | `96x96` | 팔각 정지 심볼(스틸/앰버), 투명 PNG |
| `CommandIcons.Defend` | 3×3 카드 방어/위치 사수(`D`) | `96x96` | 강철 전술 방패 심볼, 투명 PNG |
| `CommandIcons.Attack` | 3×3 카드 공격(`A`) | `96x96` | 크림슨/앰버 정밀 조준선, 투명 PNG |
| `CommandIcons.Patrol` | 3×3 카드 순찰(`P`) | `96x96` | 양방향 전술 순찰 화살표, 투명 PNG |
| `CommandIcons.Gather` | 3×3 카드 채집(`G`) | `96x96` | 광물 결정 + 채취 빔 심볼, 투명 PNG |
| `CommandIcons.Produce` | 3×3 카드 생산(`Q`) | `96x96` | 시안 공장 기어/생산 셰브론, 투명 PNG |
| `CommandIcons.Build` | 3×3 카드 건설(`E`/`B`) | `96x96` | 앰버 블루프린트/건설 렌치 심볼, 투명 PNG |
| `CommandIcons.Cancel` | 3×3 카드 취소(`C`) | `96x96` | 선명한 크림슨 X 취소 심볼, 투명 PNG |
| `CommandIcons.Ping` | 미니맵 핑(`Space`) | `96x96` | 동심원 시안 레이더 핑 링, 투명 PNG |
| `CommandIcons.Surrender` | 우상단 항복/메뉴 | `96x96` | 미니멀 항복 기치/중단 심볼, 투명 PNG |

## 7. 자원 아이콘 및 계급 배지 (`ResourceIcons`, `RankBadges`)

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `ResourceIcons.Minerals` | 상단 HUD·비용표 광물 아이콘 | `64x64` | 발광 시안 크리스탈 클러스터(`#38BDF8`), 투명 PNG |
| `ResourceIcons.Gas` | 상단 HUD·비용표 가스 아이콘 | `64x64` | 에메랄드 가압 가스 캐니스터(`#10B981`), 투명 PNG |
| `ResourceIcons.Supply` | 상단 HUD·비용표 보급 아이콘 | `64x64` | 테란 헬멧/보급 심볼(`#E2E8F0`), 투명 PNG |
| `RankBadges.Recruit` | 프로필/헤더 계급 배지 1단계 | `128x128` | 단일 브러시드 스틸 셰브론, 투명 PNG |
| `RankBadges.Commander` | 프로필/헤더 계급 배지 2단계 | `128x128` | 앰버 골드 이중 셰브론 + 시안 별, 투명 PNG |
| `RankBadges.Admiral` | 프로필/헤더 계급 배지 3단계 | `128x128` | 골드/시안 날개 함대 별 문장, 투명 PNG |

## 8. 맵 썸네일 미리보기 (`MapPreviews`, 선택 사항)

> 기본 상태에서도 `UITheme.renderMapPreview`가 `MapRegistry` 데이터를 읽어 지형·장애물·광물·가스·스폰 위치를 실시간 2D 전술 레이더로 자동 렌더링한다. 아래 슬롯은 배경에 커스텀 위성/일러스트 맵 이미지를 덧입히고 싶을 때만 사용한다.

| 카테고리.키 | 용도 | 권장 해상도 (px) | 스타일 메모 |
|---|---|---|---|
| `MapPreviews.LostCanyon` | Lost Canyon 배경 위성 썸네일 | `512x512` | 협곡 능선과 대칭 스폰 위치에 맞춘 탑다운 전술 렌더 |
| `MapPreviews.FastInfinite` | Fast Infinite 배경 위성 썸네일 | `512x512` | 개방형 평원·중앙 확장 구역 탑다운 전술 렌더 |
| `MapPreviews.Plains2v2` | Plains 2v2 배경 위성 썸네일 | `512x512` | 중앙 통행 불가 지형과 2:2 대칭 기지 탑다운 전술 렌더 |

---

## 적용 예시 (`src/ReplicatedStorage/Shared/AssetCatalog.luau`)

```luau
AssetCatalog.Assets = {
	Emblems = {
		TerranFederationEmblem = "rbxassetid://1234567890",
		-- 미제공 슬롯은 그대로 nil 유지
	},
}
```
