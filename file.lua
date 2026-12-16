repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

local HUB_NAME = "Sanji Hub"
local DEVELOPER_NAME = "Sanji"

local SANJI_IMAGE_URL = "https://i.pinimg.com/736x/64/3b/3d/643b3dbd692a67b17885bcd113c565cf.jpg"
local SANJI_FALLBACK_ASSET = "rbxassetid://0"

local function ResolveSanjiToggleImage()
	local getAssetFn = (type(getcustomasset) == "function" and getcustomasset)
		or (type(getsynasset) == "function" and getsynasset)

	if getAssetFn and type(writefile) == "function" then
		local fileName = "SanjiHub_Toggle.jpg"
		local okDownload, rawData = pcall(function()
			return game:HttpGet(SANJI_IMAGE_URL)
		end)
		if okDownload and type(rawData) == "string" and #rawData > 0 then
			local okWrite = pcall(writefile, fileName, rawData)
			if okWrite then
				local okAsset, assetUri = pcall(getAssetFn, fileName)
				if okAsset and type(assetUri) == "string" and assetUri ~= "" then
					return assetUri
				end
			end
		end
	end

	return SANJI_FALLBACK_ASSET
end

local RESOLVED_TOGGLE_IMAGE = ResolveSanjiToggleImage()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

local RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
local CommF = RemotesFolder and RemotesFolder:FindFirstChild("CommF_")
local CommE = RemotesFolder and RemotesFolder:FindFirstChild("CommE")
local ModulesFolder = ReplicatedStorage:FindFirstChild("Modules")
local Net = ModulesFolder and ModulesFolder:FindFirstChild("Net")

local function GetCamera()
	return Workspace.CurrentCamera
end

local function SafeCall(fn, ...)
	local ok, res = pcall(fn, ...)
	return ok, res
end

local function Jitter(base, spread)
	local s = spread or 0.03
	return math.max(0.02, base + (math.random() * 2 - 1) * s)
end

local function FormatNumber(n)
	local num = tonumber(n) or 0
	local sign = num < 0 and "-" or ""
	local absInt = math.floor(math.abs(num) + 0.5)
	local formatted = tostring(absInt)
	while true do
		local replaced, count = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = replaced
		if count == 0 then break end
	end
	return sign .. formatted
end

local function GetRequestFunction()
	if type(request) == "function" then return request end
	if type(http_request) == "function" then return http_request end
	if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
	if type(http) == "table" and type(http.request) == "function" then return http.request end
	if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
	return nil
end

local function DetectExecutorName()
	if type(identifyexecutor) == "function" then
		local ok, name = pcall(identifyexecutor)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	if type(getexecutorname) == "function" then
		local ok, name = pcall(getexecutorname)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	if type(syn) == "table" then return "Synapse" end
	if type(fluxus) == "table" then return "Fluxus" end
	if type(KRNL_LOADED) == "boolean" and KRNL_LOADED then return "KRNL" end
	if type(getgenv) == "function" then
		local env = getgenv()
		if type(env) == "table" and type(env.EXECUTOR_NAME) == "string" and env.EXECUTOR_NAME ~= "" then
			return env.EXECUTOR_NAME
		end
	end
	return "Unknown Executor"
end

local EXECUTOR_NAME = DetectExecutorName()

local function HttpGetJson(url)
	local reqFn = GetRequestFunction()
	if reqFn then
		local ok, resp = pcall(reqFn, { Url = url, Method = "GET" })
		if ok and type(resp) == "table" and type(resp.Body) == "string" then
			local okDec, decoded = pcall(function()
				return HttpService:JSONDecode(resp.Body)
			end)
			if okDec and type(decoded) == "table" then
				return decoded
			end
		end
	end

	local okRaw, raw = pcall(function()
		return game:HttpGet(url)
	end)
	if okRaw and type(raw) == "string" then
		local okDec, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if okDec and type(decoded) == "table" then
			return decoded
		end
	end

	return nil
end

local WEBHOOK_COLORS = {
	0xF48FB1, -- Sakura Rose
	0x7C4DFF, -- Royal Violet
	0x00B0FF, -- Sky Cyan
	0x00E676, -- Emerald Mint
	0xFFAB40, -- Warm Amber
	0xFF5252  -- Crimson Coral
}
local WebhookColorIndex = 0

local function NextWebhookColor()
	WebhookColorIndex = (WebhookColorIndex % #WEBHOOK_COLORS) + 1
	return WEBHOOK_COLORS[WebhookColorIndex]
end

local function CountScriptFeatures()
	-- Covers: Auto Bounty, Camlock, Skill Config/Holds, Fast Attack, Fruit M1, Dragonstorm,
	-- Void Fruit M1, Auto PvP, Auto Buso, Auto Ken, Auto V3, Auto Soru, Auto Flee,
	-- Player ESP, Server Hop, Config/Stats Save, Webhook Alerts, Mobile UI + Scale Slider
	local totalFeatures = 18
	local activeList = {}
	return totalFeatures, activeList
end

local Config = {
	AutoBounty = false,
	Camlock = false,
	CamFOV = 250,
	CamSmooth = 0.15,
	CamPart = "Head",

	MeleeSkills = { "Z", "X", "C" },
	SwordSkills = { "Z", "X" },
	FruitSkills = { "X" },
	GunSkills = { "Z", "X" },
	Hold = {
		Melee = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
		Sword = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
		["Blox Fruit"] = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
		Gun = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 }
	},

	FastAttack = false,
	FruitM1 = false,
	Dragonstorm = false,
	VoidFruitM1 = false,

	AutoHaki = true,
	AutoKen = true,
	AutoV3 = true,
	AutoSoru = false,
	AutoEnablePVP = true,
	AutoFlee = false,
	AutoFleeHP = 30,

	ESP = false,
	ESP_ShowName = true,
	ESP_ShowLevel = true,
	ESP_ShowHealth = true,
	ESP_ShowDistance = true,
	ESP_ShowPVP = true,
	ESP_FontSize = 14,

	LockTime = 90,
	HoldWeapon = "Melee",
	SelectTeam = "Pirates",
	MaxStaySeconds = 360,
	HopRegion = "Random",
	HopPlayerRange = "1-12",
	HopBountyRange = "> 3M",
	AutoLoadConfig = true,
	AutoSaveConfig = true,

	UIScale = 1.0,
	WebhookURL = "",
	WebhookEnabled = false
}

local Random = Random.new()

local Runtime = {
	CamConn = nil,
	ChaseActive = false,
	ChaseConnection = nil,
	ActiveTween = nil,
	TweenTargetPos = nil,
	ChaseSample = nil,
	ChaseLastSnap = 0,
	OffsetAngle = Random:NextNumber(0, math.pi * 2),
	NextOffsetRefresh = 0,
	FleeActive = false,
	SoruLastTime = 0,
	SkillLoopThread = nil,
	WeaponLockUntil = 0,
	LastSkillCastTime = 0,
	SkillCastToken = 0,

	TargetPlayer = nil,
	CurrentTargetRoot = nil,
	TargetLockStart = 0,
	TempSkipUntil = {},
	NextTargetSwitch = 0,
	TargetLostTime = 0,
	LastScanTime = 0,
	CurrentStatus = "Idle",

	ESPMap = {},
	HopBusy = false,

	SessionStartClock = os.clock(),
	SessionBountyEarned = 0,
	ScriptTotalBountyEarned = 0,
	CurrentBounty = 0,
	LastObservedBounty = nil,
	BountyConn = nil,
	LastWebhookSend = 0
}

local function GetHRP(plr)
	plr = plr or LocalPlayer
	local char = plr and plr.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function GetHumanoid(plr)
	plr = plr or LocalPlayer
	local char = plr and plr.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function GetCharParts(plr)
	local char = plr and plr.Character
	if not char then return nil, nil, nil end
	return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function FindBountyStat()
	local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
	if leaderstats then
		local exact = leaderstats:FindFirstChild("Bounty/Honor")
		if exact and exact:IsA("ValueBase") then
			return exact
		end
		for _, child in ipairs(leaderstats:GetChildren()) do
			if child:IsA("ValueBase") then
				local n = string.lower(child.Name)
				if string.find(n, "bounty", 1, true) or string.find(n, "honor", 1, true) then
					return child
				end
			end
		end
	end

	for _, desc in ipairs(LocalPlayer:GetDescendants()) do
		if desc:IsA("ValueBase") then
			local n = string.lower(desc.Name)
			if string.find(n, "bounty", 1, true) then
				return desc
			end
		end
	end

	return nil
end

local function ReadCurrentBounty()
	local stat = FindBountyStat()
	if stat then
		local val = tonumber(stat.Value)
		if val then
			return val, stat
		end
	end
	return Runtime.CurrentBounty, stat
end

local function IsValidWebhookUrl(url)
	if type(url) ~= "string" then return false end
	local trimmed = url:match("^%s*(.-)%s*$")
	if trimmed == "" then return false end
	return string.find(trimmed, "https://discord.com/api/webhooks/", 1, true) == 1
		or string.find(trimmed, "https://discordapp.com/api/webhooks/", 1, true) == 1
		or string.find(trimmed, "https://canary.discord.com/api/webhooks/", 1, true) == 1
		or string.find(trimmed, "https://ptb.discord.com/api/webhooks/", 1, true) == 1
end

local function SendDiscordWebhook(eventTitle, customNote, forceSend)
	local rawUrl = tostring(Config.WebhookURL or "")
	local url = rawUrl:match("^%s*(.-)%s*$")
	if not IsValidWebhookUrl(url) then
		return false, "Invalid webhook URL"
	end
	if not forceSend and not Config.WebhookEnabled then
		return false, "Webhook disabled"
	end
	if not forceSend and (os.clock() - Runtime.LastWebhookSend) < 4 then
		return false, "Rate limit cooldown"
	end

	local totalFeatures = CountScriptFeatures()
	local activeFeatures = {}
	if Config.AutoBounty then table.insert(activeFeatures, "Auto Bounty") end
	if Config.Camlock then table.insert(activeFeatures, "Camlock") end
	if Config.FastAttack then table.insert(activeFeatures, "Fast Attack") end
	if Config.FruitM1 then table.insert(activeFeatures, "Fruit M1") end
	if Config.VoidFruitM1 then table.insert(activeFeatures, "Void M1") end
	if Config.Dragonstorm then table.insert(activeFeatures, "Dragonstorm") end
	if Config.AutoV3 then table.insert(activeFeatures, "Auto V3") end
	if Config.AutoFlee then table.insert(activeFeatures, "Auto Flee") end
	if Config.ESP then table.insert(activeFeatures, "ESP") end
	local activeSummary = #activeFeatures > 0 and table.concat(activeFeatures, ", ") or "Standby"

	local colorVal = NextWebhookColor()
	local bountyNow = ReadCurrentBounty()
	local payload = {
		username = HUB_NAME .. " | Telemetry",
		avatar_url = SANJI_IMAGE_URL,
		embeds = {
			{
				title = "🌸 " .. tostring(eventTitle or "Sanji Hub Update"),
				description = customNote or ("Live session telemetry for **" .. HUB_NAME .. "**."),
				color = colorVal,
				fields = {
					{
						name = "👤 Roblox User",
						value = string.format("**%s** (@%s)\nID: `%d`", LocalPlayer.DisplayName, LocalPlayer.Name, LocalPlayer.UserId),
						inline = true
					},
					{
						name = "⚙️ Executor",
						value = string.format("`%s`", EXECUTOR_NAME),
						inline = true
					},
					{
						name = "🧩 Script Support",
						value = string.format("**%d** total features\nActive: %s", totalFeatures, activeSummary),
						inline = false
					},
					{
						name = "💰 Bounty Stats",
						value = string.format("Current: **%s**\nSession: **+%s**", FormatNumber(bountyNow), FormatNumber(Runtime.SessionBountyEarned)),
						inline = true
					},
					{
						name = "🌐 Server",
						value = string.format("Place: `%d`\nJob: `%s`", game.PlaceId, tostring(game.JobId)),
						inline = true
					}
				},
				footer = {
					text = HUB_NAME .. " • Dev: " .. DEVELOPER_NAME
				},
				timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
			}
		}
	}

	local encoded = HttpService:JSONEncode(payload)
	local reqFn = GetRequestFunction()

	if reqFn then
		local ok, resp = pcall(reqFn, {
			Url = url,
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/json"
			},
			Body = encoded
		})
		if ok and type(resp) == "table" then
			local code = tonumber(resp.StatusCode or resp.status_code or 200) or 200
			if code >= 200 and code < 300 then
				Runtime.LastWebhookSend = os.clock()
				return true, "Sent (" .. tostring(code) .. ")"
			end
			return false, "HTTP " .. tostring(code)
		end
	end

	local okPost = pcall(function()
		HttpService:PostAsync(url, encoded, Enum.HttpContentType.ApplicationJson, false)
	end)
	if okPost then
		Runtime.LastWebhookSend = os.clock()
		return true, "Sent"
	end

	return false, "Executor HTTP request unavailable"
end

local function OnBountyValueChanged(newVal)
	local numeric = tonumber(newVal)
	if not numeric then return end
	Runtime.CurrentBounty = numeric
	if Runtime.LastObservedBounty ~= nil then
		local delta = numeric - Runtime.LastObservedBounty
		if delta > 0 then
			Runtime.SessionBountyEarned += delta
			Runtime.ScriptTotalBountyEarned += delta
			task.spawn(function()
				SendDiscordWebhook(
					"Bounty Earned (+" .. FormatNumber(delta) .. ")",
					"Your bounty increased during an active hunt.",
					false
				)
			end)
		end
	end
	Runtime.LastObservedBounty = numeric
