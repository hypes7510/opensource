CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
local M = CoD.Coop8.EndMatchMovie or {}
CoD.Coop8.EndMatchMovie = M

local PENDING = "coop8_outro_pending"
local MOVIE = "viiiplay_outro"
local SCORE = "viiiplay_outro_score"
local MENU = "Coop8Outro"
local FRONT = "Coop8OutroFront"
local POLL_MS = 100
local HOLD_MAX_MS = 16500
local LEAVE_MS = 300
local PAN_FADE_MS = 500

local STOCK_WAIT_TICKS = 60
local LOBBY_WAIT_TICKS = 150
local SAFETY_TICKS = 600
local FRONT_MAX_MS = 17000
local LOGO_HALF = 195
local DISSOLVE_MS = 500

local function call(name, ...)
    if not (Engine and type(Engine[name]) == "function") then return nil end
    local ok, value = pcall(Engine[name], ...)
    if ok then return value end
    return nil
end

local rawExec = Engine and Engine.Exec
local function log(text)
    if not rawExec then return end
    local line = string.gsub("OUTRO:" .. tostring(text), "[^%w%.%-:=]", "_")
    pcall(rawExec, 0, "coop8log_" .. string.sub(line, 1, 200))
end
M.log = log

local function now() return call("milliseconds") or 0 end

local function dvar(name)
    local value = call("DvarString", nil, name)
    if type(value) == "string" then return value end
    return ""
end

local function setDvar(name, value)
    if call("SetDvar", name, value) == nil and rawExec then
        pcall(rawExec, 0, "set " .. name .. " " .. value)
    end
end

local function root()
    return LUI and (LUI.primaryRoot or (LUI.roots and LUI.roots.UIRootFull))
end

local function settingOn() return dvar("coop8_outro_movie") ~= "0" end
local function lobbyMode() return dvar("coop8_outro_overlap") ~= "0" end

local function solo()
    if not (Enum and Enum.LobbyType) then return false end
    local count = call("GetLobbyClientCount", Enum.LobbyType.LOBBY_TYPE_GAME)
    return type(count) == "number" and count <= 1
end

local function controllerOf()
    local c = call("GetPrimaryController")
    if type(c) ~= "number" then c = 0 end
    return c
end

local function cinematicPlaying() return call("IsCinematicPlaying") == true end

local function stopMovie(movie)
    if movie then pcall(movie.setupMoviePlayback, movie, "") end
end

local function stopScore()
    if M.scorePlaying then
        M.scorePlaying = false
        call("StopSound", SCORE)
    end
end

local function startScore()
    local len = call("GetSoundPlaybackTime", SCORE)
    log("score_len_" .. tostring(len))
    if type(len) ~= "number" or len <= 0 then return end
    call("StopSound", SCORE)
    call("PlaySound", SCORE)
    M.scorePlaying = true
end

local function fullImage(parent, r, g, b)
    local image = LUI.UIImage.new()
    image:setLeftRight(true, true, 0, 0)
    image:setTopBottom(true, true, 0, 0)
    if r then image:setRGB(r, g, b) end
    parent:addElement(image)
    return image
end

local function cinematicImage(parent)
    local image = LUI.UIImage.new()
    image:setLeftRight(false, false, -853, 853)
    image:setTopBottom(false, false, -360, 360)
    image:setImage(RegisterMaterial("cinematic_mp4"))
    parent:addElement(image)
    return image
end

LUI.createMenu[MENU] = function(controller)
    local self = CoD.Menu.NewForUIEditor(MENU)
    self:setOwner(controller)
    self:setLeftRight(true, true, 0, 0)
    self:setTopBottom(true, true, 0, 0)
    fullImage(self, 0, 0, 0)
    local logo = LUI.UIImage.new()
    logo:setLeftRight(false, false, -LOGO_HALF, LOGO_HALF)
    logo:setTopBottom(false, false, -LOGO_HALF, LOGO_HALF)
    pcall(function() logo:setImage(RegisterImage("coop8_logo")) end)
    logo:setAlpha(0)
    self:addElement(logo)
    local movie = LUI.UIImage.new()
    movie:setLeftRight(false, false, -853, 853)
    movie:setTopBottom(false, false, -360, 360)
    movie:setupMoviePlayback("")
    self:addElement(movie)
    self.coop8Movie = movie
    self:registerEventHandler("finished_movie_playback", function()
        if self.coop8Finished or self.coop8Closing then return true end
        self.coop8Finished = true
        self.coop8FinishedAt = now()
        pcall(logo.setAlpha, logo, 1)
        pcall(function()
            movie:beginAnimation("coop8_outro_dissolve", DISSOLVE_MS)
            movie:setAlpha(0)
        end)
        self:addElement(LUI.UITimer.newElementTimer(DISSOLVE_MS + 50, true, function() stopMovie(movie) end))
        log("movie_finished_ms" .. tostring(now() - (M.movieStartedAt or 0)))
        return true
    end)
    return self
