local api=CoD.Coop8Maps
local Globe=api and api.Globe
local Party=Globe and Globe.Party
local V=Party and Party.mapVote
if not V or V.compactReady then return end
V.compactReady=true
local log=V.log
local Z={H=26,FULL=91,on=true,rows=setmetatable({},{__mode='k'})}
V.compact=Z

local function mval(w,k)
    local ok,v=pcall(function() return Engine.GetModelValue(Engine.GetModel(w:getModel(),k)) end)
    if ok then return v end
end
local function inZm()
    local ok,v=pcall(function() return Engine.IsZombiesGame() and Engine.IsLobbyActive(Enum.LobbyType.LOBBY_TYPE_GAME) end)
    return ok and v==true
end

function Z.mode(w)
    if not (Z.on and inZm()) then return nil end
    local isLocal=mval(w,'isLocal')
    if isLocal==1 or isLocal==true then return 'local' end
    return 'compact'
end
local function stockHeight(w)
    local ok,_,h=pcall(function() return w.sizeElement:getLocalSize() end)
    return ok and tonumber(h) or 27
end
function Z.height(w,mode)
    local h=stockHeight(w)
    if mode=='compact' then return Z.H end
    if mode=='local' then return math.max(h,Z.FULL) end
    return h
end

local function wrapGums(w)
    local g=w.LobbyMemberBubbleGumBuffs
    if not g or g.c8Alpha or type(g.setAlpha)~='function' then return end
    local stock=g.setAlpha
    g.c8Alpha=stock;g.c8Want=1
    g.setAlpha=function(self,a,...)
        self.c8Want=a
        local m=self.c8Mode
        return stock(self,(m=='hide' and 0) or (m=='show' and 1) or a,...)
    end
end
local function gums(w,m)
    local g=w.LobbyMemberBubbleGumBuffs
    if g and g.c8Alpha and g.c8Mode~=m then
        g.c8Mode=m
        pcall(g.c8Alpha,g,(m=='hide' and 0) or (m=='show' and 1) or (g.c8Want or 1))
    end
end

local function wrapHide(e)
    if not e or e.c8HideAlpha or type(e.setAlpha)~='function' then return end
    local stock=e.setAlpha
    e.c8HideAlpha=stock;e.c8Want=0;e.c8Hidden=false
    e.setAlpha=function(self,a,...)
        self.c8Want=a
        if self.c8Hidden then return stock(self,0,...) end
        return stock(self,a,...)
    end
end
local function hideEl(e,on)
    if not e or not e.c8HideAlpha or e.c8Hidden==on then return end
    e.c8Hidden=on
    pcall(e.c8HideAlpha,e,on and 0 or (e.c8Want or 0))
end

local PARTY_TB={0,24}
local function wrapTB(e)
    if not e or e.c8TBStock or type(e.setTopBottom)~='function' then return end
    local stock=e.setTopBottom
    e.c8TBStock=stock;e.c8WantTB={true,false,0,25}
    e.setTopBottom=function(self,a,b,t,bt,...)
        self.c8WantTB={a,b,t,bt}
        local g=self.c8TB
        if g then return stock(self,true,false,g[1],g[2],...) end
        return stock(self,a,b,t,bt,...)
    end
end
local function partyTB(e,m)
    if not e or not e.c8TBStock then return end
    local g=(m=='compact') and PARTY_TB or nil
    if e.c8TB==g then return end
    e.c8TB=g
    local w=e.c8WantTB
    if g then pcall(e.c8TBStock,e,true,false,g[1],g[2]) else pcall(e.c8TBStock,e,w[1],w[2],w[3],w[4]) end
end

local COL={l=60,r=408,H=28,rgb={0.6,0.6,0.62},a=0.2,aF=0.3}
Z.COL=COL
local function img()
    local e=LUI.UIImage.new()
    e:setAlpha(0);e:makeNotFocusable();e:setHandleMouse(false)
    return e
end

local function before(e,w,a)
    return a~=nil and pcall(function() if a:getParent()~=w then error('parent') end e:addElementBefore(a) end) or false
end

