local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe or Globe.livingReady then return end
Globe.livingReady=true
CoD.Coop8=CoD.Coop8 or {}

local L={MOVIES={tranzit='viiiplay_tranzit_living',soe='viiiplay_zod_rain',origins='viiiplay_tomb_trench',
    nacht='viiiplay_nacht_bunker',mob='viiiplay_mob_cellblock',verruckt='viiiplay_asylum_courtyard',
    moon='viiiplay_moon_griffin',five='viiiplay_five_warroom',kino='viiiplay_kino_reel'},

    SOUNDS={tranzit='viiiplay_lobby_tranzit',kino='viiiplay_lobby_kino',mob='viiiplay_lobby_mob',verruckt='viiiplay_lobby_verruckt'},
    DIM=0.45,MISSING_MS=1500,FADE_MS=500,missing={}}
CoD.Coop8.TranZitLiving=L
local function log(t) if CoD.Coop8.log then CoD.Coop8.log('TZ_LIVING:'..t) end end
local function now() return (Engine.milliseconds and Engine.milliseconds()) or 0 end
local function off()
    local ok,v=pcall(function() return Dvar.coop8_tranzit_living:get() end)
    return ok and tostring(v)=='0'
end

local function cover(e)
    local a=1.7778
    pcall(function() a=Engine.GetAspectRatio() or a end)
    if a>1.79 then
        local w=360*a;local h=w*9/16
        e:setLeftRight(false,false,-w,w);e:setTopBottom(false,false,-h,h)
    else
        e:setLeftRight(false,false,-640,640);e:setTopBottom(false,false,-360,360)
    end
end

local S={}
L.sound=S
local function soundLen(a)
    if not (Engine and Engine.GetSoundPlaybackTime) then return nil end
    local ok,len=pcall(Engine.GetSoundPlaybackTime,a)
    if ok and type(len)=='number' and len>0 then return len end
end

local function stopSound(why)
    if not S.alias then return end
    if S.timer then pcall(function() S.timer:close() end);S.timer=nil end
    if Engine and Engine.StopSound then pcall(Engine.StopSound,S.alias) end
    log('sound:stop:'..S.alias..':'..tostring(why))
    S.alias=nil
end
local function startSound(alias)
    if not alias or off() then
        if S.alias then stopSound('none') end
        return
    end
    if S.alias==alias then return end
    if S.alias then stopSound('switch') end
    local len=soundLen(alias)
    if not len then
        S.tries=(S.tries or 0)+1
        if S.tries<=3 then log('sound:missing:'..alias) end
        return
    end
    S.alias=alias;S.plays=1
    pcall(Engine.PlaySound,alias)
    local root=LUI.primaryRoot
    if root and LUI.UITimer and LUI.UITimer.newElementTimer then
        S.timer=LUI.UITimer.newElementTimer(len,false,function()
            if S.alias~=alias then return end
            pcall(Engine.PlaySound,alias);S.plays=S.plays+1
        end)
        root:addElement(S.timer)
    end
    log('sound:play:'..alias..':len='..tostring(len))
end
L.startSound=startSound;L.stopSound=stopSound

local function stopEl(e) if e then pcall(e.setupMoviePlayback,e,'') end end
function L.stop(why)
    local o=L.owner
    if not o then return end
    L.owner=nil;o.playing=nil
    if o.el then o.el:setAlpha(0);stopEl(o.el) end
    if o.dim then o.dim:setAlpha(0) end
    stopSound(why)
    log('stop:'..tostring(why))
end
local function start(o)
    if L.owner==o and o.playing==o.movie then return end
    if L.owner then L.stop('handover') end
    if L.missing[o.movie] then return end
    L.owner=o;o.started=now();o.playing=o.movie
    o.el:setAlpha(0)
    if not pcall(o.el.setupMoviePlayback,o.el,o.movie,false,true,'') then pcall(o.el.setupMoviePlayback,o.el,o.movie) end
    o.el:beginAnimation('coop8_living_in',L.FADE_MS);o.el:setAlpha(1)
    if o.dim then o.dim:beginAnimation('coop8_living_dim',L.FADE_MS);o.dim:setAlpha(L.DIM) end
    log('play:'..o.where..':'..o.movie)
    startSound(o.canon and L.SOUNDS[o.canon])
