local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe then return end
local U=Globe.U
local img,bo2Image,layer,drift,frameImage,frameFor,project,label=U.img,U.bo2Image,U.layer,U.drift,U.frameImage,U.frameFor,U.project,U.label
local picture,pulse,itemId,itemValue,purchasable,launch,mouseElement,storyArt=U.picture,U.pulse,U.itemId,U.itemValue,U.purchasable,U.launch,U.mouseElement,U.storyArt
local G,ORANGE,GREY,FONT_NAME,FONT_SMALL,FONT_BODY,BURNING=U.G,U.ORANGE,U.GREY,U.FONT_NAME,U.FONT_SMALL,U.FONT_BODY,U.BURNING

function Globe.focusItem(C,item)
    local id=itemId(item)
    local story,canon=api.storyOf(id,{internalName=itemValue(item,'mapName')})
    local state=C.state

    if C.armedId and C.armedId~=id then C.armedId=nil end
    state.item,state.itemId,state.ghost=item,id,false

    if C.listOpen then return end
    state.focus=nil
    if story and story.marker then canon=story.marker end
    for _,m in ipairs(C.markers) do
        if m.canon==canon and (not state.focus or (m.entry and itemId(m.entry)==id)) then state.focus=m end
    end

    if not state.focus and C.customMarker then
        state.focus=C.customMarker
        Globe.aim(C,C.customMarker.story,nil)
    else
        Globe.aim(C,story,canon)
    end
    Globe.captionText(C,story,item)
    Globe.status(C,item,false)
    Globe.folderLine(C)
    Globe.place(C)
    if Globe.refreshList then Globe.refreshList(C) end
end

function Globe.findInList(C,id)
    local was=C.settling
    C.settling=true
    local ok,found=pcall(C.maps.findItem,C.maps,nil,{mapId=id},true,nil)
    C.settling=was
    return ok and found
end

function Globe.listFocus(C,item)
    local id=itemId(item)

    local now=C.clock

    if now and not C.settling and not C.listOpen and C.lastMoveAt and now-C.lastMoveAt<120 and C.lastId and id~=C.lastId then
        local keep=C.lastId
        Globe.findInList(C,keep)
        C.lastId=keep
        return
    end
    C.lastMoveAt,C.lastId=now,id
    return Globe.focusItem(C,item)
end

function Globe.focusList(C)
    pcall(C.maps.processEvent,C.maps,{name='gain_focus',controller=C.controller})
end

function Globe.setFolder(C,id)
    local maps=C.maps
    if maps.coop8MapCategory~=id then
        maps.coop8MapCategory=id
        C.settling=true
        pcall(maps.updateDataSource,maps,true)
        C.settling=false
    end
    if id~='custom' then C.lastOfficial=id end
    if Globe.setListOpen then Globe.setListOpen(C,id=='custom') end
    Globe.focusList(C)
    local active=maps.activeWidget
    if active and type(active)~='function' then Globe.focusItem(C,active) else Globe.folderLine(C) end
end

