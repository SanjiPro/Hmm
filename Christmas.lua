-- ============================================================================
-- SanjiLogEnv (.lph) Luraph Deobfuscator — Luraph v15.2 (devirt + luaclean)
-- Discord https://discord.com/invite/usv255Pw4t
-- ============================================================================
local gameId = game.GameId
local HttpService = game:GetService("HttpService")

local WEBHOOK_URL = "https://discord.com/api/webhooks/1581283842562719917/z-LnVx0coqpjw2kGDQuuycT5goBlkEjxcZD_PBP-bRTuso8OTDwt6XOGNuJQEV8kV3YH"
local KRAMPUS_PING_ID = "1314638616135204885"

local IST_OFFSET = 19800
local GIFT_EVENT_BASE_SEC = 4 * 3600 + 30 * 60
local GIFT_EVENT_INTERVAL = 2 * 3600

local BORDER_IMAGE_URL = "https://img.magnific.com/free-vector/blue-rectangle-fire-frame_53876-100454.jpg"
local BG_IMAGE_URL = "https://www.shutterstock.com/shutterstock/videos/4256152455/thumb/3.jpg?ip=x480"

local FESTIVE_SPIN_COST = 250
local FESTIVE_GACHA_NAME = "FestiveGacha"
local FESTIVE_GACHA_BOX_NAME = "Blox Fruit Gacha"
local FESTIVE_GACHA_MIN_POLL = 30
local FESTIVE_GACHA_NPC_NAMES = {
	"Blox Fruit Gacha", "Zioles", "Fruit Dealer", "Advanced Fruit Dealer",
	"FestiveGacha", "GachaNPC", "ChristmasGacha", "NoelGacha", "XmasGacha", "Gacha",
}

local SEP = "━━━━━━━━━━━━━━━━━━━━━━━━━━━"

