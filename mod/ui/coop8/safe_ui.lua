CoD = CoD or {}
CoD.Coop8SafeUI = CoD.Coop8SafeUI or {wrapped={}, reported={}}
local api = CoD.Coop8SafeUI

local function report(name)
    if api.reported[name] then return end
    api.reported[name] = true
    if CoD.Coop8 and CoD.Coop8.log then
        CoD.Coop8.log("UI_FALLBACK:" .. name)
    end
end

local function wrap(owner, name, fallback)
    if type(owner) ~= "table" or type(owner[name]) ~= "function" then return end
    api.wrapped[owner] = api.wrapped[owner] or {}
    if api.wrapped[owner][name] == owner[name] then return end
    local original = owner[name]
    owner[name] = function(...)
        local ok, result = pcall(original, ...)
        if ok and (result ~= nil or name == "SetupUIModels") then return result end
        report(name)
        return fallback(...)
    end
    api.wrapped[owner][name] = owner[name]
end

function api.install()
    wrap(DataSources and DataSources.XPProgressionBar, "getModel", function(controller)
        local parent = Engine.GetModelForController(controller)
        local root = Engine.CreateModel(parent, "coop8XPBarFallback")
        for name, value in pairs({rank=1, rankIcon="", xpProgress=0}) do
            local model = Engine.CreateModel(root, name)
            if Engine.GetModelValue(model) == nil then Engine.SetModelValue(model, value) end
        end
        return root
    end)
    local aar = CoD.AARUtilityZM
    wrap(aar, "GetMatchStat", function() return 0 end)
    wrap(aar, "GetXPEarnedDuringMatch", function() return 0 end)
    wrap(aar, "SetupUIModels", function(controller)
        local root = Engine.CreateModel(Engine.GetModelForController(controller),
            "aarStats.performanceTabStats")
        local defaults = {kills=0, rounds=0, headshots=0, revives=0, downs=0,
            meleeKills=0, pointsPerKill=0, total_points=0,
            bgbTokensGainedThisGame=0, xpEarnedDuringMatch=0,
            showBestScoreIcon=0, showBestStyleIcon=0, showBestRoundIcon=0,
            nextLevel="1", nextLevelIcon=""}
        for name, value in pairs(defaults) do
            local model = Engine.CreateModel(root, name)

            if Engine.GetModelValue(model) == nil then Engine.SetModelValue(model, value) end
        end
    end)
end

for _, module in ipairs({"ui.t7.utility.CoDAARUtility", "ui.t7.utility.CoDAARUtilityZM"}) do
    pcall(require, module)
end
api.install()
