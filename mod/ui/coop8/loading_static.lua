CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
pcall(require, "ui.coop8.loading_bar")
local B = CoD.Coop8.LoadingBar
if not B then return end
local diag, passive, engineBoolean = B.diag, B.passive, B.engineBoolean
pcall(require, "ui.coop8.loading_intro")
pcall(require, "ui.coop8.loading_music")
pcall(require, "ui.coop8.loading_wait")
local function music(menu, map, via, controller)
    local M = CoD.Coop8.LoadingMusic
    if M then pcall(M.start, menu, map, via, controller) end
end

require("ui.coop8.loading_art")
local function streamedArt(name) return type(name) == "string" and name:find("^img_viiiplay_ls_up_") ~= nil end

CoD.Coop8.loadingArtOwners = CoD.Coop8.loadingArtOwners or {}
function CoD.Coop8.clearLoadingArtwork()
    local pending = {}
    for element in pairs(CoD.Coop8.loadingArtOwners) do pending[#pending + 1] = element end
    for _, element in ipairs(pending) do
        element.coop8RetireReason = "gameplay HUD"
        pcall(element.close, element)
    end

    if CoD.Coop8.stopLoadingMusic then pcall(CoD.Coop8.stopLoadingMusic, "gameplay HUD") end
end

local function realImageName(name)
    return type(name) == "string" and name ~= "" and name ~= "black" and name ~= "$black"
end

local function mapTitle(map)
    if map == "zm_transit_1to1" then return "TranZit Remastered" end
    if type(MapNameToLocalizedMapName) == "function" then
        local ok, localized = pcall(MapNameToLocalizedMapName, map)
        if ok and type(localized) == "string" and localized ~= "" and localized ~= map then return localized end
    end
    return ""
end

local function addPicture(menu, map, imageName, opts)
    if menu.coop8LoadingArtwork then return menu.coop8LoadingArtwork end
    local art
    local ok, err = pcall(function()
        local texture = RegisterImage(imageName)
        if not texture then diag("picture unavailable image=" .. tostring(imageName)) return end
        art = LUI.UIElement.new()
        art.id = "coop8LoadingArtwork"
        art.coop8ImageName, art.coop8Gain = imageName, opts.gain
        art:setLeftRight(true, true, 0, 0)
        art:setTopBottom(true, true, 0, 0)
        passive(art)

        local streamed = streamedArt(imageName) and LUI.UIStreamedImage ~= nil
        local image = streamed and LUI.UIStreamedImage.new() or LUI.UIImage.new()
        image:setLeftRight(true, true, 0, 0)
        image:setTopBottom(true, true, 0, 0)
        if streamed and LUI.UIImage.GetCachedMaterial then image:setMaterial(LUI.UIImage.GetCachedMaterial("ui_normal")) end
        image:setImage(texture)
        passive(image)
        art:addElement(image)
        art.coop8Image = image

        if opts.gain and LUI.UIImage.GetCachedMaterial then
            local material = LUI.UIImage.GetCachedMaterial("ui_add")
            if material then
                local gain = LUI.UIImage.new()
                gain:setLeftRight(true, true, 0, 0)
                gain:setTopBottom(true, true, 0, 0)
                gain:setImage(texture)
                gain:setMaterial(material)
                gain:setAlpha(0.10)
                passive(gain)
                art:addElement(gain)
            end
        end
        if opts.name then
            local name = LUI.UIText.new()
            name:setLeftRight(false, false, -470, 470)
            name:setTopBottom(false, true, -112, -82)
            if CoD.fonts and CoD.fonts.Default then name:setFont(CoD.fonts.Default) end
            name:setRGB(0.88, 0.95, 0.90)
            name:setText(mapTitle(map))
            passive(name)
            art:addElement(name)
        end
        local stockClose = art.close
        art.close = function(self)
            if self.coop8Closed then return end
            self.coop8Closed = true
            if menu.coop8LoadingArtwork == self then menu.coop8LoadingArtwork = nil end
            CoD.Coop8.loadingArtOwners[self] = nil
            diag("picture retired map=" .. map .. " reason=" .. tostring(self.coop8RetireReason or "loading menu closed"))
            return stockClose(self)
        end
        local anchor = nil
        if opts.under and menu.mapImage and menu.mapImage.getParent and menu.mapImage:getParent() == menu then

            art:setLeftRight(false, false, -640, 640)
            art:setTopBottom(false, false, -360, 360)
            anchor = menu.mapImage
        end
        for _, key in ipairs(anchor and {} or { "mapNameLabel", "loadingBarContainer" }) do
            local candidate = menu[key]
            if candidate and candidate.getParent and candidate:getParent() == menu then anchor = candidate break end
        end
        if anchor then art:addElementBefore(anchor) else menu:addElement(art) end
        menu.coop8LoadingArtwork = art
        CoD.Coop8.loadingArtOwners[art] = true
        diag("picture shown map=" .. map .. " image=" .. tostring(imageName) .. " anchored=" .. tostring(anchor ~= nil))
    end)
    if not ok then
        if art then pcall(art.close, art) end
        art = nil
        diag("picture failed map=" .. map .. " error=" .. tostring(err))
    end
    return art
end

pcall(require, "ui.coop8.loading_scene")
local function addLoop(menu, map)
    local scene = CoD.Coop8.LoadingScene
    if not (scene and scene.add) then return false end
    local ok, running = pcall(scene.add, menu, menu.coop8LoadingArtwork, map)
    return ok and running == true
end

local function stockImage(map)
    if not CoD.GetMapValue then return nil end
    local ok, value = pcall(CoD.GetMapValue, map, "loadingImage", "black")
    if ok and realImageName(value) then return value end
    return nil
end

local function configuredImage(map)
    local value = stockImage(map)
    local up = value and CoD.Coop8.loadingImageUpscales[value]
    if up and B.dvarNumber("coop8_loading_upscaled", 1) ~= 0 then return up end
    return value
end

local function ensureBar(menu, controller, map)
    if menu.coop8MovieBar then return end
    local ok, bar = pcall(B.addBar, menu, controller, map)
    if not ok then diag("bar failed=" .. tostring(bar)) return end
    menu.coop8MovieBar = bar
    if menu.coop8LevelLoaded and bar and bar.ready then pcall(bar.ready) end
end

local function afterMovie(menu, controller, map, image)
    if menu.coop8LoadingArtwork then return end
    local art = addPicture(menu, map, image, { name = true, under = true })
    if not art then return end
    local seen, shown, calls, last = false, false, 0, "none"
    local function check(from)
        if shown or art.coop8Closed then return end
        local playing = engineBoolean("IsCinematicPlaying")
        calls = calls + 1
        if tostring(playing) ~= last then
            last = tostring(playing)
            diag("movie state from=" .. from .. " playing=" .. last .. " calls=" .. calls .. " ig=" .. tostring(engineBoolean("IsInGame")))
        end
        if playing == true then seen = true return end

        if not seen or playing == nil then return end
        shown = true
        if menu.mapImage then pcall(menu.mapImage.setAlpha, menu.mapImage, 0) end
        art:setLeftRight(true, true, 0, 0)
        art:setTopBottom(true, true, 0, 0)
        local loop = image == CoD.Coop8.loadingBackground and addLoop(menu, map)
        diag("movie ended map=" .. map .. " via=" .. from .. " scene=" .. tostring(loop))
        music(menu, map, "after movie", controller)

        if B.dvarNumber("coop8_loading_endskip", 1) ~= 0 and Engine.SetLoadingMovieSkippedState then
            local okH, host = pcall(Engine.IsLobbyHost, Enum.LobbyType.LOBBY_TYPE_GAME)
            local okS, errS = false, "not host"
            if not okH or host then okS, errS = pcall(Engine.SetLoadingMovieSkippedState, true) end
            diag("movie end skip ok=" .. tostring(okS) .. " err=" .. tostring(errS))
        end
    end
    art.coop8CheckMovieEnd = check
    if art.subscribeToGlobalModel then
        pcall(art.subscribeToGlobalModel, art, controller, "LoadingScreenTeamInfo", "loadedFraction", function() check("model") end)
    end
    check("start")
end

local NO_MOVIE_MS, PRELOAD_WAIT_MS = 1500, 5000
local function watchMovie(menu, controller, map)
    local start = Engine.milliseconds()
    local timer
    local movieShown = false
    local function stop()
        if timer then local t = timer; timer = nil; pcall(t.close, t) end
    end
    local function tick()
        if engineBoolean("IsInGame") == true then menu.coop8InGame = true stop() return end
        local elapsed = Engine.milliseconds() - start
        if movieShown then
            local art = menu.coop8LoadingArtwork
            if art and art.coop8CheckMovieEnd then art.coop8CheckMovieEnd("timer") end
            if menu.coop8LevelLoaded or elapsed > 90000 then stop() end
            return
        end
        local movie = (menu.mapImage and menu.mapImage.ismp4 == true) or engineBoolean("IsCinematicPlaying") == true
        if movie then
            if menu.coop8LoadingArtwork then
                menu.coop8LoadingArtwork.coop8RetireReason = "movie started"
                pcall(menu.coop8LoadingArtwork.close, menu.coop8LoadingArtwork)
            end
            if CoD.Coop8.LoadingMusic then pcall(CoD.Coop8.LoadingMusic.movieStarted, menu) end
            ensureBar(menu, controller, map)
            diag("movie playing map=" .. map .. " after=" .. elapsed)
            movieShown = true
            if B.dvarNumber("coop8_loading_after", 1) ~= 0 then
                local image = CoD.Coop8.mapLoadingImages[map] or configuredImage(map) or CoD.Coop8.loadingBackground
                local ok, err = pcall(afterMovie, menu, controller, map, image)
                if not ok then diag("after movie failed=" .. tostring(err)) end
            end
            return
        end
        local wait = engineBoolean("IsCinematicPreloading") == true and PRELOAD_WAIT_MS or NO_MOVIE_MS
        if not menu.coop8LoadingArtwork and (elapsed >= wait or menu.coop8LevelLoaded) then
            local image = CoD.Coop8.mapLoadingImages[map] or configuredImage(map) or CoD.Coop8.loadingBackground
            if not addPicture(menu, map, image, { name = true }) and image ~= "coop8_backdrop" then
                addPicture(menu, map, "coop8_backdrop", { name = true })
            end
            ensureBar(menu, controller, map)
            diag("no movie map=" .. map .. " after=" .. elapsed)
            music(menu, map, "no movie", controller)

            if image == CoD.Coop8.loadingBackground then addLoop(menu, map) end
        end
        if menu.coop8LevelLoaded or elapsed > 90000 then stop() end
    end
    timer = LUI.UITimer.newElementTimer(100, false, tick)
    menu:addElement(timer)
end

local function showTranzit(menu, map, controller)
    addPicture(menu, map, CoD.Coop8.mapLoadingImages[map], { gain = true })
    music(menu, map, "tranzit", controller)
    if menu.coop8NativeProgressShown or not menu.loadingBarContainer then return end
    if CoD.Loading and type(CoD.Loading.FadeInMapImage) == "function" then
        local ok, err = pcall(CoD.Loading.FadeInMapImage, menu)
        menu.coop8NativeProgressShown = ok
        diag("native progress map=" .. map .. " ok=" .. tostring(ok) .. " err=" .. tostring(err))
    end
end

local function staticScreen(menu, map, controller)
    music(menu, map, "static", controller)
    local image = CoD.Coop8.mapLoadingImages[map]
    local gain = map == "zm_transit_1to1"
    if not image then
        local own = configuredImage(map)
        if own then
            menu.coop8MapImageName = own
            local swapped, err = false, nil
            if own ~= stockImage(map) and menu.mapImage then
                swapped, err = pcall(function() menu.mapImage:setImage(RegisterImage(own)) end)
            end
            diag("static stock screen map=" .. map .. " image=" .. own .. " swapped=" .. tostring(swapped) .. " err=" .. tostring(err))
            return
        end
        image = CoD.Coop8.loadingBackground
    end
    if not addPicture(menu, map, image, { gain = gain }) and image ~= "coop8_backdrop" then
        addPicture(menu, map, "coop8_backdrop", {})
    end
    if image == CoD.Coop8.loadingBackground then addLoop(menu, map) end
end

local STOCK_LOADING_MODULE = "ui_mp.T6.HUD.Loading"

local function buildWithoutMovie(stock, controller)
    local real = Engine.GetLobbyClientCount
    if type(real) ~= "function" then return stock(controller) end
    Engine.GetLobbyClientCount = function(...)
        local ok, count = pcall(real, ...)
        count = (ok and type(count) == "number") and count or 1
        return count < 2 and 2 or count
    end
    local ok, menu = pcall(stock, controller)
    Engine.GetLobbyClientCount = real
    if not ok then
        diag("static build failed=" .. tostring(menu))
        return stock(controller)
    end
    return menu
end

function CoD.Coop8.installLoadingHook()
    local current = LUI and LUI.createMenu and LUI.createMenu.Loading
    if current ~= nil and current == CoD.Coop8.loadingHook then return true end
    if current == nil then
        pcall(require, STOCK_LOADING_MODULE)
        current = LUI and LUI.createMenu and LUI.createMenu.Loading
    end
    if type(current) ~= "function" then
        diag("hook unavailable stock=" .. type(current))
        return false
    end
    local stock = current
    local function hook(controller)
        local map = Engine and Engine.GetCurrentMap and Engine.GetCurrentMap()
        local zm = CoD.isZombie and type(map) == "string" and map:sub(1, 3) == "zm_"
        local movies = B.dvarNumber("coop8_loading_movies", 1) ~= 0
        local menu

        local okP, pending = pcall(Engine.DvarString, nil, "coop8_outro_pending")
        local outro = zm and movies and okP and type(pending) == "string" and pending ~= ""
        if outro then
            pcall(function()
                local root = LUI.roots and (LUI.roots.UIRoot0 or LUI.roots.UIRootFull)
                local f = LUI.UIImage.new()
                if root then root:addElement(f) end
                f:setupMoviePlayback("")
                f:close()
            end)
        end
        local leftover = zm and movies and (outro or engineBoolean("IsCinematicPlaying") == true)
        if leftover then pcall(Engine.Stop3DCinematic, 0) end
        if zm and not movies then menu = buildWithoutMovie(stock, controller)
        elseif zm and CoD.Coop8.LoadingIntro then menu = CoD.Coop8.LoadingIntro.build(stock, controller, map)
        else menu = stock(controller) end
        if leftover and menu and menu.continueButton ~= nil and Engine.StartLoadingCinematic then
            local okStart, errStart = pcall(Engine.StartLoadingCinematic, map .. "_load")
            diag("leftover cinematic stopped map=" .. map .. " outro=" .. tostring(outro) .. " restart=" .. tostring(okStart) .. " err=" .. tostring(errStart))
        end
        if Engine and Engine.SetDvar then
            local okFps, fps = pcall(Engine.DvarInt, nil, "com_maxfps")
            if okFps and fps == (CoD.Coop8.gameplayFpsCap or 500) then Engine.SetDvar("com_maxfps", 0) end
        end
        if not (menu and zm) then
            diag("skip entry map=" .. tostring(map) .. " zombie=" .. tostring(CoD.isZombie))
            return menu
        end
        if CoD.Coop8.stopTheme then pcall(CoD.Coop8.stopTheme) end
        if Engine.StopSound then pcall(Engine.StopSound, "viiiplay_menu_theme") end
        local movieMode = menu.continueButton ~= nil
        local okS, rawS = pcall(Engine.DvarString, nil, "coop8_loading_movies")
        local okI, rawI = pcall(Engine.DvarInt, nil, "coop8_loading_movies")
        diag("entry map=" .. map .. " movies=" .. tostring(movies) .. " movieMode=" .. tostring(movieMode)
            .. " rawS=" .. tostring(okS) .. "/" .. tostring(rawS) .. " rawI=" .. tostring(okI) .. "/" .. tostring(rawI))
        local ok, err = pcall(function()
            if movieMode then
                local skip = B.dvarNumber("coop8_intro_cutscenes", 0) ~= 1
                if CoD.Coop8.LoadingIntro then skip = CoD.Coop8.LoadingIntro.autoSkip(skip) end
                B.onLevelLoaded(menu, map, skip, controller)
                if map == "zm_transit_1to1" then showTranzit(menu, map, controller)
                else watchMovie(menu, controller, map) end
            else
                staticScreen(menu, map, controller)
            end
        end)
        if not ok then diag("loading screen failed map=" .. map .. " error=" .. tostring(err)) end
        if CoD.Coop8.LoadingWait then pcall(CoD.Coop8.LoadingWait.attach, menu, controller, map) end
        return menu
    end
    CoD.Coop8.loadingHook = hook
    LUI.createMenu.Loading = hook
    CoD.Coop8.staticLoadingHookInstalled = true
    diag("hook installed")
    return true
end

CoD.Coop8.installLoadingHook()
