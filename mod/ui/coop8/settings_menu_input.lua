local S = CoD.Coop8 and CoD.Coop8.SettingsMenu
if not S then return {} end
local log = S.log

local COL_W, COL_GAP, TOP = 600, 28, 120

local function column(menu, controller, x, title, source, count)
    local list = CoD.Competitive_SettingsList.new(menu, controller)

    list:setLeftRight(false, false, x, x + COL_W)
    list:setTopBottom(true, false, TOP, 720)
    list.Title.DescTitle:setText(title)
    list.ButtonList:setVerticalCount(math.max(1, count))
    list.ButtonList:setDataSource(source)
    menu:addElement(list)
    return list
end

local function frame(menu, controller)
    local bg = CoD.GameSettings_Background.new(menu, controller)
    bg:setLeftRight(true, true, 0, 0); bg:setTopBottom(true, true, 0, 0)
    bg.MenuFrame.titleLabel:setText("VIIIPLAY SETTINGS")
    pcall(function()
        bg.MenuFrame.cac3dTitleIntermediary0.FE3dTitleContainer0.MenuTitle.TextBox1.Label0:setText("VIIIPLAY SETTINGS")
    end)

    pcall(function() bg.GameSettingsSelectedItemInfo:setAlpha(0) end)
    menu:addElement(bg)
    menu.GameSettingsBackground = bg
    return bg
end

local function helpLine(menu, y)
    local title = LUI.UIText.new()
    title:setLeftRight(false, false, -(COL_W + COL_GAP / 2), COL_W + COL_GAP / 2)
    title:setTopBottom(true, false, y, y + 18)
    title:setRGB(1, 0.55, 0.12)
    local body = LUI.UIText.new()
    body:setLeftRight(false, false, -(COL_W + COL_GAP / 2), COL_W + COL_GAP / 2)
    body:setTopBottom(true, false, y + 22, y + 44)
    for _, e in ipairs({ title, body }) do
        pcall(e.setTTF, e, "fonts/UnitedSansSmCdMd.ttf")
        pcall(e.setAlignment, e, Enum.LUIAlignment.LUI_ALIGNMENT_LEFT)
        e:setText("")
        menu:addElement(e)
    end
    local root = Engine.CreateModel(Engine.GetGlobalModel(), "GametypeSettings")
    local function follow(element, name, upper)
        element:subscribeToModel(Engine.CreateModel(root, name), function(model)
            local value = Engine.GetModelValue(model)
            if type(value) == "string" then element:setText(upper and string.upper(value) or value) end
        end)
    end
    pcall(follow, title, "title", true)
    pcall(follow, body, "description", false)
end

local function backKey(menu, controller)
    local B = Enum.LUIButton
    menu:AddButtonCallbackFunction(menu, controller, B.LUI_KEY_XBB_PSCIRCLE, nil, function(_, _, ctrl)
        GoBack(menu, ctrl or controller)
        pcall(ClearSavedState, menu, ctrl or controller)
        return true
    end, function(_, owner)
        CoD.Menu.SetButtonLabel(owner, B.LUI_KEY_XBB_PSCIRCLE, "MENU_BACK")
        return true
    end, false)
end

local PC_KEYS = { ["VIIIPLAY KITS"] = "K", CUTSCENES = "C", CREDITS = "TAB" }
local function openerKey(menu, controller, button, label, fn)
    if not (button and fn) then return end
    menu:AddButtonCallbackFunction(menu, controller, button, PC_KEYS[label], function(_, _, ctrl)
        S.flush()
        local ok, err = pcall(fn, nil, nil, ctrl or controller, nil, menu)
        if not ok then log("open " .. label .. " " .. tostring(err)) end
        return true
    end, function(_, owner)
        CoD.Menu.SetButtonLabel(owner, button, label)
        return true
    end, false)
end

local function linkColumns(menu, controller, left, right)
    left.navigation = { down = right, right = right }
    right.navigation = { up = left, left = left }
    pcall(CoD.Menu.AddNavigationHandler, menu, menu, controller)
    local B = Enum.LUIButton
    local function jump(to)
        return function()
            local from = to == left and right or left
            pcall(from.processEvent, from, { name = "lose_focus", controller = controller })
            pcall(to.processEvent, to, { name = "gain_focus", controller = controller })
            return true
        end
    end
    for _, pair in ipairs({ { B.LUI_KEY_LB, left }, { B.LUI_KEY_RB, right } }) do
        pcall(menu.AddButtonCallbackFunction, menu, menu, controller, pair[1], nil, jump(pair[2]),
            function() return false end, false)
    end
end

local function refresh(menu)
    for _, list in ipairs({ menu.Options, menu.OptionsMore }) do
        pcall(function() list.ButtonList:updateDataSource() end)
    end
end

