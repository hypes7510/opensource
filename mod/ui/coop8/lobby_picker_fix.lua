local api=CoD.Coop8Maps
local Globe=api and api.Globe
local Party=Globe and Globe.Party
local V=Party and Party.mapVote
if not (Globe and Globe.select and Globe.U) or Globe.t20 then return end
local F={GUARD=350}
Globe.t20=F
local U=Globe.U
local itemId=U.itemId
local function log(t) if CoD.Coop8 and CoD.Coop8.log then pcall(CoD.Coop8.log,t) end end

function F.guarded(C)
    if not C or C.lobby or F.GUARD<=0 then return false end
    local t=C.clock
    return t==nil or t<F.GUARD
end
local function wrapStockAction()
    if F.stockWrapped or type(ProcessZMMapSelectListAction)~='function' then return end
    F.stockWrapped=true
    local stock=ProcessZMMapSelectListAction
    ProcessZMMapSelectListAction=function(menu,...)
        local C=F.lastC
        if C and C.menu==menu and F.guarded(C) then
            log('MAP_GLOBE_SELECT_GUARD:stock:clock_'..tostring(C.clock))
            return
        end
        return stock(menu,...)
    end
end
wrapStockAction()
local build=api.buildGlobe
if type(build)=='function' then
    api.buildGlobe=function(...)
        local C=build(...)
        if type(C)=='table' then
            F.lastC=C;F.opens=(F.opens or 0)+1
            wrapStockAction()
            pcall(LUI.OverrideFunction_CallOriginalFirst,C.menu,'close',function()
                C.t20closed=true
                log('MAP_GLOBE_CLOSED:clock_'..tostring(C.clock)..':map_'..tostring(Globe.lobbyMapId and Globe.lobbyMapId()))
            end)
        end
        return C
    end
end

function F.inGame()
    local ok,v=pcall(function() return Engine.IsLobbyActive(Enum.LobbyType.LOBBY_TYPE_GAME) end)
    return ok and v==true
end
function F.name(id) return (V and V.name) and V.name(id) or tostring(id) end
function F.voteLine(C)
    if not (C and C.statusT) or C.lobby then return end
    local mine=V and V.mine
    local t=mine and ('YOUR VOTE: '..F.name(mine)) or 'CLICK A MAP TO VOTE FOR IT'
    if not C.viewOnly then t=t..'   |   ENTER / SELECT MAP SETS IT' end
    pcall(function() C.statusT:setText(t);C.statusT:setRGB(0.45,1,0.45) end)
end
function F.vote(C,id,why)
    if not (V and id~=nil) then return end
    id=tostring(id)
    if V.mine~=id then
        V.mine=id
        log('MAP_VOTE_PICK:'..id..':'..tostring(why))
        pcall(Globe.toast,'YOU VOTED',F.name(id))
    end
    F.voteLine(C)
end

local function canVote(C) return V and C and not C.lobby and F.inGame() and not F.guarded(C) end

local stockSelect=Globe.select
function Globe.select(C,item,ctrl,...)
    if F.guarded(C) then
        log('MAP_GLOBE_SELECT_GUARD:'..tostring(C.state and C.state.itemId)..':clock_'..tostring(C.clock)..':mouse_'..tostring(C.inMouse))
        return
    end
    local s=C and C.state
    local id=(item and s and not s.ghost and s.itemId) or nil
    if id~=nil and canVote(C) then
        if C.viewOnly then
            if C.inMouse then
                if C.selectSerial==C.downSerial then return end
                C.selectSerial=C.downSerial
            end
            F.vote(C,id,'select')
            return
        end
        F.vote(C,id,'host_select')
    end
    log('MAP_GLOBE_SELECT:'..tostring(id)..':clock_'..tostring(C and C.clock))
    return stockSelect(C,item,ctrl,...)
end

local stockClick=Globe.clickMarker
if type(stockClick)=='function' then
    function Globe.clickMarker(C,m,ctrl,...)
        local r=stockClick(C,m,ctrl,...)
        pcall(function()
            if not canVote(C) or C.t20closed or not (m and m.entry) then return end
            local s=C.state
            if not s.ghost and s.itemId~=nil and tostring(s.itemId)==tostring(itemId(m.entry)) then F.vote(C,s.itemId,'click') end
        end)
        return r
    end
end

local stockConfirm=Globe.mouseConfirm
if type(stockConfirm)=='function' then
    function Globe.mouseConfirm(C,item,ctrl,...)
        local r=stockConfirm(C,item,ctrl,...)
        pcall(function()
            if not canVote(C) or C.t20closed then return end
            local s=C.state
            local id=itemId(item)
            if id~=nil and not s.ghost and tostring(s.itemId)==tostring(id) then F.vote(C,id,'click_list') end
        end)
        return r
    end
end

local stockStatus=Globe.status
if type(stockStatus)=='function' then
    function Globe.status(C,item,ghost,...)
        local r=stockStatus(C,item,ghost,...)
        if not ghost and canVote(C) then F.voteLine(C) end
        return r
    end
end

