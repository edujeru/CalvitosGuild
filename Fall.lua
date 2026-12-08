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

local function ShowFall(name, damage)
    if not CalvitosGuildDB.fallAlerts then return end
    local phrase = PHRASES[math.random(#PHRASES)]:format(ColoredName(name))
    local sub = "Muerte por caída"
    if damage and damage > 0 then sub = sub .. (" · %s de daño"):format(ns.UI and ns.UI.FormatNumber(damage) or damage) end
    ns.Banner({ title = phrase, text = sub, icon = ICON, color = RED, sound = 847 })
    ns.Print(phrase .. " |cff888888(" .. sub .. ")|r")
end
ns.ShowFall = ShowFall

local lastSent = 0
local function OnMyFall(damage)
    if GetTime() - lastSent < 5 then return end
    lastSent = GetTime()
    local me = UnitName("player")
    ShowFall(me, damage)
    if IsInGuild() then
        C_ChatInfo.SendAddonMessage(PREFIX, "F|" .. (damage or 0), "GUILD")
    end
end

local playerGUID
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
    if event == "PLAYER_LOGIN" then
        playerGUID = UnitGUID("player")
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, sub, _, _, _, _, _, destGUID, _, _, _, envType, amount, overkill = CombatLogGetCurrentEventInfo()
        if sub == "ENVIRONMENTAL_DAMAGE" and destGUID == (playerGUID or UnitGUID("player"))
            and type(envType) == "string" and strupper(envType) == "FALLING"
            and overkill and overkill > 0 then
            OnMyFall(amount)
        end
    elseif prefix == PREFIX and channel == "GUILD" then
        local damage = msg:match("^F|(%d*)$")
        if not damage then return end
        sender = ns.ShortName(sender)
        if sender == UnitName("player") then return end
        ShowFall(sender, tonumber(damage))
    end
end)