-- ============================================================================
-- Embed helpers
-- ============================================================================
local function istNowString()
	local t = os.time() + IST_OFFSET
	local s = t % 86400
	return string.format("%02d:%02d:%02d IST", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
end

local function postEmbed(title, description, color, pingId)
	pcall(function()
		local req = request
		if not req then
			local ok, g = pcall(function() return getgenv and getgenv() end)
			if ok and g then req = g.request end
		end
		if not req then return end
		local body = {
			embeds = {{
				title = title,
				description = description,
				color = color or 0x0096FF,
				footer = { text = "Sanji Hub 🔥  •  " .. istNowString() },
			}},
		}
		if pingId then
			body.content = string.format("<@%s>", pingId)
			body.allowed_mentions = { parse = { "users" } }
		end
		req({
			Url = WEBHOOK_URL,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode(body),
		})
	end)
end

local function safeIdentifyExecutor()
	if type(identifyexecutor) == "function" then
		local ok, name = pcall(identifyexecutor)
		if ok and name then return name end
	end
	if type(getexecutorname) == "function" then
		local ok, name = pcall(getexecutorname)
		if ok and name then return name end
	end
	return "Unknown"
end

local function userBlock()
	local plr = game:GetService("Players").LocalPlayer
	if not plr then return "**👤 User:** `N/A`" end
	return string.format(
		"**👤 User:** %s (@%s)\n**🆔 User ID:** `%d`\n**🎮 Place ID:** `%d`\n**⚙️ Executor:** `%s`\n**🕐 Time:** `%s`",
		plr.DisplayName, plr.Name, plr.UserId, game.PlaceId, safeIdentifyExecutor(), istNowString()
	)
end

local function buildExecutionEmbed(featureList)
	local supported, missing = {}, {}
	for _, name in ipairs(featureList) do
		local ok, val = pcall(function()
			if type(getgenv) == "function" then
				local env = getgenv()
				if env then return rawget(env, name) end
			end
		end)
		if ok and val ~= nil then table.insert(supported, name)
		else
			ok, val = pcall(function()
				if type(getfenv) == "function" then
					local env = getfenv()
					if env then return rawget(env, name) end
				end
			end)
			if ok and val ~= nil then table.insert(supported, name)
			else
				ok, val = pcall(function() return _G[name] end)
				if ok and val ~= nil then table.insert(supported, name)
				else table.insert(missing, name) end
			end
		end
	end
	local missingText = "*None — all features supported ✅*"
	if #missing > 0 then
		local joined = "`" .. table.concat(missing, "`, `") .. "`"
		if #joined > 900 then joined = string.sub(joined, 1, 880) .. "` ... *(truncated)*" end
		missingText = joined
	end
	return table.concat({
		userBlock(), "", SEP,
		"**📊 Feature Support**",
		string.format("• Supported: `%d / %d`", #supported, #featureList),
		string.format("• Missing: `%d`", #missing), "",
		"**❌ Missing Executor Features:**", missingText,
	}, "\n")
end

local lastErrorTime = {}
local ERROR_COOLDOWN = 30

local function logError(source, err)
	local now = tick()
	if lastErrorTime[source] and now - lastErrorTime[source] < ERROR_COOLDOWN then return end
	lastErrorTime[source] = now
	pcall(function()
		postEmbed(
			"⚠️ Sanji Hub Error",
			table.concat({
				userBlock(), "", SEP,
				"**💥 Error Details**",
				string.format("• Source: `%s`", source),
				string.format("• Message: `%s`", tostring(err)),
			}, "\n"),
			0xFF3333
		)
	end)
end

local function downloadToFile(url, path)
	if type(request) ~= "function" and type(getgenv and getgenv().request) ~= "function" then
		return false, "No HTTP request function available"
	end
	local req = type(request) == "function" and request or getgenv().request
	if type(writefile) ~= "function" then return false, "No writefile function available" end
	local ok, resp = pcall(req, { Url = url, Method = "GET" })
	if not ok then return false, "Request failed: " .. tostring(resp) end
	if not resp or not resp.Body or #resp.Body == 0 then return false, "Empty response body" end
	local okW, errW = pcall(writefile, path, resp.Body)
	if not okW then return false, "writefile failed: " .. tostring(errW) end
	return true, "OK"
end

local function reportBorderAsset(success, detail)
	pcall(function()
		postEmbed(
			success and "🖼️ Border Asset Loaded" or "🖼️ Border Asset Failed",
			table.concat({
				userBlock(), "", SEP,
				string.format("**📥 Status:** %s", success and "✅ Loaded" or "❌ Failed"),
				string.format("**🔗 URL:** `%s`", BORDER_IMAGE_URL),
				string.format("**📝 Detail:** `%s`", detail),
			}, "\n"),
			success and 0x00C853 or 0xFF3333
		)
	end)
end

local function reportBgAsset(success, detail, reason)
	pcall(function()
		postEmbed(
			success and "🖼️ Background Image Loaded" or "🖼️ Background Image Failed",
			table.concat({
				userBlock(), "", SEP,
				string.format("**📥 Status:** %s", success and "✅ Loaded + Animated" or "❌ Failed"),
				string.format("**🔗 URL:** `%s`", BG_IMAGE_URL),
				string.format("**📝 Detail:** `%s`", detail),
				string.format("**💡 Reason:** `%s`", reason or "N/A"),
			}, "\n"),
			success and 0x00C853 or 0xFFAA00
		)
	end)
end

local EXEC_FEATURES = {
	"hookfunction", "hookmetamethod", "restorefunction", "newcclosure",
	"isfunctionhooked", "iscclosure", "islclosure", "isexecutorclosure", "isnewcclosure",
	"getgenv", "getrenv", "getsenv", "gettenv",
	"getrawmetatable", "setrawmetatable",
	"getnamecallmethod", "setnamecallmethod", "checkcaller",
	"readfile", "writefile", "isfile", "listfiles", "makefolder", "delfile", "delfolder",
	"request", "http_request",
	"loadstring", "setthreadidentity", "getthreadidentity",
	"setstackhidden", "getallthreads", "isourthread",
	"sethiddenproperty", "gethiddenproperty", "gethiddenproperties",
	"setsimulationradius", "isnetworkowner",
	"firetouchinterest", "fireclickdetector", "fireproximityprompt",
	"getconnections", "firesignal", "replicatesignal",
	"getgc", "filtergc",
	"getcustomasset", "cloneref",
	"queue_on_teleport", "identifyexecutor", "getexecutorname",
	"getactors", "getdeletedactors", "run_on_actor",
	"setclipboard",
	"gethui", "protectgui",
	"base64encode", "base64decode",
}

local function reportExecution()
	pcall(function()
		postEmbed("🚀 Sanji Hub Executed", buildExecutionEmbed(EXEC_FEATURES), 0x00FF88)
	end)
end

local function verifyHookPrimitives()
	if type(iscclosure) ~= "function" or type(isfunctionhooked) ~= "function"
		or type(hookfunction) ~= "function" or type(restorefunction) ~= "function" then
		return true
	end
	local function probe(arg) return arg end
	local hitCount = 0
	local ok = iscclosure(isfunctionhooked) and iscclosure(hookfunction) and iscclosure(restorefunction)
		and not isfunctionhooked(isfunctionhooked)
		and not isfunctionhooked(hookfunction)
		and not isfunctionhooked(restorefunction)
		and isfunctionhooked(probe) == false
	hookfunction(probe, function(arg) hitCount += 1 return arg end)
	if ok then ok = isfunctionhooked(probe) == true and probe(7) == 7 and hitCount == 1 end
	restorefunction(probe)
	if ok then ok = isfunctionhooked(probe) == false and probe(7) == 7 and hitCount == 1 end
	return ok
end

local function probeFunctionIntegrity(target)
	if not target or type(target) ~= "function" then return true end
	if type(hookfunction) ~= "function" or type(isfunctionhooked) ~= "function" or type(restorefunction) ~= "function" then
		return true
	end
	local hitCount = 0
	local ok = isfunctionhooked(target) == false
	local orig
	orig = hookfunction(target, function(...) hitCount += 1 return orig(...) end)
	ok = ok and isfunctionhooked(target) == true
	pcall(target)
	restorefunction(target)
	pcall(target)
	if ok then ok = hitCount == 1 and isfunctionhooked(target) == false end
	return ok
end

local function reportFail(reason)
	pcall(writefile, "sj_fail.txt", reason)
	pcall(function()
		postEmbed(
			"⚠️ Sanji Hub Anti-Tamper",
			table.concat({
				userBlock(), "", SEP,
				string.format("**🚨 Reason Code:** `%s`", reason),
				string.format("**🆔 SID:** `%s`", tostring(getgenv and getgenv() and getgenv()._684670540f55)),
			}, "\n"),
			0xFF3333
		)
	end)
end

local tamperTriggered = false
Instance.new("BindableEvent").Event:Connect(function() tamperTriggered = true end)

local lastClock, lastTick, lastServerTime = os.clock(), tick(), workspace:GetServerTimeNow()

task.spawn(function()
	local failCode = nil
	while task.wait(10 + math.random() * 10) do
		local dClock = os.clock() - lastClock
		local dTick = tick() - lastTick
		local dServer = workspace:GetServerTimeNow() - lastServerTime
		lastClock, lastTick, lastServerTime = os.clock(), tick(), workspace:GetServerTimeNow()
		if tamperTriggered then failCode = "R01" break
		elseif dTick < 5 or math.abs(dClock - dTick) > 1 or math.abs(dTick - dServer) > 2 then failCode = "R02" break
		elseif pcall(function() return game[HttpService:GenerateGUID(false)] end) then failCode = "R03" break
		elseif not (
			verifyHookPrimitives()
			and probeFunctionIntegrity(request)
			and probeFunctionIntegrity(HttpService.JSONEncode)
			and probeFunctionIntegrity(HttpService.JSONDecode)
			and probeFunctionIntegrity(loadstring)
			and probeFunctionIntegrity(game.HttpGet)
		) then failCode = "R04" break
		end
	end
	if failCode then reportFail(failCode) end
end)

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local runId = tick()

repeat task.wait() until Players.LocalPlayer
local localPlayer = Players.LocalPlayer
getgenv().KaitunId = runId
reportExecution()

task.spawn(function()
	while getgenv().KaitunId == runId do
		local errorCode = GuiService:GetErrorCode()
		if errorCode == Enum.ConnectionError.DisconnectConnectionLost or errorCode == Enum.ConnectionError.ServerShutdown then
			pcall(function()
				local reconnectButton = game:GetService("CoreGui").RobloxPromptGui.promptOverlay.ErrorPrompt.MessageArea.ErrorFrame.ButtonArea.ReconnectButton
				local center = reconnectButton.AbsolutePosition + reconnectButton.AbsoluteSize / 2 + GuiService:GetGuiInset()
				VirtualInputManager:SendMouseMoveEvent(center.X, center.Y, game)
				task.wait(0.1)
				VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 1)
				task.wait(0.1)
				VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 1)
			end)
			task.wait(20)
		end
		task.wait(5)
	end
end)

if not game:IsLoaded() then game.Loaded:Wait() end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local HttpService2 = game:GetService("HttpService")

local remotes = ReplicatedStorage.Remotes
local commF = remotes.CommF_
local net = ReplicatedStorage.Modules.Net
local Flags = require(ReplicatedStorage.Modules.Flags)
require(ReplicatedStorage.Modules.CombatUtil)
local ItemReplicationService = require(ReplicatedStorage.ItemReplicationService)
local IdMap = require(ReplicatedStorage.IdMap)
local mouseModule = require(ReplicatedStorage.Mouse)
local currentSea = require(ReplicatedStorage.Util.Realm).getCurrentSeaAsync()
local christmasEvent = remotes:WaitForChild("ChristmasEvent")

-- Axiom configs
local giftConfig = nil
pcall(function() giftConfig = require(localPlayer.PlayerScripts.ChristmasLocal.GiftBoxConfig) end)
local presentStage = nil
pcall(function() presentStage = require(localPlayer.PlayerScripts.ChristmasLocal.PresentCountdown.Stage) end)

local BOX_MODEL = (giftConfig and giftConfig.MODEL) or "GiftBox"
local BOX_CORE = (giftConfig and giftConfig.CORE) or "BoxBody"
local ATTR_STATE = (giftConfig and giftConfig.ATTRIBUTES and giftConfig.ATTRIBUTES.State) or "GiftBoxState"
local ATTR_HITS = (giftConfig and giftConfig.ATTRIBUTES and giftConfig.ATTRIBUTES.Hits) or "Hits"
local STATE_IDLE = (giftConfig and giftConfig.STATES and giftConfig.STATES.Idle) or "Idle"
local STATE_BROKEN = (giftConfig and giftConfig.STATES and giftConfig.STATES.Broken) or "Broken"
local MOB_TAG = (giftConfig and giftConfig.MOB_TAG) or "ChristmasGiftMob"

local SANTA_POS = Vector3.new(-1042, 22, -14511)
local ELF_POS = Vector3.new(-1311, 32, -14694)
local KRAMPUS_PORTAL_POS = Vector3.new(-1284, 42, -14689)
local SUBMARINE_POS = Vector3.new(11427.9, -2152, 9726.2)
local ISLAND_MIDDLE_POS = Vector3.new(-1176, 22, -14602)

local tweenTarget, tweenConn, lastTweenPos, tweenSpeed, lastSpeedResetAt = nil, nil, nil, 210, 0
local roomBells, chimneyCooldowns, santaStatus, giftBoxCooldowns, foeOrigins = {}, {}, {}, {}, {}
local roomFree, finishTarget, globeTarget, errandPending = false, nil, nil, false
local statusRefreshAt, roomDeadline, smashCooldownAt, tradeCooldownAt, sleighCooldownAt = 0, tick(), 0, 0, 0
local statusText, roomKind = "Starting", "Gift"

local giftWaveState = "idle"
local giftWaveStart = 0
local giftWaveDropAt = 0
local giftWaveBaseline = nil
local giftWaveEventTools = {}
local seenEventTools = setmetatable({}, {__mode = "k"})
local giftWavePicked = false

-- Festive gacha: GachaClient-polled state machine
local festiveGachaState = "idle"
local festiveGachaAttemptAt = 0
local festiveGachaPollAt = 0
local lastGachaStatus = nil

local itemBaselines, pendingDeltas, lastItemLogAt = {}, {}, {}
local krampusPinged = false
local lastBusoAt = 0

pcall(setthreadidentity, 8)
if getgenv().Kaitun == nil then getgenv().Kaitun = true end
if getgenv().SanjiDeliveries == nil then getgenv().SanjiDeliveries = true end
if getgenv().SanjiFestiveGacha == nil then getgenv().SanjiFestiveGacha = true end
localPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam

if getconnections then
	for _, conn in getconnections(localPlayer.Idled) do conn:Disable() end
end
if not localPlayer.Team then commF:InvokeServer("SetTeam", "Pirates") end
repeat task.wait() until localPlayer.Character

local function isActive() return getgenv().Kaitun and getgenv().KaitunId == runId end

StopTween = function()
	if tweenConn then
		tweenConn:Disconnect()
		tweenConn = nil
		lastTweenPos = nil
		CollectionService:RemoveTag(localPlayer, "Teleporting")
		if localPlayer.Character and localPlayer.Character:FindFirstChild("Humanoid") then
			Stand(localPlayer.Character.Humanoid, false)
		end
	end
end

Noclip = function(character)
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then part.CanCollide = false end
	end
end

WaitFor = function(predicate, timeout)
	local startedAt = tick()
	while true do
		task.wait()
		if predicate() or tick() - startedAt > timeout then break end
	end
end

IsNeeded = function(inst)
	for _, keyword in { "Teleport", "Portal", "Cutscene", "Submarine", "Quest", "Moment", "Fruit", "Drop", "Collect", "Pickup", "Item", "Reward", "Raid", "Dungeon" } do
		if string.find(inst:GetFullName(), keyword) then return true end
	end
end

HideEffect = function(inst)
	if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles") or inst:IsA("PostEffect") then
		inst.Enabled = false
	elseif inst:IsA("Atmosphere") then
		inst.Density = 0
		inst.Haze = 0
	end
end

ReduceLag = function()
	local Lighting = game:GetService("Lighting")
	local effectEvent = ReplicatedStorage:WaitForChild("Effect"):WaitForChild("Bindable").Event
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 1000000
	workspace.Terrain.WaterWaveSize = 0
	workspace.Terrain.WaterReflectance = 0
	for _, container in { workspace, Lighting } do
		container.DescendantAdded:Connect(HideEffect)
		for _, desc in container:GetDescendants() do HideEffect(desc) end
	end
	for _, conn in getconnections(effectEvent) do
		local origFn = conn.Function
		if origFn then
			conn:Disable()
			effectEvent:Connect(function(kind, arg2, ...)
				if kind ~= "spawn" or typeof(arg2) ~= "Instance" or IsNeeded(arg2) then origFn(kind, arg2, ...) end
			end)
		end
	end
	local DamageCounter = require(ReplicatedStorage.DamageCounter)
	for _, method in { "Increment", "Start", "Update" } do DamageCounter[method] = function() end end
	if setthreadidentity then setthreadidentity(8) end
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
end

Stand = function(humanoid, enabled)
	for _, stateName in { "Freefall", "FallingDown", "Ragdoll" } do
		humanoid:SetStateEnabled(stateName, not enabled)
	end
	if enabled and humanoid:GetState() ~= Enum.HumanoidStateType.Running then
		humanoid:ChangeState("Running")
	end
end

Tween = function(targetCFrame)
	tweenTarget = targetCFrame
	if tweenConn then return end
	CollectionService:AddTag(localPlayer, "Teleporting")
	tweenConn = RunService.Heartbeat:Connect(function(dt)
		local character = localPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChild("Humanoid")
		local seatPart = humanoid and humanoid.SeatPart
		if seatPart and hrp and seatPart.AssemblyRootPart ~= hrp.AssemblyRootPart then seatPart = nil end
		if not isActive() then StopTween() return end
		if seatPart then humanoid.Sit = false return end
		if humanoid and character:HasTag("ServerSeated") then humanoid.Sit = false return end
		if not hrp or not humanoid then lastTweenPos = nil return end
		if humanoid.Health <= 0 then lastTweenPos = nil return end
		Noclip(character)
		Stand(humanoid, true)
		if lastTweenPos and (hrp.Position - lastTweenPos).Magnitude > 30 then
			tweenSpeed = 180
			lastSpeedResetAt = tick()
		elseif tick() - lastSpeedResetAt > 15 then
			tweenSpeed = 210
		end
		local delta = tweenTarget.Position - hrp.Position
		local horiz = Vector3.new(delta.X, 0, delta.Z)
		if horiz.Magnitude > 200 and math.min(tweenTarget.Y, hrp.Position.Y) > -100 then
			if hrp.Position.Y < 95 then delta = horiz.Unit + Vector3.new(0, 1, 0)
			else delta = horiz + Vector3.new(0, math.max(tweenTarget.Y, 100) - hrp.Position.Y, 0) end
		end
		if (tweenTarget.Position - hrp.Position).Magnitude <= tweenSpeed * dt then
			hrp.CFrame = tweenTarget
		else
			hrp.CFrame = hrp.CFrame + delta.Unit * tweenSpeed * dt
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		lastTweenPos = hrp.Position
	end)
end

EquipTool = function(tooltip)
	local equipped = localPlayer.Character:FindFirstChildOfClass("Tool")
	if equipped and equipped.ToolTip == tooltip then return end
	for _, tool in localPlayer.Backpack:GetChildren() do
		if tool.ToolTip == tooltip then localPlayer.Character.Humanoid:EquipTool(tool) end
	end
end

GetItem = function(itemName)
	for _, categoryMap in IdMap do
		local itemId = rawget(categoryMap, itemName)
		local items = itemId and (ItemReplicationService:GetItems(ItemReplicationService.KEYS.QUANTITY) or {}) or {}
		for _, entry in items do
			if entry.ItemId == itemId then return entry.Value end
		end
	end
	return 0
end

EquipBuso = function()
	local char = localPlayer.Character
	if not char then return end
	if char:FindFirstChild("HasBuso") or char:FindFirstChild("_BusoLayer1", true) then return end
	local now = tick()
	if now - lastBusoAt < 3 then return end
	lastBusoAt = now
	pcall(function() commF:InvokeServer("Buso") end)
end

GetSkill = function(keys)
	local skillList = localPlayer.PlayerGui.Main.SkillsLayer:FindFirstChild("SkillList", true)
	for _, keyName in keys do
		if skillList and skillList:FindFirstChild(keyName) then
			if skillList[keyName].Title.TextColor3 == Color3.new(1, 1, 1) and skillList[keyName].Cooldown.Size.X.Scale <= 0 then
				return keyName
			end
		end
	end
end

Cast = function(keyName, targetPart)
	local mt = getmetatable(mouseModule)
	local origIndex = mt.__index
	local origHit = rawget(mouseModule, "Hit")
	rawset(mouseModule, "Hit", nil)
	mt.__index = function(self, key)
		if key ~= "Hit" then return origIndex(self, key) end
		return targetPart.CFrame
	end
	mt.__newindex = function(self, key, val)
		if key ~= "Hit" then rawset(self, key, val) return end
		origHit = val
	end
	VirtualInputManager:SendKeyEvent(true, Enum.KeyCode[keyName], false, game)
	task.wait(0.3)
	VirtualInputManager:SendKeyEvent(false, Enum.KeyCode[keyName], false, game)
	WaitFor(function()
		local busy = localPlayer.Character and localPlayer.Character:FindFirstChild("Busy")
		if busy then return not busy.Value end
		return true
	end, 2)
	mt.__index = origIndex
	mt.__newindex = nil
	rawset(mouseModule, "Hit", origHit)
end

Hit = function(targetPart, extra)
	net["RE/RegisterAttack"]:FireServer(0)
	if Flags.COMBAT_REMOTE_THREAD and type(getsenv) == "function" then
		local ok, netEnv = pcall(getsenv, net)
		if ok and netEnv and netEnv._G and netEnv._G.SendHitsToServer then
			netEnv._G.SendHitsToServer(targetPart, extra)
			return
		end
	end
	net["RE/RegisterHit"]:FireServer(targetPart, extra)
end

GetDanger = function(pos)
	local minDist = math.huge
	for _, plr in Players:GetPlayers() do
		if plr ~= localPlayer and not plr:GetAttribute("PvpDisabled") and plr.Character then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			if hrp then minDist = math.min(minDist, (hrp.Position - pos).Magnitude) end
		end
	end
	return minDist
end

Unsafe = function()
	local humanoid = localPlayer.Character.Humanoid
	if humanoid.Health < humanoid.MaxHealth * 0.6 and GetDanger(localPlayer.Character.HumanoidRootPart.Position) < 300 then
		return true
	end
	return humanoid.Health < humanoid.MaxHealth * 0.35
end

Flee = function()
	statusText = "Getting away"
	local humanoid = localPlayer.Character.Humanoid
	local anchor = localPlayer.Character.HumanoidRootPart.Position
	while isActive() do
		if humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth * 0.75 then
			local t = tick()
			Tween(CFrame.new(anchor.X + math.cos(t) * 320, anchor.Y + 400, anchor.Z + math.sin(t) * 320))
			task.wait()
		else break end
	end
end

ToPos = function(val)
	if typeof(val) == "CFrame" and val.Position then return val.Position end
	return val
end

InHouse = function()
	return localPlayer.Character.HumanoidRootPart.Position.Y < -4000
end

InArena = function()
	local krampusArena = workspace.Map:FindFirstChild("KrampusArena")
	local center = krampusArena and krampusArena:GetAttribute("KrampusArenaCenter")
	if center then
		if localPlayer:DistanceFromCharacter(center) < 500 then return center end
		return false
	end
	return center
end

GetGifts = function()
	if tick() - statusRefreshAt > 20 then
		statusRefreshAt = tick()
		santaStatus = remotes.ChristmasSanta:InvokeServer("Status") or {}
	end
	if santaStatus.Round and santaStatus.Left then return santaStatus.Left end
	return 0
end

GetChimney = function()
	local bestDist = math.huge
	local bestMouth = nil
	for _, mouth in CollectionService:GetTagged("ChristmasChimneyMouth") do
		local dist = localPlayer:DistanceFromCharacter(mouth.Position)
		if mouth:GetAttribute("Open") and dist < bestDist then
			local serverNow = workspace:GetServerTimeNow()
			local readyAt = chimneyCooldowns[mouth]
			if readyAt then
				if not (readyAt < serverNow) then continue end
			elseif not (serverNow > 0) then continue end
			bestDist = dist
			bestMouth = mouth
		end
	end
	return bestMouth
end

GetGiftBox = function()
	local bestDist = math.huge
	local bestBox = nil
	for _, box in workspace.ChristmasGiftBoxes:GetChildren() do
		local boxBody = box:FindFirstChild(BOX_CORE, true)
		if boxBody then
			local dist = localPlayer:DistanceFromCharacter(boxBody.Position)
			if box:GetAttribute(ATTR_STATE) == STATE_IDLE and dist < bestDist then
				local now = tick()
				local readyAt = giftBoxCooldowns[box]
				if readyAt then
					if not (readyAt < now) then continue end
				elseif not (now > 0) then continue end
				bestDist = dist
				bestBox = box
			end
		end
	end
	return bestBox
end

RideSleigh = function()
	if type(getconnections) ~= "function" then return end
	local christmasSleigh = remotes.ChristmasSleigh
	local hrp = localPlayer.Character.HumanoidRootPart
	local sleighState = nil
	local conns = getconnections(christmasSleigh.OnClientEvent)
	local humanoid = localPlayer.Character.Humanoid
	sleighCooldownAt = tick() + 60
	StopTween()
	for _, conn in conns do conn:Disable() end
	local eventConn = christmasSleigh.OnClientEvent:Connect(function(arg)
		if arg == "Begin" or arg == "Arrive" then sleighState = arg end
	end)
	christmasSleigh:FireServer("Call")
	WaitFor(function() return sleighState end, 2)
	if sleighState then
		hrp.Anchored = true
		task.wait(3.6)
		christmasSleigh:FireServer("Depart")
		WaitFor(function() return sleighState == "Arrive" end, 3)
		hrp.Anchored = false
	end
	local finishState = if sleighState == "Arrive" and humanoid.Health > 0 then "Done" else "Cancel"
	christmasSleigh:FireServer(finishState)
	eventConn:Disconnect()
	for _, conn in conns do conn:Enable() end
end

EnterChimney = function()
	statusText = "Delivering gifts"
	local mouth = GetChimney()
	local distToSanta = localPlayer:DistanceFromCharacter(SANTA_POS)
	if distToSanta > 2800 and sleighCooldownAt < tick() and type(getconnections) == "function" then
		RideSleigh()
		return
	end
	if mouth then
		if localPlayer:DistanceFromCharacter(mouth.Position) > 7 then
			Tween(CFrame.new(mouth.Position + Vector3.new(0, 3.7, 0)))
			return
		end
		localPlayer.Character.Humanoid:UnequipTools()
		task.wait(1.2)
		StopTween()
		chimneyCooldowns[mouth] = workspace:GetServerTimeNow() + 20
		christmasEvent:FireServer("ChimneyJump", mouth, workspace:GetServerTimeNow())
		WaitFor(InHouse, 6)
		statusRefreshAt = 0
		return
	end
	Tween(CFrame.new(SANTA_POS + Vector3.new(0, 60, 0)))
end

IsFoe = function(mob)
	if not mob:FindFirstChild("HumanoidRootPart") or not mob:FindFirstChild("Humanoid") or mob.Humanoid.Health <= 0 then return false end
	if not InHouse() and not InArena() and not CollectionService:HasTag(mob, MOB_TAG) then return false end
	local range = if InArena() then 800 else 200
	return localPlayer:DistanceFromCharacter(mob.HumanoidRootPart.Position) < range
end

GetFoe = function()
	for _, mob in workspace.Enemies:GetChildren() do
		if IsFoe(mob) then return mob end
	end
end

HitFoe = function(target)
	statusText = if InHouse() then statusText else "Fighting " .. target.Name
	local center = target.HumanoidRootPart.Position
	while isActive() do
		if not IsFoe(target) or localPlayer.Character.Humanoid.Health <= 0 then break end
		if not InHouse() and Unsafe() then break end
		if (target.HumanoidRootPart.Position - center).Magnitude > 40 then
			center = target.HumanoidRootPart.Position
		end
		for _, mob in workspace.Enemies:GetChildren() do
			if IsFoe(mob) and type(isnetworkowner) == "function" and isnetworkowner(mob.HumanoidRootPart) then
				foeOrigins[mob] = foeOrigins[mob] or mob.HumanoidRootPart.Position
				if (foeOrigins[mob] - center).Magnitude < 340 then
					mob.HumanoidRootPart.CFrame = CFrame.new(center)
					mob.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
					mob.HumanoidRootPart.CanCollide = false
					mob.Humanoid.WalkSpeed = 0
					mob.Humanoid.JumpPower = 0
				end
			end
		end
		EquipTool("Melee")
		EquipBuso()
		local hoverHeight = if InHouse() then 12 else 46
		Tween(CFrame.new(center + Vector3.new(0, hoverHeight, 0)))
		if localPlayer:DistanceFromCharacter(target.HumanoidRootPart.Position) < 60 then
			local skill = GetSkill({ "C", "Z", "X" })
			if skill and target.Humanoid.MaxHealth * 0.3 < target.Humanoid.Health then
				Cast(skill, target.HumanoidRootPart)
			else
				Hit(target.HumanoidRootPart, {})
			end
		end
		task.wait(0.05)
	end
end

GetCannon = function()
	if type(getgc) ~= "function" then return nil end
	local ok, gc = pcall(function() return getgc(true) end)
	if not ok or type(gc) ~= "table" then return nil end
	for _, entry in gc do
		if type(entry) == "table" and type(rawget(entry, "Deck")) == "table" and rawget(entry, "Cursor") then
			if not entry.Left then return entry end
		end
	end
	return nil
end

ShootGlobe = function()
	local ok, Glass = pcall(require, localPlayer.PlayerScripts.ChristmasLocal.HouseFx.SnowGlobe.Glass)
	if not ok or not Glass then return end
	local startedAt = tick()
	task.wait(2)
	local cannon = GetCannon()
	while getgenv().KaitunId == runId do
		if not cannon then return end
		if cannon.Left or tick() - startedAt >= 60 then break end
		roomDeadline = tick()
		local target = Glass.spot(cannon.Deck.Glass, cannon.Deck.Hits + 1)
		if getgenv().Kaitun and target then
			local vp = workspace.CurrentCamera:WorldToViewportPoint(target)
			cannon.Cursor = Vector2.new(vp.X, vp.Y)
			cannon.Fired = not cannon.Flying and cannon.Ready <= os.clock() and cannon.Aim and cannon.Aim.Sure
		else
			cannon.Fired = false
		end
		task.wait(0.1)
	end
	if cannon then cannon.Fired = false end
end

GetSmash = function()
	for _, obj in CollectionService:GetTagged("M1HitRegistry") do
		if obj:IsDescendantOf(workspace.Map.ChristmasChimneyRooms) and localPlayer:DistanceFromCharacter(obj.Position) < 120 then
			return obj
		end
	end
end

Smash = function(target)
	Tween(CFrame.new(target.Position + Vector3.new(0, 4, 0)))
	if localPlayer:DistanceFromCharacter(target.Position) >= 9 then return end
	local startedAt = tick()
	errandPending = false
	while true do
		EquipTool("Melee")
		Hit(target, {})
		task.wait(0.3)
		if not target.Parent or tick() - startedAt > 5 then break end
	end
	smashCooldownAt = tick() + 15
end

RunHouse = function()
	statusText = "Delivering gifts"
	local bellKey, bellPos = next(roomBells)
	local foe = GetFoe()
	local shafiPart = workspace:FindFirstChild("ShafiDupes") and workspace.ShafiDupes:FindFirstChildWhichIsA("BasePart", true)
	if localPlayer.Character.HumanoidRootPart.Anchored or foe then roomDeadline = tick() end
	if localPlayer.Character.HumanoidRootPart.Anchored then StopTween() return end
	if tick() - roomDeadline > 60 then
		roomDeadline = tick()
		localPlayer.Character.Humanoid.Health = 0
		return
	end
	if shafiPart then Tween(CFrame.new(shafiPart.Position)) return end
	if foe then HitFoe(foe) return end
	if roomFree and finishTarget then Tween(CFrame.new(finishTarget + Vector3.new(0, 3, 0))) return end
	if roomFree and globeTarget then
		Tween(CFrame.new(globeTarget + Vector3.new(0, 4.5, 0)))
		if (localPlayer.Character.HumanoidRootPart.Position - globeTarget - Vector3.new(0, 4.5, 0)).Magnitude < 2 then
			StopTween()
			task.wait(0.5)
		end
		return
	end
	if roomFree and smashCooldownAt < tick() and GetSmash() then Smash(GetSmash()) return end
	if roomFree and bellPos then
		Tween(CFrame.new(bellPos + Vector3.new(0, 3, 0)))
		if ((localPlayer.Character.HumanoidRootPart.Position - bellPos) * Vector3.new(1, 0, 1)).Magnitude < 4 then
			StopTween()
			christmasEvent:FireServer("RoomRing", bellKey)
			task.wait(1)
		end
		return
	end
	StopTween()
	for _, desc in workspace.Map.ChristmasChimneyRooms:GetDescendants() do
		if desc:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, desc)
		end
	end
	task.wait(0.5)
