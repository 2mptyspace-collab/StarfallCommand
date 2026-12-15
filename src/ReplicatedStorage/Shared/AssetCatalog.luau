-- Centralized optional 2D custom image catalog for Starfall Command (Terra Federation 1st Faction).
-- Unprovided entries stay nil/"" so Roblox never logs invalid asset load errors.
-- Consumers render pure-Roblox vector/frame/wireframe fallbacks until the owner supplies rbxassetid:// IDs.
-- Every slot below maps 1:1 to 2D_ASSET_REQUEST_LIST.md.

export type CatalogEntry = {
	Category: string,
	Key: string,
	AssetId: string?,
	Purpose: string,
	RecommendedSize: string,
	StyleNotes: string,
}

local AssetCatalog = {}

-- Fill in valid "rbxassetid://<numeric-id>" strings here once uploaded to Roblox Creator Hub.
-- Leaving an entry as nil or "" keeps the procedural SF vector/wireframe fallback active with zero errors.
AssetCatalog.Assets = {
	-- 1. UI & HUD Frames (13 slots — all 13 owner-uploaded Battle.net / HUD / RankBadge PNGs wired)
	UI = {
		LobbyBackdrop = "rbxassetid://107726853143478",
		TitleLogo = "rbxassetid://82694037221908",
		TopBannerFrame = "rbxassetid://104933371624042",
		BattleNetFrame = "rbxassetid://127348229696496",
		ConsolePanelFrame = "rbxassetid://133703048535395",
		MetalButtonNormal = "rbxassetid://123503625782611",
		MetalButtonHover = "rbxassetid://103677035260359",
		InGameConsoleFrame = "rbxassetid://82234032603881",
		RankBadge = "rbxassetid://96638905945664",
		TerranEmblem = "rbxassetid://82364004753400",
		MineralsIcon = "rbxassetid://133620194739080",
		GasIcon = "rbxassetid://133691661987171",
		SupplyIcon = "rbxassetid://125953228104883",
	},

	-- 2. Terra Federation Units (6 types — Portrait & Icon wired; Wireframe falls back to Icon tinted by HP)
	TerraUnits = {
		Worker = {
			Portrait = "rbxassetid://100443772720381",
			Icon = "rbxassetid://100443772720381",
			Wireframe = nil,
		},
		Marine = {
			Portrait = "rbxassetid://129754428415336",
			Icon = "rbxassetid://129754428415336",
			Wireframe = nil,
		},
		SiegeTank = {
			Portrait = "rbxassetid://129151526703182",
			Icon = "rbxassetid://129151526703182",
			Wireframe = nil,
		},
		Dropship = {
			Portrait = "rbxassetid://103544769903493",
			Icon = "rbxassetid://103544769903493",
			Wireframe = nil,
		},
		Valkyrie = {
			Portrait = "rbxassetid://83541492273138",
			Icon = "rbxassetid://83541492273138",
			Wireframe = nil,
		},
		Battlecruiser = {
			Portrait = "rbxassetid://70794491735295",
			Icon = "rbxassetid://70794491735295",
			Wireframe = nil,
		},
	},

	-- 3. Terra Federation Buildings (3 types — Icon wired; Portrait/Wireframe fall back to Icon)
	TerraBuildings = {
		CommandCenter = {
			Icon = "rbxassetid://113132030478803",
			Wireframe = nil,
		},
		SupplyDepot = {
			Icon = "rbxassetid://91520928043705",
			Wireframe = nil,
		},
		Barracks = {
			Icon = "rbxassetid://109110057423366",
			Wireframe = nil,
		},
	},

	-- 4. Command Card Icons (9 core owner-uploaded commands + optional Rally alias)
	CommandIcons = {
		Move = "rbxassetid://88366658184048",
		Stop = "rbxassetid://78463243057466",
		Hold = "rbxassetid://81698073215984",
		Attack = "rbxassetid://113896098607655",
		Patrol = "rbxassetid://119786132951894",
		Gather = "rbxassetid://81690926592400",
		Build = "rbxassetid://94059025768975",
		Train = "rbxassetid://117503822100745",
		Cancel = "rbxassetid://83175694366593",
		Rally = nil,
	},

	-- Optional legacy/alias buckets kept nil for backward compatibility
	Backdrop = {
		LobbyBackdrop = nil,
		WaitingRoomBackdrop = nil,
		MatchConsoleTexture = nil,
	},
	Emblems = {
		TerranFederationEmblem = nil,
		StarfallWordmark = nil,
		ArcaEmblem = nil,
		NekraEmblem = nil,
	},
	ResourceIcons = {
		Minerals = nil,
		Gas = nil,
		Supply = nil,
	},
	RankBadges = {
		Recruit = nil,
		Commander = nil,
		Admiral = nil,
	},
	MapPreviews = {
		LostCanyon = nil,
		FastInfinite = nil,
		Plains2v2 = nil,
	},
}