F.labels={}
local function key8(x) return x and string.lower(string.sub(tostring(x),-8)) or nil end
if Party and type(Party.decorate)=='function' then
    local stockDecorate=Party.decorate
    function Party.decorate(list)
        local cl=Party.clients(list)
        local before={}
        if type(cl)=='table' then for i,c in ipairs(cl) do if type(c)=='table' then before[i]=c.gamertag end end end
        stockDecorate(list)
        if type(cl)~='table' then return end
        local labels={}
        local fake=api.partyFake
        for i,c in ipairs(cl) do
            if type(c)=='table' and type(c.gamertag)=='string' then
                local base=before[i]
                if base==nil and c.coop8fake and fake then base=fake.name end
                base=base and tostring(base)
                if base and #c.gamertag>#base and string.sub(c.gamertag,1,#base)==base then
                    local lab=string.match(string.sub(c.gamertag,#base+1),'^%s*(.-)%s*$')
                    c.gamertag=base
                    local x=(c.coop8fake and fake and fake.xuid) or Party.hex(c.xuid)
                    if x and lab~='' then labels[key8(x)]=lab end
                end
            end
        end
        F.labels=labels
        local sig=''
        for k,v in pairs(labels) do sig=sig..k..'='..v..',' end
        if sig~=F.labelSig then F.labelSig=sig;log('MAP_INSTALL_ICONS:'..string.sub(sig,1,180)) end
    end
end

function F.dotColor(lab)
    lab=tostring(lab or '')
    if string.find(lab,'MISSING',1,true) then return {0.95,0.28,0.28} end
    if string.find(lab,'DOWNLOADING',1,true) then return {1,0.62,0.18} end
    if string.find(lab,'INSTALLED',1,true) then return {0.3,0.92,0.42} end
    if string.find(lab,'CHECKING',1,true) then return {0.55,0.7,0.95} end
    if lab~='' then return {0.6,0.6,0.6} end
end
local function rowKey(row)
    local ok,k=pcall(function()
        local m=row:getModel()
        local x=Engine.GetModelValue(Engine.GetModel(m,'xuid'))
        local fake=api.partyFake
        if fake then
            local g=tostring(Engine.GetModelValue(Engine.GetModel(m,'gamertag')) or '')
            if g==fake.name then return key8(fake.xuid) end
        end
        local h=Party.hex(Engine.UInt64ToString and Engine.UInt64ToString(x) or x)
        return key8(h)
    end)
    return ok and k or nil
end

local function dot(row)
    local d=row.c8inst
    if d then return d end
    local e=LUI.UIElement.new()
    e:setLeftRight(true,false,0,11);e:setTopBottom(true,false,0,11)
    e:makeNotFocusable();e:setHandleMouse(false);e:setAlpha(0)
    local edge=LUI.UIImage.new();edge:setLeftRight(true,true,0,0);edge:setTopBottom(true,true,0,0);edge:setRGB(0,0,0);edge:setAlpha(0.85)
    local fill=LUI.UIImage.new();fill:setLeftRight(true,true,1,-1);fill:setTopBottom(true,true,1,-1)
    for _,x in ipairs({edge,fill}) do x:makeNotFocusable();x:setHandleMouse(false);e:addElement(x) end
    row:addElement(e)
    d={el=e,fill=fill}
    row.c8inst=d
    return d
end
function F.dots(t,C)
    local L=C and C.menu and C.menu.ClientList
    L=L and L.lobbyList
    local n,shown=0,0
    for w,_ in pairs((V and V.rows) or {}) do
        if L and V.inList and V.inList(w,L) then
            n=n+1
            local d=dot(w)
            local lab=t and F.labels[rowKey(w) or '']
            local rgb=lab and F.dotColor(lab)
            if rgb then
                local R=V.RI or {xOther=34,y=1,s=24}
                local x=(w.c8iconX or R.xOther)+R.s-8
                d.el:setLeftRight(true,false,x,x+11);d.el:setTopBottom(true,false,R.y-2,R.y+9)
                d.fill:setRGB(rgb[1],rgb[2],rgb[3]);d.el:setAlpha(1);shown=shown+1
            else d.el:setAlpha(0) end
        end
    end
    local sig=n..'_'..shown
    if sig~=F.dotSig then F.dotSig=sig;log('MAP_INSTALL_DOTS:rows_'..n..':shown_'..shown) end
end
if V and type(V.rowIcons)=='function' then
    local stockRows=V.rowIcons
    function V.rowIcons(t,C)
        stockRows(t,C)
        local ok,e=pcall(F.dots,t,C)
        if not ok and F.dotErr~=e then F.dotErr=e;log('MAP_INSTALL_DOTS:error:'..tostring(e)) end
    end
end

if type(Globe.lobbyCheck)=='function' then
    local stockCheck=Globe.lobbyCheck
    function Globe.lobbyCheck(C,id,...)
        local toast=Globe.toast
        Globe.toast=function(title,text,...)
            if type(text)=='string' and string.find(text,'^You have it') then log('MAP_PARTY_TOAST_SKIPPED:ready') return end
            return toast(title,text,...)
        end
        local ok,e=pcall(stockCheck,C,id,...)
        Globe.toast=toast
        if not ok then log('MAP_PARTY_CHECK:error:'..tostring(e)) end
    end
end
log('LOBBY_T20:ready')
return F
