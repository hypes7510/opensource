CoD.Coop8DisplayMode=CoD.Coop8DisplayMode or {}
local api=CoD.Coop8DisplayMode
function api.install()
    if not (DataSources and DataSourceHelpers) then return end
    DataSources.OptionPCGraphicsDisplayMode=DataSourceHelpers.ListSetup("PC.OptionPCGraphicsDisplayMode",function(controller)
        return {
            {models={value=0,valueDisplay="PLATFORM_WINDOWED"}},
            {models={value=1,valueDisplay="PLATFORM_FULLSCREEN"}},
            {models={value=2,valueDisplay="FULLSCREEN BORDERLESS"}}
        }
    end,true)
end

pcall(require,"ui.uieditor.menus.StartMenu.StartMenu_Options_Graphics_PC")
api.install()
if LUI and LUI.createMenu and LUI.createMenu.StartMenu_Options_Graphics_PC and not api.hooked then
    local stock=LUI.createMenu.StartMenu_Options_Graphics_PC
    LUI.createMenu.StartMenu_Options_Graphics_PC=function(...)
        api.install()
        return stock(...)
    end
    api.hooked=true
end