-- Canonical mapping from internal gameplay IDs/names to Terra Federation 2D asset keys
local UNIT_KEY_MAP: {[string]: string} = {
	["Worker"] = "Worker",
	["terra-worker"] = "Worker",
	["Marine"] = "Marine",
	["Assault Infantry"] = "Marine",
	["terra-assault-infantry"] = "Marine",
	["Heavy Infantry"] = "Marine",
	["terra-heavy-infantry"] = "Marine",
	["SiegeTank"] = "SiegeTank",
	["Tank"] = "SiegeTank",
	["terra-tank"] = "SiegeTank",
	["Recon Vehicle"] = "SiegeTank",
	["terra-recon-vehicle"] = "SiegeTank",
	["Dropship"] = "Dropship",
	["terra-dropship"] = "Dropship",
	["Valkyrie"] = "Valkyrie",
	["Fighter Aircraft"] = "Valkyrie",
	["terra-fighter-aircraft"] = "Valkyrie",
	["Battlecruiser"] = "Battlecruiser",
	["terra-battlecruiser"] = "Battlecruiser",
}

local BUILDING_KEY_MAP: {[string]: string} = {
	["CommandCenter"] = "CommandCenter",
	["Command Center"] = "CommandCenter",
	["Command"] = "CommandCenter",
	["terra-command-center"] = "CommandCenter",
	["SupplyDepot"] = "SupplyDepot",
	["Supply Depot"] = "SupplyDepot",
	["terra-supply-depot"] = "SupplyDepot",
	["Barracks"] = "Barracks",
	["terra-barracks"] = "Barracks",
}

local COMMAND_KEY_MAP: {[string]: string} = {
	Move = "Move",
	Stop = "Stop",
	Hold = "Hold",
	Defend = "Hold",
	Attack = "Attack",
	Patrol = "Patrol",
	Gather = "Gather",
	Build = "Build",
	Train = "Train",
	Produce = "Train",
	Cancel = "Cancel",
	Rally = "Rally",
}

