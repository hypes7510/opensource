CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
local B = CoD.Coop8.LoadingBar
if not B then return end
local diag, passive = B.diag, B.passive
local W = CoD.Coop8.LoadingWait or {}
CoD.Coop8.LoadingWait = W
W.state = W.state or { mode = -1, ready = 0, expected = 0, mask = 0, at = 0 }

local FORCE_CLIENTS = nil
local TEXT_WAIT, TEXT_JOIN = "WAITING FOR OTHER PLAYERS", "JOINING THE MATCH"
local TICK_MS, QUIET_MS, FRESH_MS = 200, 8000, 60000

local function clients()
    if FORCE_CLIENTS then return FORCE_CLIENTS end
    local ok, count = pcall(function() return Engine.GetLobbyClientCount(Enum.LobbyType.LOBBY_TYPE_GAME) end)
    return ok and type(count) == "number" and count or 1
end

local function isHost()
    if FORCE_CLIENTS then return false end
    local ok, host = pcall(function() return Engine.IsLobbyHost(Enum.LobbyType.LOBBY_TYPE_GAME) end)
    return ok and host == true
end

local function wanted()
    if B.dvarNumber("coop8_loading_wait", 1) == 0 or clients() < 2 then return false end
    return B.engineBoolean("IsSplitscreen") ~= true and B.engineBoolean("IsDemoPlaying") ~= true
end

local function hudLive(controller)
    local ok, set = pcall(function()
        return Engine.IsVisibilityBitSet(controller, Enum.UIVisibilityBit.BIT_HUD_VISIBLE)
    end)
    return ok and (set == true or set == 1)
end

local function label(top, bottom, font, r, g, b)
    local text = LUI.UIText.new()
    text:setLeftRight(true, true, 0, 0)
    text:setTopBottom(true, false, top, bottom)
    if CoD.fonts and (CoD.fonts[font] or CoD.fonts.Default) then text:setFont(CoD.fonts[font] or CoD.fonts.Default) end
    if LUI.Alignment and LUI.Alignment.Center and text.setAlignment then text:setAlignment(LUI.Alignment.Center) end
    text:setRGB(r, g, b)
    text:setText("")
    passive(text)
    return text
end

local function addText(parent)
    local panel = LUI.UIElement.new()
    panel.id = "coop8WaitText"
    panel:setLeftRight(true, true, 0, 0)
    panel:setTopBottom(false, true, -168, -92)
    passive(panel)
    local strip = LUI.UIImage.new()
    strip:setLeftRight(true, true, 0, 0)
    strip:setTopBottom(true, true, 0, 0)
    strip:setRGB(0, 0, 0)
    strip:setAlpha(0.6)
    passive(strip)
    panel:addElement(strip)
    panel.big = label(8, 44, "Big", 0.88, 0.95, 0.90)
    panel.small = label(48, 68, "Default", 0.60, 0.85, 0.68)
    panel:addElement(panel.big)
    panel:addElement(panel.small)
    panel.put = function(big, small)
        if panel.lastBig ~= big then panel.lastBig = big panel.big:setText(big) end
        if panel.lastSmall ~= small then panel.lastSmall = small panel.small:setText(small) end
        panel:setAlpha(big ~= "" and 1 or 0)
    end
    parent:addElement(panel)
    return panel
end

