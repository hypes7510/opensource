CoD.Coop8 = CoD.Coop8 or {}
local M = {}
local MIN_MS, MAX_MS, GOOD_MS, GOOD_FRAMES, GOOD_SPAN_MS, FADE_MS, LOOK_MS = 750, 12000, 50, 30, 1000, 250, 900000
local SLOW_MS = 100
local HINT_MS, HINT_TEXT = 1000, "Spawning..."
local AFTER_MS = 60000
local SCAN_MS = 100
local BLOCKERS = { Loading = true, InitialBlack = true }

local function log(text)
    pcall(Engine.Exec, 0, "coop8log_SPAWNCOVER:" .. string.sub(text, 1, 180))
end
local function now()
    local ok, t = pcall(Engine.milliseconds)
    return ok and t or 0
end
local function dvarNumber(name, default)
    local ok, v = pcall(Engine.DvarString, nil, name)
    local n = ok and tonumber(v) or nil
    if n == nil then return default end
    return n
end

local lifted = false
local function tellServer(root, early)
    lifted = true
    local function send()
        local sent = {}
        local ok, p = pcall(Engine.GetPrimaryController)
        if ok and p ~= nil then sent[p] = true pcall(Engine.SendMenuResponse, p, "coop8_cover", "coop8_cover_done") end
        for c = 0, 3 do
            local okU, used = pcall(Engine.IsControllerBeingUsed, c)
            if okU and used == true and not sent[c] then sent[c] = true pcall(Engine.SendMenuResponse, c, "coop8_cover", "coop8_cover_done") end
        end
    end
    pcall(send)
    log("reply_first_early=" .. tostring(early == true) .. "_at=" .. now())
    if root and LUI.UITimer and LUI.UITimer.newElementTimer then
        local left, timer = early and 300 or 20, nil
        pcall(function()
            timer = LUI.UITimer.newElementTimer(3000, false, function()
                if left <= 0 then return end
                left = left - 1
                pcall(send)
                if left == 0 and timer then pcall(timer.close, timer) timer = nil end
            end)
            root:addElement(timer)
        end)
    end