end

local function host(menu,before)
    local o=menu.coop8Living
    if o and type(o)=='table' then return o end
    o={menu=menu,where='lobby'}
    local e=LUI.UIImage.new()
    cover(e);e:setAlpha(0);e:makeNotFocusable();e:setHandleMouse(false)
    e:setupMoviePlayback('')
    local d=LUI.UIImage.new()
    d:setLeftRight(true,true,-400,400);d:setTopBottom(true,true,-200,200);d:setRGB(0,0,0);d:setAlpha(0)
    d:makeNotFocusable();d:setHandleMouse(false)
    if before and pcall(e.addElementBefore,e,before) then pcall(d.addElementBefore,d,before) else menu:addElement(e);menu:addElement(d) end
    o.el=e;o.dim=d

    local function finished()
        if L.owner~=o then return end
        if now()-(o.started or 0)<L.MISSING_MS then
            L.missing[o.playing or '?']=true;log('missing:'..tostring(o.playing));L.stop('missing');return
        end
        o.started=now();o.restarts=(o.restarts or 0)+1
        pcall(o.el.setupMoviePlayback,o.el,o.playing,false,true,'')
        if o.restarts<=3 then log('restart:'..o.restarts) end
    end
    e:registerEventHandler('finished_movie_playback',function() finished() end)

    if LUI.UITimer and LUI.UITimer.newElementTimer then
        menu:addElement(LUI.UITimer.newElementTimer(250,false,function()
            local ok,err=pcall(L.poll,o)
            if not ok and not o.failed then o.failed=true;log('poll:'..tostring(err)) end
        end))
    end
    menu.coop8Living=o
    return o
end

function L.poll(o)
    local want=o.movie and not off() and not o.menu.occludedBy and not L.pickerOpen
    if want then start(o) elseif L.owner==o then L.stop(o.where..':leave') end
end

local function movieOf(id)
    if id==nil or id=='' then return nil end
    local ok,_,canon=pcall(api.storyOf,id)
    if ok and canon and L.MOVIES[canon] then return L.MOVIES[canon],canon end
end

local stockPoll=Globe.lobbyPoll
if type(stockPoll)=='function' then
    function Globe.lobbyPoll(C,...)
        local r=stockPoll(C,...)
        local o=C.menu and C.root and host(C.menu,C.root)
        if o then
            local mv,canon=nil,nil
            if C.shown then mv,canon=movieOf(Globe.lobbyMapId()) end
            o.movie=mv;o.canon=canon;L.poll(o)
        end
        return r
    end
end

local stockBackdrop=api.bo2Backdrop
if type(stockBackdrop)=='function' then
    function api.bo2Backdrop(menu,...)
        local root=stockBackdrop(menu,...)
        if menu then
            L.pickerOpen=menu;L.stop('picker:open')
            local function closed() if L.pickerOpen==menu then L.pickerOpen=nil end end
            menu:registerEventHandler('menu_closed',function() closed() end)
            local stockClose=menu.close
            if type(stockClose)=='function' then menu.close=function(self,...) closed();return stockClose(self,...) end end
        end
        return root
    end
end

for _,name in ipairs({'Coop8CutscenePlayer','Coop8Movie','Coop8OutroFront'}) do
    local stock=LUI.createMenu and LUI.createMenu[name]
    if type(stock)=='function' then
        LUI.createMenu[name]=function(...) L.stop(name);return stock(...) end
    end
end

for _,name in ipairs({'StopFrontendMusic','Shutdown'}) do
    local stock=CoD[name]
    if type(stock)=='function' then
        CoD[name]=function(...) L.stop(name);return stock(...) end
    end
end
log('ready')
