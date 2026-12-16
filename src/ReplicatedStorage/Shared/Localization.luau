-- Centralized Localization Module (Default: Korean "ko", Extensible for English "en" / Mixed Mode)
-- Packaged under ReplicatedStorage.Shared for both Server and Client use.

local Localization = {}

Localization.DEFAULT_LANGUAGE = "ko"
Localization.SUPPORTED_LANGUAGES = table.freeze({"ko", "en"})

local currentLanguage = Localization.DEFAULT_LANGUAGE
local listeners: {(string) -> ()} = {}

local DICTIONARIES: {[string]: {[string]: string}} = {
	ko = {
		-- Header & Brand
		["app.title"] = "스타폴 커맨드",
		["app.subtitle"] = "테라 연합 · 섹터 사령부",
		["header.online"] = "온라인",
		["header.profile"] = "프로필",
		["header.settings"] = "설정",
		["header.adminMaps"] = "관리자 맵",
		["header.commanderPrefix"] = "사령관 · @{name}",

		-- Lobby Browser
		["lobby.roomsHeader"] = "활성 게임방 목록",
		["lobby.roomCount"] = "{count}개 방",
		["lobby.searchPlaceholder"] = "방 이름 검색...",
		["lobby.allRooms"] = "전체 방",
		["lobby.emptyOnly"] = "빈 방만",
		["lobby.refresh"] = "새로고침",
		["lobby.colRoomName"] = "방 이름",
		["lobby.colMap"] = "맵",
		["lobby.colMode"] = "모드",
		["lobby.colSlots"] = "인원",
		["lobby.colStatus"] = "상태",
		["lobby.colAction"] = "입장",
		["lobby.emptyTitle"] = "활성화된 게임방이 없습니다",
		["lobby.emptyDesc"] = "새 전장 방을 만들거나 새로고침을 눌러 활성 로비를 확인하세요.",
		["lobby.emptyCreateCta"] = "+ 방 만들기",
		["lobby.hostPrefix"] = "방장: {name}",
		["lobby.unnamedRoom"] = "이름 없는 방",
		["lobby.quickJoin"] = "입장",
		["lobby.locked"] = "비공개",
		["lobby.open"] = "공개",

		-- Lobby Briefing & Actions
		["lobby.briefingHeader"] = "전장 브리핑",
		["lobby.noRoomSelected"] = "선택된 방 없음",
		["lobby.featuredMap"] = "대표 맵",
		["lobby.maxPlayers"] = "최대 인원",
		["lobby.maxPlayersVal"] = "{count}명",
		["lobby.modesLabel"] = "지원 모드",
		["lobby.statusLabel"] = "상태",
		["lobby.selectOrCreate"] = "방을 선택하거나 생성하세요",
		["lobby.joinRoom"] = "방 입장",
		["lobby.selectRoomFirst"] = "방을 선택하세요",
		["lobby.leaveRoom"] = "방 나가기",
		["lobby.createRoom"] = "+ 방 만들기",
		["lobby.detailMap"] = "맵",
		["lobby.detailPlayers"] = "인원",
		["lobby.detailPlayersVal"] = "{occupied} / {max}명",
		["lobby.detailHost"] = "방장",
		["lobby.detailMode"] = "모드",
		["lobby.detailAccess"] = "접근 상태",
		["lobby.cycleHostSettings"] = "방장 설정 순환",

		-- Lobby Social & Chat
		["lobby.socialHeader"] = "접속자 / 친구",
		["lobby.connectedCount"] = "{count}명 접속",
		["lobby.youBadge"] = "나",
		["lobby.chatHeader"] = "채널: 일반 · 테라 사령부 통신망",
		["lobby.chatConnectingBadge"] = "연결 중",
		["lobby.chatConnectedBadge"] = "연결됨",
		["lobby.chatUnavailableBadge"] = "사용 불가",
		["lobby.chatConnectingPlaceholder"] = "로비 채팅 연결 중...",
		["lobby.chatInputPlaceholder"] = "메시지를 입력하세요...",
		["lobby.chatUnavailablePlaceholder"] = "로비 채팅을 사용할 수 없습니다",
		["lobby.chatSend"] = "전송",
		["lobby.chatCommanderFallback"] = "사령관",
		["lobby.chatNetTag"] = "통신망",
		["lobby.relayAlertTitle"] = "사령부 통신 알림",

		-- Modals: Common
		["modal.close"] = "닫기",
		["modal.cancel"] = "취소",
		["modal.done"] = "완료",
		["modal.defaultTitle"] = "사령부 창",

		-- Profile Modal
		["profile.title"] = "프로필",
		["profile.subtitle"] = "@{name} · 테라 연합",
		["profile.rankBadge"] = "섹터 사령관",
		["profile.summary"] = "주력 진영: 테라 연합 (해금됨)\n지휘 권한: 로비 및 예약 전투 작전\n상태: 온라인 — 출격 대기 중",

		-- Settings Modal
		["settings.title"] = "설정",
		["settings.language"] = "언어 (Language)",
		["settings.languageValue"] = "한국어",
		["settings.edgeScroll"] = "PC 화면 가장자리 카메라 이동",
		["settings.combatFx"] = "전투 타격 시각 효과",
		["settings.enabled"] = "켜짐",
		["settings.disabled"] = "꺼짐",
		["settings.controlsHeader"] = "조작 안내",
		["settings.controlsBody"] = "PC: 좌클릭/드래그 선택 · 우클릭 이동/채집/랠리 · Ctrl+1~9 부대 지정 · 1~9 부대 선택(두 번 탭 이동) · Home/F1 본진 · Space 최근 교전 · A 공격 · M 이동 · P 순찰 · H 방어 · S 정지 · G 채집 · B 건설 · T 스팀팩/생산 · O 시즈 모드 · WASD/방향키/휠 카메라\n모바일: 탭 선택 · 1손가락 드래그 이동 · 핀치 확대/축소 · 우하단 전술 독",

		-- Create Room Modal
		["create.title"] = "방 만들기",
		["create.mapPreview"] = "맵 미리보기",
		["create.roomNameLabel"] = "방 이름",
		["create.roomNamePlaceholder"] = "방 이름을 입력하세요...",
		["create.visibilityCapacityLabel"] = "공개 설정 및 최대 인원",
		["create.public"] = "공개",
		["create.private"] = "비공개",
		["create.maxPlayersBtn"] = "최대 {count}인",
		["create.mapModeLabel"] = "맵 및 모드",
		["create.passwordLabel"] = "비밀번호",
		["create.passwordPublicPlaceholder"] = "공개 방에서는 비밀번호가 필요 없습니다",
		["create.passwordPrivatePlaceholder"] = "비밀번호 입력 (4~32자)",
		["create.confirm"] = "생성",

		-- Password Modal
		["password.title"] = "비밀번호 입력",
		["password.placeholder"] = "방 비밀번호를 입력하세요...",
		["password.confirm"] = "입장",

		-- Room Error Modal
		["roomError.title"] = "방 오류",
		["roomError.titleWithAction"] = "방 오류 - {action}",
		["roomError.fallback"] = "방 요청 처리에 실패했습니다 (상세 사유 없음).",
		["roomError.action.Create"] = "방 만들기",
		["roomError.action.Join"] = "방 입장",
		["roomError.action.Leave"] = "방 나가기",
		["roomError.action.Start"] = "경기 시작",
		["roomError.action.UpdateSettings"] = "설정 변경",
		["roomError.action.SetTeam"] = "팀 변경",
		["roomError.action.SetRace"] = "진영 변경",
		["roomError.action.SetReady"] = "준비 상태",
		["roomError.action.Kick"] = "추방",
		["roomError.action.ChangeMap"] = "맵 변경",
		["roomError.action.ChangeMode"] = "모드 변경",
		["roomError.action.Refresh"] = "목록 새로고침",
		["roomError.action.ServerRole"] = "서버 역할",

		-- Admin Map Modal
		["admin.title"] = "관리자 맵 관리",
		["admin.mapIdPlaceholder"] = "맵 ID (예: custom-map-1)",
		["admin.mapNamePlaceholder"] = "맵 표시 이름",
		["admin.mapDescPlaceholder"] = "전술 맵 설명을 입력하세요...",
		["admin.register"] = "맵 등록",
		["admin.rename"] = "이름 변경",
		["admin.description"] = "설명 변경",
		["admin.publish"] = "게시",
		["admin.unpublish"] = "게시 취소",
		["admin.delete"] = "삭제",
		["admin.clone"] = "복제",
		["admin.version"] = "버전 수정",
		["admin.preview"] = "테스트 / 미리보기",
		["admin.setDefault"] = "기본 맵 지정",
		["admin.ready"] = "관리자 명령 대기 중",
		["admin.denied"] = "거부됨: {detail}",
		["admin.loading"] = "사용자 지정 맵 카탈로그 불러오는 중: {detail}",
		["admin.unavailable"] = "사용자 지정 맵 카탈로그 사용 불가: {detail}",
		["admin.complete"] = "작업 완료: {action}",

		-- Waiting Room
		["waiting.title"] = "출격 대기실",
		["waiting.modeMapBadge"] = "모드 {mode}  |  맵 {map}",
		["waiting.raceChoices"] = "테라 연합 (선택 가능)  |  아르카 문명 (잠김)  |  네크라 군단 (잠김)",
		["waiting.team1"] = "팀 1",
		["waiting.team2"] = "팀 2",
		["waiting.team2Cycle"] = "팀 2 / 순환",
		["waiting.selectTerra"] = "테라 연합",
		["waiting.deployStatus"] = "출격 준비: {ready} / {occupied} 완료",
		["waiting.hostMap"] = "맵: {map}",
		["waiting.hostMode"] = "모드: {mode}",
		["waiting.chatConnecting"] = "대기실 채팅 연결 중...",
		["waiting.chatPlaceholder"] = "대기실 메시지를 입력하세요...",
		["waiting.chatUnavailable"] = "대기실 채팅 사용 불가",
		["waiting.leave"] = "방 나가기",
		["waiting.ready"] = "준비",
		["waiting.readyDone"] = "준비 완료 ✓",
		["waiting.startMatch"] = "게임 시작",
		["waiting.launching"] = "출격 중...",
		["waiting.matchStarting"] = "경기 시작 중",
		["waiting.kicked"] = "방에서 추방되었습니다",
		["waiting.hostTag"] = "  ★ 방장",
		["waiting.aiCommander"] = "AI 지휘관",
		["waiting.emptySlot"] = "빈 슬롯",
		["waiting.closedSlot"] = "닫힘",
		["waiting.awaitingSlot"] = "지휘관 대기 중 · 팀 -",
		["waiting.slotSub"] = "{race} · {team}",
		["waiting.teamLabel"] = "팀 {num}",
		["waiting.badgeReady"] = "준비 완료",
		["waiting.badgeStandby"] = "대기",
		["waiting.badgeEmpty"] = "빈 슬롯",
		["waiting.kick"] = "추방",
		["waiting.homeTeam"] = "홈 팀 (팀 1)",
		["waiting.awayTeam"] = "어웨이 팀 (팀 2)",
		["waiting.playersHeader"] = "플레이어",
		["waiting.slotOpen"] = "열림",
		["waiting.slotComputer"] = "컴퓨터 (AI)",
		["waiting.slotClosed"] = "닫힘",
		["waiting.briefGameName"] = "게임 이름",
		["waiting.briefPassword"] = "비밀번호",
		["waiting.briefMapName"] = "지도 이름",
		["waiting.briefGameType"] = "게임 유형",
		["waiting.briefTeams"] = "팀",
		["waiting.briefMapSize"] = "맵 크기",
		["waiting.briefGameSpeed"] = "게임 속도",
		["waiting.briefNone"] = "없음",
		["waiting.recordLine"] = "{name}의 전적: 일반 게임 {wins}승-{losses}패",
		["waiting.slotChangedNotice"] = "슬롯 {slot}: {state}",
		["waiting.lockedFactionHint"] = "아르카 문명/네크라 군단은 추후 업데이트 예정입니다. 현재는 테라 연합만 선택할 수 있습니다.",
		["waiting.switchTeam"] = "팀 전환",
		["waiting.leaveShort"] = "나가기",
		["waiting.startGame"] = "게임 시작",
		["color.blue"] = "파랑",
		["color.red"] = "빨강",
		["color.yellow"] = "노랑",
		["color.green"] = "초록",
		["color.purple"] = "보라",
		["color.cyan"] = "시안",
		["color.orange"] = "주황",
		["color.white"] = "흰색",

		-- Map Preview
		["mapPreview.standby"] = "맵 미리보기 대기 중",
		["mapPreview.meta"] = "{name} · {w}x{l} · 최대 {max}인",

		-- In-Game HUD
		["hud.modePill"] = "테라 연합 · {mode}",
		["hud.commandOnline"] = "테라 사령부 작전 개시",
		["hud.minerals"] = "미네랄",
		["hud.gas"] = "가스",
		["hud.supply"] = "보급",
		["hud.resourceSummary"] = "미네랄 {mineral} | 가스 {gas} | 보급 {supply}/{max}",
		["hud.surrender"] = "항복",
		["hud.menu"] = "메뉴",
		["hud.minimapTitle"] = "전술 미니맵",
		["hud.ping"] = "핑",
		["hud.standbyTitle"] = "선택 정보 · 대기 중",
		["hud.standbyPc"] = "좌클릭/드래그: 유닛 선택 (최대 12) · 우클릭: 이동 / 미네랄 채집\nA: 공격 · S: 정지 · D: 방어 · P: 순찰 · WASD/가장자리: 카메라 이동",
		["hud.standbyTouch"] = "유닛 탭: 선택 · 지면 드래그: 카메라 이동 · 핀치: 확대/축소\n우측 3×3 명령 카드로 이동·건설·생산을 지시하세요",
		["hud.structureTag"] = "테라 연합 · 건물",
		["hud.unitTag"] = "테라 연합 · {unitType} · {armor}",
		["hud.unitTagSimple"] = "테라 연합 · 유닛",
		["hud.statAtk"] = "공격",
		["hud.statArm"] = "방어",
		["hud.statRng"] = "사거리",
		["hud.statSpd"] = "속도",
		["hud.statSup"] = "보급",
		["hud.statCost"] = "비용",
		["hud.statTime"] = "시간",
		["hud.statStatus"] = "상태",
		["hud.statusActive"] = "가동 중",
		["hud.orderBadge"] = "명령: {order}",
		["hud.trainingProgress"] = "유닛 생산 중 ({pct}%) · 대기열 {queue}",
		["hud.buildingProgress"] = "건물 건설 중 ({pct}%)",
		["hud.squadSelected"] = "선택 정보 ({count} / 12) — 타일 클릭 시 개별 선택",
		["hud.phoneHint"] = "탭 선택 / 핀치 확대·축소",
		["hud.tabletHint"] = "터치 선택 + 드래그 이동",
		["hud.pcHint"] = "가장자리 / WASD 카메라 이동",

		-- Command Card
		["cmd.tooltipDefault"] = "명령 카드 · 동작을 선택하세요",
		["cmd.tabCmd"] = "명령",
		["cmd.tabBuild"] = "건설",
		["cmd.tabTrain"] = "생산",
		["cmd.tabCmdTip"] = "전술 명령 (3×3 명령 카드)",
		["cmd.tabBuildTip"] = "테라 연합 건물 건설 (일꾼)",
		["cmd.tabTrainTip"] = "유닛 생산 (커맨드 센터 / 배럭)",
		["cmd.move"] = "이동",
		["cmd.moveActive"] = "이동*",
		["cmd.moveTip"] = "이동 [M] — 목표 지점을 클릭하세요",
		["cmd.stop"] = "정지",
		["cmd.stopTip"] = "정지 [S] — 현재 명령 중단",
		["cmd.defend"] = "방어",
		["cmd.defendTip"] = "방어 [D] — 지정 구역 방어",
		["cmd.attack"] = "공격",
		["cmd.attackActive"] = "공격*",
		["cmd.attackTip"] = "공격 [A] — 대상 또는 지점 공격 이동",
		["cmd.patrol"] = "순찰",
		["cmd.patrolActive"] = "순찰*",
		["cmd.patrolTip"] = "순찰 [P] — 목표 지점을 클릭해 왕복 순찰",
		["cmd.gather"] = "채집",
		["cmd.gatherActive"] = "채집*",
		["cmd.gatherTip"] = "채집 [G] — 미네랄/가스 지대 클릭 채집 (+8)",
		["cmd.worker"] = "일꾼",
		["cmd.workerTip"] = "일꾼 [Q] — 미네랄 50 · 보급 1 · 3초",
		["cmd.build"] = "건설",
		["cmd.buildTip"] = "건설 [B] — 테라 연합 건물 건설 메뉴",
		["cmd.cancel"] = "취소",
		["cmd.cancelTip"] = "취소 [C] — 진행 중인 생산 취소 및 환불",
		["cmd.rally"] = "집결지",
		["cmd.rallyActive"] = "집결지*",
		["cmd.rallyTip"] = "집결지 [R] — 생산된 유닛이 모일 지점이나 자원을 클릭하세요",
		["cmd.buildPlacementHint"] = "{building} 배치 — 좌클릭 건설 · 우클릭/ESC 취소",
		["cmd.buildPlacementInvalid"] = "이 위치에는 건설할 수 없습니다.",
		["cmd.contextStandby"] = "명령 카드 · 대기",
		["cmd.contextStructure"] = "명령 카드 · 건물",
		["cmd.contextUnit"] = "명령 카드 · 유닛",
		["cmd.contextBuild"] = "건물 건설 · 위치 선택",
		["cmd.deploy"] = "배치",
		["cmd.back"] = "뒤로",
		["cmd.buildCcTip"] = "커맨드 센터 — 미네랄 400 · HP 1500 · 보급 +10",
		["cmd.buildBarTip"] = "배럭 — 미네랄 150 · HP 1000 · 병력 생산",
		["cmd.trainWorkerTip"] = "일꾼(SCV) — 미네랄 50 · 보급 1 · HP 60",
		["cmd.trainMarineTip"] = "마린 — 미네랄 50 · 보급 1 · HP 40 · 스팀팩",
		["cmd.trainHeavyTip"] = "중화기 보병 — 미네랄 100 · 가스 25 · 보급 2",
		["cmd.trainReconTip"] = "정찰 차량 — 미네랄 75 · 보급 2",
		["cmd.trainTankTip"] = "시즈 탱크 — 미네랄 150 · 가스 100 · 보급 2 · 시즈 모드",
		["cmd.trainDropshipTip"] = "드랍십 — 미네랄 100 · 가스 100 · 보급 2 · 공중 수송",
		["cmd.trainFighterTip"] = "발키리 — 미네랄 250 · 가스 125 · 보급 3 · 대공 특화",
		["cmd.trainCruiserTip"] = "배틀크루저 — 미네랄 400 · 가스 300 · 보급 6 · HP 500",
		["ability.stimpack"] = "스팀팩",
		["ability.stimpackTip"] = "스팀팩 [T] — HP 10 소모 · 10초간 공속 +50% / 이속 +45%",
		["ability.stimActiveTag"] = "스팀팩 활성",
		["ability.stimpackActivated"] = "스팀팩 가동 ({count}기) — 공속 +50% · 이속 +45%",
		["ability.siegeMode"] = "시즈 모드",
		["ability.tankMode"] = "탱크 모드",
		["ability.siegeModeTip"] = "시즈/탱크 모드 전환 [O] — 고정 사거리 38 · 범위 폭발 피해",
		["ability.siegeToggled"] = "시즈 탱크 모드 전환 ({count}기)",

		-- Match Telemetry & End Modal
		["match.gatheringFeedback"] = "미네랄 8 채집 지시",
		["match.noMineralPatch"] = "주변에 미네랄 지대가 없습니다",
		["match.buildChoice"] = "건설 선택: {building}",
		["match.pingFeedback"] = "전술 미니맵 핑",
		["match.commandRejected"] = "명령이 거부되었습니다",
		["match.mineralsExtracted"] = "미네랄 +{amount} 채집 완료",
		["match.gasExtracted"] = "베스핀 가스 +{amount} 채집 완료",
		["match.rallySet"] = "랠리 포인트 지정 완료",
		["match.controlGroupAssigned"] = "부대 {group} 지정 ({count}기)",
		["match.controlGroupSelected"] = "부대 {group} 선택 ({count}기)",
		["match.controlGroupFocused"] = "부대 {group} 카메라 이동 ({count}기)",
		["match.controlGroupEmpty"] = "부대 {group} 지정 대상이 없습니다",
		["match.cameraToAlert"] = "최근 교전/알림 지점으로 카메라 이동",
		["match.supplyBlockedToast"] = "보급고가 부족합니다! 서플라이 디포를 건설하세요.",
		["match.insufficientMineralsToast"] = "미네랄이 부족합니다.",
		["match.insufficientGasToast"] = "가스가 부족합니다.",
		["match.trainingStarted"] = "유닛 생산 시작 ({seconds}초)",
		["match.productionCancelled"] = "생산 취소 — 자원 환불 완료",
		["match.unitDeployed"] = "유닛 배치 완료: {unit}",
		["match.constructionStarted"] = "건설 시작 ({seconds}초)",
		["match.constructionProgress"] = "건설 진행률 {pct}%",
		["match.constructionCompleted"] = "건물 건설 완료",
		["match.constructionCancelled"] = "건설 취소됨",
		["match.winnerBanner"] = "{winner} 승리",
		["match.combatHits"] = "교전 발생: {count}회 타격",
		["match.completeTitle"] = "경기 종료",
		["match.victory"] = "승리",
		["match.defeat"] = "패배",
		["match.draw"] = "무승부",
		["match.endDetails"] = "진행 시간: {elapsed}\n종료 사유: {reason}",
		["match.dismiss"] = "확인",

		-- Server & Validation Error Messages
		["error.defaultRoomName"] = "스타폴 전장",
		["error.roomNameRequired"] = "방 제목을 입력해 주세요.",
		["error.invalidRoomConfig"] = "방 설정이 올바르지 않습니다.",
		["error.invalidPassword"] = "비밀번호 형식이 올바르지 않습니다.",
		["error.privatePasswordRequired"] = "비공개 방은 비밀번호를 입력해 주세요.",
		["error.passwordLengthRange"] = "비밀번호는 {min}자 이상 {max}자 이하로 입력해 주세요.",
		["error.passwordRequired"] = "비밀번호를 입력해 주세요.",
		["error.passwordIncorrect"] = "비밀번호가 올바르지 않습니다.",
		["error.passwordCooldown"] = "비밀번호 입력 오류가 반복되었습니다. {seconds}초 후 다시 시도해 주세요.",
		["error.passwordRecordCorrupt"] = "방 비밀번호 검증 정보가 손상되었습니다.",
		["error.lobbyOnly"] = "방 관리는 로비 서버에서만 사용할 수 있습니다.",
		["error.roomNotFound"] = "방을 찾을 수 없습니다.",
		["error.invalidRoomId"] = "잘못된 방 ID입니다.",
		["error.alreadyReserved"] = "이미 입장 예약이 진행 중입니다.",
		["error.roomFull"] = "방 정원이 가득 찼습니다.",
		["error.partyNoCapacity"] = "파티 인원이 입장할 남은 슬롯이 부족합니다.",
		["error.roomFullOrReserved"] = "방이 가득 찼거나 이미 예약된 플레이어입니다.",
		["error.transportMissing"] = "예약 전투 서버 전송 정보가 누락되었습니다.",
		["error.reservedServerFailed"] = "예약 서버 생성에 실패했습니다: {detail}",
		["error.reservedServerInvalid"] = "예약 서버 전송 데이터가 올바르지 않습니다.",
		["error.mapModeUnsupported"] = "선택한 맵은 해당 대기실 모드를 지원하지 않습니다.",
		["error.capacityMismatch"] = "최대 인원이 선택한 팀 모드와 일치하지 않습니다.",
		["error.ffaMinimum"] = "개인전(FFA)은 최소 2명 이상이어야 합니다.",
		["error.hostOnlySettings"] = "방장만 방 설정을 변경할 수 있습니다.",
		["error.noSettingsChanged"] = "변경된 방 설정이 없습니다.",
		["error.hostOnlyKick"] = "방장만 플레이어를 추방할 수 있습니다.",
		["error.invalidKickTarget"] = "추방 대상이 올바르지 않습니다.",
		["error.hostOnlyMap"] = "방장만 맵을 변경할 수 있습니다.",
		["error.hostOnlyMode"] = "방장만 모드를 변경할 수 있습니다.",
		["error.invalidMode"] = "올바르지 않은 대기실 모드입니다.",
		["error.pinnedMapUnavailable"] = "고정된 맵 정보를 불러올 수 없습니다.",
		["error.hostOnlyStart"] = "방장만 경기를 시작할 수 있습니다.",
		["error.startPreconditionsFailed"] = "경기 시작 조건을 충족하지 못했습니다.",
		["error.roomInitializing"] = "방 시스템을 초기화하는 중입니다. 잠시 후 다시 시도해 주세요.",
		["error.roomSystemUnavailable"] = "방 시스템을 사용할 수 없습니다: {detail}",
		["error.roomListUnavailable"] = "방 목록을 불러올 수 없습니다: {detail}",
		["error.memoryStoreUnavailable"] = "MemoryStoreService를 사용할 수 없습니다",
		["error.messagingUnavailable"] = "MessagingService를 사용할 수 없습니다",
		["error.studioApiHint"] = "(장소를 게시하고 Game Settings > Security에서 Studio Access to API Services를 활성화하세요)",
		["error.teleportFailed"] = "예약 서버 텔레포트에 실패했습니다: {detail}",
		["error.teleportRecoveryFailed"] = "예약 서버 텔레포트 실패 ({detail}); 슬롯 복구에도 실패했습니다 ({recovery})",
		["error.unknownServer"] = "방 요청 처리 중 알 수 없는 서버 오류가 발생했습니다.",

		-- Battle.net Multi-Screen Navigation & Channel Lobby (Screen A)
		["bnet.subtag"] = "테라 연합 배틀넷",
		["bnet.marquee"] = "스타폴 커맨드 배틀넷에 오신 것을 환영합니다 · 온라인 {online}명 · 진행 중 방 {rooms}개",
		["bnet.channelWelcome1"] = "스타폴 커맨드 배틀넷에 오신 것을 환영합니다!",
		["bnet.channelWelcome2"] = "현재 채널: {channel} · 온라인 플레이어 {online}명",
		["bnet.channelHelpHint"] = "/help 를 입력하면 명령어 목록이 표시됩니다. 좌측 버튼으로 방 참가 및 생성을 진행하세요.",
		["bnet.channelJoinedNotice"] = "{channel} 채널에 참가했습니다.",
		["bnet.helpText"] = "명령 안내: [채널] 채널 이동 · [방 참가] 사용자 지정 게임 · [방 만들기] 새 게임 생성 · [친구] 접속자 목록 · [전적] 사령관 프로필",
		["bnet.whisperHint"] = "{name} 님에게 보낼 귓속말 대상이 지정되었습니다.",
		["bnet.navChannel"] = "채널",
		["bnet.navJoin"] = "방 참가",
		["bnet.navCreate"] = "방 만들기",
		["bnet.navFriends"] = "친구",
		["bnet.navLadder"] = "전적",
		["bnet.navSettings"] = "설정",
		["bnet.navAdmin"] = "관리자 맵",
		["bnet.rosterHeader"] = "{channel} ({count})",
		["bnet.whisperBtn"] = "귓속말",
		["bnet.profileBtn"] = "프로필",
		["bnet.defaultChannel"] = "테라 중앙 채널-1",

		-- Channel Select (Screen B)
		["channel.title"] = "채널 선택",
		["channel.listHeader"] = "채널",
		["channel.prompt"] = "참가하거나 생성할 비공개 채널 이름을 아래에 입력하거나, 좌측 목록에서 선택하세요.",
		["channel.nameLabel"] = "채널 이름:",
		["channel.placeholder"] = "채널 이름을 입력하세요...",
		["channel.confirm"] = "확인",
		["channel.preset.central"] = "테라 중앙 채널-1",
		["channel.preset.beginner"] = "초보 환영",
		["channel.preset.duel"] = "1:1 대전",
		["channel.preset.team"] = "팀전 (2:2~4:4)",
		["channel.preset.custom"] = "커스텀 맵",
		["channel.preset.strategy"] = "전략 토론",

		-- Custom Games / Join Room (Screen C)
		["custom.title"] = "사용자 지정 게임",
		["custom.tabOpen"] = "열린 방",
		["custom.tabPopular"] = "인기 방",
		["custom.searchPlaceholder"] = "🔍 사용자 지정 게임 검색",
		["custom.filterBtn"] = "필터 [F]",
		["custom.filterEmptyActive"] = "빈 방만 [F]",
		["custom.createBtn"] = "생성 [R]",
		["custom.colPlayers"] = "플레이어",
		["custom.colGameName"] = "게임 이름",
		["custom.colGameType"] = "게임 유형",
		["custom.colMapName"] = "지도 이름",
		["custom.colPing"] = "핑",
		["custom.briefGameName"] = "게임 이름:",
		["custom.briefMapName"] = "지도 이름:",
		["custom.briefGameType"] = "게임 유형:",
		["custom.briefPlayers"] = "플레이어:",
		["custom.briefHost"] = "방장:",
		["custom.briefSize"] = "맵 크기:",
		["custom.briefSpeed"] = "속도:",
		["custom.inlinePasswordLabel"] = "비공개 방 비밀번호:",
		["custom.inlinePasswordPlaceholder"] = "비밀번호를 입력하세요...",
		["custom.joinConfirm"] = "참가 [확인]",
		["custom.backCancel"] = "취소",

		-- Create Game Screen (Screen D)
		["create.screenTitle"] = "게임 생성",
		["create.fieldName"] = "이름:",
		["create.fieldVisibility"] = "공개 설정:",
		["create.fieldPassword"] = "비밀번호:",
		["create.fieldMap"] = "전장:",
		["create.fieldGameType"] = "게임 유형:",
		["create.fieldTeamCap"] = "팀 / 인원:",
		["create.fieldSpeed"] = "속도:",
		["create.speedNormal"] = "보통",
		["create.speedFast"] = "빠름",
		["create.speedFastest"] = "가장 빠름",
		["create.mapSize"] = "크기: {w}x{l}",
		["create.recommendedPlayers"] = "권장 플레이어: 1~{max}",
		["create.mapDescDefault"] = "테라 연합 전술 전장 · 데이터 기반 공식 맵",
		["map.lostTemple.name"] = "로스트 템플",
		["map.lostTemple.desc"] = "오리지널 4인 정글 월드 전장 · 12/2/6/8시 고지대 본진, 앞마당·내부 멀티, 4방향 중앙 젤나가 신전, 수로로 격리된 북서/남동 섬 멀티",
		["create.confirmHotkey"] = "확인 [O]",
		["create.cancelHotkey"] = "취소 [C]",
		["create.teamOption"] = "{mode} ({count}인)",
		["create.radioPublic"] = "● 공개",
		["create.radioPublicOff"] = "○ 공개",
		["create.radioPrivate"] = "● 비공개",
		["create.radioPrivateOff"] = "○ 비공개",

		-- Friends Modal & Admin Extra Labels
		["friends.title"] = "친구 / 온라인 플레이어",
		["friends.subtitle"] = "현재 채널 접속자 ({count}명)",
		["admin.fieldMapId"] = "맵 ID",
		["admin.fieldMapName"] = "맵 표시 이름",
		["admin.fieldMapDesc"] = "전술 설명",
		["admin.actionsHeader"] = "관리자 명령",
		["admin.statusHeader"] = "실행 상태",

		-- Mobile Iron Marines Tactical HUD
		["mobile.baseHp"] = "기지",
		["mobile.quickBase"] = "기지",
		["mobile.quickArmy"] = "병력",
		["mobile.quickClear"] = "해제",
		["mobile.noBaseFound"] = "보유한 아군 기지/일꾼이 없습니다",
		["mobile.noArmyFound"] = "선택 가능한 아군 병력이 없습니다",
		["mobile.selectedArmy"] = "전체 병력 {count}기 선택",
		["mobile.focusedBase"] = "아군 기지로 카메라 이동",
		["mobile.selectedCount"] = "선택됨: {name} ({count})",
		["bnet.studioLocalNotice"] = "[Studio 로컬 테스트 모드] 게시 전 로컬 환경에서 방 생성·대기실·솔로/AI 전투를 바로 테스트할 수 있습니다.",

		-- StarCraft In-Game Console & Surrender Result
		["hud.homeBase"] = "기지",
		["hud.rankLabel"] = "계급: {rank}",
		["hud.killsLabel"] = "처치: {kills}",
		["hud.rankPrivate"] = "이병",
		["hud.rankSergeant"] = "병장",
		["hud.rankCaptain"] = "대위",
		["hud.rankCommander"] = "사령관",
		["cmd.buildDepotTip"] = "서플라이 디포 — 미네랄 100 · 보급 +8",
		["match.defeatSurrendered"] = "패배 - 항복함",
		["match.returnToLobby"] = "로비로 돌아가기",
		["match.surrenderRequested"] = "항복 신호 전송 중...",
		["match.endStats"] = "진행 시간: {elapsed}\n종료 사유: {reason}\n잔여 미네랄: {minerals} · 잔여 가스: {gas}",
		["inGameMenu.title"] = "게임 메뉴",
		["inGameMenu.resume"] = "게임 계속하기",
		["inGameMenu.exitToLobby"] = "로비로 나가기",
		["create.statusHeader"] = "방 생성 상태 및 안내",
		["create.statusSummary"] = "현재 설정 · 전장: {map} · 유형: {mode} · 팀: {team} · 공개: {privacy} · 속도: {speed}",
		["create.statusTip"] = "팁: 방을 생성하면 출격 대기실로 입장하며, 대기실에서 AI 지휘관과 색상을 설정할 수 있습니다.",
		["waiting.enteredNotice"] = "출격 대기실에 입장했습니다: {room}",
		["profile.recordLine"] = "일반 게임 전적: {wins}승 {losses}패",
		["build.statusValid"] = "건설 가능 (클릭)",
		["build.statusInsufficientMinerals"] = "미네랄 부족 ({have}/{need})",
		["build.statusTerrainBlocked"] = "건설 불가 지형 (절벽·수면·경사로)",
		["build.statusOccupied"] = "다른 건물·자원과 겹침",
		["build.statusOutOfBounds"] = "맵 범위 밖",
		["build.toastInsufficientMinerals"] = "미네랄 부족 ({have}/{need}) — 광물을 더 채집하세요.",
		["build.toastTerrainBlocked"] = "건설 불가 지형 (절벽·수면·경사로) — 평탄한 지면에 배치하세요.",
		["build.toastOccupied"] = "다른 건물·자원과 겹침 — 빈 공간에 배치하세요.",
		["build.toastOutOfBounds"] = "맵 범위 밖 — 전장 안쪽에 배치하세요.",
	},
	en = {
		-- Header & Brand
		["app.title"] = "STARFALL COMMAND",
		["app.subtitle"] = "TERRAN FEDERATION · SECTOR COMMAND",
		["header.online"] = "ONLINE",
		["header.profile"] = "PROFILE",
		["header.settings"] = "SETTINGS",
		["header.adminMaps"] = "ADMIN MAPS",
		["header.commanderPrefix"] = "CMDR · @{name}",

		-- Lobby Browser
		["lobby.roomsHeader"] = "GAME ROOMS · BATTLE BROWSER",
		["lobby.roomCount"] = "{count} ROOMS",
		["lobby.searchPlaceholder"] = "SEARCH ROOM NAME OR MAP...",
		["lobby.allRooms"] = "ALL ROOMS",
		["lobby.emptyOnly"] = "EMPTY ONLY",
		["lobby.refresh"] = "REFRESH",
		["lobby.colRoomName"] = "ROOM NAME",
		["lobby.colMap"] = "MAP",
		["lobby.colMode"] = "MODE",
		["lobby.colSlots"] = "SLOTS",
		["lobby.colStatus"] = "STATUS",
		["lobby.colAction"] = "ACTION",
		["lobby.emptyTitle"] = "NO ACTIVE BATTLE ROOMS DETECTED",
		["lobby.emptyDesc"] = "Deploy a new Terran Sector battle room or refresh the command relay to scan for active lobbies.",
		["lobby.emptyCreateCta"] = "+ CREATE ROOM",
		["lobby.hostPrefix"] = "HOST: {name}",
		["lobby.unnamedRoom"] = "Unnamed Room",
		["lobby.quickJoin"] = "JOIN",
		["lobby.locked"] = "LOCK",
		["lobby.open"] = "OPEN",

		-- Lobby Briefing & Actions
		["lobby.briefingHeader"] = "TACTICAL BRIEFING",
		["lobby.noRoomSelected"] = "NO ROOM SELECTED",
		["lobby.featuredMap"] = "FEATURED MAP",
		["lobby.maxPlayers"] = "MAX PLAYERS",
		["lobby.maxPlayersVal"] = "{count} COMMANDERS",
		["lobby.modesLabel"] = "MODES",
		["lobby.statusLabel"] = "STATUS",
		["lobby.selectOrCreate"] = "SELECT OR CREATE ROOM",
		["lobby.joinRoom"] = "JOIN ROOM",
		["lobby.selectRoomFirst"] = "SELECT A ROOM",
		["lobby.leaveRoom"] = "LEAVE ROOM",
		["lobby.createRoom"] = "+ CREATE ROOM",
		["lobby.detailMap"] = "MAP",
		["lobby.detailPlayers"] = "PLAYERS",
		["lobby.detailPlayersVal"] = "{occupied} / {max} SLOTS",
		["lobby.detailHost"] = "HOST",
		["lobby.detailMode"] = "MODE",
		["lobby.detailAccess"] = "ACCESS",
		["lobby.cycleHostSettings"] = "CYCLE HOST SETTINGS",

		-- Lobby Social & Chat
		["lobby.socialHeader"] = "FRIENDS / PLAYERS",
		["lobby.connectedCount"] = "{count} CONNECTED",
		["lobby.youBadge"] = "YOU",
		["lobby.chatHeader"] = "CHANNEL: GENERAL · TERRAN COMMAND NET",
		["lobby.chatConnectingBadge"] = "CONNECTING",
		["lobby.chatConnectedBadge"] = "CONNECTED",
		["lobby.chatUnavailableBadge"] = "UNAVAILABLE",
		["lobby.chatConnectingPlaceholder"] = "Lobby chat connecting...",
		["lobby.chatInputPlaceholder"] = "Transmit message to Terran Command Net...",
		["lobby.chatUnavailablePlaceholder"] = "Lobby chat unavailable",
		["lobby.chatSend"] = "SEND",
		["lobby.chatCommanderFallback"] = "Commander",
		["lobby.chatNetTag"] = "NET",
		["lobby.relayAlertTitle"] = "COMMAND RELAY ALERT",

		-- Modals: Common
		["modal.close"] = "CLOSE",
		["modal.cancel"] = "CANCEL",
		["modal.done"] = "DONE",
		["modal.defaultTitle"] = "COMMAND DIALOG",

		-- Profile Modal
		["profile.title"] = "COMMANDER PROFILE",
		["profile.subtitle"] = "@{name} · TERRAN FEDERATION",
		["profile.rankBadge"] = "SECTOR COMMANDER",
		["profile.summary"] = "PRIMARY FACTION: Terra Federation (Unlocked)\nCOMMAND CLEARANCE: Lobby & Reserved Battle Operations\nSTATUS: Online — Ready for Deployment",

		-- Settings Modal
		["settings.title"] = "SETTINGS",
		["settings.language"] = "LANGUAGE (언어)",
		["settings.languageValue"] = "English",
		["settings.edgeScroll"] = "PC SCREEN-EDGE CAMERA PAN",
		["settings.combatFx"] = "COMBAT IMPACT VISUAL FX",
		["settings.enabled"] = "ENABLED",
		["settings.disabled"] = "DISABLED",
		["settings.controlsHeader"] = "TACTICAL CONTROLS REFERENCE",
		["settings.controlsBody"] = "PC: LMB Click/Drag Select · RMB Move/Gather/Rally · Ctrl+1-9 Assign Group · 1-9 Recall (Double-Tap Focus) · Home/F1 Base · Space Alert · A Attack · M Move · P Patrol · H Hold · S Stop · G Gather · B Build · T Stimpack/Train · O Siege Mode · WASD/Arrows/Wheel Camera\nMOBILE: Tap Select · 1-Finger Drag Pan · Pinch Zoom · Bottom-Right Tactical Action Dock",

		-- Create Room Modal
		["create.title"] = "CREATE ROOM",
		["create.mapPreview"] = "MAP PREVIEW",
		["create.roomNameLabel"] = "ROOM CALLSIGN",
		["create.roomNamePlaceholder"] = "ENTER BATTLE ROOM NAME...",
		["create.visibilityCapacityLabel"] = "VISIBILITY & CAPACITY",
		["create.public"] = "PUBLIC",
		["create.private"] = "PRIVATE",
		["create.maxPlayersBtn"] = "MAX {count}",
		["create.mapModeLabel"] = "MAP & MODE",
		["create.passwordLabel"] = "PASSWORD",
		["create.passwordPublicPlaceholder"] = "NO PASSWORD NEEDED FOR PUBLIC ROOM",
		["create.passwordPrivatePlaceholder"] = "ENTER PASSWORD (4-32 CHARS)",
		["create.confirm"] = "CREATE",

		-- Password Modal
		["password.title"] = "ROOM PASSWORD",
		["password.placeholder"] = "ENTER ROOM ACCESS PASSWORD...",
		["password.confirm"] = "JOIN",

		-- Room Error Modal
		["roomError.title"] = "ROOM ERROR",
		["roomError.titleWithAction"] = "ROOM ERROR - {action}",
		["roomError.fallback"] = "Room request failed (no additional error detail provided).",
		["roomError.action.Create"] = "CREATE",
		["roomError.action.Join"] = "JOIN",
		["roomError.action.Leave"] = "LEAVE",
		["roomError.action.Start"] = "START",
		["roomError.action.UpdateSettings"] = "SETTINGS",
		["roomError.action.SetTeam"] = "TEAM",
		["roomError.action.SetRace"] = "RACE",
		["roomError.action.SetReady"] = "READY",
		["roomError.action.Kick"] = "KICK",
		["roomError.action.ChangeMap"] = "MAP",
		["roomError.action.ChangeMode"] = "MODE",
		["roomError.action.Refresh"] = "REFRESH",
		["roomError.action.ServerRole"] = "ROLE",

		-- Admin Map Modal
		["admin.title"] = "ADMIN MAP MANAGEMENT",
		["admin.mapIdPlaceholder"] = "MAP ID (e.g. custom-map-1)",
		["admin.mapNamePlaceholder"] = "MAP DISPLAY NAME",
		["admin.mapDescPlaceholder"] = "TACTICAL MAP DESCRIPTION",
		["admin.register"] = "REGISTER",
		["admin.rename"] = "RENAME",
		["admin.description"] = "DESCRIPTION",
		["admin.publish"] = "PUBLISH",
		["admin.unpublish"] = "UNPUBLISH",
		["admin.delete"] = "DELETE",
		["admin.clone"] = "CLONE",
		["admin.version"] = "VERSION / EDIT",
		["admin.preview"] = "TEST / PREVIEW",
		["admin.setDefault"] = "CHOOSE DEFAULT",
		["admin.ready"] = "READY FOR ADMINISTRATOR COMMANDS",
		["admin.denied"] = "DENIED: {detail}",
		["admin.loading"] = "CUSTOM MAP CATALOG LOADING: {detail}",
		["admin.unavailable"] = "CUSTOM MAP CATALOG UNAVAILABLE: {detail}",
		["admin.complete"] = "ACTION COMPLETE: {action}",

		-- Waiting Room
		["waiting.title"] = "MATCH WAITING ROOM",
		["waiting.modeMapBadge"] = "MODE {mode}  |  MAP {map}",
		["waiting.raceChoices"] = "Terra Federation (UNLOCKED)  |  Arca Civilization (LOCKED)  |  Nekra Legion (LOCKED)",
		["waiting.team1"] = "TEAM 1",
		["waiting.team2"] = "TEAM 2",
		["waiting.team2Cycle"] = "TEAM 2 / CYCLE",
		["waiting.selectTerra"] = "TERRA FEDERATION",
		["waiting.deployStatus"] = "DEPLOYMENT STATUS: {ready} / {occupied} READY",
		["waiting.hostMap"] = "MAP: {map}",
		["waiting.hostMode"] = "MODE: {mode}",
		["waiting.chatConnecting"] = "WAITING ROOM CHAT CONNECTING...",
		["waiting.chatPlaceholder"] = "WAITING ROOM CHAT",
		["waiting.chatUnavailable"] = "WAITING ROOM CHAT UNAVAILABLE",
		["waiting.leave"] = "LEAVE ROOM",
		["waiting.ready"] = "READY",
		["waiting.readyDone"] = "READY ✓",
		["waiting.startMatch"] = "START MATCH",
		["waiting.launching"] = "LAUNCHING...",
		["waiting.matchStarting"] = "MATCH STARTING",
		["waiting.kicked"] = "KICKED FROM ROOM",
		["waiting.hostTag"] = "  ★ HOST",
		["waiting.aiCommander"] = "AI Commander",
		["waiting.emptySlot"] = "OPEN SLOT",
		["waiting.closedSlot"] = "CLOSED",
		["waiting.awaitingSlot"] = "AWAITING COMMANDER · TEAM -",
		["waiting.slotSub"] = "{race} · {team}",
		["waiting.teamLabel"] = "TEAM {num}",
		["waiting.badgeReady"] = "READY",
		["waiting.badgeStandby"] = "STANDBY",
		["waiting.badgeEmpty"] = "OPEN",
		["waiting.kick"] = "KICK",
		["waiting.homeTeam"] = "Home Team (Team 1)",
		["waiting.awayTeam"] = "Away Team (Team 2)",
		["waiting.playersHeader"] = "Players",
		["waiting.slotOpen"] = "Open",
		["waiting.slotComputer"] = "Computer (AI)",
		["waiting.slotClosed"] = "Closed",
		["waiting.briefGameName"] = "Game Name",
		["waiting.briefPassword"] = "Game Password",
		["waiting.briefMapName"] = "Map Name",
		["waiting.briefGameType"] = "Game Type",
		["waiting.briefTeams"] = "Teams",
		["waiting.briefMapSize"] = "Map Size",
		["waiting.briefGameSpeed"] = "Game Speed",
		["waiting.briefNone"] = "None",
		["waiting.recordLine"] = "{name}'s record: Normal games {wins}-{losses}",
		["waiting.slotChangedNotice"] = "Slot {slot}: {state}",
		["waiting.lockedFactionHint"] = "Arca Civilization and Nekra Legion are locked for future updates. Only Terra Federation is selectable.",
		["waiting.switchTeam"] = "Switch Team",
		["waiting.leaveShort"] = "Leave",
		["waiting.startGame"] = "Start Game",
		["color.blue"] = "Blue",
		["color.red"] = "Red",
		["color.yellow"] = "Yellow",
		["color.green"] = "Green",
		["color.purple"] = "Purple",
		["color.cyan"] = "Cyan",
		["color.orange"] = "Orange",
		["color.white"] = "White",

		-- Map Preview
		["mapPreview.standby"] = "TACTICAL MAP DATA STANDBY",
		["mapPreview.meta"] = "{name} · {w}x{l} · {max}P",

		-- In-Game HUD
		["hud.modePill"] = "TERRAN FEDERATION · {mode}",
		["hud.commandOnline"] = "TERRAN COMMAND ONLINE",
		["hud.minerals"] = "MINERALS",
		["hud.gas"] = "GAS",
		["hud.supply"] = "SUPPLY",
		["hud.resourceSummary"] = "MINERAL {mineral} | GAS {gas} | SUPPLY {supply}/{max}",
		["hud.surrender"] = "SURRENDER",
		["hud.menu"] = "MENU",
		["hud.minimapTitle"] = "SECTOR RADAR",
		["hud.ping"] = "PING",
		["hud.standbyTitle"] = "TERRAN COMMAND CONSOLE · STANDBY",
		["hud.standbyPc"] = "LMB CLICK/DRAG: SELECT UNITS (MAX 12) · RMB: MOVE / GATHER MINERALS\nA: ATTACK-MOVE · S: STOP · D: DEFEND · P: PATROL · WASD/EDGE: PAN",
		["hud.standbyTouch"] = "TAP UNIT: SELECT · DRAG GROUND: PAN CAMERA · PINCH: ZOOM\nUSE THE 3x3 COMMAND CARD ON THE RIGHT TO ISSUE ORDERS, BUILD & TRAIN",
		["hud.structureTag"] = "TERRAN FEDERATION · STRUCTURE",
		["hud.unitTag"] = "TERRAN FEDERATION · {unitType} · {armor}",
		["hud.unitTagSimple"] = "TERRAN FEDERATION · UNIT",
		["hud.statAtk"] = "ATK",
		["hud.statArm"] = "ARM",
		["hud.statRng"] = "RNG",
		["hud.statSpd"] = "SPD",
		["hud.statSup"] = "SUP",
		["hud.statCost"] = "COST",
		["hud.statTime"] = "TIME",
		["hud.statStatus"] = "STATUS",
		["hud.statusActive"] = "ACTIVE",
		["hud.orderBadge"] = "ORDER: {order}",
		["hud.trainingProgress"] = "TRAINING UNIT ({pct}%) · QUEUE {queue}",
		["hud.buildingProgress"] = "CONSTRUCTING STRUCTURE ({pct}%)",
		["hud.squadSelected"] = "SQUAD SELECTED ({count} / 12) — CLICK TILE TO FOCUS",
		["hud.phoneHint"] = "TAP SELECT / PINCH ZOOM",
		["hud.tabletHint"] = "TOUCH SELECT + PAN",
		["hud.pcHint"] = "EDGE / WASD CAMERA",

		-- Command Card
		["cmd.tooltipDefault"] = "CMD GRID · SELECT ACTION",
		["cmd.tabCmd"] = "CMD",
		["cmd.tabBuild"] = "BUILD",
		["cmd.tabTrain"] = "TRAIN",
		["cmd.tabCmdTip"] = "TACTICAL ORDERS (3x3 CARD)",
		["cmd.tabBuildTip"] = "TERRAN STRUCTURES (WORKER)",
		["cmd.tabTrainTip"] = "BARRACKS & WORKER PRODUCTION",
		["cmd.move"] = "MOVE",
		["cmd.moveActive"] = "MOVE*",
		["cmd.moveTip"] = "MOVE [M] — CLICK TARGET LOCATION",
		["cmd.stop"] = "STOP",
		["cmd.stopTip"] = "STOP [S] — HALT CURRENT ORDERS",
		["cmd.defend"] = "DEFEND",
		["cmd.defendTip"] = "DEFEND [D] — HOLD SECTOR POSITION",
		["cmd.attack"] = "ATTACK",
		["cmd.attackActive"] = "ATTACK*",
		["cmd.attackTip"] = "ATTACK [A] — ENGAGE TARGET / AREA",
		["cmd.patrol"] = "PATROL",
		["cmd.patrolActive"] = "PATROL*",
		["cmd.patrolTip"] = "PATROL [P] — CLICK DESTINATION TO SWEEP",
		["cmd.gather"] = "GATHER",
		["cmd.gatherActive"] = "GATHER*",
		["cmd.gatherTip"] = "GATHER [G] — CLICK MINERAL/GAS NODE (+8)",
		["cmd.worker"] = "WORKER",
		["cmd.workerTip"] = "WORKER [Q] — 50 MIN · 1 SUP · 3S",
		["cmd.build"] = "BUILD",
		["cmd.buildTip"] = "BUILD [B] — OPEN TERRAN BUILD MENU",
		["cmd.cancel"] = "CANCEL",
		["cmd.cancelTip"] = "CANCEL [C] — REFUND ACTIVE QUEUE",
		["cmd.rally"] = "RALLY",
		["cmd.rallyActive"] = "RALLY*",
		["cmd.rallyTip"] = "RALLY [R] — CLICK DESTINATION OR RESOURCE NODE",
		["cmd.buildPlacementHint"] = "PLACE {building} — LMB BUILD · RMB/ESC CANCEL",
		["cmd.buildPlacementInvalid"] = "Cannot place structure at this location.",
		["cmd.contextStandby"] = "COMMAND · STANDBY",
		["cmd.contextStructure"] = "COMMAND · STRUCTURE",
		["cmd.contextUnit"] = "COMMAND · UNIT",
		["cmd.contextBuild"] = "BUILD · SELECT SITE",
		["cmd.deploy"] = "DEPLOY",
		["cmd.back"] = "BACK",
		["cmd.buildCcTip"] = "COMMAND CENTER — 400 MIN · 1500 HP · +10 SUP",
		["cmd.buildBarTip"] = "BARRACKS — 150 MIN · 1000 HP · TRAINS UNITS",
		["cmd.trainWorkerTip"] = "SCV WORKER — 50 MIN · 1 SUP · 60 HP",
		["cmd.trainMarineTip"] = "MARINE — 50 MIN · 1 SUP · 40 HP · STIMPACK",
		["cmd.trainHeavyTip"] = "HEAVY INF — 100 MIN · 25 GAS · 2 SUP",
		["cmd.trainReconTip"] = "RECON VEH — 75 MIN · 2 SUP",
		["cmd.trainTankTip"] = "SIEGE TANK — 150 MIN · 100 GAS · 2 SUP · SIEGE",
		["cmd.trainDropshipTip"] = "DROPSHIP — 100 MIN · 100 GAS · 2 SUP · AIR",
		["cmd.trainFighterTip"] = "VALKYRIE — 250 MIN · 125 GAS · 3 SUP · ANTI-AIR",
		["cmd.trainCruiserTip"] = "BATTLECRUISER — 400 MIN · 300 GAS · 6 SUP · 500 HP",
		["ability.stimpack"] = "STIM",
		["ability.stimpackTip"] = "STIMPACK [T] — -10 HP · +50% FIRE RATE & +45% SPEED (10S)",
		["ability.stimActiveTag"] = "STIM ACTIVE",
		["ability.stimpackActivated"] = "STIMPACK ENGAGED ({count}) — +50% ROF · +45% SPD",
		["ability.siegeMode"] = "SIEGE",
		["ability.tankMode"] = "TANK",
		["ability.siegeModeTip"] = "SIEGE / TANK MODE [O] — 38 RANGE · AOE SPLASH",
		["ability.siegeToggled"] = "SIEGE TANK MODE SWITCHED ({count})",

		-- Match Telemetry & End Modal
		["match.gatheringFeedback"] = "GATHERING 8 MINERALS",
		["match.noMineralPatch"] = "NO MINERAL PATCH FOUND",
		["match.buildChoice"] = "BUILD CHOICE: {building}",
		["match.pingFeedback"] = "TACTICAL CAMERA PING",
		["match.commandRejected"] = "COMMAND REJECTED",
		["match.mineralsExtracted"] = "+{amount} MINERALS EXTRACTED",
		["match.gasExtracted"] = "+{amount} VESPENE GAS EXTRACTED",
		["match.rallySet"] = "RALLY POINT SET",
		["match.controlGroupAssigned"] = "CONTROL GROUP {group} ASSIGNED ({count})",
		["match.controlGroupSelected"] = "CONTROL GROUP {group} SELECTED ({count})",
		["match.controlGroupFocused"] = "CAMERA FOCUSED ON GROUP {group} ({count})",
		["match.controlGroupEmpty"] = "NO UNITS SELECTED FOR GROUP {group}",
		["match.cameraToAlert"] = "CAMERA SNAPPED TO LAST ALERT",
		["match.supplyBlockedToast"] = "SUPPLY BLOCKED! BUILD ADDITIONAL SUPPLY DEPOTS.",
		["match.insufficientMineralsToast"] = "NOT ENOUGH MINERALS.",
		["match.insufficientGasToast"] = "NOT ENOUGH VESPENE GAS.",
		["match.trainingStarted"] = "TRAINING STARTED ({seconds}S)",
		["match.productionCancelled"] = "PRODUCTION CANCELLED — REFUNDED",
		["match.unitDeployed"] = "UNIT DEPLOYED: {unit}",
		["match.constructionStarted"] = "CONSTRUCTION STARTED ({seconds}S)",
		["match.constructionProgress"] = "CONSTRUCTION {pct}%",
		["match.constructionCompleted"] = "STRUCTURE CONSTRUCTION COMPLETE",
		["match.constructionCancelled"] = "CONSTRUCTION CANCELLED",
		["match.winnerBanner"] = "{winner} WINS",
		["match.combatHits"] = "COMBAT: {count} HITS",
		["match.completeTitle"] = "MATCH COMPLETE",
		["match.victory"] = "VICTORY",
		["match.defeat"] = "DEFEAT",
		["match.draw"] = "DRAW",
		["match.endDetails"] = "MISSION TIME: {elapsed}\nSTATUS: {reason}",
		["match.dismiss"] = "DISMISS",

		-- Server & Validation Error Messages
		["error.defaultRoomName"] = "Starfall Room",
		["error.roomNameRequired"] = "Please enter a room name.",
		["error.invalidRoomConfig"] = "Invalid room configuration",
		["error.invalidPassword"] = "Invalid password",
		["error.privatePasswordRequired"] = "Private rooms require a password.",
		["error.passwordLengthRange"] = "Password must be between {min} and {max} characters.",
		["error.passwordRequired"] = "Please enter the room password.",
		["error.passwordIncorrect"] = "Incorrect room password.",
		["error.passwordCooldown"] = "Too many wrong password attempts. Try again in {seconds}s.",
		["error.passwordRecordCorrupt"] = "Room password verification data is invalid.",
		["error.lobbyOnly"] = "Room management is restricted to lobby/public servers",
		["error.roomNotFound"] = "Room not found",
		["error.invalidRoomId"] = "Invalid room id",
		["error.alreadyReserved"] = "Player already has a pending reservation",
		["error.roomFull"] = "Room is full",
		["error.partyNoCapacity"] = "Room has no capacity for the party",
		["error.roomFullOrReserved"] = "Room became full or player was already reserved",
		["error.transportMissing"] = "Reserved server transport is missing",
		["error.reservedServerFailed"] = "Reserved server creation failed: {detail}",
		["error.reservedServerInvalid"] = "Reserved server creation returned invalid transport data",
		["error.mapModeUnsupported"] = "Map does not support the selected waiting-room mode",
		["error.capacityMismatch"] = "Room capacity does not match the selected team mode",
		["error.ffaMinimum"] = "Free-for-all requires at least two players",
		["error.hostOnlySettings"] = "Only the host can change room settings",
		["error.noSettingsChanged"] = "No authorized settings changed",
		["error.hostOnlyKick"] = "Only the host can kick players",
		["error.invalidKickTarget"] = "Invalid kick target",
		["error.hostOnlyMap"] = "Only the host can change the map",
		["error.hostOnlyMode"] = "Only the host can change the mode",
		["error.invalidMode"] = "Invalid waiting-room mode",
		["error.pinnedMapUnavailable"] = "Pinned map is unavailable",
		["error.hostOnlyStart"] = "Only the host can start the match",
		["error.startPreconditionsFailed"] = "Match start preconditions failed",
		["error.roomInitializing"] = "Room system is still initializing. Please try again in a moment.",
		["error.roomSystemUnavailable"] = "Room system unavailable: {detail}",
		["error.roomListUnavailable"] = "Room list unavailable: {detail}",
		["error.memoryStoreUnavailable"] = "MemoryStore unavailable",
		["error.messagingUnavailable"] = "MessagingService unavailable",
		["error.studioApiHint"] = "(Publish the place and enable Studio Access to API Services in Game Settings > Security)",
		["error.teleportFailed"] = "Teleport failed: {detail}",
		["error.teleportRecoveryFailed"] = "Teleport failed: {detail}; reservation recovery failed: {recovery}",
		["error.unknownServer"] = "Room request failed (unknown server error)",

		-- Battle.net Multi-Screen Navigation & Channel Lobby (Screen A)
		["bnet.subtag"] = "TERRA FEDERATION BATTLE.NET",
		["bnet.marquee"] = "Welcome to Starfall Command Battle.net · {online} Online · {rooms} Active Games",
		["bnet.channelWelcome1"] = "Welcome to Starfall Command Battle.net!",
		["bnet.channelWelcome2"] = "Current Channel: {channel} · {online} players online",
		["bnet.channelHelpHint"] = "Type /help for command list. Use the left buttons to Join or Create a game.",
		["bnet.channelJoinedNotice"] = "Joined channel: {channel}.",
		["bnet.helpText"] = "Commands: [Channel] Switch channel · [Join] Custom Games · [Create] New Game · [Friends] Online Roster · [Ladder] Profile",
		["bnet.whisperHint"] = "Whisper target set to {name}.",
		["bnet.navChannel"] = "Channel",
		["bnet.navJoin"] = "Join",
		["bnet.navCreate"] = "Create",
		["bnet.navFriends"] = "Friends",
		["bnet.navLadder"] = "Ladder",
		["bnet.navSettings"] = "Settings",
		["bnet.navAdmin"] = "Admin Maps",
		["bnet.rosterHeader"] = "{channel} ({count})",
		["bnet.whisperBtn"] = "Whisper",
		["bnet.profileBtn"] = "Profile",
		["bnet.defaultChannel"] = "Terra Central-1",

		-- Channel Select (Screen B)
		["channel.title"] = "Select Channel",
		["channel.listHeader"] = "Channels",
		["channel.prompt"] = "To join or create a Private Channel, enter a name below or select from the list.",
		["channel.nameLabel"] = "Channel:",
		["channel.placeholder"] = "Enter channel name...",
		["channel.confirm"] = "OK",
		["channel.preset.central"] = "Terra Central-1",
		["channel.preset.beginner"] = "Newbie Welcome",
		["channel.preset.duel"] = "1v1 Melee",
		["channel.preset.team"] = "Team Games (2v2-4v4)",
		["channel.preset.custom"] = "Custom Maps",
		["channel.preset.strategy"] = "Strategy Talk",

		-- Custom Games / Join Room (Screen C)
		["custom.title"] = "Custom Games",
		["custom.tabOpen"] = "Open Games",
		["custom.tabPopular"] = "Popular Games",
		["custom.searchPlaceholder"] = "🔍 Search Custom Games",
		["custom.filterBtn"] = "Filter [F]",
		["custom.filterEmptyActive"] = "Empty Only [F]",
		["custom.createBtn"] = "Create [R]",
		["custom.colPlayers"] = "Players",
		["custom.colGameName"] = "Game Name",
		["custom.colGameType"] = "Game Type",
		["custom.colMapName"] = "Map Name",
		["custom.colPing"] = "Ping",
		["custom.briefGameName"] = "Game Name:",
		["custom.briefMapName"] = "Map Name:",
		["custom.briefGameType"] = "Game Type:",
		["custom.briefPlayers"] = "Players:",
		["custom.briefHost"] = "Game Creator:",
		["custom.briefSize"] = "Size:",
		["custom.briefSpeed"] = "Speed:",
		["custom.inlinePasswordLabel"] = "Private game password:",
		["custom.inlinePasswordPlaceholder"] = "Enter password...",
		["custom.joinConfirm"] = "OK [Join]",
		["custom.backCancel"] = "Cancel",

		-- Create Game Screen (Screen D)
		["create.screenTitle"] = "Create Game",
		["create.fieldName"] = "Name:",
		["create.fieldVisibility"] = "Privacy:",
		["create.fieldPassword"] = "Password:",
		["create.fieldMap"] = "Map:",
		["create.fieldGameType"] = "Game Type:",
		["create.fieldTeamCap"] = "Team / Slots:",
		["create.fieldSpeed"] = "Speed:",
		["create.speedNormal"] = "Normal",
		["create.speedFast"] = "Fast",
		["create.speedFastest"] = "Fastest",
		["create.mapSize"] = "Size: {w}x{l}",
		["create.recommendedPlayers"] = "Recommended Players: 1-{max}",
		["create.mapDescDefault"] = "Terra Federation Tactical Battlefield · Official Data Map",
		["map.lostTemple.name"] = "Lost Temple",
		["map.lostTemple.desc"] = "Authentic 4-Player Jungle World Classic · 12/2/6/8 o'clock high-ground main bases, naturals & inner expansions, central Xel'Naga temple, and 2 water-isolated NW/SE island expansions.",
		["create.confirmHotkey"] = "OK [O]",
		["create.cancelHotkey"] = "Cancel [C]",
		["create.teamOption"] = "{mode} ({count}P)",
		["create.radioPublic"] = "● Public",
		["create.radioPublicOff"] = "○ Public",
		["create.radioPrivate"] = "● Private",
		["create.radioPrivateOff"] = "○ Private",

		-- Friends Modal & Admin Extra Labels
		["friends.title"] = "Friends / Online Players",
		["friends.subtitle"] = "Players in channel ({count})",
		["admin.fieldMapId"] = "Map ID",
		["admin.fieldMapName"] = "Map Display Name",
		["admin.fieldMapDesc"] = "Tactical Description",
		["admin.actionsHeader"] = "Admin Actions",
		["admin.statusHeader"] = "Status Log",

		-- Mobile Iron Marines Tactical HUD
		["mobile.baseHp"] = "BASE",
		["mobile.quickBase"] = "BASE",
		["mobile.quickArmy"] = "ARMY",
		["mobile.quickClear"] = "CLR",
		["mobile.noBaseFound"] = "No friendly base or worker found",
		["mobile.noArmyFound"] = "No friendly combat units found",
		["mobile.selectedArmy"] = "Selected {count} army units",
		["mobile.focusedBase"] = "Camera focused on base",
		["mobile.selectedCount"] = "Selected: {name} ({count})",
		["bnet.studioLocalNotice"] = "[Studio Local Test Mode] Local unpublished environment active: room creation, waiting room, and solo/AI battle testing are ready.",

		-- StarCraft In-Game Console & Surrender Result
		["hud.homeBase"] = "BASE",
		["hud.rankLabel"] = "RANK: {rank}",
		["hud.killsLabel"] = "KILLS: {kills}",
		["hud.rankPrivate"] = "PRIVATE",
		["hud.rankSergeant"] = "SERGEANT",
		["hud.rankCaptain"] = "CAPTAIN",
		["hud.rankCommander"] = "COMMANDER",
		["cmd.buildDepotTip"] = "SUPPLY DEPOT — 100 MIN · +8 SUP",
		["match.defeatSurrendered"] = "DEFEAT - SURRENDERED",
		["match.returnToLobby"] = "RETURN TO LOBBY",
		["match.surrenderRequested"] = "TRANSMITTING SURRENDER...",
		["match.endStats"] = "MISSION TIME: {elapsed}\nSTATUS: {reason}\nMINERALS LEFT: {minerals} · GAS LEFT: {gas}",
		["inGameMenu.title"] = "GAME MENU",
		["inGameMenu.resume"] = "RESUME GAME",
		["inGameMenu.exitToLobby"] = "EXIT TO LOBBY",
		["create.statusHeader"] = "ROOM CREATION STATUS",
		["create.statusSummary"] = "SETUP · MAP: {map} · TYPE: {mode} · TEAM: {team} · PRIVACY: {privacy} · SPEED: {speed}",
		["create.statusTip"] = "TIP: Creating a room enters the Waiting Room immediately, where you can configure AI commanders and colors.",
		["waiting.enteredNotice"] = "Entered waiting room: {room}",
		["profile.recordLine"] = "Normal Games Record: {wins}W - {losses}L",
		["build.statusValid"] = "CAN BUILD (CLICK)",
		["build.statusInsufficientMinerals"] = "LOW MINERALS ({have}/{need})",
		["build.statusTerrainBlocked"] = "UNBUILDABLE TERRAIN (CLIFF/WATER/RAMP)",
		["build.statusOccupied"] = "BLOCKED BY BUILDING OR RESOURCE",
		["build.statusOutOfBounds"] = "OUTSIDE MAP BOUNDS",
		["build.toastInsufficientMinerals"] = "NOT ENOUGH MINERALS ({have}/{need}) — HARVEST MORE.",
		["build.toastTerrainBlocked"] = "UNBUILDABLE TERRAIN (CLIFF/WATER/RAMP) — PLACE ON FLAT GROUND.",
		["build.toastOccupied"] = "BLOCKED BY BUILDING OR RESOURCE — CHOOSE AN OPEN SPOT.",
		["build.toastOutOfBounds"] = "OUTSIDE MAP BOUNDS — PLACE INSIDE THE BATTLEFIELD.",
	},
}

