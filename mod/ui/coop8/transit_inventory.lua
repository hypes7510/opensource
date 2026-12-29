local api = {}
local mapName = "zm_transit_1to1"
local ownPath = "zmInventory.transitCarriedPart"
local sharedPath = "zmInventory.transitParts"
local upPath = "zmInventory.transitPlayerUp"
local eventName = "transit_parts"
local amber = {0.92, 0.67, 0.30}
local paper = {0.70, 0.61, 0.45}
local tileDark = {0.28, 0.23, 0.15}
local builtTint = {0.52, 0.48, 0.41}
local PART_BASE, MASK_BITS, SLOTS, PAP_BATTERY = 28, 14, 28, 28
local names = {
    "Battery", "Shield dolly", "Shield door", "Power switch arm",
    "Power switch box", "Power switch lever", "Pack-a-Punch machine",
    "Pack-a-Punch legs", "Turbine fan", "Turbine panel", "Turbine body",
    "Turret barrel", "Turret base", "Turret ammunition", "Trap spool",
    "Trap coil", "Jet Gun wires", "Jet Gun engine", "Jet Gun gauges",
    "Jet Gun handle", "Bus plow", "Bus roof hatch", "Bus ladder",
    "Navcard electrical box", "Meteorite", "Navcard scaffold", "Navcard radio"
}

local groups = {
    {title="01  DEPOT", x=0, y=32, w=160,
        recipes={{name="TURBINE", ids={9,10,11}}}},
    {title="02  DINER", x=167, y=32, w=160,
        recipes={{name="ZOMBIE SHIELD", ids={2,3}}}},
    {title="03  FARM", x=334, y=32, w=160,
        recipes={{name="TURRET", ids={12,13,14}}}},
    {title="04  POWER", x=501, y=32, w=160,
        recipes={{name="POWER SWITCH", ids={4,5,6}}, {name="ELECTRIC TRAP", ids={15,16,1}}}},
    {title="05  TOWN", x=668, y=32, w=160,
        recipes={{name="PACK-A-PUNCH", ids={7,8,PAP_BATTERY}}, {name="JET GUN", ids={17,18,19,20}}}},
    {title="BUS UPGRADES", x=0, y=160, w=410,
        recipes={{name="PLOW  /  HATCH  /  LADDER", ids={21,22,23}}}},
    {title="NAVCARD TABLE", x=417, y=160, w=411,
        recipes={{name="ELECTRICAL BOX  /  METEORITE  /  SCAFFOLD  /  RADIO", ids={24,25,26,27}}}}
}

local function log(line)

    pcall(Engine.Exec, 0, "coop8log_TRNZPARTS:" .. string.gsub(string.sub(tostring(line), 1, 180), "%s", "_"))
end

local function bounds(element, x, y, width, height)
    element:setLeftRight(true, false, x, x + width)
    element:setTopBottom(true, false, y, y + height)
    element:makeNotFocusable()
end

