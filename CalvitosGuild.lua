local ADDON_NAME, ns = ...

local PREFIX = "|cff33ff99CalvitosGuild|r"
local ICON = "Interface\\AddOns\\CalvitosGuild\\Media\\logo" -- logo de la hermandad (minimapa y ventana)
ns.LOGO = ICON

function ns.Print(msg)
    print(PREFIX .. ": " .. msg)
end
local Print = ns.Print

-- En este cliente los personajes tienen apellido: llega como "Nombre Apellido"
-- o "Nombre-Apellido" (a veces con un número de servidor detrás).
-- "Nombre Apellido" para mostrar en pantalla:
function ns.CleanFullName(name)
    if not name then return name end
    if name:find(" ") then return (name:match("^[^%-]+")) end
    local first, rest = name:match("^([^%-]+)%-(.+)$")
    if not first then return name end
    if rest:find("%d") then return first end -- reino o servidor, no apellido
    return first .. " " .. rest
end

-- Solo el nombre: es la clave con la que se guardan y sincronizan los datos
function ns.ShortName(name)
    if not name then return name end
    if Ambiguate then name = Ambiguate(name, "short") end
    return (name:match("^[^%s%-]+")) or name
end

-- Fusiona entradas duplicadas del mismo personaje (con y sin reino), dejando la más reciente
local function Dedupe(tbl)
    local clean = {}
    for key, entry in pairs(tbl) do
        local name = ns.ShortName(key)
        local old = clean[name]
        if not old or (entry.time or 0) > (old.time or 0) then clean[name] = entry end
    end
    return clean
end

local DEFAULTS = {
    minimap = { angle = 225, hide = false },
    levelAlerts = true,  -- avisar cuando otros suben de nivel
    announceOwn = true,  -- decir en el chat de hermandad cuando subo yo
    profs = {},          -- profesiones conocidas de la hermandad: nombre -> datos
    stats = {},          -- estadísticas de la hermandad: nombre -> { metrics, dungeons }
    statIds = {},        -- estadísticas asignadas a mano con /cg asignar
    myEntrance = {},     -- mi frase de entrada, por personaje
    entranceAlerts = true, -- ver las frases de entrada de los demás
    fallAlerts = true,   -- avisos de muertes por caída
    orders = {},         -- tablón de encargos: "autor#id" -> encargo
    orderAlerts = true,  -- avisar de encargos para mis profesiones
    ordersDone = {},     -- encargos ya entregados: "autor#id" -> { t, by } (para no resucitarlos)
    orderHistory = {},   -- histórico de encargos de los últimos 30 días: "autor#id" -> entrada
    suggestions = {},    -- buzón de sugerencias: hermandad -> "autor#id" -> sugerencia
    suggestionsDeleted = {}, -- sugerencias borradas: hermandad -> "autor#id" -> { t, by }
    accountId = nil,     -- identificador de mi cuenta (para saber qué personajes son mis alters)
    myChars = {},        -- personajes míos que han entrado con el addon
    mainChar = nil,      -- mi personaje principal (/cg main)
    shareAlts = true,    -- compartir con la hermandad qué personajes son míos
    alts = {},           -- cuentas de otros: id -> { main, chars }
    bank = {},           -- registro del banco: hermandad -> { money, items, archive, cut, readAt }
    chatLog = {},        -- últimos mensajes del chat de hermandad (pestaña Chat)
}

---------------------------------------------------------------------------
-- Botón del minimapa
---------------------------------------------------------------------------
local minimapButton

local function UpdateMinimapPosition()
    local angle = math.rad(CalvitosGuildDB.minimap.angle)
    -- Pegado al borde, mida lo que mida el minimapa
    local radius = Minimap:GetWidth() / 2 + 5
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    px, py = px / scale, py / scale
    CalvitosGuildDB.minimap.angle = math.deg(math.atan2(py - my, px - mx))
    UpdateMinimapPosition()
end

local HELP = {
    "/cg - abrir/cerrar la ventana de la hermandad",
    "/cg entrada <frase> - tu frase al conectarte (probar / borrar)",
    "/cg entradas - activar/desactivar ver las frases de los demás",
    "/cg encargos - abrir el tablón de encargos",
    "/cg encargo <texto> - pedir algo a cualquier profesión",
    "/cg sugerencias - abrir el buzón de sugerencias del addon",
    "/cg sugerencia <texto> - enviar una sugerencia a la hermandad",
    "/cg ruleta [pregunta] - ruleta entre los del grupo (/cg ruleta prueba: demostración)",
    "/cg caidas - activar/desactivar avisos de muertes por caída",
    "/cg quien - ver quién tiene el addon y su versión",
    "/cg bancolog - ver cuántos movimientos del banco hay guardados y leídos",
    "/cg main - este personaje es el principal de tu cuenta",
    "/cg alters - compartir o no qué personajes son tuyos",
    "/cg sync - enviar tus datos y pedir los de los demás",
    "/cg debug - ver los mensajes del addon que llegan",
    "/cg stats [texto] - ver/buscar estadísticas del personaje",
    "/cg asignar <clave> <id> - usar una estadística concreta para el ranking",
    "/cg felicitar - felicitar al último que subió de nivel",
    "/cg bienvenida - ver el mensaje de bienvenida",
    "/cg prof - ver qué profesiones tuyas detecta el addon",
    "/cg avisos - activar/desactivar avisos de nivel de otros",
    "/cg anunciar - activar/desactivar anunciar tus subidas",
    "/cg minimap - mostrar/ocultar el botón del minimapa",
}
local function ShowHelp()
    Print("comandos:")
    for _, line in ipairs(HELP) do print("  " .. line) end
end