local UNIT_NAMES: {[string]: {ko: string, en: string}} = {
	["terra-worker"] = {ko = "일꾼", en = "Worker"},
	["Worker"] = {ko = "일꾼", en = "Worker"},
	["terra-assault-infantry"] = {ko = "마린", en = "Marine"},
	["Assault Infantry"] = {ko = "마린", en = "Marine"},
	["terra-heavy-infantry"] = {ko = "중화기 보병", en = "Heavy Infantry"},
	["Heavy Infantry"] = {ko = "중화기 보병", en = "Heavy Infantry"},
	["terra-recon-vehicle"] = {ko = "정찰 차량", en = "Recon Vehicle"},
	["Recon Vehicle"] = {ko = "정찰 차량", en = "Recon Vehicle"},
	["terra-tank"] = {ko = "시즈 탱크", en = "Siege Tank"},
	["Tank"] = {ko = "시즈 탱크", en = "Siege Tank"},
	["terra-fighter-aircraft"] = {ko = "발키리", en = "Valkyrie"},
	["Fighter Aircraft"] = {ko = "발키리", en = "Valkyrie"},
	["terra-dropship"] = {ko = "드랍십", en = "Dropship"},
	["Dropship"] = {ko = "드랍십", en = "Dropship"},
	["terra-battlecruiser"] = {ko = "배틀크루저", en = "Battlecruiser"},
	["Battlecruiser"] = {ko = "배틀크루저", en = "Battlecruiser"},
}

