local api = {}
local mapName = "zm_transit_1to1"
local CX, CY, STEP, SIZE, LABEL = 186, 81, 38, 40, 65
local PART_X, PART_STEP, PART_SIZE, PART_TOP = 132, 72, 64, -142
local names = {
    "Battery", "Dolly", "Car door", "Arm", "Switch box", "Lever", "PaP top", "PaP legs", "Fan", "Panel", "Mannequin",
    "Barrel", "Mower", "Ammo", "Spool", "Coil", "Wires", "Engine", "Gauges", "Handle", "Plow", "Hatch", "Ladder",
    "Elec. box", "Meteorite", "Scaffold", "Radio"
}
local amber, red = {0.92, 0.67, 0.30}, {1, 0.4, 0.3}

local function log(line)
    pcall(function() Engine.Exec(0, "coop8log_TRNZHUD:" .. tostring(line):gsub("%s", "_")) end)
end

local function partImage(id) return string.format("trnz_hud_part_%02d", id) end
local function has(flags, bit) return math.floor(flags / bit) % 2 == 1 end

local function text()
    local e = LUI.UIText.new()
    e:setTTF("fonts/escom.ttf")
    e:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER)
    e:setAlpha(0)
    e:makeNotFocusable()
    return e
end

local function slot(prop, dx, dy, key)
    local x, y = CX + dx * STEP, CY + dy * STEP
    local s = {icon = LUI.UIImage.new(), key = text(), timer = text()}
    s.icon:setLeftRight(true, false, x - SIZE / 2, x + SIZE / 2)
    s.icon:setTopBottom(true, false, y - SIZE / 2, y + SIZE / 2)
    s.icon:setAlpha(0)
    s.icon:makeNotFocusable()
    local kx, ky = CX + dx * LABEL, CY + dy * LABEL
    if dy < 0 then kx, ky = x - SIZE / 2 - 6, y end
    if dx < 0 then kx, ky = x, y + SIZE / 2 + 5 end
    s.key:setLeftRight(true, false, kx - 15, kx + 15)
    s.key:setTopBottom(true, false, ky - 6, ky + 6)
    s.key:setText(key)
    s.timer:setLeftRight(true, false, x - 22, x + 22)
    s.timer:setTopBottom(true, false, y - 7, y + 7)
    for _, e in ipairs({s.icon, s.key, s.timer}) do prop:addElement(e) end
    return s
end

local function drawSlot(s, image, left)
    s.icon:setAlpha(image and (left > 0 and 0.55 or 1) or 0)
    s.key:setAlpha(image and 1 or 0)
    s.timer:setAlpha(image and left > 0 and 1 or 0)
    if not image then return end
    s.icon:setImage(RegisterImage(image))
    if left > 0 then s.icon:setRGB(unpack(red)) else s.icon:setRGB(1, 1, 1) end
    if left > 0 then s.timer:setText(string.format("%d:%02d", math.floor(left / 60), left % 60)) end
end

local function gate(element, covered)
    if not element then return end
    local stock, wanted = element.setAlpha, 1
    element.setAlpha = function(self, a, ...)
        wanted = a
        return stock(self, covered() and 0 or a, ...)
    end
    return function() stock(element, covered() and 0 or wanted) end
end

local function partSpot(menu, index)
    local x = PART_X + (index - 1) * PART_STEP
    local s = {icon = LUI.UIImage.new(), label = text()}
    s.icon:setLeftRight(true, false, x, x + PART_SIZE)
    s.icon:setTopBottom(false, true, PART_TOP, PART_TOP + PART_SIZE)
    s.icon:setAlpha(0)
    s.icon:makeNotFocusable()
    s.label:setLeftRight(true, false, x - 4, x + PART_SIZE + 4)
    s.label:setTopBottom(false, true, PART_TOP + PART_SIZE, PART_TOP + PART_SIZE + 11)
    menu:addElement(s.icon)
    menu:addElement(s.label)
    return s
end

local shownBits = {"BIT_HUD_VISIBLE", "BIT_WEAPON_HUD_VISIBLE"}
local hiddenBits = {"BIT_HUD_HARDCORE", "BIT_GAME_ENDED", "BIT_DEMO_CAMERA_MODE_MOVIECAM", "BIT_DEMO_ALL_GAME_HUD_HIDDEN",
    "BIT_IN_KILLCAM", "BIT_IS_FLASH_BANGED", "BIT_UI_ACTIVE", "BIT_IS_SCOPED", "BIT_IN_VEHICLE", "BIT_IN_GUIDED_MISSILE",
    "BIT_SCOREBOARD_OPEN", "BIT_IN_REMOTE_KILLSTREAK_STATIC", "BIT_EMP_ACTIVE"}

local function hudVisible(controller)
    for _, b in ipairs(shownBits) do
        if not Engine.IsVisibilityBitSet(controller, Enum.UIVisibilityBit[b]) then return false end
    end
    for _, b in ipairs(hiddenBits) do
        if Engine.IsVisibilityBitSet(controller, Enum.UIVisibilityBit[b]) then return false end
    end
    return true
end

