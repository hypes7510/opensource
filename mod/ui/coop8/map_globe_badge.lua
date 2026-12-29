local api=CoD.Coop8Maps
local Globe=api and api.Globe
local P=CoD.Coop8Progress
if not (Globe and Globe.U and P and P.EE) or Globe.ppBadge then return end
Globe.ppBadge=true
local U=Globe.U
local function log(t) if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(t) end end
local SIZE=22

local canonEE
local function eeFor(canon)
    if not canonEE then
        canonEE={}
        for _,ee in ipairs(P.EE) do
            local ok,_,c=pcall(api.storyOf,ee.id)
            local story=ok and c and api.story and api.story[c]
            if story and story.marker then c=story.marker end
            if ok and c then canonEE[c]=ee end
        end
    end
    return canonEE[canon]
end

local function img(parent,name,rgb)
    local e=LUI.UIImage.new()
    e:setLeftRight(true,true,0,0);e:setTopBottom(true,true,0,0)
    e:setImage(U.img(name))
    if rgb then e:setRGB(rgb[1],rgb[2],rgb[3]) end
    e:setAlpha(0);e:makeNotFocusable();e:setHandleMouse(false)
    parent:addElement(e)
    return e
end

local stockAdd=Globe.addMarker
if type(stockAdd)=='function' then
    function Globe.addMarker(C,canon,story,entry,custom,...)
        local m=stockAdd(C,canon,story,entry,custom,...)
        pcall(function()
            local ee=m and not custom and C and not C.lobby and eeFor(canon)
            if not ee then return end
            local b=LUI.UIElement.new()

            b:setLeftRight(false,true,-SIZE/2,SIZE/2);b:setTopBottom(true,false,-SIZE/2,SIZE/2)
            b:makeNotFocusable();b:setHandleMouse(false);b:setAlpha(0)
            local icon=img(b,ee.on,nil);icon:setAlpha(1)

            local rings,ringSide={},{}
            for k=1,2 do
                local sk=(#ee.sides>=2) and k or 1
                rings[k]=img(b,k==1 and 'img_viiiplay_ee_ring_l' or 'img_viiiplay_ee_ring_r',ee.sides[sk].rgb)
                ringSide[k]=sk
            end
            m.holder:addElement(b)

            m.ppBadge={el=b,rings=rings,ringSide=ringSide,ee=ee,mode={},wave={}}
            C.ppBadges=C.ppBadges or {}
            C.ppBadges[#C.ppBadges+1]=m
        end)
        return m
    end
end

local function setMode(B,e,mode,frac)
    if mode=='' then B.wave[e]=nil;e:setAlpha(0)
    elseif mode=='done' then B.wave[e]=nil;e:setAlpha(1)
    else local lo,hi,ms=P.pulseFor(frac);B.wave[e]={lo,hi,ms} end
end

local stockApply=Globe.applyMarker
if type(stockApply)=='function' then
    function Globe.applyMarker(C,m,focus,...)
        local r=stockApply(C,m,focus,...)
        local B=m and m.ppBadge
        if B then
            pcall(function()
                local rec=P.me and P.me(C)
                local modes,fracs,any={},{},false
                local best,allDone=0,true
                for k=1,2 do
                    local done,frac=P.sideState(rec,B.ee,B.ringSide[k])
                    if done then modes[k]='done' elseif frac>0 then modes[k]=string.format('p%.3f',frac) else modes[k]='' end
                    fracs[k]=frac
                    if modes[k]~='' then any=true end
                    if not done then allDone=false;if frac>best then best=frac end end
                end
                local show=any and (m.a or 0)>0.3
                local elMode=show and (allDone and 'done' or string.format('p%.3f',best)) or ''
                if elMode~=B.elMode then
                    B.elMode=elMode
                    setMode(B,B.el,elMode,best)
                    if B.wave[B.el] then local w=B.wave[B.el];w[1]=math.max(0.35,w[1]) end
                    log('PP_BADGE:'..tostring(B.ee.id)..'_badge_'..(elMode=='' and 'off' or elMode))
                end
                B.shown=show
                for k=1,2 do
                    local md=show and modes[k] or ''
                    if md~=B.mode[k] then
                        B.mode[k]=md
                        setMode(B,B.rings[k],md,fracs[k])
                        if show then log('PP_BADGE:'..tostring(B.ee.id)..'_ring'..k..'_'..(md=='' and 'off' or md)) end
                    end
                end
            end)
        end
        return r
    end
end

local stockTick=Globe.tick
if type(stockTick)=='function' then
    function Globe.tick(C,event,...)
        local r=stockTick(C,event,...)
        local list=C and not C.lobby and C.ppBadges
        if list then
            local t=C.clock or 0
            for _,m in ipairs(list) do
                local B=m.ppBadge
                if B and B.shown then
                    for e,w in pairs(B.wave) do
                        local a=w[1]+(w[2]-w[1])*(0.5-0.5*math.cos(math.pi*t/w[3]))
                        e:setAlpha(a)
                    end
                end
            end
        end
        return r
    end
end
log('PP_BADGE:ready_v20')
