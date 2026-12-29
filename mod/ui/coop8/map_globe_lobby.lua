local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe then return end
local U=Globe.U
local G,mouseElement=U.G,U.mouseElement

local LOBBY={scale=0.62,dx=170,dy=40}

local function log(text)
    if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(text) end
end

local GAME_LOBBIES={ZMLobbyOnlineCustomGame=true,ZMLobbyOnlinePublicGame=true,ZMLobbyLANGame=true}
function Globe.lobbyWanted()
    local ok,target=pcall(function() return LobbyData:UITargetFromId(LobbyData.GetLobbyNav()) end)
    if not (ok and target) then return false end
    Globe.lobbyName=target.name
    return GAME_LOBBIES[target.name]==true
end

function Globe.lobbyMapId()
    local id

    local ok,value=pcall(function() return Dvar.ui_mapname:get() end)
    if ok and type(value)=='string' then id=value end
    if (not id or id=='') and Engine.DvarString then id=Engine.DvarString(nil,'ui_mapname') end
    if not id or id=='' then
        local model=Engine.GetModel(Engine.GetGlobalModel(),'lobbyRoot.selectedMapId')
        id=model and Engine.GetModelValue(model)
    end
    if id=='' then return nil end
    return id
end

function Globe.lobbyOpen(C)
    local base=CoD.LobbyBase
    if not (base and base.ZMOpenChangeMap and base.MapSelect) then return true end
    local per=CoD.perController and CoD.perController[C.controller]
    if per then per.choosingZMPlaylist=false end
    local ok,err=pcall(base.ZMOpenChangeMap,C.menu,C.controller,base.MapSelect.SELECT,nil)
    if not ok then log('MAP_GLOBE_LOBBY_OPEN:'..tostring(err)) end
    return true
end

function Globe.lobbyMarkers(C)
    for canon,story in pairs(api.story) do
        if not story.marker then Globe.addMarker(C,canon,story,{},nil) end
    end

    C.customMarker=Globe.addMarker(C,'custom',{name='CUSTOM MAPS',lat=24,lon=-38},nil,true)

    Globe.lobbyMouseOff(C)
end

function Globe.lobbyMouseOff(C)
    local function off(e)
        if not e or type(e)=='function' then return end
        if e.setMouseDisabled then e:setMouseDisabled(true) end
        if e.setHandleMouse then e:setHandleMouse(false) end
        if e.setHandleMouseButton then e:setHandleMouseButton(false) end
        if e.registerEventHandler then
            e:registerEventHandler('leftmousedown',nil);e:registerEventHandler('leftmouseup',nil)
        end
    end
    off(C.root);off(C.markerLayer)
    for _,m in ipairs(C.markers) do off(m.holder) end
end

function Globe.lobbyCustom(C,id)
    Globe.panelArt(C,nil)
    local name=Engine.ToUpper(tostring(id and api.displayName(id) or ''))
    C.yearT:setText('');C.tlT:setText('CUSTOM MAP')
    C.titleT:setText(name);C.placeT:setText('Outside the story');C.bodyT:setText('')
    C.state.targetLon=-38
end

function Globe.lobbyShow(C,id)
    local story,canon=api.storyOf(id)
    if story and story.marker then canon=story.marker end
    C.state.focus=nil
    for _,m in ipairs(C.markers) do
        if m.canon==canon then C.state.focus=m end
    end
    if story then
        Globe.aim(C,story)
        Globe.captionText(C,story,nil)
    else
        if id then C.state.focus=C.customMarker end
        Globe.lobbyCustom(C,id)
    end
    local name='NO MAP SELECTED'
    if id then name=api.displayName(id) end
    C.nameT:setText(Engine.ToUpper(tostring(name)))
    C.folderT:setText('SELECTED MAP')
    if Globe.isViewOnly() then
        C.statusT:setText('HOST CHOOSES THE MAP')
    else
        C.statusT:setText('CHANGE MAP TO PICK ANOTHER')
    end
    Globe.place(C)
end