AssetCatalog.Entries = table.freeze({
	-- UI & HUD Frames
	table.freeze({
		Category = "UI",
		Key = "LobbyBackdrop",
		Purpose = "Battle.net 로비 딥스페이스 사령부 배경",
		RecommendedSize = "1920x1080",
		StyleNotes = "어두운 궤도 우주·사령부 격벽(#070B12~#11141A), UI 가독성을 위해 낮은 대비 유지 (불투명 PNG/JPG)",
	}),
	table.freeze({
		Category = "UI",
		Key = "TitleLogo",
		Purpose = "Battle.net 좌상단 헤더 STARFALL COMMAND 메탈릭 3D 타이틀 로고 (sf_TitleLogo)",
		RecommendedSize = "1024x256",
		StyleNotes = "웨더링 스틸/브론즈 3D SF 타이틀 워드마크, 투명 배경 PNG (ScaleType.Fit)",
	}),
	table.freeze({
		Category = "UI",
		Key = "TopBannerFrame",
		Purpose = "Battle.net 우상단 웰컴 마키 배너 프레임 (sf_TopBannerFrame)",
		RecommendedSize = "1024x128",
		StyleNotes = "어두운 스틸·리벳 상단 배너 프레임, 중앙 녹색 마키 텍스트 가독성 유지 (ScaleType.Stretch)",
	}),
	table.freeze({
		Category = "UI",
		Key = "BattleNetFrame",
		Purpose = "Battle.net 화면 A~E 및 모달 외곽 웨더링 스틸 아머 프레임 (sf_BattleNetFrame)",
		RecommendedSize = "1024x768",
		StyleNotes = "브러시드 다크 건메탈 강철·브론즈 리벳·베벨 외곽 장갑 프레임, 중앙 투명 PNG (ScaleType.Stretch)",
	}),
	table.freeze({
		Category = "UI",
		Key = "ConsolePanelFrame",
		Purpose = "채팅·로스터·방 목록·브리핑·생성 폼·대기실·모달 본문용 크림슨/메탈 콘솔 프레임 (sf_ConsolePanelFrame)",
		RecommendedSize = "1024x768",
		StyleNotes = "선명한 크림슨 테두리·메탈 코너 장식 콘솔 프레임, 중앙 투명 PNG (ScaleType.Stretch)",
	}),
	table.freeze({
		Category = "UI",
		Key = "MetalButtonNormal",
		Purpose = "Battle.net 좌측 6버튼 및 확인/취소/참가/전송/모달 액션 버튼 기본 상태 (sf_MetalButtonNormal)",
		RecommendedSize = "512x128",
		StyleNotes = "중량감 있는 웨더링 스틸·베벨 금속 버튼 기본 상태 PNG (ScaleType.Stretch)",
	}),
	table.freeze({
		Category = "UI",
		Key = "MetalButtonHover",
		Purpose = "Battle.net 및 모달 버튼 마우스 호버·클릭 강조 상태 (sf_MetalButtonHover)",
		RecommendedSize = "512x128",
		StyleNotes = "크림슨/앰버 발광 하이라이트가 적용된 금속 버튼 호버 상태 PNG (ScaleType.Stretch)",
	}),
	table.freeze({
		Category = "UI",
		Key = "InGameConsoleFrame",
		Purpose = "PC 인게임 하단 3분할 테란 장갑 콘솔 프레임 (sf_InGameConsoleFrame)",
		RecommendedSize = "1024x256",
		StyleNotes = "미니맵·중앙 상태/초상화·우측 3x3 커맨드 카드용 풀와이드 테란 금속 콘솔 프레임 PNG (ScaleType.Stretch)",
	}),
	table.freeze({
		Category = "UI",
		Key = "RankBadge",
		Purpose = "Battle.net 채널 접속자 로스터 및 프로필 카드 지휘관 계급 배지 (sf_RankBadge)",
		RecommendedSize = "128x128",
		StyleNotes = "테라 연합 금속 계급장 배지, 투명 배경 PNG (ScaleType.Fit)",
	}),
	table.freeze({
		Category = "UI",
		Key = "TerranEmblem",
		Purpose = "테라 연합(1차 진영) 공식 문장 — 헤더·대기실·스탠바이 HUD",
		RecommendedSize = "512x512",
		StyleNotes = "각진 날개·방패·별 모티프의 오리지널 SF 군사 문장(실버+시안/앰버), 투명 배경 PNG",
	}),
	table.freeze({
		Category = "UI",
		Key = "MineralsIcon",
		Purpose = "상단 HUD 및 커맨드 카드 비용표 미네랄 아이콘",
		RecommendedSize = "64x64",
		StyleNotes = "발광 시안 광물 결정 클러스터(#38BDF8), 투명 배경 PNG",
	}),
	table.freeze({
		Category = "UI",
		Key = "GasIcon",
		Purpose = "상단 HUD 및 커맨드 카드 비용표 가스 아이콘",
		RecommendedSize = "64x64",
		StyleNotes = "에메랄드 가압 가스 캐니스터(#10B981), 투명 배경 PNG",
	}),
	table.freeze({
		Category = "UI",
		Key = "SupplyIcon",
		Purpose = "상단 HUD 및 커맨드 카드 비용표 보급 아이콘",
		RecommendedSize = "64x64",
		StyleNotes = "테라 병사 헬멧·보급 심볼(#E2E8F0/#FACC15), 투명 배경 PNG",
	}),

	-- Terra Units (6 types: Worker, Marine, SiegeTank, Dropship, Valkyrie, Battlecruiser)
	table.freeze({
		Category = "TerraUnits.Worker",
		Key = "Portrait",
		Purpose = "테라 일꾼(SCV) 선택 시 중앙 HUD 통신 초상화",
		RecommendedSize = "256x256",
		StyleNotes = "산업용 바이저 헬멧 파일럿 통신 화면, 투명 또는 어두운 CRT 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Worker",
		Key = "Icon",
		Purpose = "테라 일꾼(SCV) 커맨드 카드·모바일 메달리온 생산 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "고대비 아이소메트릭 테라 작업용 메카 실루엣, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Worker",
		Key = "Wireframe",
		Purpose = "테라 일꾼(SCV) 중앙 HUD 및 다중 선택 와이어프레임 (체력 색조 틴트 적용)",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG (코드에서 초록/노랑/빨강 ImageColor3 틴트 자동 적용)",
	}),
	table.freeze({
		Category = "TerraUnits.Marine",
		Key = "Portrait",
		Purpose = "테라 해병(마린) 선택 시 중앙 HUD 통신 초상화",
		RecommendedSize = "256x256",
		StyleNotes = "강화 전투복 바이저 해병 파일럿 통신 화면, 투명/어두운 CRT 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Marine",
		Key = "Icon",
		Purpose = "테라 해병(마린) 커맨드 카드·모바일 메달리온 생산 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "시안 바이저 강화복 보병 실루엣, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Marine",
		Key = "Wireframe",
		Purpose = "테라 해병(마린) 와이어프레임 (체력 색조 틴트 적용)",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.SiegeTank",
		Key = "Portrait",
		Purpose = "시즈 탱크 선택 시 중앙 HUD 통신 초상화",
		RecommendedSize = "256x256",
		StyleNotes = "전차 포탑 내부 장갑 지휘관 통신 화면, PNG",
	}),
	table.freeze({
		Category = "TerraUnits.SiegeTank",
		Key = "Icon",
		Purpose = "시즈 탱크 커맨드 카드·모바일 메달리온 생산 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "중장갑 공성 전차 포탑 실루엣, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.SiegeTank",
		Key = "Wireframe",
		Purpose = "시즈 탱크 와이어프레임 (체력 색조 틴트 적용)",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Dropship",
		Key = "Portrait",
		Purpose = "드랍십 선택 시 중앙 HUD 통신 초상화",
		RecommendedSize = "256x256",
		StyleNotes = "전술 수송선 조종사 통신 화면, PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Dropship",
		Key = "Icon",
		Purpose = "드랍십 커맨드 카드·모바일 메달리온 생산 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "이중 추력기 테라 전술 수송선 실루엣, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Dropship",
		Key = "Wireframe",
		Purpose = "드랍십 와이어프레임 (체력 색조 틴트 적용)",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Valkyrie",
		Key = "Portrait",
		Purpose = "발키리 선택 시 중앙 HUD 통신 초상화",
		RecommendedSize = "256x256",
		StyleNotes = "비행 헬멧·조준 HUD 전투기 파일럿 통신 화면, PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Valkyrie",
		Key = "Icon",
		Purpose = "발키리 커맨드 카드·모바일 메달리온 생산 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "후퇴익 전술 전투기 + 시안 애프터버너, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Valkyrie",
		Key = "Wireframe",
		Purpose = "발키리 와이어프레임 (체력 색조 틴트 적용)",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Battlecruiser",
		Key = "Portrait",
		Purpose = "배틀크루저 선택 시 중앙 HUD 통신 초상화",
		RecommendedSize = "256x256",
		StyleNotes = "함교 제독 지휘관 통신 화면, PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Battlecruiser",
		Key = "Icon",
		Purpose = "배틀크루저 커맨드 카드·모바일 메달리온 생산 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "망치형 함수를 가진 테라 초대형 우주 전함 실루엣, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraUnits.Battlecruiser",
		Key = "Wireframe",
		Purpose = "배틀크루저 와이어프레임 (체력 색조 틴트 적용)",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),

	-- Terra Buildings (3 types: CommandCenter, SupplyDepot, Barracks)
	table.freeze({
		Category = "TerraBuildings.CommandCenter",
		Key = "Icon",
		Purpose = "커맨드 센터 건설 그리드 및 선택 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "궤도 사령부 돔·레이더가 있는 장갑 본진, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraBuildings.CommandCenter",
		Key = "Wireframe",
		Purpose = "커맨드 센터 중앙 HUD 와이어프레임",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraBuildings.SupplyDepot",
		Key = "Icon",
		Purpose = "서플라이 디포 건설 그리드 및 선택 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "발광 에너지 셀이 탑재된 보급고 벙커, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraBuildings.SupplyDepot",
		Key = "Wireframe",
		Purpose = "서플라이 디포 중앙 HUD 와이어프레임",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraBuildings.Barracks",
		Key = "Icon",
		Purpose = "배럭 건설 그리드 및 선택 아이콘",
		RecommendedSize = "128x128",
		StyleNotes = "점등된 출입구와 강철 장갑의 보병 병영, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "TerraBuildings.Barracks",
		Key = "Wireframe",
		Purpose = "배럭 중앙 HUD 와이어프레임",
		RecommendedSize = "128x128",
		StyleNotes = "흰색(#FFFFFF) 선화 와이어프레임, 투명 배경 PNG",
	}),

	-- Command Card Icons (9 core commands + optional Rally)
	table.freeze({
		Category = "CommandIcons",
		Key = "Move",
		Purpose = "3x3 커맨드 카드 이동(M) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "선명한 시안/녹색 방향 화살표, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Stop",
		Purpose = "3x3 커맨드 카드 정지(S) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "팔각 정지 심볼(스틸/앰버), 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Hold",
		Purpose = "3x3 커맨드 카드 방어/위치 사수(D/H) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "강철 전술 방패 심볼, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Attack",
		Purpose = "3x3 커맨드 카드 공격(A) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "크림슨/앰버 정밀 조준선, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Patrol",
		Purpose = "3x3 커맨드 카드 및 모바일 HUD 순찰(P) 전용 아이콘 (sf_Patrol)",
		RecommendedSize = "96x96",
		StyleNotes = "전술 순찰 왕복 경로/레이더 심볼, 풀블리드 Crop PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Gather",
		Purpose = "3x3 커맨드 카드 채집(G) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "광물 결정 + 채취 빔 심볼, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Build",
		Purpose = "3x3 커맨드 카드 건설(B/E) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "앰버 블루프린트·건설 렌치 심볼, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Train",
		Purpose = "3x3 커맨드 카드 유닛 생산(Q/T) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "시안 병력 양성·기어 심볼, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Cancel",
		Purpose = "3x3 커맨드 카드 취소(C) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "선명한 크림슨 X 취소 심볼, 투명 배경 PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Rally",
		Purpose = "3x3 커맨드 카드 집결지/순찰(P) 아이콘",
		RecommendedSize = "96x96",
		StyleNotes = "전술 깃발·집결 웨이포인트 심볼, 투명 배경 PNG",
	}),
})

local function isValidAssetId(value: any): boolean
	if type(value) ~= "string" or value == "" then
		return false
	end
	if value == "rbxassetid://0" or value == "0" then
		return false
	end
	return string.sub(value, 1, 13) == "rbxassetid://" or string.sub(value, 1, 15) == "rbxthumb://"
end

function AssetCatalog.get(category: string, key: string): string?
	local bucket = AssetCatalog.Assets[category]
	if typeof(bucket) ~= "table" then
		return nil
	end
	local assetId = bucket[key]
	if isValidAssetId(assetId) then
		return assetId
	end
	return nil
end

function AssetCatalog.getUI(key: string): string?
	local primary = AssetCatalog.get("UI", key)
	if primary then
		return primary
	end
	if key == "LobbyBackdrop" then
		return AssetCatalog.get("Backdrop", "LobbyBackdrop")
	elseif key == "TitleLogo" then
		return AssetCatalog.get("Emblems", "StarfallWordmark")
	elseif key == "BattleNetFrame" then
		return AssetCatalog.get("Backdrop", "MatchConsoleTexture")
	elseif key == "InGameConsoleFrame" then
		return AssetCatalog.get("Backdrop", "MatchConsoleTexture")
	elseif key == "TerranEmblem" then
		return AssetCatalog.get("Emblems", "TerranFederationEmblem")
	elseif key == "MineralsIcon" then
		return AssetCatalog.get("ResourceIcons", "Minerals")
	elseif key == "GasIcon" then
		return AssetCatalog.get("ResourceIcons", "Gas")
	elseif key == "SupplyIcon" then
		return AssetCatalog.get("ResourceIcons", "Supply")
	end
	return nil
end

function AssetCatalog.resolveUnitKey(unitIdOrKey: string?): string?
	if type(unitIdOrKey) ~= "string" then
		return nil
	end
	return UNIT_KEY_MAP[unitIdOrKey]
end

function AssetCatalog.resolveBuildingKey(buildingIdOrKey: string?): string?
	if type(buildingIdOrKey) ~= "string" then
		return nil
	end
	return BUILDING_KEY_MAP[buildingIdOrKey]
end

local function getNestedAsset(bucketName: string, entryKey: string?, fieldName: string): string?
	if not entryKey then
		return nil
	end
	local bucket = AssetCatalog.Assets[bucketName]
	if typeof(bucket) ~= "table" then
		return nil
	end
	local entry = bucket[entryKey]
	if typeof(entry) ~= "table" then
		return nil
	end
	local assetId = entry[fieldName]
	if isValidAssetId(assetId) then
		return assetId
	end
	return nil
end

function AssetCatalog.getBackdrop(): string?
	return AssetCatalog.getUI("LobbyBackdrop")
end

function AssetCatalog.getTitleLogo(): string?
	return AssetCatalog.getUI("TitleLogo")
end

function AssetCatalog.getTopBannerFrame(): string?
	return AssetCatalog.getUI("TopBannerFrame")
end

function AssetCatalog.getBattleNetFrame(): string?
	return AssetCatalog.getUI("BattleNetFrame")
end

function AssetCatalog.getConsolePanelFrame(): string?
	return AssetCatalog.getUI("ConsolePanelFrame")
end

function AssetCatalog.getMetalButtonNormal(): string?
	return AssetCatalog.getUI("MetalButtonNormal")
end

function AssetCatalog.getMetalButtonHover(): string?
	return AssetCatalog.getUI("MetalButtonHover")
end

function AssetCatalog.getInGameConsoleFrame(): string?
	return AssetCatalog.getUI("InGameConsoleFrame")
end

function AssetCatalog.getRankBadge(): string?
	return AssetCatalog.getUI("RankBadge") or AssetCatalog.get("RankBadges", "Commander")
end

function AssetCatalog.getEmblem(faction: string?): string?
	if faction == nil or faction == "" or faction == "Terra Federation" or faction == "Terran Federation" or faction == "TerranFederation" or faction == "Terran" or faction == "TerranEmblem" or faction == "TerranFederationEmblem" then
		return AssetCatalog.getUI("TerranEmblem")
	end
	return AssetCatalog.get("Emblems", faction)
end

function AssetCatalog.getResourceIcon(resKey: string?): string?
	if type(resKey) ~= "string" then
		return nil
	end
	local lower = string.lower(resKey)
	if lower == "minerals" or lower == "mineralsicon" or lower == "mineral" then
		return AssetCatalog.getUI("MineralsIcon")
	elseif lower == "gas" or lower == "gasicon" then
		return AssetCatalog.getUI("GasIcon")
	elseif lower == "supply" or lower == "supplyicon" then
		return AssetCatalog.getUI("SupplyIcon")
	end
	return AssetCatalog.get("ResourceIcons", resKey)
end

function AssetCatalog.getUnitPortrait(unitIdOrKey: string?): string?
	local key = AssetCatalog.resolveUnitKey(unitIdOrKey)
	return getNestedAsset("TerraUnits", key, "Portrait") or getNestedAsset("TerraUnits", key, "Icon")
end

function AssetCatalog.getUnitIcon(unitIdOrKey: string?): string?
	local key = AssetCatalog.resolveUnitKey(unitIdOrKey)
	return getNestedAsset("TerraUnits", key, "Icon") or getNestedAsset("TerraUnits", key, "Portrait")
end

function AssetCatalog.getUnitWireframe(unitIdOrKey: string?): string?
	local key = AssetCatalog.resolveUnitKey(unitIdOrKey)
	return getNestedAsset("TerraUnits", key, "Wireframe")
		or getNestedAsset("TerraUnits", key, "Icon")
		or getNestedAsset("TerraUnits", key, "Portrait")
end

function AssetCatalog.getBuildingIcon(buildingIdOrKey: string?): string?
	local key = AssetCatalog.resolveBuildingKey(buildingIdOrKey)
	return getNestedAsset("TerraBuildings", key, "Icon")
end

function AssetCatalog.getBuildingWireframe(buildingIdOrKey: string?): string?
	local key = AssetCatalog.resolveBuildingKey(buildingIdOrKey)
	return getNestedAsset("TerraBuildings", key, "Wireframe")
		or getNestedAsset("TerraBuildings", key, "Icon")
end

function AssetCatalog.getCommandIcon(commandKey: string?): string?
	if type(commandKey) ~= "string" then
		return nil
	end
	local mapped = COMMAND_KEY_MAP[commandKey] or commandKey
	return AssetCatalog.get("CommandIcons", mapped)
end

function AssetCatalog.hasAsset(category: string, key: string): boolean
	return AssetCatalog.get(category, key) ~= nil
end

function AssetCatalog.applyImageOrFallback(
	parent: Instance,
	assetId: string?,
	nameTag: string,
	fallbackBuilder: ((Instance) -> Instance?)?,
	imageProps: {[string]: any}?
): Instance?
	if isValidAssetId(assetId) then
		local img = Instance.new("ImageLabel")
		img.Name = "Asset_" .. nameTag
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Active = false
		img.Image = assetId :: string
		img.ScaleType = Enum.ScaleType.Fit
		if typeof(imageProps) == "table" then
			local anyImg: any = img
			for prop, value in imageProps do
				anyImg[prop] = value
			end
		end
		img.Parent = parent
		return img
	end
	if fallbackBuilder then
		return fallbackBuilder(parent)
	end
	return nil
end

function AssetCatalog.applyOrFallback(
	parent: Instance,
	category: string,
	key: string,
	fallbackBuilder: ((Instance) -> Instance?)?,
	imageProps: {[string]: any}?
): Instance?
	local assetId: string? = nil
	if category == "UI" then
		assetId = AssetCatalog.getUI(key)
	elseif category == "Backdrop" and key == "LobbyBackdrop" then
		assetId = AssetCatalog.getUI("LobbyBackdrop")
	elseif category == "Backdrop" and key == "MatchConsoleTexture" then
		assetId = AssetCatalog.getUI("BattleNetFrame")
	elseif category == "Emblems" and key == "TerranFederationEmblem" then
		assetId = AssetCatalog.getUI("TerranEmblem")
	elseif category == "RankBadges" then
		assetId = AssetCatalog.get(category, key) or AssetCatalog.getRankBadge()
	elseif category == "ResourceIcons" and key == "Minerals" then
		assetId = AssetCatalog.getUI("MineralsIcon")
	elseif category == "ResourceIcons" and key == "Gas" then
		assetId = AssetCatalog.getUI("GasIcon")
	elseif category == "ResourceIcons" and key == "Supply" then
		assetId = AssetCatalog.getUI("SupplyIcon")
	elseif category == "UnitPortraits" then
		assetId = AssetCatalog.getUnitPortrait(key)
	elseif category == "UnitIcons" then
		assetId = AssetCatalog.getUnitIcon(key)
	elseif category == "UnitWireframes" then
		assetId = AssetCatalog.getUnitWireframe(key)
	elseif category == "BuildingIcons" or category == "BuildingPortraits" then
		assetId = AssetCatalog.getBuildingIcon(key)
	elseif category == "BuildingWireframes" then
		assetId = AssetCatalog.getBuildingWireframe(key)
	elseif category == "CommandIcons" then
		assetId = AssetCatalog.getCommandIcon(key)
	else
		assetId = AssetCatalog.get(category, key)
	end
	return AssetCatalog.applyImageOrFallback(parent, assetId, key, fallbackBuilder, imageProps)
end

function AssetCatalog.getAllAssetIds(): {string}
	local result: {string} = {}
	local seen: {[string]: boolean} = {}

	local function push(value: any)
		if isValidAssetId(value) then
			local id = value :: string
			if not seen[id] then
				seen[id] = true
				table.insert(result, id)
			end
		end
	end

	local function collectRecursive(node: any)
		if typeof(node) ~= "table" then
			push(node)
			return
		end
		for _, child in node do
			if typeof(child) == "table" then
				collectRecursive(child)
			else
				push(child)
			end
		end
	end

	-- Prioritize lobby-visible visuals first (LobbyBackdrop + all 8 Battle.net/Console/Rank UI assets),
	-- then emblem, HUD resources, commands (incl. Patrol), buildings, units, and any remaining slots (31 total)
	push(AssetCatalog.getBackdrop())
	push(AssetCatalog.getTitleLogo())
	push(AssetCatalog.getTopBannerFrame())
	push(AssetCatalog.getBattleNetFrame())
	push(AssetCatalog.getConsolePanelFrame())
	push(AssetCatalog.getMetalButtonNormal())
	push(AssetCatalog.getMetalButtonHover())
	push(AssetCatalog.getInGameConsoleFrame())
	push(AssetCatalog.getRankBadge())
	push(AssetCatalog.getEmblem("Terra Federation"))
	push(AssetCatalog.getResourceIcon("Minerals"))
	push(AssetCatalog.getResourceIcon("Gas"))
	push(AssetCatalog.getResourceIcon("Supply"))
	collectRecursive(AssetCatalog.Assets.UI)
	collectRecursive(AssetCatalog.Assets.CommandIcons)
	collectRecursive(AssetCatalog.Assets.TerraBuildings)
	collectRecursive(AssetCatalog.Assets.TerraUnits)
	collectRecursive(AssetCatalog.Assets)

	return result
end

function AssetCatalog.getCatalogEntries()
	return AssetCatalog.Entries
end

return table.freeze(AssetCatalog)
