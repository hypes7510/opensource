CoD = CoD or {}
CoD.Coop8 = CoD.Coop8 or {}
local B = CoD.Coop8.LoadingBar
if not B then return end
local diag, engineBoolean = B.diag, B.engineBoolean

local LOAD_TRANSIT = "viiiplay_load_transit"
CoD.Coop8.loadingMusic = CoD.Coop8.loadingMusic or {
    zm_transit_1to1 = LOAD_TRANSIT, zm_transit = LOAD_TRANSIT,
    zm_town_hd = LOAD_TRANSIT, zm_farm_hd = LOAD_TRANSIT, zm_farmremake = LOAD_TRANSIT,
    zm_depot = LOAD_TRANSIT, zm_busdepot2 = LOAD_TRANSIT,
    zm_vk_tra_sur_busdepot = LOAD_TRANSIT, zm_vk_tra_sur_diner = LOAD_TRANSIT, zm_vk_tra_sur_farm = LOAD_TRANSIT,
}

function CoD.Coop8.stopLoadingMusic(why)
    local done = {}
    for _, alias in pairs(CoD.Coop8.loadingMusic) do
        if not done[alias] then
            done[alias] = true
            if Engine and Engine.StopSound then pcall(Engine.StopSound, alias) end
        end
    end
    diag("music stop alias=" .. tostring(CoD.Coop8.loadingMusicPlaying or "all") .. " why=" .. tostring(why))
    CoD.Coop8.loadingMusicPlaying = nil
end

local M = {}
CoD.Coop8.LoadingMusic = M

function M.movieStarted(menu)
    if menu.coop8MusicStarted then
        CoD.Coop8.stopLoadingMusic("movie started")
        menu.coop8MusicStarted = false
    end
end

local function retrigger(menu, alias, controller, okLen, len, mode)
    if controller == nil or not menu.subscribeToGlobalModel or menu.coop8MusicRetrigger then return end
    menu.coop8MusicRetrigger = true
    local loopMs = (okLen and type(len) == "number" and len > 1000) and len or 22306
    local tries, lastTrigger, inGameAt = 0, Engine.milliseconds(), nil
    local settle = mode >= 2 and { 2000, 5000 } or {}
    if mode < 2 then loopMs = math.huge end
    pcall(menu.subscribeToGlobalModel, menu, controller, "LoadingScreenTeamInfo", "loadedFraction", function(model)
        if CoD.Coop8.loadingMusicPlaying ~= alias then return end
        local now = Engine.milliseconds()
        local why = nil
        if not inGameAt then
            if engineBoolean("IsInGame") == true then inGameAt = now why = "in game" end
        elseif settle[1] and now - inGameAt >= settle[1] then
            why = "settle " .. table.remove(settle, 1)
        elseif now - lastTrigger >= loopMs then
            why = "loop"
        end
        if not why then return end
        lastTrigger = now
        tries = tries + 1
        local ok = pcall(Engine.PlaySound, alias)
        if tries <= 4 or tries % 5 == 0 then
            local frac = (model and B.readProgress(model)) or 0
            diag("music retrigger n=" .. tries .. " why=" .. why .. " frac=" .. string.format("%.2f", frac) .. " ok=" .. tostring(ok))
        end
    end)
end

function M.start(menu, map, via, controller)
    local alias = CoD.Coop8.loadingMusic[map]
    if not alias or menu.coop8MusicStarted then return end
    menu.coop8MusicStarted = true
    if B.dvarNumber("coop8_loading_music", 1) == 0 then diag("music off map=" .. map) return end
    local okLen, len = pcall(Engine.GetSoundPlaybackTime, alias)
    pcall(Engine.StopSound, alias)
    local ok, err = pcall(Engine.PlaySound, alias)
    CoD.Coop8.loadingMusicPlaying = alias
    diag("music start map=" .. map .. " alias=" .. alias .. " len=" .. tostring(okLen and len)
        .. " ok=" .. tostring(ok) .. " err=" .. tostring(err) .. " via=" .. via)

    if not menu.coop8MusicCloseHooked then
        menu.coop8MusicCloseHooked = true
        local stockClose = menu.close
        menu.close = function(self, ...)
            if CoD.Coop8.loadingMusicPlaying then CoD.Coop8.stopLoadingMusic("loading menu closed") end
            return stockClose(self, ...)
        end
    end
    local mode = B.dvarNumber("coop8_loading_music_retrigger", 1)
    if mode ~= 0 then retrigger(menu, alias, controller, okLen, len, mode) end
end
