local api=CoD.Coop8Maps
local Globe=api and api.Globe
if not Globe then return end
local U=Globe.U
local label,picture=U.label,U.picture
local ORANGE,GREY,FONT_NAME,FONT_SMALL=U.ORANGE,U.GREY,U.FONT_NAME,U.FONT_SMALL

local STOCK={
    MapList={64,344,166,572,1},
    MapPreview={450.38,1216,131,453,1},
    SecTitleBG0={447.87,1216,463.39,500,1},
    MissionBriefTitle={469.38,802.34,469.84,493.84,1},
    MissionBriefText={469.38,1211,503.23,675.23,1},
    Banner={450.38,1216,395.5,453,0.7},
    Backing={450.38,1216,395.5,452.77,0.05},
    ZMMissionTile={463.38,757.34,405,444,1},
}

function Globe.listPanel(C)
    local root=LUI.UIElement.new()
    root:setLeftRight(true,true,0,0);root:setTopBottom(true,true,0,0);root:makeNotFocusable()
    root:setHandleMouse(false);root:setAlpha(0)
    C.menu:addElement(root)
    C.listRoot=root
    picture(root,nil,64,108,280,3,ORANGE,0.9)
    C.listTitle=label(root,FONT_NAME,30,64,114,600,{1,1,1})
    C.listTitle:setText('CUSTOM MAPS')
    C.listHint=label(root,FONT_SMALL,14,64,146,700,GREY)
    C.listHint:setText('CLICK A MAP TO VIEW IT  -  CLICK AGAIN OR ENTER TO SELECT     ESC  BACK')
end

local function stockParts(C,open)
    local menu=C.menu
    for name,r in pairs(STOCK) do
        local part=menu[name]
        if part and type(part)~='function' then
            if open then
                part:setLeftRight(true,false,r[1],r[2]);part:setTopBottom(true,false,r[3],r[4]);part:setAlpha(r[5])
            elseif name=='MapList' then
                part:setLeftRight(true,false,-1800,-1520)
            elseif name=='MapPreview' then
                part:setAlpha(0)
            else
                part:setAlpha(0);part:setLeftRight(true,false,-3000,-2990)
            end
        end
    end
end

function Globe.setListOpen(C,open)
    if not C.listRoot then return end
    open=open==true
    if C.listOpen==open then return end
    C.listOpen=open
    stockParts(C,open)
    C.root:beginAnimation('keyframe',200,false,false)
    if open then C.root:setAlpha(0) else C.root:setAlpha(1) end
    if C.root.setMouseDisabled then C.root:setMouseDisabled(open) end
    C.listRoot:beginAnimation('keyframe',200,false,false)
    if open then C.listRoot:setAlpha(1) else C.listRoot:setAlpha(0) end
    if C.viewOnly then C.listHint:setText('VIEW ONLY  -  HOST CHOOSES THE MAP     ESC  BACK') end
    if open then C.listTitle:setText('CUSTOM MAPS  ('..#(api.lastList or {})..')   A - Z') end
    Globe.focusList(C)
    if not open then

        local active=C.maps.activeWidget
        if active and type(active)~='function' then pcall(Globe.focusItem,C,active) end
    end
end

function Globe.refreshList(C) end

function Globe.closeList(C)
    local folder=C.lastOfficial
    if not folder then
        for _,group in ipairs(Globe.folders()) do
            if not folder and group.id~='custom' then folder=group.id end
        end
    end
    if folder then
        Globe.setFolder(C,folder)
    else
        Globe.setListOpen(C,false)
    end
end

function Globe.listClick(C,event)
    if C.downSerial and C.selectSerial==C.downSerial then return end

    if C.downSerial and C.armedSerial==C.downSerial then return end
    if not (ProjectRootCoordinate and event and event.x) then return end
    local item=C.maps.activeWidget
    if not item or type(item)=='function' or not item.getRect then return end
    local rx,ry=ProjectRootCoordinate(event.rootName,event.x,event.y)
    local l,t,r,b=item:getRect()
    if rx and ry and l and t and r and b and rx>=l and rx<=r and ry>=t and ry<=b then

        Globe.mouseConfirm(C,item,event.controller)
    end
end
