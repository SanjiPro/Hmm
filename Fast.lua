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
local SCRIPT_VERSION = "1.0.7"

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

-- Settings is an ImageButton/Frame directly under Main. Do NOT filter by
-- IsA("Frame") — that was why the old lookup failed on current builds.
local function GetSettingsUI()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end

    local main = pg:FindFirstChild("Main")
    if main then
        local settings = main:FindFirstChild("Settings")
        if settings then return settings end
    end

    -- Fallback: any direct child of Main whose name is Settings
    if main then
        for _, child in ipairs(main:GetChildren()) do
            if child.Name == "Settings" or child.Name == "SettingsFrame" then
                return child
            end
        end
    end

    -- Last resort: scan PlayerGui descendants (any class)
    local found = nil
    pcall(function()
        for _, desc in ipairs(pg:GetDescendants()) do
            if desc.Name == "Settings" or desc.Name == "SettingsFrame" then
                found = desc
                break
            end
        end
    end)
    return found
end

-- Find a toggle/button inside Settings by child name first, label text second.
local function FindSettingButton(container, target)
    if not container then return nil end

    -- 1. Direct child name match (the real toggle buttons are named *Button)
    for _, childName in ipairs(target.childNames or {}) do
        local c = container:FindFirstChild(childName)
        if c then return c end
    end
    -- 2. Case-insensitive direct child scan
    local lowers = {}
    for _, cn in ipairs(target.childNames or {}) do lowers[string.lower(cn)] = true end
    for _, child in ipairs(container:GetChildren()) do
        if lowers[string.lower(child.Name)] then return child end
    end

    -- 3. Descendant scan by label text (older builds / different layouts)
    for _, labelText in ipairs(target.labels or {}) do
        local lower = string.lower(labelText)
        local found = nil
        pcall(function()
            for _, desc in ipairs(container:GetDescendants()) do
                if desc:IsA("TextButton") or desc:IsA("ImageButton") then
                    local txt = ""
                    if desc:IsA("TextButton") then txt = desc.Text or "" end
                    local childLabel = desc:FindFirstChildWhichIsA("TextLabel", true)
                    if childLabel then txt = txt .. " " .. (childLabel.Text or "") end
                    if string.find(string.lower(txt), lower, 1, true) then
                        found = desc
                        return
                    end
                elseif desc:IsA("TextLabel") then
                    if string.find(string.lower(desc.Text or ""), lower, 1, true) then
                        local p = desc.Parent
                        while p and p ~= container do
                            if p:IsA("TextButton") or p:IsA("ImageButton") then
                                found = p
                                return
                            end
                            p = p.Parent
                        end
                        if desc.Parent and (desc.Parent:IsA("Frame") or desc.Parent:IsA("TextButton")) then
                            found = desc.Parent
                            return
                        end
                    end
                end
            end
        end)
        if found then return found end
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
    end)
    if ok and state ~= nil then return state end

    local txt = ""
    if button:IsA("TextButton") then txt = button.Text or "" end
    local childLabel = button:FindFirstChildWhichIsA("TextLabel", true)
    if childLabel then txt = txt .. " " .. (childLabel.Text or "") end
    local lower = string.lower(txt)
    if string.find(lower, "on", 1, true) or string.find(lower, "enabled", 1, true) then return true end
    if string.find(lower, "off", 1, true) or string.find(lower, "disabled", 1, true) then return false end
    return nil
end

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

local TARGETS = {
    { name = "FastMode",        want = true,  childNames = { "FastModeButton", "FastmodeButton", "FastMode" },          labels = { "Fast Mode", "FastMode" } },
    { name = "ReduceMotion",    want = true,  childNames = { "ReduceMotionButton", "MotionButton", "ReduceMotion" },    labels = { "Reduce Motion", "ReduceMotion" } },
    { name = "DamageCounter",   want = true,  childNames = { "DmgCounterButton", "DamageCounterButton", "DamageCounter" }, labels = { "Damage Counter", "DamageCounter" } },
    { name = "AllyVFX",         want = false, childNames = { "AllyVFXButton", "AllyVfxButton", "AllyEffectsButton" },   labels = { "Ally VFX", "AllyVfx", "Ally Effects" } },
    { name = "CameraShake",     want = false, childNames = { "CameraShakeButton", "CamShakeButton", "ShakeButton" },    labels = { "Camera Shake", "CameraShake" } },
    { name = "BackgroundMusic", want = false, childNames = { "MusicButton", "BackgroundMusicButton", "BgmButton" },     labels = { "Background Music", "BackgroundMusic", "Music" } },
}

local function ApplyAll()
    local ui = GetSettingsUI()
    if not ui then
        return 0, { "SettingsUI" }, "PlayerGui.Main.Settings not found"
    end

    local applied, failed, details = 0, {}, {}
    for _, target in ipairs(TARGETS) do
        local btn = FindSettingButton(ui, target)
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