local function deco(w,m,focused)
    hideEl(w.FocusBarT,m~=nil);hideEl(w.FocusBarB,m~=nil);hideEl(w.VSpanel,m~=nil)
    partyTB(w.PartyMemberIconNew,m)
    local d=w.c8Deco
    local f=d and d.fill
    if not f then return end
    local key=tostring(m)..(focused and 'F' or '')
    if d.key==key then return end
    d.key=key
    local t,b,a=0,COL.H,0
    if m=='compact' then a=focused and COL.aF or COL.a
    elseif m=='local' then t,b,a=Z.FULL,Z.FULL+2,COL.a end
    f:setLeftRight(true,false,COL.l,COL.r);f:setTopBottom(true,false,t,b)
    f:setRGB(COL.rgb[1],COL.rgb[2],COL.rgb[3]);f:setAlpha(a)
end
Z.deco=deco

local function zmStates(w)
    for _,c in ipairs(w.stateConditions or {}) do
        local own=c.stateName=='IsSelfZombies'
        if (own or c.stateName=='IsPartyMemberZombies') and type(c.condition)=='function' and not c.c8 then
            local stock=c.condition
            c.c8=true
            c.condition=function(menu,e,ev)
                local m=Z.mode(e)
                if m=='local' or (m=='compact' and not own) then return true end
                return stock(menu,e,ev)
            end
        end
    end
end
local function hookRow(w)
    if Z.rows[w] then return end
    Z.rows[w]=true
    pcall(wrapGums,w)
    local okS,eS=pcall(zmStates,w)
    if not okS and not Z.stateErr then Z.stateErr=true;log('LOBBY_COMPACT:states_error:'..tostring(eS)) end
    pcall(function() wrapHide(w.FocusBarT);wrapHide(w.FocusBarB);wrapHide(w.VSpanel);wrapTB(w.PartyMemberIconNew) end)

    pcall(function()
        local d={}
        local f=img()
        if before(f,w,w.sizeElement) or before(f,w,w.LobbyMemberBubbleGumBuffs) then d.fill=f
        elseif not Z.noFill then Z.noFill=true;log('LOBBY_COMPACT:column_no_anchor') end
        w.c8Deco=d
    end)

    w.getHeightInList=function(self,list)
        local m=Z.mode(self)
        local h=Z.height(self,m)
        self.c8LastH=h
        if self.c8Mode~=m then
            self.c8Mode=m
            pcall(gums,self,(m=='compact' and 'hide') or (m=='local' and 'show') or nil)
            pcall(deco,self,m,false)
        end
        return h
    end
end
if CoD.LobbyMember and type(CoD.LobbyMember.new)=='function' and not CoD.Coop8.compactRowHooked then
    local stockNew=CoD.LobbyMember.new
    CoD.LobbyMember.new=function(...)
        local w=stockNew(...)
        if w~=nil then local ok,e=pcall(hookRow,w) if not ok and not Z.hookErr then Z.hookErr=true;log('LOBBY_COMPACT:hook_error:'..tostring(e)) end end
        return w
    end
    CoD.Coop8.compactRowHooked=true
end

local function bots()
    local B=CoD.Coop8.BotsLobby
    if not Z.on or type(B)~='table' or B.MAX_ROWS==15 then return end
    Z.botRows=Z.botRows or B.MAX_ROWS
    B.MAX_ROWS=15
    pcall(function()
        local root=Engine.GetModel(Engine.GetGlobalModel(),'lobbyRoot')
        local u=root and Engine.GetModel(root,'gameClient.update')
        if u then Engine.ForceNotifyModelSubscriptions(u) end
    end)
    log('LOBBY_COMPACT:bots_rows_'..tostring(Z.botRows)..'_to_15')
end

local function inside(e,ev)
    if not e or not ev then return false end
    local ok,r=pcall(LUI.UIElement.IsMouseInsideElement,e,ev)
    return ok and r==true
end
local function hoverOk(w)
    local okG,pad=pcall(Engine.LastInput_Gamepad)
    if okG and pad==true then return true end
    local ev=Z.mouseEv
    if not ev then return true end
    return inside(w,ev) or inside(w.LobbyMemberBubbleGumBuffs,ev)
end

local DEFX
local function showable(w)
    local okX,x=pcall(function() return Engine.UInt64ToString(mval(w,'xuid')) end)
    if DEFX==nil then local okD,d=pcall(function() return Engine.UInt64ToString(Engine.DefaultID64Value()) end) DEFX=okD and d or false end
    local bot=okX and DEFX and x==DEFX
    if bot and not Z.botGums then return false end
    return (tonumber(mval(w,'bgb1.itemIndex')) or 0)>0
end

