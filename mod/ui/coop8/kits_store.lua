CoD.Coop8 = CoD.Coop8 or {}
local S = CoD.Coop8.KitStore or {}
CoD.Coop8.KitStore = S
if S.installed then return S end
S.installed = true

local MAX_SLOTS = 700
local function log(text)
    if CoD.Coop8.log then pcall(CoD.Coop8.log, "KITSTORE:" .. text)
    else pcall(Engine.Exec, 0, "coop8log_KITSTORE:" .. string.gsub(text, "%s", "_")) end
end
local function dv(name)
    local ok, v = pcall(Engine.DvarString, nil, name)
    return ok and type(v) == "string" and v or ""
end
local function run(cmd)
    local ok, c = pcall(Engine.GetPrimaryController)
    pcall(Engine.Exec, ok and type(c) == "number" and c or 0, cmd)
end

local function write(name, value)
    run('seta ' .. name .. ' "' .. value .. '"')
    if Engine.SetDvar then pcall(Engine.SetDvar, name, value) end
end
local function slotName(i) return string.format("viii_ks_%03d", i) end

local slots, free, used = {}, {}, 0
local pending, order = {}, {}
local seq = 0
S.ready, S.off = false, false
S.values = {}
local waiting = {}

local function split(entry)
    local letter, id, value = string.match(entry, "^([a-z])%.([A-Za-z0-9_]+)=([A-Za-z0-9_%+%-%.]+)$")
    if letter then return letter .. "." .. id, letter, id, value end
end

local function index()
    slots, free, S.values = {}, {}, {}
    used = math.min(tonumber(dv("viii_ks_count")) or 0, MAX_SLOTS)
    for i = 0, used - 1 do
        local key, _, _, value = split(dv(slotName(i)))
        if key then slots[key] = i; S.values[key] = value else free[#free + 1] = i end
    end
    seq = tonumber(string.match(dv("viii_ks_seq"), "%d+") or "") or 0
end
local function put(key, value)
    local i = slots[key]
    if i and S.values[key] == value then return false end
    S.values[key] = value ~= "" and value or nil
    if value == "" then
        if not i then return false end
        run('modvar ' .. slotName(i) .. ' "-"')
        slots[key] = nil; free[#free + 1] = i
        return true
    end
    if not i then
        i = table.remove(free)
        if not i then
            if used >= MAX_SLOTS then log("full"); return false end
            i = used; used = used + 1
        end
        slots[key] = i
    end
    run('modvar ' .. slotName(i) .. ' "' .. key .. "=" .. value .. '"')
    return true
end
local function changed()
    seq = seq + 1
    run('modvar viii_ks_count "' .. used .. '"')
    run('modvar viii_ks_seq "n' .. seq .. '"')
end

function S.setAll(list)
    local any = false
    for _, e in ipairs(list) do
        local key, value = e[1], tostring(e[2] or "")
        if type(key) == "string" and string.match(key, "^[a-z]%.[A-Za-z0-9_]+$") and #key <= 66
            and (value == "" or string.match(value, "^[A-Za-z0-9_%+%-%.]+$")) and #key + #value < 239 then
            if S.ready then
                if put(key, value) then any = true end
            else
                if pending[key] == nil then order[#order + 1] = key end
                pending[key] = value
                S.values[key] = value ~= "" and value or nil
            end
        end
    end
    if any then changed() end
end
function S.set(key, value) S.setAll({ { key, value } }) end

function S.save(id, value, stock)
    if type(id) ~= "string" or not string.match(id, "^[A-Za-z0-9_]+$") then return end
    value = type(value) == "string" and value or ""
    if value ~= "" and not string.match(value, "^%d+[A-Za-z0-9_%+]*$") then return end
    S.set((stock and "b." or "k.") .. id, value)
end

function S.whenReady(fn)
    if S.ready or S.off then pcall(fn) else waiting[#waiting + 1] = fn end
end
local function tell()
    local list = waiting
    waiting = {}
    for _, fn in ipairs(list) do pcall(fn) end
end

local function busy()
    local f = Engine.IsWaitingForDatabase
    if type(f) == "function" then local ok, v = pcall(f); if ok and v == true then return true end end
    f = Engine.IsCommonFastFileLoaded
    if type(f) == "function" then local ok, v = pcall(f); if ok and v == false then return true end end
    return false
end

local TICK = 100
local timer
local step, calm, waited, files, prefix, tries, at, stockIds, count, kept
local function finish(off, why)
    S.off = off
    if timer then timer:close(); timer = nil end
    log(why)
    tell()
end
local steps = {}
function steps.idle()
    if dv("viii_ks_ready") == "1" then
        index(); S.ready = true
        return finish(false, "again_" .. used)
    end
    if calm < 20000 then return end
    local mod = string.gsub(string.gsub(string.lower(dv("fs_game")), "\\", "/"), "^mods/", "")
    prefix = tries % 2 == 0 and "" or ("mods/" .. mod .. "/")
    run('exec "' .. prefix .. 'viii_kits_0.cfg"')
    tries, waited, step = tries + 1, 0, "first"
end
function steps.first()
    if dv("viii_ks_f0") == "1" then
        files = math.min(tonumber(dv("viii_ks_files")) or 1, 64)
        for i = 1, files - 1 do run('exec "' .. prefix .. 'viii_kits_' .. i .. '.cfg"') end
        waited, step = 0, "rest"
    elseif waited >= 1000 then
        if tries >= 4 then return finish(true, "no_helper_support") end
        step = "idle"
    end
end
function steps.rest()
    for i = 0, files - 1 do
        if dv("viii_ks_f" .. i) ~= "1" then

            if waited >= 10000 then finish(true, "FAIL_file_" .. i .. "_of_" .. files .. "_did_not_load") end
            return
        end
    end
    index()
    at, count, kept, stockIds, step = 0, 0, 0, {}, "copy"
end
function steps.copy()
    for _ = 1, 40 do
        if at >= used then
            if #stockIds > 0 then
                local list, seen = {}, {}
                for v in string.gmatch(dv("coop8kit_stocklist") .. " " .. table.concat(stockIds, " "), "[A-Za-z0-9_]+") do
                    if not seen[v] then seen[v] = true; list[#list + 1] = v end
                end
                write('coop8kit_stocklist', table.concat(list, " "))
            end
            step = "done"
            return
        end
        local key, letter, id, value = split(dv(slotName(at)))
        at = at + 1
        if key and (letter == "k" or letter == "b") and pending[key] == nil then
            write('coop8kit_' .. id, value)
            count = count + 1
            if letter == "b" then stockIds[#stockIds + 1] = id end
        end
    end
end
function steps.done()
    run('modvar viii_ks_ready "1"')
    S.ready = true
    local any = false
    for _, key in ipairs(order) do if put(key, pending[key]) then any = true end end
    local early = #order
    pending, order = {}, {}
    if any then changed() end
    finish(false, "loaded_" .. count .. "_kits_of_" .. used .. "_entries_files_" .. files .. "_changed_before_" .. early)
end
function S.start()
    if timer or S.ready or S.off or not (LUI and LUI.UITimer and LUI.primaryRoot) then return end
    step, calm, waited, tries = "idle", 0, 0, 0
    timer = LUI.UITimer.newElementTimer(TICK, false, function()
        if busy() then calm = 0; return end
        calm, waited = calm + TICK, waited + TICK
        local ok, err = pcall(steps[step])
        if not ok then finish(true, "error_" .. tostring(err)) end
    end)
    LUI.primaryRoot:addElement(timer)
end
S.start()
return S