local UNIT_SHORTS: {[string]: {ko: string, en: string}} = {
	["terra-worker"] = {ko = "일꾼 50", en = "SCV 50"},
	["terra-assault-infantry"] = {ko = "마린 50", en = "MRN 50"},
	["terra-heavy-infantry"] = {ko = "중보병 100", en = "HVY 100"},
	["terra-recon-vehicle"] = {ko = "정찰차 75", en = "REC 75"},
	["terra-tank"] = {ko = "탱크 150", en = "TNK 150"},
	["terra-dropship"] = {ko = "드랍십 100", en = "DRP 100"},
	["terra-fighter-aircraft"] = {ko = "발키리 250", en = "VLK 250"},
	["terra-battlecruiser"] = {ko = "전함 400", en = "BC 400"},
}

local BUILDING_NAMES: {[string]: {ko: string, en: string}} = {
	["terra-command-center"] = {ko = "커맨드 센터", en = "Command Center"},
	["Command Center"] = {ko = "커맨드 센터", en = "Command Center"},
	["terra-barracks"] = {ko = "배럭", en = "Barracks"},
	["Barracks"] = {ko = "배럭", en = "Barracks"},
	["terra-supply-depot"] = {ko = "서플라이 디포", en = "Supply Depot"},
	["Supply Depot"] = {ko = "서플라이 디포", en = "Supply Depot"},
	["ConstructionSite"] = {ko = "건설 현장", en = "Construction Site"},
}