function Z.tick(C)
    pcall(bots)
    local L=C and C.menu and C.menu.ClientList
    L=L and L.lobbyList
    if not L then return end
    local changed,n,nc=false,0,0
    for w,_ in pairs(Z.rows) do
        if V.inList(w,L) then
            n=n+1
            local m=Z.mode(w)
            if m=='compact' then nc=nc+1 end
            if w.c8LastH~=nil and Z.height(w,m)~=w.c8LastH then changed=true end
            local focused,strip=false,false
            if m then
                local okF,f=pcall(function() return w:isInFocus() end)
                focused=okF and f==true and hoverOk(w)
                strip=focused and m=='compact' and showable(w)
            end
            w.c8Mode=m
            gums(w,(m=='local' and 'show') or (m=='compact' and (strip and 'show' or 'hide')) or nil)
            local okD,eD=pcall(deco,w,m,focused)
            if not okD and Z.decoErr~=eD then Z.decoErr=eD;log('LOBBY_COMPACT:deco_error:'..tostring(eD)) end
            if focused and Z.focusLog~=w then Z.focusLog=w;log('LOBBY_COMPACT:focus_'..tostring(m)..(strip and '_strip' or '')) end
        end
    end
    if changed then
        local ok,e=pcall(function() L:updateLayout() end)
        log('LOBBY_COMPACT:relayout_'..n..'_compact_'..nc..(ok and '' or '_error_'..tostring(e)))
    end
end
local stockPoll=Globe.lobbyPoll
function Globe.lobbyPoll(C,...)
    pcall(bots)
    local r=stockPoll(C,...)
    pcall(function()
        if C and C.menu and not C.c8CompactTimer and C.menu.addElement then

            pcall(function()
                local menu=C.menu
                local old=menu.m_eventHandlers and menu.m_eventHandlers.mousemove
                menu:registerEventHandler('mousemove',function(e,ev)
                    if ev and ev.rootName and ev.x and ev.y then Z.mouseEv={rootName=ev.rootName,x=ev.x,y=ev.y,controller=ev.controller} end
                    if old then return old(e,ev) end
                    return LUI.UIElement.MouseMoveEvent(e,ev)
                end)
            end)
            C.c8CompactTimer=LUI.UITimer.newElementTimer(100,false,function()
                local ok,e=pcall(Z.tick,C)
                if not ok and Z.err~=e then Z.err=e;log('LOBBY_COMPACT:error:'..tostring(e)) end
            end)
            C.menu:addElement(C.c8CompactTimer)
            log('LOBBY_COMPACT:on')
        end
    end)
    return r
end

Z.SHIFT=50
local function shiftLayout()
    local L=Globe.lobbyLayout
    if type(L)~='table' or L.c8Shift then return end
    L.c8Shift=true
    if L.CX==675 and type(L.BOX)=='table' and L.BOX.x==505 and L.TX==517 then
        L.CX=L.CX-Z.SHIFT;L.BOX.x=L.BOX.x-Z.SHIFT;L.TX=L.TX-Z.SHIFT
        log('LOBBY_COMPACT:layout_left_'..Z.SHIFT)
    else
        log('LOBBY_COMPACT:layout_kept_'..tostring(L.CX))
    end
end
local stockBuild=Globe.lobbyBuild
if type(stockBuild)=='function' then
    function Globe.lobbyBuild(...)
        pcall(shiftLayout)
        return stockBuild(...)
    end
end

if type(Globe.panel)=='function' and not Globe.c8CardStyle then
    Globe.c8CardStyle=true
    local stockPanel=Globe.panel
    function Globe.panel(C,...)
        local r=stockPanel(C,...)
        for _,k in ipairs({'panelBar','panelRule'}) do
            local e=C and C[k]
            if e and type(e)~='function' then pcall(function() e:setRGB(1,1,1);e:setAlpha(0.12) end) end
        end
        return r
    end
end

local U=CoD.LobbyUtility
if U and type(U.GetClientList)=='function' and not CoD.Coop8.gumZeroHooked then
    CoD.Coop8.gumZeroHooked=true
    local stockList=U.GetClientList
    U.GetClientList=function(...)
        local list=stockList(...)
        pcall(function()
            local cl=(type(list)=='table' and list.sessionClients) or list
            for _,c in ipairs(cl) do
                if type(c)=='table' then
                    for n=1,5 do
                        if c['bgb'..n..'ItemIndex']==nil then c['bgb'..n..'ItemIndex']=0 end
                        if c['bgb'..n..'Remaining']==nil then c['bgb'..n..'Remaining']=0 end
                    end
                end
            end
        end)
        return list
    end
end
return nil
