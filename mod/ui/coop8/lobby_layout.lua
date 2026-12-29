local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe or Globe.lobbyLayout then return end
local function log(t) if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(t) end end
local L={}
Globe.lobbyLayout=L
L.S=0.55
L.CX,L.CY=675,200
L.BOX={x=505,y=306,w=340,h=206}
L.TX,L.TW=517,316
L.WORDMARK={-65,135}
L.CARD={prompt=22,panel=22,panelUnder=70}

local function fx(x) return 640+(x-L.CX)/L.S end
local function fy(y) return 360+(y-L.CY)/L.S end
local function put(e,x,y,w,h)
    if not e or type(e)=='function' then return end
    e:setLeftRight(true,false,fx(x),fx(x+w));e:setTopBottom(true,false,fy(y),fy(y)+h/L.S)
end
local function hide(e) if e and type(e)~='function' then e:setAlpha(0) end end
local cardPanel

function L.yearLine(C)
    put(C.yearT,L.TX,348,90,18);put(C.tlT,L.TX+96,354,L.TW-96,10)
end

function L.apply(C)
    local r=C.root
    local dx,dy=L.CX-640,L.CY-360
    r:setLeftRight(false,false,-640+dx,640+dx);r:setTopBottom(false,false,-360+dy,360+dy)
    if r.setScale then r:setScale(L.S) end
    local B,x,w=L.BOX,L.TX,L.TW
    put(C.panelBox,B.x,B.y,B.w,B.h);put(C.panelBar,B.x,B.y,B.w,2);put(C.panelRule,x,342,w,1)
    put(C.nameT,x,312,w,26)
    L.yearLine(C)
    put(C.placeT,x,370,w,10)
    put(C.bodyT,x,384,w,12)
    put(C.statusT,x,452,w,10)
    put(C.folderT,x,466,w,10)
    hide(C.titleT)
    hide(C.art)
    C.layoutDone=true
    log('LOBBY_LAYOUT:applied')
end

local stockBuild=Globe.lobbyBuild
if type(stockBuild)=='function' then
    function Globe.lobbyBuild(menu,controller,...)
        local C=stockBuild(menu,controller,...)
        if type(C)=='table' and C.root then
            local ok,err=pcall(L.apply,C)
            if not ok then log('LOBBY_LAYOUT:error:'..tostring(err)) end
            pcall(cardPanel,C)
        end
        return C
    end
end

local stockArt=Globe.panelArt
if type(stockArt)=='function' then
    function Globe.panelArt(C,story,...)
        local r=stockArt(C,story,...)
        if C and C.layoutDone then
            pcall(L.yearLine,C);hide(C.art)
        elseif C and not C.lobby and C.cardOn and C.P then
            local P=C.P
            pcall(function()
                C.yearT:setLeftRight(true,false,P.x,P.x+140);C.tlT:setLeftRight(true,false,P.x+140,P.x+P.w)
            end)
        end
        return r
    end
end

local stockPoll=Globe.lobbyPoll
if type(stockPoll)=='function' then
    function Globe.lobbyPoll(C,...)
        local r=stockPoll(C,...)
        local menu=C and C.menu
        local wm=menu and menu.coop8Wordmark
        if wm and type(wm)~='function' then
            if C.shown then
                wm:setTopBottom(true,false,L.WORDMARK[1],L.WORDMARK[2]);C.wordmarkMoved=true
            elseif C.wordmarkMoved then
                C.wordmarkMoved=false
                if type(menu.coop8WordmarkPlace)=='function' then pcall(menu.coop8WordmarkPlace) end
            end
        end
        return r
    end
end

local Party=Globe.Party
if Party and Party.voteKey and Party.voteKey.BOX then Party.voteKey.BOX.y=L.CARD.prompt end

cardPanel=function(C)
    local V=Party and Party.mapVote
    if not (V and type(V.place)=='function') then return end
    local y=C.voteShown and L.CARD.panelUnder or L.CARD.panel
    if C.panelY~=y then C.panelY=y;V.place(C,y) end
end
local stockNote=Globe.lobbyNote
if type(stockNote)=='function' then
    function Globe.lobbyNote(C,...)
        local r=stockNote(C,...)
        pcall(cardPanel,C)
        return r
    end
end
log('LOBBY_LAYOUT:ready')
return L
