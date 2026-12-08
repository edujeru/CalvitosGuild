-- Comunicación entre addons de la hermandad, troceando los mensajes largos
-- (el juego no deja enviar más de 255 caracteres por mensaje).
local _, ns = ...

local PREFIX = "CalvitosGuild"
local CHUNK = 220
C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)

ns.dataHandlers = {}
local buffers = {}

-- Envía un texto de cualquier longitud con un tipo (una o varias letras)
function ns.SendData(kind, data)
    if not IsInGuild() then return end
    local n = math.max(1, math.ceil(#data / CHUNK))
    for i = 1, n do
        local part = data:sub((i - 1) * CHUNK + 1, i * CHUNK)
        local msg = ("C|%s|%d|%d|%s"):format(kind, i, n, part)
        -- Un pequeño espacio entre trozos para no saturar el canal
        C_Timer.After((i - 1) * 0.25, function()
            C_ChatInfo.SendAddonMessage(PREFIX, msg, "GUILD")
        end)
    end
end

---------------------------------------------------------------------------
-- Diagnóstico: quién tiene el addon y qué versión
---------------------------------------------------------------------------
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.VERSION = GetMeta and GetMeta("CalvitosGuild", "Version") or "?"

local whoListening = false
local debugMode = false

-- /cg quien
function ns.WhoHasAddon()
    if not IsInGuild() then
        ns.Print("no estás en una hermandad.")
        return
    end
    whoListening = true
    ns.Print(("tu versión: %s. Preguntando a la hermandad..."):format(ns.VERSION))
    C_ChatInfo.SendAddonMessage(PREFIX, "W", "GUILD")
    C_Timer.After(5, function()
        whoListening = false
        ns.Print("fin de la lista. Quien no haya salido no tiene el addon, no está conectado o no recibe los mensajes.")
    end)
end

-- /cg debug
function ns.ToggleDebug()
    debugMode = not debugMode
    ns.Print("modo diagnóstico " .. (debugMode and "activado: verás cada mensaje recibido" or "desactivado"))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, _, prefix, msg, channel, sender)
    if prefix ~= PREFIX then return end
    if debugMode then
        print(("|cff808080[CG] %s (%s): %s|r"):format(tostring(sender), tostring(channel), msg:sub(1, 60)))
    end
    if channel ~= "GUILD" then return end

    -- Pregunta y respuesta de versión
    if msg == "W" then
        C_ChatInfo.SendAddonMessage(PREFIX, "V|" .. ns.VERSION, "GUILD")
        return
    end
    local version = msg:match("^V|(.+)$")
    if version then
        if whoListening then
            local same = version == ns.VERSION
            print(("  %s: versión %s%s"):format(ns.ShortName(sender),
                same and "|cff33ff99" or "|cffff5555", version .. "|r" .. (same and "" or " (distinta a la tuya)")))
        end
        return
    end

    local kind, i, n, part = msg:match("^C|(%a+)|(%d+)|(%d+)|(.*)$")
    if not kind then return end
    sender = ns.ShortName(sender)
    if sender == UnitName("player") then return end

    i, n = tonumber(i), tonumber(n)
    local key = sender .. ":" .. kind
    if i == 1 then buffers[key] = {} end
    local buf = buffers[key]
    if not buf then return end
    buf[i] = part
    if i == n then
        buffers[key] = nil
        local handler = ns.dataHandlers[kind]
        if handler then handler(sender, table.concat(buf)) end
    end
end)
