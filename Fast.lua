-- Blox Fruits Fast-Mode Loader (single execution, no UI)
-- Turns ON:  Fast Mode, Reduce Motion, Damage Counter
-- Turns OFF: Ally VFX, Camera Shake, Background Music

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local WEBHOOK_URL = "https://discord.com/api/webhooks/1581283842562719917/z-LnVx0coqpjw2kGDQuuycT5goBlkEjxcZD_PBP-bRTuso8OTDwt6XOGNuJQEV8kV3YH"
local SCRIPT_NAME = "Blox Fruits Fast Mode"
local SCRIPT_VERSION = "1.1.2"

local TEXT_DOING = "Doing Stuff ✌️..."
local TEXT_DONE = "Done Sanji D Goat ✅️"
local DELAY_SECONDS = 10

-- ============================================================
-- Announce (non-intrusive toast, safe even before game loads)
-- ============================================================

local function GetAnnounceParent()
    local parent
    pcall(function()
        if type(gethui) == "function" then parent = gethui() end
    end)
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or Players.LocalPlayer:FindFirstChild("PlayerGui")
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
-- Executor info
-- ============================================================

local function GetExecutorName()
    local ok, name = pcall(function() return identifyexecutor and identifyexecutor() end)
    if ok and type(name) == "string" and name ~= "" then return name end
    return "Unknown"
end

local function GetSupportedFeatures()
    local supported = {}
    if type(getgenv) == "function" then supported[#supported + 1] = "getgenv" end
    if type(gethui) == "function" then supported[#supported + 1] = "gethui" end
    if type(writefile) == "function" then supported[#supported + 1] = "writefile" end
    if type(readfile) == "function" then supported[#supported + 1] = "readfile" end
    if type(setclipboard) == "function" then supported[#supported + 1] = "setclipboard" end
    if type(queue_on_teleport) == "function" then supported[#supported + 1] = "queue_on_teleport" end
    if type(request) == "function" or (type(syn) == "table" and type(syn.request) == "function") then
        supported[#supported + 1] = "request"
    end
    if type(identifyexecutor) == "function" then supported[#supported + 1] = "identifyexecutor" end
    if type(getconnections) == "function" then supported[#supported + 1] = "getconnections" end
    if type(hookmetamethod) == "function" then supported[#supported + 1] = "hookmetamethod" end
    return supported
end

-- ============================================================
-- Webhook (fires every execution; error path includes traceback)
-- ============================================================

local function SendWebhook(status, detail, diagnostics)
    local features = GetSupportedFeatures()
    local featureText = #features > 0
        and (table.concat(features, ", ") .. "  (" .. #features .. " supported)")
        or "none"

    local color = status == "success" and 0x00FF88 or 0xFF4D4D
    local statusText = status == "success" and "Executed" or "Failed"
    local playerName = LocalPlayer and tostring(LocalPlayer.Name) or "?"
    local userId = LocalPlayer and tostring(LocalPlayer.UserId) or "?"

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

    local ok, body = pcall(function() return HttpService:JSONEncode(payload) end)
    if not ok then return end

    local requestFn = type(request) == "function" and request
        or (type(syn) == "table" and syn.request)
        or http_request

    if type(requestFn) == "function" then
        pcall(function()
            requestFn({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = body,
            })
        end)
    end
end

-- ============================================================
-- Settings toggle logic
-- ============================================================

local function GetSettingsButton()
    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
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
    for _, childName in ipairs(target.childNames) do
        local child = settings:FindFirstChild(childName)
        if child then return child end
    end
    local lowerNames = {}
    for _, cn in ipairs(target.childNames) do
        lowerNames[string.lower(cn)] = true
    end
    for _, child in ipairs(settings:GetChildren()) do
        if lowerNames[string.lower(child.Name)] then return child end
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
        local attr = button:GetAttribute("Enabled")
        if attr ~= nil then return attr == true end
        local attr2 = button:GetAttribute("State")
        if attr2 ~= nil then return attr2 == true or attr2 == 1 end
        local indicator = button:FindFirstChildWhichIsA("Frame", true)
        if indicator then
            local c = indicator.BackgroundColor3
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
        if cd then
            cd:Fire()
            return true
        end
        return false
    end)
    return ok
end

local function ApplyAll()
    local settings = GetSettingsButton()
    if not settings then
        return 0, { "SettingsButton" }, "PlayerGui.Main.Settings not found"
    end

    local applied, failed = 0, {}
    local details = {}
    for _, target in ipairs(TARGETS) do
        local btn = FindToggleButton(settings, target)
        if not btn then
            table.insert(failed, target.name)
            table.insert(details, target.name .. ": button not found")
        else
            local state = GetToggleState(btn)
            if state == target.want then
                applied += 1
            else
                local clicked = ClickButton(btn)
                if clicked then
                    task.wait(0.15)
                    local newState = GetToggleState(btn)
                    if newState == target.want then
                        applied += 1
                    else
                        table.insert(failed, target.name)
                        table.insert(details, target.name .. ": clicked but state=" .. tostring(newState))
                    end
                else
                    table.insert(failed, target.name)
                    table.insert(details, target.name .. ": click failed")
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
        if #failed == 0 then
            return true, applied
        end
        if i == attempts then
            return false, lastFailed, lastDetail
        end
        task.wait(0.5)
    end
    return false, lastFailed, lastDetail
end

-- ============================================================
-- Main: countdown, then apply
-- ============================================================

-- Fire the entry webhook immediately so we always know the script ran.
SendWebhook("failed", "Script entered — countdown starting (pre-flight ping)")

Announce("⏳ Script will start in " .. DELAY_SECONDS .. "s...")

for remaining = DELAY_SECONDS, 1, -1 do
    Announce("⏳ Script will start in " .. remaining .. "s...")
    task.wait(1)
end

Announce(TEXT_DOING)

local ok, err = pcall(function()
    local deadline = tick() + 30
    while tick() < deadline do
        if GetSettingsButton() then break end
        task.wait(0.25)
    end

    local success, appliedOrFailed, diag = RetryApply(12)
    if not success then
        error(
            "Failed to apply: " .. table.concat(appliedOrFailed, ", ")
            .. " | " .. tostring(diag)
        )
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
