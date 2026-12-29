local api=CoD.Coop8Maps
local Globe=api and api.Globe
local Party=Globe and Globe.Party
if not Party or not Globe.memberReady or Party.usermapReady then return end
Party.usermapReady=true
local stockMapId=Globe.stockMapId
local function log(t) if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(t) end end

local listedCache={}
local function missingStory(map)
    local id=tostring(map or '')
    local ws=string.match(id,'^%d+$')~=nil

    if not ws and (id=='' or (CoD.mapsTable and CoD.mapsTable[id]~=nil) or (Globe.lobbyUgcName())~=id) then return nil end
    local okT,now=pcall(Engine.milliseconds)
    now=okT and tonumber(now) or 0
    local c=listedCache[id]
    if not c or now-c.t>2000 or now<c.t then c={t=now,listed=Globe.listedId(id)};listedCache[id]=c end
    if c.listed then return nil end
    local ok,story,canon=pcall(api.storyOf,id)
    if ok and story then return story,canon end

    if (Globe.lobbyUgcName())~=id then return nil end
    return {name=Globe.nameForId and Globe.nameForId(id) or (ws and 'Workshop map '..id) or id,
        text=ws and "A Steam Workshop map the host picked. It isn't on this PC yet." or "A map from the host's PC. It isn't on this PC."}
end

local function cardStory(map)
    local pend=Party.pendingId()
    if pend and tostring(map)==tostring(stockMapId() or '') then
        local ok,story,canon=pcall(api.storyOf,pend)
        if ok and story then return story,canon end
    end
    return missingStory(map)
end
local function shippedArt(canon)
    for zone,image in pairs(CoD.Coop8 and CoD.Coop8.mapLoadingImages or {}) do
        local ok,_,c=pcall(api.storyOf,zone)
        if ok and c==canon then return image end
    end
end
local cardSeen={}
if type(MapNameToLocalizedMapName)=='function' and not api.cardNameHooked then
    api.cardNameHooked=true
    local stockName=MapNameToLocalizedMapName
    MapNameToLocalizedMapName=function(map,...)
        local story=cardStory(map)
        if story then
            if not cardSeen.name then cardSeen.name=true;log('MAP_PARTY_CARD:name:'..tostring(map)) end
            return Engine.ToUpper(story.name)
        end
        return stockName(map,...)
    end
end
if CoD.GetMapValue and not api.cardValueHooked then
    api.cardValueHooked=true
    local stockValue=CoD.GetMapValue
    CoD.GetMapValue=function(map,field,...)
        local story,canon=cardStory(map)
        if story then
            local f=tostring(field)
            if not cardSeen[f] then cardSeen[f]=true;log('MAP_PARTY_CARD:'..f..':'..tostring(map)) end
            if f=='mapName' or f=='mapNameCaps' then return Engine.ToUpper(story.name) end
            if f=='mapDescription' then return story.text end
            if string.find(string.lower(f),'image',1,true) then
                local art=canon and shippedArt(canon)
                if art then return art end
            end
        end
        return stockValue(map,field,...)
    end
end

function Globe.localMapId()
    local ok,id=pcall(Globe.lobbyMapId)
    id=ok and id and tostring(id)
    if not id or id=='' or string.match(id,'^%d+$') or (CoD.mapsTable and CoD.mapsTable[id]~=nil) then return nil end
    if (Globe.lobbyUgcName())~=id then return nil end
    return id
end
local function nameOf(id) return Engine.ToUpper(tostring(Globe.nameForId(id) or id)) end
local function isPackage(id)
    for _,s in pairs(api.installSrc or {}) do if s.pkg==id then return true end end
    return false
end
function Globe.localText(id)
    if isPackage(id) then
        return nameOf(id).." comes with the VIIIPlay installer, not the Steam Workshop, so it can't be downloaded from the lobby.\n\n"
            .."Run the latest VIIIPlay installer (ask the host for it), then join again."
    end
    return 'The host picked '..nameOf(id)..", a map that is only on the host's PC. It isn't on the Steam Workshop, so it can't be downloaded from the lobby.\n\n"
        .."Ask the host to pick another map."
end

function Party.localKey(name)
    local h=7
    for i=1,#name do h=(h*31+string.byte(name,i))%9999999967 end
    return '77'..string.format('%010.0f',h)
end

