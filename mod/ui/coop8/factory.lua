CoD.Coop8Factory = CoD.Coop8Factory or {spins=0, counts={}}
local factory = CoD.Coop8Factory
if factory.installed then return end
factory.installed = true
factory.pool = {
    "Aftertaste", "Alchemical Antithesis", "Anywhere But Here!", "Armamental Accomplishment",
    "Arms Grace", "Burned Out", "Cache Back", "Dead of Nuclear Winter", "Ephemeral Enhancement",
    "Extra Credit", "Fear in Headlights", "Head Drama", "Immolation Liquidation", "In Plain Sight",
    "Killing Time", "Licensed Contractor", "Lucky Crit", "Near Death Experience", "On the House",
    "Perkaholic", "Phoenix Up", "Pop Shocks", "Power Vacuum", "Reign Drops", "Shopping Free",
    "Soda Fountain", "Unquenchable", "Wall Power", "Who's Keeping Score?"
}
function factory.roll(vats, random)
    vats = tonumber(vats)
    if vats ~= 1 and vats ~= 2 and vats ~= 3 then return nil end
    random = random or math.random
    local rewards = {}
    for i=1,vats do
        local name = factory.pool[random(1,#factory.pool)]
        rewards[i] = name
        factory.counts[name] = (factory.counts[name] or 0) + 1
    end
    factory.spins = factory.spins + 1
    return rewards
end
pcall(require,"ui.uieditor.widgets.FileShare.SidePopup.FileshareSidePopupTemplate")
local function open(menu, controller)
    if menu and menu.openPopup then return menu:openPopup("Coop8Factory",controller) end
    return OpenPopup(menu,"Coop8Factory",controller)
end
if DataSourceHelpers and CoD.FileshareSidePopupTemplate then
    DataSources.Coop8FactoryButtons = DataSourceHelpers.ListSetup("Coop8FactoryButtons",function(controller)
        local options = {}
        for vats=1,3 do
            local count = vats
            options[#options+1] = {models={displayText="SPIN "..count.." VAT"..(count==1 and "" or "S"),
                hintText="Free VIIIPlay rolls. Rewards are kept for this game session.",
                action=function(self,element,actionController,param,menu)
                    local rewards = factory.roll(count)
                    if menu and menu.coop8Rewards then
                        menu.coop8Rewards:setText(table.concat(rewards,"\n").."\n\nSpin "..factory.spins)
                    end
                end}}
        end
        options[#options+1]={models={displayText="EQUIP GOBBLEGUM",hintText="Open your GobbleGum loadout.",
            action=function(self,element,actionController,param,menu)
                local button=CoD.LobbyButtons and CoD.LobbyButtons.ZM_BUBBLEGUM_BUFFS
                if button and button.action then return button.action(self,element,actionController,button.param,menu) end
            end}}
        return options
    end,true)
    LUI.createMenu.Coop8Factory=function(controller)
        local menu=CoD.Menu.NewForUIEditor("Coop8Factory")
        menu:setOwner(controller)
        menu:setLeftRight(true,true,0,0); menu:setTopBottom(true,true,0,0)
        menu.buttonModel=Engine.CreateModel(Engine.GetModelForController(controller),"Coop8Factory.buttonPrompts")
        local bg=LUI.UIImage.new()
        bg:setLeftRight(true,true,0,0); bg:setTopBottom(true,true,0,0)
        bg:setRGB(0.015,0.025,0.018); bg:setAlpha(0.97); menu:addElement(bg)
        local panel=CoD.FileshareSidePopupTemplate.new(menu,controller)
        panel:setLeftRight(true,false,903,1280); panel:setTopBottom(true,false,0,720)
        panel.Title:setText("MONTY'S LOCAL FACTORY")
        panel.layout.List0:setDataSource("Coop8FactoryButtons")
        menu:addElement(panel); menu.panel=panel; panel.id="Coop8FactoryPanel"
        local text=LUI.UIText.new()
        text:setLeftRight(true,false,120,850); text:setTopBottom(true,false,240,278)
        text:setRGB(0.35,1,0.5)
        text:setText("VIIIPlay GobbleGum\nChoose 1, 2 or 3 vats.\nFree rolls / session collection")
        menu:addElement(text); menu.coop8Rewards=text
        menu:AddButtonCallbackFunction(menu,controller,Enum.LUIButton.LUI_KEY_XBB_PSCIRCLE,nil,
            function() GoBack(menu,controller); return true end,
            function(_,parent) CoD.Menu.SetButtonLabel(parent,Enum.LUIButton.LUI_KEY_XBB_PSCIRCLE,"MENU_BACK"); return true end,false)
        menu:processEvent({name="menu_loaded",controller=controller})
        panel:processEvent({name="gain_focus",controller=controller})
        return menu
    end
    local button=CoD.LobbyButtons and CoD.LobbyButtons.ZM_MEGACHEW_FACTORY
    if button then
        button.action=function(self,element,controller,param,menu) return open(menu or self,controller) end
        button.param=nil
    end
end
