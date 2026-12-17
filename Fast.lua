-- Blox Fruits Fast-Mode Loader (single execution, no UI)
-- Turns on: Fast Mode, Reduce Motion, Damage Counter
-- Turns off: Ally VFX, Camera Shake, Background Music

repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local WEBHOOK_URL = "https://discord.com/api/webhooks/1581283842562719917/z-LnVx0coqpjw2kGDQuuycT5goBlkEjxcZD_PBP-bRTuso8OTDwt6XOGNuJQEV8kV3YH"
local SCRIPT_NAME = "Blox Fruits Fast Mode"
local SCRIPT_VERSION = "1.0.3"

-- Roblox built-in fonts do not contain the mathematical-alphanumeric block,
-- so the fancy unicode strings render as tofu boxes. Plain ASCII + emoji only.
local TEXT_DOING = "Doing Stuff ✌️..."
local TEXT_DONE = "Done Sanji D Goat ✅️"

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

local function SendWebhook(status, detail, diagnostics)
    local features = GetSupportedFeatures()
    local featureText = #features > 0
        and (table.concat(features, ", ") .. "  (" .. #features .. " supported)")
        or "none"
    local color = status == "success" and 0x00FF88 or 0xFF4D4D
    local statusText = status == "success" and "Executed" or "Failed"
    local desc = status == "success"
        and "Fast Mode applied successfully."
        or ("Execution failed: " .. tostring(detail))
    if diagnostics and diagnostics ~= "" then
        desc = desc .. "\n\n**Diagnostics:**\n```" .. tostring(diagnostics) .. "```"
    end
    local payload = {
        embeds = {
            {
                title = (status == "success" and "⚡ " or "⚠️ ") .. SCRIPT_NAME .. " v" .. SCRIPT_VERSION,
                description = desc,
                color = color,
                fields = {
                    { name = "Status", value = "**" .. statusText .. "**", inline = true },
                    { name = "Player", value = tostring(LocalPlayer.Name), inline = true },
                    { name = "User ID", value = tostring(LocalPlayer.UserId), inline = true },
                    { name = "Executor", value = GetExecutorName(), inline = true },
                    { name = "Place ID", value = tostring(game.PlaceId), inline = true },
                    { name = "Features Supported", value = featureText, inline = false },
                },
                footer = { text = "Blox Fruits Fast Mode • " .. os.date("%Y-%m-%d %H:%M:%S") },
                timestamp = DateTime.now():ToIsoDate(),
            },
        },
    }
    local okEnc, body = pcall(function() return HttpService:JSONEncode(payload) end)
    if not okEnc then return end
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

-- Locate the game's Settings UI container (PlayerGui.Main.Settings or similar).
local function GetSettingsUI()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end

    local main = pg:FindFirstChild("Main")
    if main then
        local settings = main:FindFirstChild("Settings")
        if settings then return settings end
    end

    -- Fallback: scan PlayerGui descendants for a container named Settings
    local found = nil
    pcall(function()
        for _, desc in ipairs(pg:GetDescendants()) do
            if desc:IsA("Frame") or desc:IsA("ScrollingFrame") then
                if desc.Name == "Settings" or desc.Name == "SettingsFrame" then
                    found = desc
                    break
                end
            end
        end
    end)
    return found
end

-- Find a toggle/button inside the settings UI by matching its label text.
local function FindSettingButton(container, labelText)
    if not container then return nil end
    local lower = string.lower(labelText)
    local found = nil
    pcall(function()
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("TextButton") or desc:IsA("ImageButton") then
                local txt = ""
                if desc:IsA("TextButton") then
                    txt = desc.Text or ""
                end
                local childLabel = desc:FindFirstChildWhichIsA("TextLabel", true)
                if childLabel then txt = txt .. " " .. (childLabel.Text or "") end
                if string.find(string.lower(txt), lower, 1, true) then
                    found = desc
                    break
                end
            elseif desc:IsA("TextLabel") then
                if string.find(string.lower(desc.Text or ""), lower, 1, true) then
                    local parent = desc.Parent
                    while parent and parent ~= container do
                        if parent:IsA("TextButton") or parent:IsA("ImageButton") then
                            found = parent
                            return
                        end
                        parent = parent.Parent
                    end
                    if desc.Parent and (desc.Parent:IsA("Frame") or desc.Parent:IsA("TextButton")) then
                        found = desc.Parent
                        return
                    end
                end
            end
        end
    end)
    return found
end

-- Read a toggle's current state from a button (Text or child indicator).
local function GetToggleState(button)
    if not button then return nil end
    local txt = ""
    if button:IsA("TextButton") then txt = button.Text or "" end
    local childLabel = button:FindFirstChildWhichIsA("TextLabel", true)
    if childLabel then txt = txt .. " " .. (childLabel.Text or "") end
    local lower = string.lower(txt)
    if string.find(lower, "on", 1, true) or string.find(lower, "enabled", 1, true) then return true end
    if string.find(lower, "off", 1, true) or string.find(lower, "disabled", 1, true) then return false end
    return nil
end

-- Click a UI button via the standard input firing path.
local function ClickButton(button)
    if not button then return false end
    local ok = pcall(function()
        local vim = game:GetService("VirtualInputManager")
        local pos = button.AbsolutePosition
        local size = button.AbsoluteSize
        local cx = pos.X + size.X / 2
        local cy = pos.Y + size.Y / 2
        vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
        task.wait(0.05)
        vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
    end)
    return ok
end

-- The five targets. Label text is matched case-insensitively against the
-- button/label inside the Settings UI.
local TARGETS = {
    { name = "FastMode",        want = true,  labels = { "Fast Mode", "FastMode" } },
    { name = "ReduceMotion",    want = true,  labels = { "Reduce Motion", "ReduceMotion" } },
    { name = "DamageCounter",   want = true,  labels = { "Damage Counter", "DamageCounter" } },
    { name = "AllyVFX",         want = false, labels = { "Ally VFX", "AllyVfx", "Ally Effects" } },
    { name = "CameraShake",     want = false, labels = { "Camera Shake", "CameraShake" } },
    { name = "BackgroundMusic", want = false, labels = { "Background Music", "BackgroundMusic", "Music" } },
}

local function ApplyAll()
    local ui = GetSettingsUI()
    if not ui then return 0, { "SettingsUI" }, "PlayerGui.Main.Settings not found" end

    local applied, failed, details = 0, {}, {}
    for _, target in ipairs(TARGETS) do
        local btn = nil
        for _, label in ipairs(target.labels) do
            btn = FindSettingButton(ui, label)
            if btn then break end
        end
        if btn then
            local state = GetToggleState(btn)
            if state == target.want then
                applied += 1
            else
                ClickButton(btn)
                task.wait(0.1)
                applied += 1
            end
        else
            table.insert(failed, target.name)
            table.insert(details, target.name .. ": button not found")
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

Announce(TEXT_DOING)

local ok, err, diag = pcall(function()
    local deadline = tick() + 15
    while tick() < deadline do
        if GetSettingsUI() then break end
        task.wait(0.25)
    end

    local applied, failed, detail = RetryApply(12)
    if not applied then
        error("Failed to apply settings: " .. table.concat(failed, ", ") .. " | " .. tostring(detail))
    end

    task.wait(0.25)
    Announce(TEXT_DONE)
end)

if ok then
    SendWebhook("success", "All settings applied")
else
    local combined = tostring(diag or "") .. "\n---\n" .. debug.traceback()
    Announce("Failed: " .. tostring(err))
    SendWebhook("failed", tostring(err), combined)
end
