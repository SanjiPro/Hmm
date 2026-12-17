-- Blox Fruits Fast-Mode Loader (single execution, no UI)
-- Webhook fires at the very top BEFORE any blocking call.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local WEBHOOK_URL = "https://discord.com/api/webhooks/1581283842562719917/z-LnVx0coqpjw2kGDQuuycT5goBlkEjxcZD_PBP-bRTuso8OTDwt6XOGNuJQEV8kV3YH"
local SCRIPT_NAME = "Blox Fruits Fast Mode"
local SCRIPT_VERSION = "1.1.3"

local TEXT_DOING = "Doing Stuff ✌️..."
local TEXT_DONE = "Done Sanji D Goat ✅️"
local DELAY_SECONDS = 10

-- ============================================================
-- HTTP send with every known executor path + PostAsync fallback
-- ============================================================

local function HttpPost(url, body)
    local headers = { ["Content-Type"] = "application/json" }

    -- 1. Standard request()
    if type(request) == "function" then
        local ok, res = pcall(function()
            return request({ Url = url, Method = "POST", Headers = headers, Body = body })
        end)
        if ok and res then return true, res end
    end

    -- 2. syn.request
    if type(syn) == "table" and type(syn.request) == "function" then
        local ok, res = pcall(function()
            return syn.request({ Url = url, Method = "POST", Headers = headers, Body = body })
        end)
        if ok and res then return true, res end
    end

    -- 3. http_request
    if type(http_request) == "function" then
        local ok, res = pcall(function()
            return http_request({ Url = url, Method = "POST", Headers = headers, Body = body })
        end)
        if ok and res then return true, res end
    end

    -- 4. HttpService:PostAsync (works in Studio, may fail in game)
    local ok, res = pcall(function()
        return HttpService:PostAsync(url, body, Enum.HttpContentType.ApplicationJson)
    end)
    if ok then return true, res end

    -- 5. HttpService:RequestAsync (older path)
    local ok2, res2 = pcall(function()
        return HttpService:RequestAsync({
            Url = url,
            Method = "POST",
            Headers = headers,
            Body = body,
        })
    end)
    if ok2 then return true, res2 end

    return false, "no working HTTP method"
end

local function GetExecutorName()
    local ok, name = pcall(function()
        return identifyexecutor and identifyexecutor() or "Unknown"
    end)
    if ok and type(name) == "string" and name ~= "" then return name end
    return "Unknown"
end