end

BreakBox = function(box)
	statusText = "Breaking gift boxes"
	local boxBody = box:FindFirstChild(BOX_CORE, true)
	local startedAt = tick()
	Tween(CFrame.new(boxBody.Position + Vector3.new(0, 8, 0)))
	if localPlayer:DistanceFromCharacter(boxBody.Position) >= 12 then return end
	while true do
		EquipTool("Melee")
		Hit(boxBody, {})
		task.wait(0.3)
		if not boxBody.Parent or box:GetAttribute(ATTR_STATE) ~= STATE_IDLE or tick() - startedAt > 8 then break end
	end
	giftBoxCooldowns[box] = tick() + 90
end

Trade = function(targetPos, remoteName, actionName)
	statusText = if actionName == "Summon" then "Calling Krampus" else "Refilling gifts"
	Tween(CFrame.new(targetPos + Vector3.new(0, 5, 0)))
	if localPlayer:DistanceFromCharacter(targetPos) >= 12 then return end
	StopTween()
	remotes[remoteName]:InvokeServer(actionName)
	statusRefreshAt = 0
	tradeCooldownAt = tick() + 60
	task.wait(3)
end

BuyCandy = function()
	local candies, catalog = commF:InvokeServer("Candies", "Check")
	if not candies then return end
	for categoryName, itemList in catalog or {} do
		for itemId, itemInfo in itemList do
			if itemInfo[1] == getgenv().CandyBuy and candies >= itemInfo[2] and (
				itemInfo[1] ~= "Race Reroll" or (
					table.find({ "Human", "Mink", "Fishman", "Skypiea" }, getgenv().CandyRace)
					and localPlayer.Data.Race.Value ~= getgenv().CandyRace
				)
			) then
				commF:InvokeServer("Candies", "Buy", categoryName, itemId)
			end
		end
	end
end

-- ============================================================================
-- Present event helpers
-- ============================================================================
local function getGiftSchedule()
	local at = workspace:GetAttribute("ChristmasPresentsAt")
	if typeof(at) == "number" then
		local now = workspace:GetServerTimeNow()
		local toNext = at - now
		if math.abs(toNext) < 7200 then
			return toNext, -toNext, "live-attribute"
		end
	end
	local istNow = os.time() + IST_OFFSET
	local istSec = istNow % 86400
	local diff = (istSec - GIFT_EVENT_BASE_SEC) % GIFT_EVENT_INTERVAL
	local toNext = (GIFT_EVENT_INTERVAL - diff) % GIFT_EVENT_INTERVAL
	if diff == 0 then toNext = 0 end
	return toNext, diff, "ist-fallback"
end

local function getResetIn()
	local toNext = getGiftSchedule()
	return toNext
end

local function getPresentCenter()
	if presentStage then
		local ok, center = pcall(function() return presentStage.center() end)
		if ok and typeof(center) == "Vector3" then return center end
	end
	return ISLAND_MIDDLE_POS
end

