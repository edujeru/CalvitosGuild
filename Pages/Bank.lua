-- Pestaña Banco: historial de dinero (con totales por persona) y de objetos
local _, ns = ...
local UI = ns.UI
local C = UI.C

local ROW_H = 26
-- posiciones de las columnas de cada vista
local COLS = {
    totals = { 8, 250, 400, 550 },
    money = { 8, 130, 390, 540 },
    items = { 8, 120, 320, 410, 690 },
}

local page = {
    order = 9,
    name = "Banco",
    footer = "Se actualiza cuando alguien con el addon abre el banco de la hermandad",
}
local tab, moneyMode, itemMode, filter = 1, 1, 1, "" -- tab: 1 dinero, 2 objetos
local content, empty, summary, readAt, moneyToggle, itemToggle
local headers, sorts, rows = {}, {}, {}

local GREEN, RED = "|cff5fd06a", "|cffff7060"

local function Money(c)
    if c == 0 then return "0" end
    local sign = c < 0 and "-" or ""
    c = math.abs(c)
    if GetCoinTextureString then return sign .. GetCoinTextureString(c) end
    return ("%s%do %dp %dc"):format(sign, math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end

local function ItemText(e)
    if e.link then return e.link end
    local _, link = GetItemInfo(e.id)
    return link or ("Objeto #" .. e.id) -- el nombre llega en un momento
end

local function ItemName(e)
    return GetItemInfo(e.id) or (e.link and e.link:match("%[(.-)%]")) or ""
end

local function When(t) return date("%d/%m %H:%M", t) end

local function Matches(text)
    return filter == "" or strlower(text):find(filter, 1, true)
end

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)
    r.cells = {}
    for c = 1, 5 do
        r.cells[c] = UI.Font(r, nil, C.text, 12)
        r.cells[c]:SetJustifyH("LEFT")
    end
    r:SetScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        GameTooltip:SetHyperlink("item:" .. self.itemID)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

local function Fill(i, view, values, itemID)
    local r, x = GetRow(i), COLS[view]
    r.itemID = itemID
    UI.Stripe(r, i)
    for c, cell in ipairs(r.cells) do
        if x[c] then
            cell:ClearAllPoints()
            cell:SetPoint("LEFT", x[c], 0)
            cell:SetWidth((x[c + 1] or 750) - x[c] - 8)
            cell:SetText(values[c] or "")
            cell:Show()
        else
            cell:Hide()
        end
    end
    r:Show()
end

