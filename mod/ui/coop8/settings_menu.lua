CoD.Coop8 = CoD.Coop8 or {}
local S = CoD.Coop8.SettingsMenu or {}
CoD.Coop8.SettingsMenu = S
if S.installed then return S end
S.installed = true

function S.log(text)
    if CoD.Coop8.log then pcall(CoD.Coop8.log, "SETTINGS_MENU:" .. text) end
end
local log = S.log

local HELP = {
    coop8_health = "Health every player starts with (and respawns with).",
    coop8_zombie_speed = "Normal lets zombies speed up with the rounds; the others force that speed from round 1.",
    coop8_zombie_cap = "By players (default): 32 with 1-4 players, 45 with 5-8, 64 with 9-12, 100 with 13 or more; bots count. Auto: 64 with 1 player, 20 more per extra player. Above 60 needs the 100-zombie helper; the game lowers any value to what the engine can hold.",
    coop8_bots = "AI players for the empty slots, listed in the lobby as BOT. Real players come first: online one slot stays free and a bot leaves when a friend joins.",
    coop8_pap_refund = "A gun left in the Pack-a-Punch until it times out is still lost, but its owner gets the points back. Off: lost with no points, as in stock.",
    coop8_ee_assist = "BO2 rules: the TranZit Easter egg plays as in BO2. Solo assist: with fewer than 4 players (bots do not count) one player may own 2 turbines and the lamp step needs one lamp per player (at least 2).",
    coop8_oob_teleport = "Leaving the map puts you back where you were instead of killing you.",
    coop8_freecam = "After bleeding out you can fly around or follow a teammate.",
    coop8_intro_cutscenes = "Play each map's own intro scene at the start of a match.",
    coop8_loading_movies = "Off: maps with a loading movie show their loading picture and progress bar instead.",
    coop8_ww_copies = "Lets every player own a wonder weapon at the same time.",
    coop8_gum_custom = "Adds VIIIPlay's own GobbleGums to the machine.",
    coop8_gum_random = "The machine gives any gum instead of only the ones in your pack.",
    coop8_gum_unlimited = "Gums are never used up. Off: Megas only as many as you own.",
    coop8_gum_prepatch = "One gum machine that moves around the map, like at launch.",
    coop8_gum_price = "What one gum costs. Stock starts at 500 and rises.",
    coop8_gum_buys = "How many gums each player can buy per round.",
    coop8_bo4_sounds_off = "BO4 sounds for Max Ammo, refills, shields and explosions.",
    coop8_bo4_max_ammo_off = "Max Ammo also refills the magazine in your hands (BO4).",
    coop8_bo4_carpenter_off = "Carpenter also repairs everyone's shield (BO4).",
    coop8_blood_off = "Blood on the screen when zombies hit you.",
    coop8_smoke_off = "Smoke from the barrel after long bursts.",
}

local NEEDS = { "ui.uieditor.widgets.GameSettings.GameSettings_Background" }

function S.ready()
    for _, path in ipairs(NEEDS) do pcall(require, path) end
    local ok = CoD.GameSettings_Background and CoD.Competitive_SettingsList and CoD.OptionsUtility
        and CoD.OptionsUtility.CreateDvarSettings and DataSourceHelpers and DataSourceHelpers.ListSetup
    if ok then return true end
    return false, "stock option widgets missing"
end

local function prime(option)
    local okText, text = pcall(Engine.DvarString, nil, option.dvar)

    local saved = nil
    if okText then saved = tonumber(text or "") end
    if saved ~= nil and option.legacy and option.legacy[saved] ~= nil then
        pcall(Engine.SetDvar, option.dvar, option.legacy[saved])
        return
    end
    if okText and text ~= nil and text ~= "" then return end
    pcall(Engine.SetDvar, option.dvar, option.default)
end

