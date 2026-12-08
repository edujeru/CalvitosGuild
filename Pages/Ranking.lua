-- Pestaña 5: Ranking de la hermandad
local _, ns = ...
local UI = ns.UI
local C = UI.C

local function Decimal(n) return (("%.1f"):format(n):gsub("%.", ",")) end

local CATEGORIES = {
    { key = "hk",     title = "Más letal",        metric = "Muertes con honor en el mundo", icon = "Interface\\Icons\\Ability_DualWield" },
    { key = "ilvl",   title = "Mejor equipado",   metric = "Nivel de objeto medio",   icon = "Interface\\Icons\\INV_Shield_06", fmt = Decimal },
    { key = "fish",   title = "Gran pescador",    metric = "Peces pescados",          icon = "Interface\\Icons\\Trade_Fishing" },
    { key = "dung",   title = "Rey de mazmorras", metric = "Mazmorras completadas",   icon = "Interface\\Icons\\INV_Misc_Key_10" },
    { key = "prof",   title = "Maestro artesano", metric = "Puntos de profesión",     icon = "Interface\\Icons\\Trade_BlackSmithing" },
    { key = "quests", title = "Cumplidor",        metric = "Misiones completadas",    icon = "Interface\\Icons\\INV_Misc_Book_09" },
    { key = "deaths", title = "El más torpe",     metric = "Muertes por caída", icon = "Interface\\Icons\\Ability_Rogue_FeignDeath" },
    { key = "camp",   title = "El más scout",     metric = "Veces que has acampado",  icon = "Interface\\Icons\\Spell_Fire_Fire" },
    { key = "crafts", title = "Top artesanos",    metric = "Encargos entregados (30 días)", icon = "Interface\\Icons\\INV_Hammer_20" },
}
local TOP = 5
local MEDALS = {
    { 0.90, 0.78, 0.42 }, { 0.75, 0.77, 0.80 }, { 0.77, 0.51, 0.29 },
    { 0.32, 0.30, 0.27 }, { 0.32, 0.30, 0.27 },
}

local page = {
    order = 5,
    name = "Ranking",
    footer = "Datos de Personaje › Estadísticas  ·  Solo miembros con el addon",
}
local cards = {}

local function CreateCard(parent, cat, col, row)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI.Backdrop(card, C.card, C.line)
    card:SetSize(180, 214)
    card:SetPoint("TOPLEFT", 2 + col * 190, -8 - row * 224)

    local frame = UI.Solid(card, "BACKGROUND", { 0, 0, 0 })
    frame:SetSize(30, 30)
    frame:SetPoint("TOPLEFT", 10, -10)
    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("CENTER", frame)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetTexture(cat.icon)

    local title = UI.Font(card, "GameFontHighlight", C.text, 13)
    title:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, -1)
    title:SetText(cat.title)
    local metric = UI.Font(card, nil, C.faint, 10)
    metric:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    metric:SetWidth(128)
    metric:SetJustifyH("LEFT")
    metric:SetText(cat.metric)

    card.entries = {}
    for i = 1, TOP do
        local e = CreateFrame("Frame", nil, card)
        e:SetSize(160, 20)
        e:SetPoint("TOPLEFT", 10, -52 - (i - 1) * 24)
        e.medal = UI.Solid(e, "ARTWORK", MEDALS[i])
        e.medal:SetSize(17, 17)
        e.medal:SetPoint("LEFT")
        UI.Circle(e.medal)
        e.pos = UI.Font(e, "GameFontNormalSmall", i <= 3 and { 0.08, 0.07, 0.055 } or C.text, 10)
        e.pos:SetPoint("CENTER", e.medal)
        e.pos:SetText(i)
        e.name = UI.Font(e, "GameFontHighlight", nil, 12)
        e.name:SetPoint("LEFT", e.medal, "RIGHT", 7, 0)
        e.name:SetWidth(90)
        e.name:SetJustifyH("LEFT")
        e.value = UI.Font(e, "GameFontHighlight", C.text, 12)
        e.value:SetPoint("RIGHT")
        card.entries[i] = e
    end
    -- Tu posición, debajo del top
    local sep = UI.Solid(card, "ARTWORK", C.line)
    sep:SetHeight(1)
    sep:SetPoint("BOTTOMLEFT", 10, 28)
    sep:SetPoint("BOTTOMRIGHT", -10, 28)
    card.mine = UI.Font(card, "GameFontHighlight", C.text, 12)
    card.mine:SetPoint("BOTTOMLEFT", 10, 10)
    card.mineValue = UI.Font(card, "GameFontHighlight", C.faint, 12)
    card.mineValue:SetPoint("BOTTOMRIGHT", -10, 10)

    card.empty = UI.Font(card, nil, C.faint)
    card.empty:SetPoint("TOPLEFT", 12, -60)
    card.empty:SetText("Sin datos todavía")
    return card
end

-- Valores de todos los miembros para una categoría (un valor por personaje)
local function Values(key)
    local best = {}
    local function Add(name, v)
        name = ns.ShortName(name)
        if v and v > 0 and (not best[name] or v > best[name]) then best[name] = v end
    end
    if key == "crafts" then
        for name, n in pairs(ns.OrderCraftCounts()) do Add(name, n) end
    elseif key == "prof" then
        for name, entry in pairs(CalvitosGuildDB.profs) do
            local sum = 0
            for _, p in ipairs(entry.list) do sum = sum + (p.rank or 0) end
            Add(name, sum)
        end
    else
        for name, s in pairs(CalvitosGuildDB.stats) do
            Add(name, s.metrics and s.metrics[key])
        end
    end
    local out = {}
    for name, v in pairs(best) do out[#out + 1] = { name = name, value = v } end
    table.sort(out, function(a, b) return a.value > b.value end)
    return out
end

function page:Create(f)
    -- Con más de 8 tarjetas no caben: van dentro de una lista con scroll
    local _, content = UI.Scroll(f, -4)
    for i, cat in ipairs(CATEGORIES) do
        cards[i] = CreateCard(content, cat, (i - 1) % 4, math.floor((i - 1) / 4))
    end
    content:SetHeight(8 + math.ceil(#CATEGORIES / 4) * 224)
end

function page:Refresh()
    local roster = ns.RosterMap()
    local me = ns.ShortName(UnitName("player"))
    for i, cat in ipairs(CATEGORIES) do
        local card = cards[i]
        local values = Values(cat.key)
        card.empty:SetShown(#values == 0)
        for k, e in ipairs(card.entries) do
            local v = values[k]
            if v then
                local m = roster[v.name]
                e.name:SetText(v.name)
                e.name:SetTextColor(UI.ClassColor(m and m.class))
                e.value:SetText(cat.fmt and cat.fmt(v.value) or UI.FormatNumber(v.value))
                e:Show()
            else
                e:Hide()
            end
        end

        local pos, mine
        for k, v in ipairs(values) do
            if v.name == me then pos, mine = k, v.value break end
        end
        if pos then
            card.mine:SetText(("Tu posición: |cffe6c76b%d|r"):format(pos))
            card.mineValue:SetText(cat.fmt and cat.fmt(mine) or UI.FormatNumber(mine))
        else
            card.mine:SetText("Tu posición: |cff888888-|r")
            card.mineValue:SetText("")
        end
    end
end

ns.RegisterPage(page)
