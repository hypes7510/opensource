if Engine.GetCurrentMap():sub(1, 3) ~= "zm_" then
    return
end

require("ui.coop8.loading_static")
if CoD.Coop8 and CoD.Coop8.clearLoadingArtwork then
    pcall(CoD.Coop8.clearLoadingArtwork)
end
if Engine and Engine.SetDvar then
    local okFps, fps = pcall(Engine.DvarInt, nil, "com_maxfps")
    if okFps and fps == 0 then Engine.SetDvar("com_maxfps", (CoD.Coop8 and CoD.Coop8.gameplayFpsCap) or 500) end
end

if Engine.StopSound then
    pcall(Engine.StopSound, "viiiplay_menu_theme")
    for _, a in ipairs({ "viiiplay_lobby_tranzit", "viiiplay_lobby_kino", "viiiplay_lobby_mob", "viiiplay_lobby_verruckt" }) do pcall(Engine.StopSound, a) end
end

require("ui.coop8.box_ui")
require("ui.t7.utility.CoDScoreboardUtility")

local function installOptional(module)
    local ok, api = pcall(require, module)
    if ok and type(api) == "table" and type(api.install) == "function" then
        pcall(api.install)
    end
end
installOptional("ui.coop8.transit_inventory")

installOptional("ui.coop8.zm_hud")
installOptional("ui.coop8.transit_hud")
installOptional("ui.coop8.spawn_cover")
CoD.ScoreboardUtility.MinRowsToShowOnEachTeam = 8
CoD.ScoreboardUtility.MinRowsToShowOnEachTeamForFFA = 8

local C8ATT3TYPES = { acog = 1, damage = 2, dualclip = 3, dualoptic = 4, dw = 5, dynzoom = 6, extbarrel = 7, extclip = 8, fastads = 9, fastreload = 10, fmj = 11, gl = 12, gmod0 = 13, gmod1 = 14, gmod2 = 15, gmod3 = 16, gmod4 = 17, gmod5 = 18, gmod6 = 19, gmod7 = 20, grip = 21, holo = 22, ir = 23, is = 24, mk = 25, mms = 26, notracer = 27, precision = 28, quickdraw = 29, rangefinder = 30, recon = 31, reddot = 32, reflex = 33, rf = 34, sf = 35, stackfire = 36, stalker = 37, steadyaim = 38, supply = 39, suppressed = 40, swayreduc = 41, tacknife = 42 }
local C8CONFLICT = { ["s4_3line_irons"] = { quickdraw = { gmod3 = true }, gmod3 = { quickdraw = true } }, ["s4_3line_scope"] = { quickdraw = { gmod3 = true }, gmod3 = { quickdraw = true } } }
local C8ATT3_ON = true
local function c8on()
    if not C8ATT3_ON then return false end
    local ok, v = pcall(Engine.DvarInt, nil, "coop8_att3_off")
    return not (ok and v == 1)
end
local function c8type(ref)
    return C8ATT3TYPES[(string.gsub(ref, "_c8$", ""))] or 99
end

