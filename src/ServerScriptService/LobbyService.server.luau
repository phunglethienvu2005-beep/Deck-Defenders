-- ServerScriptService/LobbyService.server.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local StageResolver = require(script.Parent:WaitForChild("StageResolver"))
local StageData = require(Modules:WaitForChild("StageData"))
local UnitLoadout = require(Modules:WaitForChild("UnitLoadout"))
local PlacementRules = require(Modules:WaitForChild("PlacementRules"))

local function getOrCreateFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local function getOrCreateRemote(parent, className, name)
	local r = parent:FindFirstChild(name)
	if not r then
		r = Instance.new(className)
		r.Name = name
		r.Parent = parent
	end
	return r
end

local Remotes = getOrCreateFolder(ReplicatedStorage, "Remotes")
local RF_GetLobbyData    = getOrCreateRemote(Remotes, "RemoteFunction", "GetLobbyData")
local RE_PartyUpdate     = getOrCreateRemote(Remotes, "RemoteEvent", "PartyUpdate")
local RE_PartyAction     = getOrCreateRemote(Remotes, "RemoteEvent", "PartyAction")
local RE_StartMatch      = getOrCreateRemote(Remotes, "RemoteEvent", "StartMatch")
local RE_Matchmaking     = getOrCreateRemote(Remotes, "RemoteEvent", "Matchmaking")
local RE_TeleportNotice  = getOrCreateRemote(Remotes, "RemoteEvent", "TeleportNotice")

local BATTLE_PLACE_ID = 0 -- Dat PlaceId con neu muon TeleportService qua place khac

local TIPS = {
	"Đặt Ice Hero ở các góc cua để làm chậm tối đa lượng quái!",
	"Nâng cấp tháp trước khi đặt mới sẽ tối ưu sát thương diện rộng.",
	"Độ khó Hard cho gấp đôi Yen và tăng tỉ lệ rớt vật phẩm quý!",
	"Chế độ Infinite cho phép kiếm Infinite Token đổi tướng độc quyền.",
	"Phối hợp buff hỗ trợ và làm chậm để qua các wave boss khó."
}

local playerProfiles = {}
local SummonTransaction = require(script.Parent:WaitForChild("SummonTransaction"))
local ProfileTemplate = require(ReplicatedStorage.Modules:WaitForChild("DeckProfileTemplate"))
local summonRemote = getOrCreateRemote(Remotes, "RemoteFunction", "DeckSummon")
local summonRandom = Random.new()
local persistentTest = RunService:IsStudio() and game:GetAttribute("DeckUsePersistentTestProfiles") == true
local profileStore
local profileLibrary
local sessions = {}
local loadingProfiles = {}
local savingSummons = {}
if persistentTest then
	profileLibrary = require(script.Parent:WaitForChild("DeckProfileStore"))
	profileStore = profileLibrary.New("DeckDefenders_Test_V1", ProfileTemplate)
end

local function openTestProfile(player)
	if not persistentTest or sessions[player] or loadingProfiles[player] then return end
	loadingProfiles[player] = true
	while profileLibrary.DataStoreState == "NotReady" and player.Parent == Players do task.wait(.1) end
	if player.Parent == Players and profileLibrary.DataStoreState == "Access" then
		local session = profileStore:StartSessionAsync("Player_" .. player.UserId, {
			Cancel = function() return player.Parent ~= Players end,
		})
		if session and player.Parent == Players then
			session:Reconcile()
			session.OnSessionEnd:Connect(function() sessions[player] = nil end)
			sessions[player] = session
		elseif session then
			session:EndSession()
		end
	end
	loadingProfiles[player] = nil
end
local parties = {}
local playerToParty = {}
local actionCooldowns = {}
local transferInProgress = false

local function checkCooldown(player, minInterval)
	local now = os.clock()
	local last = actionCooldowns[player.UserId] or -math.huge
	if now - last < (minInterval or 0.3) then
		return false
	end
	actionCooldowns[player.UserId] = now
	return true
end