end

local function showCover()
    local r = root()
    if not (r and LUI.createMenu and LUI.createMenu[MENU] and LUI.UITimer) then return nil end
    local controller = controllerOf()
    local ok, menu = pcall(LUI.createMenu[MENU], controller)
    if not (ok and menu) then
        log("create_failed_" .. tostring(menu))
        return nil
    end
    if menu.setPriority then pcall(menu.setPriority, menu, 100000) end
    if menu.makeNotFocusable then pcall(menu.makeNotFocusable, menu) end
    local baseClose = menu.close
    menu.close = function(self, ...)
        self.coop8Closing = true
        stopMovie(self.coop8Movie)
        stopScore()
        return baseClose(self, ...)
    end
    r:addElement(menu)
    pcall(menu.processEvent, menu, { name = "menu_opened", controller = controller })
    local movie = menu.coop8Movie
    menu:addElement(LUI.UITimer.newElementTimer(1, true, function()
        if menu.coop8Closing then return end
        local name = M.movieOverride or MOVIE
        if not pcall(movie.setupMoviePlayback, movie, name, false, false, "") then
            pcall(movie.setupMoviePlayback, movie, name)
        end
        M.movieStartedAt = now()
        log("movie_started_" .. name .. "_ms" .. tostring(M.movieStartedAt))
        if name == MOVIE then startScore() end
    end))
    return menu
end
M.showCover = showCover

local function gameEnded(controller)
    local bits = Enum and Enum.UIVisibilityBit
    if not (bits and bits.BIT_GAME_ENDED) then return false end
    local value = call("IsVisibilityBitSet", controller, bits.BIT_GAME_ENDED)
    return value == true or value == 1
end

function M.blackout(fadeMs)
    if M.black then return end
    local r = root()
    if not (r and LUI.UIImage) then return end
    pcall(function()
        local b = LUI.UIImage.new()
        b:setLeftRight(true, true, 0, 0)
        b:setTopBottom(true, true, 0, 0)
        b:setRGB(0, 0, 0)
        if b.setPriority then b:setPriority(200000) end
        if fadeMs and fadeMs > 0 then
            b:setAlpha(0)
            b:beginAnimation("coop8_blackout", fadeMs)
            b:setAlpha(1)
        end
        r:addElement(b)
        M.black = b
    end)
end

local function markExit(how)
    if M.exitMarked then return end
    M.exitMarked = true
    if not settingOn() then return end
    setDvar(PENDING, "1")
    log("exit_" .. tostring(how) .. "_" .. tostring(M.map) .. "_ms" .. tostring(now()))
end

local function startOutro(how)
    if M.cover then return M.cover end
    M.cover = showCover()
    log((M.cover and "outro_shown_" or "outro_failed_") .. how .. "_ms" .. tostring(now()))
    return M.cover
end

function M.holdDisconnect(release)
    if not startOutro("end_game") then return false end
    local started = now()
    local t
    t = LUI.UITimer.newElementTimer(POLL_MS, false, function()
        local c = M.cover
        local done = c and c.coop8Finished and now() - c.coop8FinishedAt >= DISSOLVE_MS + 100
        if done or now() - started >= HOLD_MAX_MS then
            pcall(t.close, t)
            M.releasing = true
            log("disconnect_released_after_ms" .. tostring(now() - started) .. "_finished=" .. tostring(done == true))
            pcall(release)
        end
    end)
    root():addElement(t)
    return true
end

local function wrapExitCalls()
    if M.wrapped or not Engine then return end
    M.wrapped = true
    local send = Engine.SendMenuResponse
    if type(send) == "function" then
        Engine.SendMenuResponse = function(controller, menu, response, ...)
            if response == "endround" then pcall(markExit, "endround") end
            return send(controller, menu, response, ...)
        end
    end
    local exec = Engine.Exec
    if type(exec) == "function" then
        M.rawDisconnect = function(controller) return exec(controller, "disconnect") end
        Engine.Exec = function(controller, command, ...)
            if type(command) == "string" and string.find(command, "^%s*disconnect")
                and not M.releasing then
                pcall(markExit, "disconnect")
                if settingOn() and root() then
                    if lobbyMode() and solo() then
                        setDvar(PENDING, "2")
                        M.blackout()
                        log("disconnect_now_solo_ms" .. tostring(now()))

                        local r0 = root()
                        if r0 then
                            M.releasing = true
                            r0:addElement(LUI.UITimer.newElementTimer(80, true, function() pcall(exec, controller, command) end))
                            return nil
                        end
                    else
                        local ok, held = pcall(M.holdDisconnect, function() exec(controller, command) end)
                        if ok and held then return nil end
                    end
                end
                M.releasing = true
            end
            return exec(controller, command, ...)
        end
    end
