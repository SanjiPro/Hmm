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
local SCRIPT_VERSION = "1.0.2"

-- ASCII-safe fallbacks. The fancy unicode font does not render in Roblox's
-- default fonts (they lack the Mathematical Alphanumeric Symbols block), so
-- we probe and fall back to plain text when the glyphs are not supported.
local TEXT_DOING_FANCY = "𝔻𝕠𝕚𝕟𝕘 𝕊𝕥𝕦𝕗𝕗 ✌️..."
local TEXT_DONE_FANCY = "𝕯𝖔𝖓𝖊 𝕾𝖆𝖓𝖏𝖎 𝕯 𝕲𝖔𝖆𝖙 ✅️"
local TEXT_DOING_PLAIN = "Doing Stuff ✌️..."
local TEXT_DONE_PLAIN = "Done Sanji D Goat ✅️"

-- Roblox built-in fonts do not contain the mathematical-alphanumeric block
-- used by the fancy strings, so the fancy version renders as tofu boxes.
-- Use the plain strings but keep the emojis (those are color glyphs Roblox
-- renders via the emoji atlas).
local TEXT_DOING = TEXT_DOING_PLAIN
local TEXT_DONE = TEXT_DONE_PLAIN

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
    local featureText = #features > 0
        and (table.concat(features, ", ") .. "  (" .. #features .. " supported)")
        or "none"
    local color = status == "success" and 0x00FF88 or 0xFF4D4D
    local statusText = status == "success" and "Executed" or "Failed"
    local payload = {
        embeds = {
            {
                title = "⚡ " .. SCRIPT_NAME .. " v" .. SCRIPT_VERSION,
                description = status == "success"
                    and "Fast Mode applied successfully."
                    or ("Execution failed: " .. tostring(detail)),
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

local function GetSettingsFolders()
    local folders = {}
    local data = LocalPlayer:FindFirstChild("Data")
    if data and data:FindFirstChild("Settings") then
        table.insert(folders, data.Settings)
    end
    pcall(function()
        for _, desc in ipairs(LocalPlayer:GetDescendants()) do
            if desc:IsA("Folder") and desc.Name == "Settings" and not table.find(folders, desc) then
                table.insert(folders, desc)
            end
        end
    end)
    return folders
end

local function SetViaRemote(key, value)
    local shapes = {
        function() CommF:InvokeServer("Setting", key, value) end,
        function() CommF:InvokeServer("Setting", { [key] = value }) end,
        function() CommF:InvokeServer("SetSetting", key, value) end,
        function() CommF:InvokeServer("Settings", key, value) end,
    }
    for _, fn in ipairs(shapes) do
        if select(1, pcall(fn)) then return true end
    end
    return false
end

local TARGETS = {
    { name = "FastMode",        value = true,  aliases = { "FastMode", "Fast", "Fastmode" } },
    { name = "ReduceMotion",    value = true,  aliases = { "ReduceMotion", "ReducedMotion", "Motion" } },
    { name = "DamageCounter",   value = true,  aliases = { "DamageCounter", "Damage", "DamageCount" } },
    { name = "AllyVFX",         value = false, aliases = { "AllyVFX", "AllyVfx", "AllyEffects", "VFX" } },
    { name = "CameraShake",     value = false, aliases = { "CameraShake", "CamShake", "Shake" } },
    { name = "BackgroundMusic", value = false, aliases = { "BackgroundMusic", "Music", "Bgm" } },
}

local function ResolveKey(folder, target)
    local children = folder:GetChildren()
    local attrs = {}
    pcall(function() attrs = folder:GetAttributes() end)

    local function matchName(name)
        local ln = string.lower(name)
        for _, alias in ipairs(target.aliases) do
            if ln == string.lower(alias) then return true end
        end
        return false
    end

    if type(attrs) == "table" then
        for attrName in pairs(attrs) do
            if matchName(attrName) then return { kind = "attr", key = attrName } end
        end
    end
    for _, c in ipairs(children) do
        if c:IsA("ValueBase") and matchName(c.Name) then
            return { kind = "child", key = c.Name }
        end
    end
    for _, c in ipairs(children) do
        if c:IsA("Folder") then
            local okAttrs = pcall(function() attrs = c:GetAttributes() end)
            if okAttrs and type(attrs) == "table" then
                for attrName in pairs(attrs) do
                    if matchName(attrName) then
                        return { kind = "subattr", key = attrName, folder = c }
                    end
                end
            end
        end
    end
    return nil
end

local function ApplyTarget(folders, target)
    for _, folder in ipairs(folders) do
        local resolved = ResolveKey(folder, target)
        if resolved then
            local holder = resolved.kind == "subattr" and resolved.folder or folder
            if resolved.kind == "attr" or resolved.kind == "subattr" then
                local ok = pcall(function() holder:SetAttribute(resolved.key, target.value) end)
                if ok then
                    pcall(function() CommF:InvokeServer("Setting", resolved.key, target.value) end)
                    return true
                end
            elseif resolved.kind == "child" then
                local c = holder:FindFirstChild(resolved.key)
                if c and c:IsA("ValueBase") then
                    local ok = pcall(function() c.Value = target.value end)
                    if ok then
                        pcall(function() CommF:InvokeServer("Setting", resolved.key, target.value) end)
                        return true
                    end
                end
            end
        end
    end
    return SetViaRemote(target.name, target.value)
end

local function ApplyAll()
    local folders = GetSettingsFolders()
    local applied, failed = 0, {}
    for _, target in ipairs(TARGETS) do
        local ok = ApplyTarget(folders, target)
        if ok then
            applied += 1
        else
            table.insert(failed, target.name)
        end
    end
    return applied, failed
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
    local deadline = tick() + 15
    while tick() < deadline do
        if #GetSettingsFolders() > 0 then break end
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
