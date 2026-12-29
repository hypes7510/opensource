local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe then return end

local hiddenParts={'Bkg','SecTitleBG0','MissionBriefTitle','MissionBriefText','Banner','Backing','PlayCount',
    'ZMMissionTile','FETitleLineL','FETitleLineL0','FETitleLineL00','FETitleLineL1','DLCFreeweekend','ZMLobbyEEList',
    'FEMenuLeftGraphics'}

local function hideStock(menu)
    for _,name in ipairs(hiddenParts) do
        local part=menu[name]

        if part and type(part)~='function' then part:setAlpha(0);part:setLeftRight(true,false,-3000,-2990) end
    end
    if menu.MapPreview then menu.MapPreview:setAlpha(0) end
end

local function log(text)
    if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(text) end
end

local function buttonKey(menu,controller,button,action,text)
    pcall(menu.AddButtonCallbackFunction,menu,menu,controller,button,nil,function()
        local ok,err=pcall(action)
        if not ok then log('MAP_GLOBE_KEY:'..tostring(button)..':'..tostring(err)) end
        return true
    end,function(element,owner)
        if text then CoD.Menu.SetButtonLabel(owner,button,text) end
        return text~=nil
    end,false)
end

local function hookList(maps,C)
    local handlers=maps.m_eventHandlers
    local stockFocus=handlers and handlers.list_item_gain_focus
    maps:registerEventHandler('list_item_gain_focus',function(element,event)
        local result
        if stockFocus then result=stockFocus(element,event) end
        local ok,err=pcall(Globe.listFocus,C,event and event.selected or element)
        if not ok then log('MAP_GLOBE_FOCUS:'..tostring(err)) end
        return result
    end)
end

local function startFolder(maps)
    local first
    for _,group in ipairs(api.visibleGroups()) do
        if group.id=='bo3' then first='bo3' end
        if not first and group.id~='all' and group.id~='custom' then first=group.id end
    end
    maps.coop8MapCategory=first or 'custom'
    maps:updateDataSource(true)
end

function Globe.back(C)
    if C.listOpen then
        Globe.closeList(C)
        return
    end
    if GoBack then GoBack(C.menu,C.controller) end
end

function Globe.act(C,key,path,fn)
    local now=C.clock
    C.lastAct=C.lastAct or {}
    if now and C.lastAct[key] and now-C.lastAct[key]<90 then return end
    C.lastAct[key]=now
    C.paths=C.paths or {}
    if not C.paths[path] then C.paths[path]=true;log('MAP_GLOBE_INPUT:'..path..':'..key) end
    fn()
end

local RAW={left={'map',-1},right={'map',1},shoulderl={'folder',-1},shoulderr={'folder',1}}

local function rawKeys(menu,C)
    local stock=menu.m_eventHandlers and menu.m_eventHandlers.gamepad_button
    menu:registerEventHandler('gamepad_button',function(element,event)
        local raw=event and event.down and RAW[event.button]
        if raw and not menu.occludedBy then
            local ok,err=pcall(Globe.act,C,raw[1]..raw[2],'raw',function()
                if raw[1]=='map' then Globe.stepMap(C,raw[2]) else Globe.stepFolder(C,raw[2]) end
            end)
            if not ok then log('MAP_GLOBE_KEY:raw:'..tostring(err)) end
            return true
        end
        if stock then return stock(element,event) end
        return true
    end)
end

local function bindKeys(menu,controller,C)
    if not (Enum and Enum.LUIButton) then return end
    local B=Enum.LUIButton
    local function step(kind,d)
        return function()
            Globe.act(C,kind..d,'bits',function()
                if kind=='map' then Globe.stepMap(C,d) else Globe.stepFolder(C,d) end
            end)
        end
    end
    buttonKey(menu,controller,B.LUI_KEY_LB,step('folder',-1),'PREV FOLDER')
    buttonKey(menu,controller,B.LUI_KEY_RB,step('folder',1),'NEXT FOLDER')
    buttonKey(menu,controller,B.LUI_KEY_LEFT,step('map',-1),nil)
    buttonKey(menu,controller,B.LUI_KEY_RIGHT,step('map',1),nil)
    buttonKey(menu,controller,B.LUI_KEY_XBB_PSCIRCLE,function() Globe.back(C) end,'MENU_BACK')

    pcall(menu.AddButtonCallbackFunction,menu,C.maps,controller,B.LUI_KEY_XBA_PSCROSS,'ENTER',function(element,owner,ctrl)

        local fn=Globe.select
        if C.inMouse then
            if not (C.listOpen and Globe.mouseOnItem and Globe.mouseOnItem(C,element)) then return true end
            fn=Globe.mouseConfirm
        end
        local ok,err=pcall(fn,C,element,ctrl)
        if not ok then log('MAP_GLOBE_KEY:enter:'..tostring(err)) end
        return true
    end,function() return true end,false)
end

function Globe.openMenu(menu,controller)
    if not menu.MapList then return end
    local maps=menu.MapList
    startFolder(maps)
    local backdrop=api.bo2Backdrop(menu)
    if not backdrop then return end
    local C=api.buildGlobe(menu,controller,maps,backdrop)
    C.viewOnly=Globe.isViewOnly()
    hideStock(menu)

    maps:setLeftRight(true,false,-1800,-1520)
    maps.navigation={}
    hookList(maps,C)
    bindKeys(menu,controller,C)
    pcall(rawKeys,menu,C)
    pcall(Globe.hookMouse,menu,C)
    log('MAP_GLOBE_OPEN:ctrl='..tostring(controller)..':viewOnly='..tostring(C.viewOnly)
        ..':nav='..tostring(LobbyData and LobbyData.GetLobbyNav and LobbyData.GetLobbyNav()))
    Globe.focusList(C)
    local active=maps.activeWidget
    if active and type(active)~='function' then pcall(Globe.focusItem,C,active) else pcall(Globe.folderLine,C) end
    Globe.setListOpen(C,maps.coop8MapCategory=='custom')
end