local C8PAIR_ON = true
local C8PAIRS = { acog = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed ", damage = " acog dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", dualclip = " gmod6 gmod7 ", dualoptic = " damage extbarrel extclip fastreload fmj gmod6 gmod7 grip quickdraw rf stackfire stalker steadyaim suppressed ", dw = " gmod6 gmod7 ", dynzoom = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed swayreduc ", extbarrel = " acog damage dualoptic dynzoom extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", extclip = " acog damage dualoptic dynzoom extbarrel fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", fastads = " gmod6 gmod7 ", fastreload = " acog damage dualoptic dynzoom extbarrel extclip fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", fmj = " acog damage dualoptic dynzoom extbarrel extclip fastreload gl gmod6 gmod7 grip holo ir is quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", gl = " acog damage dynzoom extbarrel extclip fastreload fmj gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", gmod0 = " ", gmod1 = " ", gmod2 = " ", gmod3 = " ", gmod4 = " ", gmod5 = " ", gmod6 = " acog damage dualclip dualoptic dw dynzoom extbarrel extclip fastads fastreload fmj gl grip holo ir is mk mms notracer precision quickdraw rangefinder recon reddot reflex rf sf stackfire stalker steadyaim supply suppressed swayreduc tacknife vzoom ", gmod7 = " acog damage dualclip dualoptic dw dynzoom extbarrel extclip fastads fastreload fmj gl grip holo ir is mk mms notracer precision quickdraw rangefinder recon reddot reflex rf sf stackfire stalker steadyaim supply suppressed swayreduc tacknife vzoom ", grip = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", holo = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed ", ir = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed ", ["is"] = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed ", mk = " gmod6 gmod7 ", mms = " damage extbarrel extclip fastreload gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed ", notracer = " gmod6 gmod7 stackfire supply ", precision = " gmod6 gmod7 ", quickdraw = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms rangefinder reddot reflex rf sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", rangefinder = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed ", recon = " gmod6 gmod7 ", reddot = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim supply suppressed ", reflex = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim supply suppressed ", rf = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex sf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", sf = " acog damage dynzoom extbarrel extclip fastreload fmj gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf stackfire stalker steadyaim suppressed swayreduc tacknife vzoom ", stackfire = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms notracer quickdraw rangefinder reddot reflex rf sf stalker steadyaim supply suppressed swayreduc tacknife vzoom ", stalker = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire steadyaim suppressed swayreduc tacknife vzoom ", steadyaim = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker suppressed swayreduc tacknife vzoom ", supply = " gmod6 gmod7 notracer reddot reflex stackfire ", suppressed = " acog damage dualoptic dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip holo ir is mms quickdraw rangefinder reddot reflex rf sf stackfire stalker steadyaim swayreduc tacknife vzoom ", swayreduc = " damage dynzoom extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed tacknife vzoom ", tacknife = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed swayreduc ", vzoom = " damage extbarrel extclip fastreload fmj gl gmod6 gmod7 grip quickdraw rf sf stackfire stalker steadyaim suppressed swayreduc " }
local function c8pair(a, b)
    if not C8PAIR_ON or a == b then return false end
    local row = C8PAIRS[(string.gsub(a, "_c8$", ""))]
    if not row or string.find(row, " " .. string.gsub(b, "_c8$", "") .. " ", 1, true) then return false end
    local ok, v = pcall(Engine.DvarInt, nil, "coop8_pair_off")
    return not (ok and v == 1)
end

local function c8trim(id, list)
    for _, ref in ipairs(list or {}) do
        if string.sub(ref, 1, 4) == "c8v_" then return { ref } end
    end
    local cf, kept = C8CONFLICT[id], {}
    for _, ref in ipairs(list or {}) do
        local bad = false
        if cf and cf[ref] then for _, k in ipairs(kept) do if cf[ref][k] then bad = true end end end
        for _, k in ipairs(kept) do if c8pair(ref, k) then bad = true end end
        if not bad then kept[#kept + 1] = ref end
    end
    if #kept <= 2 or not c8on() then return kept end
    local out = { kept[1], kept[2] }
    for n = 3, #kept do
        if math.max(c8type(kept[n]), c8type(out[1]), c8type(out[2])) < 16 then out[3] = kept[n]; break end
    end
    return out
end

local function collectKits(controller)
    local kits = {}
    pcall(function()
        controller = controller or Engine.GetPrimaryController()
        local buffer = Engine.StorageGetBuffer(controller, Enum.StorageFileType.STORAGE_ZM_LOADOUTS)
        if not buffer then return end
        local variants = buffer.cacloadouts.variant
        for index = 0, 127 do
            local ok, message = pcall(function()
                local variant = variants[index]
                local weaponIndex = variant.weaponIndex:get()
                if not weaponIndex or weaponIndex <= 0 then return nil end
                local weapon = Engine.GetItemRef(weaponIndex)
                if type(weapon) ~= "string" or weapon == "" then return nil end
                local camo = variant.camoIndex:get() or 0
                local text = "c8k," .. weapon .. "," .. camo
                local count = 0
                for slot = 0, 7 do
                    local attachment = variant.attachment[slot]:get()
                    if attachment and attachment > 0 then
                        local ref = Engine.GetAttachmentRefByIndex(attachment)
                        if type(ref) == "string" and ref ~= "" and string.match(ref, "^[%w_]+$") then
                            text = text .. "," .. ref
                            count = count + 1
                        end
                    end
                end
                if camo == 0 and count == 0 then return nil end
                return text
            end)

            if not ok then break end
            if message then table.insert(kits, message) end
        end
    end)

    pcall(function()
        local ok, rows = pcall(require, "ui.coop8.weapon_catalogue")
        if not ok or type(rows) ~= "table" then return end
        for _, weapon in ipairs(rows) do
            local okv, v = pcall(Engine.DvarString, nil, "coop8kit_" .. weapon.id)
            if okv and type(v) == "string" and v ~= "" and string.match(weapon.id, "^[%w_]+$") then
                local camo, atts, first = 0, {}, true
                for part in string.gmatch(v, "[^+,%s]+") do
                    if first then camo = tonumber(part) or 0; first = false
                    elseif string.match(part, "^[%w_]+$") and #atts < 5 then atts[#atts + 1] = part end
                end
                atts = c8trim(weapon.id, atts)
                if camo > 0 or #atts > 0 then
                    local text = "c8k," .. weapon.id .. "," .. camo
                    if #atts > 0 then text = text .. "," .. table.concat(atts, ",") end
                    table.insert(kits, text)
                end
            end
        end
    end)

    pcall(function()
        local okl, list = pcall(Engine.DvarString, nil, "coop8kit_stocklist")
        if not okl or type(list) ~= "string" then return end
        for id in string.gmatch(list, "[%w_]+") do
            local okv, v = pcall(Engine.DvarString, nil, "coop8kit_" .. id)
            if okv and type(v) == "string" and v ~= "" then
                local camo, atts, first = 0, {}, true
                for part in string.gmatch(v, "[^+,%s]+") do
                    if first then camo = tonumber(part) or 0; first = false
                    elseif string.match(part, "^[%w_]+$") and #atts < 5 then atts[#atts + 1] = part end
                end
                atts = c8trim(id, atts)
                if camo > 0 or #atts > 0 then
                    local text = "c8k," .. id .. "," .. camo
                    if #atts > 0 then text = text .. "," .. table.concat(atts, ",") end
                    table.insert(kits, text)
                end
            end
        end
    end)
    local at, one = {}, {}
    for _, text in ipairs(kits) do
        local gun = string.match(text, "^c8k,([^,]+)")
        if gun and at[gun] then one[at[gun]] = text elseif gun then one[#one + 1] = text; at[gun] = #one end
    end
    return one
end

local function localControllers()
    local primary = Engine.GetPrimaryController()
    local list = { primary }
    local okS, ss = pcall(Engine.IsSplitscreen)
    if not (okS and ss == true and LUI.roots) then return list end
    for c = 0, 3 do
        if c ~= primary and LUI.roots["UIRoot" .. c] then
            local okU, used = pcall(Engine.IsControllerBeingUsed, c)
            if okU and used == true then list[#list + 1] = c end
        end
    end
    return list
end

local kitsBusy, kitsBound = {}, {}
local function sendKitsFor(controller)
    if kitsBusy[controller] then return end
    kitsBusy[controller] = true
    local ok, kits = pcall(function() return collectKits(controller) end)
    if not ok or type(kits) ~= "table" then kits = {} end
    local names, distinct = {}, 0
    for _, text in ipairs(kits) do
        local gun = string.match(text, "^c8k,([^,]+)")
        if gun and not names[gun] then names[gun] = true; distinct = distinct + 1 end
    end
    local position = 0
    local timer
    timer = LUI.UITimer.newElementTimer(100, false, function()
        position = position + 1
        if kits[position] then
            pcall(Engine.SendMenuResponse, controller, "coop8_kits", kits[position])
        elseif timer then
            timer:close()
            timer = nil
            pcall(Engine.SendMenuResponse, controller, "coop8_kits", "c8k_end," .. distinct)
            pcall(Engine.Exec, 0, "coop8log_KITS:sent_" .. #kits .. "_c" .. tostring(controller))
            kitsBusy[controller] = nil
        end
    end)
    LUI.primaryRoot:addElement(timer)
end
if LUI and LUI.UITimer and LUI.UITimer.newElementTimer and LUI.primaryRoot and LUI.UIElement and Engine.SendMenuResponse
    and Engine.StorageGetBuffer and not CoD.Coop8KitsScheduled then
    CoD.Coop8KitsScheduled = true
    local ear = LUI.UIElement.new()
    LUI.primaryRoot:addElement(ear)

    LUI.primaryRoot:addElement(LUI.UITimer.newElementTimer(1000, false, function()
        local okWho, list = pcall(function() return localControllers() end)
        for _, controller in ipairs(okWho and list or {}) do
            if not kitsBound[controller] then
                kitsBound[controller] = pcall(ear.subscribeToGlobalModel, ear, controller, "PerController", "scriptNotify", function(model)
                    if Engine.GetModelValue(model) == "coop8_kits_ask" then sendKitsFor(controller) end
                end) or nil
            end
        end
    end))
end

pcall(function() require("ui.coop8.kits_store").start() end)

if LUI and LUI.UITimer and LUI.UITimer.newElementTimer and LUI.primaryRoot and LUI.UIElement and Engine.SendMenuResponse
    and not CoD.Coop8CharScheduled then
    CoD.Coop8CharScheduled = true
    local lastPick = nil
    local charBound = {}
    local function charPick()
        local ok, v = pcall(Engine.DvarString, nil, "coop8_char_pick")
        local n = ok and tonumber(v) or 0
        if not n or n < 0 or n > 63 then n = 0 end
        return math.floor(n)
    end
    local function charSend(controller)
        lastPick = charPick()
        pcall(Engine.SendMenuResponse, controller, "coop8_char", "c8c," .. tostring(lastPick))
    end
    local lastRows = {}
    local function fiveRows(controller)
        local ok, v = pcall(function()
            local root = Engine.GetModelForController(controller)
            local model = root and Engine.GetModel(root, "coop8FiveRows")
            return model and Engine.GetModelValue(model)
        end)
        return ok and type(v) == "string" and v or ""
    end
    local function fiveSend(controller)
        lastRows[controller] = fiveRows(controller)
        pcall(Engine.SendMenuResponse, controller, "coop8_char", "c8f," .. lastRows[controller])
    end
    local ear = LUI.UIElement.new()
    LUI.primaryRoot:addElement(ear)
    local function charBind(controller)
        if charBound[controller] then return end
        charBound[controller] = pcall(ear.subscribeToGlobalModel, ear, controller, "PerController", "scriptNotify", function(model)
            if Engine.GetModelValue(model) == "coop8_char_ask" then charSend(controller) end
            if Engine.GetModelValue(model) == "coop8_five_ask" then fiveSend(controller) end
        end) or nil
    end
    LUI.primaryRoot:addElement(LUI.UITimer.newElementTimer(1000, false, function()
        local primary = Engine.GetPrimaryController()
        charBind(primary)

        for c = 0, 3 do
            if c ~= primary and LUI.roots and LUI.roots["UIRoot" .. c] then charBind(c) end
        end
        for c, was in pairs(lastRows) do
            if fiveRows(c) ~= was then fiveSend(c) end
        end
        local pick = charPick()
        if lastPick == nil then
            lastPick = pick
        elseif pick ~= lastPick then
            charSend(primary)
        end
    end))
end

require("ui.coop8.perk_badges")
pcall(require,"ui.coop8.transit_controls")
require("ui.coop8.safe_ui")
require("ui.coop8.theme")
require("ui.coop8.compat")
require("ui.coop8.display_mode")
pcall(require, "ui.coop8.coop_pause")

pcall(require, "ui.coop8.gums")

pcall(function() require("ui.coop8.endmatch_movie").installIngame() end)
