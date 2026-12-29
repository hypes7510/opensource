local api=CoD.Coop8Maps
local Globe=api and api.Globe
local P=CoD.Coop8Progress
if not (Globe and Globe.U and P and P.PERKS) or Globe.progress then return end
Globe.progress=P
local U=Globe.U
local function log(t) if CoD.Coop8 and CoD.Coop8.log then pcall(CoD.Coop8.log,t) end end
local GREEN={0.16,0.85,0.34}
P.W=400
P.BOX={x=1280+28,y=64,w=P.W-56,h=560}
P.ICON,P.GAP,P.PER=56,10,5
P.TAB={x=1254,y=292,w=24,h=118}
P.EDGE=1236
P.MS=260

function P.me(C)
    local now=C and C.clock or 0
    if P.readAt and now>=P.readAt and now-P.readAt<1000 then return P.cache end
    P.readAt=now
    local p,why
    if Globe.ugcPrefix then p,why=Globe.ugcPrefix(C) end
    if not p then
        if why~='busy' and Globe.ugcPrefix then P.cache=false end
        return P.cache
    end
    local rec=Globe.ugcDvar(C,'viii_pp_me')
    if rec=='none' then P.cache={aw=0,ee={},step={},rev=0}
    elseif rec~=nil and rec~='' then P.cache=P.parse(rec) or P.cache end
    if P.cache and P.lastRev~=P.cache.rev then
        P.lastRev=P.cache.rev
        log('PP_PANEL:record_rev_'..tostring(P.cache.rev)..'_aw_'..tostring(P.cache.aw))
    end
    return P.cache
end

local function px(parent,l,t,w,h,rgb,a) return U.picture(parent,nil,l,t,w,h,rgb,a) end
local function text(parent,font,size,l,t,w,rgb,align)
    local e=U.label(parent,font,size,l,t,w,rgb)
    if align and Enum and Enum.LUIAlignment then e:setAlignment(align) end
    return e
end
local function inZm()
    local ok,v=pcall(function() return Engine.IsZombiesGame() and Engine.IsLobbyActive(Enum.LobbyType.LOBBY_TYPE_GAME) end)
    return ok and v==true
end
local CENTER=Enum and Enum.LUIAlignment and Enum.LUIAlignment.LUI_ALIGNMENT_CENTER
local RIGHT=Enum and Enum.LUIAlignment and Enum.LUIAlignment.LUI_ALIGNMENT_RIGHT

