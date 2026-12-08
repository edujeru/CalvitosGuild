-- Pestaña 3: Mazmorras (de Personaje > Estadísticas)
local _, ns = ...
local UI = ns.UI
local C = UI.C

local SIDE_W = 170
local ROW_H = 26
local COL_NAME, COL_COUNT = 6, 350

local page = {
    order = 3,
    name = "Mazmorras",
    footer = "Clic en el título de una columna para ordenar  ·  Datos de Personaje › Estadísticas",
}
local selected
local sortKey, sortAsc = "count", false
local sidebar, right, content, empty
local headers = {}
local rows = {}

local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)
    r.name = UI.Font(r, nil, C.text, 12)
    r.name:SetPoint("LEFT", COL_NAME, 0)
    r.name:SetWidth(330)
    r.name:SetJustifyH("LEFT")
    r.bar = UI.Bar(r, 160, 6)
    r.bar:SetPoint("LEFT", COL_COUNT, 0)
    r.count = UI.Font(r, nil, C.text, 12)
    r.count:SetPoint("LEFT", COL_COUNT + 168, 0)
    r.count:SetWidth(52)
    r.count:SetJustifyH("RIGHT")
    rows[i] = r
    return r
end

local function BigNumber(parent, label)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(150, 40)
    f.value = UI.Font(f, "GameFontHighlightLarge", C.goldText, 20)
    f.value:SetPoint("TOPRIGHT")
    f.label = UI.Font(f, nil, C.faint)
    f.label:SetPoint("TOPRIGHT", f.value, "BOTTOMRIGHT", 0, -3)
    f.label:SetText(label)
    return f
end