local function image(parent, x, y, width, height, rgb, alpha)
    local element = LUI.UIImage.new()
    bounds(element, x, y, width, height)
    element:setRGB(unpack(rgb))
    element:setAlpha(alpha or 1)
    parent:addElement(element)
    parent.transitChildren[#parent.transitChildren+1] = element
    return element
end

local function text(parent, value, x, y, width, height, rgb, align)
    local element = LUI.UIText.new()
    bounds(element, x, y, width, height)
    element:setTTF("fonts/escom.ttf")
    element:setAlignment(align or Enum.LUIAlignment.LUI_ALIGNMENT_LEFT)
    element:setRGB(unpack(rgb or paper))
    element:setText(value)
    parent:addElement(element)
    parent.transitChildren[#parent.transitChildren+1] = element
    return element
end

local function normalize(value)
    if type(value) ~= "number" or value ~= math.floor(value) or value < 1 or value > 27 then
        return 0
    end
    return value
end

local function colorOf(client)
    local hud = CoD.Coop8ZmHud
    if hud and type(hud.color) == "function" then return hud.color(client) end
    local ok, r, g, b = pcall(function() return ZombieClientScoreboardColor(client) end)
    if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
    return 1, 1, 1
end

local function shortName(name, limit)
    name = string.gsub(name or "", "%^%d", "")
    local count = 0
    for i = 1, #name do
        local byte = string.byte(name, i)
        if byte < 128 or byte > 191 then
            count = count + 1
            if count > limit then return string.sub(name, 1, i - 1) end
        end
    end
    return name
end

local function nameOf(controller, client)
    local ok, name = pcall(function() return GetClientName(controller, client) end)
    if ok and type(name) == "string" and name ~= "" then return name end
    return "P" .. (client + 1)
end

local function ownClient(controller)
    local ok, client = pcall(function() return Engine.GetClientNum(controller) end)
    return ok and tonumber(client) or 0
end

function api.decode(value)
    if type(value) ~= "string" then return nil end
    local n = {}
    for word in string.gmatch(value, "[^,]+") do n[#n+1] = tonumber(word) end
    if #n ~= 6 then return nil end
    local held, built = {}, {}
    for client = 0, 15 do
        local word = n[math.floor(client / 4) + 1]
        local id = normalize(math.floor(word / PART_BASE ^ (client % 4)) % PART_BASE)
        if id > 0 then held[client] = id end
    end
    for slot = 1, SLOTS do
        local word = n[5 + math.floor((slot - 1) / MASK_BITS)]
        if math.floor(word / 2 ^ ((slot - 1) % MASK_BITS)) % 2 == 1 then built[slot] = true end
    end
    return held, built
end

function api.assign(held, built)
    local holder = {}
    for client = 0, 15 do
        local id = held[client]
        if id then
            local tiles = id == 1 and {1, PAP_BATTERY} or {id}
            local pick
            for _, slot in ipairs(tiles) do
                if not pick and holder[slot] == nil and not built[slot] then pick = slot end
            end
            for _, slot in ipairs(tiles) do
                if not pick and holder[slot] == nil then pick = slot end
            end
            if pick then holder[pick] = client end
        end
    end
    return holder
end

local function addTile(panel, slot, x, y, size, caption)
    local tile = {
        frame = image(panel, x-2, y-2, size+4, size+4, amber, 0),
        back = image(panel, x, y, size, size, tileDark, 0),
        icon = image(panel, x, y, size, size, {0,0,0}),
        caption = text(panel, "", caption.x, caption.y, caption.w, caption.h, paper, caption.align),
        limit = math.floor(caption.w / (caption.h * 0.55))
    }
    tile.icon:setImage(RegisterImage(string.format("trnz_hud_part_%02d", slot == PAP_BATTERY and 1 or slot)))
    tile.icon.transitPartId = slot
    panel.tiles[slot] = tile
end

local function drawTile(tile, client, built, controller, me)
    if client ~= nil then
        local r, g, b = colorOf(client)
        tile.frame:setRGB(r, g, b)
        tile.frame:setAlpha(1)
        tile.back:setRGB(r * 0.28, g * 0.28, b * 0.28)
        tile.back:setAlpha(1)
        tile.icon:setRGB(1, 1, 1)
        tile.caption:setRGB(r, g, b)
        tile.caption:setText(client == me and "YOU" or shortName(nameOf(controller, client), tile.limit))
        return
    end
    tile.frame:setAlpha(0)
    tile.back:setAlpha(0)
    if built then tile.icon:setRGB(unpack(builtTint)) else tile.icon:setRGB(0, 0, 0) end
    tile.caption:setRGB(unpack(paper))
    tile.caption:setText(built and "BUILT" or "")
end

api.names, api.groups, api.sharedPath, api.upPath = names, groups, sharedPath, upPath
api.image, api.text, api.addTile, api.drawTile = image, text, addTile, drawTile
api.colorOf, api.nameOf, api.shortName, api.ownClient = colorOf, nameOf, shortName, ownClient

local function createPanel(controller)
    local panel = LUI.UIElement.new()
    panel.id = "TransitPartsInventory"
    panel:setUseStencil(false)
    panel:makeNotFocusable()
    panel.tiles, panel.transitChildren = {}, {}
    local left, center = Enum.LUIAlignment.LUI_ALIGNMENT_LEFT, Enum.LUIAlignment.LUI_ALIGNMENT_CENTER
    image(panel, 0, 0, 828, 246, {0.06,0.045,0.025}, 0.96)
    image(panel, 0, 0, 828, 2, amber)
    text(panel, "TRANZIT  /  PARTS", 10, 8, 230, 16, amber)
    panel.carriedLabel = text(panel, "YOU CARRY: NONE", 256, 9, 560, 13)

    for _, group in ipairs(groups) do
        local top = group.y == 32
        local height = top and 121 or 68
        image(panel, group.x, group.y, group.w, height, tileDark, 0.85)
        image(panel, group.x, group.y, 2, height, amber, 0.5)
        text(panel, group.title, group.x+8, group.y+5, group.w-16, 12, amber)
        for row, recipe in ipairs(group.recipes) do
            local large = top and #group.recipes == 1
            local size = large and 44 or (top and 27 or 30)
            local labelY = group.y + (large and 22 or (top and 19 or 20)) + (row-1)*50
            text(panel, recipe.name, group.x+8, labelY, group.w-16, large and 10 or 9)
            local cell = (group.w-16) / #recipe.ids
            for index, slot in ipairs(recipe.ids) do
                local cellX, y = group.x+8+(index-1)*cell, labelY + (large and 15 or 12)
                if top then
                    addTile(panel, slot, cellX+(cell-size)/2, y, size,
                        {x=cellX, y=y+size+(large and 4 or 2), w=cell, h=large and 10 or 9, align=center})
                else
                    addTile(panel, slot, cellX+2, y, size, {x=cellX+size+9, y=y+9, w=cell-size-11, h=11, align=left})
                end
            end
        end
    end
    text(panel, "COLOUR + NAME = WHO HOLDS IT   |   DIM = BUILT   |   BLACK = NOBODY HAS IT   |   BATTERIES FIT BOTH BENCHES", 10, 231, 808, 10)

    local root = Engine.GetModelForController(controller)
    local ownModel = Engine.CreateModel(root, ownPath)
    local sharedModel = Engine.CreateModel(root, sharedPath)
    if Engine.GetModelValue(ownModel) == nil then Engine.SetModelValue(ownModel, 0) end
    local function refresh()
        if panel.transitClosed then return end
        local me = ownClient(controller)
        local held, built = api.decode(Engine.GetModelValue(sharedModel))
        if not held then
            local own = normalize(Engine.GetModelValue(ownModel))
            held, built = {}, {}
            if own > 0 then held[me] = own end
        end
        local holder = api.assign(held, built)
        for slot, tile in pairs(panel.tiles) do
            drawTile(tile, holder[slot], built[slot], controller, me)
        end
        panel.heldPart = held[me] or 0
        panel.carriedLabel:setText("YOU CARRY: " .. (names[panel.heldPart] or "NONE"))
        if panel.heldPart > 0 then
            panel.carriedLabel:setRGB(colorOf(me))
        else
            panel.carriedLabel:setRGB(unpack(paper))
        end
    end
    panel.refreshParts = refresh
    panel:subscribeToModel(ownModel, refresh)
    panel:subscribeToModel(sharedModel, refresh)

    panel:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function(model)
        if panel.transitClosed or Engine.GetModelValue(model) ~= eventName then return end
        local args = CoD.GetScriptNotifyData(model)
        if type(args) ~= "table" or #args ~= 7 then return end

        local up = tonumber(args[7]) or 0
        args[7] = nil
        local upModel = Engine.CreateModel(root, upPath)
        if Engine.GetModelValue(upModel) ~= up then Engine.SetModelValue(upModel, up) end
        for i = 1, 6 do args[i] = string.format("%d", tonumber(args[i]) or 0) end
        local value = table.concat(args, ",")
        if value == Engine.GetModelValue(sharedModel) then return end
        Engine.SetModelValue(sharedModel, value)
        log("state=" .. value)
    end)
    refresh()

    local close = panel.close
    panel.close = function(self, ...)
        if self.transitClosed then return end
        self.transitClosed = true
        for _, child in ipairs(self.transitChildren) do child:close() end
        return close(self, ...)
    end
    return panel
end

function api.dressRow(row)
    if row.transitColorBar then return end
    local client
    local bar = LUI.UIImage.new()
    bounds(bar, 77, 3, 4, 19)
    bar:setAlpha(0)
    row:addElement(bar)
    row.transitColorBar = bar
    local tag = row.Gamertag
    local stockRGB = tag and tag.setRGB
    if tag then
        tag.setRGB = function(self, r, g, b, ...)
            if client then return stockRGB(self, colorOf(client)) end
            return stockRGB(self, r, g, b, ...)
        end
    end
    bar:linkToElementModel(row, "clientNum", true, function(model)
        local value = tonumber(Engine.GetModelValue(model))
        client = value and value >= 0 and value or nil
        bar:setAlpha(client and 1 or 0)
        if not client then return end
        bar:setRGB(colorOf(client))
        if tag then stockRGB(tag, colorOf(client)) end
    end)
    LUI.OverrideFunction_CallOriginalSecond(row, "close", function() bar:close() end)
end

local function hookRows()
    local class = CoD.ScoreboardRowWidget
    if type(class) ~= "table" or type(class.new) ~= "function" or class.transitColorHooked then return end
    class.transitColorHooked = true
    local original = class.new
    class.new = function(menu, controller, ...)
        local row = original(menu, controller, ...)
        local ok, err = pcall(api.dressRow, row)
        if not ok then log("row_error_" .. tostring(err)) end
        return row
    end
end

function api.attach(widget, controller)
    if Engine.GetCurrentMap() ~= mapName or widget.TransitPartsInventory then return end
    local panel = createPanel(controller)
    widget.TransitPartsInventory = panel
    widget:addElement(panel)
    local lists = widget.ScoreboardFactionScoresListCP0
    if lists and lists.Team1 then lists.Team1:setVerticalCount(8) end

    local homeTop, lifted
    local function lift(bottom)
        local ok, topAnchor, bottomAnchor, top, low = pcall(function() return widget:getLocalTopBottom() end)
        if not ok or type(top) ~= "number" or type(low) ~= "number" then return end
        if homeTop == nil or top ~= lifted then homeTop = top end
        if homeTop < 200 then return end
        local target = homeTop - math.min(120, math.max(0, math.ceil(homeTop + bottom - 710)))

        if target ~= top then widget:setTopBottom(topAnchor, bottomAnchor, target, target + low - top) end
        lifted = target
    end
    local function layout()
        local lists = widget.ScoreboardFactionScoresListCP0

        local rows = lists and lists.Team1 and lists.Team1.height or 0

        if widget.ScoreboardWidgetButtonContainer then
            widget.ScoreboardWidgetButtonContainer:setTopBottom(true, false, 48+rows, 80+rows)
        end

        bounds(panel, 88.5, 48+rows+16, 828, 246)
        panel:setScale(0.85)
        lift(48+rows+16+246-18.5)
    end
    local function visibility(_, state)
        local shown = state == "Visible" or state == "ForceVisible"
        panel:setAlpha(shown and 1 or 0)
        layout()
        if shown then panel.refreshParts() end
    end

    visibility(widget, widget.currentState)
    LUI.OverrideFunction_CallOriginalFirst(widget, "setState", visibility)
    if lists then
        for _, name in ipairs({"Team1", "Team2"}) do
            if lists[name] then LUI.OverrideFunction_CallOriginalFirst(lists[name], "updateLayout", layout) end
        end
    end
    local close = widget.close
    widget.close = function(self, ...)
        panel:close()
        return close(self, ...)
    end
    layout()
end

function api.install()
    if Engine.GetCurrentMap() ~= mapName then return false end
    if api.installed then return true end

    local loaded = pcall(require, "ui.uieditor.widgets.Scoreboard.CP.ScoreboardWidgetCP")
    if not loaded or type(CoD) ~= "table" or type(CoD.ScoreboardWidgetCP) ~= "table" or
        type(CoD.ScoreboardWidgetCP.new) ~= "function" then return false end
    pcall(hookRows)
    local scoreboard = CoD.ScoreboardWidgetCP
    local original = scoreboard.new
    scoreboard.new = function(menu, controller, ...)
        local widget = original(menu, controller, ...)
        api.attach(widget, controller)
        local ok, err = pcall(function() require("ui.coop8.transit_pickup").attach(api, menu, widget, controller) end)
        if not ok then log("pickup_error_" .. tostring(err)) end
        return widget
    end
    api.installed = true
    return true
end

return api