local function CreateMinimapButton()
    local b = CreateFrame("Button", "CalvitosGuildMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", OnDragUpdate) end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

    b:SetScript("OnClick", function(_, button)
        if button == "LeftButton" then
            ns.ToggleOnline()
        else
            ShowHelp()
        end
    end)

    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("CalvitosGuild")
        GameTooltip:AddLine("Clic izquierdo: conectados", 1, 1, 1)
        GameTooltip:AddLine("Clic derecho: comandos", 1, 1, 1)
        GameTooltip:AddLine("Arrastrar: mover", 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    minimapButton = b
    UpdateMinimapPosition()
    -- Otros addons pueden cambiar el tamaño del minimapa después de cargar
    Minimap:HookScript("OnSizeChanged", UpdateMinimapPosition)
    b:RegisterEvent("PLAYER_ENTERING_WORLD")
    b:SetScript("OnEvent", UpdateMinimapPosition)
    if CalvitosGuildDB.minimap.hide then b:Hide() end
end

---------------------------------------------------------------------------
-- Carga
---------------------------------------------------------------------------
-- Diagnóstico: si el juego bloquea una acción de este addon, dice cuál fue
local blocked = CreateFrame("Frame")
blocked:RegisterEvent("ADDON_ACTION_FORBIDDEN")
blocked:RegisterEvent("ADDON_ACTION_BLOCKED")
blocked:SetScript("OnEvent", function(_, event, addon, func)
    if addon ~= ADDON_NAME then return end
    Print(("|cffff5555acción bloqueada|r (%s): %s. Pásale este mensaje al creador del addon."):format(
        event == "ADDON_ACTION_FORBIDDEN" and "prohibida" or "en combate", tostring(func)))
end)

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")

frame:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == ADDON_NAME then
        CalvitosGuildDB = CalvitosGuildDB or {}
        for k, v in pairs(DEFAULTS) do
            if CalvitosGuildDB[k] == nil then CalvitosGuildDB[k] = v end
        end
        CalvitosGuildDB.profs = Dedupe(CalvitosGuildDB.profs)
        CalvitosGuildDB.stats = Dedupe(CalvitosGuildDB.stats)
        -- Datos de versiones antiguas (anteriores a la 0.8)
        if (CalvitosGuildDB.dataRev or 0) < 1 then
            CalvitosGuildDB.myPlayed = nil
            -- "Más letal" y "El más torpe" cambiaron de estadística: se borran los valores viejos
            CalvitosGuildDB.statIds.hk, CalvitosGuildDB.statIds.deaths = nil, nil
            for _, s in pairs(CalvitosGuildDB.stats) do
                if s.metrics then s.metrics.hk, s.metrics.deaths = nil, nil end
            end
            CalvitosGuildDB.dataRev = 1
        end
        CreateMinimapButton()
        Print("cargado. Escribe /cg ayuda para ver los comandos.")
        self:UnregisterEvent("ADDON_LOADED")
    end
end)

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
local function Toggle(key, label)
    CalvitosGuildDB[key] = not CalvitosGuildDB[key]
    Print(label .. ": " .. (CalvitosGuildDB[key] and "activado" or "desactivado"))
end

SLASH_CALVITOSGUILD1 = "/cg"
SlashCmdList["CALVITOSGUILD"] = function(msg)
    local raw = strtrim(msg or "")
    msg = strlower(raw)
    local cmd, rest = msg:match("^(%S+)%s*(.*)$")
    local rawRest = raw:match("^%S+%s*(.*)$") or "" -- sin pasar a minúsculas
    if cmd == "entrada" then
        ns.SetEntrance(rawRest)
    elseif cmd == "entradas" then
        Toggle("entranceAlerts", "ver las frases de entrada de los demás")
    elseif cmd == "encargos" then
        ns.OpenPage("Encargos")
    elseif cmd == "encargo" then
        if rawRest == "" then ns.OpenPage("Encargos") else ns.CreateOrder("Any", rawRest) end
    elseif cmd == "sugerencias" then
        ns.OpenPage("Sugerencias")
    elseif cmd == "sugerencia" then
        if rawRest == "" then ns.OpenPage("Sugerencias") else ns.AddSuggestion(rawRest) end
    elseif cmd == "ruleta" then
        ns.Roulette(rawRest)
    elseif cmd == "caidas" or cmd == "caídas" then
        Toggle("fallAlerts", "avisos de muertes por caída")
    elseif cmd == "stats" then
        ns.DebugStats(rest)
    elseif cmd == "quien" or cmd == "quién" then
        ns.WhoHasAddon()
    elseif cmd == "bancolog" then
        ns.BankDiagnose()
    elseif cmd == "main" then
        ns.SetMain()
    elseif cmd == "alters" then
        ns.ToggleShareAlts()
    elseif cmd == "sync" then
        ns.SyncAll()
    elseif cmd == "debug" then
        ns.ToggleDebug()
    elseif cmd == "asignar" then
        local key, id = rest:match("^(%S+)%s+(%d+)$")
        ns.AssignStat(key, id)
    elseif msg == "" then
        ns.ToggleOnline()
    elseif msg == "felicitar" then
        ns.Congratulate()
    elseif msg == "bienvenida" then
        ns.ShowWelcome()
    elseif msg == "prof" then
        ns.DebugProfs()
    elseif msg == "avisos" then
        Toggle("levelAlerts", "avisos de nivel")
    elseif msg == "anunciar" then
        Toggle("announceOwn", "anunciar mis subidas")
    elseif msg == "minimap" then
        CalvitosGuildDB.minimap.hide = not CalvitosGuildDB.minimap.hide
        minimapButton:SetShown(not CalvitosGuildDB.minimap.hide)
        Print("botón del minimapa " .. (CalvitosGuildDB.minimap.hide and "oculto" or "visible"))
    else
        ShowHelp()
    end
end
