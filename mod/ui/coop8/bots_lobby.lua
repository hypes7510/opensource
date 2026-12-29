CoD.Coop8 = CoD.Coop8 or {}
local B = CoD.Coop8.BotsLobby or {}
CoD.Coop8.BotsLobby = B
if B.installed then return B end
local U = CoD.LobbyUtility
if not U or type(U.UpdateLobbyList) ~= "function" then return B end
B.installed = true
B.POLL = 500

local function log(text)
    if CoD.Coop8.log then pcall(CoD.Coop8.log, "BOTS_LOBBY:" .. text) end
end

function B.wanted()
    local ok, text = pcall(Engine.DvarString, nil, "coop8_bots")
    local n = ok and tonumber(text or "") or 0
    return math.max(0, math.min(17, math.floor(n)))
end

function B.hosting()
    local ok, yes = pcall(function()
        local T = Enum.LobbyType.LOBBY_TYPE_GAME
        return Engine.IsZombiesGame() and Engine.IsLobbyActive(T) and Engine.IsLobbyHost(T)
    end)
    return ok and yes == true
end

function B.count(players, max)
    if not B.hosting() then return 0 end
    local free = max - players
    local ok, live = pcall(function()
        return Engine.GetLobbyNetworkMode() == Enum.LobbyNetworkMode.LOBBY_NETWORKMODE_LIVE
    end)
    if ok and live then free = free - 1 end
    return math.max(0, math.min(B.wanted(), free))
end

local function model(parent, name) return Engine.CreateModel(parent, name) end
local function set(parent, name, value) Engine.SetModelValue(model(parent, name), value) end

B.MAX_ROWS = 4

function B.backing(list)
    local ok, id = pcall(function() return Engine.GetModelValue(Engine.GetModel(list, "1.backgroundId")) end)
    id = ok and tonumber(id) or nil
    if id and id > 0 then return id end
    return 1
end

function B.gums(list)
    local gums = {}
    for n = 1, 5 do
        for _, field in ipairs({ "itemIndex", "remaining" }) do
            local key = "bgb" .. n .. "." .. field
            local ok, value = pcall(function() return Engine.GetModelValue(Engine.GetModel(list, "1." .. key)) end)
            gums[key] = (ok and tonumber(value)) or 0
        end
    end
    return gums
end

function B.rank(list)
    local rank = {}
    for _, field in ipairs({ "rankShown", "rank", "rankIcon", "rankString" }) do
        local ok, value = pcall(function() return Engine.GetModelValue(Engine.GetModel(list, "1." .. field)) end)
        if ok and value ~= nil then rank[field] = value end
    end
    return rank
end

function B.row(list, slot, index, label, backing, gums, rank)
    local row = model(list, tostring(slot))
    local name = label or ("BOT " .. index)
    local zero = { "lobbyID", "rankShown", "arenaPoints", "arenaSkill", "arenaVariance", "score", "backgroundId", "isHost",
        "isLeader", "isLocal", "controllerNum", "isStarterPack", "isJoinable", "isMemberLeader", "isMember", "isReady",
        "team", "teamSwitch", "voipStatus" }
    for _, field in ipairs(zero) do set(row, field, 0) end
    set(row, "backgroundId", backing or 1)
    for key, value in pairs(gums or {}) do set(row, key, value) end
    set(row, "xuid", Engine.DefaultID64Value())
    set(row, "gamertag", name)
    set(row, "clanTagAndGamertag", name)
    set(row, "clantag", "")
    set(row, "rank", "")
    set(row, "rankIcon", "blacktransparent")
    set(row, "rankString", "")
    for key, value in pairs(rank or {}) do set(row, key, value) end
    set(row, "activity", Enum.PresenceActivity.PRESENCE_ACTIVITY_MENU_INLOBBY)
    set(row, "isPartyMember", false)
    set(row, "isPartyMemberTopOrMiddle", false)
    set(row, "isOtherMember", false)
    set(row, "isOtherMemberTopOrMiddle", false)
    set(row, "validClient", true)
end

function B.append()
    local root = model(Engine.GetGlobalModel(), "lobbyRoot")
    local info = model(root, "lobbyList")
    local players = tonumber(Engine.GetModelValue(model(info, "playerCount"))) or 0
    local max = tonumber(Engine.GetModelValue(model(info, "maxPlayers"))) or 0
    local bots = B.count(players, max)
    if bots ~= B.shown then
        B.shown = bots
        log("rows_" .. bots .. ":players_" .. players .. ":max_" .. max)
    end
    if bots == 0 then return end
    local list = model(root, "clientList")
    local backing = B.backing(list)
    local gums = B.gums(list)
    local rank = B.rank(list)
    local rows = bots
    if bots > B.MAX_ROWS then
        rows = B.MAX_ROWS + 1
        for i = 1, B.MAX_ROWS do B.row(list, players + i, i, nil, backing, gums, rank) end
        B.row(list, players + rows, rows, "+" .. (bots - B.MAX_ROWS) .. " BOTS", backing, gums, rank)
    else
        for i = 1, bots do B.row(list, players + i, i, nil, backing, gums, rank) end
    end
    set(info, "playerCount", players + bots)
    set(list, "count", players + rows)
end

function B.poll()
    local key = B.wanted()
    if key == B.lastWanted then return end
    B.lastWanted = key
    local root = Engine.GetModel(Engine.GetGlobalModel(), "lobbyRoot")
    local update = root and Engine.GetModel(root, "gameClient.update")
    if update then Engine.ForceNotifyModelSubscriptions(update) end
end

local stockUpdate = U.UpdateLobbyList
U.UpdateLobbyList = function(element, ...)
    local result = stockUpdate(element, ...)
    local ok, err = pcall(B.append)
    if not ok and not B.failed then B.failed = true log("error:" .. tostring(err)) end
    if element and element.addElement and not element.coop8BotsTimer then
        pcall(function()
            B.lastWanted = B.wanted()
            element.coop8BotsTimer = LUI.UITimer.newElementTimer(B.POLL, false, function() pcall(B.poll) end)
            element:addElement(element.coop8BotsTimer)
        end)
    end
    return result
end

local function isBotRow(element, controller)
    local ok, name = pcall(function() return Engine.GetModelValue(element:getModel(controller, "gamertag")) end)
    if not ok or not (string.match(tostring(name), "^BOT %d+$") or string.match(tostring(name), "^%+%d+ BOTS$")) then return false end
    local okId, same = pcall(function()
        return Engine.UInt64ToString(Engine.GetModelValue(element:getModel(controller, "xuid"))) == Engine.UInt64ToString(Engine.DefaultID64Value())
    end)
    return okId and same
end
local stockSelect, stockOverlay, stockProfile = SetSelectedFriendXUID, OpenOverlay, OpenPlatformProfile
if type(stockSelect) == "function" and type(stockOverlay) == "function" then
    SetSelectedFriendXUID = function(menu, element, controller, ...)
        B.botSelected = element ~= nil and isBotRow(element, controller)
        if B.botSelected then return end
        return stockSelect(menu, element, controller, ...)
    end
    OpenOverlay = function(menu, name, ...)
        if B.botSelected and name == "Social_PlayerDetailsPopup" then B.botSelected = false return end
        return stockOverlay(menu, name, ...)
    end
    if type(stockProfile) == "function" then
        OpenPlatformProfile = function(...)
            if B.botSelected then B.botSelected = false return end
            return stockProfile(...)
        end
    end
end
log("ready")
return B