---------------------------------------------------------------------------
-- Vistas
---------------------------------------------------------------------------
local function Totals(data)
    local byName, list = {}, {}
    local function Get(who)
        local t = byName[who]
        if not t then
            t = { who = who, inc = 0, out = 0 }
            byName[who] = t
            list[#list + 1] = t
        end
        return t
    end
    for who, a in pairs(data.archive) do
        local t = Get(who)
        t.inc, t.out = a.inc, a.out
    end
    for _, e in ipairs(data.money) do
        local t = Get(e.who)
        if e.k == "+" then t.inc = t.inc + e.n else t.out = t.out + e.n end
    end
    return list
end

local TOTAL_SORT = {
    who = function(t) return ns.FullName(t.who) end,
    inc = function(t) return t.inc end,
    out = function(t) return t.out end,
    net = function(t) return t.inc - t.out end,
}
local MONEY_SORT = {
    t = function(e) return e.t end,
    who = function(e) return ns.FullName(e.who) end,
    k = function(e) return e.k end,
    n = function(e) return e.n end,
}
local ITEM_SORT = {
    t = function(e) return e.t end,
    who = function(e) return ns.FullName(e.who) end,
    k = function(e) return e.k end,
    item = function(e) return ItemName(e) end,
    n = function(e) return e.n end,
}

local MONEY_LABEL = { ["+"] = GREEN .. "Ingresa|r", ["-"] = RED .. "Retira|r", r = RED .. "Reparación|r" }

local function Build(data, view)
    local shown = 0
    if view == "totals" then
        local list = Totals(data)
        table.sort(list, function(a, b) return a.inc > b.inc end)
        for _, t in ipairs(sorts.totals:Apply(list, TOTAL_SORT)) do
            if Matches(ns.FullName(t.who)) then
                shown = shown + 1
                local net = t.inc - t.out
                Fill(shown, view, { ns.ColorName(t.who), GREEN .. Money(t.inc) .. "|r", RED .. Money(t.out) .. "|r",
                    (net < 0 and RED or GREEN) .. Money(net) .. "|r" })
            end
        end
        return shown
    end

    local list = {}
    for _, e in ipairs(view == "money" and data.money or data.items) do
        local wanted = view == "money" or itemMode == 1 or (itemMode == 2) == (e.k == "+")
        if wanted and Matches(ns.FullName(e.who) .. (view == "items" and (" " .. ItemName(e)) or "")) then
            list[#list + 1] = e
        end
    end
    for _, e in ipairs(sorts[view]:Apply(list, view == "money" and MONEY_SORT or ITEM_SORT)) do
        shown = shown + 1
        if view == "money" then
            Fill(shown, view, { When(e.t), ns.ColorName(e.who), MONEY_LABEL[e.k] or e.k, Money(e.n) })
        else
            Fill(shown, view, { When(e.t), ns.ColorName(e.who), e.k == "+" and (GREEN .. "Deja|r") or (RED .. "Coge|r"),
                ItemText(e), "x" .. e.n }, e.id)
        end
    end
    return shown
end

function page:Create(f)
    local main = UI.Toggle(f, { "Dinero", "Objetos" }, function(i)
        tab = i
        page:Refresh()
    end)
    main:SetPoint("TOPLEFT", 14, -10)
    main:SetValue(1)

    moneyToggle = UI.Toggle(f, { "Total por persona", "Historial" }, function(i)
        moneyMode = i
        page:Refresh()
    end)
    moneyToggle:SetPoint("LEFT", main, "RIGHT", 14, 0)
    moneyToggle:SetValue(1)

    itemToggle = UI.Toggle(f, { "Todo", "Lo que dejan", "Lo que cogen" }, function(i)
        itemMode = i
        page:Refresh()
    end)
    itemToggle:SetPoint("LEFT", main, "RIGHT", 14, 0)
    itemToggle:SetValue(1)

    local search = UI.SearchBox(f, 200, "Buscar…", function(t)
        filter = t
        page:Refresh()
    end)
    search:SetPoint("TOPRIGHT", -14, -10)

    summary = UI.Font(f, "GameFontHighlight", C.soft, 13)
    summary:SetPoint("TOPLEFT", 16, -48)
    readAt = UI.Font(f, nil, C.muted)
    readAt:SetPoint("TOPRIGHT", -16, -50)

    local function Header(view, cols)
        local h = CreateFrame("Frame", nil, f)
        h:SetAllPoints()
        headers[view] = h
        sorts[view] = UI.ColumnHeaders(h, -74, cols, function() page:Refresh() end)
    end
    local x = COLS.totals
    Header("totals", { { "NOMBRE", x[1], "who" }, { "INGRESADO", x[2], "inc", true }, { "RETIRADO", x[3], "out", true },
        { "BALANCE", x[4], "net", true } })
    x = COLS.money
    Header("money", { { "CUÁNDO", x[1], "t", true }, { "QUIÉN", x[2], "who" }, { "MOVIMIENTO", x[3], "k" },
        { "CANTIDAD", x[4], "n", true } })
    x = COLS.items
    Header("items", { { "CUÁNDO", x[1], "t", true }, { "QUIÉN", x[2], "who" }, { "ACCIÓN", x[3], "k" },
        { "OBJETO", x[4], "item" }, { "CANT.", x[5], "n", true } })

    local _
    _, content = UI.Scroll(f, -94)
    empty = UI.Font(f, "GameFontHighlight", C.muted)
    empty:SetPoint("CENTER", 0, -20)
    empty:SetWordWrap(true)
    empty:SetWidth(520)
end

function page:Refresh()
    if not content then return end
    local view = tab == 2 and "items" or (moneyMode == 1 and "totals" or "money")
    moneyToggle:SetShown(tab == 1)
    itemToggle:SetShown(tab == 2)
    for name, h in pairs(headers) do h:SetShown(name == view) end

    local data = ns.BankData()
    local shown = data and Build(data, view) or 0
    for i = shown + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, shown * ROW_H))

    if data and tab == 1 then
        local inc, out = 0, 0
        for _, t in ipairs(Totals(data)) do inc, out = inc + t.inc, out + t.out end
        summary:SetText(("Ingresado: %s%s|r    Retirado: %s%s|r"):format(GREEN, Money(inc), RED, Money(out)))
    else
        summary:SetText(data and ("%d movimientos"):format(shown) or "")
    end
    readAt:SetText(data and data.readAt and ("Banco leído " .. UI.Ago(data.readAt)) or "")
    empty:SetShown(shown == 0)
    empty:SetText(filter ~= "" and "Nada coincide con la búsqueda." or
        "Todavía no hay movimientos.\n\nAbre el banco de la hermandad (junto al banquero) y el addon los leerá solo.")
end

-- Llegan datos nuevos o el nombre de un objeto: repintar si se está mirando
function ns.BankChanged()
    if content and content:IsVisible() then page:Refresh() end
end

local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "GET_ITEM_INFO_RECEIVED")
local pending
ev:SetScript("OnEvent", function()
    if pending or not (content and content:IsVisible() and tab == 2) then return end
    pending = true
    C_Timer.After(0.5, function()
        pending = false
        ns.BankChanged()
    end)
end)

ns.RegisterPage(page)