end

local EXIT_FALLBACK_MS = 6000
local CLIENT_FALLBACK_MS = 75000
local FADE_LEAD_MS = 800
local function signal(name)
    local r = root()
    if not (r and LUI.UIImage) then return end
    local ok, err = pcall(function()
        local s = LUI.UIImage.new()
        s:setLeftRight(true, false, 0, 1)
        s:setTopBottom(true, false, 0, 1)
        r:addElement(s)
        if not pcall(s.setupMoviePlayback, s, name, false, false, "") then
            s:setupMoviePlayback(name)
        end
        s:addElement(LUI.UITimer.newElementTimer(400, true, function()
            pcall(s.setupMoviePlayback, s, "")
            pcall(s.close, s)
        end))
    end)
    log("signal_" .. name .. "_ok=" .. tostring(ok) .. (ok and "" or "_" .. string.sub(tostring(err), 1, 60)))
end
M.signal = signal

local function exitWithPan(controller)
    setDvar(PENDING, "2")
    signal("viiiplay_exit_arm")
    local pan = tonumber(dvar("coop8_exit_pan_ms")) or 0
    local hostPan = pan > 0
    if pan > 60000 then pan = 60000 end
    local fadeAt = pan > FADE_LEAD_MS and pan - FADE_LEAD_MS or 0
    log("game_over_pan_ms" .. tostring(pan) .. "_from_host_gsc=" .. tostring(hostPan) .. "_solo=" .. tostring(solo()) .. "_music=" .. dvar("coop8_exit_music"))
    local started, went, fadedAt = now(), false, nil
    local t
    t = LUI.UITimer.newElementTimer(POLL_MS, false, function()
        local e = now() - started
        if hostPan then
            if e >= fadeAt and not fadedAt then
                if not M.black then M.blackout(PAN_FADE_MS) end
                fadedAt = now()
            end

            if not went and fadedAt and e >= pan and now() - fadedAt >= PAN_FADE_MS + 150 then
                went = true
                signal("viiiplay_exit_go")
                log("game_over_black_go_ms" .. tostring(now()))
            end
        end
        local limit = CLIENT_FALLBACK_MS
        if hostPan then limit = pan + EXIT_FALLBACK_MS end
        if e >= limit then
            pcall(t.close, t)
            if M.releasing or not M.rawDisconnect then return end
            M.releasing = true
            log("game_over_no_exitlevel_fallback_disconnect_ms" .. tostring(now()))
            pcall(M.rawDisconnect, controller)
        end
    end)
    root():addElement(t)
    return true
end

function M.installIngame()
    if M.ingameInstalled then return end
    local r = root()
    if not (r and LUI.UITimer and LUI.UITimer.newElementTimer) then return end
    M.ingameInstalled = true
    local map = call("GetCurrentMap")
    if type(map) ~= "string" or string.sub(map, 1, 3) ~= "zm_" then return end
    M.map = map
    if dvar(PENDING) ~= "" then setDvar(PENDING, "") end
    wrapExitCalls()
    local poll
    poll = LUI.UITimer.newElementTimer(POLL_MS, false, function()
        if M.cover then pcall(poll.close, poll); return end
        local controller = controllerOf()
        if not gameEnded(controller) then return end

        markExit("game_ended")
        pcall(poll.close, poll)
        if not settingOn() or M.releasing then return end
        if not (lobbyMode() and exitWithPan(controller)) then startOutro("game_ended") end
    end)
    r:addElement(poll)
end

local F = { stage = "none" }
M.front = F

