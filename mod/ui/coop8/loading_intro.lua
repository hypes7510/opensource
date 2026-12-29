CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
local B = CoD.Coop8.LoadingBar
if not B then return end
local I = CoD.Coop8.LoadingIntro or {}
CoD.Coop8.LoadingIntro = I
I.lengthMs = { zm_pentagon = 94000 }
local GRACE_MS = 15000

function I.playMovieSound(movie, fromSec)
    I.stopMovieSound()
    if B.dvarNumber("coop8_movie_sound", 1) == 0 or type(Engine.PlaySound) ~= "function" then return end
    local alias = I.syncAlias(movie, fromSec or 0)
    local ok, err = pcall(Engine.PlaySound, alias)
    I.soundAlias = ok and alias or nil
    B.diag("movie sound play=" .. alias .. " ok=" .. tostring(ok) .. (ok and "" or " err=" .. tostring(err)))
end

function I.stopMovieSound()
    if I.soundAlias and type(Engine.StopSound) == "function" then
        pcall(Engine.StopSound, I.soundAlias)
        B.diag("movie sound stop=" .. I.soundAlias)
    end
    I.soundAlias = nil
end

I.STEP_S, I.LAST_S, I.TICK_MS = 5, 85, 20
function I.syncAlias(movie, sec)
    if sec <= 0 then return "bik_" .. movie end
    return string.format("bik_%s_t%02d", movie, sec)
end

function I.nextMark(elapsedMs)
    local sec = math.ceil((elapsedMs + 150) / (I.STEP_S * 1000)) * I.STEP_S
    if sec > I.LAST_S then return nil end
    return sec
end

local function hookMovieStart()
    local M = CoD.Coop8.LoadingMusic
    if not M or M.coop8IntroHooked or type(M.movieStarted) ~= "function" then return end
    M.coop8IntroHooked = true
    local stock = M.movieStarted
    M.movieStarted = function(...)
        if not I.movieAt then I.movieAt = Engine.milliseconds() end
        return stock(...)
    end
end

local function withSound(menu, map)
    if not menu then return menu end
    local movie = map .. "_load"
    I.movieAt, I.markSec, I.soundDone = nil, nil, false
    hookMovieStart()
    local close = menu.close
    if type(close) == "function" then
        menu.close = function(...) I.soundDone = true; I.stopMovieSound(); return close(...) end
    end
    if B.dvarNumber("coop8_movie_sound", 1) == 0 or not (LUI and LUI.UITimer and menu.addElement) then return menu end
    local timer
    local function tick()
        if I.soundDone then if timer then pcall(timer.close, timer) timer = nil end return end
        if not I.movieAt then return end
        local elapsed = Engine.milliseconds() - I.movieAt
        if not I.markSec then
            if B.engineBoolean("IsInGame") ~= true then return end
            I.markSec = I.nextMark(elapsed)
            B.diag("movie sound in game elapsed=" .. elapsed .. " mark=" .. tostring(I.markSec))
            if not I.markSec then I.soundDone = true return end
        end
        if elapsed >= I.markSec * 1000 then
            I.playMovieSound(movie, I.markSec)
            B.diag("movie sound synced late=" .. (elapsed - I.markSec * 1000))
            I.soundDone = true
        end
    end
    timer = LUI.UITimer.newElementTimer(I.TICK_MS, false, tick)
    menu:addElement(timer)
    return menu
end

function I.build(stock, controller, map)
    I.coop, I.startedAt, I.map = false, Engine.milliseconds(), map
    local real = Engine.GetLobbyClientCount
    if not I.lengthMs[map] or type(real) ~= "function" then return stock(controller) end
    local ok, count = pcall(real, Enum.LobbyType.LOBBY_TYPE_GAME)
    if not ok or type(count) ~= "number" then return stock(controller) end
    if count < 2 then return withSound(stock(controller), map) end
    if B.dvarNumber("coop8_coop_intro", 1) == 0 then return stock(controller) end
    Engine.GetLobbyClientCount = function() return 1 end
    local built, menu = pcall(stock, controller)
    Engine.GetLobbyClientCount = real
    if not built then
        B.diag("coop intro build failed=" .. tostring(menu))
        return stock(controller)
    end
    I.coop = menu ~= nil and menu.continueButton ~= nil
    B.diag("coop intro map=" .. map .. " clients=" .. count .. " movieMode=" .. tostring(I.coop))
    if I.coop then return withSound(menu, map) end
    return menu
end

function I.autoSkip(setting) return setting or I.coop == true end

function I.skipDelay(map, default)
    local length = I.lengthMs[map]
    if not length or I.map ~= map or not I.startedAt then return default end
    local left = length - (Engine.milliseconds() - I.startedAt)
    if left > 0 and left <= GRACE_MS then return math.max(default, left + 1000) end
    return default
end

return I
