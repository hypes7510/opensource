local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe or Globe.installReady then return end
Globe.installReady=true
local U=Globe.U
local itemId,ORANGE=U.itemId,U.ORANGE
local RED={0.9,0.35,0.3}

local function log(t) if CoD.Coop8 and CoD.Coop8.log then CoD.Coop8.log(t) end end
local okData,data=pcall(require,'ui.coop8.map_globe_data')
api.installSrc=api.installSrc or (okData and type(data)=='table' and data.src) or {}
api.jobs=api.jobs or {}
local SRC=api.installSrc

local function eng(name,...)
    local f=Engine and Engine[name]
    if type(f)~='function' then return nil,'missing' end
    local ok,v=pcall(f,...)
    if ok then return v end
    return nil,tostring(v)
end
Globe.eng=eng

function Globe.ownsOfficial(id)
    if id==nil or not (CoD.mapsTable and CoD.mapsTable[id]~=nil) then return nil end
    local v=eng('IsMapValid',id)
    if v==true or v==1 then return true end
    if v==false or v==0 then return false end
end

local UGC={}
local function dv(name)
    local f=Engine and Engine.DvarString
    if type(f)~='function' then return nil end
    local ok,v=pcall(f,nil,name)
    if ok then return v end
end
local function run(cmd)
    local f=Engine and (Engine.ExecNow or Engine.Exec)
    if type(f)~='function' then return false end
    local c=Engine.GetPrimaryController and Engine.GetPrimaryController() or 0
    if type(c)~='number' then c=0 end
    return pcall(f,c,cmd)
end

function Globe.dbBusy(C)
    local busy=false
    local f=Engine and Engine.IsWaitingForDatabase
    if type(f)=='function' then local ok,v=pcall(f);if ok and v==true then busy=true end end
    f=Engine and Engine.IsCommonFastFileLoaded
    if not busy and type(f)=='function' then local ok,v=pcall(f);if ok and v==false then busy=true end end
    local now=C and C.clock or 0
    if busy then
        if C then C.dbBusyAt=now end
        return true
    end
    return C~=nil and C.dbBusyAt~=nil and now-C.dbBusyAt<20000
end

function Globe.ugcPrefix(C)
    if UGC.prefix then return UGC.prefix end
    if Globe.dbBusy(C) then return nil,'busy' end
    local mod=string.gsub(string.gsub(string.lower(tostring(dv('fs_game') or '')),'\\','/'),'^mods/','')
    for _,p in ipairs({'','mods/'..mod..'/'}) do
        run('exec "'..p..'viii_ugc_state.cfg"')
        if dv('viii_ugc_helper')=='1' then
            UGC.prefix=p
            log('MAP_INSTALL_HELPER:yes:'..p)
            return p
        end
    end
    if not UGC.said then UGC.said=true;log('MAP_INSTALL_HELPER:no') end
end
function Globe.ugcSend(op,id,C)
    local p,why=Globe.ugcPrefix(C)
    if not p then return false,why end
    if Globe.dbBusy(C) then return false,'busy' end
    local function tok(t) run('exec "'..p..'viii_ugc_'..t..'.cfg"') end
    tok(op)
    for i=1,#id do tok('d'..string.sub(id,i,i));tok('s') end
    tok('e')
    return true
end

function Globe.ugcDvar(C,name)
    local p=Globe.ugcPrefix(C)
    if not p or Globe.dbBusy(C) then return nil end
    local now=C and C.clock or 0
    if not UGC.readAt or now<UGC.readAt or now-UGC.readAt>=800 then
        UGC.readAt=now
        run('exec "'..p..'viii_ugc_state.cfg"')
    end
    return dv(name)
end

function Globe.ugcState(id,C)
    local items=Globe.ugcDvar(C,'viii_ugc_items')
    if items==nil then return nil end
    local sid,f,kb,kt,_,note=string.match(tostring(dv('viii_ugc_state') or ''),'^v1_(%d+)_(%d+)_(%d+)_(%d+)_(%d+)_(%a+)$')
    if sid~=tostring(id) then note,f=nil,nil end
    for iid,iflags,ikb,ikt in string.gmatch(tostring(items),'_(%d+)_(%d+)_(%d+)_(%d+)') do
        if iid==tostring(id) then f,kb,kt=iflags,ikb,ikt end
    end
    if f==nil then return nil end
    f=tonumber(f) or 0
    local function bit(b) return math.floor(f/b)%2==1 end
    return {flags=f,kb=tonumber(kb) or 0,kbTotal=tonumber(kt) or 0,note=note or 'run',
        installed=bit(4),busy=bit(8) or bit(16) or bit(32)}