end

local function BindBountyWatcher()
	if Runtime.BountyConn then
		Runtime.BountyConn:Disconnect()
		Runtime.BountyConn = nil
	end

	local initialVal, stat = ReadCurrentBounty()
	Runtime.CurrentBounty = initialVal
	if Runtime.LastObservedBounty == nil and stat then
		Runtime.LastObservedBounty = initialVal
	end

	if stat and stat:IsA("ValueBase") then
		Runtime.BountyConn = stat.Changed:Connect(function(val)
			SafeCall(OnBountyValueChanged, val)
		end)
	end
end

local SakuraFlowerTheme = {
	Background = Color3.fromRGB(28, 18, 24),
	Header = Color3.fromRGB(38, 24, 33),
	Sidebar = Color3.fromRGB(23, 15, 20),
	Section = Color3.fromRGB(34, 22, 30),
	Item = Color3.fromRGB(45, 29, 39),
	ItemHover = Color3.fromRGB(58, 37, 50),
	Accent = Color3.fromRGB(244, 143, 177),
	AccentDark = Color3.fromRGB(194, 92, 132),
	Text = Color3.fromRGB(255, 240, 246),
	Muted = Color3.fromRGB(196, 162, 176),
	Border = Color3.fromRGB(76, 46, 64),
	Success = Color3.fromRGB(129, 212, 168),
	Danger = Color3.fromRGB(239, 108, 128)
}

local SakuraGUI = {}
SakuraGUI.__index = SakuraGUI

function SakuraGUI.new(options)
	options = options or {}
	local self = setmetatable({}, SakuraGUI)

	local parentGui = (type(gethui) == "function" and gethui())
		or LocalPlayer:FindFirstChildOfClass("PlayerGui")
		or game:GetService("CoreGui")

	local old = parentGui:FindFirstChild("SanjiHubSakuraUI")
	if old then old:Destroy() end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SanjiHubSakuraUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = parentGui
	self.ScreenGui = screenGui

	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

	local circleBtn = Instance.new("ImageButton")
	circleBtn.Name = "SanjiCircleToggle"
	circleBtn.Size = UDim2.fromOffset(isMobile and 52 or 56, isMobile and 52 or 56)
	circleBtn.Position = UDim2.new(0.5, -26, 0.12, 0)
	circleBtn.BackgroundColor3 = SakuraFlowerTheme.Header
	circleBtn.Image = options.ToggleImage or RESOLVED_TOGGLE_IMAGE
	circleBtn.ScaleType = Enum.ScaleType.Crop
	circleBtn.BorderSizePixel = 0
	circleBtn.Active = true
	circleBtn.ZIndex = 10
	circleBtn.Parent = screenGui
	self.CircleButton = circleBtn

	Instance.new("UICorner", circleBtn).CornerRadius = UDim.new(1, 0)

	local circleStroke = Instance.new("UIStroke")
	circleStroke.Color = SakuraFlowerTheme.Accent
	circleStroke.Thickness = 2
	circleStroke.Parent = circleBtn

	local fallbackLabel = Instance.new("TextLabel")
	fallbackLabel.Name = "FallbackLabel"
	fallbackLabel.Size = UDim2.fromScale(1, 1)
	fallbackLabel.BackgroundTransparency = 1
	fallbackLabel.Text = "S"
	fallbackLabel.TextColor3 = SakuraFlowerTheme.Text
	fallbackLabel.Font = Enum.Font.GothamBold
	fallbackLabel.TextSize = 20
	fallbackLabel.Visible = (circleBtn.Image == "" or circleBtn.Image == "rbxassetid://0")
	fallbackLabel.ZIndex = 11
	fallbackLabel.Parent = circleBtn

	circleBtn:GetPropertyChangedSignal("Image"):Connect(function()
		fallbackLabel.Visible = (circleBtn.Image == "" or circleBtn.Image == "rbxassetid://0")
	end)

	local baseSize = options.Size or (isMobile and UDim2.fromOffset(540, 360) or UDim2.fromOffset(660, 460))
	self.BaseWidth = baseSize.X.Offset
	self.BaseHeight = baseSize.Y.Offset

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.fromOffset(self.BaseWidth, self.BaseHeight)
	main.Position = UDim2.new(0.5, -math.floor(self.BaseWidth / 2), 0.5, -math.floor(self.BaseHeight / 2))
	main.BackgroundColor3 = SakuraFlowerTheme.Background
	main.BorderSizePixel = 0
	main.Active = true
	main.Draggable = true
	main.Visible = true
	main.Parent = screenGui
	self.Main = main

	Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Color = SakuraFlowerTheme.Border
	mainStroke.Thickness = 1.2
	mainStroke.Parent = main

	local uiScale = Instance.new("UIScale")
	uiScale.Name = "SanjiUIScale"
	uiScale.Scale = math.clamp(tonumber(options.InitialScale) or 1.0, 0.65, 1.35)
	uiScale.Parent = main
	self.UIScale = uiScale

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 44)
	header.BackgroundColor3 = SakuraFlowerTheme.Header
	header.BorderSizePixel = 0
	header.Parent = main

	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(0.6, -14, 1, 0)
	titleLbl.Position = UDim2.fromOffset(14, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = options.Title or HUB_NAME
	titleLbl.TextColor3 = SakuraFlowerTheme.Text
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 15
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Parent = header

	local devLbl = Instance.new("TextLabel")
	devLbl.Size = UDim2.new(0.4, -104, 1, 0)
	devLbl.Position = UDim2.new(0.6, 0, 0, 0)
	devLbl.BackgroundTransparency = 1
	devLbl.Text = "Dev: " .. (options.Developer or DEVELOPER_NAME)
	devLbl.TextColor3 = SakuraFlowerTheme.Accent
	devLbl.Font = Enum.Font.GothamSemibold
	devLbl.TextSize = 12
	devLbl.TextXAlignment = Enum.TextXAlignment.Right
	devLbl.Parent = header

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.fromOffset(82, 26)
	minBtn.Position = UDim2.new(1, -94, 0.5, -13)
	minBtn.BackgroundColor3 = SakuraFlowerTheme.AccentDark
	minBtn.Text = "Hide [K]"
	minBtn.TextColor3 = SakuraFlowerTheme.Text
	minBtn.Font = Enum.Font.GothamSemibold
	minBtn.TextSize = 11
	minBtn.Parent = header

	Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

	local function setMinimized(minimized)
		main.Visible = not minimized
		circleStroke.Color = minimized and SakuraFlowerTheme.Accent or SakuraFlowerTheme.Border
	end

	local function toggleWindow()
		setMinimized(main.Visible)
	end

	local draggingCircle = false
	local dragStartPos = nil
	local startCirclePos = nil
	local movedEnough = false

	circleBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingCircle = true
			movedEnough = false
			dragStartPos = input.Position
			startCirclePos = circleBtn.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if draggingCircle and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStartPos
			if delta.Magnitude > 5 then
				movedEnough = true
			end
			if movedEnough then
				circleBtn.Position = UDim2.new(
					startCirclePos.X.Scale,
					startCirclePos.X.Offset + delta.X,
					startCirclePos.Y.Scale,
					startCirclePos.Y.Offset + delta.Y
				)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if draggingCircle and not movedEnough then
				toggleWindow()
			end
			draggingCircle = false
		end
	end)

	minBtn.MouseButton1Click:Connect(toggleWindow)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.K then
			toggleWindow()
		end
	end)

	local sidebarWidth = isMobile and 128 or 154
	local sidebar = Instance.new("ScrollingFrame")
	sidebar.Name = "Sidebar"
	sidebar.Size = UDim2.new(0, sidebarWidth, 1, -52)
	sidebar.Position = UDim2.fromOffset(8, 48)
	sidebar.BackgroundColor3 = SakuraFlowerTheme.Sidebar
	sidebar.BorderSizePixel = 0
	sidebar.ScrollBarThickness = isMobile and 2 or 3
	sidebar.Parent = main
	Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 8)

	local sideLayout = Instance.new("UIListLayout")
	sideLayout.Padding = UDim.new(0, 6)
	sideLayout.Parent = sidebar

	local sidePad = Instance.new("UIPadding")
	sidePad.PaddingTop = UDim.new(0, 8)
	sidePad.PaddingLeft = UDim.new(0, 8)
	sidePad.PaddingRight = UDim.new(0, 8)
	sidePad.Parent = sidebar

	sideLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		sidebar.CanvasSize = UDim2.fromOffset(0, sideLayout.AbsoluteContentSize.Y + 18)
	end)

	local contentHolder = Instance.new("Frame")
	contentHolder.Name = "Content"
	contentHolder.Size = UDim2.new(1, -(sidebarWidth + 20), 1, -52)
	contentHolder.Position = UDim2.fromOffset(sidebarWidth + 14, 48)
	contentHolder.BackgroundTransparency = 1
	contentHolder.Parent = main

	self.Sidebar = sidebar
	self.ContentHolder = contentHolder
	self.Tabs = {}
	self.ActiveTab = nil

	return self
end

function SakuraGUI:SetScale(scaleValue)
	local clamped = math.clamp(tonumber(scaleValue) or 1.0, 0.65, 1.35)
	if self.UIScale then
		self.UIScale.Scale = clamped
	end
end