local function getPresentGoal(root, hum)
	local center = getPresentCenter()
	local spot = center + Vector3.new(0, 0, 20)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {root.Parent}
	local ground = workspace:Raycast(spot + Vector3.new(0, 60, 0), Vector3.new(0, -130, 0), params)
	local y = (ground and ground.Position.Y or center.Y) + hum.HipHeight + root.Size.Y / 2
	return CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(center.X, y, center.Z))
end

local function observeEventTool(tool)
	if giftWaveState ~= "wait_tool" then return end
	if not tool or not tool:IsA("Tool") then return end
	if not tool.Name:find("Holiday Gift", 1, true) then return end
	if seenEventTools[tool] then return end
	seenEventTools[tool] = true
	table.insert(giftWaveEventTools, tool.Name)

	postEmbed(
		"🎁 Holiday Gift Tool Detected",
		table.concat({
			userBlock(), "", SEP,
			"**🔍 Detection**",
			string.format("• Tool Name: `%s`", tool.Name),
			string.format("• Parent: `%s`", tool.Parent and tool.Parent.Name or "N/A"),
			string.format("• Tools Seen This Wave: `%d`", #giftWaveEventTools), "",
			"**⚡ Action**",
			"• Waiting 1s before equip + Activate",
		}, "\n"),
		0xFFD700
	)

	task.delay(1, function()
		if not isActive() or not tool.Parent then return end
		local char = localPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum:EquipTool(tool)
				task.wait(0.5)
				tool:Activate()
			end)
		end
	end)
end

local function autoStoreFruits()
	local stored = 0
	local storedNames = {}
	pcall(function()
		for _, holder in ipairs({localPlayer.Backpack, localPlayer.Character}) do
			if holder then
				for _, item in ipairs(holder:GetChildren()) do
					if item:IsA("Tool") and item:FindFirstChild("EatRemote", true) then
						local name = item:GetAttribute("OriginalName") or item.Name
						local ok = pcall(function()
							commF:InvokeServer("StoreFruit", name, item)
						end)
						if ok then
							stored += 1
							table.insert(storedNames, name)
						end
						task.wait(0.15)
					end
				end
			end
		end
	end)
	return stored, storedNames
end

local toolConnBackpack = localPlayer.Backpack.ChildAdded:Connect(observeEventTool)
local charToolConn = nil
local function refreshCharToolConn()
	if charToolConn then charToolConn:Disconnect() end
	if localPlayer.Character then
		charToolConn = localPlayer.Character.ChildAdded:Connect(observeEventTool)
	end
end
refreshCharToolConn()
localPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	refreshCharToolConn()
end)

-- ============================================================================
-- Gift Wave state machine
-- ============================================================================
local function giftWaveShouldRun()
	if giftWaveState ~= "idle" then return true end
	local toNext, sinceLast = getGiftSchedule()
	return (toNext > 0 and toNext <= 120) or (sinceLast >= 0 and sinceLast <= 120)
end

