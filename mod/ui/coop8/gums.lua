CoD.Coop8 = CoD.Coop8 or {}
if CoD.Coop8.gumsInstalled then return end
CoD.Coop8.gumsInstalled = true

local GUMS = {
    { name = "Quacknarok", image = "coop8_bgb_quacknarok",
      desc = "Every zombie wears a duck floatie. Lasts 5 minutes." },
    { name = "Join the Party", image = "coop8_bgb_join_the_party",
      desc = "Activated (1x). Spectators respawn and downed players are revived. Lost perks stay lost." },
    { name = "Blood Debt", image = "coop8_bgb_blood_debt",
      desc = "Hits cost points instead of health, more each hit. Ends when you can't pay. Lasts 3 minutes." },
    { name = "Ctrl-Z", image = "coop8_bgb_ctrl_z",
      desc = "Activated (2x). Zombies near you turn and fight for you for 30 seconds." },
    { name = "Nowhere But There", image = "coop8_bgb_nowhere_but_there",
      desc = "Activated (3x). Teleport to the nearest downed teammate." },
    { name = "Free Fire", image = "coop8_bgb_free_fire",
      desc = "Fire weapons without using ammo. Lasts 60 seconds." },
    { name = "Talkin' Bout Regeneration", image = "coop8_bgb_talkin_bout_regeneration",
      desc = "Health refills while you keep moving. Lasts 3 minutes." },
}
CoD.Coop8.gums = GUMS

local function slotIndex(controller, slot)
    local ok, value = pcall(function()
        local model = Engine.GetModel(Engine.GetModelForController(controller), "hudItems.coop8GumIdx" .. slot)
        if model then return Engine.GetModelValue(model) end
        return nil
    end)
    if ok then return tonumber(value) end
    return nil
end

local function gumFor(index)
    index = tonumber(index)
    if not index or index <= 0 then return nil end
    local controllers = { 0, 1, 2, 3 }
    if Engine.GetPrimaryController then
        local ok, primary = pcall(Engine.GetPrimaryController)
        if ok and primary then table.insert(controllers, 1, primary) end
    end
    for _, controller in ipairs(controllers) do
        for slot = 0, #GUMS - 1 do
            if slotIndex(controller, slot) == index then return GUMS[slot + 1] end
        end
    end
    return nil
end
CoD.Coop8.gumFor = gumFor

local function install()
    if type(GetItemImageFromIndex) == "function" and not CoD.Coop8.gumImageWrapped then
        CoD.Coop8.gumImageWrapped = true
        local original = GetItemImageFromIndex
        GetItemImageFromIndex = function(index, ...)
            local gum = gumFor(index)
            if gum then return gum.image end
            return original(index, ...)
        end
    end
    if type(AddZombieBGBNotification) == "function" and not CoD.Coop8.gumNotifyWrapped then
        CoD.Coop8.gumNotifyWrapped = true
        local original = AddZombieBGBNotification
        AddZombieBGBNotification = function(menu, container, model, ...)
            local gum = nil
            local ok, data = pcall(CoD.GetScriptNotifyData, model)
            if ok and type(data) == "table" then gum = gumFor(data[1]) end
            if gum and container and container.appendNotification then
                local shown = pcall(function()
                    container:appendNotification({
                        clip = "TextandImageBGB",
                        title = gum.name,
                        description = gum.desc,
                        bgbImage = RegisterImage(gum.image),
                    })
                end)
                if shown then return end
            end
            return original(menu, container, model, ...)
        end
    end
end

install()

if not (CoD.Coop8.gumImageWrapped and CoD.Coop8.gumNotifyWrapped) and LUI and LUI.UITimer
    and LUI.UITimer.newElementTimer and LUI.primaryRoot then
    local tries = 0
    local timer
    timer = LUI.UITimer.newElementTimer(1000, false, function()
        tries = tries + 1
        pcall(install)
        if (CoD.Coop8.gumImageWrapped and CoD.Coop8.gumNotifyWrapped) or tries >= 60 then
            if timer then timer:close() timer = nil end
        end
    end)
    LUI.primaryRoot:addElement(timer)
end
