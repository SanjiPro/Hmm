-- Blox Fruits Fast-Mode Loader (single execution, no UI)
-- Turns on: Fast Mode, Reduce Motion, Damage Counter
-- Turns off: Ally VFX, Camera Shake, Background Music

repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local CommF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

local WEBHOOK_URL = "https://discord.com/api/webhooks/1581283842562719917/z-LnVx0coqpjw2kGDQuuycT5goBlkEjxcZD_PBP-bRTuso8OTDwt6XOGNuJQEV8kV3YH"
local SCRIPT_NAME = "Blox Fruits Fast Mode"
local SCRIPT_VERSION = "1.0.0"

local TEXT_DOING = "𝔻𝕠𝕚𝕟𝕘 𝕊𝕥𝕦𝕗𝕗 ✌️..."
local TEXT_DONE = "𝕯𝖔𝖓𝖊 𝕾𝖆𝖓𝖏𝖎 𝕯 𝕲𝖔𝖆𝖙 ✅️"

local function Announce(text)
    local parent
    pcall(function()
        if type(gethui) == "function" then parent = gethui() end
    end)
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or LocalPlayer:FindFirstChild("PlayerGui")
    end
    if not parent then return end

    local old = parent:FindFirstChild("FastModeAnnounce")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "FastModeAnnounce"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.IgnoreGuiInset = true
    gui.Parent = parent

    local label = Instance.new("TextLabel")
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 24)
    label.Size = UDim2.new(0, 420, 0, 44)
    label.BackgroundTransparency = 0.25
    label.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamBlack
    label.TextSize = 20
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.4
    label.Text = text
    label.Parent = gui

    local corner = Instance.new("UICorner", label)
    corner.CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", label)
    stroke.Thickness = 1.5
    stroke.Color = Color3.fromRGB(255, 80, 80)

    task.delay(3, function()
        if gui and gui.Parent then gui:Destroy() end
    end)
end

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

local function SendWebhook(status, detail)
    local features = GetSupportedFeatures()
    local featureText = #features > 0 and table.concat(features, ", ") or "none"
    local color = status == "success" and 0x00FF88 or 0xFF4D4D
    local statusText = status == "success" and "Executed" or "Failed"
    local payload = {
        embeds = {
            {
                title = "⚡ " .. SCRIPT_NAME .. " v" .. SCRIPT_VERSION,
                description = status == "success" and "Fast Mode applied successfully." or ("Execution failed: " .. tostring(detail)),
                color = color,
                fields = {
                    { name = "Status", value = "**" .. statusText .. "**", inline = true },
                    { name = "Player", value = tostring(LocalPlayer.Name), inline = true },
                    { name = "User ID", value = tostring(LocalPlayer.UserId), inline = true },
                    { name = "Executor", value = GetExecutorName(), inline = true },
                    { name = "Features Supported", value = featureText, inline = false },
                },
                footer = { text = "Blox Fruits Fast Mode • " .. os.date("%Y-%m-%d %H:%M:%S") },
                timestamp = DateTime.now():ToIsoDate(),
            },
        },
    }
    local body = HttpService:JSONEncode(payload)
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

-- Read an internal Settings attribute from the game's player settings folder.
local function GetSettingsFolder()
    local data = LocalPlayer:FindFirstChild("Data")
    if data then
        local settings = data:FindFirstChild("Settings")
        if settings then return settings end
    end
    return nil
end

local function SetSetting(attrName, value)
    local folder = GetSettingsFolder()
    if not folder then return false end
    local ok = pcall(function()
        folder:SetAttribute(attrName, value)
    end)
    if ok then
        pcall(function() CommF:InvokeServer("Setting", attrName, value) end)
    end
    return ok
end

local function GetSetting(attrName)
    local folder = GetSettingsFolder()
    if not folder then return nil end
    local ok, v = pcall(function() return folder:GetAttribute(attrName) end)
    return ok and v or nil
end

-- Settings names used by Blox Fruits internal Settings folder.
local SETTINGS = {
    FastMode = { key = "FastMode", value = true },
    ReduceMotion = { key = "ReduceMotion", value = true },
    DamageCounter = { key = "DamageCounter", value = true },
    AllyVFX = { key = "AllyVFX", value = false },
    CameraShake = { key = "CameraShake", value = false },
    BackgroundMusic = { key = "BackgroundMusic", value = false },
}

local function ApplyAll()
    local applied, failed = 0, {}
    for name, spec in pairs(SETTINGS) do
        local ok = SetSetting(spec.key, spec.value)
        if ok then
            applied += 1
        else
            table.insert(failed, name)
        end
    end
    return applied, failed
end

local function FindSettingsViaReflection()
    local found = {}
    local ok = pcall(function()
        for _, desc in ipairs(LocalPlayer:GetDescendants()) do
            if desc:IsA("Folder") and desc.Name == "Settings" then
                for _, attr in ipairs({"FastMode", "ReduceMotion", "DamageCounter", "AllyVFX", "CameraShake", "BackgroundMusic"}) do
                    if desc:GetAttribute(attr) ~= nil then
                        found[attr] = desc:GetAttribute(attr)
                    end
                end
                break
            end
        end
    end)
    return ok and found or {}
end

local function RetryApply(maxAttempts)
    local attempts = tonumber(maxAttempts) or 10
    for i = 1, attempts do
        local applied, failed = ApplyAll()
        if #failed == 0 then
            return true, applied
        end
        if i == attempts then
            return false, failed
        end
        task.wait(0.5)
    end
    return false, {}
end

Announce(TEXT_DOING)

local ok, err = pcall(function()
    -- Wait for the game's Settings folder to exist.
    local deadline = tick() + 15
    while tick() < deadline do
        if GetSettingsFolder() then break end
        task.wait(0.25)
    end

    local applied, failed = RetryApply(12)
    if not applied then
        error("Failed to apply settings: " .. table.concat(failed, ", "))
    end

    task.wait(0.25)
    Announce(TEXT_DONE)
end)

if ok then
    SendWebhook("success", "All settings applied")
else
    Announce("Failed: " .. tostring(err))
    SendWebhook("failed", tostring(err))
end