local function RunGiftWave()
	if localPlayer.Character.Humanoid.Health <= 0 then StopTween() task.wait(1) return end
	local toNext, sinceLast, source = getGiftSchedule()

	if giftWaveState == "idle" then
		if (toNext > 0 and toNext <= 120) or (sinceLast >= 0 and sinceLast <= 120) then
			giftWaveState = "travel"
			giftWaveStart = tick()
			giftWavePicked = false
			giftWaveEventTools = {}
			seenEventTools = setmetatable({}, {__mode = "k"})
			giftWaveBaseline = {
				candy = GetItem("Candy"),
				stock = GetItem("Christmas Stocking"),
				orn = GetItem("Christmas Ornament"),
			}
			local center = getPresentCenter()
			postEmbed(
				"🎁 Gift Wave Starting",
				table.concat({
					userBlock(), "", SEP,
					"**📅 Event Info**",
					string.format("• Event In: `%ds`", math.floor(math.max(0, toNext))),
					string.format("• Timer Source: `%s`", source),
					string.format("• Drop At: `%s`", tostring(workspace:GetAttribute("ChristmasPresentsAt"))), "",
					"**📍 Present Center**",
					string.format("• X: `%.1f`", center.X),
					string.format("• Y: `%.1f`", center.Y),
					string.format("• Z: `%.1f`", center.Z),
					string.format("• Source: `%s`", presentStage and "PresentCountdown.Stage.center()" or "ISLAND_MIDDLE_POS fallback"), "",
					"**💾 Baseline Snapshot**",
					string.format("• 🍬 Candy: `%d`", giftWaveBaseline.candy),
					string.format("• 🧦 Stockings: `%d`", giftWaveBaseline.stock),
					string.format("• 🎄 Ornaments: `%d`", giftWaveBaseline.orn), "",
					"**🎯 Pickup Plan**",
					"• Holiday Gift tool detection + equip + Activate",
					"• Inventory baseline diff verification",
					"• Auto-store Devil Fruit via StoreFruit",
				}, "\n"),
				0x00BFFF
			)
		else
			Run()
			return
		end
	end

	if giftWaveState == "travel" then
		statusText = "Heading to North Pole"
		if InHouse() then
			StopTween()
			for _, desc in workspace.Map.ChristmasChimneyRooms:GetDescendants() do
				if desc:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, desc) end
			end
			task.wait(0.5)
			return
		end
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		local hum = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then return end
		local distToSanta = localPlayer:DistanceFromCharacter(SANTA_POS)
		if distToSanta > 600 and sleighCooldownAt < tick() and type(getconnections) == "function" then
			RideSleigh()
			return
		end
		local goal = getPresentGoal(hrp, hum)
		if (hrp.Position - goal.Position).Magnitude > 5 then
			StopTween()
			hrp.CFrame = goal
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		StopTween()
		giftWaveState = "wait_drop"
		return
	end

	if giftWaveState == "wait_drop" then
		statusText = "Standing by for gift drop"
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		local hum = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hrp and hum then
			local goal = getPresentGoal(hrp, hum)
			if (hrp.Position - goal.Position).Magnitude > 3 then
				hrp.CFrame = goal
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end
		if toNext <= 0 then
			giftWaveState = "wait_tool"
			giftWaveDropAt = tick()
			giftWaveBaseline = {
				candy = GetItem("Candy"),
				stock = GetItem("Christmas Stocking"),
				orn = GetItem("Christmas Ornament"),
			}
			postEmbed(
				"🎁 Gift Drop Started",
				table.concat({
					userBlock(), "", SEP,
					"**⏱ Timing**",
					string.format("• Drop Detected At: `%s`", istNowString()),
					"• Waiting For: `Holiday Gift` Tool", "",
					"**💾 Baseline Refresh**",
					string.format("• 🍬 Candy: `%d`", giftWaveBaseline.candy),
					string.format("• 🧦 Stockings: `%d`", giftWaveBaseline.stock),
					string.format("• 🎄 Ornaments: `%d`", giftWaveBaseline.orn), "",
					"**⏳ Timeout:** 30s for tool to appear",
					"**📡 Backpack/Character ChildAdded watchers:** ACTIVE",
				}, "\n"),
				0x00BFFF
			)
		elseif tick() - giftWaveStart > 260 then
			giftWaveState = "idle"
		end
		return
	end

	if giftWaveState == "wait_tool" then
		statusText = "Waiting for gift"
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		local hum = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hrp and hum then
			local goal = getPresentGoal(hrp, hum)
			if (hrp.Position - goal.Position).Magnitude > 3 then
				hrp.CFrame = goal
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end

		if giftWaveBaseline then
			local candyNow = GetItem("Candy")
			local stockNow = GetItem("Christmas Stocking")
			local ornNow = GetItem("Christmas Ornament")
			local dCandy = candyNow - giftWaveBaseline.candy
			local dStock = stockNow - giftWaveBaseline.stock
			local dOrn = ornNow - giftWaveBaseline.orn
			if dCandy > 0 or dStock > 0 or dOrn > 0 then
				giftWavePicked = true
				local storedCount, storedNames = autoStoreFruits()
				local totalGain = dCandy + dStock + dOrn
				postEmbed(
					"🎁 Gift Picked",
					table.concat({
						userBlock(), "", SEP,
						"**📦 Pickup Status**",
						string.format("• Stored: %s", totalGain > 0 and "✅ Yes" or "❌ No"),
						"• Method: `Holiday Gift Tool + Activate()`",
						string.format("• Time To Pick: `%.1fs`", tick() - giftWaveDropAt), "",
						"**💰 Inventory Changes**",
						string.format("• 🍬 Candy: `+%d` → `%d`", dCandy, candyNow),
						string.format("• 🧦 Stockings: `+%d` → `%d`", dStock, stockNow),
						string.format("• 🎄 Ornaments: `+%d` → `%d`", dOrn, ornNow),
						string.format("• **Total Items Gained: `%d`**", totalGain), "",
						"**🧰 Tools Detected**",
						#giftWaveEventTools > 0 and string.format("• `%s`", table.concat(giftWaveEventTools, "`, `")) or "• *(none logged)*", "",
						"**🥭 Devil Fruits Auto-Stored**",
						storedCount > 0 and string.format("• Count: `%d`\n• Fruits: `%s`", storedCount, table.concat(storedNames, "`, `")) or "• None found in Backpack/Character", "",
						"**⏳ Next:** waiting 2 min on island for safety",
					}, "\n"),
					0x00C853
				)
				giftWaveState = "wait_2min"
				return
			end
		end

		if tick() - giftWaveDropAt > 30 then
			postEmbed(
				"🎁 Gift Pickup Timeout",
				table.concat({
					userBlock(), "", SEP,
					"**❌ Failure Reason**",
					"• No inventory change detected after 30s",
					"• Waited: `30s` for `Holiday Gift` tool", "",
					"**🧰 Tools Detected**",
					#giftWaveEventTools > 0 and string.format("• `%s`", table.concat(giftWaveEventTools, "`, `")) or "• *(none — tool never appeared)*", "",
					"**🔍 Diagnosis**",
					"• Possible causes: tool name mismatch, alternate parent, Activate blocked, inventory lag",
				}, "\n"),
				0xFF3333
			)
			giftWaveState = "wait_2min"
			return
		end
		return
	end

	if giftWaveState == "wait_2min" then
		statusText = "Waiting after event"
		local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		local hum = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hrp and hum then
			local goal = getPresentGoal(hrp, hum)
			if (hrp.Position - goal.Position).Magnitude > 3 then
				hrp.CFrame = goal
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end
		if tick() - giftWaveDropAt >= 120 then
			giftWaveState = "idle"
			postEmbed(
				"🎁 Gift Wave Complete",
				table.concat({
					userBlock(), "", SEP,
					"**📊 Summary**",
					string.format("• Picked: %s", giftWavePicked and "✅ Yes" or "❌ No"),
					"• Wait Time: `2m 0s` after drop",
					string.format("• Event Duration: `%.0fs`", tick() - giftWaveStart),
					string.format("• Tools Seen: `%d`", #giftWaveEventTools), "",
					"**🔄 Next Actions**",
					"• Returning to normal farming cycle",
					string.format("• Deliveries: %s", getgenv().SanjiDeliveries and "✅ ON" or "❌ OFF"),
					string.format("• Festive Gacha: %s", getgenv().SanjiFestiveGacha and "✅ ON" or "❌ OFF"),
				}, "\n"),
				0x00C853
			)
		end
		return
	end
end

-- ============================================================================
-- Festive Gacha — GachaClient polling
-- ============================================================================
local function getGachaClient()
	local ok, client = pcall(function()
		return require(ReplicatedStorage.Controllers.GachaClient)
	end)
	if ok and client then return client end
	return nil
end

local function getCandySimple()
	local data = localPlayer:FindFirstChild("Data")
	if data then
		local candy = data:FindFirstChild("Candy") or data:FindFirstChild("ChristmasCandy")
		if candy and candy:IsA("ValueBase") then
			return tonumber(candy.Value) or 0
		end
	end
	return GetItem("Candy")
end

local function readGachaWait(result, ok)
	if not (ok and type(result) == "table") then
		return "Check", 15, "Check Failed"
	end
	local price = result.Price or {}
	local cooldown = result.Cooldown or {}
	if cooldown.RequirementMet then
		if price.RequirementMet then
			return nil, 3, nil
		end
		return "Money", 15, ("Need more Candy (Price: %s)"):format(tostring(price.Value or "?"))
	end
	local timeLeft = 60
	if type(cooldown.TimeEnds) == "number" then
		timeLeft = math.clamp(math.floor(cooldown.TimeEnds - os.time()), 15, 3600)
	end
	return "Cooldown", timeLeft, ("Cooldown %ds left"):format(timeLeft)
end

local function findGachaNPC()
	local containers = {}
	local wsNpcs = workspace:FindFirstChild("NPCs")
	if wsNpcs then table.insert(containers, wsNpcs) end
	local rsNpcs = ReplicatedStorage:FindFirstChild("NPCs")
	if rsNpcs then table.insert(containers, rsNpcs) end
	local wsXmas = workspace:FindFirstChild("Christmas")
	if wsXmas then table.insert(containers, wsXmas) end
	table.insert(containers, workspace)

	for _, container in ipairs(containers) do
		for _, name in ipairs(FESTIVE_GACHA_NPC_NAMES) do
			local ok, found = pcall(function() return container:FindFirstChild(name, true) end)
			if ok and found then
				if found:FindFirstChild("HumanoidRootPart") then return found end
				if found:IsA("BasePart") then return found end
				if found:IsA("Model") and found:FindFirstChildWhichIsA("BasePart", true) then return found end
			end
		end
		local ok, desc = pcall(function() return container:GetDescendants() end)
		if ok and desc then
			for _, obj in ipairs(desc) do
				if obj:IsA("Model") then
					local lower = string.lower(obj.Name)
					if (string.find(lower, "gacha") or string.find(lower, "zioles")) and obj:FindFirstChild("HumanoidRootPart") then
						return obj
					end
				end
			end
		end
	end
	return nil
end

local function festiveGachaShouldRun()
	if not getgenv().SanjiFestiveGacha then
		if festiveGachaState ~= "idle" then
			festiveGachaState = "idle"
			StopTween()
		end
		return false
	end
	if festiveGachaState ~= "idle" then return true end
	return tick() >= festiveGachaPollAt
end

local function RunFestiveGacha()
	if localPlayer.Character.Humanoid.Health <= 0 then StopTween() task.wait(1) return end

	if festiveGachaState == "idle" then
		local gachaClient = getGachaClient()
		if not gachaClient then
			festiveGachaPollAt = tick() + 120
			if lastGachaStatus ~= "noClient" then
				lastGachaStatus = "noClient"
				postEmbed(
					"🎰 GachaClient Missing",
					table.concat({
						userBlock(), "", SEP,
						"**❌ Reason**",
						"• `ReplicatedStorage.Controllers.GachaClient` could not be required",
						"• Retrying in `120s`", "",
						"**⏭ Action:** Skipping this poll",
					}, "\n"),
					0xFF3333
				)
			end
			return
		end

		local candyNow = getCandySimple()
		if candyNow < FESTIVE_SPIN_COST then
			festiveGachaPollAt = tick() + 60
			if lastGachaStatus ~= "lowCandy" then
				lastGachaStatus = "lowCandy"
				postEmbed(
					"🎰 Festive Gacha — Insufficient Candy",
					table.concat({
						userBlock(), "", SEP,
						"**💊 Candy Check**",
						string.format("• Candy Now: `%d`", candyNow),
						string.format("• Required: `%d`", FESTIVE_SPIN_COST),
						string.format("• Short By: `%d`", FESTIVE_SPIN_COST - candyNow), "",
						"**⏭ Polling:** every `60s` while below minimum",
					}, "\n"),
					0xFFAA00
				)
			end
			return
		end

		local ok, result = pcall(function()
			return gachaClient:CheckGachaAsync(FESTIVE_GACHA_NAME, FESTIVE_GACHA_BOX_NAME)
		end)
		local status, waitTime, message = readGachaWait(result, ok)

		if status == nil then
			festiveGachaState = "tp_to_npc"
			festiveGachaAttemptAt = tick()
			lastGachaStatus = "ready"
			postEmbed(
				"🎰 Festive Gacha — Ready",
				table.concat({
					userBlock(), "", SEP,
					"**✅ GachaClient Check**",
					string.format("• `CheckGachaAsync(\"%s\", \"%s\")` → **READY**", FESTIVE_GACHA_NAME, FESTIVE_GACHA_BOX_NAME),
					string.format("• Candy Now: `%d`", candyNow), "",
					"**🎯 Plan**",
					"• TP to gacha NPC",
					string.format("• `PurchaseGachaAsync(\"%s\")`", FESTIVE_GACHA_NAME),
					"• Auto-store Devil Fruit",
					"• Return to North Pole",
				}, "\n"),
				0xFFD700
			)
		else
			local nextPoll = math.max(waitTime or FESTIVE_GACHA_MIN_POLL, FESTIVE_GACHA_MIN_POLL) + 5
			festiveGachaPollAt = tick() + nextPoll
			if lastGachaStatus ~= status then
				lastGachaStatus = status
				postEmbed(
					"🎰 Festive Gacha — Not Ready",
					table.concat({
						userBlock(), "", SEP,
						"**🚧 GachaClient Status**",
						string.format("• Status: `%s`", status),
						string.format("• Message: `%s`", message or "N/A"),
						string.format("• Next Poll In: `%ds`", math.floor(nextPoll)), "",
						"**💊 Candy Check**",
						string.format("• Candy Now: `%d`", candyNow),
						string.format("• Required: `%d`", FESTIVE_SPIN_COST), "",
						"**⏭ Action:** Silent polling until ready or state changes",
					}, "\n"),
					0xFFAA00
				)
			end
		end
		return
	end

	if festiveGachaState == "tp_to_npc" then
		statusText = "Heading to Festive Gacha"
		local npc = findGachaNPC()
		if not npc then
			postEmbed(
				"🎰 Festive Gacha — NPC Not Found",
				table.concat({
					userBlock(), "", SEP,
					"**❌ Failure**",
					"• No gacha NPC matched",
					string.format("• Searched names: `%s`", table.concat(FESTIVE_GACHA_NPC_NAMES, "`, `")),
					"• Searched containers: `workspace.NPCs`, `ReplicatedStorage.NPCs`, `workspace.Christmas`, `workspace`",
				}, "\n"),
				0xFF3333
			)
			festiveGachaState = "idle"
			lastGachaStatus = nil
			festiveGachaPollAt = tick() + 60
			return
		end
		local hrp = npc:FindFirstChild("HumanoidRootPart") or (npc:IsA("BasePart") and npc) or npc.PrimaryPart
		if not hrp then
			postEmbed(
				"🎰 Festive Gacha — No HRP",
				table.concat({
					userBlock(), "", SEP,
					"**❌ Failure**",
					string.format("• NPC: `%s`", npc:GetFullName()),
					"• No HumanoidRootPart or BasePart found",
				}, "\n"),
				0xFF3333
			)
			festiveGachaState = "idle"
			lastGachaStatus = nil
			festiveGachaPollAt = tick() + 60
			return
		end
		if localPlayer:DistanceFromCharacter(hrp.Position) > 10 then
			Tween(CFrame.new(hrp.Position + Vector3.new(0, 4, 0)))
			return
		end
		StopTween()
		festiveGachaState = "spin"
		festiveGachaAttemptAt = tick()
		return
	end

	if festiveGachaState == "spin" then
		if tick() - festiveGachaAttemptAt < 1.8 then return end
		local gachaClient = getGachaClient()
		if not gachaClient then
			festiveGachaState = "tp_back"
			festiveGachaAttemptAt = tick()
			return
		end
		local candyBefore = getCandySimple()
		local spinOk, spinResult = pcall(function()
			return gachaClient:PurchaseGachaAsync(FESTIVE_GACHA_NAME)
		end)
		task.wait(1)
		local candyAfter = getCandySimple()
		local spent = candyBefore - candyAfter
		local success = spinOk and spent >= FESTIVE_SPIN_COST

		postEmbed(
			success and "🎰 Festive Spin Success" or "🎰 Festive Spin Failed",
			table.concat({
				userBlock(), "", SEP,
				"**📊 Spin Result**",
				string.format("• Status: %s", success and "✅ Spin Done" or "❌ Failed"),
				string.format("• Method: `GachaClient:PurchaseGachaAsync(\"%s\")`", FESTIVE_GACHA_NAME),
				string.format("• pcall OK: `%s`", tostring(spinOk)),
				string.format("• Return Value: `%s`", tostring(spinResult)), "",
				"**💊 Candy**",
				string.format("• Before: `%d`", candyBefore),
				string.format("• After: `%d`", candyAfter),
				string.format("• Spent: `%d`", spent),
				string.format("• Expected: `%d`", FESTIVE_SPIN_COST), "",
				"**⏭ Next:** waiting 4s for fruit to appear, then auto-store",
			}, "\n"),
			success and 0x00C853 or 0xFF3333
		)
		festiveGachaState = "store_wait"
		festiveGachaAttemptAt = tick()
		return
	end

	if festiveGachaState == "store_wait" then
		if tick() - festiveGachaAttemptAt < 4 then return end
		statusText = "Storing fruit"
		local storedCount, storedNames = autoStoreFruits()
		postEmbed(
			"🥭 Auto-Store Result",
			table.concat({
				userBlock(), "", SEP,
				string.format("**📦 Stored Count:** `%d`", storedCount),
				storedCount > 0 and string.format("**🍇 Fruits:** `%s`", table.concat(storedNames, "`, `")) or "**🍇 Fruits:** *(none found in Backpack/Character)*", "",
				"**🔍 Scan**",
				"• Backpack tools with `EatRemote`",
				"• Character tools with `EatRemote`",
				"• Called `CommF_:InvokeServer(\"StoreFruit\", OriginalName, tool)`",
			}, "\n"),
			storedCount > 0 and 0x00C853 or 0xFFAA00
		)
		festiveGachaState = "tp_back"
		festiveGachaAttemptAt = tick()
		return
	end

	if festiveGachaState == "tp_back" then
		statusText = "Returning to North Pole"
		local distToSanta = localPlayer:DistanceFromCharacter(SANTA_POS)
		if distToSanta > 600 and sleighCooldownAt < tick() and type(getconnections) == "function" then
			RideSleigh()
			return
		end
		if distToSanta > 15 then
			Tween(CFrame.new(SANTA_POS + Vector3.new(0, 60, 0)))
			return
		end
		StopTween()
		festiveGachaState = "idle"
		lastGachaStatus = nil
		festiveGachaPollAt = tick() + 5
		return
	end
end

Run = function()
	if localPlayer.Character.Humanoid.Health <= 0 then StopTween() task.wait(1) return end
	if currentSea ~= "Sea3" then
		statusText = if localPlayer.Data.Level.Value >= 1500 then "Travelling to Sea 3" else "Needs level 1500"
		StopTween()
		if localPlayer.Data.Level.Value >= 1500 then commF:InvokeServer("TravelZou") end
		task.wait(15)
		return
	end
	if InHouse() then RunHouse() return end
	if localPlayer.Character.HumanoidRootPart.Position.Y < -1000 then
		statusText = "Leaving the submerged island"
		Tween(CFrame.new(SUBMARINE_POS))
		if localPlayer:DistanceFromCharacter(SUBMARINE_POS) < 10 then
			StopTween()
			net["RF/SubmarineTransportation"]:InvokeServer("InitiateTeleport", "Tiki Outpost")
			task.wait(5)
		end
		return
	end
	if Unsafe() then Flee() return end
	if GetFoe() then HitFoe(GetFoe()) return end
	if InArena() then
		statusText = "Waiting for Krampus"
		Tween(CFrame.new(InArena() + Vector3.new(0, 60, 0)))
		return
	end
	if getgenv().SanjiDeliveries then
		if GetGifts() > 0 then
			if not GetChimney() and localPlayer:DistanceFromCharacter(SANTA_POS) <= 300 then
				if workspace:GetAttribute("ChristmasKrampusFight") == "Open" then
					statusText = "Entering the portal"
					Tween(CFrame.new(KRAMPUS_PORTAL_POS))
					return
				end
				if tradeCooldownAt < tick() and GetItem("Christmas Stocking") >= 10 and GetItem("Christmas Ornament") >= 30 and not workspace:GetAttribute("ChristmasKrampusFight") then
					Trade(ELF_POS, "ChristmasTreeElf", "Summon")
					return
				end
				if tradeCooldownAt < tick() and santaStatus.Round and GetItem("Christmas Stocking") >= 20 then
					Trade(SANTA_POS, "ChristmasSanta", "Restock")
					return
				end
				local giftBox = GetGiftBox()
				if giftBox then BreakBox(giftBox)
				else
					statusText = "Waiting for gifts"
					Tween(CFrame.new(SANTA_POS + Vector3.new(0, 60, 0)))
				end
				return
			end
			EnterChimney()
			return
		end
		if workspace:GetAttribute("ChristmasKrampusFight") == "Open" then
			statusText = "Entering the portal"
			Tween(CFrame.new(KRAMPUS_PORTAL_POS))
			return
		end
		if tradeCooldownAt < tick() and GetItem("Christmas Stocking") >= 10 and GetItem("Christmas Ornament") >= 30 and not workspace:GetAttribute("ChristmasKrampusFight") then
			Trade(ELF_POS, "ChristmasTreeElf", "Summon")
			return
		end
		if tradeCooldownAt < tick() and santaStatus.Round and GetItem("Christmas Stocking") >= 20 then
			Trade(SANTA_POS, "ChristmasSanta", "Restock")
			return
		end
	end
	local giftBox = GetGiftBox()
	if giftBox then BreakBox(giftBox)
	else
		statusText = "Waiting"
		Tween(CFrame.new(SANTA_POS + Vector3.new(0, 60, 0)))
	end
end

-- ============================================================================
-- UI
-- ============================================================================
local ICONS = {
	Play = "rbxassetid://10734923549",
	Fold = "rbxassetid://115040327795545",
	Open = "rbxassetid://87446236943417",
	Own = "rbxassetid://109642489131372",
	Miss = "rbxassetid://93548024008147",
}

local RED_COLOR = Color3.new(0.94117647409439087, 0.20784313976764679, 0.24705882370471954)
local GREEN_COLOR = Color3.new(0.24313725531101227, 0.81176471710205078, 0.45490196347236633)
local WHITE_COLOR = Color3.new(1, 1, 1)

local saveFile = "SanjiZ/noel_" .. localPlayer.Name .. ".json"
local saveData = { Fold = 1 }
local krampusReqRows = {}
local snowBars = {}
local renderConn = nil
local foldVel = 0
local targetStatusWidth = nil
local curStatusWidth = nil
local statusWidthVel = Vector2.zero

pcall(makefolder, "SanjiZ")

local N_LOGO_URL = "https://ih1.redbubble.net/image.5157628795.8907/st,small,507x507-pad,600x600,f8f8f8.u6.jpg"
local N_LOGO_ASSET = "rbxassetid://93076575693709"
do
	local ok = downloadToFile(N_LOGO_URL, "SanjiZ/nlogo.jpg")
	if ok and type(getcustomasset) == "function" then
		local okC, a = pcall(getcustomasset, "SanjiZ/nlogo.jpg")
		if okC and a then N_LOGO_ASSET = a end
	end
end

local BORDER_ASSET = "rbxassetid://93076575693709"
do
	local ok, detail = downloadToFile(BORDER_IMAGE_URL, "SanjiZ/blueborder.jpg")
	if ok and type(getcustomasset) == "function" then
		local okC, a = pcall(getcustomasset, "SanjiZ/blueborder.jpg")
		if okC and a then
			BORDER_ASSET = a
			reportBorderAsset(true, "Downloaded and loaded via getcustomasset")
		else
			reportBorderAsset(false, "getcustomasset failed: " .. tostring(a))
		end
	else
		reportBorderAsset(false, detail)
	end
end

local BG_ASSET = nil
do
	local ok, detail = downloadToFile(BG_IMAGE_URL, "SanjiZ/bgimage.jpg")
	if ok and type(getcustomasset) == "function" then
		local okC, a = pcall(getcustomasset, "SanjiZ/bgimage.jpg")
		if okC and a then
			BG_ASSET = a
		else
			reportBgAsset(false, "getcustomasset failed", tostring(a))
		end
	else
		reportBgAsset(false, detail, "Download failed or getcustomasset unavailable — using animated fire fallback")
	end
end

pcall(function()
	local decoded = HttpService2:JSONDecode(readfile(saveFile))
	if decoded.Fold and decoded.Start and decoded.At then saveData = decoded end
end)
if os.time() - (saveData.At or 0) > 900 then
	saveData.Start = os.time()
	saveData.Candy = nil
	saveData.Got = nil
end
if getgenv().KaitunGui then getgenv().KaitunGui:Destroy() end

local fold = saveData.Fold

local function makeInstance(className, props)
	local inst = Instance.new(className)
	for k, val in props do inst[k] = val end
	return inst
end

local function makeLabel(props)
	props.BackgroundTransparency = 1
	props.TextColor3 = WHITE_COLOR
	props.TextSize = props.TextSize or 14
	props.Font = props.Font or Enum.Font.BuilderSansMedium
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return makeInstance("TextLabel", props)
end

local ScreenGui = makeInstance("ScreenGui", {
	Name = "Sanji",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 500,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
getgenv().KaitunGui = ScreenGui

pcall(function()
	local snowPngs = {
		"\137PNG\r\n\26\n\0\0\0\rIHDR\0\0\0\184\0\0\0\24\8\4\0\0\0\227&\255\162\0\0\3{IDATx\218\237\217\203k\\e\28\198\241\207{&\141\241\146T\26PT\26k\170(\148\"\210\16p!\17]t'\"VDPW\130\11\173\255@V\186q%\254\1u\227e!.\\\184\145B)\20i\tFZk,Mk\236\213$\141\6l\218\24\1403\231\1848gf\206$\147f\18'i\156\2287\204\237\1563\183\239y\222\231\249\189\239\132\196V\173g\181\221\166\207\r\185\199\201\22\240\181\130\28DH\196\11 \23\132\186\219[\176B\178>\168#\148r[\182\1392u_\175\129\\\160\181\177\175=\240H\164\152\141\166^O\233\247\128G\237\202T\29\1556\239\1301\163~v\198tvd,\222\2\190\26\212%\t\182\25p\192\179z\151\177\176i\135}\233\136\155(HZ\17\250Z\0O\189\186\148\25\195\30\7\188lO\182/\221\0262C)Gf\"\16989\151|\237\19#\173\t\253\191\2\15\185\251\144E_\217\171\251\188j\192\147\182!\22\139\178#\150\174D\156\157\140y_\248\168\21\161\175\6x\181\219(-\209\249<f\191W<\157=/\138r\138^\190\18%m\173\n}e\192\23w\27\193v\145D\151\14]\30\247\160~{\237V\168\160^N\213Kk\189\128y_\249\216p\235@o\28x\161\130\186\221n}\250\245\234\209\174[\132\187\220QstQ\200\160\175\190\202\208\139>\203\148\30\20*\217\240?\157d5\6<B\140{<\227E\207y\164.\204\212bBviNU\149\254\185CNT\186\1594h\147E9\146\199\155\238\143\23\252\146\242wK\199K\178\241\128\167\29\7\3^\179\223\195\185n#dQYOI\205\1722t\142\251\2127\198W\252\14wkWt\163\174\148B6\31H\214\7\254r\192\219\20\177\207{^\167\225ncm\160G\2f|\239'g\157\241\187\25s\232\210\1\186t\n\30\18\233\182\211v\29\238\195\253\218t\186\211\188?%\166M\249\195\184\139\206\186\236ZM\30E\"\201Z'\197\173\128\23\148\176\211\7\222\16$J+\2366\154_\165,K\2025k>\203\143d\21\18\1525a\220o.\185h\200y\179\149\145ZX;\240K\1O\141\164\205\187\6\237\200\r\234\219_\229%\174\197'\127\177g\135\26gOr\215\2344\171\\W\141\250\209w\134]\169\1\223\228\149\157\250\192S#y\222\135\250P\2180\176\23\2^\186\27i\236\245\213\224\173.9\252e\196q\199r\224\11B\243\214v\22\3\143\196\232\241\1907Q\\\164\132V\17346\171\205\236\172S\142\250\214\176\191+2l\130\222k\129\7\5E\5\7\r\218!\206\26\194\205U)\212*\2481C\142:\230\\s\1625\15<\r\201\189\14\233\223\192F\178\190\224\203\227\251\31'\29v\196I\215k\2546Y\177\230S\224\169\178\233\241\182wtn\"#i\196j\226\156\222\175\25q\194\144\211.\215\249\199*Y\190\155\15I\0162\2438hP7\226Mh$\141\4l\156\235\140\230\156s\218\15N\0255Yg2\149\143\245\252m\166\240{\189\224\160}\155*$\155\227\240\2204f\212/\206\251\213\132)3\183\214xH\158\240\150\151\236B)wn\182\170\17\197/\156\r\204\1552\225\138\11\166\\5c\18\177I%\193us\240/\233\138K\24\172\192\159\160\0\0\0\0IEND\174B`\130",
		'\137PNG\r\n\26\n\0\0\0\rIHDR\0\0\1\0\0\0\0\24\8\4\0\0\0\191\137\235\175\0\0\4\162IDATx\218\237\153\237oSe\24\198\127\207i7\152@;\198hge\11\186\14\166\155\1750Q3\194B@\130Y\178\144\152\8\159\240\131\159\140\225\0312A\18QLf\"\1601\145l\26\152\129\128\26M\28\134\18907q\27\141\27(t0H{\30?\156\231\188\180=\237\206\182\179\178v\189\151,9==\231\244<\247u_\215}_\143\144\172\201\16\0084\0tt\151\243\1\4\0\18\157\178^"!\215Z\2265DV\210\5\146M\4\213\209<\15\179\174\209\208\208\145\229\t\132\181\3\0A\0IZ\29m\160\1378;y\158\22\162H6S\173\206$\153\2271\1273\2018\227\0123\194\191\234L0\15[T\0\176\234CC\168\212\215\208\193!:\137\211\160$`\161\248\135\171\\\224\7\174#\21\131\148\149(\148;\0\236\132E9\192;\188\197v\235\\Z\165T\128R|C\245\141\255\210\18\12\227\248w\2508\195\207\229\198\5\229\12\0\129\166\234~\15\31p\132-*\149i\213\0\nOw1\218@\179C\248\158\147|\197\3\197*e\192\5\229\n\0\r\141\20\16\164\135\15\217\175*\30\171\247_lH$\186\130\193\159\156\2304\195\138\11\210\165\r\130r\4\128\169\248\181\188\203\t^TU\172y\172\248\194\145\6\2\192<\223\241)_\243X\29/\143\11L\25\18\174\192\147\1500U\0\224\129\244%:\208\206\251\188\1996\149\154\128\175O\209-.\24\228\20\1593\173\156\131\197\192@\168?\187\23Y\24\212B=A\1502\0\132\245\242~c\221$}\232\228\4=T\131\165\246\254\135\1\179\0p\135s\2442@\210\2253\144\245.\194Q\231n)\223D\152:"\196\136PO\20H2\131\224!CL0\197\1405\190\154&\149o\6U1\0`/\138\238\t\235\154\5\7\233\249\238\198\146Vq\152\1438\8@\202r\243V.l.\248\139\139\156\231\n\147\30\175\12\16\227Y\26\216M\1488\205\132\168\201\251\221\251$\152b\146\t\198\185\196\136\130\185\31\210\179\194\0000R\153\202\250\172\142F\182\179\131\26$\245l\4n3C\130)\18\220\225\30s.\150\172t\140gN\30qB\170\141#\28\165\205W\197\247\198\5i\245\166\144d\136?\24a\140[$H3\11\192zB@\21\17\234\168\'J#/S\20339)w\27-E\150|\233\1402\1965\250\248\149G~\140\164+\1\128l\1875\194s\180\210\202\14"l%Bm\222+\231\248\143a\198\24\228:\183\25\2011e\221b+mtr\1447\169Z\17\197\247\206\5\217\201Js\15\128j6 ]\0\169;\220\134BC\169\147\r\131\214\1677\25\224,}\204)\152,q\26\241\27\0\1\213)\3lc\31{\217E\11a\151\201\218\157/\156q\139\187\220\224\6\211$\152%\1\204\171%\221B\144\6^\2255Z\137\179Y}?\229r\143\226\134T\189\1\174\191\196n\224D\158>\200\219\19$\210\146\183\t\190\228\11eO\5\172\167?\1\0\24\187k)e\183\190N\23{\217\195F\7M\22j\0\157.\156\1\142\220\5\148\8\30\241\0\128PF\173\25\213W<\210\247\154\170\220\246\215o\2061Wi\128\2078Kb)V\181\31\0\176\251oA\'\1998l\217\173i\1645\192,\229\21Q\136\22.\221\188!1\171/\241\197\151\30C\22f9\207\199\\Yl_\176<\0\216x\171\226Uz\232\230\165\12\187U\148PE\149r\152\246\20\244\243\t\231Hz\183\170\151\n\0c\143\220@\217n\142\210\205\206\156\158\184\18\197\149\28]\129`\140S\156aTq\129\204\240\16\150\r\0\163\174\205\209.\198!\142\179o\2134a\149\176\173\234~N\242-\243jF\200+\t^\1 \148\205j\162\169\157\3t\211A\168\146\250U\220\23\140\242\r\189\\\6\139\rrD\161\16\0\236a\197N|\136\14\222f?\187,\31\155\'2wWbaA0\27\231\203\244\210\199\160\195Zs\236(\152\0\16\25\251R\182\219m\198zZ\232\162\1397\136Y\132\191\214;\240\210\224\2\211K\253\133~.\240\19\24736\206d!\6X\199\2114\211L\1566\218i\202\152?E%\245%(\t0\205U.r\137Qe\169Y\12\16\166\6I\15201\234h\160\145(/\208\196S\142\27\165\2428\\\149(\rI\144\142\236M0\2005~\228\183\255\1Hp\160#\147\182\214+\0\0\0\0IEND\174B`\130',
	}
	for i, bytes in snowPngs do
		writefile("SanjiZ/snow" .. i .. ".png", bytes)
		snowBars[i] = makeInstance("ImageLabel", {
			Parent = ScreenGui,
			BackgroundTransparency = 1,
			Image = getcustomasset("SanjiZ/snow" .. i .. ".png"),
			AnchorPoint = Vector2.new(0, 1),
			Size = UDim2.fromOffset(i == 1 and 92 or 128, 0),
		})
	end
end)

local mainPill = makeInstance("TextButton", {
	Parent = ScreenGui,
	Text = "",
	AutoButtonColor = false,
	ClipsDescendants = true,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	BackgroundColor3 = Color3.fromRGB(22, 8, 5),
	BackgroundTransparency = 0.1,
	ZIndex = 2,
})
makeInstance("UICorner", { Parent = mainPill, CornerRadius = UDim.new(0, 20) })
makeInstance("UIStroke", { Parent = mainPill, Color = WHITE_COLOR, Transparency = 0.91 })

local fireLayer = makeInstance("Frame", {
	Parent = mainPill, BackgroundColor3 = WHITE_COLOR, BackgroundTransparency = 0.55,
	BorderSizePixel = 0, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 0,
})
makeInstance("UICorner", { Parent = fireLayer, CornerRadius = UDim.new(0, 17) })
local fireLayerGrad = makeInstance("UIGradient", {
	Parent = fireLayer,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 40, 0)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 100, 10)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 180, 40)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 100, 10)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 40, 0)),
	}),
})
local fireLayer2 = makeInstance("Frame", {
	Parent = mainPill, BackgroundColor3 = WHITE_COLOR, BackgroundTransparency = 0.68,
	BorderSizePixel = 0, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -14), ZIndex = 1,
})
makeInstance("UICorner", { Parent = fireLayer2, CornerRadius = UDim.new(0, 15) })
local fireLayer2Grad = makeInstance("UIGradient", {
	Parent = fireLayer2,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 160, 30)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 80, 10)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 210, 80)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 90, 15)),
	}),
})
local fireT = 0
RunService.Heartbeat:Connect(function(dt)
	fireT += dt
	fireLayerGrad.Rotation = (fireT * 35) % 360
	fireLayer.BackgroundTransparency = 0.5 + math.sin(fireT * 2.4) * 0.12
	fireLayer2Grad.Rotation = -(fireT * 55) % 360
	fireLayer2.BackgroundTransparency = 0.62 + math.sin(fireT * 3.1 + 1) * 0.1
end)

