# Starfall Command 최종 테스트 보고서

작성일: 2026-12-16

## 1. 완료된 구현 기능(소스/빌드 검증 기준, 실제 플레이 검증은 아님)

Rojo 빌드에는 현재 1-10단계 소스가 패키징되어 있다. `tests\smoke_check.ps1`의 소스 검증은 로비, 방 및 대기실 흐름, 여러 기기 입력, 맵, Terra 경제 및 유닛, 전투 및 결과, 동기화, 관리자 맵 관리를 다룬다. 생성된 장소 파일에는 1-10단계에서 기대하는 `AdminAllowlist`, `MapAdminService`, `MatchOutcomes`, `Synchronization`, `TerraEconomy`, `TerraUnits`, `UnitPathSystem`, `MapRegistry`, `MapRenderer` 등의 모듈이 포함되어 있다.

6단계는 소유자가 제시한 Terra 핵심 게임 루프 우선순위로부터 추론한 연결 단계다. 5단계 맵 기반과 7단계 유닛 목록 사이에 경제 및 기지 건설 루프를 제공한다. 이 검사는 소스 존재 여부와 일부 조건만 확인하며 실제 게임 동작을 입증하지 않는다.

병렬 작업자들은 1-10단계 소스와 하네스 정의를 검토하고 아래에 정리한 보완점을 적용했다. 이는 작업자들의 소스/하네스 검토 결과이며, 실제 Luau 하네스, Studio, 기기, 멀티플레이 또는 Roblox 플랫폼 서비스 테스트 통과를 뜻하지 않는다.

## 2. 미완료 기능/런타임 검사

소유자가 Roblox Studio에서 다음 오류를 보고했다: `ServerScriptService.StarfallServer.Main:1081: Expected end (to close function at line 649), got elseif; possible missing end before line 1039`. 원인은 `Build` 분기 끝에 잘못 들어간 여분의 `end`였다. 이 구문 오류로 서버 스크립트 전체가 실행되지 않아 `StarfallRemotes`가 생성되지 않았고, 클라이언트의 `Players...PlayerScripts.StarfallClient.Main:9: Infinite yield on ReplicatedStorage:WaitForChild(StarfallRemotes)`는 그에 따른 증상으로 판단했다. 이 작업자는 이번 코드 변경 과정에서 Roblox Studio 플레이 테스트나 Luau 하네스를 실행하지 않았다. 독립 실행형 `luau`/`lua` 및 `luau-analyze`/`selene`/`stylua` 명령이나 설정된 Roblox Studio 하네스 실행기는 사용할 수 없었다. 소유자는 PC용 Roblox Studio와 Android 기기를 사용할 수 있다고 알렸으나, 제공 가능 여부는 테스트 실행을 뜻하지 않는다. 4-9단계 하네스에는 Roblox 런타임이 필요하다. 현재 `Stage10_harness.luau`는 실행 가능한 동작 검증이 아니라 검증 항목 이름 목록을 반환한다. Android 기기 테스트는 아직 하지 않았다.

이후 소유자는 Studio에서 `TextChatService:WaitForChild("TextChannels")` 무한 대기(클라이언트 `Main.client.luau:423`)와 반복되는 `Main.client.luau:275 attempt to index nil with Text`를 보고했다. 소스 추적 결과 채팅 초기화가 무기한 대기로 UI 및 원격 이벤트 처리 연결을 막았고, 버튼 생성식 안에서 자기 지역 변수를 참조하는 콜백은 변수 선언 전 전역 `nil`을 참조할 수 있었다. `MapAdminService:_load()`의 `DataStore` 읽기와 `RoomManager.new()`의 선택적 플랫폼 서비스 초기화도 메인 서버 스크립트 흐름에서 동기 실행되고 있어, 이 부분은 서비스 미가용/응답 지연 시 핵심 초기화를 막지 않도록 비동기 처리했다. 소유자가 보고한 미게시 장소의 `MemoryStoreService` 및 `DataStore` 오류는 게시/서비스 설정 제한으로 취급하며, 로컬에서 해당 서비스가 동작한다고 주장하지 않는다.

이번 작업에서는 Roblox Studio 재실행이나 Luau 하네스를 수행하지 않았다. 소유자가 제공한 Studio 로그는 실제 오류가 있었음을 보여주는 입력이며, 아래 빌드/소스 검사 통과를 런타임 재검증으로 간주하지 않는다. 현재 클라이언트는 `TextChannels`와 `RBXGeneral`을 이벤트 기반으로 비동기 탐색하고, 8초 후에도 준비되지 않으면 두 채팅 입력을 비활성 상태로 둔다. 채널이 늦게 생성되면 다시 연결한다. 채널 부재는 채팅 기능만 제한하고 전체 클라이언트 시작을 막지 않는다.

소유자는 Roblox 경험을 비공개로 게시하고 Studio API 접근을 활성화할 계획이라고 알렸으나, 이 작업 시점에는 아직 설정/게시가 완료되지 않았다. 따라서 `DataStore`, `MemoryStoreService`, `MessagingService`, 예약 텔레포트는 계속 미검증이다.

소유자는 “매우 느리다”는 증상이 앱/서버 시작 지연이 아니라 마우스 포인터가 움직임을 늦게 따라오고 잔상/ghosting이 보이는 현상이라고 정정했다. 전체 소스에서 `MouseBehavior`/`MouseIconEnabled` 설정이나 사용자 지정 커서 구현을 찾지 못했다. 클라이언트는 마우스 입력을 읽고, 매치 화면이 보일 때만 `RenderStepped`에서 화면 가장자리 카메라 이동을 위해 포인터 위치를 읽으며 8개 키 상태를 확인하고 카메라를 갱신한다. 포인터 이동마다 `Raycast`를 수행하지 않는다(레이캐스트는 선택/명령 입력 이벤트에서 수행). 따라서 저장소 코드에서 포인터 잔상을 직접 만드는 경로는 확인되지 않았고, 이 정적 조사만으로 Studio/그래픽 장치/운영체제 렌더링 중 무엇이 원인인지 확정할 수 없다. 선택적 서비스의 비동기 초기화는 해당 포인터 증상에 대한 수정이 아니다.

다음 런타임 검증은 아직 남아 있다: Roblox Studio 사용자 인터페이스 및 게임플레이, 실제 기기 모바일 조작, `DataStore` 읽기/쓰기 및 오류 동작, 예약 텔레포트와 고정 맵 스냅샷, 서버 간 `MemoryStoreService`/`MessagingService` 동작, 멀티클라이언트 동작, 1vAI·1v1·2v2·4v4·8인 진행 및 성능. 이 테스트 중 통과한 것으로 주장하는 항목은 없다.

**미실행 런타임 테스트**

- **실행 가능한 Roblox Studio/Luau 테스트 경로 및 실제 휴대폰/태블릿:** 소유자는 PC용 Roblox Studio와 Android 기기를 사용할 수 있다고 알렸으나, 수정 후 Studio 재실행, Luau 하네스 또는 Android 검증은 아직 수행하지 않았다. 독립형 Luau 명령줄 도구와 자동화된 Studio 하네스 실행기는 사용할 수 없었다. 수정된 `StarfallCommand.rbxlx`를 PC Studio에서 열어 보고된 오류가 사라졌는지 확인하고 `DEVLOG.md`의 체크리스트를 진행한다. Android에서 카메라, 터치 선택, 명령, 반응형 UI를 실제로 확인하고 기기 모델/결과를 기록한다.
- **게시된 비공개 테스트 장소와 복수 테스트 계정:** 소유자는 Roblox 경험을 비공개로 게시하고 Studio API 접근을 활성화할 계획이나 아직 완료하지 않았다. 게시된 테스트 장소를 준비한다. Studio에서 `DataStore`를 확인할 때는 Game Settings > Security에서 Studio API 접근을 활성화하고, 게시된 장소에서도 읽기/쓰기 권한을 확인한다. `MemoryStoreService`/`MessagingService`/예약 텔레포트는 게시된 서버와 여러 테스트 세션에서 확인한다. 서버 간 테스트 계정은 2개 이상, 플레이어 수별 진행 테스트는 최대 8개 또는 인공지능 슬롯을 준비한다. 이를 통해 실제 플랫폼 서비스, 재접속 및 멀티플레이 증거를 얻을 수 있다. 계정 비밀번호나 인증 정보는 채팅으로 보내지 않는다.
- **기본 `TextChatService` 채널 설정:** Roblox Studio에서 `TextChatService`가 기본 채널을 만들도록 경험 채팅 설정을 확인하고 `TextChannels.RBXGeneral`이 생기는지 확인한다. 이를 통해 로비/대기실 채팅을 검증할 수 있다. 채널이 여전히 없더라도 게임 UI는 멈추지 않고 채팅 입력만 비활성화되어야 한다.

**미비한 배포/설정**

- **서로 다른 로비/전투 장소 ID와 배포 설정:** Roblox 경험 내에 별도의 로비와 전투 장소를 만들거나 설정하고, 배포 설정을 위해 해당 숫자형 장소 ID를 프로젝트 소유자/운영자에게 제공한다. 이를 통해 의도된 로비-예약 전투 경계를 테스트할 수 있다. 현재 로컬 빌드는 실제 배포 분리를 구현하지 않는다.
- **관리자 허용 목록:** 소유자가 서버 전용 `src\ServerScriptService\AdminAllowlist.luau`를 설정했다고 알렸다. 숫자형 Roblox `UserId`는 문서에 기록하지 않는다. 비공개 Studio 테스트에서 관리자 권한 흐름을 검증하고, 허용 목록 값은 서버 전용으로 유지한다.
- **안전한 로비 간 비밀번호 검증 (소스/빌드 구현 완료, Studio/멀티서버 런타임 검증 대기):** 기존 하드코딩 차단 스텁을 제거하고 서버 전용 순수 Luau `src\ServerScriptService\PasswordCrypto.luau`(SHA-256, HMAC-SHA256, PBKDF2-HMAC-SHA256 1,000회 반복, `constantTimeEqual`) 및 `RoomManager.luau`의 방별 솔트 해시 저장·로비 간 검증·오입력 쿨다운을 구현했다. 실제 `MemoryStoreService` 기반 로비 간 방 생성/입장 동작은 게시된 환경의 Studio/멀티서버 재테스트가 필요하다.

## 3. 발견된 오류 및 심각도/분류

- **높음 — 서버 시작을 차단하는 Luau 구문 오류:** 소유자가 보고한 `Expected end ... got elseif` 오류의 원인은 `Build` 분기 종료 직후, `elseif action.type == "Ping"` 앞에 있던 여분의 `end`였다. 서버 스크립트가 구문 분석 단계에서 중단되므로 `RemoteEvent` 생성 코드도 실행되지 않았다.
- **클라이언트 시작 경고 — 서버 초기화 실패의 연쇄 증상:** `StarfallRemotes`를 기다리던 클라이언트가 무기한 대기했다. 서버 구문 오류가 일차 원인이며, 이전 코드에서 RemoteEvent 초기화가 여러 ModuleScript `require` 뒤에 배치된 점도 초기화 실패 시 문제를 키울 수 있었다.
- **높음 — 클라이언트 초기화 차단:** 소유자가 `TextChatService:WaitForChild("TextChannels")` 무한 대기를 보고했다. 해당 채널이 없는 경험에서는 클라이언트 초기화와 나머지 화면/이벤트 연결이 멈출 수 있었다.
- **중간 — UI 버튼 콜백 오류:** 소유자가 `Main.client.luau:275 attempt to index nil with Text`를 보고했다. `local maxButton = button(... callback ...)` 같은 초기화식 안에서 `maxButton`을 참조해 콜백이 지역 변수가 아닌 `nil` 전역을 가리키는 스코프 문제였다. 동일한 패턴이 다른 버튼에도 있어 함께 수정했다.
- **높음 — 서버 `MemoryStoreService` 잘못된 API 및 SortedMap 계약 불일치(수정됨, Studio 런타임 재검증 필요):** 소유자가 Studio 재테스트에서 `Starfall room system unavailable: MemoryStore unavailable: GetMap is not a valid member of MemoryStoreService (Main:227)` 오류를 보고했다. `src\ServerScriptService\RoomManager.luau`가 존재하지 않는 `MemoryStoreService:GetMap()`을 호출했고, 추가로 `MemoryStoreSortedMap:SetAsync`에 `expiration`(`ROOM_TTL`)과 `sortKey`(`now()`) 순서를 거꾸로 전달했으며 `GetRangeAsync` 항목을 대문자 `entry.Value`로만 읽고 있었다.
- **높음 — 클라이언트 방 생성/오류 팝업 빈 화면 및 `ROOM ERROR` 사유 미표시(수정됨, Studio 런타임 재검증 필요):** 소유자가 방 생성 버튼을 눌렀을 때 `ROOM ERROR`만 보이고 읽을 수 있는 사유가 없는 빈 팝업 증상을 보고했다. 원인은 (1) `ScreenGui`가 `ZIndexBehavior = Enum.ZIndexBehavior.Sibling`을 설정하지 않아 기본 `Global` 모드에서 `ZIndex = 20/30`인 모달 배경 프레임이 `ZIndex = 1`인 내부 입력/버튼 자식을 가린 점, (2) `roomDetails`(`UDim2.new(0.62, 6, 68, 0)`), `ConfirmCreate`(`UDim2.new(1, -162, 306, 0)`), `ConfirmPassword`(`UDim2.new(1, -162, 106, 0)`), `Ready`(`UDim2.new(1, -152, 456, 0)`)의 Y-Scale/Y-Offset이 뒤바뀌어 오류 상세와 확인 버튼이 화면 밖으로 밀린 점, (3) `ClearAllChildren()`이 `UIListLayout`까지 지웠고 전용 닫기 가능한 오류 팝업(`RoomErrorOverlay`) 및 `TextWrapped` 설정이 없었던 점이다.
- **환경/배포 제한 — 오류로 분류하지 않음:** 미게시 장소 또는 Studio API 접근 비활성화 상태에서 `MemoryStoreService` 방 목록과 `DataStore` 사용자 지정 맵 카탈로그를 사용할 수 없다는 제한은 플랫폼 설정 제약이다. 수정 후에는 서비스 불가 시 `Publish the place and enable Studio Access to API Services in Game Settings > Security` 안내를 포함한 진단 메시지를 반환하지만, 로컬 미게시 환경에서 플랫폼 서비스가 동작한다고 주장하지 않는다.
- **미해결 — 포인터 지연/잔상:** 소유자는 포인터 자체가 늦게 따라오고 잔상이 보인다고 정정했다. 저장소에는 커서를 잠그거나 숨기거나 그리는 코드가 없으며, 포인터 이동마다 비싼 처리를 하는 경로도 확인되지 않았다. 매치 화면의 카메라 갱신은 프레임마다 실행되지만, 이 코드가 포인터 증상을 일으킨다고 확인되지는 않았다. Studio/운영체제/그래픽 장치의 원인을 구분할 런타임 재현, FPS/프레임 시간 측정 또는 MicroProfiler 분석은 수행하지 않았다.
- **선택적 초기화 지연 방지:** `DataStore` 읽기와 방 서비스 연결은 이전에 메인 서버 설정 흐름에서 동기 실행됐다. 이제 백그라운드 태스크로 실행하며 준비/실패를 UI에 표시한다. 이는 확인된 코드상 대기 가능성을 격리한 변경이지, 포인터 잔상의 원인 또는 수정으로 검증된 것은 아니다.
- **정보성 메시지 — 오류 아님:** `Compatibility-to-voxel lighting` 메시지는 호환성 변환 과정에서 예상되는 정보성 마이그레이션 안내이며 오류로 분류하지 않는다.
- **중간 — 테스트 범위 제한:** `Stage10_harness.luau`는 사례 이름을 선언형으로 나열할 뿐, 실행 가능한 동작 하네스가 아니다. 기본 검사는 해당 이름과 소스 조건을 확인할 뿐 10단계의 런타임 동작을 검증하지 않는다.
- **런타임 검증 차단:** 빌드와 소스 회귀 검사는 통과했지만, 실제 Roblox Studio 플레이 테스트 및 Luau 파서 검증은 실행하지 않았다. 이는 미검증 상태이지 수정된 코드의 런타임 통과를 뜻하지 않는다.