local BUILDING_SHORTS: {[string]: {ko: string, en: string}} = {
	["terra-command-center"] = {ko = "커맨드 400", en = "CC 400"},
	["terra-supply-depot"] = {ko = "디포 100", en = "DEP 100"},
	["terra-barracks"] = {ko = "배럭 150", en = "BAR 150"},
}

local MAP_NAMES: {[string]: {ko: string, en: string}} = {
	LostTemple = {ko = "로스트 템플", en = "LOST TEMPLE"},
	["Lost Temple"] = {ko = "로스트 템플", en = "LOST TEMPLE"},
	LostCanyon = {ko = "로스트 캐니언", en = "LOST CANYON"},
	["Lost Canyon"] = {ko = "로스트 캐니언", en = "LOST CANYON"},
	FastInfinite = {ko = "패스트 인피니트", en = "FAST INFINITE"},
	["Fast Infinite"] = {ko = "패스트 인피니트", en = "FAST INFINITE"},
	Plains2v2 = {ko = "평원 2v2", en = "PLAINS 2V2"},
	["Plains 2v2"] = {ko = "평원 2v2", en = "PLAINS 2V2"},
}

local MAP_DESCRIPTIONS: {[string]: {ko: string, en: string}} = {
	LostTemple = {
		ko = "오리지널 4인 정글 월드 전장 · 12/2/6/8시 고지대 본진, 앞마당·내부 멀티, 4방향 중앙 젤나가 신전, 수로로 격리된 북서/남동 섬 멀티",
		en = "Authentic 4-Player Jungle World Classic · 12/2/6/8 o'clock high-ground main bases, naturals & inner expansions, central Xel'Naga temple, and 2 water-isolated NW/SE island expansions.",
	},
	LostCanyon = {
		ko = "높은 능선과 좁은 협곡 길목, 중앙 가스 쟁탈전이 펼쳐지는 전장입니다.",
		en = "High ridges, narrow crossings, contested gas.",
	},
	FastInfinite = {
		ko = "넓은 개활지와 빠른 자원 확장이 가능한 대규모 전장입니다.",
		en = "Open lanes and rapidly expanding resource fields.",
	},
	Plains2v2 = {
		ko = "대칭형 2:2 평원 전장으로 네 개의 고정 시작 거점을 제공합니다.",
		en = "An open 2v2 plains map with mirrored bases and four deterministic start positions.",
	},
}