local function getPlayerData(player)
	if playerProfiles[player.UserId] then
		return playerProfiles[player.UserId]
	end

	-- Seed only the designated developer's in-memory Studio profile.
	local isGemsTestAccount = RunService:IsStudio() and not persistentTest and player.UserId == 660950245
	local defaultData = {
		gold = 15000,
		gems = if isGemsTestAccount then 9999999999 else 850,
		level = StageResolver.DEMO_LEVEL,
		ownedUnits = {},
		loadout = table.clone(UnitLoadout.starters),
		progress = StageResolver.progress(),
		stats = {
			clears = 24,
			bestTime = "06:42"
		}
	}

	for _, id in ipairs(UnitLoadout.starters) do defaultData.ownedUnits[id] = 1 end
	if RunService:IsStudio() then
		for id, info in pairs(UnitLoadout.units) do
			if info.studioOnly then defaultData.ownedUnits[id] = 1 end
		end
	end
	player:SetAttribute("DeckOwnedUnits", HttpService:JSONEncode(defaultData.ownedUnits))
	player:SetAttribute("DeckLoadout", table.concat(defaultData.loadout, "|"))
	if RunService:IsStudio() then
		local summon = table.clone(ProfileTemplate)
		summon.Gems = defaultData.gems
		summon.Level = defaultData.level
		summon.OwnedUnits = table.clone(ProfileTemplate.OwnedUnits)
		summon.UnitLevels = table.clone(ProfileTemplate.UnitLevels)
		summon.UnitShards = {}
		defaultData.summon = summon
		defaultData.summonSequence = 0
		player:SetAttribute("DeckGems", summon.Gems)
	end
	playerProfiles[player.UserId] = defaultData
	return defaultData
end

local function refreshPersistentLobby(player, lobby)
	if not persistentTest then return true end
	local session = sessions[player]
	if not session or not session:IsActive() then return false end
	if lobby.summon ~= session.Data and not savingSummons[player] then
		local data = session.Data
		lobby.summon, lobby.summonSequence, lobby.lastSummon = data, data.SummonSequence, data.LastSummon
		lobby.gems, lobby.gold, lobby.level, lobby.loadout = data.Gems, data.Gold, data.Level, table.clone(data.Loadout)
		for id in pairs(data.OwnedUnits) do lobby.ownedUnits[id] = data.UnitLevels[id] or 1 end
		player:SetAttribute("DeckGems", data.Gems)
		player:SetAttribute("DeckOwnedUnits", HttpService:JSONEncode(lobby.ownedUnits))
		player:SetAttribute("DeckLoadout", table.concat(lobby.loadout, "|"))
	end
	return true
end

local tierOdds = { Rare = 65, Epic = 25, Legendary = 8.99, Mythic = 1, Secret = 0.01 }
local function availableBanner()
	local banner, counts = {}, {}
	for id, info in pairs(UnitLoadout.units) do
		if info.summonable then
			local model = ReplicatedStorage.Towers:FindFirstChild(id)
			if model and PlacementRules.validTemplate(model) then
				banner[id] = info
				counts[info.rarity] = (counts[info.rarity] or 0) + 1
			end
		end
	end
	return banner, counts
end

local Progression = require(script.Parent:WaitForChild("ProgressionAdapter"))
local ProgressionEvents = require(script.Parent:WaitForChild("ProgressionEvents"))
local Goals = require(script.Parent:WaitForChild("ProgressionState"))
local Attendance = require(script.Parent:WaitForChild("DailyAttendance"))
local History = require(script.Parent:WaitForChild("PlayerMatchHistory"))
local Statistics = require(script.Parent:WaitForChild("PlayerStatistics"))
local XP = require(script.Parent:WaitForChild("PlayerXP"))
local Index = require(ReplicatedStorage.Modules:WaitForChild("ProgressionUnitIndex"))
local Tutorial = require(ReplicatedStorage.Modules:WaitForChild("PlayerTutorial"))
local progressionRemote = getOrCreateRemote(Remotes, "RemoteFunction", "DeckProgression")
local lastProgressionRequest = {}
local progressionMatches = {}

local function publishProgression(player, lobby, draft)
	local session = sessions[player]
	if persistentTest then
		if not session or not session:IsActive() then return false end
		session.Data = draft
	end
	lobby.summon, lobby.level, lobby.gems = draft, draft.Level, draft.Gems
	player:SetAttribute("DeckGems", draft.Gems)
	player:SetAttribute("DeckLevel", draft.Level)
	player:SetAttribute("DeckXP", draft.XP or 0)
	player:SetAttribute("DeckXPRequired", XP.snapshot(draft).required)
	return true
end

