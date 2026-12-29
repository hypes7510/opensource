require("lua.Shared.LobbyData")

for _, name in ipairs({
    "UI_ZMLOBBYONLINE", "UI_ZMLOBBYONLINECUSTOMGAME", "UI_ZMLOBBYLANGAME"
}) do
    local target = LobbyData.UITargets[name]
    if target then
        target.maxClients = 18
    end
end

function Coop8SetPartyCapacity()
    if Dvar and Dvar.party_maxplayers and Dvar.party_maxplayers.set then
        pcall(function() Dvar.party_maxplayers:set(18) end)
    elseif Engine and Engine.SetDvar then
        pcall(Engine.SetDvar, "party_maxplayers", 18)
    end
end
Coop8SetPartyCapacity()

if Engine and type(Engine.SetDvar)=="function" and not Coop8PartyDvarHook then
    Coop8PartyDvarHook=true
    local original=Engine.SetDvar
    Engine.SetDvar=function(name,value,...)
        if name=="party_maxplayers" and (not tonumber(value) or tonumber(value)<18) then value=18 end
        return original(name,value,...)
    end
end
if Dvar and Dvar.party_maxplayers and type(Dvar.party_maxplayers.set)=="function" and not Coop8PartySetterHook then
    local original=Dvar.party_maxplayers.set

    Coop8PartySetterHook=pcall(function()
        Dvar.party_maxplayers.set=function(self,value,...)
            if not tonumber(value) or tonumber(value)<18 then value=18 end
            return original(self,value,...)
        end
    end)
end

if Engine and type(Engine.GetProfileVarInt) == "function" and not Coop8PartyProfileHook then
    Coop8PartyProfileHook = true
    local stockProfile = Engine.GetProfileVarInt
    Engine.GetProfileVarInt = function(controller, name, ...)

        if name == "com_privategame_ranked_zm" then return 0 end
        if name == "party_maxplayers" then

            local stored = stockProfile(controller, name, ...)
            if type(stored) ~= "number" or stored < 18 then return 18 end
            return stored
        end
        return stockProfile(controller, name, ...)
    end
end

if Engine and type(Engine.Localize) == "function" and not Coop8LocalizeGuard then
    Coop8LocalizeGuard = true
    local stockLocalize = Engine.Localize
    local function isPlain(text)
        return not string.find(text, "_", 1, true) and string.sub(text, 1, 1) ~= "&"
    end
    local function isKey(text)
        return string.find(text, "_", 1, true) and string.match(text, "^[%u%d_]+$") ~= nil
    end
    Engine.Localize = function(text, ...)
        local count = select("#", ...)
        if type(text) ~= "string" then return stockLocalize(text, ...) end
        if count == 0 then
            if isPlain(text) then return text end
            return stockLocalize(text)
        end
        local args = { ... }
        local plainArg = false
        for i = 1, count do
            if type(args[i]) == "string" and not isKey(args[i]) then plainArg = true end
        end
        if plainArg and not isPlain(text) then
            local format = stockLocalize(text)
            if type(format) == "string" and string.find(format, "&&", 1, true) then
                return (string.gsub(format, "&&(%d)", function(digit)
                    local value = args[tonumber(digit)]
                    if value == nil then return "" end
                    if type(value) == "string" and isKey(value) then value = stockLocalize(value) end
                    return tostring(value)
                end))
            end
        end
        return stockLocalize(text, ...)
    end
end
