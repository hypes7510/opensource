local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe then return end
local U=Globe.U
local frameImage,picture,G=U.frameImage,U.picture,U.G

local function align(lon) return math.floor((lon+180)/G.step+0.5)*G.step-180 end
local function wrap(d) return ((d+540)%360)-180 end

function Globe.view(C)
    local k=math.floor(((C.state.lon+180)%360)/G.step+0.5)%G.frames
    C.state.viewLon=k*G.step-180
    if C.viewK~=k then
        C.earthA:setImage(frameImage(k))
        if C.add then C.earthA:setMaterial(C.add) end
        C.viewK=k
    end
    C.earthA:setAlpha(1);C.earthB:setAlpha(0)
end

local VMAX,VMIN,ACC=300,60,1600
function Globe.spin(C,dt)
    local s=C.state
    local goal=align(s.targetLon)
    local rem=wrap(goal-s.lon)
    if math.abs(rem)<0.001 then
        if s.lon~=goal or s.moving then s.lon,s.moving,s.v=goal,false,0;return true end
        return false
    end
    local dir=rem>0 and 1 or -1
    if not s.moving or s.dir~=dir then s.v=0 end
    s.moving,s.dir=true,dir
    local want=math.min(VMAX,math.max(VMIN,math.abs(rem)*6))
    s.v=math.min(want,(s.v or 0)+ACC*dt/1000)
    s.v=math.max(s.v,VMIN*0.5)

    local n=math.max(1,math.floor(s.v*dt/1000/G.step+0.5))
    local step=n*G.step
    if step>=math.abs(rem) then s.lon,s.moving,s.v=goal,false,0 else s.lon=align(s.lon)+step*dir end
    return true
end

function Globe.calm(C,dt)
    local s=C.state
    local calm=s.calm or 1
    if s.moving then calm=0 elseif calm<1 then calm=math.min(1,calm+dt/250) else return false end
    if calm==s.calm then return false end
    s.calm=calm
    return true
end

function Globe.tick(C,event)
    local dt=event and event.timeElapsed
    if type(dt)~='number' or dt<=0 then dt=16 end
    if dt>100 then dt=100 end

    C.clock=(C.clock or 0)+dt
    if C.lobby and not C.shown then return end
    local turned=Globe.spin(C,dt)
    local faded=Globe.calm(C,dt)
    if turned then Globe.view(C) end
    if turned or faded then Globe.place(C) end
    if C.rocks then Globe.orbit(C,dt) end
    if C.streaks then Globe.meteorStep(C,dt) end
end

local function hash(i,k) return (math.sin(i*12.9898+k*78.233)*43758.5453)%1 end

local DIR={x=-math.cos(math.rad(28)),y=math.sin(math.rad(28))}

function Globe.meteors(C)
    C.streaks={}
    for i=1,3 do
        local e=picture(C.sky,'coop8_globe_streak',0,0,1,1,nil,0)
        if C.add then e:setMaterial(C.add) end
        C.streaks[i]={e=e,wait=600+i*2100,n=i*11}
    end
end

function Globe.launchMeteor(s)
    s.n=s.n+1
    local n=s.n
    s.w=120+hash(n,1)*150
    s.x0,s.y0=420+hash(n,2)*900,-40+hash(n,3)*260
    s.len=420+hash(n,4)*420
    s.dur=s.len/(750+hash(n,5)*450)*1000
    s.t=0
end

function Globe.meteorStep(C,dt)
    for _,s in ipairs(C.streaks) do
        if s.t then
            s.t=s.t+dt
            local u=s.t/s.dur
            if u>=1 then
                s.t=nil;s.e:setAlpha(0)
                s.wait=2500+hash(s.n,6)*5000
            else
                local hx,hy=s.x0+DIR.x*s.len*u,s.y0+DIR.y*s.len*u
                local w,h=s.w,s.w/2
                s.e:setLeftRight(true,false,hx-w*0.08,hx+w*0.92)
                s.e:setTopBottom(true,false,hy-h*0.88,hy+h*0.12)
                s.e:setAlpha(math.min(1,u*6)*math.min(1,(1-u)*3)*0.9)
            end
        else
            s.wait=s.wait-dt
            if s.wait<=0 then Globe.launchMeteor(s) end
        end
    end
end