end
local function allRoots()
    local list, seen = {}, {}
    local function add(r)
        if r and not seen[r] then seen[r] = true list[#list + 1] = r end
    end
    add(LUI.primaryRoot)
    if LUI.roots then
        pcall(function()
            for _, r in pairs(LUI.roots) do add(r) end
        end)
    end
    return list
end

local function blockerUp()
    local hit
    for _, r in ipairs(allRoots()) do
        pcall(function()
            local c = r:getFirstChild()
            local g = 0
            while c and g < 300 do
                if BLOCKERS[c.menuName] then hit = c.menuName return end
                local cc = c.getFirstChild and c:getFirstChild()
                local g2 = 0
                while cc and g2 < 150 do
                    if BLOCKERS[cc.menuName] then hit = cc.menuName return end
                    cc = cc:getNextSibling()
                    g2 = g2 + 1
                end
                c = c:getNextSibling()
                g = g + 1
            end
        end)
        if hit then return hit end
    end
    return nil
end

local function listenForAsk()
    local home = LUI.primaryRoot
    if not home or not (LUI.UIElement and LUI.UITimer and LUI.UITimer.newElementTimer) then log("no_ask") return end
    local bound = {}
    local ear = LUI.UIElement.new()
    home:addElement(ear)
    local function bind(c)
        if c == nil or bound[c] then return end
        bound[c] = pcall(ear.subscribeToGlobalModel, ear, c, "PerController", "scriptNotify", function(model)
            if Engine.GetModelValue(model) ~= "coop8_cover_ask" then return end
            if not lifted or blockerUp() then return end
            pcall(Engine.SendMenuResponse, c, "coop8_cover", "coop8_cover_done")
            log("reply_asked_c" .. tostring(c) .. "_at=" .. now())
        end) or nil
    end

    local function bindAll()
        local ok, primary = pcall(Engine.GetPrimaryController)
        if ok then bind(primary) end
        for c = 0, 3 do
            if LUI.roots and LUI.roots["UIRoot" .. c] then
                local okU, used = pcall(Engine.IsControllerBeingUsed, c)
                if okU and used == true then bind(c) end
            end
        end
    end
    bindAll()
    home:addElement(LUI.UITimer.newElementTimer(1000, false, bindAll))
end

local function newCover(root)
    local cover = LUI.UIImage.new()
    cover:setLeftRight(true, true, 0, 0)
    cover:setTopBottom(true, true, 0, 0)
    cover:setRGB(0, 0, 0)
    cover:setAlpha(0)
    pcall(cover.makeNotFocusable, cover)
    root:addElement(cover)
    return cover
end

function M.install()
    pcall(listenForAsk)
    if dvarNumber("coop8_spawn_cover", 1) == 0 then log("off") tellServer(LUI.primaryRoot, true) return end
    local root = LUI.primaryRoot or (LUI.roots and LUI.roots.UIRootFull)
    if not root or not (LUI.UITimer and LUI.UITimer.newElementTimer) then log("no_root") tellServer(root, true) return end
    local covers = { newCover(root) }
    local full = LUI.roots and LUI.roots.UIRootFull
    if full and full ~= root then
        local ok, c = pcall(newCover, full)
        if ok and c then covers[#covers + 1] = c end
    end

    local hints = {}
    local function newHint(r)
        local h = LUI.UIText.new()
        h:setLeftRight(false, false, -300, 300)
        h:setTopBottom(false, false, -14, 14)
        h:setAlignment(Enum.LUIAlignment.LUI_ALIGNMENT_CENTER)
        pcall(h.setTTF, h, "fonts/escom.ttf")
        h:setRGB(0.85, 0.85, 0.85)
        h:setAlpha(0)
        pcall(h.makeNotFocusable, h)
        h:setText(HINT_TEXT)
        r:addElement(h)
        return h
    end
    do
        local ok, h = pcall(newHint, root)
        if ok and h then hints[#hints + 1] = h end
        if full and full ~= root then
            ok, h = pcall(newHint, full)
            if ok and h then hints[#hints + 1] = h end
        end
    end
    local hint = (#hints > 0) and {} or nil
    if hint then
        function hint.setAlpha(_, a) for _, h in ipairs(hints) do pcall(h.setAlpha, h, a) end end
        function hint.beginAnimation(_, n, ms) for _, h in ipairs(hints) do pcall(h.beginAnimation, h, n, ms) end end
        function hint.close(_) for _, h in ipairs(hints) do pcall(h.close, h) end end
    end
    local hintShown = false
    local function each(fn, ...)
        for _, c in ipairs(covers) do pcall(fn, c, ...) end
    end
    local installedAt = now()
    local phase = "loading"
    local start, last, good, goodFrom, worst, frames = 0, 0, 0, 0, 0, 0
    local QUIET_MS = dvarNumber("coop8_spawn_cover_quiet_ms", 6000)
    local lastSlow, nSlow = 0, 0
    local afterFrom, afterWorst, afterSlow = 0, 0, 0
    local seen, lastBlocker, nextScan = {}, "none", 0
    local timer
    local function scan(t)
        if t < nextScan then return nil, false end
        nextScan = t + SCAN_MS
        local b = blockerUp()
        if b and not seen[b] then seen[b] = true log("seen_" .. b) end
        if b then lastBlocker = b end
        return b, true
    end
    local function finish(why)
        phase = "fading"
        log("held_ms=" .. (now() - start) .. "_worst_ms=" .. worst .. "_frames=" .. frames .. "_slow=" .. nSlow .. "_quiet=" .. QUIET_MS .. "_why=" .. why .. "_last=" .. lastBlocker)
        tellServer(root, why == "no_loading")
        if hint then pcall(hint.beginAnimation, hint, "fade", FADE_MS) pcall(hint.setAlpha, hint, 0) end
        for _, c in ipairs(covers) do
            pcall(c.beginAnimation, c, "fade", FADE_MS)
            pcall(c.setAlpha, c, 0)
        end
        root:addElement(LUI.UITimer.newElementTimer(FADE_MS + 50, true, function()
            each(function(c) c:close() end)
            if hint then pcall(hint.close, hint) end
            if why == "no_loading" then
                if timer then pcall(timer.close, timer) timer = nil end
                phase = "done"
                return
            end

            phase = "after"; afterFrom = now(); last = afterFrom
        end))
    end
    timer = LUI.UITimer.newElementTimer(1, false, function()
        local t = now()
        if phase == "after" then
            local dt = t - last
            last = t
            if dt > afterWorst then afterWorst = dt end
            if dt >= 250 then afterSlow = afterSlow + 1 end
            if t - afterFrom >= AFTER_MS then
                log("after_ms=" .. (t - afterFrom) .. "_worst_ms=" .. afterWorst .. "_n250=" .. afterSlow)
                if timer then pcall(timer.close, timer) timer = nil end
                phase = "done"
            end
            return
        end
        if phase == "loading" then
            local b, scanned = scan(t)
            if scanned and not b and next(seen) ~= nil then
                each(function(c) c:setAlpha(1) end)
                phase = "measuring"; start = t; last = t; good = 0; worst = 0; frames = 0; lastSlow = t; nSlow = 0
            elseif t - installedAt > LOOK_MS then
                start = t; finish("no_loading")
            end
            return
        end
        if phase ~= "measuring" then return end
        local b = scan(t)
        if b then phase = "loading"; if hint then pcall(hint.setAlpha, hint, 0) end; hintShown = false; return end
        local dt = t - last
        last = t
        frames = frames + 1
        if dt > worst then worst = dt end
        if dt >= SLOW_MS then lastSlow = t; nSlow = nSlow + 1 end
        if dt < GOOD_MS then
            if good == 0 then goodFrom = t end
            good = good + 1
        else
            good = 0
        end
        local held = t - start
        if hint and not hintShown and held >= HINT_MS then pcall(hint.setAlpha, hint, 1); hintShown = true end
        if held >= MAX_MS then finish("cap") return end
        if held >= MIN_MS and good >= GOOD_FRAMES and t - goodFrom >= GOOD_SPAN_MS and t - lastSlow >= QUIET_MS then finish("settled") end
    end)
    root:addElement(timer)
end

return M
