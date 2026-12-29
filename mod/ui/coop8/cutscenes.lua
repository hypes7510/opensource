CoD.Coop8 = CoD.Coop8 or {}
local C = CoD.Coop8.Cutscenes or {}
CoD.Coop8.Cutscenes = C
if C.installed then return C end

function C.log(text)
    if CoD.Coop8.log then pcall(CoD.Coop8.log, "CUTSCENES:" .. tostring(text)) end
end
local log = C.log

C.missing = C.missing or {}
C.list = require("ui.coop8.cutscenes_data")

function C.aliasOf(entry) return entry.alias or ("bik_" .. entry.id) end

function C.soundLength(entry)
    local ok, len = pcall(Engine.GetSoundPlaybackTime, C.aliasOf(entry))
    if ok and type(len) == "number" and len > 0 then return len end
    return nil
end

require("ui.coop8.cutscenes_player")

local function probeSounds()
    if C.probed then return end
    C.probed = true
    for i, e in ipairs(C.list) do
        log("sound n=" .. i .. " " .. C.aliasOf(e) .. " ms=" .. tostring(C.soundLength(e) or "none"))
    end
end

local function clock(secs) return string.format("%d:%02d", math.floor(secs / 60), secs % 60) end
local ALL = "PLAY IN CHRONOLOGICAL ORDER"

local function allInfo()
    local secs = 0
    for _, e in ipairs(C.list) do secs = secs + (e.secs or 0) end
    return #C.list .. " movies, one after another in story order, about " .. math.ceil(secs / 60) .. " minutes. ESC stops, SPACE goes to the next one."
end

function C.play(menu, controller, entry, onDone)
    C.run = { list = entry and { entry } or C.list, index = 1, chain = entry == nil, onDone = onDone or C.refresh }
    log("open " .. (entry and entry.id or "chronological"))
    return OpenOverlay(menu, "Coop8CutscenePlayer", controller)
end

local function rowText(e)
    if C.missing[e.id] then return e.title .. "   -   not on this PC" end
    return e.title .. "   " .. clock(e.secs)
end
local function rowInfo(e)
    if C.missing[e.id] then return (e.when or "") .. "   -   this movie's file is not on this PC" end
    return (e.when or "") .. "   -   " .. clock(e.secs) .. "   -   " .. (C.soundLength(e) and "with sound" or "no sound")
end