function Globe.rock(C,i)
    local r={}
    r.a=1.22+hash(i,1)*0.72
    r.b=r.a*(0.86+hash(i,2)*0.14)
    r.th=hash(i,3)*math.pi*2
    r.w=0.34/(r.a^1.5)*(0.8+hash(i,4)*0.4)
    r.open=math.rad(16+hash(i,5)*10)
    r.roll=math.rad(-24+(hash(i,6)-0.5)*14)
    r.size=10+hash(i,7)*26
    if i%4==0 then r.size=r.size*0.6 end
    r.rot=hash(i,8)*360
    r.spin=(hash(i,9)-0.5)*60
    r.back=picture(C.rockBack,'coop8_bo2_bkg_meteor',0,0,1,1,nil,0)
    r.front=picture(C.rockFront,'coop8_bo2_bkg_meteor',0,0,1,1,nil,0)
    C.rocks[#C.rocks+1]=r
end

function Globe.rocks(C)
    C.rocks={}
    for i=1,16 do Globe.rock(C,i) end
    Globe.orbit(C,0)
end

function Globe.orbit(C,dt)
    for _,r in ipairs(C.rocks) do
        r.th=r.th+r.w*dt/1000
        r.rot=r.rot+r.spin*dt/1000
        local x,y=r.a*math.cos(r.th),r.b*math.sin(r.th)

        local sy,z=y*math.sin(r.open),-y*math.cos(r.open)
        local cr,sr=math.cos(r.roll),math.sin(r.roll)
        local px=G.cx+(x*cr-sy*sr)*G.r
        local py=G.cy-(x*sr+sy*cr)*G.r
        local d=z/r.a
        local h=r.size*(1+0.22*d)/2
        local e,other=r.front,r.back
        if z<0 then e,other=r.back,r.front end
        if r.side~=e then other:setAlpha(0);e:setAlpha(0.95);r.side=e end
        e:setLeftRight(true,false,px-h,px+h);e:setTopBottom(true,false,py-h,py+h)
        local lum=0.55+0.45*(d+1)/2
        e:setRGB(lum,lum,lum)
        if e.setZRot then e:setZRot(r.rot) end
    end
end

function Globe.push(a,b,seed)
    local dx,dy=b.x-a.x,b.y-a.y
    local d=math.sqrt(dx*dx+dy*dy)
    local need=a.s+b.s+4
    if d>=need then return end
    if d<0.01 then dx,dy,d=math.cos(seed),math.sin(seed),1 end
    local fa,fb=0.5,0.5
    if a.fixed then fa,fb=0,1 elseif b.fixed then fa,fb=1,0 end
    local p=need-d
    a.x=a.x-dx/d*p*fa;a.y=a.y-dy/d*p*fa
    b.x=b.x+dx/d*p*fb;b.y=b.y+dy/d*p*fb
end

function Globe.clamp(m,maxD)
    local dx,dy=m.x-m.ox,m.y-m.oy
    local d=math.sqrt(dx*dx+dy*dy)
    if d>maxD then m.x,m.y=m.ox+dx/d*maxD,m.oy+dy/d*maxD end
end

function Globe.spread(C)
    local vis={}
    for _,m in ipairs(C.markers) do
        m.x,m.y=m.ox,m.oy
        if m.a>0.05 then vis[#vis+1]=m end
    end
    for pass=1,8 do
        for i=1,#vis do
            for j=i+1,#vis do Globe.push(vis[i],vis[j],i*7+j) end
        end
        for _,m in ipairs(vis) do Globe.clamp(m,120) end
    end
end

function Globe.addLeader(C,m)
    m.lead={}
    for i=1,4 do
        local size=4
        if i==1 then size=8 end
        m.lead[i]=picture(C.markerLayer,'coop8_globe_ember',0,0,size,size,{1,0.6,0.3},0)
    end
end

function Globe.leader(C,m)
    if not m.lead then return end
    local dx,dy=m.x-m.ox,m.y-m.oy
    local d=math.sqrt(dx*dx+dy*dy)
    local show=d>10 and m.a>0.3
    for i,dot in ipairs(m.lead) do
        local f=(i-1)/4*math.max(0,(d-m.s)/math.max(d,1))
        local x,y=m.ox+dx*f,m.oy+dy*f
        local h=2
        if i==1 then h=4 end
        dot:setLeftRight(true,false,x-h,x+h);dot:setTopBottom(true,false,y-h,y+h)
        if show then dot:setAlpha(m.a*0.8) else dot:setAlpha(0) end
    end
end
