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
local showAll, filter, onlyMains = false, "", false
local alts = {} -- nombre -> grupo de alters (ver ns.BuildAlts)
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
        local g = alts[m.name]
        if g then
            local others = {}
            for _, name in ipairs(g.members) do
                if name ~= m.name then others[#others + 1] = ns.FullName(name) end
            end
            if g.main == m.name then
                GameTooltip:AddLine("Alters: " .. table.concat(others, ", "), 0.6, 0.8, 1, true)
            else
                GameTooltip:AddLine("Alter de " .. ns.FullName(g.main), 0.6, 0.8, 1, true)
                if #others > 1 then GameTooltip:AddLine("Mismo jugador: " .. table.concat(others, ", "), 0.6, 0.8, 1, true) end
            end
        end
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
    local mains = UI.Toggle(f, { "Todos los personajes", "Solo mains" }, function(i)
        onlyMains = (i == 2)
        page:Refresh()
    end)
    mains:SetPoint("LEFT", toggle, "RIGHT", 10, 0)
    mains:SetValue(1)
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
    local roster = ns.GetRoster()
    alts = ns.BuildAlts(roster)
    for _, m in ipairs(roster) do
        local g = alts[m.name]
        local match = filter == "" or strlower(m.full):find(filter, 1, true)
        if g and not match then
            -- También sale si lo buscado es otro personaje de la misma cuenta
            for _, other in ipairs(g.members) do
                if strlower(ns.FullName(other)):find(filter, 1, true) then match = true break end
            end
        end
        if (m.online or showAll) and match and not (onlyMains and g and g.main ~= m.name) then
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
        local g = alts[m.name]
        local tag
        if g then
            tag = g.main == m.name and ("Main (+%d)"):format(#g.members - 1) or ("Alter de " .. ns.FullName(g.main))
        end
        r.note:SetText(m.note ~= "" and m.note or tag or "—")
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW_H))
end

ns.RegisterPage(page)