function Party.localMissing(id)
    local U=CoD.LobbyUtility
    if not (U and type(U.GetClientList)=='function') then return {} end
    local out,key={},Party.localKey(id)
    local cl=Party.clients(U.GetClientList())
    for _,c in ipairs(type(cl)=='table' and cl or {}) do
        if type(c)=='table' then
            local p=Party.peers[string.sub(tostring(Party.hex(c.xuid) or ''),-8)]
            if not (c.isLocal==1 or c.isLocal==true) and p and p.id==key and p.c=='m' then out[#out+1]=tostring(c.gamertag) end
        end
    end
    return out
end

local stockDecorate=Party.decorate
function Party.decorate(list)
    stockDecorate(list)
    local id=Globe.localMapId()
    local cl=id and Party.clients(list)
    if type(cl)~='table' then return end
    local key=Party.localKey(id)
    for _,c in ipairs(cl) do
        if type(c)=='table' and c.gamertag then
            local miss
            if c.isLocal==1 or c.isLocal==true then miss=not Globe.listedId(id)
            else local p=Party.peers[string.sub(tostring(Party.hex(c.xuid) or ''),-8)];miss=p and p.id==key and p.c=='m' end
            if miss then c.gamertag=tostring(c.gamertag)..'   MISSING' end
        end
    end
end

local stockTick=Party.tick
function Party.tick(C)
    stockTick(C)
    local id=Globe.localMapId()
    if not id then return end
    local now=C.clock or 0
    if id~=Party.localSeen then Party.localSeen=id;Party.localWarn=nil;Party.exiting=nil;log('MAP_LOCAL:'..id..':'..(Globe.listedId(id) and 'have' or 'missing')) end
    if Party.amHost() then Party.read(C)
    else
        local code=Globe.listedId(id) and 1 or 3
        local key=Party.localKey(id)
        local k=key..'_'..code
        if (k~=Party.sentKey or now-(Party.sentAt or -1e9)>30000) and not Globe.dbBusy(C) and Globe.ugcSend('p',key..code..(code==1 and '100' or '000'),C) then
            Party.sentKey,Party.sentAt=k,now
            log('MAP_LOCAL_PUBLISH:'..id..':'..k)
        end
    end
    local sig=id..table.concat(Party.localMissing(id),',')
    if sig~=Party.localSig then Party.localSig=sig;Party.refresh() end
end

local LB=CoD.LobbyBase
if LB and type(LB.LaunchGame)=='function' and not api.localGateHooked then
    api.localGateHooked=true
    local inner=LB.LaunchGame
    LB.LaunchGame=function(menu,controller,lobbyType,...)
        local id=Globe.localMapId()
        local ok,miss=pcall(Party.localMissing,id or '')
        if id and ok and #miss>0 then
            local now,w=Party.ms(),Party.localWarn
            if not (w and w.id==id and now>=w.t and now-w.t<=15000) then
                Party.localWarn={id=id,t=now}
                log('MAP_LOCAL_GATE:blocked:'..id..':'..table.concat(miss,','))
                local names={}
                for i=1,math.min(3,#miss) do names[i]=miss[i] end
                Globe.toast('CAN\'T START YET',table.concat(names,', ')..(#miss>3 and (' and '..(#miss-3)..' more') or '')..' can\'t get it. START again to go.')
                return
            end
            log('MAP_LOCAL_GATE:anyway:'..id)
            Party.localWarn=nil
        end
        return inner(menu,controller,lobbyType,...)
    end
end

function Party.localExit(event)
    local id=Globe.localMapId()
    if not id or tostring(event.modName or '')~=id or Globe.listedId(id) or (Globe.lastCaps or 0)<3 or Party.exiting==id then return end
    Party.exiting=id
    log('MAP_LOCAL_EXIT:'..id)
    Globe.toast('THE HOST STARTED WITHOUT YOU',nameOf(id)..' isn\'t here. Back to your lobby.')
    Globe.leaveLobby({controller=Engine.GetPrimaryController and Engine.GetPrimaryController() or 0},id)
end
if LB and type(LB.UGCActivity)=='function' and not api.localExitHooked then
    api.localExitHooked=true
    local innerUA=LB.UGCActivity
    LB.UGCActivity=function(menu,event,...)
        if type(event)=='table' and event.type=='install_started' then pcall(Party.localExit,event) end
        return innerUA(menu,event,...)
    end
end

function Globe.lobbyLocal(C,mapId,now)
    local id=Globe.localMapId()
    if not id or Globe.listedId(id) then
        if C.localShown then
            C.localShown,C.localTold,C.drawn=nil,nil,false
            local g=Globe.U.GREY
            C.statusT:setRGB(g[1],g[2],g[3])
        end
        return
    end
    C.statusT:setText('NOT ON THIS PC  -  IT CAN\'T BE DOWNLOADED HERE');C.statusT:setRGB(1,0.6,0.25)
    if C.localShown~=id then C.localShown,C.localTold=id,nil;log('MAP_LOCAL_MISSING:'..id) end
    if C.localTold==id or C.menu.occludedBy then return end
    C.localTold=id
    Globe.lobbyPopup(C,{canon='lobby',C=C,lobbyId=id,title='YOU DON\'T HAVE THIS MAP',text=Globe.localText(id),
        rows={{'OK',function() end},{'LEAVE THE LOBBY',function() Globe.leaveLobby(C,id) end}}},'MAP_LOCAL_POPUP:'..id)
end

return nil
