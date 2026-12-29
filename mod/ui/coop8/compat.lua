CoD.Coop8Compat = CoD.Coop8Compat or {}
local api=CoD.Coop8Compat
function api.patchOptions(source)
    if type(source)~="table" or type(source.prepare)~="function" or source.coop8Prepared then return end
    local stock=source.prepare
    source.prepare=function(controller,list,...)
        stock(controller,list,...)
        if not Engine.CurrentSessionMode or Engine.CurrentSessionMode()~=Enum.eModes.MODE_ZOMBIES then return end
        local key=list.customDataSourceHelper
        local entries=key and list[key]
        if not entries then return end
        for _,entry in ipairs(entries) do
            if entry.properties and entry.properties.coop8Invite then return end
        end
        local root=Engine.CreateModel(Engine.GetModelForController(controller),key)
        local model=Engine.CreateModel(root,#entries+1)
        Engine.SetModelValue(Engine.CreateModel(model,"displayText"),"INVITE FRIENDS")
        Engine.SetModelValue(Engine.CreateModel(model,"action"),function(self,element,owner,param,menu)
            if OpenOverlay then return OpenOverlay(menu or self,"Social_Main",owner,"","") end
        end)
        entries[#entries+1]={model=model,properties={coop8Invite=true}}
    end
    source.coop8Prepared=true
end
function api.install()
    if DataSources then api.patchOptions(DataSources.StartMenuGameOptions) end
    api.patchOptions(BoiiiStartMenuGameOptions)
end
api.install()
for _,name in ipairs({"StartMenu_GameOptions","StartMenu_GameOptions_ZM"}) do
    pcall(require,"ui.uieditor.widgets.StartMenu."..name)
    local class=CoD[name]
    if class and type(class.new)=="function" and not class.coop8CompatHooked then
        local stock=class.new
        class.new=function(...)
            api.install()
            local widget=stock(...)
            if widget.buttonList then
                widget.buttonList:setVerticalCount(9)
                widget.buttonList:setTopBottom(true,false,5,335)
            end
            if widget.StartMenuConnectionMeterContainer0 then
                widget.StartMenuConnectionMeterContainer0:setTopBottom(true,false,345,490)
            end
            return widget
        end
        class.coop8CompatHooked=true
    end
end