function Globe.lobbyPoll(C)
    local want=Globe.lobbyWanted()
    if not C.polled then C.polled=true;log('MAP_GLOBE_LOBBY_POLL:running') end
    if want~=C.shown then
        C.shown=want
        log('MAP_GLOBE_LOBBY_SHOW:'..tostring(want)..':'..tostring(Globe.lobbyName))
        C.root:beginAnimation('keyframe',300,false,false)
        if want then C.root:setAlpha(1) else C.root:setAlpha(0) end

        local logo=C.menu.coop8StaticLogo
        if logo and type(logo)~='function' then
            if want then logo:setAlpha(0) else logo:setAlpha(1) end
        end
    end
    if not want then return end
    local id=Globe.lobbyMapId()
    if id~=C.mapId or not C.drawn then
        C.mapId,C.drawn=id,true
        Globe.lobbyShow(C,id)
    end
end

function Globe.lobbyBuild(menu,controller)
    local C={menu=menu,controller=controller,markers={},lobby=true}
    C.state={lon=10,targetLon=10}
    Globe.frame(C)
    C.root:setLeftRight(false,false,-640+LOBBY.dx,640+LOBBY.dx)
    C.root:setTopBottom(false,false,-360+LOBBY.dy,360+LOBBY.dy)
    if C.root.setScale then C.root:setScale(LOBBY.scale) end
    Globe.earth(C)
    Globe.caption(C)
    Globe.panel(C)
    Globe.lobbyMarkers(C)
    Globe.view(C)
    Globe.place(C)
    C.root:setAlpha(0)

    if LUI.UITimer and LUI.UITimer.newElementTimer then
        menu:addElement(LUI.UITimer.newElementTimer(1,false,function(event) Globe.tick(C,event) end))
        menu:addElement(LUI.UITimer.newElementTimer(500,false,function()
            local ok,err=pcall(Globe.lobbyPoll,C)
            if not ok then log('MAP_GLOBE_LOBBY:'..tostring(err)) end
        end))
    end
    local logo=menu.coop8StaticLogo
    local ok=logo and type(logo)~='function' and pcall(C.root.addElementBefore,C.root,logo)
    if not ok then menu:addElement(C.root) end
    pcall(Globe.lobbyPoll,C)
    return C
end

function Globe.lobbyAttach(menu,controller,why)
    if not menu or type(menu)=='function' then return end
    local built=menu.coop8Globe
    if built~=nil and type(built)~='function' then return end
    local logo=menu.coop8StaticLogo
    if not logo or type(logo)=='function' then return end
    local ctrl=controller
    if type(ctrl)~='number' and Engine.GetPrimaryController then ctrl=Engine.GetPrimaryController() end
    menu.coop8Globe=false
    local ok,C=pcall(Globe.lobbyBuild,menu,ctrl)
    if ok then
        menu.coop8Globe=C
        log('MAP_GLOBE_LOBBY_BUILT:'..tostring(why))
    else
        log('MAP_GLOBE_LOBBY_BUILD:'..tostring(C))
    end
end

if not api.lobbyGlobeHooked then
    api.lobbyGlobeHooked=true
    pcall(require,'ui.uieditor.menus.Lobby.Lobby')
    local hooked={}
    for _,name in ipairs({'Main','MainLobby','Lobby'}) do
        local stock=LUI and LUI.createMenu and LUI.createMenu[name]
        if type(stock)=='function' then
            LUI.createMenu[name]=function(controller,...)
                local menu=stock(controller,...)
                if name~='Main' then pcall(Globe.lobbyAttach,menu,controller,name) end
                return menu
            end
            hooked[#hooked+1]=name
        end
    end
    local base=CoD.LobbyBase
    if base and type(base.ZMOpenChangeMap)=='function' then
        local open=base.ZMOpenChangeMap
        base.ZMOpenChangeMap=function(menu,controller,...)
            pcall(Globe.lobbyAttach,menu,controller,'change-map')
            return open(menu,controller,...)
        end
        hooked[#hooked+1]='ZMOpenChangeMap'
    end
    log('MAP_GLOBE_LOBBY_HOOK:'..table.concat(hooked,','))
end