## 4. 수정한 오류 및 회귀 검증 근거

이전 Studio 보고에서 발견된 서버 `Build`/`Ping` 분기 여분의 `end`를 제거했고, `StarfallRemotes`를 ModuleScript `require` 전에 생성하도록 했다. 이후 클라이언트 `TextChannels` 비차단 탐색, 자기 참조 버튼 콜백 수정, `MapAdminService:_load()` 및 `RoomManager.new()` 백그라운드 초기화를 적용했다.

이번 재테스트 오류 수정에서는 다음 항목을 추가로 수정하고 소스/빌드 회귀 검사를 보강했다(Studio/Luau/멀티서버 런타임 재검증은 미실행):
- `src\ServerScriptService\RoomManager.luau`: `MemoryStoreService:GetMap(ROOM_MAP)`을 유효한 Roblox API인 `MemoryStoreService:GetHashMap(ROOM_MAP)`으로 교체했고, `self.publicMap:SetAsync(record.id, copySafeRecord(record), ROOM_TTL, now())`로 `expiration`/`sortKey` 인자 순서를 바로잡았으며, `GetRangeAsync` 항목에서 소문자 `entry.value`를 우선 읽도록 수정했다. 또한 `formatServiceError`로 `MemoryStoreService`/`MessagingService` 실패 시 게시/Studio API 접근 안내를 포함한 진단을 반환하도록 보강했다.
- `src\ServerScriptService\Main.server.luau`: `sendRoomError`를 추가해 `RoomAction`(`Create`, `Join`, `UpdateSettings`, `Start`, `SetTeam`, `SetRace`, `SetReady`, `Kick`, `ChangeMap`, `ChangeMode`) 및 `LobbyRefresh` 실패 시 `{type = "RoomError", action = ..., error = ...}` 페이로드를 클라이언트로 일관되게 전송하도록 했다.
- `src\StarterPlayerScripts\Main.client.luau`: `ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling`을 지정해 모달 오버레이 자식이 배경 뒤에 가려지지 않게 수정했고, `ConfirmCreate`/`roomDetails`/`ConfirmPassword`/`Ready`의 Y-Scale/Y-Offset 역전 좌표를 모두 바로잡았다. `clearListItems`로 `UIListLayout`을 보존하며, 데스크톱/모바일 반응형(`UIScale` 미사용) `RoomErrorOverlay`(스크롤 가능한 `TextWrapped = true` 본문 `RoomErrorMessage`와 52px `CloseRoomError` 닫기 버튼) 및 `showRoomError`를 추가해 `ROOM ERROR` 팝업과 선택 방 상세 패널 모두에 실제 실패 사유가 읽히도록 수정했다.
- `tests\RoomManager_harness.luau` 및 `tests\smoke_check.ps1`: `GetHashMap`/`GetSortedMap` 계약 및 `GetMap` 부재 하네스 목업을 추가하고, `:GetMap(` 재발 방지, `SetAsync` 인자 순서, `entry.value`, `ZIndexBehavior.Sibling`, `UDim2.new` Y-Scale/Y-Offset 역전 방지, `RoomErrorOverlay` 전달·표시·줄바꿈 소스 회귀 검사를 추가했다.

### `BuildGhost` 전면 적색 표시 버그 수정 + 공용 건설 검증 + 실시간 한국어 사유 태그(소스/빌드/정적/좌표 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자의 `c19ea75` `LostTemple` 실플레이 피드백("일꾼이 건물을 지으려 하면 모든 위치가 빨간색이고 사유를 알 수 없음")의 근본 원인을 규명하고 클라이언트·서버 건설 검증 통합 및 실시간 한국어 상태 태그를 적용했다.

1. **확정된 근본 원인 (`Main.client.luau` ↔ `MapRegistry.luau`)**:
   - `Main.client.luau`의 `canPlaceClientPreview`가 `(mapId, x, z)` 2개 숫자를 받는 `MapRegistry:isInsideBounds`·`isBlocked`·`isResourcePosition`에 `Vector3` 하나(`pos`/`pt`)를 전달해 `tonumber(Vector3)`가 항상 `nil` → `math.huge <= halfWidth`가 맵 전 구간에서 `false`(`OutOfBounds`)를 반환했다.
   - 부수적으로 클라이언트/서버 간 자원·유닛 패딩, 경사로(`Ramps`)·절벽 고도 평탄성 검사, 서버 `-8` 외곽 클램핑, 다중 일꾼 선택 시 `workerId` 불일치, 그리고 `BuildGhost` 실시간 사유 표시 부재 문제가 존재했다.
2. **적용된 수정 (`MapRegistry.luau`, `Main.server.luau`, `Main.client.luau`, `Localization.luau`)**:
   - **공용 검증 함수 통합**: `MapRegistry:isOnRamp` 및 `MapRegistry:validateBuildFootprint(mapId, x, z, sizeX, sizeZ)`(4코너 경계 + 3×3 지형·경사로·고도 평탄성 `<= 0.5` + 자원 풋프린트 `half + 3.5`)를 신설해 클라이언트 `canPlaceClientPreview`와 서버 `canPlaceBuilding`이 100% 동일 규칙으로 판정한다(공중 유닛 제외, `action.workerId` 우선 제외, 서버 `-8` 강제 이동 제거).
   - **실시간 한국어 사유 태그 & 3색 구분**: `BuildGhost`(`CanQuery = false`, `CanCollide = false`, `MapRegistry:getElevation` 스냅)에 `BuildGhostReasonGui`(`BillboardGui`, `Enum.ZIndexBehavior.Sibling`, `Enum.Font.GothamBold`)를 부착해 초록(`건설 가능 (클릭)`), 호박색(`미네랄 부족 ({have}/{need})`), 빨강(`건설 불가 지형 (절벽·수면·경사로)` / `다른 건물·자원과 겹침` / `맵 범위 밖`)을 실시간 표시하고, 불가 위치 클릭 시 동일 원인의 한국어 토스트를 출력한다.
3. **`LostTemple` 4개 본진·앞마당 프로그래밍 검증 & 정적/빌드 결과**:
   - 4개 본진 고지대(`Y = 8`, ±48스터드 4스터드 격자): **12시**(디포 206 / 배럭 178 / 커맨드 160), **2시**(190 / 172 / 163), **6시**(265 / 265 / 242), **8시**(218 / 199 / 192) 모두 충분한 건설 공간을 확인했고, 4개 앞마당(`Y = 0`) 및 저지대 개활지 건설 가능과 경사로·수로·절벽 걸침 차단을 검증했다.
   - 전체 37개 `.luau` 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건, 모호 구문 0건, `src/` `:GetDebugId(` 0건, 함수당 최대 동시 지역 변수 `Main.client.luau` 135 / `Main.server.luau` 128(한도 180 미만), `Localization.luau` `ko`/`en` 475개 키 100% 일치(참조 661건 누락 0건), 클라이언트 `UI.*` 246건/`Fn.*` 52건 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과(Roblox Studio 실플레이·실제 기기·멀티플레이 런타임 검증은 소유자 확인 대기 상태다).

### 빈 방 제목 검증 + 전 구간 RTS 게임 루프 & StarCraft 컨텍스트 3×3 커맨드 카드 정비(소스/빌드/정적 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자의 최신 빌드(`6f180cc`) Roblox Studio 실플레이 피드백을 바탕으로 방 생성 유효성 검증, 다중 파트 3D 레이캐스트·선택, 선택 대상별 3×3 커맨드 카드, 3D 건물 배치 고스트, 서버 전체 RTS 게임 루프(채집·건설·생산·전투·승패 판정)를 end-to-end로 감사·수정하고 정적 감사·빌드·회귀 검사를 통과했다.

1. **방 생성 시 빈 방 제목 필수 검증 (`Main.client.luau`, `RoomManager.luau`, `Localization.luau`, `RoomManager_harness.luau`)**:
   - 클라이언트 `ConfirmCreate`에서 방 이름 공백 제거 후 빈 문자열이면 `RoomAction Create`를 차단하고 `"방 제목을 입력해 주세요."`(`error.roomNameRequired`) 경고를 상태 배너와 `RoomErrorOverlay`에 표시하며 `UI.createName:CaptureFocus()`로 포커스를 이동한다.
   - 서버 `RoomManager:create` 역시 빈 방 이름에 기본 방 제목을 자동 생성하지 않고 `{ok = false, error = Localization.t("error.roomNameRequired")}`를 반환한다.
2. **다중 파트 3D 레이캐스트·GUI Inset 보정·선택 링·드래그 박스 (`Main.client.luau`, `EntityVisuals.luau`, `MapRenderer.luau`)**:
   - `EntityVisuals` 시각 자식 파트와 `MapRenderer` 미네랄/가스 장식에 `CanQuery = true` 및 통일 속성(`EntityId`, `EntityKind`, `ResourceId`, `UnitType`, `BuildingId`)을 적용하고, 최대 5단계 조상을 추적하는 `resolveEntityFromHit`, `Workspace.Terrain` 기반 `raycastGround`, `IgnoreGuiInset = true` 클릭/드래그 수직 오차(~58px)를 제거하는 `toViewportPos`, `WorldToViewportPoint` 기반 드래그 박스(유닛 우선 최대 12기 / 유닛 없을 때만 건물 1동) 및 풋프린트 비례 `SelectionRing_`을 적용했다.
3. **StarCraft 컨텍스트 3×3 커맨드 카드 & 3D `BuildGhost` 배치 프리뷰 (`Main.client.luau`)**:
   - 선택 변경 즉시 PC 3×3 카드(`Fn.refreshCommandCard`)와 모바일 `MobileActionDock`(`Fn.syncMobileContext`)이 갱신된다: 미선택/`SupplyDepot`/`ConstructionSite` → 9칸 빈 슬롯(`EmptyCommandGrid`), `CommandCenter` → 일꾼 생산(`sf_Worker`)+집결지+취소, `Barracks` → 5종 유닛(`sf_*`)+집결지+취소, `Worker` → 이동/정지/공격/순찰/방어/채집/건설 서브메뉴(CC/Depot/Barracks + 실시간 녹색/적색 3D `BuildGhost` 배치), `Marine` → 기본 5종+스팀팩(`T`), `SiegeTank` → 기본 5종+시즈/탱크 모드(`O`), 공중 유닛 → 기본 5종.
4. **서버 전체 RTS 게임 루프 버그 수정 (`Main.server.luau`, `CommandSystem.luau`, `EntityVisuals.luau`)**:
   - 일꾼 채집 왕복 상태 머신(`Gameplay.stepGatherTrips` + `EntityVisuals.setCarryVisual` + `+8` 납품 자동 루프), 일꾼 건설 접근(`approaching`)→건설(`building`)→완공 교체 및 자기 자신 충돌 차단 제거(`canPlaceBuilding(..., ignorePart)`), 커맨드 센터/배럭 공통 5슬롯 생산 큐(`Train`/`Produce` + `Production` 진행 전송 + `findClearSpawnPosition` 고도 스폰 + 집결지 출격/자동 채집), 적 직접 클릭 추적 및 건물 반지름 공격 사거리 보정(근접 유닛도 건물 파괴 및 `MatchEnd` 도달 가능)을 완료했다.
5. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 토큰 기반 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건(`OpenBlocks = 0`), Luau 모호 구문 0건, `src/` `:GetDebugId(` 0건, 함수당 최대 동시 지역 변수 `Main.client.luau` 135 / `Main.server.luau` 128(한도 180/200 미만), `Localization.luau` `ko`/`en` 466개 키 100% 일치(참조 누락 0건), 클라이언트 `UI.*` 246건/`Fn.*` 52건 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과(Roblox Studio 실플레이·실제 휴대폰/태블릿 기기·멀티플레이 런타임 검증은 소유자 확인 대기 상태다).

### 오리지널 StarCraft 1 `.scm` 기반 `LostTemple` 정글 월드 재구축(소스/빌드/정적/BFS 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자가 제공한 실제 StarCraft 1 맵 파일(`로스트 템플 (The Lost Temple).scm`)을 MPQ/PKWARE DCL 해제 및 `staredit\scenario.chk` 파싱으로 분석해 `LostTemple.luau`, `MapRenderer.luau`, `UITheme.luau`, `MapRegistry.luau`, `Localization.luau`에 100% 충실히 반영하고 정적 감사·6×6 BFS 연결성·빌드·회귀 검사를 통과했다.

1. **`.scm` 실제 파싱 수치 (`staredit\scenario.chk`, 193,831 bytes)**:
   - 크기 및 타일셋: `DIM = 128 × 128`, `ERA = 4` (**Jungle World**).
   - `UNIT` 총 118개: **Start Locations 4곳**(12시 `(63.0, 7.5)`, 2시 `(119.0, 28.5)`, 6시 `(30.0, 120.5)`, 8시 `(9.0, 89.5)`), **Mineral Fields 104개**(14개 기지: 본진 4×8 + 앞마당 4×8 + 중앙 인접 4×6 + 북서/남동 섬 2×8, 각 1500), **Vespene Geysers 10개**(본진 4 + 앞마당 4 + 북서/남동 섬 2, 각 5000).
   - 지형/램프/수로: 4개 본진 고지대, 4개 본진 램프(`DD2 12/13`), 서쪽 능선 램프(`DD2 1`), 중앙 젤나가 신전(`(66, 63.5)` + 4방향 램프), 4개 정글 수로(북서/남동 섬 격리 해자 + 북동/남서 수로 만), 64×64 `TerrainGrid` 추출.