local function stageProgression(profile, kind, result, count)
	local content = profile.ContentProgression
	local cursors = content and content.eventCursors
	return Progression.stageEvent(profile, {
		kind = kind, sequence = ((cursors and cursors[kind]) or 0) + 1, result = result, count = count,
	}, UnitLoadout.units, os.time())
end

local tutorialEvents = {unitPlaced = "unitPlaced", unitUpgraded = "unitUpgraded", waveCompleted = "waveCompleted"}
ProgressionEvents.bind(function(player, kind, result)
	if not RunService:IsStudio() or savingSummons[player] or player.Parent ~= Players then return end
	local lobby = getPlayerData(player)
	if not refreshPersistentLobby(player, lobby) then return end
	if kind == "matchStarted" then
		progressionMatches[player] = {xp = 0, units = {}}
	end
	if kind == "matchStarted" or kind == "unitEquipped" or kind == "stageSelected" then
		local draft, content = Progression.migrate(lobby.summon)
		if draft and Tutorial.advance(content.tutorial, kind) then publishProgression(player, lobby, draft) end
		return
	end
	local match = progressionMatches[player]
	if kind == "matchFinalized" and match then
		result = table.clone(result)
		result.xpBeforeFinalization = match.xp
		result.units = {}
		for unit in pairs(match.units) do table.insert(result.units, unit) end
		table.sort(result.units)
	end
	local draft, receipt = stageProgression(lobby.summon, kind, result)
	if draft then
		if tutorialEvents[kind] then Tutorial.advance(draft.ContentProgression.tutorial, tutorialEvents[kind]) end
		if kind == "matchFinalized" and receipt.xp > 0 then
			Tutorial.advance(draft.ContentProgression.tutorial, "rewardReceived")
		end
		if publishProgression(player, lobby, draft) and match then
			match.xp += receipt.xp
			if kind == "unitPlaced" and type(result) == "string" then match.units[result] = true end
			if kind == "matchFinalized" then progressionMatches[player] = nil end
		end
	end
end)

local function progressionSnapshot(lobby, profile, now)
	local content = profile.ContentProgression
	local rates = {}
	local banner, counts = availableBanner()
	for id, info in pairs(banner) do rates[id] = tierOdds[info.rarity] / counts[info.rarity] end
	return {
		goals = Goals.snapshot(content.goals, now), attendance = Attendance.snapshot(content.attendance, now),
		index = Index.snapshot(UnitLoadout.units, lobby.ownedUnits, rates),
		history = History.query(content.history, "QA"), stats = Statistics.snapshot(content.statistics, UnitLoadout.units, lobby.ownedUnits),
		tutorial = Tutorial.snapshot(content.tutorial), xp = XP.snapshot(profile), gems = profile.Gems,
	}
end

progressionRemote.OnServerInvoke = function(player, action, group, id, period)
	if not RunService:IsStudio() or savingSummons[player] then return {error = "Unavailable"} end
	if action ~= "snapshot" and action ~= "claim" and action ~= "skip" and action ~= "replay" and action ~= "tutorialUI" then
		return {error = "InvalidAction"}
	end
	local tickNow = os.clock()
	if tickNow - (lastProgressionRequest[player] or -math.huge) < .15 then return {error = "Busy"} end
	lastProgressionRequest[player] = tickNow
	local lobby = getPlayerData(player)
	if not refreshPersistentLobby(player, lobby) then return {error = "ProfileUnavailable"} end
	local now = os.time()
	local draft, content = Progression.migrate(lobby.summon)
	if not draft then return {error = content} end
	Goals.observeCollection(content.goals, UnitLoadout.units, lobby.ownedUnits, now)
	if action == "claim" then
		if player:GetAttribute("DeckMatchId") then return {error = "InMatch"} end
		local reward
		draft, reward = Progression.stageClaim(draft, {group = group, id = id, period = period}, now, true)
		if not draft then return {error = reward} end
		local revision = (draft.ContentProgression.claimRevision or 0) + 1
		draft.ContentProgression.claimRevision = revision
		if persistentTest then
			local session = sessions[player]
			savingSummons[player] = true
			session.Data = draft
			session:Save()
			local deadline = os.clock() + 12
			local function acknowledged()
				local saved = session.LastSavedData and session.LastSavedData.ContentProgression
				return saved and (saved.claimRevision or 0) >= revision
			end
			while session:IsActive() and not acknowledged() and os.clock() < deadline do task.wait(.12) end
			savingSummons[player] = nil
			if not session:IsActive() or not acknowledged() then
				if session:IsActive() then session:EndSession() end
				return {error = "SavePending"}
			end
		end
	elseif action == "skip" then
		Tutorial.skip(content.tutorial)
	elseif action == "replay" then
		Tutorial.replay(content.tutorial)
	elseif action == "tutorialUI" then
		-- These cosmetic steps grant nothing. Gameplay steps only advance server-side.
		if group ~= "collectionOpened" and group ~= "playOpened" then
			return {error = "InvalidStep"}
		end
		Tutorial.advance(content.tutorial, group)
	end
	if action ~= "snapshot" and not publishProgression(player, lobby, draft) then return {error = "ProfileUnavailable"} end
	return progressionSnapshot(lobby, draft, now)