end

local function isMissing(m) return m~=nil and m.missing==true and not m.entry end
Globe.isMissing=isMissing
local function mapName(m) return Engine.ToUpper(tostring(m.story and m.story.name or m.canon)) end
local function sizeText(src)
    if src.gb then return string.format('%.1f GB',src.gb) end
    return 'SIZE UNKNOWN'
end
local function srcId(src) return src and (src.ws or src.dlc or src.pkg) end

function Globe.toast(title,text)
    local O=CoD.OverlayUtility
    if O and O.ShowToast then pcall(O.ShowToast,'DefaultState',Engine.ToUpper(tostring(title)),text) end
end

function Globe.ghostFolder(m)
    local ok,cat=pcall(api.category,srcId(SRC[m.canon]))
    return ok and cat or 'custom'
end

function Globe.ghostsIn(C,folder)
    local out={}
    for _,m in ipairs(C.markers) do
        if isMissing(m) and Globe.ghostFolder(m)==folder then out[#out+1]=m end
    end
    table.sort(out,function(a,b) return (a.story.n or 99)<(b.story.n or 99) end)
    return out
end

local stockAll=Globe.allMarkers
function Globe.allMarkers(C)
    stockAll(C)
    local have,n={},0
    for _,m in ipairs(C.markers) do have[m.canon]=true end
    for canon,story in pairs(api.story) do

        if not have[canon] and not story.marker and SRC[canon] and not (SRC[canon].dlc and Globe.ownsOfficial(SRC[canon].dlc)==true) then
            local m=Globe.addMarker(C,canon,story,nil)
            m.missing=true
            Globe.missTag(m)
            n=n+1
        end
    end
    log('MAP_INSTALL_MARKERS:'..#C.markers..':missing='..n)
end

function Globe.missTag(m)
    local tag=LUI.UIText.new()
    tag:setLeftRight(false,false,-90,90);tag:setTopBottom(false,true,2,18)
    tag:setTTF(U.FONT_SMALL)
    if Enum and Enum.LUIAlignment then tag:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER) end
    tag:setText('NOT INSTALLED');tag:setRGB(RED[1],RED[2],RED[3]);tag:setAlpha(0)
    tag:makeNotFocusable();tag:setHandleMouse(false)
    m.holder:addElement(tag)
    m.missTag=tag
end

local stockApply=Globe.applyMarker
function Globe.applyMarker(C,m,focus)
    stockApply(C,m,focus)
    if m.custom or C.lobby then return end
    local miss=isMissing(m)
    if miss~=m.greyed then
        m.greyed=miss
        if miss then m.icon:setRGB(0.45,0.45,0.48) else m.icon:setRGB(1,1,1) end
    end
    if miss then m.icon:setAlpha(m.a*((m==focus) and 0.75 or 0.3)) end
    if m.missTag then m.missTag:setAlpha((miss and m==focus) and m.a or 0) end
end

function Globe.focusGhost(C,m)
    local s=C.state
    C.armedId=nil
    s.focus,s.ghost=m,true
    Globe.aim(C,m.story,m.canon)
    Globe.captionText(C,m.story,nil)
    Globe.status(C,nil,true)
    if C.folderT then
        C.folderT:setText(Globe.folderLabel(Globe.ghostFolder(m))..'    NOT INSTALLED    LB / RB  FOLDER')
    end
    Globe.place(C)
end

function Globe.jobText(job)
    if job.fail=='nohelper' then return 'UPDATE VIIIPLAY TO INSTALL MAPS HERE' end
    if job.fail then return 'STEAM COULD NOT START THE DOWNLOAD' end
    if job.pending then return 'WAITING FOR THE GAME TO FINISH LOADING' end
    if job.done then return 'INSTALLED  -  ADDING IT TO THE LIST' end
    local p=job.prog
    if p and p>0 and p<=1 then return string.format('INSTALLING  %d%%',math.floor(p*100+0.5)) end
    if p and p>1 and p<=100 then return string.format('INSTALLING  %d%%',math.floor(p+0.5)) end
    return 'INSTALLING  -  STEAM IS DOWNLOADING'
end

function Globe.ghostStatus(C,m)
    local src=SRC[m.canon] or {}
    local job=src.ws and api.jobs[src.ws]
    local text,rgb,btn,on='NOT INSTALLED',RED,'INSTALL MAP',true
    if job and job.fail then
        text=Globe.jobText(job)
    elseif job then
        text,rgb,btn,on=Globe.jobText(job),ORANGE,'INSTALLING...',false
    elseif src.ws then text='NOT INSTALLED  -  WORKSHOP, '..sizeText(src)
    elseif src.dlc then text,btn='NOT OWNED  -  TREYARCH MAP PACK','GET MAP PACK'
    elseif src.pkg then text,btn='NOT INSTALLED  -  COMES WITH VIIIPLAY','HOW TO GET IT'
    end
    C.statusT:setText(text);C.statusT:setRGB(rgb[1],rgb[2],rgb[3])
    if C.selT then C.selT:setText(btn) end
    Globe.selectButton(C,on)
end

local stockStatus=Globe.status
function Globe.status(C,item,ghost)
    stockStatus(C,item,ghost)
    if C.selT then C.selT:setText('SELECT MAP') end
    if ghost and not C.lobby and isMissing(C.state.focus) then Globe.ghostStatus(C,C.state.focus) end
end

local stockSelect=Globe.select
function Globe.select(C,item,ctrl)
    local s=C.state
    if s and s.ghost and isMissing(s.focus) and not C.listOpen then
        if C.inMouse then
            if C.selectSerial==C.downSerial then return end
            C.selectSerial=C.downSerial
        end
        return Globe.offerInstall(C,s.focus,ctrl)
    end
    return stockSelect(C,item,ctrl)
end

local stockClick=Globe.clickMarker
function Globe.clickMarker(C,m,ctrl)
    C.ghostHold=nil
    if C.lobby or not m.visible or not isMissing(m) then return stockClick(C,m,ctrl) end
    local s=C.state
    if s.ghost and s.focus==m and C.ghostSerial and C.ghostSerial~=C.downSerial then
        C.ghostSerial=nil
        Globe.select(C,nil,ctrl)
        return true
    end
    C.ghostSerial=C.downSerial
    Globe.focusGhost(C,m)
    return true
end

local stockHit=Globe.hitTest
function Globe.hitTest(C,event)
    local s=C.state
    if event and (not event.button or event.button=='left') and s and s.ghost and isMissing(s.focus)
        and not C.listOpen and C.handledSerial~=C.downSerial then
        local x,y=Globe.framePoint(C,event)
        local b=C.selBtn
        if x and b and x>=b.x and x<=b.x+b.w and y>=b.y and y<=b.y+b.h then
            Globe.select(C,nil,event.controller)
            return
        end
    end
    return stockHit(C,event)
end

local stockStep=Globe.stepMap
function Globe.stepMap(C,delta)
    local folder=C.maps.coop8MapCategory
    if folder=='custom' or C.listOpen then return stockStep(C,delta) end
    local ghosts=Globe.ghostsIn(C,folder)
    if #ghosts==0 then return stockStep(C,delta) end
    local ok,list=pcall(api.filter,api.pinEntries or {},folder,CoD.mapsTable)
    local seq={}
    for _,e in ipairs((ok and list) or {}) do
        local st=api.storyOf(itemId(e))
        seq[#seq+1]={n=(st and st.n or 99)*10,id=itemId(e)}
    end
    for _,m in ipairs(ghosts) do seq[#seq+1]={n=(m.story.n or 99)*10+1,m=m} end
    if #seq<=1 then return stockStep(C,delta) end
    table.sort(seq,function(a,b) return a.n<b.n end)
    local s,cur=C.state,0
    for i,x in ipairs(seq) do
        if (s.ghost and x.m==s.focus) or (not s.ghost and x.id and tostring(x.id)==tostring(s.itemId)) then cur=i end
    end
    if cur==0 then cur=(delta>0) and 0 or 1 end
    local t=seq[((cur-1+delta)%#seq)+1]
    if t.m then Globe.focusGhost(C,t.m)
    elseif s.ghost and s.item and tostring(s.itemId)==tostring(t.id) then Globe.focusItem(C,s.item)
    else Globe.selectId(C,t.id,C.controller) end
    log('MAP_INSTALL_STEP:'..tostring(t.id or (t.m and t.m.canon)))
end

local stockSetFolder=Globe.setFolder
function Globe.setFolder(C,id)
    stockSetFolder(C,id)
    if id=='custom' or C.listOpen then return end
    local ok,list=pcall(api.filter,api.pinEntries or {},id,CoD.mapsTable)
    if ok and list and #list>0 then return end
    local g=Globe.ghostsIn(C,id)[1]
    if g then Globe.focusGhost(C,g) end
end

local stockCount=api.countAvailable
function api.countAvailable(entries,maps)
    stockCount(entries,maps)
    local avail=api.available or {}
    for _,src in pairs(SRC) do
        local ok,cat=pcall(api.category,srcId(src))
        if ok and cat and cat~='custom' then avail[cat]=true end
    end
    api.available=avail
end

return nil
