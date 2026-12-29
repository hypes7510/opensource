CoD.Coop8 = CoD.Coop8 or {}
local P = CoD.Coop8.Presets or {}
CoD.Coop8.Presets = P
if P.installed then return P end
P.installed = true
local D = require("ui.coop8.settings_save")

local function log(text) if CoD.Coop8.log then pcall(CoD.Coop8.log, "PRESETS:" .. text) end end
local ORANGE, WHITE, GREY, DIM = { 1, 0.55, 0.12 }, { 0.94, 0.94, 0.94 }, { 0.59, 0.6, 0.64 }, { 0.35, 0.36, 0.39 }
local LINE = { 0.23, 0.24, 0.27 }
local FONT, THIN = "fonts/UnitedSansSmCdBd.ttf", "fonts/UnitedSansSmCdMd.ttf"
local A = Enum.LUIAlignment
local LEFT, CENTER, RIGHT = A.LUI_ALIGNMENT_LEFT, A.LUI_ALIGNMENT_CENTER, A.LUI_ALIGNMENT_RIGHT

local X0, CARD_W, GAP, TOP, CARD_H = 73, 269, 19, 151, 373
local STRIP = 548
local state = P.state or { mode = nil, note = "" }
P.state = state
state.mode = nil
P.tiles, P.graveyard, P.outline = {}, {}, {}

local function place(e, l, t, w, h) e:setLeftRight(true, false, l, l + w); e:setTopBottom(true, false, t, t + h) end
local function box(parent, l, t, w, h, rgb, alpha)
    local e = LUI.UIImage.new()
    place(e, l, t, w, h)
    e:setRGB(rgb[1], rgb[2], rgb[3]); e:setAlpha(alpha or 1)
    e:makeNotFocusable(); e:setHandleMouse(false)
    parent:addElement(e)
    return e
end
local function frame(parent, l, t, w, h, rgb, thick)
    return { box(parent, l, t, w, thick, rgb), box(parent, l, t + h - thick, w, thick, rgb),
        box(parent, l, t, thick, h, rgb), box(parent, l + w - thick, t, thick, h, rgb) }
end
local function text(parent, font, size, l, t, w, value, rgb, align)
    local e = LUI.UIText.new()
    place(e, l, t, w, size)
    pcall(e.setTTF, e, font)
    e:setAlignment(align or LEFT)
    e:setRGB(rgb[1], rgb[2], rgb[3])
    e:setText(value or ""); e:makeNotFocusable(); e:setHandleMouse(false)
    parent:addElement(e)
    return e
end
local function area(parent)
    local e = LUI.UIElement.new()
    e:setLeftRight(true, true, 0, 0); e:setTopBottom(true, true, 0, 0)
    e:setMouseDisabled(false); e:setHandleMouse(true); e:setHandleMouseButton(false)
    if e.setForceMouseEventDispatch then e:setForceMouseEventDispatch(true) end
    parent:addElement(e)
    return e
end