end

summonRemote.OnServerInvoke = function(player, count, sequence)
	if not RunService:IsStudio() or player:GetAttribute("DeckMatchId") then return {error = "Unavailable"} end
	if count ~= 0 and count ~= 1 and count ~= 10 then return {error = "InvalidCount"} end
	local lobby = getPlayerData(player)
	if savingSummons[player] then return {error = "SavePending"} end
	if not refreshPersistentLobby(player, lobby) then return {error = "ProfileUnavailable"} end
	local data = lobby.summon
	local banner, counts = availableBanner()
	if count == 0 then
		local rates = {}
		for id, info in pairs(banner) do rates[id] = tierOdds[info.rarity] / counts[info.rarity] end
		return {gems = data.Gems, legendary = data.LegendaryPity, mythic = data.MythicPity,
			sequence = lobby.summonSequence, rates = rates}
	end
	if typeof(sequence) ~= "number" then return {error = "InvalidSequence"} end
	if sequence == lobby.summonSequence and lobby.lastSummon then return lobby.lastSummon end
	if sequence ~= lobby.summonSequence + 1 then return {error = "InvalidSequence"} end
	if not checkCooldown(player, 0.35) then return {error = "Busy"} end
	local staged, results = SummonTransaction.stage(data, banner, count, summonRandom)
	if not staged then return {error = results} end
	local progressed = stageProgression(staged, "summonCommitted", nil, count)
	if progressed then staged = progressed end
	local receipt = {gems = staged.Gems, legendary = staged.LegendaryPity, mythic = staged.MythicPity,
		sequence = sequence, results = results}
	if persistentTest then
		local session = sessions[player]
		savingSummons[player] = true
		staged.SummonSequence, staged.LastSummon = sequence, receipt
		staged.Loadout = table.clone(lobby.loadout)
		session.Data = staged
		session:Save()
		local deadline = os.clock() + 12
		while session:IsActive() and os.clock() < deadline
			and (session.LastSavedData.SummonSequence or 0) < sequence do task.wait(.12) end
		savingSummons[player] = nil
		if (session.LastSavedData.SummonSequence or 0) < sequence then
			-- The write may have succeeded without an acknowledgement. Require a fresh session before retrying.
			session:EndSession()
			return {error = "SavePending"}
		end
	end
	lobby.summon = staged
	lobby.summonSequence = sequence
	lobby.gems = staged.Gems
	for id in pairs(staged.OwnedUnits) do lobby.ownedUnits[id] = staged.UnitLevels[id] or 1 end
	lobby.lastSummon = receipt
	player:SetAttribute("DeckGems", staged.Gems)
	player:SetAttribute("DeckOwnedUnits", HttpService:JSONEncode(lobby.ownedUnits))
	return lobby.lastSummon
end

local function equippedUnits(profile)
	local units = {}
	for slot = 1, UnitLoadout.slotCount do
		local id = profile.loadout[slot]
		local info = id and UnitLoadout.units[id]
		units[slot] = if info then {id = id, name = info.name, level = profile.ownedUnits[id], cost = info.price} else false
	end
	return units
end

local function serializeParty(party)
	local membersList = {}
	for _, member in ipairs(party.members) do
		local prof = getPlayerData(member)
		table.insert(membersList, {
			userId = member.UserId,
			name = member.Name,
			displayName = member.DisplayName,
			isLeader = (member == party.leader),
			equippedUnits = equippedUnits(prof)
		})
	end

	return {
		id = party.id,
		leaderUserId = party.leader.UserId,
		members = membersList,
		stage = party.selectedStage,
		isPublic = party.isPublic,
		maxMembers = 4
	}
