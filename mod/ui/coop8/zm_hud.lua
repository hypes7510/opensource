CoD.Coop8ZmHud = CoD.Coop8ZmHud or {}
local api = CoD.Coop8ZmHud

api.colors = {
    {1.00, 1.00, 1.00},
    {0.49, 0.81, 0.96},
    {0.98, 0.82, 0.29},
    {0.51, 0.93, 0.53},
    {0.96, 0.36, 0.36},
    {0.74, 0.53, 1.00},
    {1.00, 0.58, 0.20},
    {1.00, 0.56, 0.82},
    {0.30, 0.85, 0.75},
    {0.75, 0.95, 0.30},
    {1.00, 0.85, 0.55},
    {0.55, 0.65, 1.00},
    {1.00, 0.40, 0.65},
    {0.60, 0.85, 1.00},
    {0.85, 0.70, 0.50},
    {0.75, 0.75, 0.75},
    {0.25, 0.45, 0.95},
    {0.65, 0.50, 0.25},
}
api.transitMap = "zm_transit_1to1"

local function log(line)

    local text = string.gsub(string.sub(tostring(line), 1, 180), "%s", "_")
    pcall(Engine.Exec, 0, "coop8log_ZMHUD:" .. text)
end

local function maxClients()
    return (Dvar and Dvar.com_maxclients and Dvar.com_maxclients:get()) or 8
end

