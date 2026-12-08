-- Profesiones de la hermandad.
-- El juego no deja ver las profesiones de otros jugadores, así que cada
-- miembro con el addon envía las suyas por un canal oculto de la hermandad.
-- Los datos se guardan, así que se ven aunque esa persona no esté conectada.
local _, ns = ...

local COMM_PREFIX = "CalvitosGuild"
C_ChatInfo.RegisterAddonMessagePrefix(COMM_PREFIX)

-- Nombre (en minúsculas) -> { tipo, abreviatura }. "p" = principal, "s" = secundaria
local KNOWN = {
    ["alquimia"] = { "p", "Alq" },          ["alchemy"] = { "p", "Alq" },
    ["herrería"] = { "p", "Herr" },         ["blacksmithing"] = { "p", "Herr" },
    ["encantamiento"] = { "p", "Enc" },     ["enchanting"] = { "p", "Enc" },
    ["ingeniería"] = { "p", "Ing" },        ["engineering"] = { "p", "Ing" },
    ["herboristería"] = { "p", "Herb" },    ["herbalism"] = { "p", "Herb" },
    ["peletería"] = { "p", "Pel" },         ["leatherworking"] = { "p", "Pel" },
    ["marroquinería"] = { "p", "Pel" },
    ["minería"] = { "p", "Min" },           ["mining"] = { "p", "Min" },
    ["desuello"] = { "p", "Des" },          ["skinning"] = { "p", "Des" },
    ["sastrería"] = { "p", "Sas" },         ["tailoring"] = { "p", "Sas" },
    ["costura"] = { "p", "Sas" },
    ["cocina"] = { "s", "Coc" },            ["cooking"] = { "s", "Coc" },
    ["primeros auxilios"] = { "s", "PA" },  ["first aid"] = { "s", "PA" },
    ["pesca"] = { "s", "Pes" },             ["fishing"] = { "s", "Pes" },
}

-- Iconos de respaldo (si los datos llegan sin icono, de una versión antigua)
local FALLBACK_ICON = {
    Alq = "Interface\\Icons\\Trade_Alchemy",
    Herr = "Interface\\Icons\\Trade_BlackSmithing",
    Enc = "Interface\\Icons\\Trade_Engraving",
    Ing = "Interface\\Icons\\Trade_Engineering",
    Herb = "Interface\\Icons\\Spell_Nature_NatureTouchGrow",
    Pel = "Interface\\Icons\\INV_Misc_ArmorKit_17",
    Min = "Interface\\Icons\\Trade_Mining",
    Des = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
    Sas = "Interface\\Icons\\Trade_Tailoring",
    Coc = "Interface\\Icons\\INV_Misc_Food_15",
    PA = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    Pes = "Interface\\Icons\\Trade_Fishing",
}
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Lista de profesiones para elegir (tablón de encargos). "Any" = cualquiera
ns.PROF_TYPES = {
    { "Alq", "Alquimia" }, { "Herr", "Herrería" }, { "Enc", "Encantamiento" },
    { "Ing", "Ingeniería" }, { "Pel", "Peletería" }, { "Sas", "Sastrería" },
    { "Herb", "Herboristería" }, { "Min", "Minería" }, { "Des", "Desuello" },
    { "Coc", "Cocina" }, { "PA", "Primeros auxilios" }, { "Pes", "Pesca" },
    { "Any", "Cualquiera" },
}
local PROF_NAME = {}
for _, p in ipairs(ns.PROF_TYPES) do PROF_NAME[p[1]] = p[2] end

function ns.ProfName(abbr) return PROF_NAME[abbr] or abbr end
function ns.ProfIcon(abbr)
    if abbr == "Any" then return "Interface\\Icons\\INV_Misc_Note_01" end
    return FALLBACK_ICON[abbr] or UNKNOWN_ICON
end

local function Info(profName)
    return KNOWN[strlower(profName)]
end

local function IconFor(p)
    if p.icon then return p.icon end
    local info = Info(p.name)
    return info and FALLBACK_ICON[info[2]] or UNKNOWN_ICON
end

local function KindOf(p)
    if p.kind and p.kind ~= "" then return p.kind end
    local info = Info(p.name)
    return info and info[1] or "p"
end

-- Método 1: API moderna (ventana de profesiones nueva, como la de este cliente)
local function ReadWithProfessionsAPI()
    local slots = { GetProfessions() }
    local list = {}
    -- Orden: prof1, prof2, arqueología, pesca, cocina, primeros auxilios
    for slot = 1, 6 do
        local index = slots[slot]
        if index then
            local name, icon, rank, maxRank = GetProfessionInfo(index)
            if name then
                list[#list + 1] = {
                    name = name, icon = icon, rank = rank or 0, max = maxRank or 0,
                    kind = slot <= 2 and "p" or "s",
                }
            end
        end
    end
    return list
end

