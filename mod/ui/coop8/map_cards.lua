local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe or not Globe.U or Globe.cardsReady then return end
Globe.cardsReady=true
local U=Globe.U
local Cards={}
CoD.Coop8=CoD.Coop8 or {}
CoD.Coop8.MapCards=Cards
local function log(t) if CoD.Coop8.log then CoD.Coop8.log(t) end end

local PRE='img_viiiplay_card_'
local CARD={}
CARD.origins='tomb';CARD.mob='prison';CARD.nacht='prototype';CARD.verruckt='asylum';CARD.shino='sumpf'
CARD.riese='factory';CARD.kino='theater';CARD.five='pentagon';CARD.ascension='cosmodrome';CARD.cotd='coast'
CARD.shangri='temple';CARD.moon='moon';CARD.tranzit='transit';CARD.dierise='highrise';CARD.buried='buried'
CARD.soe='zod';CARD.giant='factory';CARD.eisendrache='castle';CARD.zetsubou='island';CARD.gorod='stalingrad'
CARD.revelations='genesis'
Cards.CARD=CARD

local reg={}
local function have(name)
    if reg[name]==nil then
        local ok,im=pcall(RegisterImage,name)
        reg[name]=(ok and im) or false
    end
    return reg[name]
end
Cards.have=have
local ready,missing=0,{}
for _,s in pairs(CARD) do
    if reg[PRE..s]==nil then
        if have(PRE..s) then ready=ready+1 else missing[#missing+1]=s end
    end
end
log('MAP_CARDS:ready_'..ready..':missing_'..#missing..':'..table.concat(missing,','))

local function listed(id)
    local ok,v=pcall(function() return Globe.listedId and Globe.listedId(tostring(id)) end)
    return ok and v and true or false
end

function Cards.imageFor(map)
    if map==nil or map=='' then return nil end
    local ok,story,canon=pcall(api.storyOf,map)
    if not ok or not canon then return nil end
    local s=CARD[canon]

    if not s and story and story.marker and not listed(map) then s=CARD[story.marker] end
    if s and have(PRE..s) then return PRE..s end
end

local function bo3Map()
    local ok,v=pcall(function() return Dvar.ui_mapname:get() end)
    if ok and type(v)=='string' and v~='' then return v end
end

local function nextMap()
    local ok,v=pcall(function()
        local root=Engine.GetModel(Engine.GetGlobalModel(),'MapVote')
        local m=root and Engine.GetModel(root,'mapVoteMapNext')
        return m and Engine.GetModelValue(m)
    end)
    if ok and v~=nil and tostring(v)~='' then return tostring(v) end
end
Cards.nextMap=nextMap
function Cards.shownMap(map)
    local id=tostring(map or '')
    if id=='' or (id~=bo3Map() and id~=nextMap()) then return map end
    local ok,cur=pcall(Globe.lobbyMapId)
    if ok and cur and tostring(cur)~='' then return cur end
    return map
end

local seen={}
if type(MapNameToMapImage)=='function' and not api.cardsImageHooked then
    api.cardsImageHooked=true
    local stockImage=MapNameToMapImage
    MapNameToMapImage=function(map,...)
        local ok,shown,name=pcall(function() local m=Cards.shownMap(map);return m,Cards.imageFor(m) end)
        if ok and name then
            local k=tostring(map)..'>'..tostring(shown)
            if not seen[k] then seen[k]=true;log('MAP_CARD:'..k..':'..name) end
            return name
        end
        return stockImage(map,...)
    end
end

if type(MapImageToModPreview)=='function' and not api.cardsPreviewHooked then
    api.cardsPreviewHooked=true
    local stockPreview=MapImageToModPreview
    MapImageToModPreview=function(image,...)
        if type(image)=='string' then
            if string.sub(image,1,13)=='img_viiiplay_' then return image end
            local ok,name=pcall(Cards.imageFor,image)
            if ok and name then return name end
        end
        return stockPreview(image,...)
    end
end

function Cards.refresh(why)
    local ok,err=pcall(function()
        local root=Engine.GetModel(Engine.GetGlobalModel(),'MapVote')
        local m=root and Engine.GetModel(root,'mapVoteMapNext')
        local v=m and Engine.GetModelValue(m)
        if not v or v=='' or not Engine.ForceNotifyModelSubscriptions then return end
        Engine.ForceNotifyModelSubscriptions(m)
    end)
    if not ok and not Cards.failed then Cards.failed=true;log('MAP_CARD_REFRESH:'..tostring(why)..':'..tostring(err)) end
    return ok
end
local stockShow=Globe.lobbyShow
if type(stockShow)=='function' then
    function Globe.lobbyShow(C,id,...)
        local r=stockShow(C,id,...)
        local key=tostring(id)
        if key~=Cards.lobbyKey then Cards.lobbyKey=key;Cards.refresh('map') end
        return r
    end
end

local stockPoll=Globe.lobbyPoll
if type(stockPoll)=='function' then
    function Globe.lobbyPoll(C,...)
        local r=stockPoll(C,...)
        local ok,id=pcall(Globe.lobbyMapId)
        local key=tostring(ok and id or '')..'|'..tostring(nextMap() or '')
        if C.shown and key~=Cards.pollKey then Cards.pollKey=key;Cards.refresh('poll');log('MAP_CARD_POLL:'..key) end
        return r
    end
end

local stockPick=Globe.pickMissing
if type(stockPick)=='function' then
    function Globe.pickMissing(...)
        local r=stockPick(...)
        if r then Cards.refresh('pick') end
        return r
    end
end

local function put(e,l,t,w,h)
    e:setLeftRight(true,false,l,l+w);e:setTopBottom(true,false,t,t+h)
end
function Cards.layout(C,on)
    if C.cardOn==on then return end
    C.cardOn=on
    local P=C.P
    if on then
        put(C.yearT,P.x,P.y+157,140,24);put(C.tlT,P.x+140,P.y+163,P.w-140,15)
        put(C.titleT,P.x,P.y+185,P.w,24);put(C.placeT,P.x,P.y+213,P.w,16);put(C.bodyT,P.x,P.y+236,P.w,18)
    else

        C.yearT:setTopBottom(true,false,P.y+24,P.y+54);C.tlT:setTopBottom(true,false,P.y+62,P.y+77)
        put(C.titleT,P.x,P.y+132,P.w,24);put(C.placeT,P.x,P.y+162,P.w,16);put(C.bodyT,P.x,P.y+190,P.w,18)
    end
end
local stockPanel=Globe.panel
function Globe.panel(C)
    stockPanel(C)
    if C.lobby or not C.P then return end

    C.cardImg=U.picture(C.root,nil,C.P.x,C.P.y,C.P.w,150,nil,0)
end
local function canonOf(story)
    for canon,s in pairs(api.story) do if s==story then return canon end end
end
local stockArt=Globe.panelArt
function Globe.panelArt(C,story)
    stockArt(C,story)
    if not C.cardImg then return end
    local canon=story and canonOf(story)
    local s=canon and (CARD[canon] or (story.marker and CARD[story.marker]))
    local im=s and have(PRE..s)
    if im then
        C.cardImg:setImage(im);C.cardImg:setAlpha(1)
        C.art:setAlpha(0)
        if C.preview then C.preview:setAlpha(0) end
        Cards.layout(C,true)
    else
        C.cardImg:setAlpha(0)
        Cards.layout(C,false)
    end
end
