--[[
    Blox Fruits Full Gacha & Activity Logger
    Logs every GachaClient method call, RemoteFunction invocation,
    cooldown/error response, and reward window to Discord.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local WEBHOOK_URL = "https://discord.com/api/webhooks/1581283842562719917/z-LnVx0coqpjw2kGDQuuycT5goBlkEjxcZD_PBP-bRTuso8OTDwt6XOGNuJQEV8kV3YH"
local USERNAME = Players.LocalPlayer.Name
local USER_ID = tostring(Players.LocalPlayer.UserId)

-- Tracks last spin attempt time per BoxName for 2-hour cooldown logging
local lastAttempt = {}
local COOLDOWN_SECONDS = 2 * 60 * 60 -- 2 hours

--------------------------------------------------------------------
-- Helper: Safe deep stringify for tables / values
--------------------------------------------------------------------
local function serialize(val, depth)
    depth = depth or 0
    if depth > 4 then return "..." end
    local t = typeof(val)
    if t == "string" then
        return string.format("%q", val)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(val)
    elseif t == "Instance" then
        return val:GetFullName()
    elseif t == "table" then
        local parts = {}
        local count = 0
        for k, v in pairs(val) do
            count = count + 1
            if count > 40 then
                table.insert(parts, "... (truncated)")
                break
            end
            table.insert(parts, tostring(k) .. " = " .. serialize(v, depth + 1))
        end
        return "{ " .. table.concat(parts, ", ") .. " }"
    else
        return tostring(val)
    end
end

local function truncate(str, maxLen)
    maxLen = maxLen or 3900
    if #str > maxLen then
        return str:sub(1, maxLen) .. "\n... [truncated]"
    end
    return str
end

--------------------------------------------------------------------
-- Discord Webhook Sender
--------------------------------------------------------------------
local function sendWebhook(title, description, color, fields)
    local embed = {
        title = title,
        description = truncate(description or "", 3900),
        color = color or 3447003, -- blue default
        timestamp = DateTime.now():ToIsoDate(),
        footer = {
            text = string.format("Player: %s (%s)", USERNAME, USER_ID)
        },
        fields = fields or {}
    }

    local payload = HttpService:JSONEncode({ embeds = { embed } })

    local ok, err = pcall(function()
        if syn and syn.request then
            syn.request({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = payload
            })
        elseif request then
            request({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = payload
            })
        elseif http_request then
            http_request({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = payload
            })
        elseif fluxus and fluxus.request then
            fluxus.request({
                Url = WEBHOOK_URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = payload
            })
        else
            error("No supported HTTP request function found in executor.")
        end
    end)

    if not ok then
        warn("[WebhookLogger] Failed to send webhook:", err)
    end
end

--------------------------------------------------------------------
-- Cooldown tracker
--------------------------------------------------------------------
local function checkCooldown(boxName)
    local now = os.time()
    local last = lastAttempt[boxName]
    if last then
        local elapsed = now - last
        local remaining = COOLDOWN_SECONDS - elapsed
        if remaining > 0 then
            return true, remaining
        end
    end
    return false, 0
end

local function markAttempt(boxName)
    lastAttempt[boxName] = os.time()
end

--------------------------------------------------------------------
-- Hook GachaClient module methods
--------------------------------------------------------------------
local successClient, GachaClient = pcall(function()
    return require(ReplicatedStorage.Controllers.GachaClient)
end)

if successClient and GachaClient then
    print("[Logger] GachaClient loaded. Hooking methods...")

    local function hookMethod(methodName, color)
        local original = GachaClient[methodName]
        if type(original) ~= "function" then
            warn("[Logger] Method not found or not a function:", methodName)
            return
        end

        GachaClient[methodName] = function(self, ...)
            local args = table.pack(...)
            local argStrings = {}
            for i = 1, args.n do
                table.insert(argStrings, string.format("#%d [%s]: %s", i, typeof(args[i]), serialize(args[i])))
            end

            local argSummary = #argStrings > 0 and table.concat(argStrings, "\n") or "(no arguments)"

            -- Call original first to capture result/error
            local results = table.pack(pcall(function()
                return original(self, ...)
            end))

            local callOk = results[1]
            local retVals = {}
            if callOk then
                for i = 2, results.n do
                    table.insert(retVals, string.format("Return #%d [%s]: %s", i - 1, typeof(results[i]), serialize(results[i])))
                end
            else
                table.insert(retVals, "ERROR: " .. tostring(results[2]))
            end

            local retSummary = #retVals > 0 and table.concat(retVals, "\n") or "(no return)"

            local desc = string.format(
                "**Method:** `GachaClient.%s`\n**Time:** %s\n\n**Arguments:**\n```lua\n%s\n```\n**Result:**\n```lua\n%s\n```",
                methodName, os.date("%Y-%m-%d %H:%M:%S"), argSummary, retSummary
            )

            sendWebhook("GachaClient Method Called: " .. methodName, desc, color or 3066993)

            if not callOk then
                error(results[2], 0)
            end

            return table.unpack(results, 2, results.n)
        end
    end

    -- Hook relevant methods seen in console
    hookMethod("CheckGachaAsync", 3447003)     -- blue
    hookMethod("PurchaseGachaAsync", 15158332) -- red/orange
    hookMethod("GetGachaAsync", 10181046)      -- purple
    hookMethod("TryGetGacha", 3066993)         -- green
    hookMethod("ReportWindow", 15844367)       -- gold (reward window)
    hookMethod("OnStart", 9807270)
else
    warn("[Logger] Could not load GachaClient:", GachaClient)
end

--------------------------------------------------------------------
-- Hook RF/GachaNetworkRF
--------------------------------------------------------------------
local netModule = ReplicatedStorage:FindFirstChild("Modules")
local netFolder = netModule and netModule:FindFirstChild("Net")
local gachaRF = netFolder and netFolder:FindFirstChild("RF/GachaNetworkRF")

if gachaRF and gachaRF:IsA("RemoteFunction") then
    print("[Logger] Hooking GachaNetworkRF...")
    local oldInvoke = gachaRF.InvokeServer

    gachaRF.InvokeServer = function(self, ...)
        local args = table.pack(...)

        -- Extract BoxName / Context if table arg
        local boxName = nil
        local context = nil
        for i = 1, args.n do
            if typeof(args[i]) == "table" then
                boxName = args[i].BoxName or args[i].Name or args[i].GachaName
                context = args[i].Context or args[i].Action
            elseif typeof(args[i]) == "string" then
                boxName = boxName or args[i]
            end
        end

        local argLines = {}
        for i = 1, args.n do
            local a = args[i]
            if typeof(a) == "table" then
                local kv = {}
                for k, v in pairs(a) do
                    table.insert(kv, string.format("  %s = %s (%s)", tostring(k), tostring(v), typeof(v)))
                end
                table.insert(argLines, string.format("Arg #%d [table]:\n%s", i, table.concat(kv, "\n")))
            else
                table.insert(argLines, string.format("Arg #%d [%s]: %s", i, typeof(a), serialize(a)))
            end
        end

        local argSummary = table.concat(argLines, "\n")

        local cooldownActive, remaining = false, 0
        if boxName then
            cooldownActive, remaining = checkCooldown(boxName)
        end

        -- Execute original call
        local res = table.pack(pcall(function()
            return oldInvoke(self, ...)
        end))

        local ok = res[1]
        local responseText
        if ok then
            if res.n > 1 then
                local vals = {}
                for i = 2, res.n do
                    table.insert(vals, serialize(res[i]))
                end
                responseText = table.concat(vals, ", ")
                if responseText == "" then responseText = "nil" end
            else
                responseText = "nil"
            end
        else
            responseText = "ERROR: " .. tostring(res[2])
        end

        -- Determine classification / fields
        local status = "Unknown"
        local color = 3447003
        local lowerResp = string.lower(tostring(responseText))

        if not ok or lowerResp:find("unknown gacha") then
            status = "❌ Invalid Gacha Name"
            color = 15158332
        elseif lowerResp:find("try again") or lowerResp:find("cooldown") or lowerResp:find("wait") then
            status = "⏳ Cooldown / Try Again Later"
            color = 15844367
            if boxName then markAttempt(boxName) end
        elseif lowerResp:find("not enough") or lowerResp:find("candy") or lowerResp:find("money") or lowerResp:find("fruit") then
            status = "⚠️ Insufficient Currency / Candies"
            color = 15105570
        elseif ok and (responseText == "nil" or responseText == "") then
            status = "✅ Request Accepted (nil / pending reward)"
            color = 3066993
            if boxName then markAttempt(boxName) end
        else
            status = "📦 Response Received"
            color = 3066993
            if boxName then markAttempt(boxName) end
        end

        local fields = {
            { name = "Context", value = tostring(context or "N/A"), inline = true },
            { name = "BoxName", value = tostring(boxName or "N/A"), inline = true },
            { name = "Status", value = status, inline = true },
            { name = "Cooldown Before Call", value = cooldownActive and string.format("%.0fs remaining", remaining) or "Ready", inline = true },
            { name = "Response", value = truncate("```lua\n" .. responseText .. "\n```", 1000), inline = false }
        }

        local desc = string.format(
            "**Remote:** `RF/GachaNetworkRF.InvokeServer`\n**Time:** %s\n\n**Arguments:**\n```lua\n%s\n```",
            os.date("%Y-%m-%d %H:%M:%S"), truncate(argSummary, 1800)
        )

        sendWebhook("GachaNetworkRF Activity", desc, color, fields)

        if not ok then
            error(res[2], 0)
        end
        return table.unpack(res, 2, res.n)
    end
else
    warn("[Logger] Could not find RF/GachaNetworkRF.")
end

--------------------------------------------------------------------
-- Optional: Track UI reward popups / notifications
--------------------------------------------------------------------
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local seenRewards = {}

local function watchGuiForRewards()
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local txt = obj.Text
            if txt and #txt > 0 and not seenRewards[obj] then
                local lower = string.lower(txt)
                if lower:find("fruit") or lower:find("obtained") or lower:find("won") or lower:find("reward") or lower:find("candy") or lower:find("festive") or lower:find("christmas") then
                    seenRewards[obj] = true
                    sendWebhook("Possible Reward / UI Text Detected", string.format("**Object:** `%s`\n**Text:**\n```\n%s\n```", obj:GetFullName(), txt), 10181046)
                end
            end
        end
    end
end

playerGui.DescendantAdded:Connect(function(obj)
    task.wait(0.2)
    watchGuiForRewards()
end)

-- Initial scan
task.wait(1)
watchGuiForRewards()

sendWebhook(
    "✅ Blox Fruits Logger Started",
    string.format("Logger active for **%s** (`%s`).\nAll GachaClient methods and `RF/GachaNetworkRF` calls will be logged.", USERNAME, USER_ID),
    3066993
)

print("[Logger] Active. All Gacha activity is now being logged to Discord.")