function Globe.folders()
    local out={}
    for _,group in ipairs(api.visibleGroups()) do
        if group.id~='all' then out[#out+1]=group end
    end
    return out
end

function Globe.stepFolder(C,delta)
    local list=Globe.folders()
    if #list==0 then return end
    local current=1
    for index,group in ipairs(list) do
        if group.id==C.maps.coop8MapCategory then current=index end
    end
    Globe.setFolder(C,list[((current-1+delta)%#list)+1].id)
end

local function log(t) if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(t) end end
function Globe.stepMap(C,delta)
    local folder=C.maps.coop8MapCategory
    local ok,list=pcall(api.filter,api.pinEntries or {},folder,CoD.mapsTable)
    if not ok or not list or #list==0 then list=api.lastList or {} end
    local cur=tostring(C.state.itemId)

    if #list<=1 then
        local fl=Globe.folders()
        local at=1
        for i,g in ipairs(fl) do if g.id==folder then at=i end end
        for k=1,#fl do
            local f=fl[((at-1+delta*k)%#fl)+1].id
            if f~='custom' and f~=folder then Globe.setFolder(C,f) break end
        end
        log('MAP_GLOBE_STEP:'..cur..'>folder_'..tostring(C.maps.coop8MapCategory)..':now='..tostring(C.state.itemId))
        return
    end
    local index=0
    for i,entry in ipairs(list) do
        if tostring(itemId(entry))==cur then index=i end
    end
    if index==0 then index=(delta>0) and 0 or 1 end
    local target=itemId(list[((index-1+delta)%#list)+1])
    if tostring(target)==cur and #list>1 then target=itemId(list[((index-1+2*delta)%#list)+1]) end
    if target then Globe.selectId(C,target,C.controller) end
    log('MAP_GLOBE_STEP:'..cur..'>'..tostring(target)..':'..index..'/'..#list..':now='..tostring(C.state.itemId))
end

function Globe.folderOf(id)
    for _,entry in ipairs(api.pinEntries or {}) do
        if itemId(entry)==id then return api.category(id,entry.models) end
    end
end

function Globe.mouseConfirm(C,item,ctrl)
    local id=itemId(item)
    if not id then return false end
    if C.armedId==id and C.armedSerial~=C.downSerial and C.state.itemId==id and not C.state.ghost then
        C.armedId=nil
        Globe.select(C,item,ctrl)
        return true
    end
    C.armedId,C.armedSerial=id,C.downSerial
    return true
end

function Globe.selectId(C,id,ctrl)
    local state=C.state
    if state.item and state.itemId==id then return true end
    local found=Globe.findInList(C,id)
    if not found then
        local folder=Globe.folderOf(id)
        if folder and folder~=C.maps.coop8MapCategory then
            Globe.setFolder(C,folder)
            found=Globe.findInList(C,id)
        end
    end
    if found then
        Globe.focusList(C)
        Globe.focusItem(C,found)
    end
    return true
end

function Globe.clickMarker(C,m,ctrl)

    if C.lobby then return false end
    if not m.visible then return false end
    local state=C.state
    if m.custom then
        if api.available and api.available.custom then Globe.setFolder(C,'custom') end
        state.focus=m
        Globe.aim(C,m.story,nil);Globe.place(C)
        return true
    end
    if not m.entry then
        state.focus,state.ghost=m,true
        Globe.aim(C,m.story,m.canon)
        Globe.captionText(C,m.story,nil);Globe.status(C,nil,true);Globe.place(C)
        return true
    end
    local id=itemId(m.entry)

    if state.itemId==id and C.armedId==id and C.armedSerial~=C.downSerial then
        return Globe.mouseConfirm(C,state.item,ctrl)
    end
    Globe.selectId(C,id,ctrl)
    if state.itemId==id then C.armedId,C.armedSerial=id,C.downSerial end
    return true
end

function Globe.framePoint(C,event)
    if not (ProjectRootCoordinate and C.root.getRect and event and event.x) then return nil end
    local rx,ry=ProjectRootCoordinate(event.rootName,event.x,event.y)
    local l,t,r,b=C.root:getRect()
    if not (rx and ry and l and r and b and t) or r<=l or b<=t then return nil end
    return (rx-l)*1280/(r-l),(ry-t)*720/(b-t)
end

function Globe.markerAt(C,x,y)
    local best,bestDist
    for _,m in ipairs(C.markers) do
        if m.visible and m.x then
            local d=math.sqrt((m.x-x)^2+(m.y-y)^2)
            if d<=m.s+6 and (not bestDist or d<bestDist or m==C.state.focus) then best,bestDist=m,d end
        end
    end
    return best
end

function Globe.hitTest(C,event)
    if not event or (event.button and event.button~='left') then return end
    if C.handledSerial==C.downSerial then return end
    if C.listOpen then
        if Globe.listClick then Globe.listClick(C,event) end
        return
    end
    local x,y=Globe.framePoint(C,event)
    if not x then return end
    local m=Globe.markerAt(C,x,y)
    if m then
        Globe.clickMarker(C,m,event.controller)
        return
    end

    local b=C.selBtn
    if b and x>=b.x and x<=b.x+b.w and y>=b.y and y<=b.y+b.h and C.state.item and not C.state.ghost then
        Globe.select(C,C.state.item,event.controller)
    end
end

function Globe.mouseOnItem(C,item)
    local e=C.mouseEvt
    if not (e and e.x and ProjectRootCoordinate and item and type(item)~='function' and item.getRect) then return false end
    local rx,ry=ProjectRootCoordinate(e.rootName,e.x,e.y)
    local l,t,r,b=item:getRect()
    return (rx and ry and l and t and r and b and rx>=l and rx<=r and ry>=t and ry<=b) and true or false
end

function Globe.hookMouse(menu,C)
    local stock=menu.m_eventHandlers and menu.m_eventHandlers.mousedown

    local stockUp=menu.m_eventHandlers and menu.m_eventHandlers.mouseup
    menu:registerEventHandler('mouseup',function(element,event)
        C.inMouse,C.mouseEvt=true,event
        local ok,result=pcall(function()
            if stockUp then return stockUp(element,event) end
            if LUI.UIElement.MouseButtonEvent then return LUI.UIElement.MouseButtonEvent(element,event) end
        end)
        C.inMouse=false
        return result
    end)
    menu:registerEventHandler('mousedown',function(element,event)
        C.downSerial=(C.downSerial or 0)+1
        if C.downSerial==1 and CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log('MAP_GLOBE_INPUT:mouse') end
        local result
        C.inMouse,C.mouseEvt=true,event
        if stock then result=stock(element,event)
        elseif LUI.UIElement.MouseButtonEvent then result=LUI.UIElement.MouseButtonEvent(element,event) end
        local ok,err=pcall(Globe.hitTest,C,event)
        C.inMouse=false
        if not ok and CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log('MAP_GLOBE_MOUSE:'..tostring(err)) end
        return result
    end)
end

Globe.SOLO_LAUNCH=true

function Globe.isViewOnly()
    local ok,res=pcall(function()
        local T=Enum.LobbyType.LOBBY_TYPE_GAME
        return Engine.IsLobbyActive(T) and not Engine.IsLobbyHost(T)
    end)
    return ok and res==true
end

function Globe.select(C,item,ctrl)
    if not item then return end

    if C.inMouse then
        if C.selectSerial==C.downSerial then return end
        C.selectSerial=C.downSerial
    end
    if C.viewOnly then
        C.statusT:setText('VIEW ONLY  -  HOST CHOOSES THE MAP')
        return
    end
    local modes=CoD.LobbyBase and CoD.LobbyBase.MapSelect
    if modes and C.menu.selectType==modes.LAUNCH and not Globe.SOLO_LAUNCH then
        C.menu.selectType=modes.SELECT
    end
    launch(C.menu,item,ctrl or C.controller)
end