local function hoverZone(S,parent,l,t,w,h,on)
    local e=LUI.UIElement.new()
    e:setLeftRight(true,false,l,l+w);e:setTopBottom(true,false,t,t+h)
    e:makeNotFocusable();e:setMouseDisabled(true);e:setHandleMouse(true);e:setHandleMouseButton(false)
    e.currentState='DefaultState'
    e.clipsPerState={DefaultState={DefaultClip=function() end,Over=function() end}}
    e:registerEventHandler('mouseenter',function() pcall(on,true) return true end)
    e:registerEventHandler('mouseleave',function() pcall(on,false) return true end)
    parent:addElement(e)
    S.zones[#S.zones+1]=e
    return e
end

function P.build(C)
    local root=LUI.UIElement.new()

    root:setLeftRight(true,false,0,1280+P.W);root:setTopBottom(true,true,0,0);root:makeNotFocusable()
    root:setMouseDisabled(false);root:setHandleMouse(true);root:setHandleMouseButton(false)
    pcall(function() if root.setForceMouseEventDispatch then root:setForceMouseEventDispatch(true) end end)
    root:setAlpha(0)
    local S={root=root,icons={},zones={},open=false,sel=nil}

    S.frame=LUI.UIElement.new()
    S.frame:setLeftRight(true,false,0,1280);S.frame:setTopBottom(true,true,0,0)
    S.frame:makeNotFocusable();S.frame:setHandleMouse(false)
    root:addElement(S.frame)

    local T=P.TAB
    S.tab=LUI.UIElement.new()
    S.tab:setLeftRight(true,false,T.x,T.x+T.w);S.tab:setTopBottom(true,false,T.y,T.y+T.h)
    S.tab:makeNotFocusable();S.tab:setHandleMouse(false)
    px(S.tab,0,0,T.w,T.h,{0,0,0},0.6);px(S.tab,0,0,2,T.h,GREEN,0.9)
    for i,ch in ipairs({'P','E','R','K','S'}) do text(S.tab,U.FONT_NAME,13,2,6+(i-1)*15,T.w-2,{0.92,0.92,0.92},CENTER):setText(ch) end
    S.tabArrow=text(S.tab,U.FONT_NAME,13,2,T.h-36,T.w-2,GREEN,CENTER);S.tabArrow:setText('>')
    S.tabCount=text(S.tab,U.FONT_SMALL,10,0,T.h-18,T.w,{0.75,0.75,0.75},CENTER)
    root:addElement(S.tab)

    local B=P.BOX
    px(root,B.x,B.y,B.w,B.h,{0,0,0},0.78)
    px(root,B.x,B.y,B.w,1,{1,1,1},0.12);px(root,B.x,B.y+B.h-1,B.w,1,{1,1,1},0.12)
    px(root,B.x,B.y,1,B.h,{1,1,1},0.12);px(root,B.x+B.w-1,B.y,1,B.h,{1,1,1},0.12)
    px(root,B.x,B.y,B.w,3,GREEN,0.9)
    local L,W=B.x+16,B.w-32
    S.title=text(root,U.FONT_NAME,24,L,B.y+14,W,{0.94,0.94,0.94});S.title:setText('PERMAPERKS')
    S.count=text(root,U.FONT_NAME,24,L,B.y+14,W,GREEN,RIGHT)
    S.sub=text(root,U.FONT_SMALL,11,L,B.y+42,W,{0.65,0.65,0.65});S.sub:setText('KEPT BETWEEN MATCHES  -  EARNED THE BO2 WAY')
    px(root,L,B.y+60,W,1,{1,1,1},0.14)
    local gw=P.PER*P.ICON+(P.PER-1)*P.GAP
    local gx,gy=B.x+(B.w-gw)/2,B.y+74
    for i,perk in ipairs(P.PERKS) do
        local x=gx+((i-1)%P.PER)*(P.ICON+P.GAP)
        local y=gy+math.floor((i-1)/P.PER)*(P.ICON+P.GAP)
        local ic={perk=perk}
        ic.off=U.picture(root,'img_viiiplay_pp_'..perk.key..'_off',x,y,P.ICON,P.ICON,nil,1)
        ic.on=U.picture(root,'img_viiiplay_pp_'..perk.key..'_on',x,y,P.ICON,P.ICON,nil,0)
        ic.frame={px(root,x-3,y-3,P.ICON+6,2,{1,1,1},0),px(root,x-3,y+P.ICON+1,P.ICON+6,2,{1,1,1},0),
            px(root,x-3,y-3,2,P.ICON+6,{1,1,1},0),px(root,x+P.ICON+1,y-3,2,P.ICON+6,{1,1,1},0)}
        hoverZone(S,root,x,y,P.ICON,P.ICON,function(on)
            if on then S.hover=i elseif S.hover==i then S.hover=nil end
            P.show(S)
        end)
        S.icons[i]=ic
    end
    local dy=gy+math.ceil(#P.PERKS/P.PER)*(P.ICON+P.GAP)+6
    px(root,L,dy,W,1,{1,1,1},0.14)
    S.name=text(root,U.FONT_NAME,20,L,dy+12,W,{1,1,1})
    S.does=text(root,U.FONT_SMALL,13,L,dy+42,W,{0.9,0.9,0.9})
    S.earn=text(root,U.FONT_SMALL,13,L,dy+66,W,{0.8,0.8,0.8})
    S.lose=text(root,U.FONT_SMALL,13,L,dy+90,W,{0.62,0.62,0.62})
    S.note=text(root,U.FONT_SMALL,11,L,B.y+B.h-46,W,{0.6,0.6,0.6})
    S.back=text(root,U.FONT_SMALL,11,L,B.y+B.h-24,W,{0.7,0.7,0.7});S.back:setText('<  LEFT / CLICK LEFT  -  BACK TO THE LOBBY')
    S.cycle=1;S.cycleAt=0
    C.menu:addElement(root)
    C.pp=S
    log('PP_PANEL:built_v20')
    return S
end

local function rule(t) return t or '' end

function P.show(S)
    local r=S.rec
    local i=S.hover or S.sel or S.cycle
    for k,ic in ipairs(S.icons) do
        local a=(k==i) and 0.9 or 0
        for _,f in ipairs(ic.frame) do f:setAlpha(a) end
    end
    local perk=P.PERKS[i]
    if perk then
        local on=P.active(r,i)
        S.name:setText(perk.name..(on and '   ON' or '   OFF'))
        if on then S.name:setRGB(perk.rgb[1],perk.rgb[2],perk.rgb[3]) else S.name:setRGB(0.75,0.75,0.75) end
        S.does:setText(rule(perk.does))
        S.earn:setText('Earn: '..rule(perk.earn))
        S.lose:setText('Lose: '..rule(perk.lose))
    end
end

function P.refresh(C,S)
    local r=P.me(C)
    S.rec=r or nil
    for i,ic in ipairs(S.icons) do
        local on=P.active(S.rec,i)
        ic.on:setAlpha(on and 1 or 0);ic.off:setAlpha(on and 0 or 1)
    end
    local n=r and (P.count(r)..'/'..#P.PERKS) or ''
    S.count:setText(n);S.tabCount:setText(n)
    if r==false then S.note:setText('PROGRESS NEEDS THE VIIIPLAY HELPER')
    elseif r==nil then S.note:setText('LOADING PROGRESS...')
    else S.note:setText('') end
    local now=C.clock or 0
    if not (S.hover or S.sel) and now-(S.cycleAt or 0)>=3000 then
        S.cycleAt=now
        S.cycle=(S.cycle % #P.PERKS)+1
    end
    P.show(S)
end

function P.setOpen(C,S,open,why)
    if S.open==open then return end
    S.open=open
    local m=C.menu
    local ok,err=pcall(function()
        m:beginAnimation('keyframe',(why=='leave') and 1 or P.MS,true,true)
        if open then m:setLeftRight(true,true,-P.W,-P.W) else m:setLeftRight(true,true,0,0) end
    end)
    S.tab:setAlpha(open and 0 or 1)
    for _,z in ipairs(S.zones) do z:setMouseDisabled(not open) end
    if not open then S.sel=nil;S.hover=nil end
    log('PP_PANEL:'..(open and 'open' or 'closed')..':'..tostring(why)..(ok and '' or ':err_'..tostring(err)))
    P.show(S)
end

function P.onList(C)
    local ok,v=pcall(function() return IsMenuInState(C.menu,'Right') end)
    return ok and v==true
end

function P.key(C,S,ev)
    if not (ev and ev.down) or not S.on or C.menu.occludedBy then return false end
    local b=ev.button
    if S.open then
        if b=='left' or b=='secondary' then P.setOpen(C,S,false,'key_'..b) return true end
        if b=='up' or b=='down' or b=='right' then
            local i=S.sel or S.cycle or 1
            local d=(b=='up') and -1 or 1
            S.sel=((i-1+d)%#P.PERKS)+1
            P.show(S)
            return true
        end
        return false
    end
    if b=='right' and P.onList(C) then P.setOpen(C,S,true,'key_right') return true end
    return false
end

function P.point(S,ev)
    if not (ProjectRootCoordinate and ev and ev.x) then return nil end
    local rx,ry=ProjectRootCoordinate(ev.rootName,ev.x,ev.y)
    local l,t,r,b=S.frame:getRect()
    if not (rx and ry and l and t and r and b) or r<=l or b<=t then return nil end
    return (rx-l)*1280/(r-l),(ry-t)*720/(b-t)
end
function P.mouse(C,S,ev)
    if not S.on or C.menu.occludedBy or not ev or (ev.button and ev.button~='left') then return false end
    local x,y=P.point(S,ev)
    if not x then return false end
    if S.open then
        if x<1280 then P.setOpen(C,S,false,'click_left') return true end
        return false
    end
    if x>=P.EDGE and x<=1280 and y>=40 and y<=680 then P.setOpen(C,S,true,'click_right') return true end
    return false
end

local function hookInput(C,S)
    local m=C.menu
    local hs=m.m_eventHandlers or {}
    local stockKey,stockDown=hs.gamepad_button,hs.mousedown
    m:registerEventHandler('gamepad_button',function(e,ev)
        local ok,took=pcall(P.key,C,S,ev)
        if not ok and P.keyErr~=took then P.keyErr=took;log('PP_PANEL:key_error:'..tostring(took)) end
        if ok and took then return true end
        if stockKey then return stockKey(e,ev) end

        if e.dispatchEventToChildren then return e:dispatchEventToChildren(ev) end
    end)
    m:registerEventHandler('mousedown',function(e,ev)
        local ok,took=pcall(P.mouse,C,S,ev)
        if not ok and P.mouseErr~=took then P.mouseErr=took;log('PP_PANEL:mouse_error:'..tostring(took)) end
        if ok and took then return true end
        if stockDown then return stockDown(e,ev) end
        if LUI.UIElement.MouseButtonEvent then return LUI.UIElement.MouseButtonEvent(e,ev) end
    end)

    pcall(LUI.OverrideFunction_CallOriginalFirst,m,'setState',function()
        if S.open and not P.onList(C) then P.setOpen(C,S,false,'state') end
    end)
    log('PP_PANEL:input_hooked')
end

function P.tick(C)
    local on=C.shown==true and inZm()
    local S=C.pp
    if not S then S=P.build(C);pcall(hookInput,C,S) end
    S.on=on
    if not on and S.open then P.setOpen(C,S,false,'leave') end
    S.root:setAlpha(on and 1 or 0)
    S.root:setMouseDisabled(not on)
    S.tab:setAlpha((on and not S.open) and 1 or 0)
    if on then P.refresh(C,S) end
end

local stockPoll=Globe.lobbyPoll
if type(stockPoll)=='function' then
    function Globe.lobbyPoll(C,...)
        local r=stockPoll(C,...)
        pcall(function()
            if C and C.menu and C.menu.addElement and not C.ppTimer then

                C.ppTimer=LUI.UITimer.newElementTimer(250,false,function()
                    local ok,e=pcall(P.tick,C)
                    if not ok and P.err~=e then P.err=e;log('PP_PANEL:error:'..tostring(e)) end
                end)
                C.menu:addElement(C.ppTimer)
            end
        end)
        return r
    end
end
log('PP_PANEL:ready_v20')
return P