function SakuraGUI:AddTab(name)
	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local tabBtn = Instance.new("TextButton")
	tabBtn.Size = UDim2.new(1, 0, 0, isMobile and 32 or 34)
	tabBtn.BackgroundColor3 = SakuraFlowerTheme.Item
	tabBtn.Text = name
	tabBtn.TextColor3 = SakuraFlowerTheme.Muted
	tabBtn.Font = Enum.Font.GothamSemibold
	tabBtn.TextSize = isMobile and 12 or 13
	tabBtn.Parent = self.Sidebar
	Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 7)

	local page = Instance.new("ScrollingFrame")
	page.Name = name .. "_Page"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = SakuraFlowerTheme.Section
	page.BorderSizePixel = 0
	page.ScrollBarThickness = isMobile and 3 or 4
	page.Visible = false
	page.Parent = self.ContentHolder
	Instance.new("UICorner", page).CornerRadius = UDim.new(0, 8)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = page

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = page

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 24)
	end)

	local tabObj = { Button = tabBtn, Page = page }

	local function selectTab()
		for _, t in ipairs(self.Tabs) do
			t.Page.Visible = false
			t.Button.BackgroundColor3 = SakuraFlowerTheme.Item
			t.Button.TextColor3 = SakuraFlowerTheme.Muted
		end
		page.Visible = true
		tabBtn.BackgroundColor3 = SakuraFlowerTheme.AccentDark
		tabBtn.TextColor3 = SakuraFlowerTheme.Text
		self.ActiveTab = tabObj
	end

	tabBtn.MouseButton1Click:Connect(selectTab)
	table.insert(self.Tabs, tabObj)

	if #self.Tabs == 1 then
		selectTab()
	end

	local controls = {}

	function controls:Section(labelText)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 22)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.upper(labelText)
		lbl.TextColor3 = SakuraFlowerTheme.Accent
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = page
	end

	function controls:InfoRow(titleText, valueText)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 34)
		row.BackgroundColor3 = SakuraFlowerTheme.Item
		row.BorderSizePixel = 0
		row.Parent = page
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(0.38, -12, 1, 0)
		tLbl.Position = UDim2.fromOffset(12, 0)
		tLbl.BackgroundTransparency = 1
		tLbl.Text = titleText
		tLbl.TextColor3 = SakuraFlowerTheme.Muted
		tLbl.Font = Enum.Font.GothamSemibold
		tLbl.TextSize = 12
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.Parent = row

		local vLbl = Instance.new("TextLabel")
		vLbl.Size = UDim2.new(0.62, -16, 1, 0)
		vLbl.Position = UDim2.new(0.38, 0, 0, 0)
		vLbl.BackgroundTransparency = 1
		vLbl.Text = valueText or ""
		vLbl.TextColor3 = SakuraFlowerTheme.Text
		vLbl.Font = Enum.Font.GothamBold
		vLbl.TextSize = 12
		vLbl.TextXAlignment = Enum.TextXAlignment.Right
		vLbl.Parent = row

		return vLbl
	end

	function controls:InputBox(cfg)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.new(1, 0, 0, 56)
		holder.BackgroundColor3 = SakuraFlowerTheme.Item
		holder.Parent = page
		Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -20, 0, 18)
		lbl.Position = UDim2.fromOffset(10, 4)
		lbl.BackgroundTransparency = 1
		lbl.Text = cfg.Name
		lbl.TextColor3 = SakuraFlowerTheme.Muted
		lbl.Font = Enum.Font.GothamSemibold
		lbl.TextSize = 11
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = holder

		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, -20, 0, 26)
		box.Position = UDim2.fromOffset(10, 24)
		box.BackgroundColor3 = SakuraFlowerTheme.Sidebar
		box.Text = tostring(cfg.Default or "")
		box.PlaceholderText = cfg.Placeholder or ""
		box.TextColor3 = SakuraFlowerTheme.Text
		box.PlaceholderColor3 = SakuraFlowerTheme.Muted
		box.Font = Enum.Font.Gotham
		box.TextSize = 12
		box.ClearTextOnFocus = false
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.Parent = holder
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)

		box.FocusLost:Connect(function()
			if cfg.Callback then
				SafeCall(cfg.Callback, box.Text)
			end
		end)

		return {
			Set = function(_, newText)
				box.Text = tostring(newText or "")
			end,
			Get = function()
				return box.Text
			end
		}
	end

	function controls:Toggle(cfg)
		local state = cfg.Default == true
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, 0, 0, 36)
		row.BackgroundColor3 = SakuraFlowerTheme.Item
		row.Text = ""
		row.Parent = page
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -64, 1, 0)
		title.Position = UDim2.fromOffset(12, 0)
		title.BackgroundTransparency = 1
		title.Text = cfg.Name
		title.TextColor3 = SakuraFlowerTheme.Text
		title.Font = Enum.Font.Gotham
		title.TextSize = 13
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = row

		local pill = Instance.new("Frame")
		pill.Size = UDim2.fromOffset(42, 20)
		pill.Position = UDim2.new(1, -52, 0.5, -10)
		pill.BackgroundColor3 = state and SakuraFlowerTheme.Accent or SakuraFlowerTheme.Sidebar
		pill.Parent = row
		Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(16, 16)
		knob.Position = state and UDim2.fromOffset(24, 2) or UDim2.fromOffset(2, 2)
		knob.BackgroundColor3 = SakuraFlowerTheme.Text
		knob.Parent = pill
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		local function refresh()
			pill.BackgroundColor3 = state and SakuraFlowerTheme.Accent or SakuraFlowerTheme.Sidebar
			knob.Position = state and UDim2.fromOffset(24, 2) or UDim2.fromOffset(2, 2)
		end

		row.MouseButton1Click:Connect(function()
			state = not state
			refresh()
			if cfg.Callback then
				SafeCall(cfg.Callback, state)
			end
		end)

		return {
			Set = function(_, newState)
				state = not not newState
				refresh()
			end,
			Get = function()
				return state
			end
		}
	end

	function controls:Slider(cfg)
		local minVal = cfg.Min or 0
		local maxVal = cfg.Max or 100
		local step = cfg.Step or 1
		local val = math.clamp(cfg.Default or minVal, minVal, maxVal)

		local holder = Instance.new("Frame")
		holder.Size = UDim2.new(1, 0, 0, 50)
		holder.BackgroundColor3 = SakuraFlowerTheme.Item
		holder.Parent = page
		Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -24, 0, 20)
		lbl.Position = UDim2.fromOffset(12, 4)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.format("%s: %s", cfg.Name, tostring(val))
		lbl.TextColor3 = SakuraFlowerTheme.Text
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = holder

		local barBg = Instance.new("TextButton")
		barBg.Size = UDim2.new(1, -24, 0, 10)
		barBg.Position = UDim2.fromOffset(12, 29)
		barBg.BackgroundColor3 = SakuraFlowerTheme.Sidebar
		barBg.Text = ""
		barBg.Parent = holder
		Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale((val - minVal) / math.max(maxVal - minVal, 1e-6), 1)
		fill.BackgroundColor3 = SakuraFlowerTheme.Accent
		fill.Parent = barBg
		Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

		local dragging = false

		local function updateFromX(x)
			local ratio = math.clamp((x - barBg.AbsolutePosition.X) / math.max(barBg.AbsoluteSize.X, 1), 0, 1)
			local raw = minVal + ratio * (maxVal - minVal)
			local snapped = math.floor((raw / step) + 0.5) * step
			val = math.clamp(math.floor(snapped * 1000 + 0.5) / 1000, minVal, maxVal)
			fill.Size = UDim2.fromScale((val - minVal) / math.max(maxVal - minVal, 1e-6), 1)
			lbl.Text = string.format("%s: %s", cfg.Name, tostring(val))
			if cfg.Callback then
				SafeCall(cfg.Callback, val)
			end
		end

		barBg.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				updateFromX(input.Position.X)
			end
		end)

		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateFromX(input.Position.X)
			end
		end)

		return {
			Set = function(_, newVal)
				val = math.clamp(tonumber(newVal) or minVal, minVal, maxVal)
				fill.Size = UDim2.fromScale((val - minVal) / math.max(maxVal - minVal, 1e-6), 1)
				lbl.Text = string.format("%s: %s", cfg.Name, tostring(val))
			end
		}
	end

	function controls:Dropdown(cfg)
		local options = cfg.Options or {}
		local idx = 1
		for i, opt in ipairs(options) do
			if opt == cfg.Default then idx = i break end
		end
		local current = options[idx] or ""

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 36)
		btn.BackgroundColor3 = SakuraFlowerTheme.Item
		btn.Text = string.format("  %s: %s", cfg.Name, current)
		btn.TextColor3 = SakuraFlowerTheme.Text
		btn.Font = Enum.Font.Gotham
		btn.TextSize = 13
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = page
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

		btn.MouseButton1Click:Connect(function()
			if #options == 0 then return end
			idx = (idx % #options) + 1
			current = options[idx]
			btn.Text = string.format("  %s: %s", cfg.Name, current)
			if cfg.Callback then
				SafeCall(cfg.Callback, current)
			end
		end)

		return {
			Set = function(_, newVal)
				for i, opt in ipairs(options) do
					if opt == newVal then
						idx = i
						current = opt
						btn.Text = string.format("  %s: %s", cfg.Name, current)
						return
					end
				end
			end
		}
	end

	function controls:MultiDropdown(cfg)
		local options = cfg.Options or {}
		local selected = {}
		if type(cfg.Default) == "table" then
			for k, v in pairs(cfg.Default) do
				if v == true then selected[k] = true
				elseif type(v) == "string" then selected[v] = true end
			end
		end

		local holder = Instance.new("Frame")
		holder.Size = UDim2.new(1, 0, 0, 74)
		holder.BackgroundColor3 = SakuraFlowerTheme.Item
		holder.Parent = page
		Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 7)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -20, 0, 22)
		titleLbl.Position = UDim2.fromOffset(10, 4)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Text = cfg.Name
		titleLbl.TextColor3 = SakuraFlowerTheme.Text
		titleLbl.Font = Enum.Font.GothamSemibold
		titleLbl.TextSize = 12
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.Parent = holder

		local chipBar = Instance.new("Frame")
		chipBar.Size = UDim2.new(1, -20, 0, 36)
		chipBar.Position = UDim2.fromOffset(10, 30)
		chipBar.BackgroundTransparency = 1
		chipBar.Parent = holder

		local chipLayout = Instance.new("UIListLayout")
		chipLayout.FillDirection = Enum.FillDirection.Horizontal
		chipLayout.Padding = UDim.new(0, 6)
		chipLayout.Parent = chipBar

		local chipButtons = {}

		local function getSortedList()
			local out = {}
			for _, opt in ipairs(options) do
				if selected[opt] then table.insert(out, opt) end
			end
			return out
		end

		local function refreshChips()
			for _, opt in ipairs(options) do
				local b = chipButtons[opt]
				if b then
					local active = selected[opt] == true
					b.BackgroundColor3 = active and SakuraFlowerTheme.AccentDark or SakuraFlowerTheme.Sidebar
					b.TextColor3 = active and SakuraFlowerTheme.Text or SakuraFlowerTheme.Muted
				end
			end
		end

		for _, opt in ipairs(options) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(38, 30)
			b.BackgroundColor3 = selected[opt] and SakuraFlowerTheme.AccentDark or SakuraFlowerTheme.Sidebar
			b.Text = opt
			b.TextColor3 = selected[opt] and SakuraFlowerTheme.Text or SakuraFlowerTheme.Muted
			b.Font = Enum.Font.GothamBold
			b.TextSize = 12
			b.Parent = chipBar
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			chipButtons[opt] = b

			b.MouseButton1Click:Connect(function()
				selected[opt] = not selected[opt]
				refreshChips()
				if cfg.Callback then
					SafeCall(cfg.Callback, getSortedList())
				end
			end)
		end

		return {
			Set = function(_, list)
				selected = {}
				if type(list) == "table" then
					for k, v in pairs(list) do
						if v == true then selected[k] = true
						elseif type(v) == "string" then selected[v] = true end
					end
				end
				refreshChips()
			end
		}
	end

	function controls:Button(cfg)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 36)
		btn.BackgroundColor3 = SakuraFlowerTheme.AccentDark
		btn.Text = cfg.Name
		btn.TextColor3 = SakuraFlowerTheme.Text
		btn.Font = Enum.Font.GothamSemibold
		btn.TextSize = 13
		btn.Parent = page
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

		btn.MouseButton1Click:Connect(function()
			if cfg.Callback then
				SafeCall(cfg.Callback)
			end
		end)

		return btn
	end

	function controls:StatsGrid(statDefs)
		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, 0, 0, 148)
		grid.BackgroundTransparency = 1
		grid.Parent = page

		local uiGrid = Instance.new("UIGridLayout")
		uiGrid.CellSize = UDim2.new(0.5, -4, 0, 70)
		uiGrid.CellPadding = UDim2.fromOffset(8, 8)
		uiGrid.SortOrder = Enum.SortOrder.LayoutOrder
		uiGrid.Parent = grid

		local cards = {}
		for i, def in ipairs(statDefs) do
			local card = Instance.new("Frame")
			card.LayoutOrder = i
			card.BackgroundColor3 = SakuraFlowerTheme.Item
			card.BorderSizePixel = 0
			card.Parent = grid
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

			local stroke = Instance.new("UIStroke")
			stroke.Color = SakuraFlowerTheme.Border
			stroke.Thickness = 1
			stroke.Parent = card

			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(1, -16, 0, 18)
			label.Position = UDim2.fromOffset(10, 8)
			label.BackgroundTransparency = 1
			label.Text = string.upper(def.Label)
			label.TextColor3 = SakuraFlowerTheme.Muted
			label.Font = Enum.Font.GothamBold
			label.TextSize = 10
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Parent = card

			local valueLbl = Instance.new("TextLabel")
			valueLbl.Size = UDim2.new(1, -16, 0, 28)
			valueLbl.Position = UDim2.fromOffset(10, 28)
			valueLbl.BackgroundTransparency = 1
			valueLbl.Text = def.Initial or "0"
			valueLbl.TextColor3 = def.Color or SakuraFlowerTheme.Text
			valueLbl.Font = Enum.Font.GothamBold
			valueLbl.TextSize = 16
			valueLbl.TextXAlignment = Enum.TextXAlignment.Left
			valueLbl.Parent = card

			cards[def.Key] = { Value = valueLbl, Card = card }
		end

		return {
			Set = function(_, key, text, color)
				local entry = cards[key]
				if not entry then return end
				entry.Value.Text = tostring(text)
				if color then
					entry.Value.TextColor3 = color
				end
			end
		}
	end

	function controls:StatusCard(initialAction, initialHunt)
		local box = Instance.new("Frame")
		box.Size = UDim2.new(1, 0, 0, 56)
		box.BackgroundColor3 = SakuraFlowerTheme.Header
		box.BorderSizePixel = 0
		box.Parent = page
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke")
		stroke.Color = SakuraFlowerTheme.Border
		stroke.Thickness = 1
		stroke.Parent = box

		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(10, 10)
		dot.Position = UDim2.new(0, 12, 0, 12)
		dot.BackgroundColor3 = SakuraFlowerTheme.Muted
		dot.Parent = box
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

		local actionLbl = Instance.new("TextLabel")
		actionLbl.Size = UDim2.new(1, -34, 0, 20)
		actionLbl.Position = UDim2.fromOffset(28, 6)
		actionLbl.BackgroundTransparency = 1
		actionLbl.Text = initialAction or "Status: Idle"
		actionLbl.TextColor3 = SakuraFlowerTheme.Text
		actionLbl.Font = Enum.Font.GothamBold
		actionLbl.TextSize = 12
		actionLbl.TextXAlignment = Enum.TextXAlignment.Left
		actionLbl.Parent = box

		local huntLbl = Instance.new("TextLabel")
		huntLbl.Size = UDim2.new(1, -34, 0, 18)
		huntLbl.Position = UDim2.fromOffset(28, 28)
		huntLbl.BackgroundTransparency = 1
		huntLbl.Text = initialHunt or "Hunting: None"
		huntLbl.TextColor3 = SakuraFlowerTheme.Accent
		huntLbl.Font = Enum.Font.GothamSemibold
		huntLbl.TextSize = 11
		huntLbl.TextXAlignment = Enum.TextXAlignment.Left
		huntLbl.Parent = box

		return {
			Set = function(_, actionText, huntText, active)
				if actionText then actionLbl.Text = actionText end
				if huntText then huntLbl.Text = huntText end
				dot.BackgroundColor3 = active and SakuraFlowerTheme.Success or SakuraFlowerTheme.Muted
			end
		}
	end

	return controls
end

local function ApplyTeam(team)
	if not team or team == "" or not CommF then return end
	local cur = LocalPlayer.Team
	if cur and cur.Name == team then return end
	pcall(function() CommF:InvokeServer("SetTeam", team) end)
	pcall(function() CommF:InvokeServer("SetTeam2", team) end)
end