local borderImage = makeInstance("ImageLabel", {
	Parent = ScreenGui, BackgroundTransparency = 1, Image = BORDER_ASSET,
	ScaleType = Enum.ScaleType.Stretch, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 14 + 128), Size = UDim2.fromOffset(450, 346), ZIndex = 1,
})

makeInstance("ImageLabel", {
	Parent = mainPill, BackgroundTransparency = 1, Image = N_LOGO_ASSET,
	Position = UDim2.new(0, 13, 0, 10), Size = UDim2.new(0, 20, 0, 20), ZIndex = 3,
})

local contentGroup = makeInstance("CanvasGroup", {
	Parent = mainPill, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 360, 0, 286), ZIndex = 3,
})

local brandLabel = makeLabel({ Parent = mainPill, Text = "Sanji 🔥", Font = Enum.Font.BuilderSansBold, Position = UDim2.new(0, 40, 0, 12), Size = UDim2.new(0, 60, 0, 16), ZIndex = 3 })
local seasonLabel = makeLabel({ Parent = mainPill, Text = "Christmas", Position = UDim2.new(0, 102, 0, 12), Size = UDim2.new(0, 70, 0, 16), ZIndex = 3 })
local elapsedLabel = makeLabel({ Parent = mainPill, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -174, 0, 12), Size = UDim2.new(0, 100, 0, 16), ZIndex = 3 })