local MODE_NAMES: {[string]: {ko: string, en: string}} = {
	Standard = {ko = "섬멸전", en = "MELEE"},
	Skirmish = {ko = "스커미시", en = "SKIRMISH"},
	FFA = {ko = "개인전(FFA)", en = "FFA"},
	["1:1"] = {ko = "1:1", en = "1:1"},
	["2:2"] = {ko = "2:2", en = "2:2"},
	["3:3"] = {ko = "3:3", en = "3:3"},
	["4:4"] = {ko = "4:4", en = "4:4"},
}

local FACTION_NAMES: {[string]: {ko: string, en: string}} = {
	["Terra Federation"] = {ko = "테라 연합", en = "Terra Federation"},
	["Terran Federation"] = {ko = "테라 연합", en = "Terran Federation"},
	["Arca Civilization"] = {ko = "아르카 문명", en = "Arca Civilization"},
	["Nekra Legion"] = {ko = "네크라 군단", en = "Nekra Legion"},
}

local STATUS_NAMES: {[string]: {ko: string, en: string}} = {
	waiting = {ko = "대기 중", en = "WAITING"},
	reserved = {ko = "입장 예약", en = "RESERVED"},
	active = {ko = "진행 중", en = "ACTIVE"},
	starting = {ko = "시작 중", en = "STARTING"},
	standby = {ko = "대기", en = "STANDBY"},
	move = {ko = "이동", en = "MOVE"},
	["attack-move"] = {ko = "공격 이동", en = "ATTACK-MOVE"},
	pursue = {ko = "추격", en = "PURSUE"},
	patrol = {ko = "순찰", en = "PATROL"},
	defend = {ko = "방어", en = "DEFEND"},
	stop = {ko = "정지", en = "STOP"},
	blocked = {ko = "경로 막힘", en = "BLOCKED"},
	gathering = {ko = "미네랄 채집", en = "GATHERING"},
	returning = {ko = "자원 반납", en = "RETURNING"},
	building = {ko = "건설 중", en = "BUILDING"},
	siege = {ko = "시즈 모드", en = "SIEGE MODE"},
}