local function EquipTool(tool)
	local hum = GetHumanoid(LocalPlayer)
	if not hum or hum.Sit or not tool then return false end
	if tool.Parent ~= LocalPlayer.Character then
		pcall(function() hum:EquipTool(tool) end)
		task.wait(0.05)
	end
	local equipped = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
	return equipped == tool
end

local function FindWeaponTool(weaponTip)
	local function scan(container)
		if not container then return nil end
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") and item.ToolTip == weaponTip then
				return item
			end
		end
		return nil
	end
	return scan(LocalPlayer.Character) or scan(LocalPlayer:FindFirstChild("Backpack"))
end

local function LockWeapon(duration)
	Runtime.WeaponLockUntil = math.max(Runtime.WeaponLockUntil, tick() + duration)
end

local function IsWeaponLocked()
	return tick() < Runtime.WeaponLockUntil
end

local SafeZonePositions = {
	World1 = {
		{ pos = Vector3.new(-3000, 250, 2057), radius = 700 },
		{ pos = Vector3.new(1101, 16, 1446), radius = 400 }
	},
	World2 = {
		{ pos = Vector3.new(-12, 29, 2840), radius = 200 },
		{ pos = Vector3.new(-376, 149, 307), radius = 150 },
		{ pos = Vector3.new(-6437, 306, -4730), radius = 150 }
	},
	World3 = {
		{ pos = Vector3.new(-338, 21, 5539), radius = 200 },
		{ pos = Vector3.new(-12550, 337, -7506), radius = 400 },
		{ pos = Vector3.new(-5046, 315, -2993), radius = 300 },
		{ pos = Vector3.new(-16228, 9, 443), radius = 300 },
		{ pos = Vector3.new(28695, 14959, -81), radius = 10000 },
		{ pos = Vector3.new(9637, -1989, 9618), radius = 10000 }
	}
}

local function GetSafeZones()
	if game.PlaceId == 2753915549 or game.PlaceId == 85211729168715 then
		return SafeZonePositions.World1
	elseif game.PlaceId == 4442272183 or game.PlaceId == 79091703265657 then
		return SafeZonePositions.World2
	elseif game.PlaceId == 7449423635 or game.PlaceId == 100117331123089 then
		return SafeZonePositions.World3
	end
	return nil
end

local function IsInSafeZone(plr)
	if not plr or not plr.Character then return false end
	local char = plr.Character
	if char:FindFirstChild("TempSafeZone") then return true end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	local origin = Workspace:FindFirstChild("_WorldOrigin")
	local liveZones = origin and origin:FindFirstChild("SafeZones")
	if liveZones then
		local pos = hrp.Position
		for _, zone in ipairs(liveZones:GetChildren()) do
			if zone:IsA("BasePart") then
				local mesh = zone:FindFirstChildOfClass("SpecialMesh")
				local radius = mesh and (mesh.Scale.X * 0.5) or (zone.Size.X * 0.5)
				if (zone.Position - pos).Magnitude <= radius then
					return true
				end
			end
		end
	end
	local zones = GetSafeZones()
	if not zones then return false end
	local pos = hrp.Position
	for _, zone in ipairs(zones) do
		if (pos - zone.pos).Magnitude <= zone.radius then
			return true
		end
	end
	return false
end

local function IsPVPDisabled(plr)
	if not plr then return true end
	return plr:GetAttribute("PvpDisabled") == true
end

local function IsPVPEnabled(plr)
	if not plr then return false end
	return plr:GetAttribute("PvpDisabled") ~= true
end

local function IsInSoloPvp(plr)
	if not plr then return false end
	local session = plr:FindFirstChild("PvpSessionComponent", true)
	if not session then return false end
	local state = session:GetAttribute("State")
	if state and state ~= "Playing" then return false end
	local arenaPointer = session:FindFirstChild("pvpArenaPointer")
	local arena = arenaPointer and arenaPointer.Value
	if not arena then return false end
	local teamsInfo = arena:FindFirstChild("pvpTeamsInfo")
	if not teamsInfo then return false end
	local count = 0
	for _, teamFolder in ipairs(teamsInfo:GetChildren()) do
		for _, playerVal in ipairs(teamFolder:GetChildren()) do
			if playerVal:IsA("ObjectValue") and playerVal.Value and playerVal.Value:IsA("Player") then
				count += 1
			end
		end
	end
	return count == 2
end

local function GetLevel(plr)
	if not plr then return nil end
	local obj = (plr:FindFirstChild("Data") and plr.Data:FindFirstChild("Level"))
		or (plr:FindFirstChild("leaderstats") and plr.leaderstats:FindFirstChild("Level"))
	return obj and tonumber(obj.Value) or nil
end

local function EvaluateTarget(plr)
	if not plr or plr == LocalPlayer then return false end
	local char = plr.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return false end
	if hrp.Position.Y < -100 then return false end
	if IsInSafeZone(plr) then return false end
	if IsPVPDisabled(plr) then return false end
	local myTeam = LocalPlayer.Team
	local tgTeam = plr.Team
	if myTeam and tgTeam and myTeam.Name == "Marines" and tgTeam.Name == "Marines" then
		return false
	end
	local myLv = GetLevel(LocalPlayer)
	local tgLv = GetLevel(plr)
	if myLv and tgLv and math.abs(myLv - tgLv) > 700 then return false end
	local myHRP = GetHRP(LocalPlayer)
	if not myHRP or (hrp.Position - myHRP.Position).Magnitude > 30000 then return false end
	if IsInSoloPvp(plr) then return false end
	return true
end

local Aim = {
	Pos = nil,
	Part = nil,
	Position = nil,
	MouseHookInstalled = false,
	GameHookReady = false
}

local function UpdateAimTarget()
	local root = Runtime.CurrentTargetRoot
	if root and root.Parent then
		Aim.Part = root
		Aim.Pos = root.CFrame
		Aim.Position = root.Position
	else
		Aim.Part = nil
		Aim.Pos = nil
		Aim.Position = nil
	end
end

local function InstallMouseModuleHook()
	if Aim.MouseHookInstalled then return true end
	if type(getrawmetatable) ~= "function" or type(setreadonly) ~= "function" then return false end
	local mod = ReplicatedStorage:FindFirstChild("Mouse")
	if not mod then return false end
	local okRequire, mouseMod = pcall(require, mod)
	if not okRequire or type(mouseMod) ~= "table" then return false end
	return pcall(function()
		local store = { Hit = rawget(mouseMod, "Hit"), Target = rawget(mouseMod, "Target") }
		local mt = getrawmetatable(mouseMod) or {}
		setreadonly(mt, false)
		rawset(mouseMod, "Hit", nil)
		rawset(mouseMod, "Target", nil)
		mt.__index = function(self, key)
			if Aim.Position then
				if key == "Hit" then return Aim.Pos or CFrame.new(Aim.Position) end
				if key == "Target" and Aim.Part then return Aim.Part end
			end
			local value = rawget(self, key)
			if value ~= nil then return value end
			return store[key]
		end
		mt.__newindex = function(self, key, value)
			if key == "Hit" or key == "Target" then
				store[key] = value
			else
				rawset(self, key, value)
			end
		end
		setreadonly(mt, true)
		Aim.MouseHookInstalled = true
	end)
end

local function InstallGameMouseHook()
	if Aim.GameHookReady then return true end
	if type(getrawmetatable) ~= "function" or type(newcclosure) ~= "function" or type(setreadonly) ~= "function" then return false end
	local mouse = LocalPlayer:GetMouse()
	if not mouse then return false end
	local gmt = getrawmetatable(game)
	if not gmt then return false end
	return pcall(function()
		setreadonly(gmt, false)
		local oldIndex = gmt.__index
		gmt.__index = newcclosure(function(self, key)
			local targetPos = Aim.Position
			if targetPos and self == mouse and not checkcaller() then
				local cam = GetCamera()
				local camPos = cam and cam.CFrame.Position or nil
				if key == "Hit" then return Aim.Pos or CFrame.new(targetPos) end
				if key == "Target" then return Aim.Part end
				if camPos then
					local dir = targetPos - camPos
					if key == "UnitRay" then return Ray.new(camPos, dir.Unit) end
					if key == "Origin" then return CFrame.new(camPos) end
					if key == "Direction" then return dir.Unit end
				end
			end
			if type(oldIndex) == "function" then return oldIndex(self, key) end
			if type(oldIndex) == "table" then return oldIndex[key] end
			return nil
		end)
		setreadonly(gmt, true)
		Aim.GameHookReady = true
	end)
end

local function InstallAimHooks()
	SafeCall(InstallGameMouseHook)
	if SafeCall(InstallMouseModuleHook) then return end
	task.spawn(function()
		local deadline = tick() + 10
		while tick() < deadline do
			if InstallMouseModuleHook() then return end
			task.wait(0.5)
		end
	end)
end

local function FindNearestCamCandidate()
	local _, myHRP = GetCharParts(LocalPlayer)
	if not myHRP then return nil end

	local bestPlr = nil
	local bestDist = Config.CamFOV

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local _, hrp, hum = GetCharParts(plr)
			if hrp and hum and hum.Health > 0 then
				local d = (hrp.Position - myHRP.Position).Magnitude
				if d < bestDist then
					bestDist = d
					bestPlr = plr
				end
			end
		end
	end

	return bestPlr
end

local function IsCamlockActive()
	return Config.Camlock or (Config.AutoBounty and Runtime.TargetPlayer ~= nil)
end

local function AimAtPlayer(plr)
	local cam = GetCamera()
	if not cam or not plr or not plr.Character then return end

	local aimPart = plr.Character:FindFirstChild(Config.CamPart)
		or plr.Character:FindFirstChild("Head")
		or plr.Character:FindFirstChild("HumanoidRootPart")
	if not aimPart then return end

	local currentPos = cam.CFrame.Position
	local goal = CFrame.new(currentPos, aimPart.Position)
	local alpha = 1 - math.clamp(Config.CamSmooth, 0, 0.95)
	cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end

local function StopCamlock()
	if Runtime.CamConn then
		Runtime.CamConn:Disconnect()
		Runtime.CamConn = nil
	end
end

local function StartCamlock()
	StopCamlock()
	Runtime.CamConn = RunService.RenderStepped:Connect(function()
		UpdateAimTarget()
		if not IsCamlockActive() then return end

		local activeTarget = Runtime.TargetPlayer
		local _, tHRP, tHum = GetCharParts(activeTarget)
		if not activeTarget or not tHRP or not tHum or tHum.Health <= 0 then
			if Config.Camlock then
				activeTarget = FindNearestCamCandidate()
			else
				activeTarget = nil
			end
		end

		if activeTarget then
			AimAtPlayer(activeTarget)
		end
	end)
end

local RJR = {
	SnapDist = 85,
	SnapInterval = 0.01,
	PredictLead = 0.162,
	SampleInterval = 0.08,
	MaxSampleJump = 300,
	TweenSpeed = 200,
	OffsetRadius = 10,
	OffsetRefresh = 0.7,
	TweenRefreshDist = 4
}

local function StopTween()
	if Runtime.ActiveTween then
		Runtime.ActiveTween:Cancel()
		Runtime.ActiveTween = nil
	end
end

local Noclip = {
	Conn = nil,
	DescConn = nil,
	Char = nil,
	Parts = nil,
	Saved = nil
}

local function NoclipStrip(part, saved)
	if part:IsA("BasePart") and part.CanCollide then
		saved[part] = true
		part.CanCollide = false
	end
end

local function NoclipRestore(saved)
	if not saved then return end
	for part in pairs(saved) do
		pcall(function()
			if part.Parent then
				part.CanCollide = true
			end
		end)
	end
end

