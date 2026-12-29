CoD.Coop8=CoD.Coop8 or {}
if CoD.Coop8.themeInstalled then return end
CoD.Coop8.themeInstalled=true
local green={0.16,0.85,0.34}
if ColorSet then
    for _,key in ipairs({'Orange','OrangeHUD','SelectedGreen'}) do
        if type(ColorSet[key])=='table' then ColorSet[key].r,ColorSet[key].g,ColorSet[key].b=unpack(green) end
    end
end
local function hide(e)
    if not e or e.coop8ThemeHidden then return end
    local original=e.setAlpha
    e.setAlpha=function(self) return original(self,0) end
    e:setAlpha(0);e.coop8ThemeHidden=true
end
local function quad(parent,l,r,t,b,color,alpha)
    local q=LUI.UIImage.new()
    q:setLeftRight(true,false,l,r);q:setTopBottom(true,false,t,b)
    q:setRGB(unpack(color));q:setAlpha(alpha or 1);q:makeNotFocusable()
    parent:addElement(q);return q
end

local function metal(image,focus)
    if not image or image.coop8Metal then return end
    image.coop8Metal=true
    image:setImage(RegisterImage('coop8_button'))
    image:setMaterial(LUI.UIImage.GetCachedMaterial('ui_normal'))
    local rgb=image.setRGB
    image.setRGB=function(self) local v=focus and 1 or 0.55;return rgb(self,v,v,v) end
    image:setRGB()
end
local function greenWrites(e)
    if not e or e.coop8GreenWrites or not e.setRGB then return end
    e.coop8GreenWrites=true
    local original=e.setRGB
    e.setRGB=function(self,r,g,b,...)
        if type(r)=='number' and type(g)=='number' and type(b)=='number' and r>0.6 and g<0.65 and b<0.3 then
            return original(self,unpack(green))
        end
        return original(self,r,g,b,...)
    end
end
local function buttons(w)
    metal(w.FEButtonFocus,true);metal(w.FEButtonIdle,false)
    hide(w.FEButtonPanelShaderContainer);hide(w.BlackOverlay);hide(w.Glow);hide(w.Glow2);hide(w.Arrow)
    for _,key in ipairs({'btnDisplayText','btnDisplayTextStroke'}) do
        local label=w[key]
        if label then
            local rgb=label.setRGB
            label.setRGB=function(self) return rgb(self,0.87,0.96,0.89) end
            label:setRGB()
        end
    end
    for _,key in ipairs({'Glow','btnDisplayText','btnDisplayTextStroke','label','TextBox'}) do greenWrites(w[key]) end
    if w.Glow then w.Glow:setRGB(unpack(green)) end
end
local function hook(path,name,apply)
    pcall(require,path)
    local class=CoD[name]
    if not class or type(class.new)~='function' or class.coop8ThemeHook then return end
    class.coop8ThemeHook=true
    local original=class.new
    class.new=function(...)
        local widget=original(...)
        local ok,err=pcall(apply,widget)
        if not ok and CoD.Coop8.log then CoD.Coop8.log('THEME_ERROR:'..name..':'..tostring(err)) end
        return widget
    end
end
for _,name in ipairs({'FE_List1ButtonLarge_PH','List1ButtonLarge_PH','List1ButtonLarge_Left','List1ButtonLarge_Left_ND','List1ButtonSmall_PH'}) do
    hook('ui.uieditor.widgets.Lobby.Common.'..name,name,buttons)
end
hook('ui.uieditor.widgets.ZMInventory.ZMMapSelection.List1ButtonLarge_ZM','List1ButtonLarge_ZM',buttons)

hook('ui.uieditor.widgets.CAC.Customization.CACGenericButton','CACGenericButton',buttons)
local function overlayFrame(w)
    if w.alertStatusBar then greenWrites(w.alertStatusBar);w.alertStatusBar:setRGB(unpack(green)) end
    hide(w.LineLeft);hide(w.Smokebkg)
    if w.backing then
        local rgb=w.backing.setRGB
        w.backing.setRGB=function(self) return rgb(self,0.025,0.055,0.035) end
        w.backing:setRGB()
    end
    if w.buttonBacking then
        local rgb=w.buttonBacking.setRGB
        w.buttonBacking.setRGB=function(self) return rgb(self,0.03,0.08,0.045) end
        w.buttonBacking:setRGB()
    end
end
hook('ui.uieditor.widgets.SystemOverlays.systemOverlay_Full_Layout','systemOverlay_Full_Layout',overlayFrame)
hook('ui.uieditor.widgets.SystemOverlays.systemOverlay_Compact_Layout','systemOverlay_Compact_Layout',overlayFrame)
hook('ui.uieditor.widgets.Lobby.Common.FE_ButtonFocus','FE_ButtonFocus',function(w) metal(w.Image,true) end)
for _,name in ipairs({'fe_FooterButtonPromptWithContainer','fe_FooterButtonPromptWithContainerMain'}) do
    hook('ui.uieditor.widgets.Footer.'..name,name,function(w)
        for _,key in ipairs({'left','Right','left0','Right0','line0'}) do
            if w[key] then w[key]:setRGB(unpack(green)) end
            greenWrites(w[key])
        end
        greenWrites(w.label)
    end)
