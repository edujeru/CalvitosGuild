-- "¡Se ha estampado!": cuando alguien de la hermandad muere por caída,
-- todos los que tienen el addon lo ven en pantalla.
local _, ns = ...

local PREFIX = "CalvitosGuild"
local ICON = "Interface\\Icons\\Ability_Rogue_FeignDeath"
local RED = { 1, 0.35, 0.25 }

local PHRASES = {
    "%s ha descubierto la gravedad",
    "%s intentó volar. No salió bien",
    "%s ha besado el suelo con mucha pasión",
    "%s confundió el precipicio con un atajo",
    "%s olvidó que no es un druida",
    "Newton manda saludos a %s",
    "%s ha bajado por la vía rápida",
    "%s ha comprobado que el suelo sigue ahí",
    "%s se ha tirado de cabeza. Literalmente",
    "%s: aterrizaje de emergencia fallido",
}

local function ColoredName(name)
    local m = ns.RosterMap and ns.RosterMap()[name]
    local c = m and m.class and RAID_CLASS_COLORS[m.class]
    if c then return ("|cff%02x%02x%02x%s|r"):format(math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), name) end
    return name
end

local function ShowFall(name, meters)
    if not CalvitosGuildDB.fallAlerts then return end
    local phrase = PHRASES[math.random(#PHRASES)]:format(ColoredName(name))
    local sub = "Muerte por caída"
    if meters and meters > 0 and meters < 2000 then sub = sub .. (" · unos %d metros"):format(meters) end
    ns.Banner({ title = phrase, text = sub, icon = ICON, color = RED, sound = 847 })
    ns.Print(phrase .. " |cff888888(" .. sub .. ")|r")
end
ns.ShowFall = ShowFall

local lastSent = 0
local function OnMyFall(meters)
    if GetTime() - lastSent < 5 then return end
    lastSent = GetTime()
    ShowFall(UnitName("player"), meters)
    if IsInGuild() then
        C_ChatInfo.SendAddonMessage(PREFIX, "F|" .. (meters or 0), "GUILD")
    end
end

-- El registro de combate está prohibido para los addons en este cliente, así
-- que se detecta así: si mueres justo al aterrizar de una caída larga (más
-- que un salto normal), ha sido por caída.
local MIN_FALL = 0.9  -- segundos en el aire; un salto dura ~0,6
local LAND_WINDOW = 1 -- segundos tras aterrizar en los que cuenta la muerte
local fallStart, lastFall, lastLand = nil, 0, -100

-- Metros aproximados según el tiempo en el aire (gravedad y velocidad máxima del juego)
local function FallMeters(t)
    local g, vmax = 19.29, 60
    local tmax = vmax / g
    local yards = t <= tmax and 0.5 * g * t * t or (0.5 * g * tmax * tmax + vmax * (t - tmax))
    return math.floor(yards * 0.9144 + 0.5)
end

local watcher = CreateFrame("Frame")
local elapsed = 0
watcher:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.05 then return end
    elapsed = 0
    if IsFalling() then
        fallStart = fallStart or GetTime()
    elseif fallStart then
        lastFall = GetTime() - fallStart
        lastLand = GetTime()
        fallStart = nil
    end
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_DEAD")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
    if event == "PLAYER_DEAD" then
        local now = GetTime()
        local airTime = fallStart and (now - fallStart) or lastFall
        local landed = fallStart or (now - lastLand <= LAND_WINDOW)
        if landed and airTime >= MIN_FALL then OnMyFall(FallMeters(airTime)) end
        fallStart, lastFall = nil, 0
    elseif prefix == PREFIX and channel == "GUILD" then
        local meters = msg:match("^F|(%d*)$")
        if not meters then return end
        sender = ns.ShortName(sender)
        if sender == UnitName("player") then return end
        ShowFall(sender, tonumber(meters))
    end
end)