local UNIT_TYPES: {[string]: {ko: string, en: string}} = {
	Worker = {ko = "일꾼", en = "WORKER"},
	Ground = {ko = "지상", en = "GROUND"},
	Aircraft = {ko = "공중", en = "AIRCRAFT"},
}

local ARMOR_CLASSES: {[string]: {ko: string, en: string}} = {
	Biological = {ko = "생체", en = "BIO"},
	Light = {ko = "경장갑", en = "LIGHT"},
	Heavy = {ko = "중장갑", en = "HEAVY"},
	Mechanical = {ko = "기계", en = "MECH"},
	Air = {ko = "공중", en = "AIR"},
}

local SERVER_REASON_KO: {[string]: string} = {
	["Room is full"] = "방 정원이 가득 찼습니다.",
	["Player is already in a slot"] = "이미 대기실 슬롯에 참여 중입니다.",
	["Player is not in this room"] = "이 방에 참여하고 있지 않습니다.",
	["Invalid team"] = "올바르지 않은 팀입니다.",
	["Team is at capacity"] = "선택한 팀의 정원이 가득 찼습니다.",
	["Race is locked"] = "잠긴 진영은 선택할 수 없습니다.",
	["Invalid race"] = "올바르지 않은 진영입니다.",
	["Room is not waiting"] = "대기 상태인 방에서만 시작할 수 있습니다.",
	["All players must be ready"] = "모든 플레이어가 준비 완료 상태여야 합니다.",
	["Every player must select an unlocked race"] = "모든 플레이어가 해금된 진영을 선택해야 합니다.",
	["Invalid team assignment"] = "팀 배정이 올바르지 않습니다.",
	["Map does not support this mode"] = "선택한 맵은 이 모드를 지원하지 않습니다.",
	["Minimum player count is not met"] = "최소 시작 인원이 부족합니다.",
	["Map capacity does not match the room"] = "방 인원이 맵 수용 인원과 맞지 않습니다.",
	["Match actions require a reserved battle server"] = "전투 명령은 예약된 전투 서버에서만 실행할 수 있습니다.",
	["Invalid shared command"] = "유효하지 않은 명령입니다.",
	["Missing or invalid command sequence"] = "명령 순번이 누락되었거나 올바르지 않습니다.",
	["Command rate limit exceeded"] = "명령 입력이 너무 빠릅니다. 잠시 후 다시 시도하세요.",
	["Duplicate or stale command sequence"] = "중복되었거나 만료된 명령입니다.",
	["Invalid mineral gather target"] = "유효한 미네랄 채집 대상이 아닙니다.",
	["Mineral node unavailable"] = "미네랄 지대를 사용할 수 없습니다.",
	["Insufficient mineral node stock"] = "남은 미네랄 자원이 부족합니다.",
	["Invalid friendly return target"] = "자원을 반납할 아군 기지가 없습니다.",
	["No owned Command Center"] = "보유한 커맨드 센터가 없습니다.",
	["No owned Barracks"] = "보유한 배럭이 없습니다. 먼저 배럭을 건설하세요.",
	["Invalid Barracks UnitId"] = "배럭에서 생산할 수 없는 유닛입니다.",
	["Barracks queue capacity reached"] = "배럭 생산 대기열이 가득 찼습니다 (최대 5).",
	["Command Center queue capacity reached"] = "커맨드 센터 생산 대기열이 가득 찼습니다 (최대 5).",
	["Building is still under construction"] = "건설 중인 건물에서는 유닛을 생산할 수 없습니다.",
	["Please enter a room name."] = "방 제목을 입력해 주세요.",
	["Insufficient minerals"] = "미네랄이 부족합니다.",
	["Insufficient gas"] = "가스가 부족합니다.",
	["Supply blocked"] = "보급고가 부족합니다! 서플라이 디포를 건설하세요.",
	["Insufficient supply"] = "보급고가 부족합니다! 서플라이 디포를 건설하세요.",
	["Insufficient health for Stimpack"] = "체력이 부족해 스팀팩을 사용할 수 없습니다 (HP 16 이상 필요).",
	["Unknown ability"] = "알 수 없는 유닛 능력입니다.",
	["Invalid production UnitId"] = "생산할 수 없는 유닛입니다.",
	["Production already in progress"] = "이미 유닛을 생산 중입니다.",
	["Invalid production cancellation"] = "취소할 수 있는 생산 대기열이 아닙니다.",
	["Invalid building UnitId"] = "건설할 수 없는 건물입니다.",
	["Select a worker"] = "건설할 일꾼을 선택해 주세요.",
	["Outside map bounds"] = "맵 경계 밖에는 건설할 수 없습니다.",
	["Blocked terrain or obstacle"] = "장애물이나 통행 불가 지형에는 건설할 수 없습니다.",
	["Overlapping resource node"] = "자원 지대와 겹쳐 건설할 수 없습니다.",
	["Overlapping existing building or unit"] = "기존 건물이나 유닛과 겹쳐 건설할 수 없습니다.",
	["Invalid placement"] = "건설할 수 없는 위치입니다.",
	["Administrator authorization required"] = "관리자 권한이 필요합니다.",
	["ObjectiveDestroyed"] = "지휘 본부 파괴",
	["Surrendered"] = "항복",
	["TeamDefeat"] = "팀 전멸",
	["Departed"] = "이탈",
	["HostDeparted"] = "방장 이탈로 경기 취소",
	["Invalid slot index"] = "올바르지 않은 슬롯 번호입니다.",
	["Slot is outside mode capacity"] = "현재 게임 모드의 슬롯 범위를 벗어났습니다.",
	["Cannot overwrite occupied human slot"] = "플레이어가 입장한 슬롯은 직접 변경할 수 없습니다. 먼저 추방해 주세요.",
	["Invalid slot state"] = "올바르지 않은 슬롯 상태입니다.",
	["Slot is not active"] = "활성화되지 않은 슬롯입니다.",
	["Invalid color"] = "올바르지 않은 색상입니다.",
	["Too many active slots for selected mode"] = "선택한 모드의 최대 인원보다 활성 슬롯이 많습니다.",
	["Only the host can change waiting room slots"] = "방장만 슬롯 상태를 변경할 수 있습니다.",
	["Cannot modify another player's slot"] = "다른 플레이어의 슬롯 설정은 변경할 수 없습니다.",
}