local function GetSupportedFeatures()
    local s = {}
    if type(getgenv) == "function" then s[#s + 1] = "getgenv" end
    if type(gethui) == "function" then s[#s + 1] = "gethui" end
    if type(writefile) == "function" then s[#s + 1] = "writefile" end
    if type(readfile) == "function" then s[#s + 1] = "readfile" end
    if type(setclipboard) == "function" then s[#s + 1] = "setclipboard" end
    if type(queue_on_teleport) == "function" then s[#s + 1] = "queue_on_teleport" end
    if type(request) == "function" or (type(syn) == "table" and type(syn.request) == "function") then
        s[#s + 1] = "request"
    end
    if type(identifyexecutor) == "function" then s[#s + 1] = "identifyexecutor" end
    if type(getconnections) == "function" then s[#s + 1] = "getconnections" end
    if type(hookmetamethod) == "function" then s[#s + 1] = "hookmetamethod" end
    return s
end

local function SendWebhook(status, detail, diagnostics)
    local features = GetSupportedFeatures()
    local featureText = #features > 0
        and (table.concat(features, ", ") .. "  (" .. #features .. " supported)")
        or "none"

    local color = status == "success" and 0x00FF88 or 0xFF4D4D
    local statusText = status == "success" and "Executed" or "Failed"
    local lp = Players.LocalPlayer
    local playerName = lp and tostring(lp.Name) or "?"
    local userId = lp and tostring(lp.UserId) or "?"

    local desc
    if status == "success" then
        desc = "Fast Mode applied successfully."
    else
        desc = "**Reason:** " .. tostring(detail)
        if diagnostics and diagnostics ~= "" then
            desc = desc .. "\n\n**Diagnostics:**\n```" .. tostring(diagnostics) .. "```"
        end
    end

    local payload = {
        embeds = {
            {
                title = (status == "success" and "⚡ " or "⚠️ ") .. SCRIPT_NAME .. " v" .. SCRIPT_VERSION,
                description = desc,
                color = color,
                fields = {
                    { name = "Status", value = "**" .. statusText .. "**", inline = true },
                    { name = "Player", value = playerName, inline = true },
                    { name = "User ID", value = userId, inline = true },
                    { name = "Executor", value = GetExecutorName(), inline = true },
                    { name = "Place ID", value = tostring(game.PlaceId), inline = true },
                    { name = "Features Supported", value = featureText, inline = false },
                },
                footer = { text = SCRIPT_NAME .. " • " .. os.date("%Y-%m-%d %H:%M:%S") },
                timestamp = DateTime.now():ToIsoDate(),
            },
        },
    }

    local okEnc, body = pcall(function() return HttpService:JSONEncode(payload) end)
    if not okEnc then return false, "encode failed" end

    return HttpPost(WEBHOOK_URL, body)
end

-- ============================================================
-- FIRE WEBHOOK IMMEDIATELY — before any wait/blocking logic
-- ============================================================

local pingOk, pingErr = SendWebhook("failed", "Script entered — pre-flight ping")
if not pingOk then
    warn("FastMode: webhook pre-flight failed:", pingErr)
end

-- ============================================================
-- Announce toast
-- ============================================================

local function GetAnnounceParent()
    local parent
    pcall(function()
        if type(gethui) == "function" then parent = gethui() end
    end)
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or (Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui"))
    end
    return parent
end

local function EnsureAnnounceGui()
    local parent = GetAnnounceParent()
    if not parent then return nil end
    local gui = parent:FindFirstChild("FastModeAnnounce")
    if gui then return gui end

    gui = Instance.new("ScreenGui")
    gui.Name = "FastModeAnnounce"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.IgnoreGuiInset = true
    gui.Parent = parent

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 20)
    label.Size = UDim2.new(0, 280, 0, 36)
    label.BackgroundTransparency = 0.15
    label.BackgroundColor3 = Color3.fromRGB(16, 16, 18)
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamBlack
    label.TextSize = 16
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.5
    label.Text = ""
    label.Parent = gui

    local corner = Instance.new("UICorner", label)
    corner.CornerRadius = UDim.new(0, 8)

    local stroke = Instance.new("UIStroke", label)
    stroke.Thickness = 1.25
    stroke.Color = Color3.fromRGB(255, 90, 90)

    local gradient = Instance.new("UIGradient", stroke)
    gradient.Color = ColorSequence.new(
        Color3.fromRGB(255, 120, 90),
        Color3.fromRGB(255, 60, 140)
    )

    return gui
end

local function Announce(text, duration)
    local gui = EnsureAnnounceGui()
    if not gui then return end
    local label = gui:FindFirstChild("Label")
    if not label then return end
    label.Text = text
    if duration then
        task.delay(duration, function()
            if gui and gui.Parent then gui:Destroy() end
        end)
    end
end

-- ============================================================
-- Wait for game load with timeout (never blocks forever)
-- ============================================================

local loadDeadline = tick() + 30
while tick() < loadDeadline do
    if game:IsLoaded() and Players.LocalPlayer then break end
    task.wait(0.25)
end

-- ============================================================
-- Settings toggle logic
-- ============================================================

local function GetSettingsButton()
    local lp = Players.LocalPlayer
    if not lp then return nil end
    local pg = lp:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local main = pg:FindFirstChild("Main")
    if not main then return nil end
    return main:FindFirstChild("Settings")
end

local TARGETS = {
    { name = "FastMode",        want = true,  childNames = { "FastModeButton", "FastMode", "FastmodeButton" } },
    { name = "ReduceMotion",    want = true,  childNames = { "ReduceMotionButton", "ReduceMotion", "MotionButton" } },
    { name = "DamageCounter",   want = true,  childNames = { "DmgCounterButton", "DamageCounterButton", "DamageCounter" } },
    { name = "AllyVFX",         want = false, childNames = { "AllyVFXButton", "AllyVfxButton", "AllyEffectsButton" } },
    { name = "CameraShake",     want = false, childNames = { "CameraShakeButton", "CamShakeButton", "ShakeButton" } },
    { name = "BackgroundMusic", want = false, childNames = { "MusicButton", "BackgroundMusicButton", "BgmButton" } },
}

local function FindToggleButton(settings, target)
    for _, cn in ipairs(target.childNames) do
        local c = settings:FindFirstChild(cn)
        if c then return c end
    end
    local lowers = {}
    for _, cn in ipairs(target.childNames) do lowers[string.lower(cn)] = true end
    for _, c in ipairs(settings:GetChildren()) do
        if lowers[string.lower(c.Name)] then return c end
    end
    return nil
end

local function GetToggleState(button)
    if not button then return nil end
    local ok, state = pcall(function()
        local on = button:FindFirstChild("On")
        local off = button:FindFirstChild("Off")
        if on and on.Visible then return true end
        if off and off.Visible then return false end
        local a1 = button:GetAttribute("Enabled")
        if a1 ~= nil then return a1 == true end
        local a2 = button:GetAttribute("State")
        if a2 ~= nil then return a2 == true or a2 == 1 end
        local ind = button:FindFirstChildWhichIsA("Frame", true)
        if ind then
            local c = ind.BackgroundColor3
            if c.G > c.R and c.G > c.B then return true end
            if c.R > c.G and c.R > c.B then return false end
        end
        return nil
    end)
    return ok and state or nil
end

local function ClickButton(button)
    if not button then return false end
    local ok = pcall(function()
        if button:IsA("GuiButton") then
            button:Activated:Fire()
            return true
        end
        local cd = button:FindFirstChildOfClass("ClickDetector")
        if cd then cd:Fire(); return true end
        return false
    end)
    return ok
end

local function ApplyAll()
    local settings = GetSettingsButton()
    if not settings then
        return 0, { "SettingsButton" }, "PlayerGui.Main.Settings not found"
    end
    local applied, failed, details = 0, {}, {}
    for _, t in ipairs(TARGETS) do
        local btn = FindToggleButton(settings, t)
        if not btn then
            table.insert(failed, t.name)
            table.insert(details, t.name .. ": button not found")
        else
            local st = GetToggleState(btn)
            if st == t.want then
                applied += 1
            else
                local clicked = ClickButton(btn)
                if clicked then
                    task.wait(0.15)
                    local ns = GetToggleState(btn)
                    if ns == t.want then
                        applied += 1
                    else
                        table.insert(failed, t.name)
                        table.insert(details, t.name .. ": clicked but state=" .. tostring(ns))
                    end
                else
                    table.insert(failed, t.name)
                    table.insert(details, t.name .. ": click failed")
                end
            end
        end
    end
    return applied, failed, table.concat(details, "; ")
end

local function RetryApply(maxAttempts)
    local attempts = tonumber(maxAttempts) or 10
    local lastFailed, lastDetail = {}, ""
    for i = 1, attempts do
        local applied, failed, detail = ApplyAll()
        lastFailed, lastDetail = failed, detail or ""
        if #failed == 0 then return true, applied end
        if i == attempts then return false, lastFailed, lastDetail end
        task.wait(0.5)
    end
    return false, lastFailed, lastDetail
end

-- ============================================================
-- Countdown
-- ============================================================

for remaining = DELAY_SECONDS, 1, -1 do
    Announce("⏳ Script will start in " .. remaining .. "s...")
    task.wait(1)
end

Announce(TEXT_DOING)

-- ============================================================
-- Apply
-- ============================================================

local ok, err = pcall(function()
    local deadline = tick() + 30
    while tick() < deadline do
        if GetSettingsButton() then break end
        task.wait(0.25)
    end

    local success, appliedOrFailed, diag = RetryApply(12)
    if not success then
        error("Failed to apply: " .. table.concat(appliedOrFailed, ", ") .. " | " .. tostring(diag))
    end

    task.wait(0.25)
    Announce(TEXT_DONE, 3)
end)

if ok then
    SendWebhook("success")
else
    Announce("Failed", 4)
    SendWebhook("failed", tostring(err), debug.traceback())
end