local statusClip = makeInstance("Frame", { Parent = mainPill, BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 })
local statusClipScale = makeInstance("UIScale", { Parent = statusClip })
local statusLabel = makeLabel({ Parent = statusClip, Text = "Starting", TextSize = 24, Font = Enum.Font.BuilderSansExtraBold, Size = UDim2.new(0, 600, 0, 24), ZIndex = 3 })

local progressLabel = makeLabel({ Parent = mainPill, Text = "", TextSize = 24, Font = Enum.Font.BuilderSansExtraBold, Size = UDim2.new(0, 120, 0, 24), ZIndex = 3 })
local progressScale = makeInstance("UIScale", { Parent = progressLabel })

local candyRow = makeInstance("Frame", { Parent = mainPill, BackgroundTransparency = 1, Size = UDim2.new(0, 200, 0, 40), ZIndex = 3 })
local candyRowScale = makeInstance("UIScale", { Parent = candyRow })
makeInstance("ImageLabel", { Parent = candyRow, BackgroundTransparency = 1, Image = "rbxassetid://79070068362905", ImageRectOffset = Vector2.new(1, 761), ImageRectSize = Vector2.new(150, 150), Size = UDim2.new(0, 40, 0, 40) })
local candyValueLabel = makeLabel({ Parent = candyRow, Text = "0", TextSize = 29, Font = Enum.Font.BuilderSansExtraBold, Position = UDim2.new(0, 48, 0, 0), Size = UDim2.new(0, 150, 0, 40) })

local locationLabel = makeLabel({ Parent = contentGroup, Text = "", TextTransparency = 0.35, Position = UDim2.new(0, 16, 0, 59), Size = UDim2.new(0, 200, 0, 16) })
local resetTimerLabel = makeLabel({ Parent = contentGroup, Text = "", TextTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 204, 0, 59), Size = UDim2.new(0, 140, 0, 16) })
local gainedCandyLabel = makeLabel({ Parent = contentGroup, Text = "", TextTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 204, 0, 94), Size = UDim2.new(0, 140, 0, 16) })

makeLabel({ Parent = contentGroup, Text = "Krampus", TextSize = 17, Font = Enum.Font.BuilderSansBold, Position = UDim2.new(0, 16, 0, 136), Size = UDim2.new(0, 100, 0, 18) })
local krampusNeedLabel = makeLabel({ Parent = contentGroup, Text = "", TextTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 144, 0, 137), Size = UDim2.new(0, 200, 0, 16) })

for idx, reqInfo in { { "Stockings", "Christmas Stocking", 10, 761 }, { "Ornaments", "Christmas Ornament", 30, 457 } } do
	local rowY = 129 + idx * 28
	makeInstance("ImageLabel", {
		Parent = contentGroup, BackgroundTransparency = 1,
		Image = "rbxassetid://137689804159737",
		ImageRectOffset = Vector2.new(1, reqInfo[4]),
		ImageRectSize = Vector2.new(150, 150),
		Position = UDim2.fromOffset(16, rowY + 1), Size = UDim2.new(0, 26, 0, 26),
	})
	makeLabel({ Parent = contentGroup, Text = reqInfo[1], TextSize = 15, Position = UDim2.fromOffset(51, rowY), Size = UDim2.new(0, 120, 0, 28) })
	local partLabel = makeLabel({ Parent = contentGroup, TextSize = 15, Font = Enum.Font.BuilderSansBold, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(220, rowY), Size = UDim2.new(0, 100, 0, 28) })
	local iconImg = makeInstance("ImageLabel", { Parent = contentGroup, BackgroundTransparency = 1, Position = UDim2.fromOffset(328, rowY + 6), Size = UDim2.new(0, 16, 0, 16) })
	krampusReqRows[idx] = { Item = reqInfo[2], Need = reqInfo[3], Part = partLabel, Icon = iconImg }
end

local TOGGLE_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function makeToggleRow(yPos, labelText, getter, setter)
	makeLabel({ Parent = contentGroup, Text = labelText, TextSize = 14, Position = UDim2.fromOffset(16, yPos), Size = UDim2.new(0, 250, 0, 20) })
	local isOn = getter()
	local toggle = makeInstance("TextButton", {
		Parent = contentGroup, Text = "", AutoButtonColor = false,
		BackgroundColor3 = isOn and Color3.fromRGB(0, 150, 255) or Color3.fromRGB(60, 60, 65),
		Position = UDim2.new(0, 300, 0, yPos - 2),
		Size = UDim2.fromOffset(44, 24), BorderSizePixel = 0,
	})
	makeInstance("UICorner", { Parent = toggle, CornerRadius = UDim.new(1, 0) })
	local knob = makeInstance("Frame", {
		Parent = toggle, BackgroundColor3 = WHITE_COLOR,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, isOn and 22 or 2, 0.5, 0),
		Size = UDim2.fromOffset(20, 20), BorderSizePixel = 0,
	})
	makeInstance("UICorner", { Parent = knob, CornerRadius = UDim.new(1, 0) })
	toggle.Activated:Connect(function()
		local on = not getter()
		setter(on)
		TweenService:Create(toggle, TOGGLE_TWEEN, {
			BackgroundColor3 = on and Color3.fromRGB(0, 150, 255) or Color3.fromRGB(60, 60, 65),
		}):Play()
		TweenService:Create(knob, TOGGLE_TWEEN, {
			Position = on and UDim2.new(0, 22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		}):Play()
	end)
end

makeToggleRow(222, "Auto Christmas Deliveries", function() return getgenv().SanjiDeliveries end, function(v) getgenv().SanjiDeliveries = v end)
makeToggleRow(252, "Auto Festive Gacha", function() return getgenv().SanjiFestiveGacha end, function(v) getgenv().SanjiFestiveGacha = v end)

local function createIconButton(xOffset, iconAsset, onActivated)
	local btn = makeInstance("TextButton", {
		Parent = mainPill, Text = "", AutoButtonColor = false,
		BackgroundColor3 = WHITE_COLOR, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, xOffset, 0, 20),
		Size = UDim2.new(0, 28, 0, 28), ZIndex = 4,
	})
	local img = makeInstance("ImageLabel", {
		Parent = btn, BackgroundTransparency = 1, Image = iconAsset,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 15, 0, 15),
	})
	local btnScale = makeInstance("UIScale", { Parent = btn })
	makeInstance("UICorner", { Parent = btn, CornerRadius = UDim.new(1, 0) })
	btn.MouseEnter:Connect(function() btn.BackgroundTransparency = 0.9 end)
	btn.MouseLeave:Connect(function() btn.BackgroundTransparency = 1 btnScale.Scale = 1 end)
	btn.MouseButton1Down:Connect(function() btnScale.Scale = 0.88 end)
	btn.MouseButton1Up:Connect(function() btnScale.Scale = 1 end)
	btn.Activated:Connect(onActivated)
	return img
end

local playIcon = createIconButton(-48, ICONS.Play, function() getgenv().Kaitun = not getgenv().Kaitun ShowStatus() end)
local pauseBars = makeInstance("Frame", { Parent = playIcon.Parent, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0) })
for _, barX in { 11, 15 } do
	makeInstance("UICorner", {
		Parent = makeInstance("Frame", {
			Parent = pauseBars, BackgroundColor3 = WHITE_COLOR,
			Position = UDim2.fromOffset(barX, 9), Size = UDim2.new(0, 2, 0, 10),
		}),
	})
end
local foldIcon = createIconButton(-20, ICONS.Fold, function() SetFold(1 - saveData.Fold) end)
mainPill.Activated:Connect(function() SetFold(0) end)

Mix = function(a, b, alpha) return a + (b - a) * math.min(alpha or fold, 1) end

Draw = function()
	local titleScale = math.min(1, (314 - curStatusWidth.Y) / curStatusWidth.X)
	local rightBase = 50 + curStatusWidth.X * 0.65
	local progressPad = if curStatusWidth.Y > 1 then 10 + curStatusWidth.Y * 0.65 else 2
	local rightOffset = rightBase + progressPad
	local pillWidth = math.round(Mix(360, rightOffset + (48 + GetWidth(candyValueLabel.Text) * 1.21) * 0.5 + 40) / 2) * 2
	local pillHeight = math.round(Mix(286, 40))
	mainPill.Size = UDim2.fromOffset(pillWidth, pillHeight)
	borderImage.Visible = fold < 0.5
	if borderImage.Visible then
		borderImage.Size = UDim2.fromOffset(pillWidth + 90, pillHeight + 90)
		borderImage.Position = UDim2.new(0.5, 0, 0, 14 + pillHeight / 2)
	end
	statusClip.Size = UDim2.fromOffset(curStatusWidth.X + 2, 24)
	statusClip.Position = UDim2.fromOffset(Mix(16, 40, fold * 2), Mix(35 + 14 * (1 - titleScale), 12))
	statusClipScale.Scale = Mix(titleScale, 0.65)
	progressLabel.Position = UDim2.fromOffset(Mix(344 - curStatusWidth.Y, 50 + curStatusWidth.X * 0.65), Mix(35, 12))
	progressScale.Scale = Mix(1, 0.65)
	candyRow.Position = UDim2.fromOffset(Mix(16, rightOffset), Mix(82, 10))
	candyRowScale.Scale = Mix(1, 0.5)
	brandLabel.TextTransparency = Mix(0, 1, fold * 2.5)
	seasonLabel.TextTransparency = Mix(0.45, 1, fold * 2.5)
	elapsedLabel.TextTransparency = seasonLabel.TextTransparency
	contentGroup.GroupTransparency = brandLabel.TextTransparency
	playIcon.Parent.Visible = fold < 0.5
	for i, snowBar in snowBars do
		local offsetX = if i == 1 then 16 - pillWidth / 2 else pillWidth / 2 - 148
		snowBar.Position = UDim2.new(0.5, offsetX, 0, 15)
	end