end

local function syncParty(party)
	if not party then return end
	local payload = serializeParty(party)
	for _, member in ipairs(party.members) do
		RE_PartyUpdate:FireClient(member, payload)
	end
	update3DPartyPlatforms(party)
end

local partyPlatformCache = {}

function update3DPartyPlatforms(party)
	local folder = workspace:FindFirstChild("PartyPlatforms")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "PartyPlatforms"
		folder.Parent = workspace
	end

	local baseCFrame = CFrame.new(0, 5, 0)
	local lobbySpawn = workspace:FindFirstChild("LobbySpawn") or workspace:FindFirstChild("SpawnLocation")
	if lobbySpawn then
		baseCFrame = lobbySpawn.CFrame * CFrame.new(0, 0, -35)
	end

	local partyFolder = folder:FindFirstChild(party.id)
	if not partyFolder then
		partyFolder = Instance.new("Folder")
		partyFolder.Name = party.id
		partyFolder.Parent = folder
	end

	for slotIndex = 1, 4 do
		local padName = "SlotPad_" .. slotIndex
		local pad = partyFolder:FindFirstChild(padName)
		if not pad then
			pad = Instance.new("Part")
			pad.Name = padName
			pad.Shape = Enum.PartType.Cylinder
			pad.Size = Vector3.new(0.5, 7, 7)
			pad.Anchored = true
			pad.CanCollide = true
			pad.Material = Enum.Material.Neon
			pad.Parent = partyFolder

			local stroke = Instance.new("SelectionBox")
			stroke.Name = "Border"
			stroke.Adornee = pad
			stroke.Color3 = Color3.fromRGB(0, 220, 255)
			stroke.Parent = pad
		end

		local offset = Vector3.new((slotIndex - 2.5) * 8.5, 0, 0)
		pad.CFrame = (baseCFrame * CFrame.new(offset)) * CFrame.Angles(0, 0, math.rad(90))

		local member = party.members[slotIndex]
		local bb = pad:FindFirstChild("SlotBillboard")
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = "SlotBillboard"
			bb.Size = UDim2.new(0, 160, 0, 50)
			bb.StudsOffset = Vector3.new(0, 4.5, 0)
			bb.AlwaysOnTop = true
			bb.Enabled = false -- Ẩn chữ màu xanh/vàng lơ lửng theo yêu cầu
			bb.Parent = pad

			local lbl = Instance.new("TextLabel")
			lbl.Name = "Title"
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.FredokaOne
			lbl.TextScaled = true
			lbl.Visible = false -- Ẩn nhãn chữ
			lbl.Parent = bb
		end

		local lbl = bb:FindFirstChild("Title")
		bb.Enabled = false
		if lbl then
			lbl.Visible = false
		end
	end
end

local function cleanPartyPlatforms(partyId)
	local folder = workspace:FindFirstChild("PartyPlatforms")
	if folder then
		local p = folder:FindFirstChild(partyId)
		if p then p:Destroy() end
	end
end

local function createParty(leader)
	local partyId = "PARTY_" .. HttpService:GenerateGUID(false):sub(1, 8)
	local party = {
		id = partyId,
		leader = leader,
		members = { leader },
		selectedStage = {
			mode = "Story",
			worldId = "world_1",
			act = 1,
			difficulty = "Normal"
		},
		isPublic = true,
		inMatch = false
	}

	parties[partyId] = party
	playerToParty[leader] = partyId
	syncParty(party)
	return party
end

local function leaveParty(player, createReplacement)
	local partyId = playerToParty[player]
	if not partyId then return end

	local party = parties[partyId]
	if not party then
		playerToParty[player] = nil
		return
	end

	for i, m in ipairs(party.members) do
		if m == player then
			table.remove(party.members, i)
			break
		end
	end
	playerToParty[player] = nil

	if #party.members == 0 then
		parties[partyId] = nil
		cleanPartyPlatforms(partyId)
	else
		if party.leader == player then
			party.leader = party.members[1]
		end
		syncParty(party)
	end

	if createReplacement ~= false then createParty(player) end
end

local function joinParty(player, targetPartyId)
	local party = parties[targetPartyId]
	if not party or not party.isPublic or playerToParty[player] == targetPartyId or #party.members >= 4 or party.inMatch then
		return false, "Phòng đã đầy hoặc đang trong trận"
	end

	leaveParty(player, false)

	table.insert(party.members, player)
	playerToParty[player] = party.id
	syncParty(party)
	return true
