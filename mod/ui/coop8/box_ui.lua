CoD.Coop8BoxUI=CoD.Coop8BoxUI or {}
local api=CoD.Coop8BoxUI
function api.decode(value)
    value=tonumber(value) or 0
    return math.floor(value/2048),value%16,math.floor(value/16)%128
end
function api.progress(taps)
    return math.max(0,math.min(9,tonumber(taps) or 0))/9
end
function api.binding(controller)
    if not (IsGamepad and IsGamepad(controller)) and Engine.KeyBinding then
        local ok,key=pcall(Engine.KeyBinding,controller,"+activate")
        if ok and type(key)=="string" and key~="" then return key end
    end
    if Engine.GetBindingButtonString then
        local ok,key=pcall(Engine.GetBindingButtonString,controller,"+activate",true)
        if ok and key then
            local mapping=CoD.ButtonMappings and CoD.ButtonMappings[key]
            local root=DataSources.Controller and DataSources.Controller.Model
            local model=mapping and root and Engine.GetModel(root,mapping)
            if model then return Engine.GetModelValue(model) end
            return tostring(key)
        end
    end
    return "[{+activate}]"
end
function api.attach(menu,controller)
    if not menu or not menu.addElement or menu.coop8BoxRing then return end
    local root=LUI.UIElement.new()
    root:setLeftRight(false,false,86,154);root:setTopBottom(false,false,36,104)
    root:setAlpha(0);root:makeNotFocusable();menu:addElement(root);menu.coop8BoxRing=root
    local roll=LUI.UIText.new()
    roll:setLeftRight(false,false,-180,180);roll:setTopBottom(false,false,-84,-60)
    roll:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER);roll:setAlpha(0);menu:addElement(roll)
    local rollModel=Engine.CreateModel(Engine.GetModelForController(controller),"hudItems.coop8BoxTierRoll")
    local function refreshRoll()
        local value=Engine.GetModelValue(rollModel) or 0
        local phase,tier=math.floor(value/8),value%8
        roll:setAlpha(phase==0 and 0 or 1)
        roll:setText("TIER "..tier)
        if tier==2 then roll:setRGB(0.35,0.7,1)
        elseif tier==3 then roll:setRGB(0.3,1,0.5)
        else roll:setRGB(0.8,0.45,1) end
    end
    roll:subscribeToModel(rollModel,refreshRoll);refreshRoll()

    local function radial(inset,r,g,b,initial)
        local track=LUI.UIImage.new()
        track:setLeftRight(true,false,inset,68-inset);track:setTopBottom(true,false,inset,68-inset)
        track:setImage(RegisterImage("uie_t7_hud_interact_meter_thick"))
        track:setRGB(r,g,b);track:setAlpha(0.12);root:addElement(track)
        local image=LUI.UIImage.new()
        image:setLeftRight(true,false,inset,68-inset);image:setTopBottom(true,false,inset,68-inset)
        image:setImage(RegisterImage("uie_t7_hud_interact_meter_thick"))
        image:setMaterial(LUI.UIImage.GetCachedMaterial("uie_clock_normal"))
        image:setShaderVector(1,0.5,0,0,0);image:setShaderVector(2,0.5,0,0,0)
        image:setShaderVector(3,0,0,0,0);image:setShaderVector(0,initial,0,0,0)
        image.coop8Fill=initial;image:setRGB(r,g,b);root:addElement(image)
        return image
    end
    local playerRing=radial(4,0.2,0.8,1,0)
    local opponentRing=radial(12,1,0.3,0.12,1)
    local function setFill(image,value,animate)
        if image.coop8Fill==value then return end
        image.coop8Fill=value
        if animate then

            image:beginAnimation("coop8Fill",240,true,true,CoD.TweenType.Linear)
        else image:completeAnimation() end
        image:setShaderVector(0,value,0,0,0)
    end
    local function stopMotion()
        playerRing:completeAnimation();opponentRing:completeAnimation()
    end
    local key=LUI.UIText.new()
    key:setLeftRight(true,true,4,-4);key:setTopBottom(true,false,25,43)
    key:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER);root:addElement(key)
    local detail=LUI.UIText.new()
    detail:setLeftRight(true,true,-35,35);detail:setTopBottom(true,false,70,84)
    detail:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER);root:addElement(detail)
    local clock=LUI.UIText.new()
    clock:setLeftRight(true,true,-35,35);clock:setTopBottom(true,false,85,97)
    clock:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER);clock:setRGB(0.8,0.84,0.88);root:addElement(clock)
    key:setTTF("fonts/escom.ttf");detail:setTTF("fonts/escom.ttf");clock:setTTF("fonts/escom.ttf")
    root.key=key;root.detail=detail;root.clock=clock
    root.playerRing=playerRing;root.opponentRing=opponentRing
    local model=Engine.CreateModel(Engine.GetModelForController(controller),"hudItems.coop8BoxQte")
    local closed=false

    local drain=nil
    local function drained(state,taps,ticks)
        if state~=1 then drain=nil return taps end
        local t=(120-ticks)*100
        if not drain then drain={taps=taps,pulls=0,from=0,to=2000} end
        if taps<drain.taps then
            drain.pulls=drain.pulls+1
            drain.from=t;drain.to=t+math.max(700,1200-drain.pulls*50)
        end
        drain.taps=taps
        if taps>=9 then return taps end
        local span=math.max(1,drain.to-drain.from)
        local f=math.max(0,math.min(1,(t-drain.from)/span))
        return math.max(0,taps-f)
    end
    local function refresh()
        if closed then return end
        local state,taps,ticks=api.decode(Engine.GetModelValue(model))

        local visible=state>=1 and state<=3
        root:setAlpha(visible and 1 or 0)
        key:setText(api.binding(controller))
        local shown=drained(state,taps,ticks)
        if visible then
            local progress=api.progress(shown)
            setFill(playerRing,state==2 and 1 or progress,true)
            setFill(opponentRing,state==2 and 0 or (state==3 and 1 or 1-progress),true)
        else
            stopMotion();setFill(playerRing,0,false);setFill(opponentRing,1,false)
        end
        if state==2 then detail:setText("COMPLETE")
        elseif state==3 then detail:setText("LOST")
        elseif state==1 then detail:setText("TAP  "..math.min(taps,9).." / 9")
        else detail:setText("") end

        clock:setText(state==1 and string.format("%.1fs",ticks/10) or "")
    end
    root:subscribeToModel(model,refresh);refresh()
    local stockClose=menu.close
    menu.close=function(element,...)
        if not closed then
            closed=true;stopMotion();root:close();roll:close()
        end
        if stockClose then return stockClose(element,...) end
    end
end

function api.install()
    if not (LUI and Engine and Engine.GetPrimaryController) then return end
    local root=LUI.primaryRoot or (LUI.roots and LUI.roots.UIRootFull)
    if root then api.attach(root,Engine.GetPrimaryController()) end
end
if CoD.Menu and CoD.Menu.NewForUIEditor and not api.rootHooked then
    local stock=CoD.Menu.NewForUIEditor
    CoD.Menu.NewForUIEditor=function(...)
        local result=stock(...)
        api.install()
        return result
    end
    api.rootHooked=true
end
api.install()