LUI.createMenu[FRONT] = function(controller)
    local self = CoD.Menu.NewForUIEditor(FRONT)
    self:setOwner(controller)
    self:setLeftRight(true, true, 0, 0)
    self:setTopBottom(true, true, 0, 0)
    local black = fullImage(self, 0, 0, 0)
    local movie = cinematicImage(self)
    local opened, startedAt, closing = now(), nil, false
    F.menu = self

    local baseClose = self.close
    self.close = function(element, ...)
        if not closing then
            closing = true
            log("front_closed_from_outside_after_ms" .. tostring(now() - opened))
            pcall(Engine.Stop3DCinematic, 0)
            stopScore()
            if CoD.Coop8.startTheme then pcall(CoD.Coop8.startTheme) end
        end
        F.stage, F.menu = "done", nil
        return baseClose(element, ...)
    end
    local function finish(why)
        if closing then return end
        closing = true
        F.stage = "closing"
        log("front_done_" .. why .. "_after_ms" .. tostring(now() - opened))
        if why ~= "ended" then pcall(Engine.Stop3DCinematic, 0) end
        stopScore()
        pcall(function()
            black:beginAnimation("coop8_front_fade", DISSOLVE_MS); black:setAlpha(0)
            movie:beginAnimation("coop8_front_fade", DISSOLVE_MS); movie:setAlpha(0)
        end)

        local r = root()
        local once = LUI.UITimer.newElementTimer(DISSOLVE_MS + 50, true, function()
            local ok, err = pcall(GoBack, self, controller)
            if not ok then
                log("front_goback_failed_" .. string.sub(tostring(err), 1, 60))
                pcall(self.close, self)
            end
            F.stage = "done"
            if CoD.Coop8.startTheme then pcall(CoD.Coop8.startTheme) end
        end)
        if r then r:addElement(once) else pcall(GoBack, self, controller); F.stage = "done" end
    end
    local function skip(how)
        if startedAt and now() - startedAt > 400 then finish("skip_" .. how) end
        return true
    end
    F.skip = skip

    local catcher = LUI.UIElement.new()
    catcher:setLeftRight(true, true, 0, 0)
    catcher:setTopBottom(true, true, 0, 0)
    pcall(function() catcher:setMouseDisabled(false); catcher:setHandleMouse(true); catcher:setHandleMouseButton(true) end)
    catcher:registerEventHandler("leftmousedown", function() return skip("click") end)
    catcher:registerEventHandler("leftmouseup", function() return true end)
    self:addElement(catcher)
    local B = Enum.LUIButton
    for _, key in ipairs({ { B.LUI_KEY_XBA_PSCROSS, "ENTER" }, { B.LUI_KEY_XBB_PSCIRCLE, "ESCAPE" },
                           { B.LUI_KEY_XBX_PSSQUARE, "SPACE" }, { B.LUI_KEY_START, nil } }) do
        if key[1] ~= nil then
            pcall(self.AddButtonCallbackFunction, self, self, controller, key[1], key[2], function()
                skip("key")
                return true
            end, function() return false end, false)
        end
    end

    movie:setAlpha(0)
    local shown = false
    self:addElement(LUI.UITimer.newElementTimer(1, true, function()
        if closing then return end
        pcall(Engine.Stop3DCinematic, 0)
        local ok, err = pcall(Engine.StartLoadingCinematic, M.movieOverride or MOVIE)
        startedAt = now()
        F.stage, F.startedAt = "playing", startedAt
        startScore()
        log("front_movie_started_ok=" .. tostring(ok) .. "_err=" .. tostring(err))
    end))
    local t
    t = LUI.UITimer.newElementTimer(POLL_MS, false, function()
        if closing then pcall(t.close, t) return end
        if not startedAt then return end
        local elapsed = now() - startedAt
        if not shown and elapsed >= 250 then
            shown = true
            pcall(function() movie:beginAnimation("coop8_front_show", 150); movie:setAlpha(1) end)
        end
        if not cinematicPlaying() and elapsed > 1000 then finish("ended")
        elseif elapsed > FRONT_MAX_MS then finish("timeout") end
    end)
    self:addElement(t)
    return self
end

