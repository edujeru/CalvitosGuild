-- Avisos de subida de nivel
local _, ns = ...

local known = {}         -- nombre -> último nivel visto
local initialized = false
local lastLeveled        -- { name, level } del último que subió

local function Announce(name, level)
    lastLeveled = { name = name, level = level }
    local text = ("¡%s ha subido a nivel %d!"):format(ns.FullName(name), level)
    ns.Print(text .. " Escribe |cffffd100/cg felicitar|r para felicitarle.")
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["GUILD"])
    PlaySound(888) -- sonido de subir de nivel
end

local function Scan()
    if not IsInGuild() then return end
    local n = GetNumGuildMembers()
    if n == 0 then return end
    local me = UnitName("player")

    for i = 1, n do
        local name, _, _, level = GetGuildRosterInfo(i)
        if name and level then
            name = ns.ShortName(name)
            local old = known[name]
            if initialized and old and level > old and name ~= me and CalvitosGuildDB.levelAlerts then
                Announce(name, level)
            end
            -- La lista puede traer un nivel viejo unos segundos: el nivel solo sube
            if not old or level > old then known[name] = level end
        end
    end
    initialized = true
end

-- El que sube lo avisa al momento a los demás con el addon (sin depender de
-- que el juego refresque la lista de la hermandad)
ns.msgHandlers.N = function(sender, data)
    local level = tonumber(data)
    if not level or (known[sender] and level <= known[sender]) then return end
    known[sender] = level
    if CalvitosGuildDB.levelAlerts then Announce(sender, level) end
end

-- Para quien no tiene el addon: pide la lista y la revisa, sin esperar a que
-- el juego avise de que ha cambiado
local function Poll()
    ns.RequestRoster()
    Scan()
end

function ns.Congratulate()
    if not lastLeveled then
        ns.Print("Nadie ha subido de nivel desde que te conectaste.")
        return
    end
    SendChatMessage(("¡Felicidades %s por el nivel %d!"):format(ns.FullName(lastLeveled.name), lastLeveled.level), "GUILD")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GUILD_ROSTER_UPDATE")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, event, arg1)
    if event == "GUILD_ROSTER_UPDATE" then
        Scan()
    elseif event == "PLAYER_LEVEL_UP" then
        known[UnitName("player")] = arg1
        ns.Send("N|" .. arg1)
        if CalvitosGuildDB.announceOwn and IsInGuild() then
            SendChatMessage(("¡He subido a nivel %d!"):format(arg1), "GUILD")
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        -- Revisa la hermandad cada 30 segundos para detectar subidas
        ns.RequestRoster()
        C_Timer.NewTicker(30, Poll)
    end
end)