local function tile(parent, id, l, t, w, h, label, size, off, modal, fn)
    local e = LUI.UIElement.new()
    place(e, l, t, w, h)
    e:setMouseDisabled(false); e:setHandleMouse(true); e:setHandleMouseButton(true)
    local bg = LUI.UIImage.new()
    bg:setLeftRight(true, true, 0, 0); bg:setTopBottom(true, true, 0, 0); bg:makeNotFocusable(); bg:setHandleMouse(false)
    e:addElement(bg)
    local edge = LUI.UIImage.new()
    edge:setLeftRight(true, true, 0, 0); edge:setTopBottom(false, true, -3, 0); edge:setRGB(ORANGE[1], ORANGE[2], ORANGE[3])
    edge:makeNotFocusable(); edge:setHandleMouse(false)
    e:addElement(edge)
    local txt = LUI.UIText.new()
    txt:setLeftRight(true, true, 2, -2); txt:setTopBottom(false, false, -size / 2, size / 2)
    pcall(txt.setTTF, txt, FONT); txt:setAlignment(CENTER); txt:setText(label); txt:makeNotFocusable(); txt:setHandleMouse(false)
    e:addElement(txt)
    e.c8id, e.c8rect, e.c8modal, e.c8off, e.c8label = id, { l, t, w, h }, modal and true or false, off and true or false, label
    function e.c8paint(on)
        if off then bg:setRGB(0.12, 0.125, 0.145) elseif on then bg:setRGB(0.7, 0.345, 0.063) else bg:setRGB(0.19, 0.2, 0.23) end
        local c = off and DIM or WHITE
        txt:setRGB(c[1], c[2], c[3]); edge:setAlpha(on and not off and 1 or 0)
    end
    e.c8paint(false)
    function e.c8activate(controller)
        if e.c8gone or off or P.pending or P.busy or e.c8modal ~= (state.mode ~= nil) then return end
        P.focus(e)
        P.pending = function() log("click_" .. id); fn(controller) end
    end
    e:registerEventHandler("mouseenter", function() if not e.c8gone then P.focus(e) end return true end)
    e:registerEventHandler("mouseleave", function() return true end)
    e:registerEventHandler("leftmousedown", function() return true end)
    e:registerEventHandler("leftmouseup", function(_, event)
        if e.c8gone then return true end
        if type(event) == "table" and event.inside == false then return false end
        e.c8activate(type(event) == "table" and event.controller or nil)
        return true
    end)
    parent:addElement(e)
    P.tiles[#P.tiles + 1] = e
    return e
end

local function live()
    local out = {}
    for _, e in ipairs(P.tiles) do
        if not e.c8gone and not e.c8off and e.c8modal == (state.mode ~= nil) then out[#out + 1] = e end
    end
    return out
end
function P.focus(e)
    if e.c8off or e.c8modal ~= (state.mode ~= nil) then return end
    if P.focused and P.focused ~= e and not P.focused.c8gone then P.focused.c8paint(false) end
    P.focused = e; e.c8paint(true)
    P.focusId = e.c8id
    local n = state.mode and state.slot or tonumber(string.match(e.c8id, "(%d)$"))
    for i, list in pairs(P.outline) do for _, line in ipairs(list) do line:setAlpha(i == n and 1 or 0) end end
end
function P.focusOn(id)
    for _, e in ipairs(live()) do if e.c8id == id then P.focus(e) return true end end
    local first = live()[1]
    if first then P.focus(first) end
    return false
end
function P.move(dx, dy)
    local f = P.focused
    if not f or f.c8gone or f.c8modal ~= (state.mode ~= nil) then P.focusOn(P.focusId) return end
    local function mid(e) return e.c8rect[1] + e.c8rect[3] / 2, e.c8rect[2] + e.c8rect[4] / 2 end
    local x, y = mid(f)
    local best, score

    for pass = 1, dx ~= 0 and 2 or 1 do
        for _, e in ipairs(live()) do
            local ex, ey = mid(e)
            local along = dx ~= 0 and (ex - x) * dx or (ey - y) * dy
            local across = dx ~= 0 and math.abs(ey - y) or math.abs(ex - x)
            local inLine = across < (dx ~= 0 and (e.c8rect[4] + f.c8rect[4]) or (e.c8rect[3] + f.c8rect[3])) / 2
            if e ~= f and along > 4 and (inLine or pass == 2) then
                local s = along + across * 2.5
                if not score or s < score then best, score = e, s end
            end
        end
        if best then break end
    end
    if best then P.focus(best) end
end

local function clear(e)
    local ok, child = pcall(e.getFirstChild, e)
    while ok and child do
        local okN, nextChild = pcall(child.getNextSibling, child)
        if not child.c8gone then
            child.c8gone = true
            pcall(child.setAlpha, child, 0); pcall(child.setHandleMouse, child, false); pcall(child.setHandleMouseButton, child, false)
            pcall(child.setMouseDisabled, child, true); pcall(child.makeNotFocusable, child)
            table.insert(P.graveyard, { e = child, ticks = 30 })
        end
        child = okN and nextChild or nil
    end
    local keep = {}
    for _, t in ipairs(P.tiles) do if not t.c8gone then keep[#keep + 1] = t end end
    P.tiles = keep
end
local function sweep()
    local keep = {}
    for _, g in ipairs(P.graveyard) do
        g.ticks = g.ticks - 1
        if g.ticks <= 0 then pcall(g.e.close, g.e) else keep[#keep + 1] = g end
    end
    P.graveyard = keep
end

local function kitStore() return CoD.Coop8.KitStore end
local function loaded() local s = kitStore(); return s and (s.ready or s.off) end

local function hosting()
    if Engine.IsLobbyHost and Enum.LobbyType then
        local ok, host = pcall(Engine.IsLobbyHost, Enum.LobbyType.LOBBY_TYPE_GAME)
        if ok and host ~= nil then return host end
    end
    return true
end
local function redraw(focusId)
    P.draw()
    P.focusOn(focusId or P.focusId)
end
local function setMode(mode, slot) state.mode, state.slot = mode, slot end

local function doSave(n)
    D.save(n, P.api)
    state.note = "Saved in " .. D.name(n) .. "."
    if kitStore() and kitStore().off then state.note = state.note .. " It will be gone when the game closes: the VIIIPlay helper is not running." end
end
local function card(n)
    local x = X0 + (n - 1) * (CARD_W + GAP)
    local ready, used = loaded(), D.read(n) ~= nil
    box(P.cards, x, TOP, CARD_W, CARD_H, used and { 0.11, 0.118, 0.14 } or { 0.086, 0.094, 0.114 }, 0.97)
    frame(P.cards, x, TOP, CARD_W, CARD_H, LINE, 1)
    P.outline[n] = frame(P.cards, x, TOP, CARD_W, CARD_H, ORANGE, 2)
    for _, e in ipairs(P.outline[n]) do e:setAlpha(0) end
    text(P.cards, FONT, 15, x + 16, TOP + 13, CARD_W - 32, "PRESET " .. n, used and ORANGE or GREY)
    text(P.cards, FONT, 26, x + 16, TOP + 33, CARD_W - 32, D.name(n), used and WHITE or GREY)
    box(P.cards, x + 16, TOP + 72, CARD_W - 32, 1, LINE)
    if used then
        local list = D.differences(n, P.api.options)
        text(P.cards, FONT, 13, x + 16, TOP + 81, CARD_W - 32, #list > 0 and "DIFFERENT FROM DEFAULT" or "ALL SETTINGS AT DEFAULT", GREY)
        local show = #list > 5 and 4 or #list
        for i = 1, show do text(P.cards, THIN, 18, x + 16, TOP + 101 + (i - 1) * 23, CARD_W - 32, list[i], WHITE) end
        if #list > show then text(P.cards, THIN, 18, x + 16, TOP + 101 + show * 23, CARD_W - 32, "+ " .. (#list - show) .. " more changes", GREY) end
    else
        text(P.cards, FONT, 26, x, TOP + 124, CARD_W, ready and "EMPTY" or "LOADING", DIM, CENTER)
        text(P.cards, THIN, 16, x, TOP + 157, CARD_W, ready and "Nothing saved here yet" or "Reading your saved presets", DIM, CENTER)
    end
    local function button(i, id, label, off, fn)
        tile(P.cards, id .. n, x + 16, TOP + 244 + i * 41, CARD_W - 32, 33, label, 17, off or not ready, false, fn)
    end
    button(0, "load", "LOAD", not used, function(controller)
        if not hosting() then state.note = "Only the host of the lobby can change these settings."
        elseif D.load(n, controller or P.controller, P.api) then state.note = "Loaded " .. D.name(n) .. "." end
        redraw()
    end)
    button(1, "save", "SAVE CURRENT SETTINGS", false, function()
        if used then setMode("replace", n); redraw("cancel") else doSave(n); redraw() end
    end)
    button(2, "rename", "RENAME", false, function()
        setMode("rename", n); state.name = D.name(n); state.fresh = true
        redraw("key_A")
    end)
end

local function drawReplace(n)
    box(P.strip, X0, STRIP + 21, 575, 87, { 0.133, 0.14, 0.17 }); frame(P.strip, X0, STRIP + 21, 575, 87, ORANGE, 1)
    text(P.strip, FONT, 20, X0 + 16, STRIP + 31, 543, 'Replace "' .. D.name(n) .. '" with your current settings?', WHITE)
    text(P.strip, THIN, 15, X0 + 16, STRIP + 57, 290, "The old settings in this slot are lost.", GREY)
    tile(P.strip, "replace", X0 + 300, STRIP + 71, 123, 29, "REPLACE", 16, false, true, function() setMode(nil); doSave(n); redraw("save" .. n) end)
    tile(P.strip, "cancel", X0 + 440, STRIP + 71, 123, 29, "CANCEL", 16, false, true, function() setMode(nil); state.note = "Nothing was changed."; redraw("save" .. n) end)
end

local function showName()
    if P.nameText then P.nameText:setText(state.name .. "|") end
    if P.nameCount then P.nameCount:setText(#state.name .. " / " .. D.NAME_MAX) end
end
function P.type(c)
    if state.mode ~= "rename" then return end
    if state.fresh and c ~= "DEL" then state.name = "" end
    state.fresh = false
    if c == "DEL" then state.name = string.sub(state.name, 1, -2)
    elseif #state.name < D.NAME_MAX then
        if c == " " and (state.name == "" or string.sub(state.name, -1) == " ") then return showName() end
        if string.match(c, "[A-Za-z]") then
            local before = string.sub(state.name, -1)
            c = (before == "" or before == " " or before == "-") and string.upper(c) or string.lower(c)
        end
        state.name = state.name .. c
    end
    showName()
end
local function endRename(keep)
    local n = state.slot
    if keep then D.rename(n, state.name); state.note = "Preset " .. n .. " is now called " .. D.name(n) .. "." else state.note = "" end
    setMode(nil)
    redraw("rename" .. n)
end
local KEYS = { "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z",
    "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "-", "SPACE", "DEL" }
local function drawRename()
    box(P.strip, X0, STRIP + 21, 575, 87, { 0.133, 0.14, 0.17 }); frame(P.strip, X0, STRIP + 21, 575, 87, ORANGE, 1)
    for i, key in ipairs(KEYS) do
        local col, row = (i - 1) % 13, math.floor((i - 1) / 13)
        tile(P.strip, "key_" .. key, X0 + 5 + col * 43.6, STRIP + 26 + row * 26.4, 41, 24, key, #key > 1 and 12 or 17, false, true, function()
            P.type(key == "SPACE" and " " or key)
        end)
    end
    local x = 675
    box(P.strip, x, STRIP + 21, 532, 87, { 0.133, 0.14, 0.17 }); frame(P.strip, x, STRIP + 21, 532, 87, ORANGE, 1)
    box(P.strip, x + 16, STRIP + 33, 330, 34, { 0.055, 0.06, 0.07 })
    P.nameText = text(P.strip, FONT, 21, x + 26, STRIP + 39, 250, "", WHITE)
    P.nameCount = text(P.strip, THIN, 14, x + 270, STRIP + 43, 68, "", GREY, RIGHT)
    tile(P.strip, "done", x + 356, STRIP + 33, 76, 34, "DONE", 16, false, true, function() endRename(true) end)
    tile(P.strip, "cancel", x + 440, STRIP + 33, 76, 34, "CANCEL", 15, false, true, function() endRename(false) end)
    text(P.strip, THIN, 15, x + 16, STRIP + 77, 500, "Letters, numbers, spaces, hyphens. Type, or pick with a controller.", GREY)
    showName()
end

function P.draw()
    clear(P.cards); clear(P.strip)
    P.nameText, P.nameCount, P.outline = nil, nil, {}
    for n = 1, D.SLOTS do card(n) end
    if state.mode == "replace" then drawReplace(state.slot)
    elseif state.mode == "rename" then drawRename()
    elseif state.note ~= "" then text(P.strip, FONT, 19, X0, STRIP + 24, 1134, state.note, ORANGE) end
end

local function bindKeys(menu, controller)
    local bits = Engine.CreateModel(Engine.GetModelForController(controller), "KeyPressBits")
    local function bind(name, c)
        local model = Engine.GetModel(bits, name)
        if not model then model = Engine.CreateModel(bits, name); Engine.SetModelValue(model, 0) end
        local down = false
        menu:subscribeToModel(model, function(m)
            local v = tonumber(Engine.GetModelValue(m))
            local now = v ~= nil and v % 2 == 1
            if now and not down and state.mode == "rename" and not menu.c8closed then
                P.type(c)
                if P.focusId ~= "done" then P.focusOn("done") end
            end
            down = now
        end, false)
    end
    for i = 0, 25 do local c = string.char(65 + i); bind(c, c) end
    for i = 0, 9 do bind(tostring(i), tostring(i)) end
    bind("SPACE", " "); bind("-", "-"); bind("BACKSPACE", "DEL")
end

LUI.createMenu.Coop8Presets = function(controller)
    local self = CoD.Menu.NewForUIEditor("Coop8Presets")
    self:setOwner(controller)
    self:setLeftRight(true, true, 0, 0); self:setTopBottom(true, true, 0, 0)
    self:setMouseDisabled(false); self:setHandleMouse(true); self:setHandleMouseButton(false)
    if self.setForceMouseEventDispatch then self:setForceMouseEventDispatch(true) end
    self.disablePopupOpenCloseAnim = true
    P.menu, P.controller = self, controller
    P.tiles, P.graveyard, P.pending, P.busy, P.focused, P.focusId = {}, {}, nil, false, nil, "load1"
    state.mode, state.note = nil, ""

    box(self, 0, 0, 1280, 720, { 0.05, 0.053, 0.066 }, 1); box(self, 0, 0, 1280, 3, ORANGE)
    text(self, FONT, 38, X0, 28, 800, "VIIIPLAY SETTINGS", WHITE)
    text(self, FONT, 23, X0, 74, 800, "PRESETS", ORANGE)
    text(self, THIN, 17, X0, 107, 1134, "A preset keeps every row of VIIIPLAY SETTINGS, bots and zombie limit too. Weapon kits are never changed.", GREY)
    box(self, 0, 679, 1280, 41, { 0.03, 0.035, 0.043 })
    text(self, THIN, 17, X0, 690, 900, "ENTER / A  Select      ESC / B  Back to VIIIPLAY SETTINGS", GREY)
    P.cards, P.strip = area(self), area(self)
    P.draw(); P.focusOn("load1")

    local tick = LUI.UITimer.newElementTimer(16, false, function()
        local action = P.pending
        P.pending = nil
        if action then
            P.busy = true
            local ok, err = pcall(action)
            P.busy = false
            if not ok then log("error_" .. tostring(err)); setMode(nil); pcall(redraw) end
        end
        sweep()
    end)
    self:addElement(tick)

    local B = Enum.LUIButton
    local function key(button, shortcut, fn)
        self:AddButtonCallbackFunction(self, controller, button, shortcut, function(_, _, ctrl)
            pcall(fn, type(ctrl) == "number" and ctrl or controller)
            return true
        end, function() return false end, false)
    end
    key(B.LUI_KEY_UP, "UPARROW", function() P.move(0, -1) end)
    key(B.LUI_KEY_DOWN, "DOWNARROW", function() P.move(0, 1) end)
    key(B.LUI_KEY_LEFT, "LEFTARROW", function() P.move(-1, 0) end)
    key(B.LUI_KEY_RIGHT, "RIGHTARROW", function() P.move(1, 0) end)
    key(B.LUI_KEY_XBA_PSCROSS, "ENTER", function(ctrl) if P.focused and not P.focused.c8gone then P.focused.c8activate(ctrl) end end)

    key(B.LUI_KEY_XBB_PSCIRCLE, nil, function()
        if state.mode == "rename" then P.pending = function() endRename(false) end
        elseif state.mode then P.pending = function() local n = state.slot; setMode(nil); redraw("save" .. n) end
        else
            self.c8closed = true
            pcall(GoBack, self, controller)
        end
    end)
    local okKeys, err = pcall(bindKeys, self, controller)
    if not okKeys then log("typing_off_" .. tostring(err)) end
    if not loaded() and kitStore() then
        kitStore().whenReady(function() if P.menu == self and not self.c8closed and not P.pending then P.pending = function() redraw() end end end)
    end
    pcall(LUI.OverrideFunction_CallOriginalFirst, self, "close", function()
        self.c8closed = true
        local page = CoD.Coop8.SettingsMenu
        if page and page.refreshPage then pcall(page.refreshPage) end
    end)
    log("open")
    return self
end

function P.open(menu, controller, api)
    P.api = api
    return OpenOverlay(menu, "Coop8Presets", controller)
end
return P