end
local function dress(menu,name)
    if not menu or menu.coop8Theme then return end
    menu.coop8Theme=true
    local anchor=menu.coop8StaticLogo or menu.FadeForStreamer
    if not anchor then return end
    local art=LUI.UIElement.new()
    art:setLeftRight(true,true,0,0);art:setTopBottom(true,true,0,0)
    art:makeNotFocusable();art:addElementAfter(anchor)

    local backdrop=LUI.UIImage.new()
    backdrop:setLeftRight(true,true,0,0);backdrop:setTopBottom(true,true,0,0)
    backdrop:setImage(RegisterImage('coop8_backdrop'));backdrop:makeNotFocusable()
    if menu.FadeForStreamer then backdrop:addElementAfter(menu.FadeForStreamer)
    else backdrop:addElementBefore(anchor) end
    menu.coop8Backdrop=backdrop
    if name~='Main' then
        local wordmark=quad(art,110,510,160,360,{1,1,1},1)
        wordmark:setImage(RegisterImage('coop8_wordmark'))
        local function positionWordmark()
            local screen=Engine.GetLobbyUIScreen and Engine.GetLobbyUIScreen()
            local targets=LobbyData and LobbyData.UITargets
            local isMain=targets and ((targets.UI_MAIN and screen==targets.UI_MAIN.id)
                or (targets.UI_MODESELECT and screen==targets.UI_MODESELECT.id))
            if isMain then wordmark:setTopBottom(true,false,160,360)
            else wordmark:setTopBottom(true,false,-65,135) end
        end
        positionWordmark()
        menu.coop8Wordmark,menu.coop8WordmarkPlace=wordmark,positionWordmark
        if menu.subscribeToModel and Engine.GetGlobalModel and Engine.GetModel then
            local nav=Engine.GetModel(Engine.GetGlobalModel(),'lobbyRoot.lobbyNav')
            if nav then menu:subscribeToModel(nav,positionWordmark) end
        end
        local left=menu.LeftContainer
        if left then
            hide(left.LineSide)
            local list=left.selectionList
            if list and not list.coop8ThemePosition then
                local original=list.setLeftRight
                list.setLeftRight=function(self,a,b,x,y) return original(self,a,b,x+120,y+120) end
                list:setLeftRight(true,false,37.39,647.39);list.coop8ThemePosition=true
            end
        end
    end
end
hook('ui.uieditor.widgets.SystemOverlays.systemOverlay_Connect_Looping','systemOverlay_Connect_Looping',function(w)
    if w.Image then
        w.Image:setImage(RegisterImage('coop8_logo'))
        w.Image:setLeftRight(true,false,16,176);w.Image:setTopBottom(true,false,16,176)
        local alpha=w.Image.setAlpha
        w.Image.setAlpha=function(self) return alpha(self,1) end
        w.Image:setAlpha(1)
    end
    hide(w.systemOverlayConnectLines);hide(w.systemOverlayConnectLines2)
end)

local overlays=CoD.OverlayUtility and CoD.OverlayUtility.Overlays
if overlays and overlays.ConnectingToDemonware then
    local definition=overlays.ConnectingToDemonware
    local original=definition.postCreateStep
    definition.postCreateStep=function(menu,...)
        if original then original(menu,...) end
        local layout=menu.layout
        if not layout then return end
        hide(layout.Ambers);hide(layout.LineLeft)
        if layout.backing then
            layout.backing:setLeftRight(false,false,-275,275)
            layout.backing:setTopBottom(true,false,180,414);layout.backing:setRGB(0.025,0.055,0.035)
        end
        if layout.alertStatusBar then
            layout.alertStatusBar:setLeftRight(false,false,-275,275)
            greenWrites(layout.alertStatusBar);layout.alertStatusBar:setRGB(unpack(green))
        end
        if layout.buttonBacking then layout.buttonBacking:setLeftRight(false,false,-275,275) end
        local frame=layout.frameWidget and layout.frameWidget.framedWidget
        if frame then
            hide(frame.largeImage);hide(frame.systemOverlayFadeMask)
            if frame.systemOverlayConnectLooping then frame.systemOverlayConnectLooping:setLeftRight(true,false,365,555) end
            if frame.foreground then frame.foreground:setLeftRight(true,false,160,930);frame.foreground:setScale(0.78) end
        end
    end
end
for _,name in ipairs({'Main','MainLobby','Lobby'}) do
    local original=LUI.createMenu[name]
    if type(original)=='function' then
        LUI.createMenu[name]=function(...)
            local menu=original(...);pcall(dress,menu,name);return menu
        end
    end
end
