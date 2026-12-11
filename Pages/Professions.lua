-- Pestaña 2: Profesiones de toda la hermandad
local _, ns = ...
local UI = ns.UI
local C = UI.C

local X = { name = 8, level = 164, prim1 = 198, prim2 = 366, coc = 540, pes = 610, pa = 680 }
local SEC_COLS = { Coc = "coc", Pes = "pes", PA = "pa" }
local ROW_H = 36

local page = {
    order = 2,
    name = "Profesiones",
    footer = "Dorado = nivel máximo  ·  Ratón encima: detalle  ·  Solo miembros con el addon tienen datos",
}
local onlineOnly, filter = true, ""
local content, sort
local rows = {}

local function PrimRank(i)
    return function(item) return item.prims and item.prims[i] and item.prims[i].rank end
end
local function SecRank(col)
    return function(item)
        for _, p in ipairs(item.secs or {}) do
            if SEC_COLS[p.abbr or ""] == col and p.rank > 0 then return p.rank end
        end
    end
end
local SORT = {
    name = function(item) return item.m.full end,
    level = function(item) return item.m.level end,
    prim1 = PrimRank(1), prim2 = PrimRank(2),
    coc = SecRank("coc"), pes = SecRank("pes"), pa = SecRank("pa"),
}

local function PrimCell(r, x)
    local s = CreateFrame("Frame", nil, r)
    s:SetSize(164, 26)
    s:SetPoint("LEFT", x, 0)
    local frame = UI.Solid(s, "BACKGROUND", { 0, 0, 0 })
    frame:SetSize(24, 24)
    frame:SetPoint("LEFT")
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.icon:SetSize(22, 22)
    s.icon:SetPoint("CENTER", frame)
    s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    s.name = UI.Font(s, nil, C.soft)
    s.name:SetPoint("TOPLEFT", frame, "TOPRIGHT", 6, -1)
    s.name:SetWidth(84)
    s.name:SetJustifyH("LEFT")
    s.rank = UI.Font(s, nil, C.text)
    s.rank:SetPoint("TOPRIGHT", s, "TOPRIGHT", -4, -1)
    s.bar = UI.Bar(s, 126, 3)
    s.bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 6, 2)
    return s
end

local function SecCell(r, x)
    local s = CreateFrame("Frame", nil, r)
    s:SetSize(60, 24)
    s:SetPoint("LEFT", x, 0)
    s.rank = UI.Font(s, nil, C.text)
    s.rank:SetPoint("TOPLEFT", 0, -2)
    s.bar = UI.Bar(s, 52, 3)
    s.bar:SetPoint("BOTTOMLEFT", 0, 4)
    return s
end

local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)
    UI.NameCell(r, X.name, 140)
    UI.LevelCell(r, X.level)
    r.prim = { PrimCell(r, X.prim1), PrimCell(r, X.prim2) }
    r.sec = { coc = SecCell(r, X.coc), pes = SecCell(r, X.pes), pa = SecCell(r, X.pa) }
    r.none = UI.Font(r, nil, C.faint)
    r.none:SetPoint("LEFT", X.prim1, 0)
    r.none:SetText("Sin addon: profesiones desconocidas")

    r:SetScript("OnClick", function(self)
        if self.data then ns.Whisper(self.data.full) end
    end)
    r:SetScript("OnEnter", function(self)
        local m = self.data
        if not m then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(m.full, UI.ClassColor(m.class))
        GameTooltip:AddLine(" ")
        ns.ProfTooltip(GameTooltip, m.name)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

local function Matches(m, prims, secs)
    if filter == "" then return true end
    if strlower(m.full):find(filter, 1, true) then return true end
    for _, list in ipairs({ prims or {}, secs or {} }) do
        for _, p in ipairs(list) do
            if strlower(p.name):find(filter, 1, true) then return true end
        end
    end
    return false
end

function page:Create(f)
    local toggle = UI.Toggle(f, { "Conectados", "Todos" }, function(i)
        onlineOnly = (i == 1)
        page:Refresh()
    end)
    toggle:SetPoint("TOPLEFT", 14, -10)
    local search = UI.SearchBox(f, 240, "Filtrar: «Alquimia», un nombre…", function(t)
        filter = t
        page:Refresh()
    end)
    search:SetPoint("TOPRIGHT", -14, -10)

    sort = UI.ColumnHeaders(f, -50, {
        { "NOMBRE", X.name, "name" }, { "NV", X.level + 4, "level", true },
        { "PRINCIPAL 1", X.prim1, "prim1", true }, { "PRINCIPAL 2", X.prim2, "prim2", true },
        { "COCINA", X.coc, "coc", true }, { "PESCA", X.pes, "pes", true }, { "P. AUXILIOS", X.pa, "pa", true },
    }, function() page:Refresh() end)
    local _
    _, content = UI.Scroll(f, -70)
end

function page:Refresh()
    if not content then return end
    local me = UnitName("player")
    local list = {}
    for _, m in ipairs(ns.GetRoster()) do
        if m.online or not onlineOnly then
            local prims, secs = ns.ProfList(m.name)
            if Matches(m, prims, secs) then
                list[#list + 1] = { m = m, prims = prims, secs = secs }
            end
        end
    end
    -- Primero los que tienen datos, luego por nombre
    table.sort(list, function(a, b)
        if (a.prims ~= nil) ~= (b.prims ~= nil) then return a.prims ~= nil end
        return a.m.name < b.m.name
    end)
    sort:Apply(list, SORT)

    for i, item in ipairs(list) do
        local m, prims, secs = item.m, item.prims, item.secs
        local r = GetRow(i)
        r.data = m
        UI.Stripe(r, i, m.name == me)
        UI.SetName(r, m.full, m.class)
        r.level:SetText(m.level)
        r.none:SetShown(prims == nil)

        for k, cell in ipairs(r.prim) do
            local p = prims and prims[k]
            if p then
                cell.icon:SetTexture(p.icon)
                cell.name:SetText(p.name)
                local maxed = p.max > 0 and p.rank >= p.max
                cell.rank:SetText(("%d/%d"):format(p.rank, p.max))
                if maxed then cell.rank:SetTextColor(C.goldText[1], C.goldText[2], C.goldText[3])
                else cell.rank:SetTextColor(C.text[1], C.text[2], C.text[3]) end
                cell.bar:SetProgress(p.rank, p.max)
                cell:Show()
            else
                cell:Hide()
            end
        end

        local bySlot = {}
        for _, p in ipairs(secs or {}) do
            local col = p.abbr and SEC_COLS[p.abbr]
            if col then bySlot[col] = p end
        end
        for col, cell in pairs(r.sec) do
            local p = bySlot[col]
            if prims == nil then
                cell:Hide()
            else
                if p and p.rank > 0 then
                    cell.rank:SetText(p.rank)
                    local maxed = p.max > 0 and p.rank >= p.max
                    if maxed then cell.rank:SetTextColor(C.goldText[1], C.goldText[2], C.goldText[3])
                    else cell.rank:SetTextColor(C.text[1], C.text[2], C.text[3]) end
                    cell.bar:SetProgress(p.rank, p.max)
                    cell.bar:Show()
                else
                    cell.rank:SetText("—")
                    cell.rank:SetTextColor(C.faint[1], C.faint[2], C.faint[3])
                    cell.bar:Hide()
                end
                cell:Show()
            end
        end
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW_H))
end

ns.RegisterPage(page)