local function retext(node)
    local ok, model = pcall(function() return node:getModel() end)
    local text = ok and model and Engine.GetModel(model, "displayText")
    local now = text and Engine.GetModelValue(text)
    for _, e in ipairs(type(now) == "string" and C.list or {}) do
        if string.sub(now, 1, #e.title + 3) == e.title .. "   " then
            Engine.SetModelValue(text, rowText(e))
            local info = Engine.GetModel(model, "info")
            if info then Engine.SetModelValue(info, rowInfo(e)) end
            break
        end
    end
    local child = node:getFirstChild()
    while child do
        retext(child)
        child = child:getNextSibling()
    end
end
function C.refresh()
    if not C.missingChanged then return end
    C.missingChanged = false
    for _, list in ipairs(C.lists or {}) do
        local ok, err = pcall(retext, list)
        if not ok then log("refresh failed " .. tostring(err)) end
    end
end

local function rows(first, last)
    local out = {}
    for i = first, last do
        local e = C.list[i - 1]
        local info = i == 1 and allInfo() or rowInfo(e)
        out[#out + 1] = {
            models = { displayText = i == 1 and ALL or rowText(e), info = info, disabled = false },
            properties = {
                action = function(_, _, controller, _, menu)
                    local ok, err = pcall(C.play, menu, controller, e)
                    if not ok then log("play failed " .. tostring(err)) end
                end,
            },
        }
    end
    return out
end

local function counts()
    local total = #C.list + 1
    return math.ceil(total / 2), total
end

local function defineSources()
    local cut, total = counts()
    DataSources.Coop8CutscenesLeft = DataSourceHelpers.ListSetup("Coop8CutscenesLeft", function() return rows(1, cut) end, true, nil)
    DataSources.Coop8CutscenesRight = DataSourceHelpers.ListSetup("Coop8CutscenesRight", function() return rows(cut + 1, total) end, true, nil)
    return cut, total - cut
end

local COL_W, COL_GAP, TOP, ROW, GAP = 560, 24, 132, 32, 2

local function column(menu, controller, x, name, source, count)
    local list = LUI.UIList.new(menu, controller, GAP, 0, nil, false, false, 0, 0, false, false)
    list:makeFocusable()
    list:setLeftRight(false, false, x, x + COL_W)
    list:setTopBottom(true, false, TOP, TOP + count * (ROW + GAP))
    list:setWidgetType(CoD.CACGenericButton)
    list:setVerticalCount(math.max(1, count))
    list:setSpacing(GAP)
    list:setDataSource(source)
    local cross = Enum.LUIButton.LUI_KEY_XBA_PSCROSS

    list:registerEventHandler("gain_focus", function(element, event)
        local handled = nil
        if element.gainFocus then
            handled = element:gainFocus(event)
        elseif element.super and element.super.gainFocus then
            handled = element.super:gainFocus(event)
        end
        CoD.Menu.UpdateButtonShownState(element, menu, controller, cross)
        return handled
    end)
    list:registerEventHandler("lose_focus", function(element, event)
        if element.loseFocus then return element:loseFocus(event) end
        if element.super and element.super.loseFocus then return element.super:loseFocus(event) end
    end)
    menu:AddButtonCallbackFunction(list, controller, cross, "ENTER", function(element, _, ctrl)
        ProcessListAction(menu, element, ctrl)
        return true
    end, function(_, owner)
        CoD.Menu.SetButtonLabel(owner, cross, "MENU_SELECT")
        return true
    end, false)
    menu:addElement(list)

    list.id = name
    menu[name] = list
    return list
end

local function frame(menu, controller)
    local back = LUI.UIImage.new()
    back:setLeftRight(true, true, 0, 0); back:setTopBottom(true, true, 0, 0)
    back:setRGB(0.03, 0.03, 0.03)
    menu:addElement(back)
    local f = CoD.GenericMenuFrame.new(menu, controller)
    f:setLeftRight(true, true, 0, 0); f:setTopBottom(true, true, 0, 0)
    f.titleLabel:setText("CUTSCENES")
    pcall(function() f.cac3dTitleIntermediary0.FE3dTitleContainer0.MenuTitle.TextBox1.Label0:setText("CUTSCENES") end)
    menu:addElement(f)
    menu.MenuFrame = f
    return f
end

local function infoLine(menu, y, lists)
    local t = LUI.UIText.new()
    t:setLeftRight(false, false, -(COL_W + COL_GAP / 2), COL_W + COL_GAP / 2)
    t:setTopBottom(true, false, y, y + 20)
    pcall(t.setTTF, t, "fonts/UnitedSansSmCdMd.ttf")
    pcall(t.setAlignment, t, Enum.LUIAlignment.LUI_ALIGNMENT_LEFT)
    t:setRGB(1, 0.55, 0.12)
    t:setText(allInfo())
    for _, list in ipairs(lists) do
        pcall(t.linkToElementModel, t, list, "info", true, function(model)
            local value = Engine.GetModelValue(model)
            if type(value) == "string" then t:setText(value) end
        end)
    end
    menu:addElement(t)
end

LUI.createMenu.Coop8Cutscenes = function(controller)
    local menu = CoD.Menu.NewForUIEditor("Coop8Cutscenes")
    if PreLoadFunc then pcall(PreLoadFunc, menu, controller) end
    menu.soundSet = "ChooseDecal"
    menu:setOwner(controller)
    menu:setLeftRight(true, true, 0, 0); menu:setTopBottom(true, true, 0, 0)
    pcall(menu.playSound, menu, "menu_open", controller)
    menu.buttonModel = Engine.CreateModel(Engine.GetModelForController(controller), "Coop8Cutscenes.buttonPrompts")
    menu.anyChildUsesUpdateState = true

    local f = frame(menu, controller)
    local nLeft, nRight = defineSources()
    local left = column(menu, controller, -(COL_W + COL_GAP / 2), "ListLeft", "Coop8CutscenesLeft", nLeft)
    local right = column(menu, controller, COL_GAP / 2, "ListRight", "Coop8CutscenesRight", nRight)
    infoLine(menu, TOP + nLeft * (ROW + GAP) + 16, { left, right })
    C.lists = { left, right }

    left.navigation = { down = right, right = right }
    right.navigation = { up = left, left = left }
    pcall(CoD.Menu.AddNavigationHandler, menu, menu, controller)
    local B = Enum.LUIButton
    for _, pair in ipairs({ { B.LUI_KEY_LB, right, left }, { B.LUI_KEY_RB, left, right } }) do
        if pair[1] ~= nil then
            pcall(menu.AddButtonCallbackFunction, menu, menu, controller, pair[1], nil, function()
                pcall(pair[2].processEvent, pair[2], { name = "lose_focus", controller = controller })
                pcall(pair[3].processEvent, pair[3], { name = "gain_focus", controller = controller })
                return true
            end, function() return false end, false)
        end
    end
    menu:AddButtonCallbackFunction(menu, controller, B.LUI_KEY_XBB_PSCIRCLE, nil, function(_, _, ctrl)
        GoBack(menu, ctrl or controller)
        pcall(ClearSavedState, menu, ctrl or controller)
        return true
    end, function(_, owner)
        CoD.Menu.SetButtonLabel(owner, B.LUI_KEY_XBB_PSCIRCLE, "MENU_BACK")
        return true
    end, false)

    menu:AddButtonCallbackFunction(menu, controller, B.LUI_KEY_XBY_PSTRIANGLE, nil, function(_, _, ctrl)
        local ok, err = pcall(C.play, menu, ctrl or controller, nil)
        if not ok then log("play all failed " .. tostring(err)) end
        return true
    end, function(_, owner)
        CoD.Menu.SetButtonLabel(owner, B.LUI_KEY_XBY_PSTRIANGLE, ALL)
        return true
    end, false)

    f:setModel(menu.buttonModel, controller)
    menu:processEvent({ name = "menu_loaded", controller = controller })
    menu:processEvent({ name = "update_state", menu = menu })
    if not menu:restoreState() then left:processEvent({ name = "gain_focus", controller = controller }) end
    LUI.OverrideFunction_CallOriginalSecond(menu, "close", function(element)
        C.lists = nil
        pcall(function() element.MenuFrame:close() end)
        pcall(function() element.ListLeft:close() end)
        pcall(function() element.ListRight:close() end)
        pcall(Engine.UnsubscribeAndFreeModel, Engine.GetModel(Engine.GetModelForController(controller), "Coop8Cutscenes.buttonPrompts"))
    end)
    if PostLoadFunc then pcall(PostLoadFunc, menu, controller) end
    log("page open rows=" .. nLeft .. "+" .. nRight)
    return menu
end

function C.ready()
    for _, path in ipairs({ "ui.uieditor.widgets.BackgroundFrames.GenericMenuFrame",
                            "ui.uieditor.widgets.CAC.Customization.CACGenericButton" }) do pcall(require, path) end
    return CoD.GenericMenuFrame and CoD.CACGenericButton and LUI.UIList and DataSourceHelpers
        and DataSourceHelpers.ListSetup and type(ProcessListAction) == "function" and OpenPopup ~= nil
end

local function openPaged(menu, controller, openPick, page)
    local pick = { title = "CUTSCENES", note = "Zombies cutscenes in story order.", page = page, items = {} }
    local function again(c) openPaged(menu, c, openPick, pick.page) end
    pick.items[1] = { ALL, function(c, p) C.play(p, c, nil, again) end }
    for _, e in ipairs(C.list) do
        pick.items[#pick.items + 1] = { rowText(e), function(c, p) C.play(p, c, e, again) end }
    end
    openPick(controller, menu, pick)
end

function C.open(menu, controller, openPick)
    pcall(probeSounds)
    local okD, forced = pcall(Engine.DvarString, nil, "coop8_cutscenes_paged")
    if not (okD and forced == "1") and C.ready() then
        local ok, err = pcall(OpenPopup, menu, "Coop8Cutscenes", controller)
        if ok and err then return end
        log("page failed " .. tostring(err))
    end
    log("paged list")
    return openPaged(menu, controller, openPick)
end

C.installed = true
return C
