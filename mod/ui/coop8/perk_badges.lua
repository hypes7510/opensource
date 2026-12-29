CoD.Coop8PerkBadges = CoD.Coop8PerkBadges or {}
local api = CoD.Coop8PerkBadges
local defs = {
    {"jug",0,{"jugger","jugg"}}, {"revive",1,{"revive"}},
    {"speed",2,{"speedcola","fastreload","sleight"}},
    {"doubletap",3,{"doubletap"}}, {"stamin",4,{"stamin","marathon"}},
    {"deadshot",5,{"deadshot","_ads_"}}, {"mule",6,{"mule","three_guns","additional_primary"}},
    {"cherry",7,{"cherry"}}, {"widow",8,{"widow"}},
    {"phd",9,{"phd","flopper"}},

    {"bloodwolf",10,{"bloodwolf"}}, {"tortoise",11,{"tortoise"}},
    {"razor",12,{"trnz_er_perk","ethereal_razor"}}
}
api.descriptions = {
    jug={"Ironheart Elixir", "20% less damage from conventional attacks."},
    revive={"Phoenix Fizz", "Faster recovery after 4 seconds unharmed. Revives heal both players and grant 3 seconds of protection."},
    speed={"Quicksilver Cola", "Faster weapon switching. Reloads refund 15% of reserve ammo spent."},
    doubletap={"Dead Ringer Root Beer", "15% more bullet damage."},
    stamin={"Hellrunner Highball", "Faster sprint recovery and quicker firing after sprinting."},
    deadshot={"Deadeye Daiquiri", "25% more bullet damage on headshots."},
    mule={"Quartermaster's Reserve", "Every 20 zombie kills adds one magazine to each weapon's reserve."},
    cherry={"Stormfront Soda", "Reloads stun up to 8 extra zombies in the outer ring. 5 second cooldown."},
    widow={"Spider Queen's Vintage", "Regenerates one Widow's Wine grenade every 45 seconds, up to 4."},
    phd={"Devil's Draught", "25% more grenade and explosive damage."},
    bloodwolf={"Blood Moon Bourbon", "Luna has 50% more health, bites faster and comes back 20 seconds sooner."},
    tortoise={"Ironshell Ale", "Your shield takes 75% less damage, and its breaking blast reaches 50% farther."},
    razor={"Phantom Barber's Tonic", "Melee hits deal 50% more damage and cut through up to 10 zombies. Melee kills heal you."}
}

api.tranzitPhd = {"PhD Slider", "Slides blow up zombies every 1.5 seconds. Each PhD kill makes the blast 10% stronger, up to 3x, until you go down. 25% more explosive damage."}
function api.describe(key)
    if key=="phd" then
        local ok,map=pcall(Engine.GetCurrentMap)
        if ok and map=="zm_transit_1to1" then return api.tranzitPhd end
    end
    return api.descriptions[key]
end

local promptFont="fonts/RefrigeratorDeluxe-Regular.ttf"
local function noticeLine(menu,controller,text,top)
    if CoD.ZmNotif1_CursorHint then
        local ok,widget=pcall(CoD.ZmNotif1_CursorHint.new,menu,controller)
        if ok and widget and widget.CursorHintText then
            widget:setLeftRight(false,false,-256,256)
            widget:setTopBottom(false,false,top,top+20)
            widget.CursorHintText:setText(text)
            menu:addElement(widget)
            return widget
        end
    end
    local holder=LUI.UIElement.new()
    holder:setLeftRight(false,false,-256,256)
    holder:setTopBottom(false,false,top,top+20)
    local panel=LUI.UIImage.new()
    panel:setTopBottom(true,true,-2,2)
    panel:setRGB(0,0,0)
    panel:setAlpha(0.4)
    panel:makeNotFocusable()
    holder:addElement(panel)
    local label=LUI.UIText.new()
    label:setLeftRight(false,false,-256,256)
    label:setTopBottom(true,false,0,20)
    label:setTTF(promptFont)
    label:setLetterSpacing(0.5)
    label:setRGB(1,1,1)
    label:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER)
    label:setText(text)
    label:makeNotFocusable()
    holder:addElement(label)
    local half=math.max(0,label:getTextWidth())/2+5
    panel:setLeftRight(false,false,-half,half)
    menu:addElement(holder)
    return holder
end