end

Move = function()
	renderConn = renderConn or RunService.RenderStepped:Connect(function(deltaTime)
		local dt = math.min(deltaTime, 0.05)
		for _ = 1, 4 do
			foldVel += ((saveData.Fold - fold) * 196 - foldVel * 23) * dt / 4
			fold += foldVel * dt / 4
		end
		curStatusWidth, statusWidthVel = TweenService:SmoothDamp(curStatusWidth, targetStatusWidth, statusWidthVel, 0.13, math.huge, dt)
		if math.abs(saveData.Fold - fold) + math.abs(foldVel) < 0.001 and (targetStatusWidth - curStatusWidth).Magnitude < 0.1 then
			renderConn:Disconnect()
			renderConn = nil
			fold = saveData.Fold
			foldVel = 0
			curStatusWidth = targetStatusWidth
		end
		Draw()
	end)
end

SetFold = function(nextFold)
	saveData.Fold = nextFold
	foldIcon.Image = if nextFold == 1 then (ICONS.Open or ICONS.Fold) else ICONS.Fold
	Move()
end

GetWidth = function(text)
	return game:GetService("TextService"):GetTextSize(text, 24, Enum.Font.BuilderSansExtraBold, Vector2.new(1000, 24)).X
end

SetTitle = function(text)
	local oldLabel = statusLabel
	local tweenInfo = TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	statusLabel = oldLabel:Clone()
	statusLabel.Text = text
	statusLabel.Position = UDim2.new(0, 0, 0, 24)
	statusLabel.Parent = statusClip
	TweenService:Create(statusLabel, tweenInfo, { Position = UDim2.new() }):Play()
	TweenService:Create(oldLabel, tweenInfo, { Position = UDim2.new(0, 0, 0, -24) }):Play()
	task.delay(0.4, oldLabel.Destroy, oldLabel)
end

Comma = function(value) return (string.gsub(value, "^(%d+)(%d%d%d)$", "%1,%2")) end

GetPlace = function()
	local minDist = math.huge
	local bestPlace = nil
	for _, loc in workspace._WorldOrigin.Locations:GetChildren() do
		if loc.Name ~= "Sea" then
			local dist = localPlayer:DistanceFromCharacter(loc.Position)
			if dist > 0 and dist < minDist and dist <= loc.Mesh.Scale.X then
				minDist = dist
				bestPlace = loc.Name
			end
		end
	end
	return bestPlace or "At sea"
end

GetCount = function()
	local foe = GetFoe()
	if statusText == "Delivering gifts" and santaStatus.Limit then
		return santaStatus.Limit - santaStatus.Left .. " / " .. santaStatus.Limit
	end
	if not foe or not string.find(statusText, "Fighting") then return "" end
	if InArena() then
		return math.ceil(foe.Humanoid.Health / foe.Humanoid.MaxHealth * 100) .. "% HP"
	end
	local count = 0
	for _, mob in workspace.Enemies:GetChildren() do
		if IsFoe(mob) then count += 1 end
	end
	return count .. " left"
end

local DELTA_ITEMS = {
	{ key = "Candy", display = "Candy", color = 0xFF69B4, emoji = "🍬" },
	{ key = "Christmas Stocking", display = "Stockings", color = 0xFF3333, emoji = "🧦" },
	{ key = "Christmas Ornament", display = "Ornaments", color = 0xA020F0, emoji = "🎄" },
}

local function checkKrampusReady()
	if krampusPinged then return end
	local stock = GetItem("Christmas Stocking")
	local orn = GetItem("Christmas Ornament")
	if stock >= 10 and orn >= 30 then
		krampusPinged = true
		postEmbed(
			"🎄 Krampus Materials Ready",
			table.concat({
				userBlock(), "", SEP,
				"**🎁 Materials**",
				string.format("• 🧦 Stockings: `%d / 10` %s", stock, stock >= 10 and "✅" or "❌"),
				string.format("• 🎄 Ornaments: `%d / 30` %s", orn, orn >= 30 and "✅" or "❌"), "",
				"**🚀 Action**",
				"• Krampus can now be summoned at the Elf",
				"• Portal entry route: `ELF_POS → ChristmasTreeElf → Summon`",
			}, "\n"),
			0xFFD700, KRAMPUS_PING_ID
		)
	end
end

local function checkItemDeltas()
	local now = tick()
	for _, item in DELTA_ITEMS do
		local cur = GetItem(item.key)
		local prev = itemBaselines[item.key]
		if prev and cur > prev then
			pendingDeltas[item.key] = (pendingDeltas[item.key] or 0) + (cur - prev)
		end
		itemBaselines[item.key] = cur
	end
	for _, item in DELTA_ITEMS do
		local pending = pendingDeltas[item.key] or 0
		if pending > 0 and (now - (lastItemLogAt[item.key] or 0)) > 15 then
			lastItemLogAt[item.key] = now
			pendingDeltas[item.key] = 0
			postEmbed(
				string.format("%s %s Gained", item.emoji, item.display),
				table.concat({
					userBlock(), "", SEP,
					string.format("**+%d %s**", pending, item.display),
					string.format("• Gained: `+%d`", pending),
					string.format("• Total Now: `%s`", Comma(GetItem(item.key))),
				}, "\n"),
				item.color
			)
		end
	end
	checkKrampusReady()
end

ShowStatus = function()
	GetGifts()
	local active = getgenv().Kaitun
	local elapsed = os.time() - saveData.Start
	local candy = GetItem("Candy")
	local titleText = if active and statusText then statusText else "Paused"
	local countText = if active and GetCount() then GetCount() else ""
	local portalOpen = workspace:GetAttribute("ChristmasKrampusFight") == "Open"
	local toNext = getResetIn()

	saveData.Got = (saveData.Got or 0) + math.max(candy - (saveData.Candy or candy), 0)
	saveData.Candy = candy

	if countText ~= progressLabel.Text or titleText ~= statusLabel.Text or Comma(candy) ~= candyValueLabel.Text then
		candyValueLabel.Text = Comma(candy)
		targetStatusWidth = Vector2.new(GetWidth(titleText), GetWidth(countText) + (#countText > 0 and 12 or 0))
		Move()
	end
	if titleText ~= statusLabel.Text then SetTitle(titleText) end

	progressLabel.Text = countText
	local locText = if active then (if InHouse() then roomKind .. " house" else GetPlace()) else "Press play to continue"
	locationLabel.Text = locText or "Press play to continue"

	if toNext >= 0 and toNext < 100000 then
		local sec = math.floor(toNext)
		if sec >= 3600 then
			resetTimerLabel.Text = string.format("Next gift: %d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
		else
			resetTimerLabel.Text = string.format("Next gift: %02d:%02d", sec // 60, sec % 60)
		end
	else
		resetTimerLabel.Text = "Next gift: --:--"
	end

	gainedCandyLabel.Text = if saveData.Got > 0 then ("+%* this run"):format(Comma(saveData.Got)) else ""
	elapsedLabel.Text = if elapsed >= 3600 then string.format("%dh %dm", elapsed // 3600, elapsed // 60 % 60) else (elapsed // 60 .. "m")
	krampusNeedLabel.Text = if portalOpen then "Portal open" else "Ready to call"

	for i = 2, 1, -1 do
		local req = krampusReqRows[i]
		local have = GetItem(req.Item)
		req.Part.Text = have .. " / " .. req.Need
		req.Icon.Image = if have >= req.Need then (ICONS.Own or ICONS.Miss) else ICONS.Miss
		req.Icon.ImageColor3 = if have >= req.Need then GREEN_COLOR else RED_COLOR
		if have < req.Need and not portalOpen then
			krampusNeedLabel.Text = ("Needs %* %*%*"):format(req.Need - have, if i == 1 then "stocking" else "ornament", if req.Need - have > 1 then "s" else "")
		end
	end

	for i, snowBar in snowBars do
		local barHeight = if santaStatus.Limit then (santaStatus.Limit - santaStatus.Left) / santaStatus.Limit * (if i == 1 then 9 else 12) else 0
		TweenService:Create(snowBar, TweenInfo.new(0.9, Enum.EasingStyle.Quint), {
			Size = UDim2.fromOffset(snowBar.Size.X.Offset, barHeight),
		}):Play()
	end

	playIcon.Visible = not active
	pauseBars.Visible = active
	saveData.At = os.time()
	writefile(saveFile, HttpService2:JSONEncode(saveData))

	pcall(checkItemDeltas)
end

targetStatusWidth = Vector2.new(GetWidth("Starting"), 0)
curStatusWidth = targetStatusWidth
foldIcon.Image = if fold == 1 then (ICONS.Open or ICONS.Fold) else ICONS.Fold
ScreenGui.Parent = localPlayer.PlayerGui

if BG_ASSET then
	local bgImage = makeInstance("ImageLabel", {
		Parent = mainPill, BackgroundTransparency = 1, Image = BG_ASSET,
		ScaleType = Enum.ScaleType.Crop, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, 0, 1, 0), ZIndex = 1,
	})
	fireLayer.Visible = false
	fireLayer2.Visible = false
	local bgTween = TweenService:Create(
		bgImage,
		TweenInfo.new(7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.new(1.12, 0, 1.12, 0) }
	)
	bgTween:Play()
	reportBgAsset(true, "Downloaded, loaded via getcustomasset and animated", "N/A")
else
	fireLayer.Visible = true
	fireLayer2.Visible = true
end

Move()

task.spawn(function()
	while ScreenGui.Parent do
		local ok, err = pcall(ShowStatus)
		if not ok then warn(err) logError("ShowStatus", err) end
		task.wait(0.5)
	end
end)

christmasEvent.OnClientEvent:Connect(function(eventType, arg2, arg3, arg4, arg5)
	local ok, err = pcall(function()
		if eventType == "RoomHouse" then
			roomDeadline = tick()
			roomKind = string.gsub(arg2, "(%l)(%u)", "%1 %2")
		elseif eventType == "RoomScene" then
			roomDeadline = tick()
		elseif eventType == "ChimneyArrive" then
			roomDeadline = tick()
			table.clear(roomBells)
			roomFree = false
			finishTarget = nil
			globeTarget = nil
			smashCooldownAt = 0
			return
		end
		if eventType == "ChimneyRest" then
			chimneyCooldowns[arg2] = arg3
			return
		end
		if eventType == "RoomHouse" then
			if (arg3 == "Say" or arg3 == "Reply") and arg4 and getgenv().KaitunId == runId then
				christmasEvent:FireServer("RoomHouse", arg4, true)
				return
			end
		end
		if arg2 == "RichMan" and arg3 == "Errand" then
			errandPending = true
		elseif arg2 == "SnowGlobe" and arg3 == "Guide" then
			globeTarget = arg5[2]:FindFirstChildWhichIsA("BasePart", true).Position
		elseif arg2 == "SnowGlobe" and arg3 == "Cannon" then
			globeTarget = nil
			task.spawn(ShootGlobe)
		elseif arg2 == "Free" or arg2 == "Hold" then
			roomFree = arg2 == "Free"
		elseif arg2 == "Finish" then
			finishTarget = ToPos(arg3)
		elseif arg2 == "Ring" then
			roomBells[arg3] = arg4 and ToPos(arg4.Spot)
		end
	end)
	if not ok then warn(err) logError("ChristmasEvent", err) end
end)

task.spawn(function()
	while getgenv().KaitunId == runId do
		if getgenv().Kaitun and getgenv().CandyBuy then
			local ok, err = pcall(BuyCandy)
			if not ok then warn(err) logError("BuyCandy", err) end
		end
		task.wait(10)
	end
end)

if not getgenv().LagFixed then
	getgenv().LagFixed = true
	pcall(ReduceLag)
end

task.spawn(function()
	while getgenv().KaitunId == runId do
		if getgenv().Kaitun then
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				pcall(EquipBuso)
			end
		end
		task.wait(4)
	end
end)

-- Main loop: Gift Wave > Festive Gacha > Run (Deliveries > Box open)
while task.wait() and getgenv().KaitunId == runId do
	if getgenv().Kaitun then
		pcall(sethiddenproperty, localPlayer, "MaxSimulationRadius", 5000)
		pcall(sethiddenproperty, localPlayer, "SimulationRadius", 5000)
		local ok, err
		if giftWaveShouldRun() then
			ok, err = pcall(RunGiftWave)
		elseif festiveGachaShouldRun() then
			ok, err = pcall(RunFestiveGacha)
		else
			ok, err = pcall(Run)
		end
		if not ok then warn(err) logError("Run", err) end
	end
																							end