local function frontCover(r)
    local cover = LUI.UIElement.new()
    cover:setLeftRight(true, true, 0, 0)
    cover:setTopBottom(true, true, 0, 0)
    if cover.setPriority then pcall(cover.setPriority, cover, 100000) end
    fullImage(cover, 0, 0, 0)
    local own = cinematicImage(cover)
    own:setAlpha(0)
    pcall(function() cover:setMouseDisabled(false); cover:setHandleMouse(true); cover:setHandleMouseButton(true) end)
    r:addElement(cover)
    if CoD.Coop8.stopTheme then pcall(CoD.Coop8.stopTheme) end
    local opened, closed = now(), false
    local ownAt = nil
    local function close(why, theme)
        if closed then return end
        closed = true
        log("front_cover_closed_" .. why .. "_after_ms" .. tostring(now() - opened))
        cover:beginAnimation("coop8_front_cover", 200)
        cover:setAlpha(0)
        cover:addElement(LUI.UITimer.newElementTimer(260, true, function() pcall(cover.close, cover) end))
        if theme then
            F.stage = "done"
            stopScore()
            if CoD.Coop8.startTheme then pcall(CoD.Coop8.startTheme) end
        end
    end
    cover:registerEventHandler("leftmousedown", function()
        if ownAt and now() - ownAt > 400 then
            pcall(Engine.Stop3DCinematic, 0)
            close("skip_click", true)
        end
        return true
    end)
    cover:registerEventHandler("leftmouseup", function() return true end)
    F.stage = "cover"

    local ticks, quiet, lobbyTicks, openTick = 0, 0, 0, nil
    local t
    t = LUI.UITimer.newElementTimer(POLL_MS, false, function()
        if closed then pcall(t.close, t) return end
        ticks = ticks + 1
        local elapsed = now() - opened
        if ownAt then
            local e = now() - ownAt
            if e >= 250 and not cover.coop8OwnShown then
                cover.coop8OwnShown = true
                pcall(function() own:beginAnimation("coop8_own_show", 150); own:setAlpha(1) end)
            end
            if (not cinematicPlaying() and e > 1000) or e > FRONT_MAX_MS then close("own_ended", true) end
            return
        end
        if F.stage == "playing" or F.stage == "closing" or F.stage == "done" then
            close("overlay_up", false)
            return
        end
        if ticks > SAFETY_TICKS then close("safety", true) return end
        if cinematicPlaying() then quiet = 0 else quiet = quiet + 1 end
        if not (quiet >= 3 or ticks > STOCK_WAIT_TICKS) then return end
        local menu = M.lobbyMenu
        if menu then lobbyTicks = lobbyTicks + 1 end
        if menu and not openTick and lobbyTicks >= 5 and type(OpenOverlay) == "function" then
            openTick = ticks
            local ok, err = pcall(OpenOverlay, menu, FRONT, controllerOf())
            log("front_overlay_open_ok=" .. tostring(ok) .. "_err=" .. string.sub(tostring(err), 1, 60) .. "_ticks" .. ticks .. "_waited_ms" .. tostring(elapsed))
            if not ok then F.failed = true end
            return
        end

        if openTick and not F.failed and ticks - openTick > 25 then
            log("front_overlay_stuck")
            F.failed = true
            if F.menu then pcall(F.menu.close, F.menu) end
            F.stage = "cover"
        end
        if F.failed or (not openTick and ticks > LOBBY_WAIT_TICKS) then
            pcall(Engine.Stop3DCinematic, 0)
            if CoD.Coop8.stopTheme then pcall(CoD.Coop8.stopTheme) end
            local ok, err = pcall(Engine.StartLoadingCinematic, M.movieOverride or MOVIE)
            ownAt = now()
            F.stage = "own"
            startScore()
            log("front_cover_plays_ok=" .. tostring(ok) .. "_err=" .. tostring(err) .. "_waited_ms" .. tostring(elapsed))
        end
    end)
    cover:addElement(t)
    log("front_cover_shown_ms" .. tostring(opened) .. "_stock_cinematic=" .. tostring(cinematicPlaying()))
end

local function watchLobbyMenus()
    if M.lobbyWrapped or not (LUI and LUI.createMenu) then return end
    M.lobbyWrapped = true
    for _, name in ipairs({ "Lobby", "MainLobby" }) do
        local stock = LUI.createMenu[name]
        if type(stock) == "function" then
            LUI.createMenu[name] = function(...)
                local menu = stock(...)
                if menu and type(menu) ~= "function" then
                    M.lobbyMenu, M.lobbyMenuAt = menu, now()
                end
                return menu
            end
        end
    end
end

function M.installFrontend()
    if M.frontendInstalled then return end
    M.frontendInstalled = true
    local state = dvar(PENDING)
    if state == "" then return end
    setDvar(PENDING, "")
    local r = root()
    log("frontend_ms" .. tostring(now()) .. "_state=" .. state .. "_cinematic=" .. tostring(cinematicPlaying()))
    if state == "2" and settingOn() and r and LUI.UITimer and Engine.StartLoadingCinematic then
        pcall(require, "ui.uieditor.menus.Lobby.Lobby")
        watchLobbyMenus()
        local ok, err = pcall(frontCover, r)
        if ok then return end
        log("front_cover_failed_" .. tostring(err))
    end
    if r and LUI.UIImage then
        pcall(function()
            local flush = LUI.UIImage.new()
            r:addElement(flush)
            flush:setupMoviePlayback("")
            flush:close()
        end)
    end
    call("StopSound", SCORE)
    log("frontend_flushed")
end

return M