local function NoclipBind(char)
	NoclipRestore(Noclip.Saved)
	Noclip.Saved = {}
	Noclip.Char = char
	Noclip.Parts = {}
	if Noclip.DescConn then
		Noclip.DescConn:Disconnect()
		Noclip.DescConn = nil
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			Noclip.Parts[#Noclip.Parts + 1] = d
			NoclipStrip(d, Noclip.Saved)
		end
	end
	Noclip.DescConn = char.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			Noclip.Parts[#Noclip.Parts + 1] = d
			NoclipStrip(d, Noclip.Saved)
		end
	end)
end

local function NoclipStart()
	if Noclip.Conn then return end
	Noclip.Saved = {}
	local char = LocalPlayer.Character
	if char then NoclipBind(char) end
	Noclip.Conn = RunService.Stepped:Connect(function()
		local current = LocalPlayer.Character
		if not current then return end
		if current ~= Noclip.Char then
			NoclipBind(current)
			return
		end
		local parts = Noclip.Parts
		if not parts then return end
		for i = #parts, 1, -1 do
			local part = parts[i]
			if not part.Parent then
				table.remove(parts, i)
			elseif part.CanCollide then
				part.CanCollide = false
			end
		end
	end)
end

local function NoclipStop()
	if Noclip.Conn then
		Noclip.Conn:Disconnect()
		Noclip.Conn = nil
	end
	if Noclip.DescConn then
		Noclip.DescConn:Disconnect()
		Noclip.DescConn = nil
	end
	NoclipRestore(Noclip.Saved)
	Noclip.Char = nil
	Noclip.Parts = nil
	Noclip.Saved = nil
end

local function SetCharNoclip(char, enabled)
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = not enabled
		end
	end
end

local Flight = {
	Speed = 250,
	Attachment = nil,
	Velocity = nil,
	Force = nil
}

local function ClearFlightComponents()
	for _, key in ipairs({ "Velocity", "Force", "Attachment" }) do
		local obj = Flight[key]
		if obj then
			pcall(function() obj:Destroy() end)
			Flight[key] = nil
		end
	end
end

local function SetupFlightComponents(hrp)
	if Flight.Velocity and Flight.Velocity.Parent == hrp
		and Flight.Attachment and Flight.Attachment.Parent == hrp then
		return
	end
	ClearFlightComponents()

	local att = Instance.new("Attachment")
	att.Name = "SanjiFlightAttachment"
	att.Parent = hrp
	Flight.Attachment = att

	local lv = Instance.new("LinearVelocity")
	lv.Name = "SanjiFlightVelocity"
	lv.MaxForce = math.huge
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = Vector3.zero
	lv.Attachment0 = att
	lv.Parent = hrp
	Flight.Velocity = lv

	local totalMass = 0
	local char = hrp.Parent
	if char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and not part.Massless then
				totalMass += part:GetMass()
			end
		end
	end

	local vf = Instance.new("VectorForce")
	vf.Name = "SanjiAntiGravity"
	vf.ApplyAtCenterOfMass = true
	vf.Attachment0 = att
	vf.Force = Vector3.new(0, totalMass * Workspace.Gravity, 0)
	vf.Parent = hrp
	Flight.Force = vf
end

local function FlyMoveTo(pos)
	if not pos then return end
	local hrp = GetHRP(LocalPlayer)
	if not hrp then return end
	SetupFlightComponents(hrp)
	local dir = pos - hrp.Position
	if dir.Magnitude > 0.1 and Flight.Velocity then
		Flight.Velocity.VectorVelocity = dir.Unit * Flight.Speed
	elseif Flight.Velocity then
		Flight.Velocity.VectorVelocity = Vector3.zero
	end
end

local function FlyStop()
	if Flight.Velocity then
		Flight.Velocity.VectorVelocity = Vector3.zero
	end
end

local function FleeUpLogic()
	pcall(function()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not hrp or hum.Health <= 0 then return end
		SetCharNoclip(char, true)
		FlyMoveTo(hrp.Position + Vector3.new(0, 100, 0))
	end)
end

local function MoveTo(cf, speed)
	local hrp = GetHRP(LocalPlayer)
	local hum = GetHumanoid(LocalPlayer)
	if not hrp or not hum then return end
	if Runtime.ActiveTween and Runtime.ActiveTween.PlaybackState == Enum.PlaybackState.Playing
		and Runtime.TweenTargetPos and (cf.Position - Runtime.TweenTargetPos).Magnitude <= RJR.TweenRefreshDist then
		return
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
	local distance = (cf.Position - hrp.Position).Magnitude
	speed = math.max(tonumber(speed) or RJR.TweenSpeed, 1)
	StopTween()
	local tween = TweenService:Create(hrp, TweenInfo.new(distance / speed, Enum.EasingStyle.Linear), { CFrame = cf })
	Runtime.ActiveTween = tween
	Runtime.TweenTargetPos = cf.Position
	NoclipStart()
	tween:Play()
end

local function RandomOffset()
	local now = tick()
	if now >= Runtime.NextOffsetRefresh then
		Runtime.OffsetAngle = Random:NextNumber(0, math.pi * 2)
		Runtime.NextOffsetRefresh = now + RJR.OffsetRefresh
	end
	return Vector3.new(math.cos(Runtime.OffsetAngle) * RJR.OffsetRadius, 0, math.sin(Runtime.OffsetAngle) * RJR.OffsetRadius)
end

local function ResetTarget()
	Runtime.TargetPlayer = nil
	Runtime.CurrentTargetRoot = nil
	UpdateAimTarget()
	Runtime.ChaseSample = nil
	Runtime.ChaseLastSnap = 0
	StopTween()
	Runtime.TargetLostTime = tick()
end

local function SetTarget(plr)
	if not plr then return false end
	Runtime.TargetPlayer = plr
	Runtime.CurrentTargetRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") or nil
	Runtime.ChaseSample = nil
	Runtime.ChaseLastSnap = 0
	Runtime.TargetLockStart = tick()
	StopTween()
	UpdateAimTarget()
	return true
end

local function GetNearestTarget()
	local myHRP = GetHRP(LocalPlayer)
	if not myHRP then return nil end
	local best, bestDist = nil, math.huge
	local now = tick()
	for _, plr in ipairs(Players:GetPlayers()) do
		if Runtime.TempSkipUntil[plr] and now >= Runtime.TempSkipUntil[plr] then
			Runtime.TempSkipUntil[plr] = nil
		end
		if not Runtime.TempSkipUntil[plr] and EvaluateTarget(plr) then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			local dist = (hrp.Position - myHRP.Position).Magnitude
			if dist < bestDist then
				best = plr
				bestDist = dist
			end
		end
	end
	return best
end

local function ChaseStep()
	local myHRP = GetHRP(LocalPlayer)
	local myHum = GetHumanoid(LocalPlayer)
	if not myHRP or not myHum or myHum.Health <= 0 then
		StopTween()
		NoclipStop()
		Runtime.CurrentStatus = "Respawning / Waiting"
		return
	end

	local targetRoot = Runtime.TargetPlayer
		and Runtime.TargetPlayer.Character
		and Runtime.TargetPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not targetRoot then
		targetRoot = Runtime.CurrentTargetRoot
	end
	if not targetRoot or not targetRoot.Parent then
		StopTween()
		NoclipStop()
		Runtime.ChaseSample = nil
		return
	end

	Runtime.CurrentTargetRoot = targetRoot
	UpdateAimTarget()

	if Runtime.FleeActive or Runtime.HopBusy then
		StopTween()
		NoclipStop()
		return
	end

	Runtime.CurrentStatus = "Hunting Target"
	local targetPos = targetRoot.Position
	local dist = (myHRP.Position - targetPos).Magnitude
	local vel = Vector3.zero
	local now = tick()
	if Runtime.ChaseSample then
		local dt = now - Runtime.ChaseSample.t
		if dt > 0 and dt < 1 and (targetPos - Runtime.ChaseSample.pos).Magnitude <= RJR.MaxSampleJump then
			vel = (targetPos - Runtime.ChaseSample.pos) / dt
		end
	end
	if not Runtime.ChaseSample or now - Runtime.ChaseSample.t >= RJR.SampleInterval then
		Runtime.ChaseSample = { pos = targetPos, t = now }
	end

	local off = RandomOffset()
	if dist <= RJR.SnapDist then
		StopTween()
		ClearFlightComponents()
		myHRP.AssemblyLinearVelocity = Vector3.zero
		NoclipStart()
		if now - Runtime.ChaseLastSnap >= RJR.SnapInterval then
			Runtime.ChaseLastSnap = now
			pcall(function()
				myHRP.CFrame = targetRoot.CFrame + vel * RJR.PredictLead + off
			end)
		end
		return
	end

	MoveTo(targetRoot.CFrame + off, RJR.TweenSpeed)
end

local function StartChase()
	if Runtime.ChaseActive then return end
	Runtime.ChaseActive = true
	Runtime.ChaseConnection = RunService.Stepped:Connect(function()
		if not Config.AutoBounty or not Runtime.ChaseActive then return end
		SafeCall(ChaseStep)
	end)
end

local function StopChase()
	Runtime.ChaseActive = false
	if Runtime.ChaseConnection then
		Runtime.ChaseConnection:Disconnect()
		Runtime.ChaseConnection = nil
	end
	StopTween()
	NoclipStop()
	Runtime.ChaseSample = nil
	Runtime.ChaseLastSnap = 0
end

local function GetSkillUI()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	return main and main:FindFirstChild("Skills")
end

local function SkillList(weaponTip)
	if weaponTip == "Melee" then return Config.MeleeSkills or {} end
	if weaponTip == "Sword" then return Config.SwordSkills or {} end
	if weaponTip == "Blox Fruit" then return Config.FruitSkills or {} end
	if weaponTip == "Gun" then return Config.GunSkills or {} end
	return {}
end

local function HoldTime(weaponTip, key)
	local holds = Config.Hold[weaponTip]
	if holds and tonumber(holds[key]) then
		return holds[key]
	end
	return 0.1
end

local function SkillFrameReady(frame)
	local title = frame:FindFirstChild("Title")
	local cd = frame:FindFirstChild("Cooldown")
	if not title or not cd then return false end
	local white = title.TextColor3 == Color3.new(1, 1, 1)
	local empty = cd.Size == UDim2.new(0, 0, 1, -1) or cd.Size == UDim2.new(1, 0, 1, -1)
	return white and empty
end

local function FindSkillHolder(ui, tool)
	local holder = ui:FindFirstChild(tool.Name)
	if holder then return holder end
	local char = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	for _, child in ipairs(ui:GetChildren()) do
		local name = child.Name
		local item = (char and char:FindFirstChild(name))
			or (backpack and backpack:FindFirstChild(name))
		if item and item:IsA("Tool") and item.ToolTip == tool.ToolTip then
			return child
		end
	end
	return nil
end

local function CollectReadySkills(weaponTip, tool)
	if not tool then return nil end
	local ui = GetSkillUI()
	if not ui then return nil end
	local holder = FindSkillHolder(ui, tool)
	if not holder then return "prep" end
	local ready = {}
	for _, key in ipairs(SkillList(weaponTip)) do
		local frame = holder:FindFirstChild(key)
		if frame and frame:IsA("Frame") and SkillFrameReady(frame) then
			table.insert(ready, key)
		end
	end
	return ready
end

local function SendSkillKey(key, hold)
	local code = Enum.KeyCode[string.upper(key)]
	if not code then return false end
	VirtualInputManager:SendKeyEvent(true, code, false, game)
	task.wait(math.clamp(tonumber(hold) or 0.1, 0.1, 1))
	VirtualInputManager:SendKeyEvent(false, code, false, game)
	return true
end

local SkillRotation = { Order = { "Melee", "Sword", "Blox Fruit", "Gun" }, Index = 0 }

local function NextSkillTip()
	for _ = 1, #SkillRotation.Order do
		SkillRotation.Index = SkillRotation.Index % #SkillRotation.Order + 1
		local tip = SkillRotation.Order[SkillRotation.Index]
		if #SkillList(tip) > 0 and FindWeaponTool(tip) then
			return tip
		end
	end
	return nil
end

local function AutoSkillStep()
	local root = Runtime.CurrentTargetRoot
	local myRoot = GetHRP(LocalPlayer)
	if not root or not root.Parent or not myRoot then return end
	if (root.Position - myRoot.Position).Magnitude > 120 then return end

	local weaponTip = NextSkillTip()
	if not weaponTip then return end
	local tool = FindWeaponTool(weaponTip)
	if not tool then return end

	LockWeapon(0.4)
	if not EquipTool(tool) then return end

	local ready = CollectReadySkills(weaponTip, tool)
	if type(ready) ~= "table" or #ready == 0 then return end

	for _, key in ipairs(ready) do
		if not Runtime.CurrentTargetRoot or not Runtime.CurrentTargetRoot.Parent then return end
		local hold = HoldTime(weaponTip, key)
		Runtime.SkillCastToken += 1
		local token = Runtime.SkillCastToken
		Runtime.LastSkillCastTime = tick()
		LockWeapon(hold + 0.12)
		Aim.Part = root
		Aim.Pos = root.CFrame
		Aim.Position = root.Position
		InstallAimHooks()
		SendSkillKey(key, hold)
		task.delay(0.35, function()
			if Runtime.SkillCastToken == token and not Config.Camlock and not Config.AutoBounty then
				Aim.Pos = nil
				Aim.Part = nil
				Aim.Position = nil
			end
		end)
	end
end

local function StartSkillLoop()
	if Runtime.SkillLoopThread then return end
	Runtime.SkillLoopThread = task.spawn(function()
		while true do
			if Config.AutoBounty then
				SafeCall(AutoSkillStep)
			end
			task.wait(0.1)
		end
	end)
end

local AttackState = {
	AttackRemote = nil,
	HitRemote = nil,
	Seed = nil,
	FoundRemote = nil,
	FoundRemoteId = nil
}

task.spawn(function()
	local folders = {
		ReplicatedStorage:FindFirstChild("Util"),
		ReplicatedStorage:FindFirstChild("Common"),
		RemotesFolder,
		ReplicatedStorage:FindFirstChild("Assets"),
		ReplicatedStorage:FindFirstChild("FX")
	}
	local function checkChild(child)
		if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
			AttackState.FoundRemoteId = child:GetAttribute("Id")
			AttackState.FoundRemote = child
		end
	end
	for _, folder in ipairs(folders) do
		if folder then
			for _, child in ipairs(folder:GetChildren()) do checkChild(child) end
			folder.ChildAdded:Connect(checkChild)
		end
	end
end)

local M1_RANGE = 500

local function AddAttackTarget(list, seen, model, myPos)
	if not model or seen[model] then return end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	if (root.Position - myPos).Magnitude > M1_RANGE then return end
	seen[model] = true
	list[#list + 1] = { Model = model, Root = root, Head = model:FindFirstChild("Head") or root }
end

local function GetAttackTargets()
	local myRoot = GetHRP(LocalPlayer)
	if not myRoot then return {} end
	local myPos = myRoot.Position
	local myChar = LocalPlayer.Character
	local targets, seen = {}, {}
	if Runtime.CurrentTargetRoot and Runtime.CurrentTargetRoot.Parent then
		AddAttackTarget(targets, seen, Runtime.TargetPlayer and Runtime.TargetPlayer.Character, myPos)
	end
	local enemies = Workspace:FindFirstChild("Enemies")
	if enemies then
		for _, model in ipairs(enemies:GetChildren()) do
			if model ~= myChar then
				AddAttackTarget(targets, seen, model, myPos)
			end
		end
	end
	local chars = Workspace:FindFirstChild("Characters")
	if chars then
		for _, model in ipairs(chars:GetChildren()) do
			if model ~= myChar then
				AddAttackTarget(targets, seen, model, myPos)
			end
		end
	end
	return targets
end

local function PerformFastAttack()
	local char = LocalPlayer.Character
	if not char or not Net then return end
	if not (char:FindFirstChildOfClass("Tool") or char:FindFirstChild("EquippedWeapon")) then return end
	local targets = GetAttackTargets()
	if #targets == 0 then return end
	if not AttackState.AttackRemote then
		AttackState.AttackRemote = Net:FindFirstChild("RE/RegisterAttack")
		AttackState.HitRemote = Net:FindFirstChild("RE/RegisterHit")
		AttackState.Seed = Net:FindFirstChild("seed")
	end
	if not AttackState.AttackRemote or not AttackState.HitRemote then return end
	local mainTarget = targets[1]
	local hitList = {}
	for _, target in ipairs(targets) do
		table.insert(hitList, { target.Model, target.Root })
	end
	pcall(function()
		AttackState.AttackRemote:FireServer(0)
		AttackState.HitRemote:FireServer(mainTarget.Head, hitList)
	end)
	if AttackState.FoundRemote and AttackState.FoundRemoteId then
		pcall(function()
			local seedValue = AttackState.Seed and AttackState.Seed:InvokeServer() or 1
			local encryptedId = bit32.bxor(AttackState.FoundRemoteId + 909090, seedValue * 2)
			local rawName = "RE/RegisterHit"
			local timestamp = math.floor(Workspace:GetServerTimeNow() / 10 % 10) + 1
			local encryptedName = string.gsub(rawName, ".", function(c)
				return string.char(bit32.bxor(string.byte(c), timestamp))
			end)
			AttackState.FoundRemote:FireServer(encryptedName, encryptedId, mainTarget.Head, hitList)
		end)
	end
end

local function GetPlayerFruit()
	local char = LocalPlayer.Character
	if char then
		for _, tool in ipairs(char:GetChildren()) do
			if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then
				return tool
			end
		end
	end
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, tool in ipairs(backpack:GetChildren()) do
			if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then
				return tool
			end
		end
	end
	return nil
end

local function GetMaxCombo(tool)
	if not tool then return 5 end
	local n = tool.Name
	if n == "T-Rex-T-Rex" then return 4 end
	if n == "Blade-Blade" then return 2 end
	if n == "Pain-Pain" then return 4 end
	if n == "Control-Control" then return 4 end
	if n == "Gas-Gas" then return 5 end
	if n == "Dragon-Dragon" then
		local char = LocalPlayer.Character
		return (char and char:FindFirstChild("DragonHybrid")) and 5 or 3
	end
	return 5
end

local Dragon = {
	Ready = false,
	ShootFunc = nil,
	Index = nil
}

local function InitDragon()
	if Dragon.Ready then return end
	if type(debug) ~= "table" or type(debug.getupvalues) ~= "function" then return end
	local ok = pcall(function()
		local controllers = ReplicatedStorage:FindFirstChild("Controllers")
		local combatMod = controllers and controllers:FindFirstChild("CombatController")
		if not combatMod then return end
		local controller = require(combatMod)
		for _, value in ipairs(debug.getupvalues(controller.Attack)) do
			if type(value) == "function" then
				for i, upvalue in ipairs(debug.getupvalues(value)) do
					if upvalue == 727595 then
						Dragon.ShootFunc = value
						Dragon.Index = { u25 = i - 3, u21 = i - 2, u24 = i - 1, u20 = i, u22 = i + 1, u23 = i + 2, u26 = i + 3 }
						break
					end
				end
				if Dragon.ShootFunc then break end
			end
		end
	end)
	if ok and Dragon.ShootFunc then
		Dragon.Ready = true
	end
end

local function FireDragonShot(pos, hit)
	if not Dragon.ShootFunc or not Dragon.Index or not Net then return end
	local idx = Dragon.Index
	local u20 = debug.getupvalue(Dragon.ShootFunc, idx.u20)
	local u21 = debug.getupvalue(Dragon.ShootFunc, idx.u21)
	local u22 = debug.getupvalue(Dragon.ShootFunc, idx.u22)
	local u23 = debug.getupvalue(Dragon.ShootFunc, idx.u23)
	local u24 = debug.getupvalue(Dragon.ShootFunc, idx.u24)
	local u25 = debug.getupvalue(Dragon.ShootFunc, idx.u25)
	local u26 = debug.getupvalue(Dragon.ShootFunc, idx.u26)
	local u79 = u25 * u21
	local u80 = (u24 * u21 + u25 * u20) % u22
	u80 = (u80 * u22 + u79) % u23
	u24 = math.floor(u80 / u22)
	u25 = u80 - u24 * u22
	u26 += 1
	debug.setupvalue(Dragon.ShootFunc, idx.u24, u24)
	debug.setupvalue(Dragon.ShootFunc, idx.u25, u25)
	debug.setupvalue(Dragon.ShootFunc, idx.u26, u26)
	local validator = RemotesFolder and RemotesFolder:FindFirstChild("Validator2")
	local shootRemote = Net:FindFirstChild("RE/ShootGunEvent")
	if validator then
		pcall(function() validator:FireServer(math.floor(u80 / u23 * 16777215), u26) end)
	end
	if shootRemote then
		pcall(function() shootRemote:FireServer(pos, { hit }) end)
	end
end

local function SoruTo(targetPosition)
	if not CommE then return false end
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return false end
	local startCFrame = hrp.CFrame
	local finalCFrame = (startCFrame - startCFrame.Position) + targetPosition + Vector3.new(0, hrp.Size.Y * 1.5, 0)
	pcall(function()
		CommE:FireServer("Soru", startCFrame, finalCFrame, Workspace:GetServerTimeNow(), math.random(1, 999999999))
	end)
	return true
end

local function SoruToTarget()
	if tick() - Runtime.SoruLastTime < 10 then return end
	local targetRoot = Runtime.CurrentTargetRoot
	local myRoot = GetHRP(LocalPlayer)
	if not targetRoot or not targetRoot.Parent or not myRoot then return end
	if (targetRoot.Position - myRoot.Position).Magnitude > 900 then return end
	local targetPos = (targetRoot.CFrame * CFrame.new(0, 0, 3)).Position
	if SoruTo(targetPos) then
		Runtime.SoruLastTime = tick()
	end
end

local HopMinPlayers, HopMaxPlayers = 1, 12
local HopMinBounty = 3000001

local function ApplyPlayerRange(label)
	local a, b = tostring(label):match("(%d+)%-(%d+)")
	HopMinPlayers = tonumber(a) or 1
	HopMaxPlayers = tonumber(b) or 12
end

local function ApplyBountyRange(label)
	local numText = tostring(label):match("([%d%.]+%s*[Mm]?)")
	if numText then
		local num, unit = numText:match("([%d%.]+)%s*([Mm]?)")
		local value = tonumber(num) or 0
		if unit and string.lower(unit) == "m" then
			value = value * 1000000
		end
		HopMinBounty = value + 1
	else
		HopMinBounty = 0
	end
end

ApplyPlayerRange(Config.HopPlayerRange)
ApplyBountyRange(Config.HopBountyRange)

local SaveStats

local function TryBrowserHop()
	local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
	if browser and browser:IsA("RemoteFunction") then
		local candidates = {}
		for page = 1, 15 do
			local ok, list = pcall(function()
				return browser:InvokeServer(page)
			end)
			if ok and type(list) == "table" then
				for jobId, info in pairs(list) do
					if tostring(jobId) ~= tostring(game.JobId) and type(info) == "table" then
						local regionText = string.lower(tostring(info.Region or ""))
						local playersCount = tonumber(info.Count or info.Playing or 0) or 0
						local bountyVal = tonumber(info.Bounty or 0) or 0
						local regionMatch = (Config.HopRegion == "Random") or string.find(regionText, string.lower(Config.HopRegion), 1, true) ~= nil
						if regionMatch and playersCount >= HopMinPlayers and playersCount <= HopMaxPlayers and bountyVal >= HopMinBounty then
							table.insert(candidates, tostring(jobId))
						end
					end
				end
			end
		end

		if #candidates == 0 then
			for page = 1, 10 do
				local ok, list = pcall(function()
					return browser:InvokeServer(page)
				end)
				if ok and type(list) == "table" then
					for jobId, info in pairs(list) do
						if tostring(jobId) ~= tostring(game.JobId) and type(info) == "table" then
							local regionText = string.lower(tostring(info.Region or ""))
							local regionMatch = (Config.HopRegion == "Random") or string.find(regionText, string.lower(Config.HopRegion), 1, true) ~= nil
							if regionMatch then
								table.insert(candidates, tostring(jobId))
							end
						end
					end
				end
			end
		end

		if #candidates > 0 then
			local picked = candidates[math.random(1, #candidates)]
			pcall(function()
				browser:InvokeServer("teleport", picked)
			end)
			task.wait(1.5)
			if tostring(game.JobId) ~= picked then
				pcall(function()
					TeleportService:TeleportToPlaceInstance(game.PlaceId, picked, LocalPlayer)
				end)
			end
			return true
		end
	end
	return false
end

local function TryPublicApiHop()
	local cursor = ""
	local candidates = {}

	for _ = 1, 3 do
		local url = string.format(
			"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s",
			game.PlaceId,
			cursor ~= "" and ("&cursor=" .. HttpService:UrlEncode(cursor)) or ""
		)
		local data = HttpGetJson(url)
		if not data or type(data.data) ~= "table" then
			break
		end

		for _, srv in ipairs(data.data) do
			local srvId = tostring(srv.id or "")
			local playing = tonumber(srv.playing or 0) or 0
			local maxPlayers = tonumber(srv.maxPlayers or 1) or 1
			if srvId ~= "" and srvId ~= tostring(game.JobId) and playing > 0 and playing < maxPlayers then
				table.insert(candidates, srvId)
			end
		end

		if type(data.nextPageCursor) == "string" and data.nextPageCursor ~= "" then
			cursor = data.nextPageCursor
		else
			break
		end
	end

	if #candidates > 0 then
		local chosen = candidates[math.random(1, #candidates)]
		local ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, chosen, LocalPlayer)
		end)
		if ok then
			return true
		end
	end

	pcall(function()
		TeleportService:Teleport(game.PlaceId, LocalPlayer)
	end)
	return true
end

local function AttemptServerHop()
	if Runtime.HopBusy then return end
	Runtime.HopBusy = true
	Runtime.CurrentStatus = "Server Hopping"
	SafeCall(SaveStats)

	if not TryBrowserHop() then
		TryPublicApiHop()
	end

	task.wait(4)
	Runtime.HopBusy = false
end

local function ClearPlayerESP(plr)
	local entry = Runtime.ESPMap[plr]
	if entry then
		if entry.Billboard then SafeCall(function() entry.Billboard:Destroy() end) end
		if entry.Highlight then SafeCall(function() entry.Highlight:Destroy() end) end
		Runtime.ESPMap[plr] = nil
	end
	if plr and plr.Character then
		local h = plr.Character:FindFirstChild("Sanji_ESP_Highlight")
		if h then SafeCall(function() h:Destroy() end) end
		local head = plr.Character:FindFirstChild("Head")
		local b = head and head:FindFirstChild("Sanji_ESP_Billboard")
		if b then SafeCall(function() b:Destroy() end) end
	end
end

local function RefreshESP()
	if not Config.ESP then
		for plr in pairs(Runtime.ESPMap) do
			ClearPlayerESP(plr)
		end
		return
	end

	local _, myHRP = GetCharParts(LocalPlayer)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char, hrp, hum = GetCharParts(plr)
			local head = char and char:FindFirstChild("Head")
			if head and hrp and hum and hum.Health > 0 then
				local entry = Runtime.ESPMap[plr]
				if not entry or entry.Billboard.Adornee ~= head or entry.Highlight.Adornee ~= char then
					ClearPlayerESP(plr)

					local hl = Instance.new("Highlight")
					hl.Name = "Sanji_ESP_Highlight"
					hl.FillColor = SakuraFlowerTheme.Accent
					hl.OutlineColor = SakuraFlowerTheme.Text
					hl.FillTransparency = 0.65
					hl.OutlineTransparency = 0.15
					hl.Adornee = char
					hl.Parent = char

					local bb = Instance.new("BillboardGui")
					bb.Name = "Sanji_ESP_Billboard"
					bb.Size = UDim2.fromOffset(210, 74)
					bb.StudsOffset = Vector3.new(0, 3.8, 0)
					bb.AlwaysOnTop = true
					bb.Adornee = head
					bb.Parent = head

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 1
					lbl.TextColor3 = SakuraFlowerTheme.Text
					lbl.TextStrokeTransparency = 0.2
					lbl.RichText = true
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = Config.ESP_FontSize
					lbl.Parent = bb

					entry = { Highlight = hl, Billboard = bb, Label = lbl }
					Runtime.ESPMap[plr] = entry
				end

				local parts = {}
				if Config.ESP_ShowName then
					table.insert(parts, plr.DisplayName)
				end
				if Config.ESP_ShowLevel then
					table.insert(parts, "Lv." .. tostring(GetLevel(plr) or "???"))
				end
				if Config.ESP_ShowHealth then
					table.insert(parts, string.format("HP %d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth)))
				end
				if Config.ESP_ShowDistance and myHRP then
					table.insert(parts, math.floor((hrp.Position - myHRP.Position).Magnitude) .. "m")
				end
				if Config.ESP_ShowPVP then
					table.insert(parts, IsPVPEnabled(plr) and "[PVP ON]" or "[PVP OFF]")
				end

				entry.Label.TextSize = Config.ESP_FontSize
				entry.Label.Text = table.concat(parts, " | ")
			else
				ClearPlayerESP(plr)
			end
		end
	end
end

local ConfigPath = "SanjiHub_" .. tostring(LocalPlayer.UserId) .. ".json"
local StatsPath = "SanjiHub_Stats_" .. tostring(LocalPlayer.UserId) .. ".json"

local function SaveSettings()
	if type(writefile) ~= "function" then return end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(Config) end)
	if ok then
		pcall(writefile, ConfigPath, encoded)
	end
end

SaveStats = function()
	if type(writefile) ~= "function" then return end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode({
			ScriptTotalBountyEarned = Runtime.ScriptTotalBountyEarned
		})
	end)
	if ok then
		pcall(writefile, StatsPath, encoded)
	end
end

local function LoadStats()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
	if not isfile(StatsPath) then return end
	local ok, raw = pcall(readfile, StatsPath)
	if not ok or type(raw) ~= "string" then return end
	local ok2, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok2 and type(decoded) == "table" and tonumber(decoded.ScriptTotalBountyEarned) then
		Runtime.ScriptTotalBountyEarned = tonumber(decoded.ScriptTotalBountyEarned)
	end
end

local function LoadSettings()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
	if not isfile(ConfigPath) then return end
	local ok, raw = pcall(readfile, ConfigPath)
	if not ok or type(raw) ~= "string" then return end
	local ok2, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if not ok2 or type(decoded) ~= "table" then return end
	for k, v in pairs(decoded) do
		if Config[k] ~= nil then
			if type(v) == "table" and type(Config[k]) == "table" then
				for subK, subV in pairs(v) do
					Config[k][subK] = subV
				end
			else
				Config[k] = v
			end
		end
	end
	ApplyPlayerRange(Config.HopPlayerRange)
	ApplyBountyRange(Config.HopBountyRange)
	Config.UIScale = math.clamp(tonumber(Config.UIScale) or 1.0, 0.65, 1.35)
end

LoadSettings()
LoadStats()
BindBountyWatcher()

local ui = SakuraGUI.new({
	Title = HUB_NAME,
	Developer = DEVELOPER_NAME,
	ToggleImage = RESOLVED_TOGGLE_IMAGE,
	InitialScale = Config.UIScale
})

local tabHome = ui:AddTab("Home")
local tabBounty = ui:AddTab("Bounty")
local tabSkills = ui:AddTab("Skills")
local tabAttacks = ui:AddTab("Attacks")
local tabESP = ui:AddTab("ESP")
local tabServer = ui:AddTab("Server")
local tabSettings = ui:AddTab("Settings")

local SetAutoBountyUI = nil

local function SetAutoBounty(enabled)
	Config.AutoBounty = not not enabled
	if SetAutoBountyUI then
		SetAutoBountyUI(Config.AutoBounty)
	end

	if Config.AutoBounty then
		Runtime.TargetLockStart = tick()
		Runtime.CurrentStatus = "Scanning Target"
		StartChase()
		StartSkillLoop()
		StartCamlock()
		InstallAimHooks()
	else
		StopChase()
		ResetTarget()
		Runtime.CurrentStatus = "Idle"
		if not Config.Camlock then
			StopCamlock()
		end
	end
end

tabHome:Section("Auto Bounty & Live Status")
local homeStatus = tabHome:StatusCard("Status: Idle", "Hunting: None")
local autoBountyHomeCtrl = tabHome:Toggle({
	Name = "Auto Bounty (Chase + Skills + Camlock)",
	Default = Config.AutoBounty,
	Callback = function(v)
		SetAutoBounty(v)
	end
})

tabHome:Section("UI Size & Mobile Scale")
tabHome:Slider({
	Name = "UI Size Scale",
	Min = 0.65,
	Max = 1.35,
	Step = 0.05,
	Default = Config.UIScale,
	Callback = function(v)
		Config.UIScale = v
		ui:SetScale(v)
	end
})

tabHome:Section("Live Bounty Analytics")
local homeStats = tabHome:StatsGrid({
	{ Key = "session", Label = "Session Earned", Initial = "+0", Color = SakuraFlowerTheme.Success },
	{ Key = "scriptTotal", Label = "Script Total Earned", Initial = FormatNumber(Runtime.ScriptTotalBountyEarned), Color = SakuraFlowerTheme.Accent },
	{ Key = "totalBounty", Label = "Total Bounty", Initial = FormatNumber(Runtime.CurrentBounty), Color = SakuraFlowerTheme.Text },
	{ Key = "bountyPerHour", Label = "Avg Bounty / Hr", Initial = "0 / hr", Color = SakuraFlowerTheme.Accent }
})

tabBounty:Section("Bounty & Camlock")
local autoBountyTabCtrl = tabBounty:Toggle({
	Name = "Auto Bounty",
	Default = Config.AutoBounty,
	Callback = function(v)
		SetAutoBounty(v)
	end
})
SetAutoBountyUI = function(state)
	autoBountyHomeCtrl:Set(state)
	autoBountyTabCtrl:Set(state)
end

tabBounty:Toggle({
	Name = "Camlock",
	Default = Config.Camlock,
	Callback = function(v)
		Config.Camlock = v
		if IsCamlockActive() then
			StartCamlock()
			InstallAimHooks()
		else
			StopCamlock()
		end
	end
})

tabBounty:Slider({
	Name = "Camlock FOV",
	Min = 50,
	Max = 900,
	Step = 25,
	Default = Config.CamFOV,
	Callback = function(v) Config.CamFOV = v end
})

tabBounty:Slider({
	Name = "Camlock Smoothness",
	Min = 0,
	Max = 0.85,
	Step = 0.05,
	Default = Config.CamSmooth,
	Callback = function(v) Config.CamSmooth = v end
})

tabBounty:Dropdown({
	Name = "Camlock Part",
	Options = { "Head", "HumanoidRootPart" },
	Default = Config.CamPart,
	Callback = function(v) Config.CamPart = v end
})

tabBounty:Slider({
	Name = "Lock Time (s)",
	Min = 30,
	Max = 180,
	Step = 5,
	Default = Config.LockTime,
	Callback = function(v) Config.LockTime = v end
})

tabBounty:Dropdown({
	Name = "Hold Weapon",
	Options = { "Melee", "Sword", "Blox Fruit", "Gun" },
	Default = Config.HoldWeapon,
	Callback = function(v) Config.HoldWeapon = v end
})

tabBounty:Dropdown({
	Name = "Select Team",
	Options = { "Pirates", "Marines" },
	Default = Config.SelectTeam,
	Callback = function(v)
		Config.SelectTeam = v
		ApplyTeam(v)
	end
})

local WeaponSkillKeys = {
	Melee = { "Z", "X", "C" },
	Sword = { "Z", "X" },
	["Blox Fruit"] = { "Z", "X", "C", "V", "F" },
	Gun = { "Z", "X" }
}

local function AddSkillSection(sectionTitle, weaponTip, configKey, defaultList)
	tabSkills:Section(sectionTitle)
	tabSkills:MultiDropdown({
		Name = sectionTitle .. " Skills",
		Options = WeaponSkillKeys[weaponTip],
		Default = Config[configKey] or defaultList,
		Callback = function(selectedList)
			Config[configKey] = selectedList
		end
	})
	for _, key in ipairs(WeaponSkillKeys[weaponTip]) do
		local holds = Config.Hold[weaponTip]
		local defHold = (holds and holds[key]) or 0.1
		tabSkills:Slider({
			Name = sectionTitle .. " " .. key .. " Hold (s)",
			Min = 0.1,
			Max = 1.0,
			Step = 0.1,
			Default = defHold,
			Callback = function(v)
				Config.Hold[weaponTip][key] = v
			end
		})
	end
end

AddSkillSection("Melee", "Melee", "MeleeSkills", { "Z", "X", "C" })
AddSkillSection("Sword", "Sword", "SwordSkills", { "Z", "X" })
AddSkillSection("Fruit", "Blox Fruit", "FruitSkills", { "X" })
AddSkillSection("Gun", "Gun", "GunSkills", { "Z", "X" })

tabAttacks:Section("Attacks")
tabAttacks:Toggle({
	Name = "Fast Attack",
	Default = Config.FastAttack,
	Callback = function(v) Config.FastAttack = v end
})
tabAttacks:Toggle({
	Name = "Fruit M1",
	Default = Config.FruitM1,
	Callback = function(v) Config.FruitM1 = v end
})
tabAttacks:Toggle({
	Name = "Dragonstorm",
	Default = Config.Dragonstorm,
	Callback = function(v) Config.Dragonstorm = v end
})
tabAttacks:Toggle({
	Name = "Void Fruit M1",
	Default = Config.VoidFruitM1,
	Callback = function(v) Config.VoidFruitM1 = v end
})

tabAttacks:Section("Combat Assist")
tabAttacks:Toggle({
	Name = "Auto Enable PvP",
	Default = Config.AutoEnablePVP,
	Callback = function(v) Config.AutoEnablePVP = v end
})
tabAttacks:Toggle({
	Name = "Auto Buso (Haki)",
	Default = Config.AutoHaki,
	Callback = function(v) Config.AutoHaki = v end
})
tabAttacks:Toggle({
	Name = "Auto Ken (Observation)",
	Default = Config.AutoKen,
	Callback = function(v) Config.AutoKen = v end
})
tabAttacks:Toggle({
	Name = "Auto V3",
	Default = Config.AutoV3,
	Callback = function(v) Config.AutoV3 = v end
})
tabAttacks:Toggle({
	Name = "Auto Soru",
	Default = Config.AutoSoru,
	Callback = function(v) Config.AutoSoru = v end
})
tabAttacks:Toggle({
	Name = "Auto Flee",
	Default = Config.AutoFlee,
	Callback = function(v) Config.AutoFlee = v end
})
tabAttacks:Slider({
	Name = "Flee HP Threshold (%)",
	Min = 1,
	Max = 100,
	Step = 1,
	Default = Config.AutoFleeHP,
	Callback = function(v) Config.AutoFleeHP = v end
})

tabESP:Section("Player ESP")
tabESP:Toggle({
	Name = "Enable ESP",
	Default = Config.ESP,
	Callback = function(v)
		Config.ESP = v
		RefreshESP()
	end
})
tabESP:Toggle({
	Name = "Show Name",
	Default = Config.ESP_ShowName,
	Callback = function(v) Config.ESP_ShowName = v end
})
tabESP:Toggle({
	Name = "Show Level",
	Default = Config.ESP_ShowLevel,
	Callback = function(v) Config.ESP_ShowLevel = v end
})
tabESP:Toggle({
	Name = "Show Health",
	Default = Config.ESP_ShowHealth,
	Callback = function(v) Config.ESP_ShowHealth = v end
})
tabESP:Toggle({
	Name = "Show Distance",
	Default = Config.ESP_ShowDistance,
	Callback = function(v) Config.ESP_ShowDistance = v end
})
tabESP:Toggle({
	Name = "Show PvP State",
	Default = Config.ESP_ShowPVP,
	Callback = function(v) Config.ESP_ShowPVP = v end
})
tabESP:Slider({
	Name = "Font Size",
	Min = 8,
	Max = 28,
	Step = 1,
	Default = Config.ESP_FontSize,
	Callback = function(v) Config.ESP_FontSize = v end
})

tabServer:Section("Server Hop")
tabServer:InfoRow("Current Job ID", tostring(game.JobId))
tabServer:Dropdown({
	Name = "Server Region",
	Options = { "Random", "Singapore", "Hong Kong", "Oregon", "Florida", "Texas", "California", "Germany", "Brazil" },
	Default = Config.HopRegion,
	Callback = function(v) Config.HopRegion = v end
})
tabServer:Dropdown({
	Name = "Hop Player Range",
	Options = { "1-12", "3-12", "5-12", "7-12", "9-12" },
	Default = Config.HopPlayerRange,
	Callback = function(v)
		Config.HopPlayerRange = v
		ApplyPlayerRange(v)
	end
})
tabServer:Dropdown({
	Name = "Hop Bounty Range",
	Options = { "> 3M", "> 5M", "> 10M", "> 15M", "> 25M", "> 35M", "> 50M" },
	Default = Config.HopBountyRange,
	Callback = function(v)
		Config.HopBountyRange = v
		ApplyBountyRange(v)
	end
})
tabServer:Slider({
	Name = "Max Stay Per Server (s)",
	Min = 60,
	Max = 1800,
	Step = 30,
	Default = Config.MaxStaySeconds,
	Callback = function(v) Config.MaxStaySeconds = v end
})
tabServer:Button({
	Name = "Manual Server Hop",
	Callback = function()
		task.spawn(AttemptServerHop)
	end
})

tabSettings:Section("Discord Webhook")
local webhookStatusRow = tabSettings:InfoRow("Webhook Status", IsValidWebhookUrl(Config.WebhookURL) and "Ready" or "No URL Set")
tabSettings:InputBox({
	Name = "Discord Webhook URL",
	Default = Config.WebhookURL,
	Placeholder = "https://discord.com/api/webhooks/...",
	Callback = function(text)
		Config.WebhookURL = tostring(text or ""):match("^%s*(.-)%s*$")
		webhookStatusRow.Text = IsValidWebhookUrl(Config.WebhookURL) and "Ready" or "Invalid URL"
		SaveSettings()
	end
})
tabSettings:Toggle({
	Name = "Enable Webhook Alerts",
	Default = Config.WebhookEnabled,
	Callback = function(v)
		Config.WebhookEnabled = v
		SaveSettings()
	end
})
tabSettings:Button({
	Name = "Send Test Embed Now",
	Callback = function()
		webhookStatusRow.Text = "Sending..."
		task.spawn(function()
			local ok, info = SendDiscordWebhook(
				"Webhook Test & Session Snapshot",
				"Manual webhook test triggered from **Sanji Hub**.",
				true
			)
			webhookStatusRow.Text = ok and ("Sent (" .. tostring(info) .. ")") or ("Failed: " .. tostring(info))
		end)
	end
})

tabSettings:Section("Config & Persistence")
tabSettings:Toggle({
	Name = "Auto Save Config",
	Default = Config.AutoSaveConfig,
	Callback = function(v) Config.AutoSaveConfig = v end
})
tabSettings:Toggle({
	Name = "Auto Load Config",
	Default = Config.AutoLoadConfig,
	Callback = function(v) Config.AutoLoadConfig = v end
})
tabSettings:Button({
	Name = "Save Settings & Stats",
	Callback = function()
		SaveSettings()
		SaveStats()
		webhookStatusRow.Text = "Saved"
	end
})

local function RefreshHomeTelemetry()
	local currentBounty, stat = ReadCurrentBounty()
	if stat and not Runtime.BountyConn then
		BindBountyWatcher()
	end

	if Runtime.LastObservedBounty == nil and stat then
		Runtime.LastObservedBounty = currentBounty
	elseif Runtime.LastObservedBounty ~= nil and currentBounty > Runtime.LastObservedBounty then
		local diff = currentBounty - Runtime.LastObservedBounty
		Runtime.SessionBountyEarned += diff
		Runtime.ScriptTotalBountyEarned += diff
		Runtime.LastObservedBounty = currentBounty
	end
	Runtime.CurrentBounty = currentBounty

	local elapsedSec = math.max(1, os.clock() - Runtime.SessionStartClock)
	local perHour = math.floor((Runtime.SessionBountyEarned / elapsedSec) * 3600 + 0.5)

	homeStats:Set("session", "+" .. FormatNumber(Runtime.SessionBountyEarned), SakuraFlowerTheme.Success)
	homeStats:Set("scriptTotal", FormatNumber(Runtime.ScriptTotalBountyEarned), SakuraFlowerTheme.Accent)
	homeStats:Set("totalBounty", FormatNumber(Runtime.CurrentBounty), SakuraFlowerTheme.Text)
	homeStats:Set("bountyPerHour", FormatNumber(perHour) .. " / hr", SakuraFlowerTheme.Accent)

	local activeHuntTarget = Runtime.TargetPlayer
	if not activeHuntTarget and Config.Camlock then
		activeHuntTarget = FindNearestCamCandidate()
	end

	local huntText = "Hunting: None"
	if activeHuntTarget then
		local _, tHRP, tHum = GetCharParts(activeHuntTarget)
		local _, myHRP = GetCharParts(LocalPlayer)
		local hp = tHum and math.floor(tHum.Health) or 0
		local dist = (myHRP and tHRP) and math.floor((tHRP.Position - myHRP.Position).Magnitude) or 0
		huntText = string.format("Hunting: %s (@%s) | HP %d | %dm", activeHuntTarget.DisplayName, activeHuntTarget.Name, hp, dist)
	end

	local statusText = string.format("Status: %s | Auto Bounty: %s", Runtime.CurrentStatus, Config.AutoBounty and "ON" or "OFF")
	homeStatus:Set(statusText, huntText, Config.AutoBounty or Config.Camlock)
end

-- Anti-AFK & anti-sit
pcall(function()
	for _, conn in pairs(getconnections(LocalPlayer.Idled)) do
		conn:Disable()
	end
end)
LocalPlayer.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		local hum = GetHumanoid(LocalPlayer)
		if hum and hum.Sit then
			pcall(function()
				hum.Sit = false
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end
	end
end)

-- FastAttack loop
task.spawn(function()
	while true do
		if not Config.FastAttack then
			task.wait(0.2)
			continue
		end
		local t0 = tick()
		SafeCall(PerformFastAttack)
		task.wait(math.max(0.05 - (tick() - t0), 0.001))
	end
end)

-- Fruit M1 & Void Fruit M1 loops
task.spawn(function()
	while true do
		task.wait(0.1)
		if Config.FruitM1 then
			local fruit = GetPlayerFruit()
			local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
			local myRoot = GetHRP(LocalPlayer)
			local myChar = LocalPlayer.Character
			if remote and myRoot then
				local function hitModel(model)
					if not model or model == myChar then return end
					local root = model:FindFirstChild("HumanoidRootPart")
					local hum = model:FindFirstChildOfClass("Humanoid")
					if not root or not hum or hum.Health <= 0 then return end
					if (root.Position - myRoot.Position).Magnitude > M1_RANGE then return end
					local dir = (root.Position - myRoot.Position).Unit
					pcall(function() remote:FireServer(Vector3.new(dir.X, dir.Y, dir.Z), 1, true) end)
				end
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= LocalPlayer then hitModel(plr.Character) end
				end
				local enemies = Workspace:FindFirstChild("Enemies")
				if enemies then
					for _, npc in ipairs(enemies:GetChildren()) do hitModel(npc) end
				end
			end
		end

		if Config.VoidFruitM1 then
			local fruit = GetPlayerFruit()
			local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
			if remote then
				local maxCombo = GetMaxCombo(fruit)
				pcall(function() remote:FireServer(Vector3.new(9e30, 9e30, 9e30), maxCombo, true) end)
			end
		end
	end
end)

-- Dragonstorm loop
task.spawn(function()
	while not Dragon.Ready do
		InitDragon()
		task.wait(1)
	end
	while true do
		task.wait()
		if Config.Dragonstorm and not IsWeaponLocked() then
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			local targetRoot = Runtime.CurrentTargetRoot
			local myRoot = GetHRP(LocalPlayer)
			if tool and tool.Name == "Dragonstorm" and targetRoot and targetRoot.Parent and myRoot then
				if (targetRoot.Position - myRoot.Position).Magnitude <= 450 then
					FireDragonShot(targetRoot.Position, targetRoot)
				end
			end
		end
	end
end)

-- Combat assists (PvP, Buso, Ken, V3, Soru, Flee, HoldWeapon)
task.spawn(function()
	while true do
		task.wait(1)
		if Config.AutoEnablePVP and CommF then
			pcall(function() CommF:InvokeServer("EnablePvp") end)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(2)
		if Config.AutoHaki and CommF then
			local char = LocalPlayer.Character
			if char and not char:FindFirstChild("HasBuso") then
				pcall(function() CommF:InvokeServer("Buso") end)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.6)
		if Config.AutoKen then
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local kenActive = LocalPlayer:GetAttribute("KenActive")
			local blur = Lighting:FindFirstChild("Blur")
			local isOn = (kenActive ~= nil and kenActive == true) or (blur and blur.Enabled == true)
			if char and hum and hum.Health > 0 and not isOn and not char:FindFirstChild("KenDisabled") then
				pcall(function()
					VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
					task.wait(0.08)
					VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
				end)
			end
		end

		if Config.AutoV3 and CommE then
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local transformed = char and char:FindFirstChild("RaceTransformed")
			if char and hum and hum.Health > 0 and not (transformed and transformed.Value) then
				local myHRP = GetHRP(LocalPlayer)
				local targetHRP = GetHRP(Runtime.TargetPlayer)
				if myHRP and targetHRP and (targetHRP.Position - myHRP.Position).Magnitude <= 150 then
					pcall(function() CommE:FireServer("ActivateAbility") end)
				end
			end
		end

		if Config.AutoSoru and Config.AutoBounty then
			SafeCall(SoruToTarget)
		end
	end
end)

task.spawn(function()
	local fleeStartY = nil
	while true do
		task.wait(0.1)
		if Config.AutoFlee and Config.AutoBounty then
			local hum = GetHumanoid(LocalPlayer)
			local hrp = GetHRP(LocalPlayer)
			if hum and hrp and hum.Health > 0 then
				local hpPct = (hum.Health / math.max(hum.MaxHealth, 1)) * 100
				if hpPct <= Config.AutoFleeHP then
					if not Runtime.FleeActive then
						Runtime.FleeActive = true
						fleeStartY = hrp.Position.Y
						StopTween()
					end
					Runtime.CurrentStatus = "Retreating (Low HP)"
					if (hrp.Position.Y - (fleeStartY or hrp.Position.Y)) < 1500 then
						SafeCall(FleeUpLogic)
					else
						FlyStop()
					end
				elseif Runtime.FleeActive then
					Runtime.FleeActive = false
					fleeStartY = nil
					FlyStop()
					ClearFlightComponents()
					SetCharNoclip(LocalPlayer.Character, false)
				end
			end
		elseif Runtime.FleeActive then
			Runtime.FleeActive = false
			fleeStartY = nil
			FlyStop()
			ClearFlightComponents()
			SetCharNoclip(LocalPlayer.Character, false)
		end
	end
end)

-- Main AutoBounty target & server stay loop
task.spawn(function()
	local sessionEnteredAt = tick()
	local lastSave = os.clock()

	while true do
		task.wait(Jitter(0.2, 0.04))
		SafeCall(RefreshHomeTelemetry)

		if Config.ESP then
			SafeCall(RefreshESP)
		end

		if Config.AutoBounty then
			if not Runtime.ChaseActive then StartChase() end
			if not Runtime.SkillLoopThread then StartSkillLoop() end

			if Runtime.TargetPlayer then
				local valid = EvaluateTarget(Runtime.TargetPlayer)
				local inGame = Runtime.TargetPlayer:IsDescendantOf(Players)
				if not valid or not inGame then
					ResetTarget()
				elseif Runtime.TargetLockStart > 0 and (tick() - Runtime.TargetLockStart) >= Config.LockTime then
					Runtime.TempSkipUntil[Runtime.TargetPlayer] = tick() + 30
					ResetTarget()
				else
					Runtime.CurrentTargetRoot = GetHRP(Runtime.TargetPlayer)
				end
			end

			if not Runtime.TargetPlayer and tick() >= Runtime.NextTargetSwitch then
				Runtime.NextTargetSwitch = tick() + 0.5
				Runtime.LastScanTime = tick()
				Runtime.CurrentStatus = "Scanning Next Target"
				local nextPlr = GetNearestTarget()
				if nextPlr then
					SetTarget(nextPlr)
					Runtime.CurrentStatus = "Hunting Target"
				end
			end

			if not Runtime.TargetPlayer and not Runtime.HopBusy and (tick() - sessionEnteredAt) >= Config.MaxStaySeconds then
				Runtime.CurrentStatus = "Max Stay Reached - Hopping"
				task.spawn(AttemptServerHop)
			elseif not Runtime.TargetPlayer and not Runtime.HopBusy and Runtime.LastScanTime >= Runtime.TargetLostTime then
				Runtime.CurrentStatus = "No Target - Server Hopping"
				task.spawn(AttemptServerHop)
			end

			if not IsWeaponLocked() and (tick() - Runtime.LastSkillCastTime) > 1.5 then
				local char = LocalPlayer.Character
				local equipped = char and char:FindFirstChildOfClass("Tool")
				if char and (not equipped or equipped.ToolTip ~= Config.HoldWeapon) then
					local preferred = FindWeaponTool(Config.HoldWeapon)
					if preferred then SafeCall(EquipTool, preferred) end
				end
			end
		else
			if not Runtime.HopBusy then
				Runtime.CurrentStatus = "Idle"
			end
		end

		if os.clock() - lastSave >= 15 then
			lastSave = os.clock()
			SafeCall(SaveStats)
			if Config.AutoSaveConfig then
				SafeCall(SaveSettings)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	ClearPlayerESP(plr)
	if Runtime.TargetPlayer == plr then
		ResetTarget()
	end
end)

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.3)
	StopTween()
	NoclipStop()
	ClearFlightComponents()
	BindBountyWatcher()
	ApplyTeam(Config.SelectTeam)
	if IsCamlockActive() then StartCamlock() end
	if Config.AutoBounty then StartChase() end
end)

ApplyTeam(Config.SelectTeam)
if IsCamlockActive() then StartCamlock() end
if Config.AutoBounty then StartChase(); StartSkillLoop(); InstallAimHooks() end
RefreshHomeTelemetry()
