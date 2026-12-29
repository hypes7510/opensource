CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
local S = {}
CoD.Coop8.LoadingScene = S

local function diag(message)
    if CoD.Coop8.LoadingBar and CoD.Coop8.LoadingBar.diag then CoD.Coop8.LoadingBar.diag(message) end
end

local W, H = 1360, 765
local K = W / 1920
local PAN = { { x = -80, y = -45 }, { x = 0, y = 0 } }
local FLIGHT_SCALE = 1.8

local DEBRIS = {

    { image = "coop8_ls_debris1", x = 1288, y = 228, w = 68, h = 68 },
    { image = "coop8_ls_debris2", x = 1384, y = 346, w = 68, h = 64 },
    { image = "coop8_ls_debris3", x = 856, y = 380, w = 92, h = 96 },
}

local FLIGHTS = {
    { 1, 1288, 228, -520, 260, 1.0, 16000 },
    { 2, 1384, 346, -380, 300, 1.0, 13000 },
    { 3, 856, 380, -300, 120, 1.0, 21000 },
    { 1, 1440, 120, -700, 330, 0.7, 19000 },
    { 2, 1500, 400, -620, 180, 1.3, 15000 },
    { 3, 1180, 160, -460, 280, 0.5, 23000 },
}
local GLOWS = {
    { image = "coop8_ls_glow115", x = 1380, y = 560, w = 400, h = 320, low = 0.10, high = 0.55, ms = 2200 },
    { image = "coop8_ls_glowearth", x = 1460, y = 20, w = 460, h = 440, low = 0.05, high = 0.40, ms = 3100 },
}

local function place(element, x, y, w, h)
    element:setLeftRight(true, false, x * K, (x + w) * K)
    element:setTopBottom(true, false, y * K, (y + h) * K)
end

local function animate(element, name, ms, apply, linear)
    local ease = not linear
    local ok = pcall(function() element:beginAnimation(name, ms, ease, ease) end)
    if not ok then pcall(function() element:beginAnimation(name, ms) end) end
    apply()
end

local function newImage(texture, additive)
    local image = LUI.UIImage.new()
    image:setImage(texture)
    if additive and LUI.UIImage.GetCachedMaterial then
        local material = LUI.UIImage.GetCachedMaterial("ui_add")
        if material then image:setMaterial(material) end
    end
    if CoD.Coop8.LoadingBar and CoD.Coop8.LoadingBar.passive then CoD.Coop8.LoadingBar.passive(image) end
    return image
end

function S.add(menu, art, map)
    if not (art and art.coop8Image) or art.coop8Scene then return false end
    local B = CoD.Coop8.LoadingBar
    if B and B.dvarNumber("coop8_loading_anim", 1) == 0 then return false end
    local plateTexture = RegisterImage("coop8_ls_plate_v2")
    if not plateTexture then diag("scene unavailable map=" .. tostring(map)) return false end

    local T = 300000
    local ok, err = pcall(function()
        local scene = LUI.UIElement.new()
        scene.id = "coop8LoadingScene"
        scene:setLeftRight(true, false, PAN[1].x, PAN[1].x + W)
        scene:setTopBottom(true, false, PAN[1].y, PAN[1].y + H)
        local plate = newImage(plateTexture, false)
        plate:setLeftRight(true, true, 0, 0)
        plate:setTopBottom(true, true, 0, 0)
        scene:addElement(plate)
        local moving = {}
        for _, g in ipairs(GLOWS) do
            local texture = RegisterImage(g.image)
            if texture then
                local glow = newImage(texture, true)
                place(glow, g.x, g.y, g.w, g.h)
                glow:setAlpha(g.low)
                scene:addElement(glow)
                moving[#moving + 1] = function()
                    animate(glow, "coop8_glow", T, function() glow:setAlpha(g.high) end)
                end
            end
        end

        for _, f in ipairs(FLIGHTS) do
            local d = DEBRIS[f[1]]
            local texture = RegisterImage(d.image)
            if texture then
                local vx, vy = f[4] * FLIGHT_SCALE / 108, f[5] * FLIGHT_SCALE / 108
                for _, back in ipairs({ 0, 90, 180 }) do
                    local piece = newImage(texture, false)
                    local w, h = d.w * f[6], d.h * f[6]
                    local sx, sy = f[2] - vx * back, f[3] - vy * back
                    local tx, ty = vx * T / 1000, vy * T / 1000
                    place(piece, sx, sy, w, h)
                    scene:addElement(piece)
                    moving[#moving + 1] = function()
                        animate(piece, "coop8_fly", T, function()
                            place(piece, sx + tx, sy + ty, w * 2, h * 2)
                        end, true)
                    end
                end
            end
        end
        scene:addElementAfter(art.coop8Image)
        art.coop8Scene = scene
        for _, start in ipairs(moving) do start() end
        animate(scene, "coop8_pan", T, function()
            scene:setLeftRight(true, false, PAN[2].x, PAN[2].x + W)
            scene:setTopBottom(true, false, PAN[2].y, PAN[2].y + H)
        end)
    end)
    diag("scene map=" .. tostring(map) .. " ok=" .. tostring(ok) .. " ms=" .. T .. " err=" .. tostring(err))
    return ok
end

return S
