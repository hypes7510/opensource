CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
local B = {}
CoD.Coop8.LoadingBar = B

function B.diag(message)
    if not (Engine and type(Engine.Exec) == "function") then return end
    local line = string.gsub(tostring(message), "[^%w%.%-:=]", "_")
    pcall(Engine.Exec, 0, "coop8log_LOADING:" .. string.sub(line, 1, 180))
end
local diag = B.diag

function B.passive(element)
    if element.makeNotFocusable then element:makeNotFocusable() end
    if element.setMouseDisabled then element:setMouseDisabled(true) end
    if element.setHandleMouse then element:setHandleMouse(false) end
end
local passive = B.passive

function B.engineBoolean(name)
    if not (Engine and type(Engine[name]) == "function") then return nil end
    local ok, value = pcall(Engine[name])
    if not ok then return nil end
    if value == true or value == 1 then return true end
    if value == false or value == 0 then return false end
    return nil
end

function B.dvarNumber(name, default)
    local text = nil
    for _, read in ipairs({
        function() return Engine.DvarString(nil, name) end,
        function() return Dvar[name]:get() end,
    }) do
        local ok, value = pcall(read)
        if ok and value ~= nil and tostring(value) ~= "" then text = tostring(value) break end
    end
    return tonumber(text or "") or default
end

function B.progressModel(controller)
    if not (Engine and Engine.GetModelForController and Engine.GetModel) then return nil end
    local ok, model = pcall(function()
        return Engine.GetModel(Engine.GetModelForController(controller),
            "LoadingScreenInfo.LoadingScreenTeamInfo.loadedFraction")
    end)
    return ok and model or nil
end

function B.readProgress(model)
    if not (model and Engine.GetModelValue) then return nil end
    local ok, value = pcall(Engine.GetModelValue, model)
    if ok and type(value) == "number" and value >= 0 and value <= 1 then return value end
    return nil
end

function B.addBar(menu, controller, map)
    local bar = LUI.UIElement.new()
    bar.id = "coop8MovieProgress"
    bar:setLeftRight(false, false, -470, 470)
    bar:setTopBottom(false, true, -58, -52)
    passive(bar)
    local track = LUI.UIImage.new()
    track:setLeftRight(true, true, 0, 0)
    track:setTopBottom(true, true, 0, 0)
    track:setRGB(0.05, 0.05, 0.05)
    track:setAlpha(0.7)
    passive(track)
    bar:addElement(track)
    local fill = LUI.UIImage.new()
    fill:setLeftRight(true, true, 0, 0)
    fill:setTopBottom(true, true, 0, 0)
    fill:setRGB(0.24, 0.82, 0.42)
    fill:setMaterial(LUI.UIImage.GetCachedMaterial("uie_wipe"))
    for index = 1, 3 do fill:setShaderVector(index, 0, 0, 0, 0) end
    fill:setShaderVector(2, 1, 0, 0, 0)
    fill:setShaderVector(0, 0, 0, 0, 0)
    passive(fill)
    bar:addElement(fill)
    local label = LUI.UIText.new()
    label:setLeftRight(true, true, 0, 0)
    label:setTopBottom(false, false, -30, -10)
    if CoD.fonts and CoD.fonts.Default then label:setFont(CoD.fonts.Default) end
    label:setRGB(0.88, 0.95, 0.90)
    label:setText("LOADING MAP...")
    passive(label)
    bar:addElement(label)
    local loadDvar = "coop8_loadms_" .. tostring(map)
    local okEst, est = pcall(Engine.DvarInt, nil, loadDvar)
    if not okEst or type(est) ~= "number" or est < 10000 or est > 900000 then est = 60000 end

    local start = Engine.milliseconds()
    local real = nil
    local function animateTo(name, target, ms)
        pcall(function()
            fill:beginAnimation(name, ms)
            fill:setShaderVector(0, target, 0, 0, 0)
        end)
    end
    fill:registerEventHandler("transition_complete_coop8_fill_a", function()
        if not bar.isReady and not real then animateTo("coop8_fill_b", 0.95, est * 2) end
    end)
    menu:addElement(bar)
    animateTo("coop8_fill_a", 0.8, est)
    local shown = 0.8

    local nextLog = 0.1
    if bar.subscribeToGlobalModel and controller then
        pcall(bar.subscribeToGlobalModel, bar, controller, "LoadingScreenTeamInfo", "loadedFraction", function(model)
            if bar.isReady then return end
            local frac = model and B.readProgress(model) or B.readProgress(B.progressModel(controller))
            if not frac or frac <= 0 or frac >= 1 or (real and frac <= real) then return end
            if not real then diag("bar real progress map=" .. tostring(map) .. " first=" .. string.format("%.2f", frac)) end
            real = frac
            shown = frac
            animateTo("coop8_fill_real", frac * 0.98, 250)
            if frac >= nextLog then
                nextLog = math.floor(frac * 10 + 1) / 10
                diag("bar progress " .. string.format("%.1f", frac) .. " ms=" .. (Engine.milliseconds() - start))
            end
        end)
    end

    bar.ready = function()
        if bar.isReady then return end
        bar.isReady = true
        animateTo("coop8_fill_ready", 1, 250)
        label:setText("READY")
        local ms = Engine.milliseconds() - start
        if Engine.Exec then pcall(Engine.Exec, 0, "seta " .. loadDvar .. " " .. ms) end
        pcall(Engine.SetDvar, loadDvar, ms)
        diag("bar ready map=" .. tostring(map) .. " loadms=" .. ms .. " estimate=" .. est
            .. " shown=" .. string.format("%.2f", shown))
    end
    diag("bar shown map=" .. tostring(map) .. " estimate=" .. est)
    return bar