-- Título de columna que se puede pulsar para ordenar
local function SortHeader(parent, text, x, key)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", 12 + x, -62)
    b.label = UI.Font(b, "GameFontNormalSmall", C.goldText)
    b.label:SetPoint("LEFT")
    b.label:SetText(text)
    b.arrow = b:CreateTexture(nil, "OVERLAY")
    b.arrow:SetSize(12, 12)
    b.arrow:SetPoint("LEFT", b.label, "RIGHT", 3, 0)
    b:SetSize(b.label:GetStringWidth() + 18, 18)
    b:SetScript("OnClick", function()
        if sortKey == key then
            sortAsc = not sortAsc
        else
            sortKey, sortAsc = key, (key == "name")
        end
        page:Refresh()
    end)
    b:SetScript("OnEnter", function(self) self.label:SetTextColor(1, 1, 1) end)
    b:SetScript("OnLeave", function(self) self.label:SetTextColor(C.goldText[1], C.goldText[2], C.goldText[3]) end)
    function b:Update()
        if sortKey == key then
            self.arrow:SetTexture(sortAsc and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
            self.arrow:Show()
        else
            self.arrow:Hide()
        end
    end
    headers[#headers + 1] = b
    return b
end

function page:Create(f)
    sidebar = UI.MemberList(f, SIDE_W, function(name)
        selected = name
        page:Refresh()
    end)

    right = CreateFrame("Frame", nil, f)
    right:SetPoint("TOPLEFT", SIDE_W, 0)
    right:SetPoint("BOTTOMRIGHT")

    right.title = UI.Font(right, "GameFontHighlightLarge", nil, 17)
    right.title:SetPoint("TOPLEFT", 18, -14)
    right.sub = UI.Font(right, nil, C.muted)
    right.sub:SetPoint("TOPLEFT", right.title, "BOTTOMLEFT", 0, -4)

    right.total = BigNumber(right, "veces en total")
    right.total:SetPoint("TOPRIGHT", -18, -12)
    right.total.value:SetTextColor(C.text[1], C.text[2], C.text[3])
    right.done = BigNumber(right, "mazmorras completadas")
    right.done:SetPoint("TOPRIGHT", right.total, "TOPLEFT", -24, 0)

    SortHeader(right, "MAZMORRA", COL_NAME, "name")
    SortHeader(right, "VECES COMPLETADA", COL_COUNT, "count")
    local line = UI.Solid(right, "BORDER", C.line)
    line:SetPoint("TOPLEFT", 0, -82)
    line:SetPoint("TOPRIGHT", 0, -82)
    line:SetHeight(1)

    local _
    _, content = UI.Scroll(right, -86, 12, 584)

    empty = UI.Font(f, "GameFontHighlight", C.muted)
    empty:SetPoint("CENTER", right, "CENTER")
    empty:SetWordWrap(true)
    empty:SetWidth(460)
end

-- Lista de mazmorras de un jugador: nombres limpios, sin repetir
local function DungeonList(s)
    local list, byName = {}, {}
    for _, d in ipairs(s.dungeons or {}) do
        local name = ns.DungeonName(d.n)
        local e = byName[name]
        if ns.IsDungeonCounter(d.n, name) then
            -- es un total, no una mazmorra: se ignora
        elseif e then
            e.c = math.max(e.c, d.c)
        else
            e = { n = name, c = d.c }
            byName[name] = e
            list[#list + 1] = e
        end
    end
    return list
end

local function SortList(list)
    table.sort(list, function(a, b)
        if sortKey == "name" then
            if sortAsc then return a.n < b.n end
            return a.n > b.n
        end
        if a.c ~= b.c then
            if sortAsc then return a.c < b.c end
            return a.c > b.c
        end
        return a.n < b.n
    end)
end

function page:Refresh()
    if not content then return end
    local roster = ns.RosterMap()
    local me = UnitName("player")

    -- Miembros con datos (un solo botón por personaje)
    local items, seen = {}, {}
    for key, s in pairs(CalvitosGuildDB.stats) do
        local name = ns.ShortName(key)
        if not seen[name] and s.dungeons and #s.dungeons > 0 then
            seen[name] = true
            local m = roster[name]
            local total = 0
            for _, d in ipairs(DungeonList(s)) do total = total + d.c end
            items[#items + 1] = { name = name, class = m and m.class, sub = total .. " veces", total = total }
        end
    end
    table.sort(items, function(a, b)
        if a.total ~= b.total then return a.total > b.total end
        return a.name < b.name
    end)
    if not selected or not seen[selected] then
        selected = seen[me] and me or (items[1] and items[1].name)
    end
    sidebar:SetItems(items, selected)

    local s = selected and CalvitosGuildDB.stats[selected]
    local list = s and DungeonList(s) or {}
    if #list == 0 then
        right:Hide()
        empty:Show()
        empty:SetText("Todavía no hay datos de mazmorras.\n\nSi tú tampoco apareces, escribe |cffffd100/cg stats|r y mándame lo que salga: así veré cómo se llaman las estadísticas en este servidor.")
        for _, r in ipairs(rows) do r:Hide() end
        return
    end
    empty:Hide()
    right:Show()

    local m = roster[selected]
    right.title:SetText(selected)
    right.title:SetTextColor(UI.ClassColor(m and m.class))
    right.sub:SetText(m and ("Nivel %d %s"):format(m.level, m.classLocal) or "")

    local max, total, done = 0, 0, 0
    for _, d in ipairs(list) do
        max = math.max(max, d.c)
        total = total + d.c
        if d.c > 0 then done = done + 1 end
    end
    right.done.value:SetText(("%d / %d"):format(done, #list))
    right.total.value:SetText(UI.FormatNumber(total))

    SortList(list)
    for _, h in ipairs(headers) do h:Update() end

    for i, d in ipairs(list) do
        local r = GetRow(i)
        UI.Stripe(r, i)
        r.name:SetText(d.n)
        if d.c > 0 then
            r.name:SetTextColor(C.text[1], C.text[2], C.text[3])
            r.count:SetText("×" .. d.c)
            r.count:SetTextColor(C.text[1], C.text[2], C.text[3])
            r.bar:SetProgress(d.c, max, d.c == max and C.gold or C.blue)
        else
            r.name:SetTextColor(C.faint[1], C.faint[2], C.faint[3])
            r.count:SetText("Nunca")
            r.count:SetTextColor(C.faint[1], C.faint[2], C.faint[3])
            r.bar:SetProgress(0, 1)
        end
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW_H))
end

ns.RegisterPage(page)