local function atEnd(option, delta)
    local ok, now = pcall(Engine.DvarInt, nil, option.dvar)
    local pair = option.values[delta > 0 and #option.values or 1]
    return ok and pair ~= nil and pair[1] == now
end

local function change(menu, element, option, delta, controller)
    local value = S.nextValue(option, delta)
    local slider = element and element.Slider
    local okMove, item = pcall(function() return slider:findItem(nil, { value = value }, true, nil) end)
    local okNow, now = pcall(Engine.DvarInt, nil, option.dvar)
    if not (okNow and now == value) then S.step(option, delta, controller) else log("set " .. option.dvar .. "=" .. tostring(value)) end
    if not (okMove and item) then log("slider " .. option.dvar .. ": rebuilt"); refresh(menu) end
end

local function rowKey(menu, controller, list, button, prompt, delta, name)
    if not button then return end
    pcall(menu.AddButtonCallbackFunction, menu, list.ButtonList, controller, button, prompt, function(element, _, ctrl)
        local option = S.optionOf(element)
        if not option then log("key " .. name .. ": no row"); return true end
        log("key " .. name)
        if option.action then
            if name == "enter" then local okA, errA = pcall(option.action, menu, ctrl or controller); if not okA then log("action " .. tostring(errA)) end end
            return true
        end

        if name ~= "enter" and atEnd(option, delta) then return true end
        change(menu, element, option, delta, ctrl or controller)
        return true
    end, function() return true end, false)
end

local function rowActions(menu, controller, list)
    local B = Enum.LUIButton
    rowKey(menu, controller, list, B.LUI_KEY_XBA_PSCROSS, "ENTER", 1, "enter")
    rowKey(menu, controller, list, B.LUI_KEY_RIGHT, nil, 1, "right")
    rowKey(menu, controller, list, B.LUI_KEY_LEFT, nil, -1, "left")
end

LUI.createMenu.Coop8SettingsPage = function(controller)
    local menu = CoD.Menu.NewForUIEditor("Coop8SettingsPage")
    if PreLoadFunc then pcall(PreLoadFunc, menu, controller) end
    menu.soundSet = "ChooseDecal"
    menu:setOwner(controller)
    menu:setLeftRight(true, true, 0, 0); menu:setTopBottom(true, true, 0, 0)
    pcall(menu.playSound, menu, "menu_open", controller)
    menu.buttonModel = Engine.CreateModel(Engine.GetModelForController(controller), "Coop8SettingsPage.buttonPrompts")
    menu.anyChildUsesUpdateState = true

    local bg = frame(menu, controller)
    local cut, count = S.cut or 0, S.count or 0
    local rowsMax = math.max(cut, count - cut + 1)
    TOP = rowsMax > 13 and 88 or 120
    S.page = menu
    local left = column(menu, controller, -(COL_W + COL_GAP / 2), "MATCH", "Coop8SettingsMatch", rowsMax)
    local right = column(menu, controller, COL_GAP / 2, "GOBBLEGUMS & EFFECTS", "Coop8SettingsMore", rowsMax)

    left.id, right.id = "Options", "OptionsMore"
    left.ButtonList.id, right.ButtonList.id = "ButtonList", "ButtonList"
    menu.Options, menu.OptionsMore = left, right
    helpLine(menu, 612)

    backKey(menu, controller)
    local open = CoD.Coop8.settingsOpeners or {}
    local B = Enum.LUIButton
    openerKey(menu, controller, B.LUI_KEY_XBX_PSSQUARE, "VIIIPLAY KITS", open.kits)
    openerKey(menu, controller, B.LUI_KEY_XBY_PSTRIANGLE, "CUTSCENES", open.cutscenes)

    openerKey(menu, controller, B.LUI_KEY_RTRIG, "CREDITS", open.credits)
    S.presetsKey(menu, controller)
    linkColumns(menu, controller, left, right)
    rowActions(menu, controller, left)
    rowActions(menu, controller, right)

    bg.MenuFrame:setModel(menu.buttonModel, controller)
    menu:processEvent({ name = "menu_loaded", controller = controller })
    menu:processEvent({ name = "update_state", menu = menu })
    if not menu:restoreState() then left:processEvent({ name = "gain_focus", controller = controller }) end

    LUI.OverrideFunction_CallOriginalSecond(menu, "close", function(element)
        S.flush()
        log("close")
        pcall(function() element.GameSettingsBackground:close() end)
        pcall(function() element.Options:close() end)
        pcall(function() element.OptionsMore:close() end)
        pcall(Engine.UnsubscribeAndFreeModel,
            Engine.GetModel(Engine.GetModelForController(controller), "Coop8SettingsPage.buttonPrompts"))
    end)
    if PostLoadFunc then pcall(PostLoadFunc, menu, controller) end
    log("open v2 rows=" .. tostring(count) .. " cols=2 cut=" .. tostring(cut))
    return menu
end

return {}