end

local function addSkipPrompt(menu)
    if menu.coop8SkipPrompt or not (CoD.ButtonPrompt and CoD.ButtonPrompt.new) then return end
    local prompt = CoD.ButtonPrompt.new("primary", Engine.Localize("PLATFORM_SKIP"), menu, "loading_startplay")
    prompt:setLeftRight(false, false, -120, 120)
    prompt:setTopBottom(false, true, -44, -20)
    menu:addElement(prompt)
    menu.coop8SkipPrompt = prompt
    diag("skip prompt shown")
end

local SKIP_DELAY_MS = 2500

function B.skipIntroNow(map)
    local playing = B.engineBoolean("IsCinematicPlaying")
    pcall(Engine.Stop3DCinematic, 0)
    local host = false
    if Engine.IsLobbyHost and Enum and Enum.LobbyType then
        local okHost, value = pcall(Engine.IsLobbyHost, Enum.LobbyType.LOBBY_TYPE_GAME)
        host = okHost and value == true
    end
    if host and Engine.SetLoadingMovieSkippedState then
        pcall(Engine.SetLoadingMovieSkippedState, true)
    end
    diag("intro movie skipped map=" .. tostring(map) .. " playing=" .. tostring(playing) .. " host=" .. tostring(host))
    return playing
end
CoD.Coop8.skipIntroNow = B.skipIntroNow

function B.onLevelLoaded(menu, map, autoSkip, controller)
    local stockHandler = menu.m_eventHandlers and menu.m_eventHandlers["loading_displaycontinue"]
    if not stockHandler then diag("no movie skip handler map=" .. map) return end
    local t0, readyAt = Engine.milliseconds(), nil
    local function continueNow(self, ctl)
        if self.coop8IntroSkipDone then return end
        self.coop8IntroSkipDone = true

        if B.skipIntroNow(map) == true then return end
        local okPlay, errPlay = pcall(function()
            self:processEvent({ name = "loading_startplay", controller = ctl })
        end)
        diag("auto continue map=" .. map .. " ok=" .. tostring(okPlay) .. " err=" .. tostring(errPlay))
    end
    local function ready(self, event, via)
        if self.coop8LevelLoaded then return end
        self.coop8LevelLoaded = true
        readyAt = Engine.milliseconds()
        local okStock, errStock = pcall(stockHandler, self, event or { controller = controller or 0 })
        if not okStock then diag("stock continue handler failed=" .. tostring(errStock)) end
        if self.coop8MovieBar and self.coop8MovieBar.ready then pcall(self.coop8MovieBar.ready) end
        if self.continueButton then pcall(self.continueButton.setAlpha, self.continueButton, 0) end
        local okPrompt, errPrompt = pcall(addSkipPrompt, self)
        if not okPrompt then diag("skip prompt failed=" .. tostring(errPrompt)) end
        diag("level ready map=" .. map .. " via=" .. via .. " ms=" .. (readyAt - t0)
            .. " movie=" .. tostring(B.engineBoolean("IsCinematicPlaying")))

        if not (autoSkip or self.coop8OwnLoop) or self.coop8IntroSkipPending then return end
        self.coop8IntroSkipPending = true
        local intro = CoD.Coop8.LoadingIntro
        self.coop8SkipDelay = intro and intro.skipDelay(map, SKIP_DELAY_MS) or SKIP_DELAY_MS
        diag("intro skip pending map=" .. map .. " delay=" .. self.coop8SkipDelay)
        local ctl = (event and event.controller) or controller or 0

        pcall(function()
            self:addElement(LUI.UITimer.newElementTimer(self.coop8SkipDelay, true, function() continueNow(self, ctl) end))
        end)
    end
    menu:registerEventHandler("loading_displaycontinue", function(self, event) ready(self, event, "event") end)
    if menu.subscribeToGlobalModel and controller then
        local logStep = -1
        pcall(menu.subscribeToGlobalModel, menu, controller, "LoadingScreenTeamInfo", "loadedFraction", function(model)
            local frac = model and B.readProgress(model) or B.readProgress(B.progressModel(controller))
            local step = frac and math.floor(frac * 10) or -1
            if step > logStep then
                logStep = step
                diag("loaded fraction=" .. string.format("%.2f", frac) .. " ms=" .. (Engine.milliseconds() - t0)
                    .. " ig=" .. tostring(B.engineBoolean("IsInGame")))
            end
            if menu.coop8IntroSkipDone then return end

            if not menu.coop8LevelLoaded then
                if frac == 1 then ready(menu, nil, "fraction") end
            elseif menu.coop8IntroSkipPending and readyAt and Engine.milliseconds() - readyAt >= (menu.coop8SkipDelay or SKIP_DELAY_MS) then
                continueNow(menu, controller)
            end
        end)
    end
    diag("level-loaded hook map=" .. map .. " autoSkip=" .. tostring(autoSkip))
end

return B