function api.watchDescriptions(menu,controller,maskModel)
    if not menu or not menu.addElement or not menu.subscribeToModel then return end
    menu.coop8PerkNotices=menu.coop8PerkNotices or {}
    if menu.coop8PerkNotices[controller] then return end
    local font=promptFont

    local measure=LUI.UIText.new()
    local fontHeight,lineHeight,maxWidth=20,24,440
    measure:setLeftRight(false,false,-maxWidth/2,maxWidth/2)
    measure:setTopBottom(false,false,0,fontHeight)
    measure:setTTF(font)
    measure:setLetterSpacing(0.5)
    measure:setAlpha(0)
    measure:makeNotFocusable()
    menu:addElement(measure)
    local state={lines={},measure=measure,previous=Engine.GetModelValue(maskModel) or 0}
    menu.coop8PerkNotices[controller]=state
    local function width(text)
        measure:setText(text)
        return math.max(0,measure:getTextWidth())
    end
    menu:subscribeToModel(maskModel,function(model)
        local mask=Engine.GetModelValue(model) or 0
        local added={}
        for _,def in ipairs(defs) do
            if api.active(mask,def[2]) and not api.active(state.previous,def[2]) then
                local description=api.describe(def[1])
                added[#added+1]=description[1].." II"
                local line=""
                for word in string.gmatch(description[2],"%S+") do
                    local candidate=line=="" and word or line.." "..word
                    if line~="" and width(candidate)>maxWidth then
                        added[#added+1]=line
                        line=word
                    else line=candidate end
                end
                if line~="" then added[#added+1]=line end
            end
        end
        state.previous=mask
        if #added==0 then return end
        if state.timer then state.timer:close() end
        for _,line in ipairs(state.lines) do line:close() end
        state.lines={}
        for index,text in ipairs(added) do

            state.lines[#state.lines+1]=noticeLine(menu,controller,text,100+(index-1)*lineHeight)
        end
        state.timer=LUI.UITimer.newElementTimer(10000,true,function()
            for _,line in ipairs(state.lines) do line:setAlpha(0) end
            state.timer=nil
        end)
        menu:addElement(state.timer)
    end)
end
function api.identify(image)
    if type(image) ~= "string" then return nil end
    image = string.lower(image)
    for _,def in ipairs(defs) do
        for _,pattern in ipairs(def[3]) do
            if string.find(image,pattern,1,true) then return def end
        end
    end
end
function api.active(mask,bit)
    return type(mask)=="number" and math.floor(mask / (2^bit)) % 2 == 1
end

local function attachPapRank(menu,controller)
    if not menu or not menu.addElement or not menu.subscribeToModel then return end
    menu.coop8PapRank=menu.coop8PapRank or {}
    if menu.coop8PapRank[controller] then return end
    local icon=LUI.UIImage.new()
    icon:setLeftRight(false,true,-102,-66)
    icon:setTopBottom(false,true,-226,-190)
    icon:setAlpha(0)
    icon:makeNotFocusable()
    menu:addElement(icon)
    menu.coop8PapRank[controller]=icon
    local model=Engine.CreateModel(Engine.GetModelForController(controller),"hudItems.coop8PapRank")
    menu:subscribeToModel(model,function(m)
        local rank=Engine.GetModelValue(m) or 0
        if rank<1 or rank>3 then icon:setAlpha(0) return end
        icon:setImage(RegisterImage("coop8_pap_rank_"..rank))
        icon:setAlpha(1)
    end)
end
local function decorate(widget,controller,menu)
    if CoD.Coop8BoxUI then CoD.Coop8BoxUI.attach(menu,controller) end
    pcall(attachPapRank,menu,controller)
    if widget.coop8PerkBadge then return end
    local badge=LUI.UIImage.new()
    badge:setLeftRight(true,true,-2,2)
    badge:setTopBottom(true,true,-2,2)
    badge:setAlpha(0)
    badge:makeNotFocusable()
    widget:addElement(badge)
    widget.coop8PerkBadge=badge

    local phdTier=LUI.UIText.new()
    phdTier:setLeftRight(false,true,-14,-2)
    phdTier:setTopBottom(false,true,-12,-2)
    phdTier:setTTF("fonts/escom.ttf")
    phdTier:setRGB(1,1,1)
    phdTier:setText("II")
    phdTier:setAlpha(0)
    phdTier:makeNotFocusable()
    widget:addElement(phdTier)
    local maskModel=Engine.CreateModel(Engine.GetModelForController(controller),"hudItems.coop8PerkMask")
    api.watchDescriptions(menu,controller,maskModel)

    local hpModel=Engine.CreateModel(Engine.GetModelForController(controller),"hudItems.trnz_luna_hp")
    local hpBack=LUI.UIImage.new()
    hpBack:setLeftRight(true,true,3,-3)
    hpBack:setTopBottom(true,false,-8,-3)
    hpBack:setRGB(0,0,0)
    hpBack:setAlpha(0)
    hpBack:makeNotFocusable()
    widget:addElement(hpBack)
    local hpFill=LUI.UIImage.new()
    hpFill:setTopBottom(true,false,-7,-4)
    hpFill:setAlpha(0)
    hpFill:makeNotFocusable()
    widget:addElement(hpFill)
    local function refresh()
        local model=widget:getModel(controller,"image")
        local def=api.identify(model and Engine.GetModelValue(model))
        local statusModel=widget:getModel(controller,"status")
        local status=statusModel and Engine.GetModelValue(statusModel)
        local show=def and api.active(Engine.GetModelValue(maskModel),def[2]) and status~=0
        if show and def[1]~="phd" then badge:setImage(RegisterImage("coop8_perk_ii_"..def[1])) end
        badge:setAlpha(show and def[1]~="phd" and 1 or 0)
        phdTier:setAlpha(show and def[1]=="phd" and 1 or 0)
        local hp=Engine.GetModelValue(hpModel) or 0
        if def and def[1]=="bloodwolf" and status~=0 and hp>0 then
            local frac=math.min(1,hp/15)
            local okw,w=pcall(function() return widget:getWidth() end)
            if not okw or type(w)~="number" or w<=6 then w=34 end
            hpFill:setLeftRight(true,false,4,4+(w-8)*frac)
            hpFill:setRGB(math.min(1,2*(1-frac)),math.min(1,2*frac),0.1)
            hpBack:setAlpha(0.6)
            hpFill:setAlpha(1)
        else
            hpBack:setAlpha(0)
            hpFill:setAlpha(0)
        end
    end
    widget:linkToElementModel(widget,"image",true,refresh)
    widget:linkToElementModel(widget,"status",true,refresh)
    widget:subscribeToModel(maskModel,refresh)
    widget:subscribeToModel(hpModel,refresh)
    refresh()
end

api.customPerks = api.customPerks or {

    {key="trnz_bloodwolf", image="i_specialty_bloodwolf_zombies"},
    {key="trnz_phd", image="specialty_phdflopper_zombies"},
    {key="trnz_tortoise", image="victorious_tortoise_perk_icon"},

    {key="trnz_razor", image="trnz_er_perk_icon"}
}
local function hookCustomPerks(container,controller)
    local list = container and container.PerkList

    if not list or container.coop8CustomPerksSubscribed then return end
    container.coop8CustomPerksSubscribed = true

    pcall(function()
        list:setHorizontalCount(16)
        list:setLeftRight(true, false, 0, 378 * 16 / 10)
    end)
    local perksModel = Engine.CreateModel(Engine.GetModelForController(controller),"hudItems.perks")
    for _,custom in ipairs(api.customPerks) do
        local model = Engine.CreateModel(perksModel, custom.key)
        container:subscribeToModel(model,function(m)
            local value = Engine.GetModelValue(m) or 0
            pcall(Engine.Exec, 0, "coop8log_PERKROW:seen_" .. custom.key .. "=" .. tostring(value))
            list.perksList = list.perksList or {}
            local index
            for i,item in ipairs(list.perksList) do
                if item.properties and item.properties.key == custom.key then index = i end
            end
            if value > 0 and not index then
                table.insert(list.perksList,{models={image=custom.image,status=value,newPerk=false},properties={key=custom.key}})
            elseif value <= 0 and index then
                table.remove(list.perksList,index)
            else
                return
            end
            for i=1,#list.perksList do list.perksList[i].models.newPerk = (i == #list.perksList) end
            list:updateDataSource()
            pcall(Engine.Exec, 0, "coop8log_PERKROW:" .. custom.key .. "=" .. tostring(value) .. "_entries=" .. #list.perksList)
        end,false)
        local current = Engine.GetModelValue(model)
        if current and current > 0 then
            list.perksList = list.perksList or {}
            table.insert(list.perksList,{models={image=custom.image,status=current,newPerk=false},properties={key=custom.key}})
            list:updateDataSource()
        end
    end
end
local function log(line)
    pcall(Engine.Exec, 0, "coop8log_PERKROW:" .. string.sub(tostring(line), 1, 180))
end

local function installHooks()
    for _,name in ipairs({"PerkListItem","PerkListItemFactory"}) do
        local class=CoD[name]
        if class and class.new and not class.coop8BadgeHooked then
            local stock=class.new
            class.new=function(menu,controller,...)
                local widget=stock(menu,controller,...)
                pcall(decorate,widget,controller,menu)
                return widget
            end
            class.coop8BadgeHooked=true
        end
    end
    for _,name in ipairs({"ZMPerksContainerFactory","ZMPerksContainer"}) do
        local class=CoD[name]
        if class and class.new and not class.coop8CustomPerksHooked then
            local stock=class.new
            class.new=function(menu,controller,...)
                local container=stock(menu,controller,...)
                pcall(attachPapRank,menu,controller)
                local ok,err=pcall(hookCustomPerks,container,controller)
                if CoD.Coop8PerkRowLayout then pcall(CoD.Coop8PerkRowLayout.attach,menu,container,controller) end
                log(name .. "_new_hooked=" .. tostring(ok) .. "_list=" .. tostring(container and container.PerkList ~= nil) .. (ok and "" or "_err=" .. tostring(err)))
                return container
            end
            class.coop8CustomPerksHooked=true
            log("hook_installed_" .. name)
        end
    end
end
pcall(require,"ui.coop8.perk_row_layout")
for _,name in ipairs({"PerkListItem","PerkListItemFactory","ZMPerksContainerFactory","ZMPerksContainer"}) do
    pcall(require,"ui.uieditor.widgets.HUD.ZM_Perks."..name)
end
pcall(installHooks)
if not api.requireWrapped and type(require) == "function" then
    api.requireWrapped = true
    local stockRequire = require
    require = function(name,...)
        local result = stockRequire(name,...)
        if type(name) == "string" and string.find(string.lower(name),"zm_perks",1,true) then pcall(installHooks) end
        return result
    end
end