local function detail(controller)
    local s = W.state
    if s.mode ~= 1 or s.expected < 2 then return "" end
    if s.ready >= s.expected then return "EVERYONE IS IN. STARTING..." end
    local names = {}
    for client = 0, 17 do
        if math.floor(s.mask / 2 ^ client) % 2 == 1 then
            local ok, name = pcall(Engine.GetPlayerNameForClientNum, controller, client)
            if ok and type(name) == "string" and name ~= "" then names[#names + 1] = name end
        end
    end
    local missing = s.expected - s.ready
    if #names == missing and missing <= 4 then return "STILL LOADING: " .. table.concat(names, ", ") end
    return string.format("%d OF %d PLAYERS READY", s.ready, s.expected)
end

local function readNotify(model)
    if not model or Engine.GetModelValue(model) ~= "coop8_wait" then return false end
    local ok, args = pcall(CoD.GetScriptNotifyData, model)
    if not ok or type(args) ~= "table" or type(args[1]) ~= "number" then return false end
    if args[1] ~= W.state.mode then diag("wait server mode=" .. tostring(args[1]) .. " in=" .. tostring(args[2]) .. " of=" .. tostring(args[3])) end
    W.state = { mode = args[1], ready = args[2] or 0, expected = args[3] or 0, mask = args[4] or 0, at = Engine.milliseconds() }
    return true
end

local function listen(element, controller, changed)
    if not element.subscribeToGlobalModel then return end
    local open = false
    pcall(element.subscribeToGlobalModel, element, controller, "PerController", "scriptNotify", function(model)
        if open and readNotify(model) then changed() end
    end)
    open = true
end

local function shownArt(menu)
    local art = menu.coop8LoadingArtwork
    if art and art.coop8ImageName then
        local name = art.coop8ImageName
        return { name = name, full = true, gain = art.coop8Gain, streamed = name:find("^img_viiiplay_ls_up_") ~= nil }
    end
    if menu.coop8MapImageName then return { name = menu.coop8MapImageName, full = false, streamed = true } end

    local map = Engine.GetCurrentMap()
    local name = CoD.Coop8.mapLoadingImages and CoD.Coop8.mapLoadingImages[map]
    if not name and CoD.GetMapValue then
        local ok, stock = pcall(CoD.GetMapValue, map, "loadingImage", "black")
        name = ok and stock and CoD.Coop8.loadingImageUpscales and CoD.Coop8.loadingImageUpscales[stock]
    end
    name = name or CoD.Coop8.loadingBackground
    return { name = name, full = true, streamed = type(name) == "string" and name:find("^img_viiiplay_ls_up_") ~= nil }
end

local function newArt(shown)
    local holder = LUI.UIElement.new()
    holder.id = "coop8WaitArt"
    holder:setLeftRight(true, true, 0, 0)
    holder:setTopBottom(true, true, 0, 0)
    passive(holder)
    local back = LUI.UIImage.new()
    back:setLeftRight(true, true, 0, 0)
    back:setTopBottom(true, true, 0, 0)
    back:setRGB(0, 0, 0)
    passive(back)
    holder:addElement(back)
    local texture = shown and shown.name and RegisterImage(shown.name)
    if not texture then diag("wait picture unavailable image=" .. tostring(shown and shown.name)) return holder end
    local function layer(kind, material, alpha)
        local image = kind.new()
        if shown.full then
            image:setLeftRight(true, true, 0, 0)
            image:setTopBottom(true, true, 0, 0)
        else
            image:setLeftRight(false, false, -640, 640)
            image:setTopBottom(false, false, -360, 360)
        end
        if material then image:setMaterial(material) end
        image:setImage(texture)
        if alpha then image:setAlpha(alpha) end
        passive(image)
        holder:addElement(image)
    end
    local material = LUI.UIImage.GetCachedMaterial
    local streamed = shown.streamed and LUI.UIStreamedImage ~= nil
    layer(streamed and LUI.UIStreamedImage or LUI.UIImage, streamed and material and material("ui_normal") or nil)
    if shown.gain and material and material("ui_add") then layer(LUI.UIImage, material("ui_add"), 0.10) end
    return holder
end

function W.finish(reason)
    local overlay = W.overlay
    if not overlay then return end
    W.overlay = nil
    diag("wait overlay closed reason=" .. tostring(reason) .. " ms=" .. (Engine.milliseconds() - overlay.coop8Start))
    if overlay.coop8Timer then pcall(overlay.coop8Timer.close, overlay.coop8Timer) end
    pcall(overlay.close, overlay)
end

function W.fromLoadingMenu(menu, controller)
    if W.overlay or not wanted() or B.engineBoolean("IsInGame") == false then return end
    W.shown, W.loadedAt = shownArt(menu), Engine.milliseconds()
    W.installInitialBlack()
    local hud = menu.getParent and menu:getParent()
    local root = hud and hud.getParent and hud:getParent()
    root = root or (LUI.roots and LUI.roots.UIRoot0) or LUI.primaryRoot
    if not root then diag("wait overlay no root") return end
    local start = Engine.milliseconds()
    local overlay = LUI.UIElement.new()
    overlay.id = "coop8WaitOverlay"
    overlay.coop8Start = start
    overlay:setLeftRight(true, true, 0, 0)
    overlay:setTopBottom(true, true, 0, 0)
    passive(overlay)
    overlay:addElement(newArt(W.shown))
    local panel = addText(overlay)
    local liveAtStart = hudLive(controller)
    local function refresh()
        if W.overlay ~= overlay then return end
        if W.state.mode == 0 then return W.finish("server started") end
        panel.put(W.state.mode == 2 and TEXT_JOIN or TEXT_WAIT, detail(controller))
    end

    local function tick()
        if W.overlay ~= overlay then return end
        local live, now = hudLive(controller), Engine.milliseconds()
        if live and not liveAtStart then return W.finish("HUD on") end
        if not live then liveAtStart = false end
        if live and now - math.max(W.state.at, start) > QUIET_MS then return W.finish("HUD on, server quiet") end
        refresh()
    end
    W.overlay = overlay
    root:addElement(overlay)
    overlay.coop8Timer = LUI.UITimer.newElementTimer(TICK_MS, false, tick)
    overlay:addElement(overlay.coop8Timer)
    listen(overlay, controller, refresh)
    refresh()
    diag("wait overlay shown image=" .. tostring(W.shown.name) .. " live=" .. tostring(liveAtStart) .. " clients=" .. clients())
end

function W.dressInitialBlack(menu, controller)
    if not (menu and W.shown and wanted()) then return false end
    if not W.overlay and W.state.mode ~= 1 and Engine.milliseconds() - (W.loadedAt or -FRESH_MS) > FRESH_MS then return false end
    local art = newArt(W.shown)
    local above = menu.AnimationLoading20
    if above and above.getParent and above:getParent() == menu then art:addElementBefore(above) else menu:addElement(art) end
    local panel = addText(menu)
    local function refresh()
        local joining = W.state.mode == 2 or (W.state.mode ~= 1 and hudLive(controller))
        panel.put(joining and TEXT_JOIN or TEXT_WAIT, joining and "" or detail(controller))
    end
    listen(panel, controller, refresh)
    refresh()
    menu.disablePopupOpenCloseAnim = true
    local stockClose = menu.close
    menu.close = function(self, ...)
        pcall(panel.close, panel)
        pcall(art.close, art)
        diag("wait InitialBlack closed mode=" .. tostring(W.state.mode))
        return stockClose(self, ...)
    end
    diag("wait InitialBlack dressed text=" .. tostring(panel.lastBig))
    return true
end

function W.installInitialBlack()
    local current = LUI.createMenu and LUI.createMenu.InitialBlack
    if type(current) ~= "function" or current == W.blackHook then return end
    W.blackHook = function(controller, ...)
        local menu = current(controller, ...)
        local ok, err = pcall(W.dressInitialBlack, menu, controller)
        if not ok then diag("wait InitialBlack failed=" .. tostring(err)) end
        W.finish("InitialBlack")
        return menu
    end
    LUI.createMenu.InitialBlack = W.blackHook
    diag("wait InitialBlack hooked")
end

function W.attach(menu, controller, map)
    if menu.coop8WaitAttached or not wanted() then return end
    menu.coop8WaitAttached = true
    W.state = { mode = -1, ready = 0, expected = 0, mask = 0, at = 0 }
    W.installInitialBlack()
    local stockClose = menu.close
    menu.close = function(self, ...)
        local ok, err = pcall(W.fromLoadingMenu, self, controller)
        if not ok then
            diag("wait overlay failed=" .. tostring(err))
            W.finish("failed")
        end
        return stockClose(self, ...)
    end

    if isHost() or not menu.subscribeToGlobalModel then diag("wait attached map=" .. map .. " text=false") return end
    local panel = addText(menu)
    panel.put("", "")
    local moving, shown = false, false
    local function status(model)
        local frac = B.readProgress(B.progressModel(controller))
        if frac and frac > 0 and frac < 1 then moving = true end
        local value = model and Engine.GetModelValue(model)
        if type(value) ~= "string" then return end
        local own = value == "" or value == "EXE_AWAITINGTEXTURES" or value == Engine.Localize("EXE_AWAITINGTEXTURES")
        local show = moving and not own and frac ~= nil and frac >= 0.999
        if show ~= shown then
            shown = show
            panel.put(show and TEXT_WAIT or "", "")
            diag("wait loading text=" .. tostring(show) .. " status=" .. value)
        end
    end
    pcall(menu.subscribeToGlobalModel, menu, controller, "LoadingScreenTeamInfo", "loadedFraction", function(model)
        local frac = model and B.readProgress(model)
        if frac and frac > 0 and frac < 1 then moving = true end
    end)
    pcall(menu.subscribeToGlobalModel, menu, controller, "LoadingScreenTeamInfo", "statusText", status)
    diag("wait attached map=" .. map .. " text=true")
end

return W
