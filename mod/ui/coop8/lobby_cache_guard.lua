CoD.Coop8 = CoD.Coop8 or {}
local G = CoD.Coop8.CacheGuard or {}
CoD.Coop8.CacheGuard = G
if G.loaded then return G end
G.loaded = true
G.rejects, G.oks, G.seen, G.calls, G.whys, G.fns = 0, 0, {}, {}, {}, {}

local function str(v) local ok, s = pcall(tostring, v); if ok and type(s) == "string" then return s end return "tostring_err" end
local function clean(s) return (string.gsub(str(s), "[^%w%.%-:=]", "_")) end
local function log(text)
    if not CoD.Coop8.log then return end
    local s = str(text)

    if string.len(s) <= 188 then pcall(CoD.Coop8.log, "CACHE_GUARD:" .. s) return end
    local all = math.min(12, math.ceil(string.len(s) / 160))
    for n = 1, all do pcall(CoD.Coop8.log, "CACHE_GUARD:p" .. n .. "of" .. all .. ":" .. string.sub(s, (n - 1) * 160 + 1, n * 160)) end
end
G.log = log

function G.mode() return "on" end

local function mv(m, k)
    local ok, v = pcall(function() return Engine.GetModelValue(Engine.GetModel(m, k)) end)
    if ok then return v end
end

function G.rowXuid(element)
    local ok, x = pcall(function() return Engine.GetModelValue(Engine.GetModel(element:getModel(), "xuid")) end)
    if ok then return true, x end
    return false, x
end

function G.valid(x)
    if x == nil then return false, "nil" end
    local ok, v = pcall(Engine.XuidIsValid, x)
    if not ok then return false, "XuidIsValid_error:" .. tostring(v) end
    return (v and true or false), "XuidIsValid_" .. tostring(v)
end

function G.describe(element, x, why)
    local okS, s = pcall(Engine.UInt64ToString, x)
    local m
    pcall(function() m = element:getModel() end)
    local count
    pcall(function() count = Engine.GetModelValue(Engine.GetModel(Engine.GetGlobalModel(), "lobbyRoot.clientList.count")) end)
    local tb = "no_traceback"
    if debug and type(debug.traceback) == "function" then
        local okT, t = pcall(debug.traceback, "", 2)
        if okT then tb = t end
    end
    return "why=" .. clean(why) .. " type=" .. type(x) .. " tostring=" .. clean(x)
        .. " u64=" .. clean(okS and s or ("err:" .. tostring(s)))
        .. " gamertag=" .. clean(m and mv(m, "gamertag")) .. " validClient=" .. clean(m and mv(m, "validClient"))
        .. " count=" .. clean(count) .. " tb=" .. clean(tb)
end

local function wrap(name, stock)
    G[name] = stock
    local fn = function(self, element, controller, ...)
        G.calls[name] = (G.calls[name] or 0) + 1
        local okX, x = G.rowXuid(element)
        local good, why = false, nil
        if okX then good, why = G.valid(x) else why = "no_xuid:" .. str(x) end
        if good then
            local key = clean(select(2, pcall(Engine.UInt64ToString, x)))
            if not G.seen[key] and G.oks < 8 then G.seen[key] = true; G.oks = G.oks + 1; log("ok:" .. name .. ":" .. key) end
            local okC, err = pcall(stock, self, element, controller, ...)
            if okC then return end

            G.rejects = G.rejects + 1
            log("stock_error:" .. name .. ":" .. clean(err) .. " " .. G.describe(element, x, "valid_but_failed"))
            return
        end
        G.rejects = G.rejects + 1
        local d = G.describe(element, x, why)

        local wk = name .. ":" .. string.match(str(why), "^[^:]*")
        G.whys[wk] = (G.whys[wk] or 0) + 1
        if G.whys[wk] <= 4 then log("reject:on:" .. name .. ":" .. G.rejects .. " " .. d) end
    end
    G.fns[name] = fn
    return fn
end

function G.wrapped()
    return CacheLobbyMemberPlayerInfoDetails == G.fns.CacheLobbyMemberPlayerInfoDetails and UpdatePlayerInspection == G.fns.UpdatePlayerInspection
end

function G.install()
    if not G.CacheLobbyMemberPlayerInfoDetails and type(CacheLobbyMemberPlayerInfoDetails) == "function" then
        CacheLobbyMemberPlayerInfoDetails = wrap("CacheLobbyMemberPlayerInfoDetails", CacheLobbyMemberPlayerInfoDetails)
    end
    if not G.UpdatePlayerInspection and type(UpdatePlayerInspection) == "function" then
        UpdatePlayerInspection = wrap("UpdatePlayerInspection", UpdatePlayerInspection)
    end
    local a, b = G.CacheLobbyMemberPlayerInfoDetails ~= nil, G.UpdatePlayerInspection ~= nil
    if a and b then
        G.installed = true
        log("installed:mode_" .. G.mode())
        return true
    end
    if not G.missingLogged then G.missingLogged = true; log("missing:cache_" .. tostring(a) .. ":inspect_" .. tostring(b)) end
    return false
end

if not G.install() and LUI and LUI.UITimer and LUI.primaryRoot then
    local tries = 0
    local timer
    timer = LUI.UITimer.newElementTimer(500, false, function()
        tries = tries + 1
        if G.install() or tries >= 120 then
            if not G.installed then log("gave_up") end
            pcall(function() timer:close() end)
        end
    end)
    pcall(function() LUI.primaryRoot:addElement(timer) end)
end
return G