local function choices(option)
    local list, known = {}, false
    local okNow, now = pcall(Engine.DvarInt, nil, option.dvar)
    for _, pair in ipairs(option.values) do
        if okNow and pair[1] == now then known = true end
        list[#list + 1] = { option = pair[2], value = pair[1], default = pair[1] == option.default }
    end
    if okNow and type(now) == "number" and not known then
        table.insert(list, 1, { option = tostring(now) .. " (saved)", value = now, default = false })
    end
    return list
end

local function onChange(option)
    return function(controller, item, _, dvar)
        if UpdateInfoModels then pcall(UpdateInfoModels, item) end
        if not item or item.value == nil then return end
        local api = S.api
        local okNow, now = pcall(Engine.DvarInt, nil, dvar or option.dvar)
        if okNow and now == item.value then return end
        if api then
            pcall(api.store, controller, option, item.value, true)
            S.dirty[option.dvar] = { option = option, value = item.value, controller = controller }
        else
            pcall(Engine.SetDvar, option.dvar, item.value)
        end
        pcall(function()
            Engine.ForceNotifyModelSubscriptions(Engine.CreateModel(Engine.CreateModel(Engine.GetGlobalModel(), "GametypeSettings"), "Update"))
        end)
    end
end

local function rows(controller, first, last)
    local out = {}
    local options = S.api and S.api.options or {}
    for i = first, last do
        local option = options[i]
        if option then
            prime(option)
            out[#out + 1] = CoD.OptionsUtility.CreateDvarSettings(controller, option.title,
                HELP[option.dvar] or option.help or "", "Coop8Set_" .. option.dvar, option.dvar,
                choices(option), nil, onChange(option))
        end
    end
    return out
end

local function split()
    local options = S.api and S.api.options or {}
    local cut = math.ceil(#options / 2)
    for i, option in ipairs(options) do
        if string.find(option.dvar, "^coop8_gum") then cut = i - 1; break end
    end
    return cut, #options
end

S.presetsRow = { dvar = "coop8_presets_row", title = "PRESETS", default = 0, values = { { 0, "Open (4 slots)" } },
    help = "Save all settings of this page under your own name and load them again later. Weapon kits are not part of it.",
    action = function(menu, controller) S.flush(); require("ui.coop8.presets_menu").open(menu, controller, S.api) end }
function S.refreshPage()
    for _, name in ipairs({ "Options", "OptionsMore" }) do pcall(function() S.page[name].ButtonList:updateDataSource() end) end
end

function S.presetsKey(menu, controller)
    local LT = Enum.LUIButton.LUI_KEY_LTRIG
    menu:AddButtonCallbackFunction(menu, controller, LT, "P", function(_, _, ctrl)
        local ok, err = pcall(S.presetsRow.action, menu, ctrl or controller)
        if not ok then S.log("open PRESETS " .. tostring(err)) end
        return true
    end, function(_, owner)
        CoD.Menu.SetButtonLabel(owner, LT, "PRESETS")
        return true
    end, false)
end
function S.defineSources()
    local cut, count = split()
    S.cut, S.count = cut, count
    DataSources.Coop8SettingsMatch = DataSourceHelpers.ListSetup("Coop8SettingsMatch", function(controller)
        return rows(controller, 1, cut)
    end)
    DataSources.Coop8SettingsMore = DataSourceHelpers.ListSetup("Coop8SettingsMore", function(controller)
        local list = rows(controller, cut + 1, count)
        local p = S.presetsRow
        prime(p)
        list[#list + 1] = CoD.OptionsUtility.CreateDvarSettings(controller, p.title, p.help, "Coop8Set_" .. p.dvar, p.dvar, choices(p), nil, function(ctrl, item)
            if UpdateInfoModels then pcall(UpdateInfoModels, item) end
        end)
        return list
    end)
end

function S.optionOf(element)
    local ok, source = pcall(function()
        return Engine.GetModelValue(Engine.GetModel(element:getModel(), "optionsDatasource"))
    end)
    local dvar = ok and type(source) == "string" and string.match(source, "^Coop8Set_(.+)$")
    if dvar == S.presetsRow.dvar then return S.presetsRow end
    for _, option in ipairs(S.api and S.api.options or {}) do
        if option.dvar == dvar then return option end
    end
end

function S.nextValue(option, delta)
    local values = option.values
    local okNow, now = pcall(Engine.DvarInt, nil, option.dvar)
    local index = 0
    for i, pair in ipairs(values) do
        if okNow and pair[1] == now then index = i end
    end
    if index == 0 then index = delta > 0 and 0 or 1 end
    return values[((index - 1 + delta) % #values) + 1][1]
end

function S.step(option, delta, controller)
    local value = S.nextValue(option, delta)
    pcall(S.api.store, controller, option, value, true)
    S.dirty[option.dvar] = { option = option, value = value, controller = controller }
    pcall(function()
        Engine.ForceNotifyModelSubscriptions(Engine.CreateModel(Engine.CreateModel(Engine.GetGlobalModel(), "GametypeSettings"), "Update"))
    end)
    log("set " .. option.dvar .. "=" .. tostring(value))
    return value
end

function S.flush()
    for _, d in pairs(S.dirty or {}) do
        local ok, err = pcall(S.api.store, d.controller, d.option, d.value)
        if not ok then log("save " .. tostring(err)) end
    end
    S.dirty = {}
end

local okBuild, buildErr = pcall(require, "ui.coop8.settings_menu_input")
if not okBuild then log("build file " .. tostring(buildErr)) end

function S.open(menu, controller, api)
    if not (api and api.options and api.current and api.store) then error("settings api missing") end
    local ok, why = S.ready()
    if not ok then error(why) end
    if not LUI.createMenu.Coop8SettingsPage then error("settings page builder missing") end
    S.api, S.dirty = api, {}
    S.defineSources()

    if OpenPopup then return OpenPopup(menu, "Coop8SettingsPage", controller) end
    return OpenOverlay(menu, "Coop8SettingsPage", controller)
end

return S