-- Método 2: ventana de habilidades clásica
local function ReadWithSkillLines()
    local i = 1
    while i <= GetNumSkillLines() do
        local _, isHeader, isExpanded = GetSkillLineInfo(i)
        if isHeader and not isExpanded then ExpandSkillHeader(i) end
        i = i + 1
    end

    local list = {}
    for j = 1, GetNumSkillLines() do
        local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(j)
        local info = name and not isHeader and Info(name)
        if info then
            list[#list + 1] = { name = name, rank = rank or 0, max = maxRank or 0, kind = info[1] }
        end
    end
    return list
end

local function ReadMine()
    if GetProfessions and GetProfessionInfo then
        local ok, list = pcall(ReadWithProfessionsAPI)
        if ok and #list > 0 then return list, "GetProfessions" end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        return ReadWithSkillLines(), "GetSkillLineInfo"
    end
    return {}, "ninguno"
end

-- Formato: nombre:nivel:máximo:tipo:icono;...
local function Encode(list)
    local parts = {}
    for _, p in ipairs(list) do
        parts[#parts + 1] = ("%s:%d:%d:%s:%s"):format(p.name, p.rank, p.max, p.kind or "p", tostring(p.icon or ""))
    end
    return table.concat(parts, ";")
end

local function Decode(data)
    local list = {}
    for entry in data:gmatch("[^;]+") do
        local name, rank, max, kind, icon = entry:match("^([^:]+):(%d+):(%d+):?(%a?):?(.*)$")
        if name then
            list[#list + 1] = {
                name = name, rank = tonumber(rank), max = tonumber(max),
                kind = kind ~= "" and kind or nil,
                icon = tonumber(icon) or (icon ~= "" and icon) or nil,
            }
        end
    end
    return list
end

local function Store(player, list)
    if not (CalvitosGuildDB and CalvitosGuildDB.profs) then return end
    CalvitosGuildDB.profs[player] = { list = list, time = time() }
    if ns.RefreshOnline then ns.RefreshOnline() end
end

local function Send(msg)
    if IsInGuild() then
        C_ChatInfo.SendAddonMessage(COMM_PREFIX, msg, "GUILD")
    end
end

local lastSent, pendingSend = 0, false
local function BroadcastMine()
    Store(UnitName("player"), (ReadMine()))
    -- Como mucho un envío cada 10 segundos
    if pendingSend then return end
    local wait = math.max(0, 10 - (GetTime() - lastSent))
    pendingSend = true
    C_Timer.After(wait, function()
        pendingSend = false
        lastSent = GetTime()
        Send("P|" .. Encode((ReadMine())))
    end)
end

-- /cg sync: envía todo lo tuyo y pide a los demás que envíen lo suyo
function ns.SyncAll()
    if not IsInGuild() then
        ns.Print("no estás en una hermandad.")
        return
    end
    lastSent = 0
    BroadcastMine()
    if ns.BroadcastStats then ns.BroadcastStats(true) end
    Send("Q")
    ns.Print("sincronizando: tus datos enviados y pedidos los de los demás.")
end

-- /cg prof: muestra lo que el addon lee de tus profesiones
function ns.DebugProfs()
    local list, method = ReadMine()
    ns.Print(("profesiones leídas con %s: %d"):format(method, #list))
    for _, p in ipairs(list) do
        print(("  %s %d/%d (%s)"):format(p.name, p.rank, p.max, p.kind == "p" and "principal" or "secundaria"))
    end
    BroadcastMine()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("SKILL_LINES_CHANGED")
ev:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(self, event, prefix, msg, channel, sender)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(5, function()
            BroadcastMine()
            Send("Q") -- pide a los demás que envíen las suyas
        end)
    elseif event == "SKILL_LINES_CHANGED" or event == "TRADE_SKILL_LIST_UPDATE" then
        BroadcastMine()
    elseif event == "CHAT_MSG_ADDON" and prefix == COMM_PREFIX and channel == "GUILD" then
        sender = ns.ShortName(sender)
        if sender == UnitName("player") then return end
        local kind, data = msg:match("^(%a)|?(.*)$")
        if kind == "P" then
            Store(sender, Decode(data or ""))
        elseif kind == "Q" then
            BroadcastMine()
            if ns.BroadcastStats then ns.BroadcastStats(true) end
        end
    end
end)

-- Profesiones de un jugador separadas en principales y secundarias.
-- Devuelve nil si no hay datos (no tiene el addon).
function ns.ProfList(player)
    local entry = CalvitosGuildDB.profs[player]
    if not entry then return nil end
    local prims, secs = {}, {}
    for _, p in ipairs(entry.list) do
        local info = Info(p.name)
        local item = { name = p.name, rank = p.rank, max = p.max, icon = IconFor(p), abbr = info and info[2] }
        if KindOf(p) == "s" then secs[#secs + 1] = item else prims[#prims + 1] = item end
    end
    return prims, secs
end

-- Abreviaturas de las profesiones de un jugador -> nivel
function ns.ProfAbbrs(player)
    local set = {}
    local prims, secs = ns.ProfList(player)
    for _, list in ipairs({ prims or {}, secs or {} }) do
        for _, p in ipairs(list) do
            if p.abbr then set[p.abbr] = p.rank end
        end
    end
    return set
end

-- Añade el detalle de profesiones a un tooltip
function ns.ProfTooltip(tooltip, player)
    local prims, secs = ns.ProfList(player)
    if not prims then
        tooltip:AddLine("Profesiones desconocidas (no tiene el addon)", 0.6, 0.6, 0.6)
        return
    end
    local function Section(title, list)
        tooltip:AddLine(title, 1, 0.82, 0)
        if #list == 0 then tooltip:AddLine("  -", 0.6, 0.6, 0.6) end
        for _, p in ipairs(list) do
            local maxed = p.max > 0 and p.rank >= p.max
            local icon = ("|T%s:14:14:0:0|t "):format(tostring(p.icon))
            tooltip:AddDoubleLine(icon .. p.name, p.rank .. " / " .. p.max,
                1, 1, 1, maxed and 1 or 1, maxed and 0.82 or 1, maxed and 0 or 1)
        end
    end
    Section("Principales", prims)
    tooltip:AddLine(" ")
    Section("Secundarias", secs)
    tooltip:AddLine(("Actualizado: %s"):format(date("%d/%m %H:%M", CalvitosGuildDB.profs[player].time)), 0.5, 0.5, 0.5)
end