function api.attach(menu, container, controller)
    if not container or container.coop8TrnzHudDone then return end
    container.coop8TrnzHudDone = true
    local prop = container.ZmAmmo and container.ZmAmmo.ZmAmmoProp0
    if not prop then log("no_prop") return end
    local state = {0, 0, 0, 0, 0, 0, 0}
    local up = slot(prop, 0, -1, "[{+actionslot 1}]")
    local right = slot(prop, 1, 0, "[{+actionslot 4}]")
    local down = slot(prop, 0, 1, "[{+actionslot 2}]")
    local left = slot(prop, -1, 0, "[{+actionslot 3}]")
    local rockets = text()
    rockets:setLeftRight(true, false, CX + 6, CX + 22)
    rockets:setTopBottom(true, false, CY + STEP + 8, CY + STEP + 20)
    rockets:setRGB(1, 0.75, 0.3)
    prop:addElement(rockets)
    local health = LUI.UIImage.new()
    health:setRGB(0.3, 0.9, 1)
    health:setAlpha(0)
    health:makeNotFocusable()
    prop:addElement(health)
    local function drawHealth()
        local model = Engine.GetModel(Engine.GetModelForController(controller), "zmInventory.shield_health")
        local v = math.max(0, math.min(1, tonumber(model and Engine.GetModelValue(model)) or 0))

        local x, bottom = CX - SIZE / 2 - 6, CY + STEP + SIZE / 2
        health:setLeftRight(true, false, x, x + 3)
        health:setTopBottom(true, false, bottom - SIZE * v, bottom)
        health:setAlpha(has(state[3], 8) and v > 0 and 0.9 or 0)
    end

    local function always() return true end
    local function tool() return state[3] % 4 ~= 0 end
    local function jet() return has(state[3], 16) end
    local gates = {}
    for _, g in ipairs({{"DpadIconShield", always}, {"DpadIconBgm", tool}, {"DpadAmmoNumbersTop", tool},
        {"DpadIconMine", jet}, {"DpadAmmoNumbersRight", jet}}) do
        gates[#gates + 1] = gate(prop[g[1]], g[2])
    end
    local held, dropped = partSpot(menu, 1), partSpot(menu, 2)
    local function drawPart(s, id, label, rgb, alpha)
        local show = names[id] and hudVisible(controller)
        s.icon:setAlpha(show and alpha or 0)
        s.label:setAlpha(show and 1 or 0)
        if not show then return end
        s.icon:setImage(RegisterImage(partImage(id)))
        s.icon:setRGB(unpack(label and rgb or {1, 1, 1}))
        s.label:setRGB(unpack(rgb))
        s.label:setText(label or names[id])
    end
    local function draw()
        local f = state[3]
        drawSlot(up, has(f, 1) and "trnz_turbine_icon" or has(f, 2) and partImage(15) or nil, state[5])
        drawSlot(left, has(f, 4) and partImage(13) or nil, state[6])
        drawSlot(down, has(f, 8) and partImage(3) or nil, 0)
        drawSlot(right, has(f, 16) and "trnz_jetgun_icon" or nil, state[7])
        rockets:setAlpha(has(f, 8) and 1 or 0)
        rockets:setText(tostring(state[4]))
        drawHealth()
        for _, g in ipairs(gates) do g() end
        drawPart(held, state[1], nil, amber, 1)
        drawPart(dropped, state[2], "DROPPED", red, 0.6)
    end
    local function safe(f) return function(...)
        local ok, err = pcall(f, ...)
        if not ok then log("error_" .. tostring(err)) end
    end end
    local shown
    container:subscribeToGlobalModel(controller, "PerController", "scriptNotify", safe(function(model)
        if Engine.GetModelValue(model) ~= "transit_hud" then return end
        local args = (CoD.GetScriptNotifyData and CoD.GetScriptNotifyData(model)) or {}
        for i = 1, 7 do state[i] = tonumber(args[i]) or 0 end
        local key = table.concat(state, ",")
        if key == shown then return end
        shown = key
        draw()
        local brief = state[1] .. "/" .. state[2] .. "/" .. state[3]
        if brief ~= api.logged then api.logged = brief; log(brief) end
    end))
    local root = Engine.GetModelForController(controller)
    container:subscribeToModel(Engine.CreateModel(root, "zmInventory.shield_health"), safe(drawHealth), false)
    for _, list in ipairs({shownBits, hiddenBits}) do
        for _, b in ipairs(list) do
            container:subscribeToModel(Engine.CreateModel(root, "UIVisibilityBit." .. Enum.UIVisibilityBit[b]), safe(draw), false)
        end
    end

    LUI.OverrideFunction_CallOriginalSecond(container, "close", function()
        for _, e in ipairs({held.icon, held.label, dropped.icon, dropped.label, rockets, health}) do e:close() end
        for _, s in ipairs({up, right, down, left}) do s.icon:close() s.key:close() s.timer:close() end
    end)
    draw()
    log("attached")
end

function api.install()
    if Engine.GetCurrentMap() ~= mapName then return end
    pcall(require, "ui.uieditor.widgets.HUD.ZM_AmmoWidgetFactory.ZmAmmoContainerFactory")
    local class = CoD.ZmAmmoContainerFactory
    if not class or type(class.new) ~= "function" or class.coop8TrnzHudHooked then return end
    class.coop8TrnzHudHooked = true
    local previous = class.new
    class.new = function(menu, controller, ...)
        local widget = previous(menu, controller, ...)
        local ok, err = pcall(api.attach, menu, widget, controller)
        if not ok then log("attach_error_" .. tostring(err)) end
        return widget
    end
end

return api