local function lookup(map: {[string]: {ko: string, en: string}}, key: any, fallback: string): string
	local k = tostring(key or "")
	local entry = map[k]
	if entry then
		return entry[currentLanguage] or entry.ko or entry.en or fallback
	end
	return fallback
end

function Localization.getLanguage(): string
	return currentLanguage
end

function Localization.setLanguage(lang: string): boolean
	if type(lang) ~= "string" or DICTIONARIES[lang] == nil then
		return false
	end
	if currentLanguage == lang then
		return true
	end
	currentLanguage = lang
	for _, callback in listeners do
		pcall(callback, currentLanguage)
	end
	return true
end

function Localization.onLanguageChanged(callback: (string) -> ())
	if type(callback) == "function" then
		table.insert(listeners, callback)
	end
end

function Localization.t(key: string, params: {[string]: any}?): string
	local dict = DICTIONARIES[currentLanguage] or DICTIONARIES.ko
	local template = dict[key] or DICTIONARIES.ko[key] or DICTIONARIES.en[key] or key
	if typeof(params) == "table" then
		return (template:gsub("{([%w_]+)}", function(token)
			local value = params[token]
			if value == nil then
				return "{" .. token .. "}"
			end
			return tostring(value)
		end))
	end
	return template
end

function Localization.unitName(unitIdOrKind: any): string
	local raw = tostring(unitIdOrKind or "")
	if BUILDING_NAMES[raw] then
		return lookup(BUILDING_NAMES, raw, raw)
	end
	return lookup(UNIT_NAMES, raw, raw)