end

local lobbyReadAt = {}
RF_GetLobbyData.OnServerInvoke = function(player)
	local now = os.clock()
	if now - (lobbyReadAt[player] or -math.huge) < 0.5 then return nil end
	lobbyReadAt[player] = now
	local data = getPlayerData(player)
	if not refreshPersistentLobby(player, data) then return nil end
	local partyId = playerToParty[player]
	local party = partyId and parties[partyId]
	if not party then
		party = createParty(player)
	end

	return {
		profile = data,
		party = serializeParty(party),
		worlds = StageData.GetAllWorlds(),
		modes = StageData.MODES
	}
end

local function isValidStage(player, mode, worldId, act, difficulty)
    if typeof(worldId) ~= "string" or typeof(act) ~= "number" then return false end
    if difficulty ~= "Normal" and difficulty ~= "Hard" then return false end
    local validMode = false
    for _, category in pairs(StageData.MODES) do
        for _, entry in ipairs(category) do
            if entry.id == mode then validMode = true; break end
        end
    end
    return validMode and StageResolver.resolve(worldId, act, difficulty, getPlayerData(player)) ~= nil
end

RE_PartyAction.OnServerEvent:Connect(function(player, action, payload)
	if not checkCooldown(player, 0.25) then return end

	local partyId = playerToParty[player]
	local party = partyId and parties[partyId]
	if action == "Equip" or action == "Unequip" or action == "UnequipAll" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not party or party.inMatch or player:GetAttribute("DeckMatchId") or not root or not root:IsA("BasePart")
			or PlacementRules.inBattle(root.Position, 200) then
			RE_PartyAction:FireClient(player, "LoadoutResult", action, "LobbyOnly")
			return
		end
		local profile = getPlayerData(player)
		if savingSummons[player] or not refreshPersistentLobby(player, profile) then
			RE_PartyAction:FireClient(player, "LoadoutResult", action, "ProfileUnavailable")
			return
		end
		local changed, reason = UnitLoadout.change(profile.loadout, profile.ownedUnits, action, payload)
		if changed then
			if persistentTest then sessions[player].Data.Loadout = table.clone(profile.loadout) end
			if action == "Equip" then ProgressionEvents.record(player, "unitEquipped") end
			local encoded = table.concat(profile.loadout, "|")
			player:SetAttribute("DeckLoadout", encoded)
			syncParty(party)
			RE_PartyAction:FireClient(player, "LoadoutResult", action, "OK")
		else
			RE_PartyAction:FireClient(player, "LoadoutResult", action, reason)
		end
		return
	end
	if not party or party.inMatch then return end

	if action == "SetStage" and party.leader == player then
		if typeof(payload) ~= "table" then return end
		local worldId = payload.worldId
		local act = payload.act
		local difficulty = payload.difficulty or "Normal"
		local mode = payload.mode or "Story"

		if isValidStage(player, mode, worldId, act, difficulty) then
			party.selectedStage = {
				mode = mode,
				worldId = worldId,
				act = act,
				difficulty = difficulty
			}
			ProgressionEvents.record(player, "stageSelected")
			syncParty(party)
		end

	elseif action == "Leave" then
		leaveParty(player)

	elseif action == "Kick" and party.leader == player then
		local targetUserId = tonumber(payload)
		if targetUserId and targetUserId ~= player.UserId then
			for _, m in ipairs(party.members) do
				if m.UserId == targetUserId then
					leaveParty(m)
					break
				end
			end
		end

	elseif action == "TogglePublic" and party.leader == player then
		party.isPublic = not party.isPublic
		syncParty(party)

	elseif action == "Join" then
		if typeof(payload) == "string" then joinParty(player, payload) end
	end
end)

RE_Matchmaking.OnServerEvent:Connect(function(player, mode, worldId, act, diff)
	if not checkCooldown(player, 1.0) or not isValidStage(player, mode, worldId, act, diff) then return end
	local currentParty = parties[playerToParty[player]]
	if currentParty and currentParty.inMatch then return end

	for _, party in pairs(parties) do
		if party ~= currentParty and party.isPublic and #party.members < 4 and not party.inMatch then
			local s = party.selectedStage
			if s.mode == mode and s.worldId == worldId and s.act == act and s.difficulty == diff then
				joinParty(player, party.id)
				return
			end
		end
	end

	local partyId = playerToParty[player]
	local party = partyId and parties[partyId]
	if party and party.leader == player then
		party.selectedStage = {
			mode = mode,
			worldId = worldId,
			act = act,
			difficulty = diff
		}
		party.isPublic = true
		syncParty(party)
	end
end)