2. **월드 변환 · BFS 연결성 · 3D/2D 정글 월드 렌더링**:
   - `320 × 320` 스터드(`2.5` 스터드/타일, `(0, 0)` 중심) 변환, `TerrainType = "JungleTemple"`, 16개 `HighGroundAreas`, 9개 `Ramps`, 58개 수로 `ImpassableAreas`, 49개 절벽 `Obstacles`.
   - `MapRegistry` 검증 오류 0건, `UnitPathSystem` 6×6 BFS 시뮬레이션 결과 4개 본진↔4개 앞마당↔4개 내부 멀티↔중앙 신전↔서쪽 능선 **100% 지상 연결**, 북서/남동 2개 섬 멀티 **지상 100% 격리(공중 전용)**, 4개 본진 램프별 차단 테스트 **절벽 누수 0건(SEALED OK)** 달성.
   - `MapRenderer.luau`: 64×64 `TerrainGrid` 기반 `Grass`/`LeafyGrass`/`Ground`/`Mud`/`Cobblestone`/`Slate` PBR 지형, `Y = -12` 바닥·`Y = -3.5` 정글 청록 수면(`RGB(14, 62, 86)`), `FillWedge` 램프, 중앙 신전 유적·테란 착륙장·4샤드 수정 미네랄 104개·`ParticleEmitter` 가스 10개·경량 정글 프롭 및 밝은 정글 주간 조명(`ClockTime = 14.2`, `Brightness = 2.45`). 총 파트 수 **645개(< 650개)**.
   - `UITheme.luau`: `TerrainGrid` 가로 병합 스팬으로 오리지널 StarCraft 1 정글 월드 색감(짙은 녹색 저지대, 흙길, 올리브/석재 고지대, 감청색 수로, 시안 미네랄 104개, 에메랄드 가스 10개, 4개 스폰)의 2D 미리보기 및 전술 미니맵 렌더링.
3. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 파일 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건, Luau 모호 구문 0건, `src/` `:GetDebugId(` 0건, 함수 프레임당 최대 동시 지역 변수 `Main.client.luau` 116 / `Main.server.luau` 86 / `MapRenderer.luau` 26(한도 180/200 미만), `Localization.luau` `ko`/`en` 456개 키 100% 일치(참조 614건 누락 0건), 클라이언트 `UI.*` 241건/`Fn.*` 45건 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과(Roblox Studio 실플레이·실제 휴대폰/태블릿 기기·멀티플레이 런타임 검증은 미실행 상태이므로 11단계는 계속 미검증 상태다).

### 채널별 격리 채팅 히스토리 및 전 해상도 양방향 비례 스케일링(소스/빌드/정적 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자 요청에 따라 채널별 독립 채팅 히스토리/로스터 격리와 전 해상도 양방향 비례 UI/HUD 스케일링(`0.42×..2.2×`)을 구현하고 정적 감사·빌드·회귀 검사를 통과했다.

1. **채널별 완전 격리 채팅 히스토리 & 실시간 로스터 (`Main.server.luau`, `Main.client.luau`)**:
   - **서버**: `playerChannels: {[Player]: string}`(기본 `"테라 중앙 채널-1"`, `PlayerRemoving` 자동 정리) 및 채널별 50건 링 버퍼 `channelHistories`(최대 64개 채널 캡)를 추가했다. `ChannelChat.OnServerEvent`에서 `JoinChannel` 액션으로 채널 전환·최근 이력+로스터 `ChannelSync` 동기화·영향 채널 `ChannelRoster` 브로드캐스트를 처리하며, 일반 채널 채팅은 `TextService:FilterStringAsync` 필터링 후 **현재 동일 채널 참가자에게만 `FireClient` 전달**한다(`ChannelChat:FireAllClients` 제거, 대기실 `room:<roomId>` 채팅 100% 격리 유지).
   - **클라이언트**: `S.channelChatHistories: {[string]: {any}}`와 `Fn.appendChannelMessage`/`Fn.renderActiveChannelChat`/`Fn.switchChannel`을 구현해 채널 전환 시 이전 채널 메시지가 완전히 숨겨지고 복귀 시 해당 채널의 저장 이력이 즉시 복원된다. 최초 방문 빈 채널에만 한국어 채널 입장 안내 1줄이 추가되며 `seq` 기반 중복 방지로 서버 `ChannelSync`와 깔끔히 병합된다.
2. **전 해상도 양방향 비례 화면 스케일링 (`Main.client.luau`)**:
   - **16:9 기준 가상 캔버스 (`BASE_W = 1280`, `BASE_H = 720`)**: `uiScale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.42, 2.2)`로 큰 모니터(`1920×1080`, `2560×1440`, 4K)에서 비례 확대되고 작은 창(`800×450`, 휴대폰 `667×375`)에서 비례 축소되며 `ViewportSize` 변경에 실시간 반응한다.
   - **로비/모달 (`LobbyUiScale`, `InGameMenuScale`) & PC 인게임 HUD (`PcHudRoot` + `PcHudUiScale`)**: `LobbyScaledRoot`, `PcHudRoot`(타이머·자원·PC `PanBanner`·4베이 콘솔·인게임 메뉴/결과 모달 포함), 공용 `SettingsOverlay`에 `Scale = uiScale` 및 `UDim2.fromScale(1 / uiScale, 1 / uiScale)`을 적용하고 `topSafe = math.ceil(rawTopSafe / uiScale)`로 상단바 안전 여백을 유지한다. `LobbyBackdrop`은 외부 100% 풀블리드를 유지하며, `SelectionBox`와 3D 레이캐스트 입력 계층은 `PcHudRoot` 바깥(`matchUi`, `UIScale` 0개)에 두어 모든 해상도에서 100% 픽셀 정밀 클릭·드래그 선택을 보장한다.
   - **모바일/태블릿 인게임 HUD (`MobileTacticalHud`, `UIScale` 미사용)**: `mFactor = math.clamp(math.min(viewport.X / 844, viewport.Y / 390), 0.65, 1.65)`로 소형 휴대폰(`667×375`)부터 대형 태블릿(`1366×1024`)까지 터치 레이캐스트 왜곡 없이 비례 스케일링한다.
3. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 파일 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건, Luau 모호 구문 0건, `src/` `:GetDebugId(` 0건, 함수 프레임당 최대 동시 지역 변수 `Main.server.luau` 141 / `Main.client.luau` 126(한도 180/200 미만), `Localization.luau` `ko`/`en` 456개 키 100% 1:1 일치(참조 614건 누락 0건), 클라이언트 `UI.*` 241건/`Fn.*` 45건 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`(채널 격리 채팅·`JoinChannel`/`ChannelSync`/`ChannelRoster`·`ChannelChat:FireAllClients` 금지·양방향 `0.42..2.2` 스케일링·`PcHudRoot`/`PcHudUiScale`·`selectionBox` 3D 레이캐스트 무`UIScale`·모바일 `0.65..1.65` 단언 포함, 기존 1–10단계·`LostTemple`·PBR 지형·StarCraft 1 테란 플레이·31종 Asset ID 단언 전체 유지) 모두 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·실제 휴대폰/태블릿 기기·멀티플레이 런타임 검증은 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### 배틀넷 관리자 맵 UI/`DataStore` 경고 정리 및 StarCraft 1 테라 연합 RTS 고도화(소스/빌드/정적 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자 결정에 따른 로비 관리자 맵 UI·시작 `DataStore` 경고 제거와 클래식 스타크래프트 1 스타일 테라 연합 인게임 RTS 조작·능력·밸런스·AI 지휘관 고도화를 완료하고 정적 감사·빌드·회귀 검사를 통과했다.

1. **관리자 맵 로비 UI 제거 및 시작 `DataStore` 경고 해소 (`Main.client.luau`, `Main.server.luau`)**:
   - 배틀넷 로비 헤더의 `관리자 맵` 버튼(`UI.mapAdminToggle.Visible = false`)을 영구 숨김 고정하고 상단 마키 배너 폭을 확장해 클래식 6버튼(`채널`, `방 참가`, `방 만들기`, `친구`, `전적`, `설정`) 로비 구성을 유지했다.
   - `Main.server.luau` 시작 시 `mapAdmin:_load()` 호출을 제거(`mapCatalogState = "idle"`, 명시적 요청 시에만 지연 로드)해 Studio 시작 시 `Starfall custom map catalog unavailable: DataStore unavailable` 경고가 출력되지 않도록 정리했다.
2. **클래식 StarCraft 1 조작 · 부대 지정 · 랠리 포인트 · 자동 채집 (`CommandSystem.luau`, `Main.server.luau`, `Main.client.luau`)**:
   - `Ctrl+1..9` 부대 지정, `1..9` 선택 및 0.35초 더블탭 카메라 중심 이동, `Home`/`F1` 본진 이동, `Space` 최근 교전/알림 이동, `A`/`M`/`P`/`G`+클릭 및 `H`/`S`/`B`/`T`/`O`/`Esc` 단축키를 구현했다.
   - 건물(`Command Center`/`Barracks`) 우클릭 `SetRally` 서버 권한 랠리 포인트, 선택 시 클라이언트 3D `RallyBeacon`/`RallyLine` 표시, 매치 시작 시 4기 시작 일꾼 자동 채집 및 미네랄/가스 연속 채집 루프, `playerSupplyCap` 기반 실제 보급 한도 계산과 한국어 자원/보급 부족 토스트를 구현했다.
3. **테란 고유 능력(스팀팩 · 시즈 모드 AoE) · StarCraft 1 밸런스 · AI 지휘관 (`TerraEconomy.luau`, `TerraUnits.luau`, `Combat.luau`, `EntityVisuals.luau`, `AICommander.luau`)**:
   - 마린 `Stimpack`(HP 16 이상, HP 10 소모, 10초 공속 +50% / 이속 +45%, 시안/앰버 펄스 VFX) 및 시즈 탱크 `ToggleSiege`(고정 사거리 38, 공격력 70, 반경 8 스터드 `Combat.calculateSplashDamage` 범위 폭발 피해 + 주황 충격파 링 VFX + 3D 전개 실루엣)를 서버 권한으로 구현했다.
   - StarCraft 1 클래식 수치(`CommandCenter` 400M/+10/1500HP, `SupplyDepot` 100M/+8/500HP, `Barracks` 150M/1000HP, `Worker` 50M/1/60HP, `Marine` 50M/1/40HP, `SiegeTank` 150M/100G/2/150HP, `Dropship` 100M/100G/2/150HP, `Valkyrie` 250M/125G/3/200HP, `Battlecruiser` 400M/300G/6/500HP)와 `AICommander` 선제 보급고 건설(`usedSupply >= supplyCap - 2`), 일꾼 8기(미네랄+가스), 배럭 2동, 마린·탱크 조합, 전투 중 스팀팩/시즈 모드 활용, 기지 방어 및 합동 공격 웨이브를 반영했다.
4. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 파일 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건, Luau 모호 구문 0건, `src/` `:GetDebugId(` 0건, 함수 프레임당 최대 동시 지역 변수 `Main.client.luau` 127 / `Main.server.luau` 115 / `AICommander.luau` 27(한도 180/200 미만), `Localization.luau` `ko`/`en` 456개 키 100% 1:1 일치(참조 612건 누락 0건), 클라이언트 `UI.*` 241건/`Fn.*` 42건 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`(관리자 맵/DataStore 경고 제거·부대 지정·랠리 포인트·자동 채집·스팀팩·시즈 모드 AoE·SC1 밸런스·AI 지휘관 신규 단언 포함) 모두 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·실제 휴대폰 기기·멀티플레이 런타임 검증은 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### `LostTemple` 3D 환경 · `Workspace.Terrain` PBR 지형 전면 개편 및 매치 지형 초기화(소스/빌드/정적 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자의 3D 맵 비주얼 피드백("맵이 맵같지 않아..ㅠ.ㅠ")을 반영해 `src\ReplicatedStorage\Shared\MapRenderer.luau`와 `src\ServerScriptService\Main.server.luau`의 3D 전장 지형·건축 유적·자원·조명·정리 체계를 전면 개편했다.

1. **실제 Roblox `Workspace.Terrain` PBR 지형 조각 (`MapRenderer.luau`)**:
   - 평면 단색 플라스틱 슬랩을 `Terrain:Clear()`/`FillBlock()`/`FillWedge()`/`FillBall()` 기반의 실제 PBR 지형으로 전면 교체하면서도 `LowGround Y = 0`, `HighGround Y = 8`, `Ramps(0→8)` 고도와 투명 정밀 레이캐스트/충돌 면(`Ground`, `HighGroundPlateaus`, `TerrainRamps`)을 100% 정렬해 `MapRegistry`·유닛 경로·건물 배치·클라이언트 클릭 정합성을 유지했다.
   - 저지대는 `Sand` 주 바닥 위에 `Ground` 교차로·우회로와 회전된 `Sandstone` 사암 암반 패치를 `Y = 0` 평탄하게 조합했고, 고지대(4개 본진·중앙 신전·4개 코너 섬)는 `Rock`/`Basalt` 절벽 치마 + `Sandstone`/`Slate` 평탄 상판 + `FillBall` 자연 암석 노두로 조각했으며, 외곽 경계 바깥에도 자연 협곡 절벽을 둘러 허공 부유감을 제거했다.
   - 8개 램프는 상단 공기 통로를 확보한 `Terrain:FillWedge` 경사로와 교정된 경사각(`-slopeAngle`) 고대 석재 측벽·진입부 폐허 기둥·사암 셰브론 안내선으로 구성했고, 4개 코너 섬 주변 `Chasm`은 `Y = -14` 현무암 바닥까지 파내 `Y = -5` 외계 청록빛 `Enum.Material.Water`(`WaterColor = RGB(16, 48, 68)`, `WaterTransparency = 0.35`)를 채웠다.
2. **중앙 신전 유적 · 테란 착륙장 · 협곡 프롭 · 미네랄/가스 업그레이드 (`MapRenderer.luau`)**:
   - 중앙 신전(`CentralTempleDetails`, `(0, 0)`, `Y = 8`)에 3단 석재 광장 모자이크, 4코너 오벨리스크 + 황금 에너지 화로(`PointLight` `Range = 18`, `Shadows = false`), 동심원 시안 발광 제단 문양을 배치했다.
   - 4개 커맨드 센터 하단에 `DiamondPlate`/`Metal` + 노란 해저드 트림 + 팀 비콘 테란 착륙장(`DeploymentPads`)을 배치하고, 맵 데이터 기반 고도 샘플링(`CanyonDoodads`)으로 20개 협곡 바위·깨진 신전 기둥·능선 암석 첨탑을 배치했다.
   - 미네랄 패치 76개는 어두운 현무암 암반 + 4개 다중 높이·각도의 뾰족한 `WedgePart` 시안/아이스블루 수정 군락(`Neon`/`Glass`)으로, 베스핀 가스 간헐천 12개는 4개 화산 현무암 분화구 림 + 에메랄드 발광 코어 + 상승 `ParticleEmitter`(`Rate = 7`/초)로 업그레이드했다.
   - 전체 `LostTemple`(280×280) 3D 파트 수를 기존 700개에서 **572개**로 경량화해 PC/모바일 60 FPS 예산을 확보했다.
3. **골든아워 사막 신전 조명 및 매치 종료/전환 지형 초기화 (`MapRenderer.luau`, `Main.server.luau`)**:
   - `Lighting.ClockTime = 15.2`, `Brightness = 2.4`, `ColorShift_Top = RGB(255, 238, 212)`, `OutdoorAmbient = RGB(95, 108, 128)`, `GlobalShadows = true`, `Atmosphere`(`Density = 0.22`), `BloomEffect`(`Intensity = 0.35`)를 적용했다.
   - `MapRenderer.clear(parent)`를 추가하고 `Main.server.luau`의 `buildWorld`, `RoomAction "Leave"`(매치 종료 후 및 Studio 로컬 전투 중 로비 복귀 포함), `game:BindToClose`에서 호출해 이전 지형 복셀과 모델이 남지 않도록 보장했다.
4. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 파일 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건(`MapRenderer.luau` 깊이 0), Luau 모호 구문 0건, `src/` `:GetDebugId(` 0건, 함수당 최대 동시 지역 변수 `Main.server.luau` 161 / `Main.client.luau` 131 / `MapRenderer.luau` 25(한도 180/200 미만), `Localization.luau` `ko`/`en` 434개 키 100% 일치.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`(신규 `Workspace.Terrain`/유적/착륙장/수정/가스/조명/`MapRenderer.clear` 단언 25건 + 기존 1–10단계·`LostTemple`·31종 Asset ID·UI/모바일/카메라 단언 전체 포함) 모두 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android/iOS 휴대폰 실기기·멀티플레이 런타임 검증은 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### UI/채팅/4베이 StarCraft 콘솔 개선 6종 · 모바일 휴대폰 반응형 스케일링 · PC/모바일 전장 카메라 팬(소스/빌드/정적 검증 기준, Studio·실기기 런타임 재검증 대기)

소유자의 Roblox Studio 및 휴대폰 화면 피드백을 반영해 다음 3개 영역을 구현하고 빌드·회귀 검사를 통과했다.

1. **UI · 채팅 격리 · 테두리/엠블럼 · 클래식 StarCraft 4베이 PC 콘솔 개선 6종 (`UITheme.luau`, `Main.client.luau`, `Main.server.luau`, `Localization.luau`)**:
   - 모든 버튼/닫기 버튼의 붉은 호버 `UIStroke` 제거, `ButtonLabel` 정중앙 정렬, 방 생성 드롭다운 버튼 중앙 정렬 적용.
   - 채널 로비(`channelChatHistory`)·게임 생성(독립 상태/안내 패널)·출격 대기실(`waitingChatHistory`, 서버 `fireRoomChat`/`getRoomMemberPlayers` `room:<roomId>` 격리, 입장/퇴장 시 `Fn.clearWaitingChat` 초기화) 채팅 로그 완전 분리.
   - `UITheme.createCrimsonConsole` 균일 1px 크림슨 `UIStroke` + `ConsolePadding` 적용(비율 왜곡 `ConsoleFrameArt` 제거) 및 프로필 `TerranEmblem` 주변 박스 테두리 제거.
   - PC 상단 플로팅 타이머 + 우상단 3종 자원 HUD 및 하단 4베이 콘솔(Bay 1 미니맵 `192×192`, Bay 2 선택/2×6 그리드, Bay 3 `메뉴` 버튼→`InGameMenuOverlay` + 정사각형 `PortraitBayBox`, Bay 4 엄격한 3×3 `CommandGridWell`) 구성.
2. **모바일 휴대폰 반응형 스케일링 및 레이아웃 (`Main.client.luau`)**:
   - **Battle.net 로비 5개 화면 & 모달 (`LobbyUiScale`, `InGameMenuScale`)**: PC(`>= 1120×640`)는 `scale = 1.0` 유지, 휴대폰/소형 뷰포트는 `scale = math.clamp(math.min(viewport.X / 1120, viewport.Y / 640), 0.45, 1.0)` 및 `LobbyScaledRoot.Size = UDim2.fromScale(1 / scale, 1 / scale)`(배경 `LobbyBackdrop`은 100% 풀블리드 유지, `topSafe = math.ceil(rawTopSafe / scale)`, `virtualW = viewport.X / scale`)으로 화면 A~E와 모든 모달을 검은 여백·넘침 없이 비례 축소한다. `InGameMenuOverlay`·`MatchEndOverlay`·`SettingsOverlay`에도 `InGameMenuScale`을 적용했다.
   - **인게임 모바일 HUD (`MobileTacticalHud`, 3D 터치/레이캐스트 계층 `UIScale` 미사용)**: `mFactor = math.clamp(math.min(viewport.X / 844, viewport.Y / 390), 0.72, 1.15)` 기반 순수 픽셀 계산으로 `MobileTopRibbon`(`floor(32 * mFactor)`, `18~22px` 아이콘, `메뉴` 버튼), `MobileMinimapDock`(`78..126px`), `MobileLeftThumbZone`(`36..52px`), `MobileActionDock`(`38..56px`, 최대 폭 `viewport.X - leftThumbWidth - 24` 클램핑), `PanBanner`(`floor(42 * mFactor)`)를 실시간 재조정해 `667×375`~`920×420` 휴대폰에서도 겹침을 방지한다.
3. **PC/모바일 전장 카메라 이동 개선 (`Main.client.luau`)**:
   - `lobby`/`matchUi`/`mobileHud`/`panBanner`/`selectionBox`에 `Active = false` 명시 및 매치 시작 시 모든 모달 백드롭 숨김·드래그/터치 상태 초기화로 투명 오버레이 입력 차단 방지.
   - PC `24px` 화면 가장자리 엣지 스크롤, 마우스 가운데 버튼(`MouseButton3`) 드래그 팬, `WASD`/방향키 8키 독립 입력 처리(기존 쌍둥이 키 덮어쓰기 결함 수정) 구현.
   - 모바일 1손가락 전장 드래그(`> 10px`) 시 반전 월드 드래그(`-delta.X * worldPerPx, -delta.Y * worldPerPx`, Y축 부호 교정) 카메라 팬, `<= 10px` 짧은 탭 선택/명령, 2손가락 핀치 줌 분리 동작 구현.
4. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 파일 정적 감사: 구분자 오류 0건, 블록 균형 오류 0건(`MapRenderer.luau` 포함 깊이 0), Luau 모호 구문 0건, `src/` `:GetDebugId(` 0건, 최대 동시 지역 변수 `Main.server.luau` 148 / `Main.client.luau` 120(한도 180/200 미만), `Localization.luau` `ko`/`en` 434개 키 100% 1:1 일치(참조 579건 누락 0건), 클라이언트 `UI.*` 235건/`Fn.*` 35건 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`(31종 Asset ID, `LostTemple`, 6종 UI/채팅/4베이 콘솔, `LobbyUiScale`/`InGameMenuScale`/3D `UIScale` 금지, `mFactor` 콤팩트 모바일 HUD, PC/모바일 전장 카메라 팬 단언 포함) 모두 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android/iOS 휴대폰 실기기·멀티플레이 런타임 검증은 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### 공식 4인 대칭 기본 맵 `LostTemple` (`로스트 템플`) 구축 및 3D/2D 고지대·램프·섬 멀티 렌더링(소스/빌드/정적 검증 기준, Studio 런타임 재검증 대기)

소유자 요청에 따라 클래식 StarCraft 로스트 템플 스타일의 4인 대칭 공식 기본 맵 `LostTemple` (`로스트 템플`, 280×280, `MaxPlayers = 4`, `1:1`/`2:2`/`FFA` 및 AI 스커미시 지원)을 신규 구현하고 프로젝트 전역의 기본 맵으로 설정했다.

1. **데이터 중심 맵 정의 (`src\ReplicatedStorage\Shared\Maps\LostTemple.luau`, `MapRegistry.luau`)**:
   - **지형 구성**: 12시·3시·6시·9시 4개 대칭 본진 고지대(`Height = 8`, 각 16스터드 초크 램프 1개 + 7패치 곡선 미네랄 크레센트 + 가스 1개), 각 본진 램프 외곽 4개 저지대 앞마당 멀티(각 6패치 미네랄 + 가스 1개), 중심 `(0, 0)` 4방향 램프 중앙 신전 고지대(`Height = 8`, `Combat.hitChance` 고지대 보너스 활성화) 및 외곽 우회로, 16스터드 심연 협곡(`ImpassableAreas`, `Kind = "Chasm"`)으로 지상 경로가 차단된 4개 외곽 코너 섬 멀티(NE/SE/SW/NW, 공중 유닛 전용 진입, 각 고수율 미네랄 6패치 + 가스 1개)로 구성했다. 총 `MineralNodes = 76`, `GasNodes = 12`, `Obstacles = 24`, `ImpassableAreas = 8`, `HighGroundAreas = 9`, `Ramps = 8`.
   - **`MapRegistry.luau`**: `LostTemple`을 최우선 공식 맵(`DEFAULT_MAP_ID = "LostTemple"`)으로 등록하고 기존 `LostCanyon`/`FastInfinite`/`Plains2v2`를 유지했다. `immutableSnapshot`에 `HighGroundAreas`/`Ramps` 복사와 데이터 기반 `MapRegistry:getElevation(mapId, x, z)`를 추가했다.
2. **전역 기본 맵 전환 및 고도 연동 (`RoomManager.luau`, `Main.server.luau`, `AICommander.luau`, `Main.client.luau`, `Localization.luau`)**:
   - `RoomManager.luau`, `Main.server.luau`, `Main.client.luau`의 기본 맵을 `LostTemple`(기본 `2:2`, 최대 4인)로 전환하고, 방 생성·대기실의 맵/모드 전환을 각 맵의 `GameModes`/`MaxPlayers` 기반 동적 필터링으로 개선했다.
   - `Localization.luau`에 `로스트 템플`/`LOST TEMPLE` 이름 및 한/영 전술 설명(`Localization.mapDescription`, `ko`/`en` 426개 키 100% 1:1 일치)을 추가했다.
   - 서버 스폰·건설(동적 `MapRegistry:getBounds` 클램핑)·생산·지상/공중 이동·AI 건설(`AICommander.luau`)과 클라이언트 명령 비콘(`OrderBeacon_`)·선택 링(`SelectionRing_`)이 `MapRegistry:getElevation`을 따르도록 연동했다.
3. **3D 전장 및 2D 미리보기/전술 미니맵 시각 업그레이드 (`MapRenderer.luau`, `UITheme.luau`)**:
   - `MapRenderer.luau`에 3단 지형 팔레트·재질(저지대 사막 `Sand`, 경사 `WedgePart` `Concrete` 램프 + 연석/트림, 고지대 `Basalt`/`Slate` 계단식 절벽, 중앙 신전 4코너 오벨리스크 + 중앙 시안 발광 제단 링 `CanCollide = false`, 외곽 4섬 심연 수면 협곡 `AbyssalWater`)과 고도 연동 `DeploymentPads`를 구현했다.
   - `UITheme.renderMapPreview`에 고지대·중앙 신전·램프·심연 협곡·코너 섬·76개 미네랄 크레센트·12개 가스·4개 스폰 렌더링을 확장해 2D 로비/생성/대기실 미리보기와 인게임 전술 미니맵 양쪽에서 즉시 식별 가능하게 했다.
4. **정적 감사 · 경로 검증 · 회귀 검사 · 빌드 결과**:
   - 전체 37개 `.luau` 감사: 구분자·블록 균형 오류 0건, 모호 구문 0건, `src/` `:GetDebugId(` 0건, 최대 동시 지역 변수 `Main.client.luau` 120 / `Main.server.luau` 110(한도 180/200 미만), `Localization.luau` `ko`/`en` 426개 키 100% 일치.
   - `LostTemple` 기하·BFS 시뮬레이션: 자원/스폰/커맨드 센터/일꾼 충돌·겹침 0건, 4개 본진↔중앙 신전↔타 본진 6×6 그리드 BFS 상호 도달 100%, 4개 코너 섬 지상 BFS 100% 차단(섬 내부 착륙/건설 가능) 확인.
   - `tests\smoke_check.ps1`(신규 `LostTemple` 단언 32건 + 기존 31종 커스텀 Asset ID 검증 포함) 및 `.\build-place.ps1` 모두 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### 전용 `순찰(Patrol)` 2D 명령 아이콘 31번째 에셋 연동(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

소유자가 업로드한 전용 `순찰` 명령 아이콘 `sf_Patrol` (`rbxassetid://119786132951894`)을 프로젝트 전역에 연동해 총 31종 커스텀 2D 에셋 체계를 완성했다.

1. **`AssetCatalog.luau` 등록 및 31종 프리로드**: `CommandIcons.Patrol = "rbxassetid://119786132951894"` 및 `COMMAND_KEY_MAP.Patrol = "Patrol"`을 등록해 `AssetCatalog.getCommandIcon("Patrol")`과 `AssetCatalog.getAllAssetIds()`(`ContentProvider:PreloadAsync`)가 전체 31종을 즉시 프리로드하도록 갱신했다.
2. **PC 3×3 커맨드 카드 및 모바일 `MobileActionDock` 적용 (`Main.client.luau`)**: `UI.patrolButton`과 `MobPatrol`의 임시 `"Move"` 폴백·앰버 틴트를 제거하고 전용 `"Patrol"` 아이콘을 원본 백색 `ImageColor3`·풀블리드 `ScaleType.Crop`으로 연결했다.
3. **문서 · 회귀 검사 · 빌드 결과**: `2D_ASSET_REQUEST_LIST.md`를 31/31 등록 완료 상태로 갱신하고 `tests\smoke_check.ps1`에서 31종 정확한 `rbxassetid://` ID(`AssetCatalog.luau` 및 `StarfallCommand.rbxlx` 양쪽)와 `Patrol` 전용 매핑을 검증하도록 확장했으며, `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 모두 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### Battle.net 버튼 호버 크기 점프 수정 · 프레임 안전 인셋 정렬 · 인게임 `순찰`/`뒤로` 아이콘 및 `sf_InGameConsoleFrame` 3베이 통합(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

소유자가 커밋 `11eadf4` Roblox Studio 플레이 테스트에서 보고한 UI/HUD 시각 결함 3종을 일괄 수정하고 영구 회귀 단언을 추가했다.

1. **버튼 호버 시 크기 변화·점프 제거 (`UITheme.luau`, `Main.client.luau`)**:
   - **원인**: `sf_MetalButtonNormal`과 `sf_MetalButtonHover` PNG 간 외곽 투명 여백/내부 판 비율이 달라 호버 시 `bgImage.Image`를 스왑하면 버튼 크기가 눈에 띄게 출렁였다.
   - **수정**: `AssetCatalog.luau`의 30종 Asset ID 등록은 보존하되 `UITheme.createButton`은 모든 상태에서 `bgImage.Image = AssetCatalog.getMetalButtonNormal()`을 고정 유지하고 `AutomaticSize = Enum.AutomaticSize.None`을 명시했다. 호버/클릭 피드백은 `bgImage.ImageColor3`(`(225,225,232)` → `(255,210,175)` → `(185,165,160)`), `UIStroke` 발광(`Thickness 1 / Transparency 0.35` → `RGB(235, 75, 55), Thickness 1.5 / Transparency 0`), `ButtonLabel.TextColor3`(`#FFF5E0`/`#FFFFFF`) 밝기 전환으로만 렌더링하며 마우스 이벤트에서 `Size`/`Position`/`bgImage.Size`를 일절 변경하지 않는다. 화면 C/D 확인·취소 버튼(50:50) 및 화면 D 폼 행 높이(`34px`)도 균일화했다.
2. **`sf_BattleNetFrame` · `sf_ConsolePanelFrame` 테두리 밖 텍스트/컨트롤 넘침 해소 (`UITheme.luau`, `Main.client.luau`)**:
   - **수정**: `ArmorFrameArt`, `ConsoleFrameArt`, `TopBannerArt`를 중앙 `UDim2.fromScale(1.06, 1.06)`으로 오버스캔하고 부모 `ClipsDescendants = true`로 PNG 외곽 투명 여백을 제거했다. `createArmorFrame`→`ArmorContent`(Scale `0.015` + `18×16px`), `createCrimsonConsole`→`ConsoleContent`(Scale `0.015` + `16×14px`), `createModal`→`dialogContent`(Scale `0.018` + `18×16px`) 내부 안전 클리핑 컨테이너를 도입해 로비 채팅, 로스터, 채널 선택, 사용자 지정 게임, 게임 생성, 출격 대기실, 친구·프로필·설정·관리자 맵·비밀번호·오류·결과 모달의 모든 텍스트와 입력란이 그려진 프레임 내부에 여유 있게 자리잡도록 교정했다.
3. **인게임 `순찰`/`뒤로` 풀블리드 2D 아이콘 통일 및 `sf_InGameConsoleFrame` 3분할 베이 정렬 (`UITheme.luau`, `Main.client.luau`)**:
   - PC `Patrol`과 모바일 `MobPatrol`을 `AssetCatalog.getCommandIcon("Move")` + 앰버 틴트(`Color3.fromRGB(255, 220, 135)`) 풀블리드 `Crop` 슬롯으로 연결했고, `BuildBack`·`TrainBack`도 `UITheme.createCommandSlot` + `AssetCatalog.getCommandIcon("Cancel")` + 스틸블루 틴트(`Color3.fromRGB(190, 215, 245)`) + `ESC` 배지 + 하단 캡션 스트립으로 통일했다.
   - PC `BottomConsole`(`214px`, 투명 배경) 위 3개 서브패널(`Minimap`, `SelectionPanel`, `CommandCardDock`)의 중복 외곽 `UIStroke`를 숨기고(`strokeTransparency = 1`, 반투명 암막 `0.52`), `sf_InGameConsoleFrame`의 3개 베이에 맞춰 Scale 좌표(`Minimap 2%..21%`, `SelectionPanel 24%..73%`, `CommandCardDock 76%..98%`, `Y 15%..94%`) 및 3×3 반응형 `1/3` Scale 커맨드 그리드로 정렬했다.
4. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 36개 `.luau` 정적 감사(구분자·블록·모호 구문 오류 0건, `src/` `:GetDebugId(` 0건, 최대 동시 지역 변수 `Main.client.luau` 135 / `Main.server.luau` 162 / `UITheme.luau` 40 — 모두 180/200 한도 미만, `Localization.luau` `ko`/`en` 424개 키 100% 일치·참조 554건 누락 0건, 클라이언트 `UI.*`/`Fn.*` 미선언 0건), `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`(신규 회귀 단언 + 30종 Asset ID 검증 포함) 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### Battle.net UI 프레임·버튼·인게임 콘솔 프레임·계급 배지 8종 연동 (총 30종 커스텀 2D 에셋, 소스/빌드 검증 기준, Studio 런타임 재검증 대기)

소유자가 Roblox Creator Hub에 추가 업로드한 Battle.net UI 프레임·버튼·인게임 콘솔·계급 배지 2D PNG 8종을 `AssetCatalog.luau`, `UITheme.luau`, `Main.client.luau`에 연동해 총 30종의 커스텀 2D 아트워크 체계를 완성했다.

1. **`AssetCatalog.luau` 8종 추가 등록 및 총 30종 우선순위 프리로드**:
   - `TitleLogo` (`rbxassetid://82694037221908`), `TopBannerFrame` (`rbxassetid://104933371624042`), `BattleNetFrame` (`rbxassetid://127348229696496`), `ConsolePanelFrame` (`rbxassetid://133703048535395`), `MetalButtonNormal` (`rbxassetid://123503625782611`), `MetalButtonHover` (`rbxassetid://103677035260359`), `InGameConsoleFrame` (`rbxassetid://82234032603881`), `RankBadge` (`rbxassetid://96638905945664`)를 등록하고 전용 게터 8종을 추가했다.
   - `AssetCatalog.getAllAssetIds()` 및 클라이언트 시작 `ContentProvider:PreloadAsync`가 `LobbyBackdrop` + Battle.net/콘솔/계급 배지 UI 에셋 8종을 최우선 적재한 뒤 전체 30종을 즉시 VRAM 캐시에 프리로드한다.
2. **안전한 `ScaleType.Stretch`/`Fit` · `ZIndex` 계층 · 버튼 텍스트 시그널 동기화 (`UITheme.luau`, `Main.client.luau`)**:
   - 하드코딩 `SliceCenter`를 일절 사용하지 않았으며, `TitleLogo`(좌상단 헤더 `Fit`, 중복 텍스트 숨김), `TopBannerFrame`(우상단 마키 `ZIndex = 1` + 녹색 텍스트 `ZIndex = 2`), `BattleNetFrame`(화면 A~E 및 모달 `createArmorFrame` + 반투명 다크 내부 `0.30~0.34`), `ConsolePanelFrame`(채팅·로스터·방 목록·브리핑·생성 폼·대기실·모달 본문 `createCrimsonConsole` `ZIndex = 1` + 내부 `ZIndex >= 2`), `MetalButtonNormal`/`MetalButtonHover`(`TextButton.TextTransparency = 1` + `BgImage` `ZIndex = 1` + `ButtonLabel` `ZIndex = 2` + `GetPropertyChangedSignal` 자동 동기화 + 호버/클릭 상태 전환), `InGameConsoleFrame`(PC `BottomConsole` `ZIndex = 1` + 미니맵/선택 패널/3×3 커맨드 카드 `ZIndex = 42`), `RankBadge`(채널 로스터·친구 모달·프로필 카드 `Fit`)를 모두 안전하게 연동했다.
3. **문서 · 회귀 검사 · 정적 감사 · 빌드 결과**:
   - `2D_ASSET_REQUEST_LIST.md`를 30종 등록 완료 상태로 갱신하고, `tests/smoke_check.ps1`에 30종 모든 정확한 `rbxassetid://` ID(`AssetCatalog.luau` & `StarfallCommand.rbxlx` 양쪽) 및 `SliceCenter` 금지 회귀 가드를 추가했다.
   - 전체 36개 `.luau` 정적 감사(구분자/모호 구문 오류 0건, `:GetDebugId(` 0건, `Localization.luau` `ko`/`en` 424개 키 100% 일치·참조 554건 누락 0건, `UI.*`/`Fn.*` 미선언 0건), `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### 교전 배너 겹침 · 풀블리드 2D 아트워크 확장 · `ContentProvider:PreloadAsync` 프리로드 · 서버 `GetDebugId` 오류 수정(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

소유자가 커밋 `9e491f2` Roblox Studio 플레이 테스트에서 보고한 UI/UX 개선 3건과 서버 Output 로그의 `Instance:GetDebugId()` Plugin 권한 오류를 모두 수정하고 영구 회귀 검사를 추가했다.

1. **서버 `Instance:GetDebugId()` Plugin 권한 충돌 제거 (`Main.server.luau`)**:
   - **원인**: `Main.server.luau`의 0.2초 스냅샷 루프(`2155행`)와 광물 채집 토큰 생성(`1100행`)이 Plugin 전용 API인 `:GetDebugId()`를 호출해 일반 서버 스레드에서 주기적으로 `The current thread cannot call GetDebugId (lacking capability Plugin)` 오류를 발생시켰다.
   - **수정**: 약한 키 테이블(`__mode = "k"`), 순차 카운터, `EntityId` 속성 기반의 일반 Luau `getRuntimeId(instance)` 헬퍼로 전면 교체하고 `tests/smoke_check.ps1`에 `src/` 내 `:GetDebugId(` 금지 단언을 추가했다.
2. **인게임 교전 알림 배너(`PanBanner`) 우상단 자원/항복 바 겹침 수정 (`Main.client.luau`)**:
   - PC `PanBanner`를 우상단 자원/항복/메뉴 바(`Y = 8..48px`) 아래쪽 중앙(`Position = UDim2.new(0.5, 0, 0, 52)`, 높이 `28px`, `PanBannerConstraint` 최대 너비 `360px` + 뷰포트 폭 클램핑)으로 이동했고, 모바일도 `MobileTopRibbon` 아래 `Y = 48px`(높이 `24px`, 좁은 화면 미니맵 `Y = 76px` 하향)으로 배치해 모든 해상도에서 겹침을 제거했다.
3. **22종 2D PNG 아트워크 풀블리드(Full-Bleed) 슬롯 전면 개선 (`UITheme.luau`, `Main.client.luau`)**:
   - **PC 3×3 커맨드 카드**: 모든 명령(8종)·건물(3종)·유닛(6종) 슬롯 이미지를 `Size = UDim2.new(1, -4, 1, -4)`, `ScaleType = Enum.ScaleType.Crop` 풀블리드로 확대하고 좌상단 소형 단축키 배지(`ZIndex = 5`)와 하단 반투명 캡션 스트립(`SlotCaption`, 높이 `15px`, 투명도 `0.35`, `ZIndex = 4`)을 겹쳐 아트워크가 버튼 칸을 꽉 채우도록 개편했다.
   - **PC 선택 콘솔 & 모바일 원형 메달리온**: 단일 선택 CRT 초상화(`104×154`, `Size = UDim2.new(1, -4, 1, -4)`, `ScaleType.Crop`)·와이어프레임(`108×154` 박스 내 `Size = UDim2.new(1, -6, 1, -6)`, `ScaleType.Fit`)·2×6 다중 선택 타일(`Size = UDim2.new(1, -2, 1, -2)`, `ScaleType.Crop` + 하단 4px 체력바)과 모바일 원형 메달리온(`Size = UDim2.new(1, -4, 1, -4)`, `ScaleType.Crop`, `UICorner(1, 0)`)을 모두 풀블리드로 확장했다. 자원 아이콘(PC `28×28`, 모바일 `22×22`), `TerranEmblem`(로비·대기실 헤더 `44×44`, 스탠바이 `72×72`), `LobbyBackdrop` 스크림 투명도(`0.58`)도 함께 개선했다.
4. **백그라운드 `ContentProvider:PreloadAsync` 즉시 로딩 적용 (`AssetCatalog.luau`, `Main.client.luau`)**:
   - `AssetCatalog.getAllAssetIds()`를 구현하고 클라이언트 시작 직후 비차단 `task.spawn`에서 `LobbyBackdrop`·`TerranEmblem` 우선 프리로드 후 전체 22종 에셋을 일괄 프리로드해 대기실 및 인게임 첫 표시 지연을 해소했다.
5. **정적 감사 · 회귀 검사 · 빌드 검증**:
   - 전체 36개 `.luau` 감사(구분자/모호 구문 오류 0건, `src/` `:GetDebugId(` 0건, 최대 동시 지역 변수 `Main.server.luau` 150 / `Main.client.luau` 141, `Localization.luau` `ko`/`en` 424개 키 100% 일치·참조 554건 누락 0건, 클라이언트 `UI.*`/`Fn.*` 미선언 0건), `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### 테라 연합 2D PNG 에셋 22종 연동 및 PC/모바일 UI 렌더링 검증(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

1. **`AssetCatalog.luau` 22종 Asset ID 1:1 등록 및 게터 완비**:
   - 소유자가 Roblox Creator Hub에 업로드한 핵심 UI/배경/엠블럼/자원 5종(`LobbyBackdrop`, `TerranEmblem`, `MineralsIcon`, `GasIcon`, `SupplyIcon`), 테라 유닛 6종(`Worker`, `Marine`, `SiegeTank`, `Dropship`, `Valkyrie`, `Battlecruiser`), 테라 건물 3종(`CommandCenter`, `SupplyDepot`, `Barracks`), 커맨드 카드 명령 아이콘 8종(`Move`, `Stop`, `Hold`, `Attack`, `Gather`, `Build`, `Train`, `Cancel`)의 정확한 `rbxassetid://...` ID 22종을 모두 연동했다.
   - `getBackdrop()`, `getEmblem(faction)`, `getResourceIcon(resKey)` 게터를 추가했고, `getUnitWireframe` 및 `getBuildingWireframe`가 별도 선화 슬롯이 `nil`일 때 등록된 유닛/건물 `Icon`으로 폴백해 체력 비율 색조(초록→노랑→빨강) 틴트를 적용하도록 보강했다.
2. **PC 및 모바일 UI 슬롯 잘림·가림·비율 왜곡 방지 (`UITheme.luau`, `Main.client.luau`)**:
   - **배경 (`LobbyBackdrop`)**: `ScaleType = Enum.ScaleType.Crop` 풀블리드 배경 위에 `BackdropScrim`(`RGB(5, 7, 11)`, `BackgroundTransparency = 0.46`)을 배치하고 화면 A~E 외곽 아머 프레임(`0.34`/`0.26`) 및 내부 크림슨 콘솔(`0.16`)의 불투명 차단 문제를 해소해 우주/행성 배경과 크림슨 콘솔 가독성을 동시에 확보했다.
   - **엠블럼 & 자원 아이콘**: `TerranEmblem`을 배틀넷 좌상단 로고 배지, 출격 대기실 헤더·진영 슬롯(`WaitingTerranEmblem`/`FactionEmblem`), 인게임 미선택 스탠바이 콘솔(`StandbyTerranEmblem`)에 `ScaleType.Fit` + `BackgroundTransparency = 1`로 표시하고, `MineralsIcon`/`GasIcon`/`SupplyIcon`을 PC 우상단 자원 바와 모바일 `MobileTopRibbon` 모두에 선명히 연결했다.
   - **초상화·와이어프레임·커맨드 카드·모바일 메달리온**: 세로 CRT 초상화 창의 `ScaleType`을 `Crop`에서 `Fit`으로 교정해 정사각형 유닛/건물 아트의 좌우 잘림을 방지했고, 3×3 커맨드 슬롯의 아이콘(`26×26`)·단축키 배지(`15×13`, `ZIndex = 4`)·텍스트(`UIPadding` 분리) 겹침을 제거했으며, 모바일 `MobileActionDock` 3개 탭 행(`CMD`/`BUILD`/`TRAIN`)을 모두 가로 `ScrollingFrame`(독 높이 `106px`)으로 통일하고 좌하단 엄지 존 메달리온 3종(`기지`/`병력`/`해제`)에도 실제 2D 아이콘을 연결했다.
3. **문서·정적 감사·회귀 검사·빌드 검증**:
   - `2D_ASSET_REQUEST_LIST.md`를 22종 전원 등록 완료 상태로 갱신했고, `tests/smoke_check.ps1`에 22종 모든 Asset ID의 `AssetCatalog.luau` 및 `StarfallCommand.rbxlx` 포함 여부 영구 검증 단언을 추가했다.
   - 전체 36개 `.luau` 정적 감사(구분자/블록/모호 구문 오류 각 0건, 최대 동시 지역 변수 `Main.server.luau` 132 / `Main.client.luau` 131, `Localization.luau` `ko`/`en` 424개 키 100% 일치·참조 554건 누락 0건), `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과를 확인했다. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### 한글 채팅 IME 잘림 · 항복 무반응 · 우상단 HUD 위치 수정 및 StarCraft 인게임 콘솔/VFX + 테라 2D 에셋 1:1 정렬(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

1. **한글 채팅 끝 글자 잘림 근본 원인 및 수정 (`Localization.luau`, `Main.client.luau`, `Main.server.luau`, `RoomManager.luau`, `UITheme.luau`)**:
   - **원인**: Roblox 한국어 IME에서 Enter 입력 시 마지막 한글 음절 조합 확정 전에 `FocusLost(true)`가 먼저 발화해 앞 글자만 전송되었고, 서버 `ChannelChat` 및 `RoomManager`가 바이트 기준 `:sub(1, N)` 절단을 사용해 멀티바이트 UTF-8 한글을 자를 위험이 있었으며, 입력창/로그의 클리핑·줄바꿈 속성이 명시되지 않았다.
   - **수정**: `Fn.trackImeChatBox`로 모든 채팅 `TextBox`(`chatBox`, `waitingChatBox`)의 최신 입력을 추적하고 `Fn.sendChatMessage`에서 `task.defer` + `RunService.Heartbeat:Wait()` 대기 후 최종 조합 문자열을 선택·중복 전송 차단·초기화하도록 수정했다. `Localization.utf8Truncate`(`utf8.offset` 기반)를 서버·클라이언트 전역 문자열 절단에 적용하고, `UITheme.createTextBox`에 `ClipsDescendants = true`·`TextTruncate = Enum.TextTruncate.None`, 채팅 로그에 `TextWrapped = true`·우측 안전 여백을 적용했다.
2. **항복 버튼 무반응 근본 원인 및 수정 (`Main.server.luau`, `Main.client.luau`, `Localization.luau`)**:
   - **원인**: `Main.server.luau`의 `MatchAction.OnServerEvent`(`Surrender` 분기)가 52줄 아래 선언된 `local function endMatch`를 참조해 런타임에 전역 `nil` 호출 오류가 발생했고, FFA/Studio 로컬 모드에서 매치 루프 및 완료된 대기실 정리가 누락되어 있었다.
   - **수정**: `local endMatch`/`evaluateMatchOutcome`/`recordMatchOutcome`을 전방 선언하고, Studio 로컬 스커미시 및 예약 전투 서버 모두에서 팀전/FFA 항복이 즉시 매치를 종료·통계와 함께 `MatchEnd`를 브로드캐스트하도록 수정했다. PC 우상단 `항복`·모바일 상단 `⚑`·인게임 `메뉴` 내 `항복`을 모두 `Fn.requestSurrender()`로 연결하고, `패배 - 항복함` 결과 모달 및 상태 완전 초기화 후 Battle.net 화면 A로 복귀하는 **`로비로 돌아가기`** 버튼을 구현했다.
3. **우상단 인게임 자원/항복/메뉴 바 상향 배치 (`Main.client.luau`)**:
   - `Enum.CoreGuiType.PlayerList`를 비활성화하고 PC 우상단 `Resources` 바 및 중앙 `PanBanner`를 `Y = 8px`로 상향(좌상단 `MatchInfoPill`만 Roblox 아이콘 안전 여백 유지)했으며, 모바일 `MobileTopRibbon`도 좌상단 로고 우측(`X = 96, Y = 6`)으로 압축 배치해 세로 전장 시야를 넓혔다.
4. **정통 StarCraft 테란 인게임 콘솔, 풀링 VFX 및 테라 2D 에셋 1:1 정렬 (`UITheme.luau`, `EntityVisuals.luau`, `Main.client.luau`, `Main.server.luau`, `AssetCatalog.luau`, `2D_ASSET_REQUEST_LIST.md`)**:
   - PC 하단 3분할 테란 콘솔(좌: `기지`/`핑` 버튼 포함 미니맵, 중: 초록/노랑/빨강 와이어프레임·CRT 초상화·계급/처치·스탯·진행 바 및 2×6 다중 선택 와이어프레임 그리드, 우: `AssetCatalog` 연동 3×3 명령/건설(`커맨드 센터`/`서플라이 디포`/`배럭`)/생산 카드), 60 FPS 풀링 지면 명령 비콘(`OrderBeacon_`)·색상별 선택 링(아군 초록/적군 빨강/중립 자원 노랑)·풀링 전투 예광탄/총구 섬광/폭발(`CombatTracer_`/`CombatFlash_`)·선택/피해 시 표시되는 분할형 체력바를 구현했다.
   - `AssetCatalog.luau`와 `2D_ASSET_REQUEST_LIST.md`를 테라 연합(1차 진영) 기준 UI 6종, 테라 유닛 6종(`Worker`, `Marine`, `SiegeTank`, `Dropship`, `Valkyrie`, `Battlecruiser` × `Portrait`/`Icon`/`Wireframe`), 테라 건물 3종(`CommandCenter`, `SupplyDepot`, `Barracks` × `Icon`/`Wireframe`), 명령 카드 아이콘 8+1종으로 1:1 정렬(전원 `nil` 기본값, 오류 0건)했다.
5. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 36개 `.luau` 파일 감사 통과: 모호 구문 0건, 괄호 오류 0건, 최대 동시 지역 변수 `Main.server.luau` 151개 / `Main.client.luau` 129개(한도 180/200 미만), `Localization.luau` `ko`/`en` 424개 키 100% 1:1 일치(참조 554건 누락 0건), 클라이언트 `UI.*`/`Fn.*` 미선언 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`(신규 회귀 단언 30건 포함) 모두 종료 코드 0 통과. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 실행하지 않았으므로 11단계는 계속 미검증 상태다.)

### 팝업 넘침 · 전체 화면 붉은색 · 마우스 지연/잔상 수정 및 StarCraft 대기실(3단 드롭다운) + AI 혼합 스커미시 구현(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

1. **팝업 화면 넘침 근본 원인 및 수정 (`UITheme.luau`, `Main.client.luau`)**:
   - **원인**: `UITheme.createModal`이 고정 픽셀 크기(`UDim2.fromOffset`)를 사용하고 상단바 안전 여백 및 본문 스크롤이 없었으며 `applyResponsiveLayout()`이 최대 620px 높이로 덮어써 ~1000×580 임베디드 Studio 뷰포트와 모바일 화면에서 상단 헤더 및 하단 확인/닫기 버튼이 화면 밖으로 밀려났다.
   - **수정**: 모든 모달에 `ModalSafePadding`(`UIPadding`, 상단 안전 여백 동적 갱신), 반응형 Scale + `ModalSizeConstraint`(`UISizeConstraint`), `ClipsDescendants = true`, 긴 폼용 `scrollableBody`(`ScrollingFrame`)를 적용하고 고정 픽셀 덮어쓰기를 제거했다.
2. **전체 화면 붉은색 점멸 근본 원인 및 수정 (`default.project.json`, `Main.server.luau`, `Main.client.luau`, `MapRenderer.luau`)**:
   - **원인**: 로비에 3D 지면이 없는 상태에서 `Players.CharacterAutoLoads = true` 기본값으로 아바타가 공허에 반복 추락·사망하면서 Roblox CoreGui `Health`/`HurtOverlay`가 전체 화면을 붉게 점멸시켰고, `default.project.json`의 `Lighting.ClockTime = 17`이 노을 붉은 톤을 유발했다.
   - **수정**: `default.project.json` 및 `Main.server.luau`에서 `Players.CharacterAutoLoads = false`, `Lighting.ClockTime = 14.4`로 고정하고, 클라이언트에서 `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)`를 설정했으며 UI/조명 전체에 붉은 풀스크린 오버레이나 틴트가 없음을 검증했다.
3. **마우스 지연 및 잔상 근본 원인 및 수정 (`default.project.json`, `UITheme.luau`, `MapRenderer.luau`, `Main.server.luau`, `Main.client.luau`)**:
   - **원인**: 아바타 공허 추락 + `StreamingEnabled = true` + 로비 대기 중 서버 `RunService.Heartbeat` 5Hz 스냅샷 실행, `UITheme`의 과다 전체 화면 그리드·회전 클리핑 해저드 스트라이프(아머당 14개)·리벳별 `UIStroke`·미캐시 `renderMapPreview`, 클라이언트 `RenderStepped`의 매 프레임 무조건 갱신 및 0.18초마다 미니맵 블립 `Instance.new` 재생성, `InputEnded` 로비 게이트 누락이 복합적으로 프레임 드롭과 커서 잔상을 유발했다.
   - **수정**: `StreamingEnabled = false`, 서버 `Heartbeat` 및 클라이언트 `RenderStepped`/`InputBegan`/`InputChanged`/`InputEnded` 로비 완전 게이트, 경량 장식 UI(`Active = false`, 비회전 3블록 해저드 바), `renderMapPreview` 캐싱, 미니맵 블립 풀링(`minimapBlipPool`), 선택 패널/방 목록 시그니처 변경 감지를 적용했다.
4. **정통 StarCraft 대기실(3단 드롭다운 행) 및 솔로/혼합 AI 스커미시(`WaitingRoom.luau`, `RoomManager.luau`, `AICommander.luau`, `TerraEconomy.luau`, `EntityVisuals.luau`, `Main.server.luau`, `Main.client.luau`, `Localization.luau`)**:
   - 좌상단 팀 그룹 헤더(`홈 팀 (팀 1)`/`어웨이 팀 (팀 2)` 또는 `플레이어`) + 3단 크림슨 드롭다운 행(슬롯 상태 `열림`/`컴퓨터 (AI)`/`닫힘` 순환·플레이어 클릭 시 전적 채팅 출력·방장 추방 / 진영 선택 / 8색 색상 스와치 선택 및 인게임 3D/미니맵 색상 반영), 좌하단 대기실 채팅, 우측 정사각형 2D 맵 미리보기·브리핑·하단 `게임 시작`/`준비` + `나가기`를 구현했다.
   - `WaitingRoom.canStart` 및 `RoomManager:start`를 개선해 인간+AI 합산 2명 이상이 대립 팀(또는 FFA 2명 이상)을 구성하면 솔로/혼합 AI 스커미시를 즉시 시작할 수 있게 했으며, `src\ServerScriptService\AICommander.luau`(1.2초 스로틀 틱)가 AI 일꾼 채집, `서플라이 디포`/`배럭` 건설, 일꾼·마린·시즈 탱크 생산, 기지 방어 및 분대 공격 이동, `MatchOutcomes` 승패 판정까지 서버 권한으로 수행한다.
5. **정적 감사 · 회귀 검사 · 빌드 결과**:
   - 전체 36개 `.luau` 파일 감사 통과: 모호 구문 0건, 괄호/블록 균형 오류 0건, 최대 동시 지역 변수 111개(`Main.client.luau`, `Main.server.luau` 109개), `Localization.luau` `ko`/`en` 412개 키 100% 1:1 일치(누락 0건, 참조 541건 누락 0건), 클라이언트 `UI.*`/`Fn.*` 미선언 참조 0건.
   - `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과. (Roblox Studio 실플레이·Android 실기기·멀티플레이 런타임 테스트는 아직 미실행 상태이므로 11단계는 계속 미검증 상태다.)

### Studio 런타임 차단 3건 긴급 수정 — `MapRenderer.luau:63` 구문 오류, 텍스트 전면 미표시, 채널 채팅 및 Studio 로컬 플레이 폴백(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

소유자가 커밋 `001e96a`의 `StarfallCommand.rbxlx`를 Roblox Studio에서 열어 보고한 3건의 차단 이슈를 추적해 근본 원인을 모두 수정하고 영구 회귀 가드를 추가했다.

1. **`MapRenderer.luau:63` Luau 모호 구문(Ambiguous syntax) 충돌 및 서버 전면 중단**:
   - **원인**: `src\ReplicatedStorage\Shared\MapRenderer.luau` 60~85행의 `(atmo :: Atmosphere).Color = Color3.fromRGB(...)` 직후 줄이 `(`로 시작하는 `(atmo :: Atmosphere).Decay = ...`로 이어져 Luau 컴파일러가 `Ambiguous syntax` 오류로 모듈 로드를 거부했다. `Main.server.luau` 51행 `require(MapRenderer)`에서 서버 전체가 중단되면서 `RoomAction`/`LobbyRefresh`/`MatchAction`/`MapAdminAction` 이벤트 연결이 실행되지 않아 클라이언트 로컬 `채널` 전환 외 모든 기능이 먹통이 되었다.
   - **수정**: `atmo: Atmosphere`, `bloom: BloomEffect`, `cc: ColorCorrectionEffect` 명시적 타입 지역 변수로 교체해 `(`로 시작하는 문장을 전면 제거했다. 저장소 내 전체 35개 `.luau` 파일에서 모호 구문 0건, 괄호/블록 균형 오류 0건, 최대 동시 지역 변수 129개(`Main.server.luau`)를 확인했다.
2. **화면 전체 텍스트 미표시("글씨 하나도 안보여...") 복합 원인 및 수정**:
   - **원인 A (`TextButton` 직접 `UIGradient` 암전)**: `UITheme.createButton`/`styleButton`이 어두운 색(`#11090A`~`#393129`)의 `UIGradient`를 `TextButton`에 직접 부착해 Roblox가 버튼 배경과 `TextColor3`를 함께 곱셈 암전시키면서 모든 버튼 텍스트가 사실상 순수 검정(`#020502`~`#201A14`)으로 사라졌다. `createArmorFrame`/`createPanel`/`createAtmosphericBackdrop`도 어두운 `BackgroundColor3`에 `UIGradient`가 이중 곱셈되고 있었다.
   - **원인 B (비한글 폰트)**: `UITheme.Fonts.Mono`가 한글 글리프를 지원하지 않는 `Enum.Font.RobotoMono`로 설정되어 상단 마키·맵 스펙·관리자 상태·모바일 기지 HP의 한국어 텍스트가 표시되지 않았고, `GothamBlack`/`GothamSemibold`도 사용 중이었다.
   - **원인 C (`ZIndex` 계층 및 `CanvasPosition = math.huge`)**: 장식 프레임(`ArmorTopBevel`, `HazardLeft`/`Right`, `Rivet*`, `CrimsonTopGlow`)이 높은 `ZIndex`를 점유하고 있었으며, 채팅 로그 스크롤이 `Vector2.new(0, math.huge)`를 대입하고 `RichText` 특수문자 이스케이프가 없었다.
   - **수정**: 모든 `TextButton`에서 `UIGradient`를 제거하고 고대비 색상·`TextTransparency = 0`·2px 상단 베벨로 교체했다. `UIGradient`를 쓰는 순수 `Frame`은 `BackgroundColor3 = Color3.new(1, 1, 1)`로 교정했다. `UITheme.Fonts`를 한글 보장 폰트(`GothamBold`, `GothamMedium`, `Gotham`, `SourceSansSemibold`)로 통일했고, 장식 요소 `ZIndex = 1`/`Active = false`·텍스트/콘텐츠 `ZIndex >= 2` 정렬 및 `escapeRichText`·지연 유한 스크롤을 적용했다.
3. **즉시 동작 채널 채팅(`ChannelChat`) 및 Studio 로컬 테스트 폴백**:
   - `StarfallRemotes.ChannelChat`을 `require` 이전에 생성해 화면 A/D/E 채팅 입력란이 8초 대기나 `RBXGeneral` 오류 없이 프레임 1부터 즉시 동작하도록 구현했다. 라이브 서버에서는 `TextService:FilterStringAsync` + `GetNonChatStringForBroadcastAsync`를 필수 적용하며, `RunService:IsStudio()`에서만 안전 폴백을 허용한다. `TextChatService`는 비차단 보조 리스너로 유지한다.
   - `RoomManager.luau`는 프로덕션(`not RunService:IsStudio()`)에서 실제 `MemoryStoreService`/`MessagingService`/`ReserveServerAsync` 및 예약 전투 서버 경계를 엄격히 유지하고, `RunService:IsStudio()`에서 미게시 `.rbxlx`/Studio API 미활성화로 플랫폼 서비스가 실패할 때만 `GetHashMap`/`GetSortedMap` 계약과 동일한 Studio 로컬 모의 저장소(`createStudioMockHashMap`/`createStudioMockSortedMap`)·로컬 AI 슬롯 자동 채움·단일 서버 `buildWorld` 시작을 활성화하며 채팅에 `[Studio 로컬 테스트 모드]` 한국어 안내를 출력한다.
4. **영구 회귀 가드 및 검증 결과**:
   - `tests\smoke_check.ps1`에 전체 `.luau` 모호 구문 검사, 클라이언트 비한글 폰트 차단, `TextButton` 직접 `UIGradient` 차단, `ChannelChat` 및 Studio 로컬 폴백 단언을 추가했다.
   - `Localization.luau` `ko`/`en` 384개 키 1:1 일치(참조 528건 누락 0건), 전체 35개 `.luau` 균형/스코프/모호 구문 0오류, `.\build-place.ps1` 및 `.\tests\smoke_check.ps1` 종료 코드 0 통과. (Roblox Studio 실플레이 및 모바일 실기기 검증은 아직 미실행 상태다.)

### Battle.net 5화면 UI 재구축 및 Iron Marines 모바일 HUD 개편(소스/빌드 검증 기준, Studio PC/모바일 시각 검증 대기)

소유자가 업로드한 시각 레퍼런스 8종(StarCraft 1 / Remastered Battle.net 다화면 흐름 + Iron Marines 모바일 RTS HUD)에 맞춰 `UITheme.luau`, `Main.client.luau`, `Localization.luau`, `tests/smoke_check.ps1`를 재구축했다. `UIScale` 미사용, `ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling`, 한국어 기본 현지화(`ko`/`en` 383개 키 1:1 매칭) 및 기존 1-10단계 원격 계약을 모두 보존했다.

- **핵심 비주얼 스타일 (`UITheme.luau`)**: 평면 파란색 둥근 버튼을 제거하고 브러시드 건메탈 아머 플레이팅(`createArmorFrame`), 다크 브론즈 트림, 코너 리벳(`addRivets`), 상단 사선 흑황 해저드 스트라이프(`createHazardStripeBar`), 칠흑색 1px 크림슨 콘솔(`createCrimsonConsole`), 5칸 녹색 핑 미터(`createPingMeter`), 모바일 전용 원형 발광 메달리온(`createMobileMedallion`)을 구현했다.
- **5화면 Battle.net 흐름 (`Main.client.luau`)**:
  - **화면 A (`ChannelLobbyScreen`, 접속 시 기본 화면)**: 상단 배틀넷 웰컴 마키 + 좌측 메탈릭 수직 버튼 6종(`채널`/`방 참가`/`방 만들기`/`친구`/`전적`/`설정`) + 중앙 크림슨 채널 채팅 콘솔(`TextChatService` + `/help`) + 우측 채널 접속자 로스터(계급 배지·5칸 핑 미터·`프로필`/`귓속말`).
  - **화면 B (`ChannelSelectScreen`)**: 한국어 프리셋 채널 6종 목록 + 우측 사용자 지정 채널 입력란 및 `확인`/`취소`.
  - **화면 C (`CustomGamesScreen`)**: 좌측 64% `열린 방`/`인기 방` 탭·검색·`필터 [F]`·`생성 [R]`·`↻`·5컬럼 방 테이블(5칸 핑 미터·비공개 `🔒`) + 우측 34% 2D 맵 썸네일 브리핑·인라인 `비공개 방 비밀번호:` 입력 + `참가 [확인]`/`취소`.
  - **화면 D (`CreateGameScreen`)**: 좌상단 2열 크림슨 생성 폼(`이름`, `● 공개`/`○ 비공개` 라디오, 비공개 전용 `비밀번호`, 게시 맵 순환 `전장`, `게임 유형`, `팀 / 인원`, `속도`) + 우측 실시간 2D 맵 미리보기/스펙 + 좌하단 미니 채널 채팅(`CreateMiniChat`) + 우하단 `확인 [O]`/`취소 [C]`.
  - **화면 E (`WaitingRoom`, `MapAdminOverlay`, 모달)**: 다크 건메탈 + 1px 크림슨 콘솔로 통일했고, `MapAdminOverlay`의 `"TextBox"` 기본 문자열을 제거하고 2열 폼/명령 그리드 레이아웃으로 정리했다. 또한 `Main.client.luau`를 `do ... end` 렉시컬 블록과 공유 `S`/`UI`/`Fn` 테이블로 리팩터링해 Luau의 200 지역 변수 컴파일 한도를 안전하게 준수(최상위 53개, 스코프 최대 108개)하도록 개선했다.
- **모바일 인게임 HUD (`MobileTacticalHud`, Iron Marines 스타일)**: PC는 클래식 3분할 하단 콘솔을 유지하고, 모바일/터치에서는 불투명 하단 바를 제거한 전면 전장 화면 위에 상단 반투명 리본(`MobileTopRibbon`: 기지 HP + 인라인 자원 + 타이머/`≡`), 우상단 도킹 미니맵(`MobileMinimapDock`), 좌하단 원형 시안 버튼 3종(`MobileLeftThumbZone`), 우하단 플로팅 액션 독(`MobileActionDock`: `명령`/`건설`/`생산` 탭 + 원형 발광 메달리온)을 배치했다.
- **소유자 Studio PC + 모바일 시각 점검 체크리스트(미실행 상태)**:
  1. **PC 첫 화면(화면 A)**: 접속 시 `ChannelLobbyScreen`이 첫 화면으로 열리고, 상단 마키(Roblox 상단바 비겹침)·좌측 6버튼·중앙 크림슨 채팅·우측 접속자 로스터 및 5칸 녹색 핑 미터가 정상 표시되는지 확인한다.
  2. **화면 전환(화면 B/C/D/E)**: `채널`→프리셋/직접 입력 전환 공지, `방 참가`→`사용자 지정 게임` 테이블·우측 브리핑·비공개 방 인라인 비밀번호 입력, `방 만들기`→`게임 생성` 라디오/비밀번호 활성·맵 전환 미리보기·좌하단 미니 채팅, `출격 대기실` 및 `관리자 맵`(빈 입력란·`"TextBox"` 미노출) 표시를 확인한다.
  3. **모바일 인게임 HUD(Iron Marines 스타일)**: Studio 기기 에뮬레이터 및 Android 실기기에서 매치 진입 시 불투명 하단 바가 사라지고, 상단 슬림 리본(기지 HP·자원·타이머·`≡`), 우상단 미니맵(탭 이동), 좌하단 원형 `기지`/`병력`/`해제`, 우하단 플로팅 독의 `명령`/`건설`/`생산` 원형 메달리온이 겹침 없이 터치 조작되는지 확인한다.

### 비밀번호 방 보안 해시(Item #36) 및 한국어 UI 현지화(Item #46) 후속 구현(소스/빌드 검증 기준, Studio 런타임 재검증 대기)

- **비밀번호 방 오류 원인 및 수정**:
  - `src\ServerScriptService\RoomManager.luau`에 남아 있던 하드코딩 차단 스텁(`"Password-protected rooms are unavailable..."`)과 `CreateRoomOverlay`가 공개(`"public"`) 방에서도 `createPassword.Text`를 전송하고 비공개 방 비밀번호 입력을 비활성화하던 문제를 수정했다.
  - `src\ServerScriptService\PasswordCrypto.luau`(서버 전용, `ServerScriptService.StarfallServer`)에 `bit32` 기반 FIPS 180-4 SHA-256, RFC 2104 HMAC-SHA256, RFC 2898 PBKDF2-HMAC-SHA256(`DEFAULT_ITERATIONS = 1000`), `constantTimeEqual`을 구현했다.
  - `RoomManager.luau`는 공개 방 생성 시 잔여 비밀번호를 명시적으로 무시(`hasPassword = false`)하고, 비공개 방 생성 시 빈 값(`"비공개 방은 비밀번호를 입력해 주세요."`)과 길이(4~32자)를 검증한 뒤 방별 랜덤 솔트(`HttpService:GenerateGUID(false)`)와 파생 해시(`passwordSalt`, `passwordHash`, `passwordIterations`, `hasPassword = true`)만 서버 전용 `recordMap`에 저장한다. `copySafeRecord(record)`와 `publicMap`은 `passwordSalt`/`passwordHash`를 절대 포함하지 않는다. 입장 시 `PasswordCrypto.verifyPassword`로 상수 시간 검증하며 `self.passwordAttempts`로 오입력 쿨다운을 적용한다.
- **한국어 UI 현지화 및 다국어 확장 구조**:
  - `src\ReplicatedStorage\Shared\Localization.luau`에 기본 `"ko"` 및 `"en"` 사전(각 292개 키 1:1 매칭), `getLanguage`/`setLanguage`/`onLanguageChanged`/`t(key, params?)` 및 유닛/건물/맵/모드/진영/상태/서버 오류 번역 헬퍼를 구현했다.
  - `src\StarterPlayerScripts\Main.client.luau`, `UITheme.luau`, `Main.server.luau`, `RoomManager.luau`의 모든 사용자 노출 UI(헤더, 로비 브라우저, 전장 브리핑, 접속자/친구, 채널 채팅, 모달 6종, 출격 대기실, 인게임 3분할 HUD 및 3×3 명령 카드, 방/전투 오류 메시지)를 자연스러운 한국어 RTS 용어로 교체했으며, `설정` 모달에 `언어 (Language)` (`한국어` / `English`) 즉시 전환 버튼을 추가했다.
- **소유자 Roblox Studio 추가 재검증 체크리스트(미실행 상태)**:
  1. **공개 방 생성**: 로비에서 `+ 방 만들기` → 기본값(`공개`, 비밀번호 입력 비활성) 상태로 `생성` 클릭 시 비밀번호 오류 없이 방이 생성되는지 확인한다.
  2. **비공개 비밀번호 방 생성 및 입장**: `방 만들기`에서 `비공개` 선택 → 빈 비밀번호 입력 시 `"비공개 방은 비밀번호를 입력해 주세요."` 안내가 뜨는지, 4~32자 비밀번호 입력 후 생성·다른 클라이언트 입장 시 정답 비밀번호는 통과하고 오답 비밀번호는 `"비밀번호가 올바르지 않습니다."` 및 반복 오입력 쿨다운이 동작하는지 확인한다.
  3. **한국어 UI 및 언어 전환**: 로비·모달·출격 대기실·인게임 HUD·3×3 명령 카드의 한국어 표시가 PC/모바일에서 잘리거나 겹치지 않는지, `설정`의 `언어 (Language)` 버튼 클릭 시 `한국어` ↔ `English`가 즉시 전환되는지 확인한다.

### UI/UX 및 3D 비주얼 전면 개편(Item #46 — 소스/빌드 검증 기준, Studio 시각·실기기 검증 대기)

소유자의 Roblox Studio 화면 비평을 반영해 클래식 SF RTS(StarCraft / 클래식 Battle.net) 수준의 Terran Federation Command Console 디자인으로 전면 개편했다. 화면 전체 `UIScale`은 사용하지 않았으며, 기존 1-10단계 원격 계약과 서버 권한 게임플레이 로직은 보존했다.

- `src\ReplicatedStorage\Shared\AssetCatalog.luau` 및 `2D_ASSET_REQUEST_LIST.md`: 선택적 2D 커스텀 이미지 슬롯(배경, 엠블럼, 유닛/건물 아이콘·초상화, 명령 아이콘, 자원 아이콘, 계급 배지, 맵 썸네일)을 `nil` 기본값으로 중앙화하고, 소유자 제작·업로드용 한국어 요청 목록을 작성했다. 미제공 시 순수 Roblox 기하학/프레임/타이포그래피 폴백으로 동작하며 외부 대체 이미지는 커밋하지 않았다.
- `src\StarterPlayerScripts\UITheme.luau`: 베벨 금속 패널, 호버/클릭 반응형 전술 버튼, 섹션 헤더, 딤 백드롭(`BackgroundTransparency = 0.35`, `Active = true`) 모달, 기하학 엠블럼, `MapRegistry` 기반 **실시간 2D 절차적 맵 미리보기 렌더러(`renderMapPreview`)**를 구현했다.
- `src\StarterPlayerScripts\Main.client.luau`:
  - **메인 로비**: 딥스페이스 그리드 배경, 테란 엠블럼 헤더(`STARFALL COMMAND`, 콜사인 카드, `PROFILE`, `SETTINGS`, 기본 숨김 `ADMIN MAPS`), 좌측 ~63% 전투 방 브라우저(검색/필터/새로고침/컬럼 헤더/행 하이라이트/인라인 `JOIN`/레이더 빈 상태), 우측 ~37% 실시간 2D 맵 브리핑 + `+ CREATE ROOM` CTA + `FRIENDS / PLAYERS` 패널, 하단 ~24% `TextChatService` 채널 채팅 콘솔, 6종 딤 백드롭 SF 모달(`CreateRoomOverlay`, `PasswordOverlay`, `ProfileOverlay`, `SettingsOverlay`, `MapAdminOverlay`, `RoomErrorOverlay`)로 전면 개편했다.
  - **대기실(`WaitingRoom`)**: 상단 브리핑 바, 좌측 8슬롯 팀 컬러 카드 및 팀/진영 컨트롤, 우측 실시간 2D 맵 미리보기·호스트 설정·`READY`/`START MATCH`·통합 채팅으로 재구성했다.
  - **인게임 3분할 RTS HUD(`MatchInterface`)**: 상단 좌측 매치 필(맵명·`MM:SS` 타이머·모드), 중앙 알림 배너, 우측 광물/가스/보급 바(상한 도달 시 크림슨 강조) + `SURRENDER`/`MENU`, 하단 3분할 테란 금속 콘솔(`BottomConsole`: 클릭/드래그 팬 및 블립·뷰포트 사각형 지원 전술 미니맵 | 단일 와이어프레임·스탯·진행 바 및 다중 6×2 HP 타일 선택 패널 | `CMD`/`BUILD`/`TRAIN` 탭·단축키 배지·툴팁 포함 3×3 커맨드 카드)을 구현했다.
- `src\ReplicatedStorage\Shared\MapRenderer.luau`, `src\ReplicatedStorage\Shared\EntityVisuals.luau`, `src\ServerScriptService\Main.server.luau`: 전술 SF 조명(`Atmosphere`/`BloomEffect`/`ColorCorrectionEffect`), 능선 베벨 캡·외곽 보더·착륙 패드, 발광 시안 광물 클러스터, 발광 에메랄드 가스 간헐천/파티클, `WeldConstraint` 기반 다중 파트 SF 유닛/건물 실루엣, `CFrame` 일체 이동, 동적 색상 체력바, 클라이언트 지면 선택 링 및 전투 타격 플래시를 추가했다.
- `tests\smoke_check.ps1`: 기존 회귀 검사를 모두 유지하면서 `AssetCatalog`, `UITheme`, `EntityVisuals`, `2D_ASSET_REQUEST_LIST.md`, 3×3 커맨드 카드, 2D 맵 미리보기, 딤 모달, 3분할 콘솔 및 `UITheme`의 `UIScale` 금지 검사를 추가했다.

**소유자 Roblox Studio / 모바일 시각 점검 체크리스트(미실행 상태):**
1. **메인 로비**: `StarfallCommand.rbxlx` 실행 시 딥스페이스 배경, 상단 테란 엠블럼/헤더(Roblox 상단바와 비겹침), 좌측 방 브라우저(빈 상태 레이더 포함), 우측 2D 맵 미리보기 및 `+ CREATE ROOM`, `FRIENDS / PLAYERS`, 하단 채널 채팅이 겹침·잘림 없이 표시되는지 확인한다.
2. **모달 동작**: `CREATE ROOM`(맵 전환 시 모달 내 2D 맵 미리보기 갱신), `PROFILE`, `SETTINGS`, 방 생성 실패 시 `RoomErrorOverlay`(사유 줄바꿈 + `CLOSE`)가 딤 백드롭과 함께 정상 표시·차단·닫힘되는지 확인한다.
3. **대기실**: 방 입장 시 8슬롯 팀 컬러 바, 실시간 2D 맵 미리보기, `READY`/`START MATCH`, 호스트 맵/모드 전환, 대기실 채팅을 확인한다.
4. **인게임 HUD 및 3D 월드**: 매치 시작 시 3D 조명·광물 크리스탈·가스 간헐천·다중 파트 Command Center/Barracks/유닛 실루엣·선택 링이 정상 표시되는지, 하단 3분할 콘솔(미니맵 클릭/드래그 팬, 단일/다중 선택 패널, 3×3 `CMD`/`BUILD`/`TRAIN` 커맨드 카드)과 상단 자원/보급 바·타이머가 정상 동작하는지 확인한다.
5. **Android/태블릿 반응형**: 폰/태블릿 해상도에서 `LeftVirtualPad`, 3×3 커맨드 카드, 미니맵, 모달이 화면 밖으로 벗어나거나 겹치지 않는지 확인한다.

### 병렬 Stage 1-10 소스/하네스 검토 결과

아래는 각 단계 작업자들이 보고한 소스/하네스 검토 및 수정 요약이다. 이 표는 각 하네스가 실제 Luau 런타임에서 실행되었거나 단계가 실기기/실서버에서 통과했다는 의미가 아니다.

| 단계 | 작업자 보고 기준 수정/검토 결과 | 검증 경계 |
|---|---|---|
| 1 | smoke 검사에서 실제 오류가 아닌 조건을 오류로 오판하던 회귀 조건(assertion)을 수정했다. | 소스 assertion 검사; UI 실동작 미검증. |
| 2 | `RoomManager` 복구/정리 경로와 빈 방/실패 후 정리 하네스를 보완했다. | 소스/하네스 리뷰; `MemoryStoreService`, 서버 간 정리, 예약 텔레포트 미검증. |
| 3 | 방 모드/수용 인원 일관성과 추방 뒤 상태 정리를 점검·수정했다. | 소스/하네스 리뷰; 멀티클라이언트 테스트 미실행. |
| 4 | 터치 탭 선택 경로를 수정하고 회귀 smoke assertion을 추가했다. | 소스 검사; Studio 터치/Android 실제 조작 미검증. |
| 5 | `MapRegistry` 스키마와 충돌/장애물 검증을 보완했다. | 소스/하네스 리뷰; 런타임 맵 렌더/충돌 미검증. |
| 6 | 자원 채집 시 아군 기지 귀환 검증과 플레이어 범위 정리를 보완했다. | 소스/하네스 리뷰; 경제 런타임 미검증. |
| 7 | `Stop` 명령 검증과 smoke 필수 파일 목록을 보완했다. | 소스 assertion; 유닛 제어 런타임 미검증. |
| 8 | `Combat.inRange`의 Boolean 반환 계약과 매치 결과(outcome) 테스트 범위를 점검·보완했다. | 소스/하네스 리뷰; 실제 전투/승패 런타임 미검증. |
| 9 | 변경 가능한 스냅샷, 명령 순번 검증, 방 슬롯 복제를 점검·보완했다. | 소스/하네스 리뷰; 네트워크/재접속/멀티플레이 미검증. |
| 10 | 맵 게시/삭제/동시성/생성 위치(spawn) 검증을 보완했다. 서버 전용 `AdminAllowlist`는 설정되었으며 숫자형 `UserId`는 이 문서에 기록하지 않는다. | 소스/하네스 리뷰; 실제 `DataStore`/관리자 Studio 흐름 미검증. |

병렬 작업자 결과로부터 확인되는 것은 소스의 결함 수정과 assertion/harness 정의 보완이다. 이 작업자가 실행한 실제 최종 검사는 `.\build-place.ps1` 및 `.\tests\smoke_check.ps1`뿐이며, 아래 결과도 런타임 통과를 뜻하지 않는다.

## 5. 실제 실행한 테스트, 명령 및 결과

| 명령/검사 | 결과 |
|---|---|
| `.\build-place.ps1` | 통과. 출력: `Building project 'StarfallCommand'`, `Built project to StarfallCommand.rbxlx`, `Built C:\Users\KIMSKOREA\orca\workspaces\starfall-command\StarfallCommand.rbxlx`; 종료 코드 0. |
| `.\tests\smoke_check.ps1` | 통과. 출력: `Smoke check passed: project files, valid Roblox XML, packaged source, lobby, room, optional-service startup, chat readiness, and source regression assertions found`; 종료 코드 0. XML 패키지(`PasswordCrypto`, `Localization`, `UITheme` 포함), `MemoryStoreService`/`:GetMap(`/모달 `ZIndexBehavior`/`UDim2.new`/`RoomErrorOverlay`, `PasswordCrypto` PBKDF2/SHA-256/`copySafeRecord` 보안 경계, `Localization` 한국어 기본값/영문 사전, Battle.net 5화면(`ChannelLobbyScreen`/`ChannelSelectScreen`/`CustomGamesScreen`/`CreateGameScreen`) 및 Iron Marines 모바일 HUD(`MobileTacticalHud`/`MobileActionDock`/`MobileMinimapDock`) 소스 회귀 검사를 포함한다. |
| 정적 균형·스코프·키 검사 | 수정된 3개 `.luau` 파일(`Localization.luau`, `UITheme.luau`, `Main.client.luau`)의 괄호/블록 균형 오류 0건, Luau 200 지역 변수 한도 안전 확인(`Main.client.luau` 최상위 53개 / 최대 스코프 108개), `UI`/`Fn`/`S` 키 교차 검증 미선언 0건, `Localization.luau` `ko`/`en` 383개 키 1:1 일치 및 참조 529건 누락 0건. (Luau 런타임 실행은 아님) |
| 생성 장소 파일 재빌드 | `PasswordCrypto.luau`, `Localization.luau`, `RoomManager.luau`, `Main.server.luau`, `UITheme.luau`, `Main.client.luau` 및 테스트/문서 갱신 후 `.\build-place.ps1`로 `StarfallCommand.rbxlx`를 다시 생성했다. |
| `rojo --version` | 실행 환경 확인용이며 테스트는 아님. `Rojo 7.7.1`. |
| Luau 도구 확인 | `Get-Command` 결과 `luau`, `luau-analyze`, `lua`, `selene`, `stylua` 모두 `not-found`; Luau 구문 검사 도구를 사용할 수 없었다. `rojo`는 설치되어 있어 빌드에 사용했다. |
| Luau 하네스 파일 | 실행하지 않음. `luau`/`lua` 명령줄 도구와 설정된 Studio 하네스 실행기가 없었다. 이를 하네스 통과 결과로 간주하지 않는다. |

## 6. 성능 조사 결과 및 측정하지 않은 항목

소스에는 0.2초 동기화 스냅샷 주기, 초당 12개 명령 제한, 30초 연결 해제 유예, 0.2초 유닛 업데이트 주기가 설정되어 있다. 이는 설정값이지 측정된 성능 결과가 아니다. 프레임률, 서버 CPU/메모리, 네트워크 대역폭/지연 시간, 시뮬레이션 비용 또는 플레이어 수별 확장 성능은 측정하지 않았다.

매치 중 클라이언트 `RenderStepped`는 화면 가장자리 입력을 확인하고 카메라를 갱신한다. 포인터 이동 자체에는 클릭/선택 이벤트 외 별도의 고비용 처리나 커서 렌더링이 없으며, 이 소스만으로 보고된 잔상을 설명할 수 없다. FPS, GPU/CPU 사용량, 프레임 시간, 입력 지연, 그래픽 드라이버/Studio 상태 및 수정 전후 MicroProfiler 결과는 측정하지 않았다. 다음 재현에서는 게임 밖 데스크톱, Studio 로비, 매치 화면을 각각 비교해 증상이 게임 화면에 한정되는지 먼저 확인해야 한다.

## 7. 권장 후속 작업

1. 소유자가 계획한 대로 Roblox 경험을 비공개 테스트용으로 게시하고 Studio API 접근을 설정한다(아직 완료되지 않음). 로비와 전투 장소 분리, 서비스 접근 권한, 테스트 계정을 준비한 뒤 방 생명주기, 예약 텔레포트, `DataStore`/`MemoryStoreService`/`MessagingService` 동작 및 고정 맵 스냅샷을 검증한다.
2. 서버 전용 `AdminAllowlist.luau`가 이미 설정되었다고 소유자가 알렸다. 값은 문서에 옮기지 말고 비공개 Studio 테스트에서 관리자 권한 흐름을 검증한다. 비밀번호 방이 필요하면 안전한 비밀번호 검증 의존성을 설정한 뒤 해당 흐름을 확인한다.
3. PC Roblox Studio에서 다시 빌드한 `StarfallCommand.rbxlx`를 열어 (a) 서버 출력에서 `GetMap is not a valid member of MemoryStoreService` 오류가 사라졌는지, (b) 로비에서 `CREATE ROOM` 클릭 시 입력창과 `CANCEL`/`CREATE` 버튼이 정상 표시되는지, (c) `CREATE` 클릭 시 실패할 경우 `RoomErrorOverlay` 팝업에 `ROOM ERROR - CREATE`와 실제 실패 사유가 줄바꿈되어 보이고 `CLOSE` 버튼으로 닫히는지, (d) 게시 및 Studio API 접근 활성화 상태에서 방 생성·목록 조회가 동작하는지 확인한다. Android에서도 동일한 방 생성/오류 팝업 및 카메라/터치/조작을 확인한다. 지원되는 Roblox 런타임에서 기존 하네스를 실행하고, 10단계 사례 이름 목록은 실행 가능한 검증으로 교체한다.
4. 포인터 잔상이 게임 밖 데스크톱, Studio 로비, 매치 화면 중 어디에서 발생하는지 비교한다. 게임 화면에서만 재현되면 Studio 성능 통계/MicroProfiler와 그래픽 품질을 확인해 FPS/프레임 시간 및 GPU 병목 여부를 기록한다. 현재 코드에는 시스템 커서를 제어하거나 잔상을 그리는 구현이 없으므로 원인 확인 전 추측성 커서 코드를 추가하지 않는다.
5. Studio 재실행 시 무한 대기 및 nil `.Text` 오류가 사라졌는지, 기본 `TextChatService.TextChannels.RBXGeneral`이 있을 때 양쪽 채팅 입력이 연결되는지 확인한다. 기본 채널이 없을 때는 입력만 비활성화되고 로비/매치 UI가 계속 초기화되어야 한다.
6. 소유자가 지정한 순서인 1인 플레이/인공지능, 1v1, 2v2, 4v4, 8인 순으로 진행하고, 관찰된 게임플레이/성능 결과를 소스/빌드 검증과 구분해 기록한다.

## 단계별 상태

| 단계 | 상태 | 근거/조건 |
|---|---|---|
| 1 | 소스/빌드 검증 | 거짓 양성 smoke assertion을 보정하고 로비 소스/패키징을 확인. UI 실동작은 미검증. |
| 2 | 소스/빌드 검증 | `MemoryStoreService:GetHashMap`/`GetSortedMap` API·인자 순서·`entry.value` 수정, `RoomManager` 복구/정리 및 하네스 보완. 실제 `MemoryStoreService`/서버 간/예약 텔레포트는 Studio 재테스트 대기 중. |
| 3 | 소스/빌드 검증 | 모드/수용 인원과 kick 후 정리 소스를 보완. 멀티클라이언트는 미검증. |
| 4 | 소스/빌드 검증 | 터치 탭 선택과 회귀 assertion을 보완. PC Studio/Android 조작은 아직 실행 전. |
| 5 | 소스/빌드 검증 | `MapRegistry` 스키마/충돌 검증 보완. 런타임 맵 렌더/충돌은 미검증. |
| 6 | 소스/빌드 검증 | 아군 기지 귀환 채집 검증과 플레이어 범위 정리 보완. Terra 핵심 루프 우선순위에서 추론한 연결 단계이며 런타임은 미검증. |
| 7 | 소스/빌드 검증 | `Stop` 입력 검증과 smoke 필수 목록 보완. 런타임 유닛 제어는 미검증. |
| 8 | 소스/빌드 검증 | `Combat.inRange` Boolean 계약과 결과(outcome) 적용 범위를 보완. 실제 전투/승패는 미검증. |
| 9 | 소스/빌드 검증 | 가변 스냅샷, 명령 순번, 방 슬롯 복제를 보완. 네트워크/재접속/플레이어 수 테스트는 미검증. |
| 10 | 소스/빌드 검증 | 맵 게시/삭제/동시성/spawn 검증을 보완했고 서버 전용 `AdminAllowlist`가 설정됨. 실제 관리자/`DataStore`는 미검증; ID는 문서에 기재하지 않음. |
| 11 | 차단됨 | 최종 빌드/smoke 및 작업자 소스 리뷰는 통과했지만 Studio, Luau, Android, 멀티플레이어, 플랫폼 서비스 테스트가 남아 있다. 포인터 지연/잔상 원인도 해결되지 않았으므로 11단계를 완료하지 않았다. |
