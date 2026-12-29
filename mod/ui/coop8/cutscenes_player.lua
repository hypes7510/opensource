local C = CoD.Coop8 and CoD.Coop8.Cutscenes
if not C then return {} end
local log = C.log

local TICK_MS = 100
local CARD_TICKS = 15
local FIRST_TICKS = 2
local NOTICE_TICKS = 20
local SHOW_TICKS = 3
local HINT_TICKS = 60
local QUICK_END_MS = 1500
local GUARD_MS = 700

local function now()
    local ok, v = pcall(Engine.milliseconds)
    return ok and type(v) == "number" and v or 0
end

local function textLine(parent, size, r, g, b)
    local t = LUI.UIText.new()
    t:setLeftRight(false, false, -600, 600)
    pcall(t.setTTF, t, "fonts/UnitedSansSmCdMd.ttf")
    pcall(t.setAlignment, t, Enum.LUIAlignment.LUI_ALIGNMENT_CENTER)
    t:setRGB(r, g, b)
    t:setText("")
    t.coop8Size = size
    parent:addElement(t)
    return t
end

local function pad(controller)
    if type(IsGamepad) ~= "function" then return false end
    local ok, v = pcall(IsGamepad, controller)
    return ok and v == true
end

LUI.createMenu.Coop8CutscenePlayer = function(controller)
    local run = C.run or { list = {}, index = 1 }
    local self = CoD.Menu.NewForUIEditor("Coop8CutscenePlayer")
    self:setOwner(controller)
    self:setLeftRight(true, true, 0, 0)
    self:setTopBottom(true, true, 0, 0)
    self.disablePopupOpenCloseAnim = true
    self.disableBlur = true

    local black = LUI.UIImage.new()
    black:setLeftRight(true, true, 0, 0); black:setTopBottom(true, true, 0, 0)
    black:setRGB(0, 0, 0)
    self:addElement(black)
    local movie = LUI.UIImage.new()
    movie:setLeftRight(false, false, -640, 640); movie:setTopBottom(false, false, -360, 360)
    movie:setupMoviePlayback("")
    movie:setAlpha(0)
    self:addElement(movie)
    self.Movie = movie
    local title = textLine(self, 34, 1, 1, 1)
    title:setTopBottom(false, false, -30, 4)
    local small = textLine(self, 18, 1, 0.55, 0.12)
    small:setTopBottom(false, false, 14, 32)
    local hint = LUI.UIText.new()
    hint:setLeftRight(true, true, 0, -24); hint:setTopBottom(false, true, -34, -14)
    pcall(hint.setAlignment, hint, Enum.LUIAlignment.LUI_ALIGNMENT_RIGHT)
    hint:setRGB(0.7, 0.7, 0.7)
    local isPad = pad(controller)
    local stopKey, nextKey = isPad and "B" or "ESC", isPad and "A" or "SPACE"
    hint:setText(run.chain and (stopKey .. "  STOP ALL      " .. nextKey .. "  NEXT") or (stopKey .. "  STOP"))
    self:addElement(hint)

    local index = run.index or 1
    local state, ticks, startedAt, openedAt = "idle", 0, 0, now()
    local allTicks, attempt, shown, closing = 0, 1, false, false
    local total = #run.list

    local function entry() return run.list[index] end
    local function elapsed() return math.max(startedAt > 0 and now() - startedAt or 0, ticks * TICK_MS) end
    local function stopMovie()
        pcall(movie.setAlpha, movie, 0)
        pcall(movie.setupMoviePlayback, movie, "")
        local e = entry()
        if e and Engine.StopSound then pcall(Engine.StopSound, C.aliasOf(e)) end
    end
    local function setState(name) state, ticks = name, 0 end

    local function card()
        local e = entry()
        shown = false
        title:setText(string.upper(e.title))
        small:setText(run.chain and (index .. " / " .. total .. "     " .. (e.when or "")) or "")
        title:setAlpha(run.chain and 1 or 0)
        small:setAlpha(run.chain and 1 or 0)
        setState("card")
    end

    local function start(try)
        local e = entry()
        attempt = try

        local name = (try == 1 and e.alias) and (e.id .. ":" .. e.alias) or e.id
        startedAt = now()
        setState("playing")
        local ok, err = pcall(movie.setupMoviePlayback, movie, name, false, false, "")
        if not ok then ok, err = pcall(movie.setupMoviePlayback, movie, name) end
        log("play n=" .. index .. " of " .. total .. " " .. name .. " ok=" .. tostring(ok) .. (ok and "" or " err=" .. tostring(err)))
        return ok
    end

    local function finish(why)
        if closing then return end
        closing = true
        log("done " .. why .. " n=" .. index .. " of " .. total)
        stopMovie()
        setState("done")
        local function leave()
            local ok = pcall(GoBack, self, controller)
            if not ok then pcall(self.close, self) end
            if run.onDone then pcall(run.onDone, controller) end
        end
        local root = LUI.primaryRoot or (LUI.roots and LUI.roots.UIRootFull)
        if root and LUI.UITimer and LUI.UITimer.newElementTimer then
            root:addElement(LUI.UITimer.newElementTimer(1, true, leave))
        else
            leave()
        end
    end

    local function nextMovie(why)
        stopMovie()
        if not run.chain or index >= total then return finish(why) end
        index = index + 1
        card()
    end

    local function ended()
        local e, ms = entry(), elapsed()
        if ms < QUICK_END_MS and (e.secs or 0) >= 5 then

            if attempt == 1 and e.alias then setState("retry") return end
            log("missing " .. e.id .. " after=" .. ms)
            C.missing[e.id], C.missingChanged = true, true
            stopMovie()
            title:setText(string.upper(e.title)); title:setAlpha(1)
            small:setText("NOT ON THIS PC - SKIPPED"); small:setAlpha(1)
            setState("notice")
            return
        end
        if C.missing[e.id] then C.missing[e.id], C.missingChanged = nil, true end
        log("played " .. e.id .. " ms=" .. ms .. " length=" .. tostring(e.secs))
        nextMovie("ended")
    end

    self:registerEventHandler("finished_movie_playback", function()

        if state == "playing" and not closing then ended() end
        return true
    end)

    local timer = LUI.UITimer.newElementTimer(TICK_MS, false, function()
        if closing then return end
        ticks, allTicks = ticks + 1, allTicks + 1
        if allTicks == HINT_TICKS then pcall(hint.setAlpha, hint, 0) end
        if state == "card" then
            if ticks >= (run.chain and CARD_TICKS or FIRST_TICKS) then
                title:setAlpha(0); small:setAlpha(0)
                if not start(1) then
                    C.missing[entry().id], C.missingChanged = true, true
                    nextMovie("setup_failed")
                end
            end
        elseif state == "retry" then
            start(2)
        elseif state == "playing" then
            if not shown and ticks >= SHOW_TICKS then shown = true movie:setAlpha(1) end
            local e = entry()
            if elapsed() > (e.secs or 60) * 1300 + 20000 then
                log("watchdog " .. e.id .. " ms=" .. elapsed())
                nextMovie("watchdog")
            end
        elseif state == "notice" then
            if ticks >= NOTICE_TICKS then nextMovie("missing") end
        end
    end)
    self:addElement(timer)

    local function skip(how)
        if closing or math.max(now() - openedAt, allTicks * TICK_MS) < GUARD_MS then return true end
        log("skip " .. how .. " state=" .. state)
        nextMovie("skip")
        return true
    end

    local catcher = LUI.UIElement.new()
    catcher:setLeftRight(true, true, 0, 0); catcher:setTopBottom(true, true, 0, 0)
    pcall(function() catcher:setMouseDisabled(false); catcher:setHandleMouse(true); catcher:setHandleMouseButton(true) end)
    catcher:registerEventHandler("leftmousedown", function() return skip("click") end)
    catcher:registerEventHandler("leftmouseup", function() return true end)
    self:addElement(catcher)

    local B = Enum.LUIButton
    local function key(button, pc, fn)
        if button == nil then return end
        pcall(self.AddButtonCallbackFunction, self, self, controller, button, pc, fn, function() return false end, false)
    end
    key(B.LUI_KEY_XBB_PSCIRCLE, "ESCAPE", function() finish("stopped") return true end)
    key(B.LUI_KEY_XBA_PSCROSS, "ENTER", function() return skip("enter") end)
    key(B.LUI_KEY_XBX_PSSQUARE, "SPACE", function() return skip("space") end)

    local baseClose = self.close
    self.close = function(element, ...)
        if not closing then
            closing = true
            log("closed from outside n=" .. index)
            stopMovie()
        end
        if not element.coop8Closed then
            element.coop8Closed = true
            if CoD.Coop8.startTheme then pcall(CoD.Coop8.startTheme) end
        end
        return baseClose(element, ...)
    end

    if CoD.Coop8.stopTheme then pcall(CoD.Coop8.stopTheme) end
    if total == 0 then finish("empty") else card() end
    return self
end

return {}