RE_StartMatch.OnServerEvent:Connect(function(player)
	if not checkCooldown(player, 1.5) then return end

	local partyId = playerToParty[player]
	local party = partyId and parties[partyId]
	if transferInProgress or not party or party.leader ~= player or party.inMatch then
		return
	end

	local s = party.selectedStage
	local stage = StageResolver.resolve(s.worldId, s.act, s.difficulty, getPlayerData(player))
	if not stage then return end
	if workspace:GetAttribute("GamePhase") ~= "WaitingForStart" then return end
	if not isValidStage(player, s.mode, s.worldId, s.act, s.difficulty) then
		return
	end

	for _, member in ipairs(party.members) do
		local prof = getPlayerData(member)
		if not StageResolver.resolve(s.worldId, s.act, s.difficulty, prof) then return end
		if not UnitLoadout.hasUnits(table.concat(prof.loadout, "|")) then
			local locationChanged = Remotes:FindFirstChild("LocationChanged")
			if locationChanged then locationChanged:FireClient(player, "LoadoutEmpty") end
			return
		end
	end

	party.inMatch = true
	transferInProgress = true

	local worldInfo = StageData.GetWorld(s.worldId)
	local actInfo = StageData.GetAct(s.worldId, s.act)
	local mapName = (worldInfo and worldInfo.name or "World") .. " - " .. (actInfo and actInfo.name or ("Act " .. s.act))
	local tip = TIPS[math.random(1, #TIPS)]

	for _, member in ipairs(party.members) do
		RE_TeleportNotice:FireClient(member, {
			mapName = mapName,
			difficulty = s.difficulty,
			tip = tip
		})
	end

	task.wait(1.5)
	if parties[party.id] ~= party or party.leader ~= player or workspace:GetAttribute("GamePhase") ~= "WaitingForStart" then
		party.inMatch = false
		transferInProgress = false
		return
	end

	if BATTLE_PLACE_ID > 0 and not RunService:IsStudio() then
		local ok, code = pcall(function()
			return TeleportService:ReserveServer(BATTLE_PLACE_ID)
		end)
		if ok and code then
			local options = Instance.new("TeleportOptions")
			options.ReservedServerAccessCode = code
			options:SetTeleportData({
				partyId = party.id,
				stage = s,
				leader = party.leader.UserId,
				members = serializeParty(party).members
			})
			pcall(function()
				TeleportService:TeleportAsync(BATTLE_PLACE_ID, party.members, options)
			end)
		end
	else
		-- Single Place mode: Dịch chuyển nội bộ sang khu Battle
		local battleSpawn = workspace:FindFirstChild("BattleSpawn") or workspace:FindFirstChild("Map")
		local spawnCFrame = CFrame.new(700, 5, -490)
		if battleSpawn and battleSpawn:IsA("BasePart") then
			spawnCFrame = battleSpawn.CFrame + Vector3.new(0, 3, 0)
		end

		for _, member in ipairs(party.members) do
			local char = member.Character
			if char then
				StageResolver.select(member, stage)
				char:PivotTo(spawnCFrame + Vector3.new(math.random(-4, 4), 0, math.random(-4, 4)))
			end
			local locEvent = Remotes:FindFirstChild("LocationChanged")
			if locEvent then
				locEvent:FireClient(member, "Battle")
			end
		end

	end
	party.inMatch = false
	transferInProgress = false
end)

Players.PlayerAdded:Connect(function(player)
	createParty(player)
	task.spawn(openTestProfile, player)
end)

Players.PlayerRemoving:Connect(function(player)
	lastProgressionRequest[player] = nil
	progressionMatches[player] = nil
	local session = sessions[player]
	if session then session:EndSession() end
	leaveParty(player, false)
	playerProfiles[player.UserId] = nil
	actionCooldowns[player.UserId] = nil
	lobbyReadAt[player] = nil
end)

print("[LobbyService] Anime Crusaders X Lobby System Online.")