end

function Localization.unitShort(unitId: any): string
	local raw = tostring(unitId or "")
	return lookup(UNIT_SHORTS, raw, raw)
end

function Localization.buildingName(buildingIdOrKind: any): string
	local raw = tostring(buildingIdOrKind or "")
	return lookup(BUILDING_NAMES, raw, raw)
end

function Localization.buildingShort(buildingId: any, selected: boolean?): string
	local raw = tostring(buildingId or "")
	local base = lookup(BUILDING_SHORTS, raw, raw)
	return selected and (base .. "*") or base
end

function Localization.mapName(mapId: any): string
	local raw = tostring(mapId or "")
	return lookup(MAP_NAMES, raw, raw)
end

function Localization.mapDescription(mapId: any, fallback: string?): string
	local raw = tostring(mapId or "")
	local fallbackText = if type(fallback) == "string" and fallback ~= "" then fallback else Localization.t("create.mapDescDefault")
	return lookup(MAP_DESCRIPTIONS, raw, fallbackText)
end

function Localization.modeName(mode: any): string
	local raw = tostring(mode or "")
	return lookup(MODE_NAMES, raw, raw)
end

function Localization.factionName(faction: any): string
	local raw = tostring(faction or "")
	return lookup(FACTION_NAMES, raw, raw)
end

function Localization.statusName(status: any): string
	local raw = tostring(status or "")
	return lookup(STATUS_NAMES, raw:lower(), raw)
end

function Localization.unitTypeName(unitType: any): string
	local raw = tostring(unitType or "")
	return lookup(UNIT_TYPES, raw, raw)
end

function Localization.armorClassName(armorClass: any): string
	local raw = tostring(armorClass or "")
	return lookup(ARMOR_CLASSES, raw, raw)
end

function Localization.colorName(colorKey: any): string
	local key = "color." .. tostring(colorKey or "blue"):lower()
	return Localization.t(key)
end

function Localization.speedName(speedKey: any): string
	local raw = tostring(speedKey or "Fastest")
	if raw == "Normal" then
		return Localization.t("create.speedNormal")
	elseif raw == "Fast" then
		return Localization.t("create.speedFast")
	end
	return Localization.t("create.speedFastest")
end

function Localization.localizeServerReason(reason: any): string
	local raw = tostring(reason or "")
	if raw == "" then
		return Localization.t("roomError.fallback")
	end
	if currentLanguage == "ko" then
		local mapped = SERVER_REASON_KO[raw]
		if mapped then
			return mapped
		end
	end
	return raw
end

function Localization.utf8Truncate(text: string, maxChars: number): string
	if type(text) ~= "string" or maxChars <= 0 then
		return ""
	end
	local okLen, charCount = pcall(utf8.len, text)
	if okLen and type(charCount) == "number" then
		if charCount <= maxChars then
			return text
		end
		local okOffset, nextByte = pcall(utf8.offset, text, maxChars + 1)
		if okOffset and type(nextByte) == "number" and nextByte > 1 then
			return string.sub(text, 1, nextByte - 1)
		end
		return text
	end
	if #text <= maxChars then
		return text
	end
	local cut = maxChars
	while cut > 0 do
		local b = string.byte(text, cut + 1)
		if not b or b < 0x80 or b >= 0xC0 then
			break
		end
		cut -= 1
	end
	return string.sub(text, 1, math.max(0, cut))
end

return table.freeze(Localization)
