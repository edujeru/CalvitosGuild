-- Comunicación entre addons. Un único punto de entrada para todos los
-- mensajes ocultos del addon:
--   ns.SendData(tipo, texto)        mensaje largo troceado (C|tipo|i|n|trozo)
--   ns.dataHandlers[tipo]           recibe los mensajes largos
--   ns.msgHandlers[letra]           recibe los mensajes cortos (F|, P|, U|...)
--   ns.OnSync(fn)                   se llama cuando alguien pide sincronizar (Q)
-- Todo viaja por el canal de la hermandad salvo la ruleta (U), que va al grupo.
local _, ns = ...

local PREFIX = "CalvitosGuild"
local CHUNK = 220 -- el juego no deja enviar más de 255 caracteres por mensaje
ns.PREFIX = PREFIX
C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)

ns.dataHandlers = {}
ns.msgHandlers = {}
local syncers = {}
local buffers = {}

-- Mensaje corto a la hermandad
function ns.Send(msg)
    if IsInGuild() then C_ChatInfo.SendAddonMessage(PREFIX, msg, "GUILD") end
end

-- Envía un texto de cualquier longitud con un tipo (una o varias letras)
function ns.SendData(kind, data)
    if not IsInGuild() then return end
    local n = math.max(1, math.ceil(#data / CHUNK))
    for i = 1, n do
        local msg = ("C|%s|%d|%d|%s"):format(kind, i, n, data:sub((i - 1) * CHUNK + 1, i * CHUNK))
        -- Un pequeño espacio entre trozos para no saturar el canal
        C_Timer.After((i - 1) * 0.25, function() C_ChatInfo.SendAddonMessage(PREFIX, msg, "GUILD") end)
    end
end

-- Sincronización: cada módulo registra lo que reenvía cuando alguien la pide
function ns.OnSync(fn) syncers[#syncers + 1] = fn end
local function RunSync()
    for _, fn in ipairs(syncers) do fn() end
end

-- /cg sync: envía todo lo tuyo y pide a los demás que envíen lo suyo
function ns.SyncAll()
    if not IsInGuild() then
        ns.Print("no estás en una hermandad.")
        return
    end
    RunSync()
    ns.Send("Q")
    ns.Print("sincronizando: tus datos enviados y pedidos los de los demás.")
end

---------------------------------------------------------------------------
-- Diagnóstico: quién tiene el addon y qué versión
---------------------------------------------------------------------------
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.VERSION = GetMeta and GetMeta("CalvitosGuild", "Version") or "?"

local whoListening, debugMode = false, false

-- /cg quien
function ns.WhoHasAddon()
    if not IsInGuild() then
        ns.Print("no estás en una hermandad.")
        return
    end
    whoListening = true
    ns.Print(("tu versión: %s. Preguntando a la hermandad..."):format(ns.VERSION))
    ns.Send("W")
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

---------------------------------------------------------------------------
-- Recepción
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, _, prefix, msg, channel, sender)
    if prefix ~= PREFIX then return end
    if debugMode then
        print(("|cff808080[CG] %s (%s): %s|r"):format(tostring(sender), tostring(channel), msg:sub(1, 60)))
    end
    local kind, payload = msg:match("^(%a)|?(.*)$")
    if not kind then return end
    -- La ruleta va por el grupo; todo lo demás, solo por la hermandad
    if channel ~= "GUILD" and kind ~= "U" then return end

    -- Pregunta y respuesta de versión (también la mía, para salir en la lista)
    if kind == "W" then
        ns.Send("V|" .. ns.VERSION)
        return
    elseif kind == "V" then
        if whoListening then
            local same = payload == ns.VERSION
            print(("  %s: versión %s%s"):format(ns.ShortName(sender),
                same and "|cff33ff99" or "|cffff5555", payload .. "|r" .. (same and "" or " (distinta a la tuya)")))
        end
        return
    end

    sender = ns.ShortName(sender)
    if sender == ns.ShortName(UnitName("player")) then return end

    if kind == "Q" then
        RunSync()
    elseif kind == "C" then
        local dkind, i, n, part = payload:match("^(%a+)|(%d+)|(%d+)|(.*)$")
        if not dkind then return end
        i, n = tonumber(i), tonumber(n)
        local key = sender .. ":" .. dkind
        if i == 1 then buffers[key] = {} end
        local buf = buffers[key]
        if not buf then return end
        buf[i] = part
        if i == n then
            buffers[key] = nil
            local handler = ns.dataHandlers[dkind]
            if handler then handler(sender, table.concat(buf)) end
        end
    else
        local handler = ns.msgHandlers[kind]
        if handler then handler(sender, payload, channel) end
    end
end)
