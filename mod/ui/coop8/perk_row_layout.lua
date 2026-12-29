CoD.Coop8PerkRowLayout = CoD.Coop8PerkRowLayout or {}
local L = CoD.Coop8PerkRowLayout
L.pitch = 37.8
L.slots = 16
L.gap = 12
L.centreClear = 56
L.minScale = 0.5

local function rect(e)
    if not e or not e.getRect then return nil end
    local ok, l, t, r, b = pcall(e.getRect, e)
    if ok and type(l) == "number" and type(r) == "number" and r > l then return l, r end
end

local function roundsWidget(menu, container)
    if menu and menu.Rounds then return menu.Rounds end
    local ok, parent = pcall(function() return container:getParent() end)
    if ok and parent and parent.Rounds then return parent.Rounds end
end

local function roundRight(rounds)
    local rnd = rounds and rounds.ZmRnd
    if not rnd then return nil end
    local right
    local function take(e)
        local _, r = rect(e)
        if r and (not right or r > right) then right = r end
    end
    local digits = rnd.RndDigits and rnd.RndDigits.DigitsInt
    if digits then
        take(digits.ZmRndDigitWidget0)
        take(digits.ZmRndDigitWidget)
        take(digits.ZmRndDigitWidget1)
    end
    for i = 1, 5 do
        take(rnd["Mrk" .. i .. "Act"])
        take(rnd["Mrk" .. i .. "Def"])
    end
    return right
end

local function log(text)
    pcall(Engine.Exec, 0, "coop8log_PERKROW:" .. text)
end

function L.update(state)
    local container, list = state.container, state.list
    local cl, cr = rect(container)
    local okLocal, ll, _, lr = pcall(container.getLocalRect, container)
    if not cl or not okLocal or type(ll) ~= "number" or type(lr) ~= "number" or lr <= ll then return end
    local k = (cr - cl) / (lr - ll)
    local right = roundRight(roundsWidget(state.menu, container))
    if not right then return end
    local left = (right - cl) / k + L.gap
    local count = math.max(1, #(list.perksList or {}))
    local scale = 1
    local ml, mr = rect(state.menu)
    if ml then
        local limit = ((ml + mr) / 2 - cl) / k - L.centreClear
        local need = count * L.pitch
        if left + need > limit then
            scale = math.max(L.minScale, (limit - left) / need)
        end
    end
    if state.left and math.abs(state.left - left) < 0.5 and math.abs(state.scale - scale) < 0.01 then return end
    state.left, state.scale = left, scale
    local w = L.pitch * L.slots

    local x = left - w / 2 * (1 - scale)
    list:setLeftRight(true, false, x, x + w)
    list:setScale(scale)
    log(string.format("layout_left=%.1f_scale=%.2f_n=%d_k=%.3f", left, scale, count, k))
end

function L.attach(menu, container, controller)
    local list = container and container.PerkList
    if not list or container.coop8RowLayout then return end
    local state = {menu = menu, container = container, list = list}
    container.coop8RowLayout = state
    local timer = LUI.UITimer.newElementTimer(250, false, function()
        pcall(L.update, state)
    end)
    container:addElement(timer)
end
