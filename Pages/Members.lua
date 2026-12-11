-- Pestaña 1: Miembros
local _, ns = ...
local UI = ns.UI
local C = UI.C

local X = { name = 8, level = 172, class = 210, zone = 294, rank = 450, note = 566 }
local ROW_H = 30

local page = {
    order = 1,
    name = "Miembros",
    footer = "Clic: susurrar  ·  Clic derecho: invitar a grupo",
}
local showAll, filter = false, ""
local content, sort
local rows = {}

local Invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit

local SORT = {
    name = function(m) return m.full end,
    level = function(m) return m.level end,
    class = function(m) return m.classLocal end,
    zone = function(m) return m.online and m.zone or nil end,
    rank = function(m) return m.rankIndex end,
    note = function(m) return m.note ~= "" and m.note or nil end,
}

local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)
    UI.NameCell(r, X.name, 146)
    UI.LevelCell(r, X.level)
    r.class = UI.Font(r, nil, C.soft)
    r.class:SetPoint("LEFT", X.class, 0)
    r.class:SetWidth(80)
    r.class:SetJustifyH("LEFT")
    r.zone = UI.Font(r, nil, C.muted)
    r.zone:SetPoint("LEFT", X.zone, 0)
    r.zone:SetWidth(150)
    r.zone:SetJustifyH("LEFT")
    r.rank = UI.Font(r, nil, C.goldText)
    r.rank:SetPoint("LEFT", X.rank, 0)
    r.rank:SetWidth(110)
    r.rank:SetJustifyH("LEFT")
    r.note = UI.Font(r, nil, C.faint)
    r.note:SetPoint("LEFT", X.note, 0)
    r.note:SetWidth(184)
    r.note:SetJustifyH("LEFT")

    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        local m = self.data
        if not m then return end
        if button == "RightButton" then
            Invite(m.full)
        else
            ns.Whisper(m.full)
        end
    end)
    r:SetScript("OnEnter", function(self)
        local m = self.data
        if not m then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(m.full, UI.ClassColor(m.class))
        GameTooltip:AddLine(("Nivel %d %s"):format(m.level, m.classLocal), 0.9, 0.9, 0.9)
        GameTooltip:AddLine(m.online and m.zone or ("Desconectado " .. ns.LastOnlineText(m)), 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Rango: " .. m.rank, 1, 0.82, 0)
        if m.note ~= "" then GameTooltip:AddLine("Nota: " .. m.note, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

function page:Create(f)
    local toggle = UI.Toggle(f, { "Conectados", "Todos" }, function(i)
        showAll = (i == 2)
        page:Refresh()
    end)
    toggle:SetPoint("TOPLEFT", 14, -10)
    local search = UI.SearchBox(f, 220, "Buscar miembro…", function(t)
        filter = t
        page:Refresh()
    end)
    search:SetPoint("TOPRIGHT", -14, -10)

    sort = UI.ColumnHeaders(f, -50, {
        { "NOMBRE", X.name, "name" }, { "NV", X.level + 4, "level", true }, { "CLASE", X.class, "class" },
        { "ZONA", X.zone, "zone" }, { "RANGO", X.rank, "rank" }, { "NOTA", X.note, "note" },
    }, function() page:Refresh() end)
    local _
    _, content = UI.Scroll(f, -70)
end

function page:Refresh()
    if not content then return end
    local me = UnitName("player")
    local list = {}
    for _, m in ipairs(ns.GetRoster()) do
        if (m.online or showAll) and (filter == "" or strlower(m.full):find(filter, 1, true)) then
            list[#list + 1] = m
        end
    end
    ns.SortMembers(list)
    sort:Apply(list, SORT)

    for i, m in ipairs(list) do
        local r = GetRow(i)
        r.data = m
        UI.Stripe(r, i, m.name == me)
        r:SetAlpha(m.online and 1 or 0.5)
        UI.SetName(r, m.full, m.class)
        r.level:SetText(m.level)
        r.class:SetText(m.classLocal)
        r.zone:SetText(m.online and m.zone or ns.LastOnlineText(m))
        r.rank:SetText(m.rank)
        r.note:SetText(m.note ~= "" and m.note or "—")
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW_H))
end

ns.RegisterPage(page)
