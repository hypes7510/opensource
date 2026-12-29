CoD.Coop8 = CoD.Coop8 or {}
local M = CoD.Coop8.SettingsSave or {}
CoD.Coop8.SettingsSave = M
if M.installed then return M end
M.installed = true

M.SLOTS, M.NAME_MAX = 4, 20

M.REMEMBER = {}
for _, dvar in ipairs({ "coop8_char_pick", "coop8_health", "coop8_oob_teleport", "coop8_freecam", "coop8_intro_cutscenes", "coop8_loading_movies",
    "coop8_vote_key", "coop8_gum_custom", "coop8_gum_unlimited", "coop8_bo4_sounds_off", "coop8_bo4_max_ammo_off",
    "coop8_bo4_carpenter_off", "coop8_blood_off", "coop8_smoke_off", "coop8_ww_copies", "coop8_pap_refund" }) do M.REMEMBER[dvar] = true end

local function log(text) if CoD.Coop8.log then pcall(CoD.Coop8.log, "SETSAVE:" .. text) end end
local function store() return CoD.Coop8.KitStore end
local function values() local s = store(); return s and s.values or {} end
local function short(option) return (string.gsub(option.dvar, "^coop8_", "")) end
local function allowed(option, value)
    for _, pair in ipairs(option.values) do if pair[1] == value then return pair[2] end end
end

function M.changed(option, value)
    if not (option and M.REMEMBER[option.dvar] and store()) then return end
    value = tonumber(value)
    if value == nil then return end
    store().set("s." .. option.dvar, value ~= option.default and tostring(value) or "")
end

function M.apply(options)
    M.options = options
    pcall(require, "ui.coop8.kits_store")
    if not store() then return end
    store().whenReady(function()
        if not store().ready then return end
        local n = 0
        for _, option in ipairs(options) do
            local v = M.REMEMBER[option.dvar] and tonumber(values()["s." .. option.dvar] or "")
            if v and allowed(option, v) then
                pcall(Engine.Exec, 0, "seta " .. option.dvar .. " " .. v)
                if Engine.SetDvar then pcall(Engine.SetDvar, option.dvar, v) end
                n = n + 1
            end
        end
        log("applied_" .. n)
        if M.onApplied then pcall(M.onApplied) end
    end)
end

function M.defaultName(n) return "Preset " .. n end

function M.clean(name)
    name = string.gsub(tostring(name or ""), "[^A-Za-z0-9 %-]", "")
    name = string.gsub(string.gsub(name, "%s+", " "), "^ ", "")
    return (string.gsub(string.sub(name, 1, M.NAME_MAX), " $", ""))
end
function M.name(n)
    local v = values()["n.p" .. n]
    local name = v and M.clean((string.gsub(v, "_", " "))) or ""
    return name ~= "" and name or M.defaultName(n)
end
function M.rename(n, name)
    if not store() or n < 1 or n > M.SLOTS then return end
    name = M.clean(name)
    if name == M.defaultName(n) then name = "" end
    store().set("n.p" .. n, (string.gsub(name, " ", "_")))
    return M.name(n)
end

function M.read(n)
    local first = values()["p.p" .. n .. "_0"]
    local parts = first and tonumber(string.match(first, "^parts%.(%d+)"))
    if not parts or parts < 1 or parts > 9 then return nil end
    local out = {}
    for i = 0, parts - 1 do
        local v = values()["p.p" .. n .. "_" .. i]
        if not v then return nil end
        for row, value in string.gmatch(v, "([%w_]+)%.(%-?%d+)") do if row ~= "parts" then out[row] = tonumber(value) end end
    end
    return out
end

function M.save(n, api)
    if not store() or n < 1 or n > M.SLOTS then return false end
    local rows, line = {}, ""
    for _, option in ipairs(api.options) do
        local row = short(option) .. "." .. tostring((api.current(option)))
        if #line + #row > 200 then rows[#rows + 1] = line; line = "" end
        line = line .. (line ~= "" and "+" or "") .. row
    end
    rows[#rows + 1] = line
    local list = {}
    for i = 0, 8 do
        list[#list + 1] = { "p.p" .. n .. "_" .. i, rows[i + 1] and ((i == 0 and ("parts." .. #rows .. "+") or "") .. rows[i + 1]) or "" }
    end
    store().setAll(list)
    log("save_" .. n .. "_parts_" .. #rows)
    return true
end

function M.load(n, controller, api)
    local preset = M.read(n)
    if not preset then return false end
    for _, option in ipairs(api.options) do
        local value = preset[short(option)]
        if value == nil or not allowed(option, value) then value = option.default end
        api.store(controller, option, value)
    end
    log("load_" .. n)
    return true
end

local FIRST = { bots = 1, zombie_cap = 2, zombie_speed = 3, health = 4 }
local LABEL = { zombie_cap = "Zombies at once", pap_refund = "Pack-a-Punch refund", vote_key = "Vote key", bo4_sounds_off = "BO4 sounds",
    bo4_max_ammo_off = "Max Ammo fills mags", bo4_carpenter_off = "Carpenter fixes shields", blood_off = "Blood splatter",
    smoke_off = "Muzzle smoke", freecam = "Death camera", gum_custom = "VIIIPlay gums", gum_prepatch = "Pre-patch gums",
    ww_copies = "Wonder weapon copies", ee_assist = "TranZit Easter egg", intro_cutscenes = "Intro cutscenes" }
function M.differences(n, options)
    local preset, out = M.read(n), {}
    if not preset then return out end
    for at, option in ipairs(options) do
        local row = short(option)
        local value = preset[row]
        local label = value ~= nil and value ~= option.default and allowed(option, value)
        if label then
            label = string.gsub(label, "%s*%(.*%)$", "")
            out[#out + 1] = { (FIRST[row] or 10) * 100 + at, (LABEL[row] or option.title) .. ": " .. label }
        end
    end
    table.sort(out, function(a, b) return a[1] < b[1] end)
    for i, e in ipairs(out) do out[i] = e[2] end
    return out
end
return M