function api.color(clientNum)
    local c = api.colors[((tonumber(clientNum) or 0) % #api.colors) + 1]
    return c[1], c[2], c[3]
end

function api.glow(clientNum)
    local r, g, b = api.color(clientNum)
    return r * 0.85, g * 0.85, b * 0.85
end

local imageNames = setmetatable({}, {__mode = "k"})
local function trackImages()
    if api.imagesTracked then return end
    api.imagesTracked = true
    local stockRegister = RegisterImage
    RegisterImage = function(name, ...)
        local handle = stockRegister(name, ...)
        if handle ~= nil then pcall(function() imageNames[handle] = name end) end
        return handle
    end
    for _, class in ipairs({LUI.UIImage, LUI.UIElement}) do
        if class and type(class.setImage) == "function" and not class.coop8TrackImages then
            class.coop8TrackImages = true
            local stockSet = class.setImage
            class.setImage = function(self, image, ...)
                pcall(function() self.coop8ImageName = imageNames[image] end)
                return stockSet(self, image, ...)
            end
        end
    end
end

local function each(element, fn, depth)
    depth = depth or 0
    if not element or depth > 7 then return end
    local ok, child = pcall(function() return element:getFirstChild() end)
    while ok and child do
        fn(child, element)
        each(child, fn, depth + 1)
        ok, child = pcall(function() return child:getNextSibling() end)
    end
end

local function installColors()
    if api.colorsInstalled then return end
    api.colorsInstalled = true
    ZombieClientScoreboardColor = function(clientNum) return api.color(clientNum) end
    ZombieClientScoreboardGlowColor = function(clientNum) return api.glow(clientNum) end
end

local function portraitFor(controller, clientNum)
    if controller == nil or clientNum == nil then return nil end
    local root = Engine.GetModelForController(controller)
    local pick = root and Engine.GetModel(root, "coop8PortraitPick." .. tostring(clientNum))
    local face = pick and Engine.GetModelValue(pick)
    if type(face) == "string" and face ~= "" then return face end
    local model = root and Engine.GetModel(root, "coop8Portrait." .. tostring(clientNum))
    local value = model and Engine.GetModelValue(model)
    if type(value) == "string" and value ~= "" then return value end
end

function api.dressListing(widget, controller)
    local icon = widget and widget.portraitIcon
    local image = icon and icon.image
    if not image or image.coop8Portrait then return end
    image.coop8Portrait = true
    local stockSet = image.setImage
    local state = {}
    local function apply()
        local mine = state.clientNum ~= nil and portraitFor(controller, state.clientNum)
        if not mine and state.logged and state.stock ~= nil then
            state.logged = nil
            stockSet(image, state.stock)
        end
        if mine then
            stockSet(image, RegisterImage(mine))
            if state.logged ~= mine then
                state.logged = mine
                log("portrait_client" .. tostring(state.clientNum) .. "=" .. mine)
            end
            return true
        end
    end
    image.setImage = function(self, handle, ...)
        state.stock = handle
        if apply() then return end
        local name = imageNames[handle]
        if name and state.stockLogged ~= name then
            state.stockLogged = name
            log("portrait_stock_client" .. tostring(state.clientNum) .. "=" .. tostring(name))
        end
        return stockSet(self, handle, ...)
    end
    widget:linkToElementModel(widget, "clientNum", true, function(model)
        state.clientNum = Engine.GetModelValue(model)
        apply()
    end)

    local root = Engine.GetModelForController(controller)
    for clientNum = 0, maxClients() - 1 do
        widget:subscribeToModel(Engine.CreateModel(root, "coop8PortraitPick." .. clientNum), function()
            if state.clientNum == clientNum then apply() end
        end, false)
        widget:subscribeToModel(Engine.CreateModel(root, "coop8Portrait." .. clientNum), function()
            if state.clientNum == clientNum then apply() end
        end, false)
    end
end

local function hookListings()
    for _, name in ipairs({"ZMScr_ListingSm", "ZMScr_ListingLg"}) do
        pcall(require, "ui.uieditor.widgets.HUD.ZM_Score." .. name)
        local class = CoD[name]
        if class and type(class.new) == "function" and not class.coop8ZmHudHooked then
            class.coop8ZmHudHooked = true
            local stock = class.new
            class.new = function(menu, controller, ...)
                local widget = stock(menu, controller, ...)
                local ok, err = pcall(api.dressListing, widget, controller)
                if not ok then log("listing_error_" .. tostring(err)) end
                return widget
            end
        end
    end
end

local SCORE_CF_POINTS = { damage = 10, death_normal = 50, death_torso = 60, death_neck = 70, death_head = 100, death_melee = 130 }

local function plusPoints(anchor, score, controller, menu)
    if type(score) ~= "number" or score == 0 or score < -10000 or score > 10000 then return end
    if (anchor.coop8Live or 0) >= 64 then return end
    local c = CoD.ZMScr_PlusPointsContainer.new(menu, controller)
    local text = score > 0 and ("+" .. score) or tostring(score)
    c.ZMScrPlusPoints.Label1:setText(text)
    c.ZMScrPlusPoints.Label2:setText(text)
    c.ZMScrPlusPoints:playClip(score > 0 and "DefaultClip" or "NegativeScore")
    c:setLeftRight(anchor:getLocalLeftRight())
    c:setTopBottom(anchor:getLocalTopBottom())
    c:setScale(0.75)
    anchor.lastAnim = (anchor.lastAnim or 0) + 1
    c:setState("DefaultState")
    if not c:hasClip("Anim" .. anchor.lastAnim) then anchor.lastAnim = 1 end
    anchor.coop8Live = (anchor.coop8Live or 0) + 1
    c:registerEventHandler("clip_over", function(element)
        element:close()
        anchor.coop8Live = math.max(0, (anchor.coop8Live or 1) - 1)
    end)
    anchor:getParent():addElement(c)
    c:playClip("Anim" .. anchor.lastAnim)
end

function api.addScoreRows(self, menu, controller)
    if self.coop8ScoreRows or not CoD.ZMScr_ListingSm or not CoD.ZMScr_PlusPointsContainer then return end
    local rows = {}
    self.coop8ScoreRows = rows
    local root = Engine.GetModelForController(controller)
    local list = Engine.CreateModel(root, "PlayerList")
    local nearModel = Engine.CreateModel(root, "coop8Near")
    local blank = RegisterImage("blacktransparent")
    local function blankIcons(row)
        for _, name in ipairs({"portraitIcon", "wearableIcon"}) do
            local holder = row[name]
            if holder and holder.image then pcall(function() holder.image:setImage(blank) end) end
        end
        if row.Image0 then pcall(function() row.Image0:setImage(blank) end) end
    end
    local function value(slot, field)
        local m = Engine.GetModel(root, "PlayerList." .. slot .. "." .. field)
        return m and Engine.GetModelValue(m)
    end
    local function connectedPlayers()
        local seen, n = {}, 0
        for slot = 0, 17 do
            local cv, kv = value(slot, "playerConnected"), value(slot, "clientNum")
            if (cv == 1 or cv == true) and kv ~= nil and not seen[kv] then
                seen[kv] = true
                n = n + 1
            end
        end
        return n
    end

    local shownSet = {}
    local function choose()
        local n = connectedPlayers()
        local cands = {}
        for slot = 4, math.min(n, 18) - 1 do
            local c, shown = value(slot, "clientNum"), value(slot, "playerScoreShown")
            if c ~= nil and shown ~= 0 then cands[#cands + 1] = { slot = slot, client = c } end
        end
        if #cands <= 4 then return cands, cands, n end
        local dist = {}
        local text = Engine.GetModelValue(nearModel)
        if type(text) == "string" then
            for num, d in string.gmatch(text, "(%d+):(%d+)") do
                num = tonumber(num)
                if num ~= nil and dist[num] == nil then dist[num] = tonumber(d) end
            end
        end
        local function far(c) return dist[c.client] or (100000 + c.slot) end
        local function id(c) return c.slot .. ":" .. tostring(c.client) end
        local byNear = {}
        for k, cand in ipairs(cands) do byNear[k] = cand end
        table.sort(byNear, function(a, b)
            local da, db = far(a), far(b)
            if da ~= db then return da < db end
            return a.slot < b.slot
        end)
        local pick, inPick = {}, {}
        for k = 1, 4 do pick[k] = byNear[k]; inPick[id(byNear[k])] = true end
        for _, cand in ipairs(byNear) do
            if shownSet[id(cand)] and not inPick[id(cand)] then
                local worst, wk = nil, nil
                for k, p in ipairs(pick) do
                    if not shownSet[id(p)] and (worst == nil or far(p) > far(worst)) then worst, wk = p, k end
                end
                if worst and not (far(worst) < far(cand) * 0.8 and far(cand) - far(worst) > 100) then
                    inPick[id(worst)] = nil
                    pick[wk] = cand
                    inPick[id(cand)] = true
                end
            end
        end
        table.sort(pick, function(a, b) return a.slot < b.slot end)
        return pick, cands, n
    end
    local function keyOf(pick)
        local parts = {}
        for _, p in ipairs(pick) do parts[#parts + 1] = p.slot .. ":" .. tostring(p.client) end
        return table.concat(parts, ",")
    end
    local shownKey, shownCands, pendingKey, pendingSince, recheck = nil, nil, nil, 0, nil
    local function now()
        local ok, ms = pcall(function() return Engine.milliseconds() end)
        return (ok and tonumber(ms)) or 0
    end
    local refreshAll
    local function scheduleRecheck()
        if recheck or not (LUI.UITimer and LUI.UITimer.newElementTimer) then return end
        recheck = LUI.UITimer.newElementTimer(1500, true, function()
            recheck = nil
            refreshAll()
        end)
        self:addElement(recheck)
    end
    refreshAll = function()
        local pick, cands, n = choose()
        local key, candKey = keyOf(pick), keyOf(cands)
        if key == shownKey and candKey == shownCands then pendingKey = nil return end

        if shownKey ~= nil and candKey == shownCands and #cands > 4 then
            if key ~= pendingKey then
                pendingKey, pendingSince = key, now()
                scheduleRecheck()
                return
            end
            if now() - pendingSince < 1500 then
                scheduleRecheck()
                return
            end
        end
        pendingKey = nil
        shownKey, shownCands = key, candKey
        shownSet = {}
        for _, p in ipairs(pick) do shownSet[p.slot .. ":" .. tostring(p.client)] = true end
        for r, st in ipairs(rows) do
            local p = pick[r]
            if p and st.slot ~= p.slot then
                st.slot = p.slot
                st.accounted = nil
                st.boardScore = nil
                st.row:setModel(Engine.CreateModel(list, tostring(p.slot)), controller)
                st.icon = value(p.slot, "zombiePlayerIcon")
                st.clientNum = value(p.slot, "clientNum")
                if st.portraitFallback then st.portraitFallback() end
            end
            local visible = p ~= nil
            if visible ~= st.visible then
                st.visible = visible
                st.row:setAlpha(visible and 1 or 0)
            end
        end
        log("score_rows_5to8=" .. (key ~= "" and key or "none") .. "_players" .. n .. "_others" .. #cands)
    end
    for r = 1, 4 do
        local top = -26 * r
        local row = CoD.ZMScr_ListingSm.new(menu, controller)
        row:setLeftRight(true, false, 16.28, 101.28)
        row:setTopBottom(true, false, top, top + 35)
        row:setAlpha(0)
        local anchor = CoD.ZMScr_PlusPointsContainer.new(menu, controller)
        anchor:setLeftRight(true, false, 87, 172)
        anchor:setTopBottom(true, false, top - 18.37, top + 47.38)
        anchor:setScale(0.75)
        anchor:setAlpha(0)
        local st = { row = row, anchor = anchor, visible = false }
        rows[r] = st
        blankIcons(row)

        local function portraitFallback()
            if (st.icon == nil or st.icon == "") and st.clientNum ~= nil and row.portraitIcon and row.portraitIcon.image then

                local k = (tonumber(st.clientNum) or 0) % 4
                local name = nil
                for i = 0, 3 do
                    local v = value((k + i) % 4, "zombiePlayerIcon")
                    if type(v) == "string" and v ~= "" then
                        name = v
                        break
                    end
                end
                pcall(function() row.portraitIcon.image:setImage(name and RegisterImage(name) or blank) end)
            end
        end
        st.portraitFallback = portraitFallback
        row:linkToElementModel(row, "zombiePlayerIcon", true, function(model)
            st.icon = Engine.GetModelValue(model)
            portraitFallback()
        end)
        row:linkToElementModel(row, "clientNum", true, function(model)
            local value = Engine.GetModelValue(model)
            if value ~= st.clientNum then
                st.clientNum = value
                st.accounted = nil
            end
            portraitFallback()
        end)
        row:linkToElementModel(row, "playerScore", true, function(model)
            local score = Engine.GetModelValue(model)
            if type(score) ~= "number" then return end
            if st.accounted == nil or st.scoreClient ~= st.clientNum then
                st.accounted = score
                st.scoreClient = st.clientNum
                return
            end
            if score ~= st.accounted then
                local con = st.slot and value(st.slot, "playerConnected")
                if st.visible and (con == 1 or con == true) then plusPoints(anchor, score - st.accounted, controller, menu) end
                st.accounted = score
            end
        end)
        anchor:registerEventHandler("coop8_delayed_score", function(element, event)
            plusPoints(element, event.score, controller, menu)
        end)
        self:addElement(row)
        self:addElement(anchor)
    end
    for slot = 0, 17 do
        for _, field in ipairs({"playerConnected", "clientNum", "playerScoreShown"}) do
            self:subscribeToModel(Engine.CreateModel(root, "PlayerList." .. slot .. "." .. field), function() refreshAll() end, false)
        end
    end
    self:subscribeToModel(nearModel, function() refreshAll() end, false)

    self:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function(model)
        if Engine.GetModelValue(model) ~= "coop8_near" then return end
        local args = (CoD.GetScriptNotifyData and CoD.GetScriptNotifyData(model)) or {}
        local parts = {}
        for _, v in ipairs(args) do
            v = tonumber(v)
            if v and v >= 0 then parts[#parts + 1] = math.floor(v / 10000) .. ":" .. (v % 10000) end
        end
        Engine.SetModelValue(nearModel, table.concat(parts, ","))
    end)
    refreshAll()

    local function boardScore(c)
        local ok, v = pcall(Engine.GetScoreboardColumnForClient, c, 0)
        return ok and tonumber(v) or nil
    end
    local function liveScores()
        local own = Engine.GetModel(root, "PlayerList.0.playerScore")
        local ownScore = own and Engine.GetModelValue(own)
        local ownClient = value(0, "clientNum")
        local board = ownClient ~= nil and boardScore(ownClient)
        if board == nil or board ~= ownScore then return end
        for _, st in ipairs(rows) do
            local c = tonumber(st.clientNum)
            if st.visible and c ~= nil and c >= 8 and st.row.Label3 then
                local s = boardScore(c)
                if s ~= nil and s ~= st.boardScore then
                    st.boardScore = s
                    pcall(function() st.row.Label3:setText(Engine.Localize(tostring(s))) end)
                    if not st.boardLogged then
                        st.boardLogged = true
                        log("score_rows_board_score_client" .. c .. "=" .. s)
                    end
                end
            elseif c == nil or c < 8 then
                st.boardScore = nil
            end
        end
    end
    if LUI.UITimer and LUI.UITimer.newElementTimer then
        self:addElement(LUI.UITimer.newElementTimer(1000, false, function() pcall(liveScores) end))
    end

    for clientNum = 0, 17 do
        for name, points in pairs(SCORE_CF_POINTS) do
            self:subscribeToModel(Engine.CreateModel(root, "PlayerList.client" .. clientNum .. ".score_cf_" .. name), function(model)
                local count = Engine.GetModelValue(model)
                if count == nil then return end
                for _, st in ipairs(rows) do
                    if st.visible and st.clientNum == clientNum then
                        local pts = points
                        local dp = Engine.GetModel(root, "hudItems.doublePointsActive")
                        if dp ~= nil and Engine.GetModelValue(dp) == 1 then pts = points * 2 end
                        if st.accounted ~= nil then st.accounted = st.accounted + pts end
                        self:addElement(LUI.UITimer.new(16 * count % 3, { name = "coop8_delayed_score", score = pts }, true, st.anchor))
                    end
                end
            end, false)
        end
    end
    log("score_rows_5to8_added")
end

local function hookScoreList()
    pcall(require, "ui.uieditor.widgets.HUD.ZM_Score.ZMScr")
    pcall(require, "ui.uieditor.widgets.HUD.ZM_Score.ZMScr_PlusPointsContainer")
    local class = CoD.ZMScr
    if not class or type(class.new) ~= "function" or class.coop8RowsHooked then return end
    class.coop8RowsHooked = true
    local stock = class.new
    class.new = function(menu, controller, ...)
        local widget = stock(menu, controller, ...)
        local ok, err = pcall(api.addScoreRows, widget, menu, controller)
        if not ok then log("score_rows_error_" .. tostring(err)) end
        return widget
    end
end

api.deviceImages = {
    uie_t7_zm_derriese_hud_ammo_dpadbase = true,
    uie_t7_zm_derriese_hud_ammo_dpadbasereflect = true,
    uie_t7_zm_derriese_hud_ammo_dpadbaseglowanim = true,
    uie_t7_zm_derriese_hud_ammo_dpadbase_left = true,
    uie_t7_zm_derriese_hud_ammo_projection_small = true,
    uie_t7_zm_derriese_hud_ammo_projection_lrg = true,
    uie_t7_zm_derriese_hud_ammo_projection_p1 = true,
    uie_t7_zm_derriese_hud_ammo_projection_p2 = true,
    uie_t7_zm_derriese_hud_ammo_projection_p3 = true,
    uie_t7_zm_derriese_hud_ammo_projection_mask = true,
}

local function tint(element, rgb)
    if not element or element.coop8Tint then return end
    element.coop8Tint = true
    local stock = element.setRGB
    element.coop8StockRGB = stock
    element.setRGB = function(self, r, g, b, ...)
        if type(r) == "number" and type(g) == "number" and r > 0.6 and g < 0.45 and (b or 0) < 0.45 then
            return stock(self, r, g, b, ...)
        end
        return stock(self, rgb[1], rgb[2], rgb[3])
    end
    element:setRGB(1, 1, 1)
end

local function hide(element)
    if not element or element.coop8Hidden then return end
    element.coop8Hidden = true
    local stock = element.setAlpha
    element.setAlpha = function(self) return stock(self, 0) end
    element:setAlpha(0)
end

local function idOf(element)
    local ok, id = pcall(function() return element.id end)
    return ok and id or nil
end

local function textOf(element)
    local ok, text = pcall(function() return element:getText() end)
    if ok and type(text) == "string" then return text end
    return nil
end

function api.heatReadout(container, digits, controller, rgb)
    local entries, clip, failed = {}, nil, 0
    each(digits, function(e)
        if not pcall(function() assert(e.setText and e.setAlpha and e.setRGB) end) then return end
        local ok, err = pcall(function()
            local x = {e = e, text = e.setText, alpha = e.setAlpha, rgb = e.coop8StockRGB or e.setRGB, tinted = e.setRGB}
            e.setText = function(self, s, ...)
                x.lastText, x.textDirty = s, true
                if container.coop8HeatActive then return end
                return x.text(self, s, ...)
            end
            e.setAlpha = function(self, a, ...)
                x.lastAlpha = a
                if container.coop8HeatActive then return end
                return x.alpha(self, a, ...)
            end
            e.setRGB = function(self, r, g, b, ...)
                x.lastRGB = {r, g, b}
                if container.coop8HeatActive then return end
                return x.tinted(self, r, g, b, ...)
            end
            entries[#entries + 1] = x
        end)
        if not ok then
            failed = failed + 1
            if failed == 1 then log("heat_wrap_error_" .. tostring(err)) end
        end
    end)
    if #entries == 0 then log("heat_no_texts") return end
    for _, name in ipairs({"Clip", "AmmoClip", "clip"}) do
        local ok, e = pcall(function() return digits[name] end)
        if ok and e then
            for _, x in ipairs(entries) do if x.e == e then clip = x end end
        end
    end
    clip = clip or entries[1]
    local names = {}
    for i, x in ipairs(entries) do
        names[#names + 1] = tostring(i) .. ":" .. tostring(idOf(x.e)) .. "=" .. tostring(textOf(x.e))
            .. (x == clip and "*" or "")
    end
    log("heat_texts_" .. table.concat(names, ",") .. "_failed" .. tostring(failed))

    local function enter()
        container.coop8HeatActive = true
        for _, x in ipairs(entries) do
            x.saved, x.textDirty, x.lastAlpha, x.lastRGB = textOf(x.e) or x.lastText, false, nil, nil
            if x ~= clip then x.text(x.e, "") end
        end
        clip.alpha(clip.e, 1)
    end
    local function leave()
        container.coop8HeatActive = false
        clip.tinted(clip.e, 1, 1, 1)
        for _, x in ipairs(entries) do
            local text = x.textDirty and x.lastText or x.saved
            if text ~= nil then x.text(x.e, text) end
            if x.lastAlpha ~= nil then x.alpha(x.e, x.lastAlpha) end
            if x.lastRGB then x.tinted(x.e, x.lastRGB[1], x.lastRGB[2], x.lastRGB[3]) end
        end
    end
    local function apply(value)
        value = tonumber(value) or 0
        if value <= 0 then
            if container.coop8HeatActive then leave() end
            return
        end
        if not container.coop8HeatActive then enter() end
        local heat = math.floor(value - 1)
        clip.text(clip.e, tostring(heat) .. "%")
        if heat >= 80 then clip.rgb(clip.e, 1, 0.16, 0.1)
        elseif heat >= 50 then clip.rgb(clip.e, 1, 0.62, 0.12)
        else clip.rgb(clip.e, rgb[1], rgb[2], rgb[3]) end
        if container.coop8HeatLogged ~= (heat >= 80 and 3 or heat >= 50 and 2 or 1) then
            container.coop8HeatLogged = heat >= 80 and 3 or heat >= 50 and 2 or 1
            log("heat_" .. tostring(heat) .. "_band" .. tostring(container.coop8HeatLogged))
        end
    end
    local root = Engine.GetModelForController(controller)
    local model = root and Engine.CreateModel(root, "trnz_jetgun_heat")
    if not model then log("heat_no_model_controller" .. tostring(controller)) return end
    container:subscribeToModel(model, function(m)
        local ok, err = pcall(apply, Engine.GetModelValue(m))
        if not ok then log("heat_error_" .. tostring(err)) end
    end, false)
end

function api.dressAmmo(container, controller)
    if not container or container.coop8TransitDressed then return end
    container.coop8TransitDressed = true
    local clientNum = Engine.GetClientNum and Engine.GetClientNum(controller) or 0
    local rgb = {api.color(clientNum)}
    local ammo, prop, digits, base
    each(container, function(e, parent)
        local id = idOf(e)
        if id == "ZmAmmoFactory" then ammo = e
        elseif id == "ZmAmmo_PropFactory" then prop = e
        elseif id == "ZmAmmo_ClipInfoFactory" then digits = e end
    end)
    local hidden, tinted = 0, 0
    if prop then
        each(prop, function(e)
            local name = e.coop8ImageName
            if name and api.deviceImages[name] then
                if name == "uie_t7_zm_derriese_hud_ammo_dpadbase" then base = e end
                hide(e)
                hidden = hidden + 1
            end
        end)
    end
    if base then
        local dpad = LUI.UIImage.new()

        dpad:setLeftRight(true, false, 111, 262)
        dpad:setTopBottom(true, false, 6, 157)
        dpad:setImage(RegisterImage("trnz_hud_dpad"))
        dpad:makeNotFocusable()
        dpad:addElementBefore(base)
        container.coop8TransitDpad = dpad
    end
    if digits then
        tint(digits, rgb)
        each(digits, function(e)
            local name = e.coop8ImageName
            local isText = pcall(function() assert(e.setText) end)
            if isText or name == "uie_t7_core_hud_mapwidget_panelglow" then
                tint(e, rgb)
                tinted = tinted + 1
            end
        end)
        local ok, err = pcall(api.heatReadout, container, digits, controller, rgb)
        if not ok then log("heat_setup_error_" .. tostring(err)) end
    end
    if ammo then

        local ok, child = pcall(function() return ammo:getFirstChild() end)
        while ok and child do
            if child.coop8ImageName == "uie_t7_core_hud_mapwidget_panelglow" then tint(child, rgb) end
            ok, child = pcall(function() return child:getNextSibling() end)
        end
    end
    log("ammo_dressed_client" .. tostring(clientNum) .. "_hidden=" .. hidden .. "_tinted=" .. tinted
        .. "_dpad=" .. tostring(base ~= nil) .. "_digits=" .. tostring(digits ~= nil))
end

local function hookAmmo()
    if Engine.GetCurrentMap() ~= api.transitMap then return end
    pcall(require, "ui.uieditor.widgets.HUD.ZM_AmmoWidgetFactory.ZmAmmoContainerFactory")
    local class = CoD.ZmAmmoContainerFactory
    if not class or type(class.new) ~= "function" or class.coop8ZmHudHooked then return end
    class.coop8ZmHudHooked = true
    local stock = class.new
    class.new = function(menu, controller, ...)
        local widget = stock(menu, controller, ...)
        local ok, err = pcall(api.dressAmmo, widget, controller)
        if not ok then log("ammo_error_" .. tostring(err)) end
        return widget
    end
end

local TAB_PAGE_ROWS, TAB_FLIP_MS = 8, 4300

local function tabTotal(info)
    local m = info and Engine.GetModel(info, "count")
    return (m and tonumber(Engine.GetModelValue(m))) or 0
end

local function tabRowsFor(page, total)
    if page >= 2 then return math.max(1, math.min(TAB_PAGE_ROWS, total - (page - 1) * TAB_PAGE_ROWS)) end
    return math.max(4, math.min(TAB_PAGE_ROWS, total))
end

local function ensureTabDataSource()
    if not DataSources or DataSources.Coop8ScoreboardPage then return DataSources ~= nil end
    DataSources.Coop8ScoreboardPage = {
        prepare = function(controller, list, filter)
            list.coop8Info = Engine.GetModel(Engine.GetGlobalModel(), "scoreboard.team1")
            list.coop8Page = list.coop8Page or 1
            if list.coop8CountSub then
                pcall(function() list:removeSubscription(list.coop8CountSub) end)
                list.coop8CountSub = nil
            end
            local countModel = list.coop8Info and Engine.GetModel(list.coop8Info, "count")
            if countModel then
                list.coop8CountSub = list:subscribeToModel(countModel, function()
                    if list.coop8OnCount then list.coop8OnCount() end
                end, false)
            end
        end,
        getCount = function(list)
            return tabRowsFor(list.coop8Page or 1, tabTotal(list.coop8Info))
        end,
        getItem = function(controller, list, index)
            local first = ((list.coop8Page or 1) - 1) * TAB_PAGE_ROWS
            return list.coop8Info and Engine.GetModel(list.coop8Info, first + index - 1)
        end
    }
    return true
end

function api.tabRows(widget)
    if not widget or widget.coop8TabRows then return end
    local lists = widget.ScoreboardFactionScoresListCP0
    local team1 = lists and lists.Team1
    if not team1 or not ensureTabDataSource() then return end
    widget.coop8TabRows = true
    local transit = widget.TransitPartsInventory ~= nil
    local label = LUI.UIText.new()
    label:setLeftRight(true, false, 841.5, 941.5)
    label:setTopBottom(true, false, 24, 44)
    label:setTTF("fonts/RefrigeratorDeluxe-Regular.ttf")
    label:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_RIGHT)
    label:setText("")
    label:setAlpha(0)
    widget:addElement(label)
    local open, timer = false, nil
    local function apply()
        local info = Engine.GetModel(Engine.GetGlobalModel(), "scoreboard.team1")
        local n = tabTotal(info)
        local pages = math.max(1, math.ceil(n / TAB_PAGE_ROWS))
        if (team1.coop8Page or 1) > pages then team1.coop8Page = 1 end
        local page = team1.coop8Page or 1
        local rows = tabRowsFor(page, n)
        team1:setVerticalCount(rows)
        team1:updateDataSource()
        if not transit and widget.ScoreboardWidgetButtonContainer then
            local top = 47 + rows * 26 + 1
            widget.ScoreboardWidgetButtonContainer:setTopBottom(true, false, top, top + 32)
        end
        label:setText(pages > 1 and (page .. "/" .. pages) or "")
        label:setAlpha((open and pages > 1) and 1 or 0)
        local key = rows .. "_" .. page .. "/" .. pages .. "_" .. n .. "_" .. tostring(open)
        if key ~= widget.coop8TabKey then
            widget.coop8TabKey = key
            local ms = 0
            pcall(function() ms = Engine.milliseconds() end)
            log("tab_rows=" .. rows .. "_page" .. page .. "/" .. pages .. "_players" .. n .. "_open" .. tostring(open) .. "_ms" .. tostring(ms))
        end
    end
    team1.coop8OnCount = function() pcall(apply) end
    team1.coop8Page = 1
    team1:setDataSource("Coop8ScoreboardPage")
    local function stopTimer()
        if timer then pcall(function() timer:close() end) end
        timer = nil
    end
    local function startTimer()
        stopTimer()
        if not (LUI.UITimer and LUI.UITimer.newElementTimer) then return end
        timer = LUI.UITimer.newElementTimer(TAB_FLIP_MS, false, function()
            if not open then return end
            local info = Engine.GetModel(Engine.GetGlobalModel(), "scoreboard.team1")
            if tabTotal(info) <= TAB_PAGE_ROWS then return end
            team1.coop8Page = ((team1.coop8Page or 1) % math.max(1, math.ceil(tabTotal(info) / TAB_PAGE_ROWS))) + 1
            pcall(apply)
        end)
        widget:addElement(timer)
    end
    local function onState(_, state)
        local nowOpen = state == "Visible" or state == "ForceVisible"
        if nowOpen and not open then
            open = true
            team1.coop8Page = 1
            pcall(apply)
            startTimer()
        elseif not nowOpen and open then
            open = false
            stopTimer()
            team1.coop8Page = 1
            pcall(apply)
        end
    end
    onState(widget, widget.currentState)
    LUI.OverrideFunction_CallOriginalFirst(widget, "setState", onState)
    pcall(apply)
end

local function hookTabRows()
    pcall(require, "ui.uieditor.widgets.Scoreboard.CP.ScoreboardWidgetCP")
    local class = CoD.ScoreboardWidgetCP
    if not class or type(class.new) ~= "function" or class.coop8TabRowsHooked then return end
    class.coop8TabRowsHooked = true
    local stock = class.new
    class.new = function(menu, controller, ...)
        local widget = stock(menu, controller, ...)
        local ok, err = pcall(api.tabRows, widget)
        if not ok then log("tab_rows_error_" .. tostring(err)) end
        return widget
    end
end

function api.install()
    pcall(trackImages)
    pcall(installColors)
    pcall(hookListings)
    pcall(hookAmmo)
    pcall(hookScoreList)
    pcall(hookTabRows)
    log("score_rows_hooked=" .. tostring(CoD.ZMScr and CoD.ZMScr.coop8RowsHooked))
    log("installed_colors=" .. tostring(api.colorsInstalled) .. "_images=" .. tostring(api.imagesTracked)
        .. "_ammo=" .. tostring(CoD.ZmAmmoContainerFactory and CoD.ZmAmmoContainerFactory.coop8ZmHudHooked))
end

return api
