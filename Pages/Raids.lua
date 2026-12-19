-- Pestaña 7: Raids (orden de raids, estrategia de cada boss y equipo recomendado)
local _, ns = ...
local UI = ns.UI
local C = UI.C

local SIDE_W = 210
local ITEM_H = 24

local page = {
    order = 7,
    name = "Raids",
    footer = "Guías de method.gg/wow-forever  ·  En rojo: pendiente de completar",
}
local mode = 1 -- 1 = Equipo, 2 = Raids y bosses
local selected = { [1] = nil, [2] = nil }
local side, sideContent, body, bodyContent, title, subtitle
local items = {}
local shown -- lo último mostrado, para no volver arriba en cada refresco

---------------------------------------------------------------------------
-- Detección del personaje
---------------------------------------------------------------------------
local function ClassName(token)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or token
end

local function EntryKey(e) return e.class .. ":" .. (e.spec or "") end
local function EntryLabel(e) return e.spec and (ClassName(e.class) .. " · " .. e.spec) or ClassName(e.class) end

-- Pestaña de talentos con más puntos (nil si el cliente no lo permite)
local function DetectTab()
    if not (GetNumTalentTabs and GetTalentTabInfo) then return end
    local ok, best = pcall(function()
        local bestTab, bestPoints = nil, 0
        for i = 1, GetNumTalentTabs() do
            local _, _, points = GetTalentTabInfo(i)
            if points and points > bestPoints then bestTab, bestPoints = i, points end
        end
        return bestTab
    end)
    return ok and best or nil
end

local function DetectEntry()
    local class = select(2, UnitClass("player"))
    local saved = CalvitosGuildDB.raidSpec
    if saved then
        for _, e in ipairs(ns.GEAR) do
            if e.class == class and EntryKey(e) == saved then return e end
        end
    end
    local tab = DetectTab()
    local first
    for _, e in ipairs(ns.GEAR) do
        if e.class == class and not e.alt then
            first = first or e
            if tab and tContains(e.tabs, tab) then return e end
        end
    end
    return first
end

---------------------------------------------------------------------------
-- Lista lateral
---------------------------------------------------------------------------
local function GetItem(i)
    if items[i] then return items[i] end
    local b = CreateFrame("Button", nil, sideContent)
    b:SetSize(SIDE_W - 30, ITEM_H)
    b:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM_H)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.85, 0.4, 0.07)
    b.label = UI.Font(b, nil, C.text, 12)
    b.label:SetJustifyH("LEFT")
    b:SetScript("OnClick", function(self)
        selected[mode] = self.key
        if mode == 1 and self.entry then CalvitosGuildDB.raidSpec = EntryKey(self.entry) end
        page:Refresh()
    end)
    items[i] = b
    return b
end

local function BuildList()
    local list = {}
    if mode == 1 then
        list[1] = { key = "general", label = "Preparación general", color = C.goldText }
        local me = DetectEntry()
        local order = {}
        for _, e in ipairs(ns.GEAR) do order[#order + 1] = e end
        table.sort(order, function(a, b)
            if (a == me) ~= (b == me) then return a == me end
            if a.class ~= b.class then return ClassName(a.class) < ClassName(b.class) end
            return (a.spec or "") < (b.spec or "")
        end)
        for _, e in ipairs(order) do
            local r, g, b = UI.ClassColor(e.class)
            list[#list + 1] = {
                key = EntryKey(e), entry = e, label = EntryLabel(e) .. (e == me and "  |cffffd100(tú)|r" or ""),
                color = { r, g, b },
            }
        end
    else
        list[1] = { key = "order", label = "Orden de las raids", color = C.goldText }
        for ri, raid in ipairs(ns.RAIDS) do
            list[#list + 1] = { key = "r" .. ri, label = ("%d. %s"):format(ri, raid.name), color = C.goldText, raid = ri }
            for bi, boss in ipairs(raid.bosses) do
                list[#list + 1] = { key = ("r%db%d"):format(ri, bi), label = boss.name, color = C.text, indent = 14, raid = ri, boss = bi }
            end
        end
    end
    return list
end

---------------------------------------------------------------------------
-- Contenido
---------------------------------------------------------------------------
local function Content(key, list)
    if mode == 1 then
        if key == "general" then return ns.GEAR_GENERAL.title, "", ns.GEAR_GENERAL.text end
        for _, it in ipairs(list) do
            if it.key == key and it.entry then
                local e = it.entry
                return EntryLabel(e), e.role, e.text
            end
        end
    else
        if key == "order" then
            local out = {}
            for i, raid in ipairs(ns.RAIDS) do
                out[#out + 1] = ("|cffffd100%d. %s|r\n%d jugadores · nivel %d · %d bosses\nEntrada: %s\n%s"):format(
                    i, raid.name, raid.size, raid.level, #raid.bosses, raid.entrance, raid.text)
            end
            return "Orden de las raids", "Se hacen en este orden", table.concat(out, "\n\n")
        end
        for _, it in ipairs(list) do
            if it.key == key then
                local raid = ns.RAIDS[it.raid]
                if it.boss then
                    local boss = raid.bosses[it.boss]
                    return boss.name, ("%s · boss %d de %d"):format(raid.name, it.boss, #raid.bosses), boss.text
                end
                local names = {}
                for i, boss in ipairs(raid.bosses) do names[#names + 1] = ("%d. %s"):format(i, boss.name) end
                return raid.name, ("%d jugadores · nivel %d"):format(raid.size, raid.level),
                    ("|cffffd100Entrada:|r %s\n\n%s\n\n|cffffd100Bosses:|r\n%s"):format(raid.entrance, raid.text, table.concat(names, "\n"))
            end
        end
    end
    return "", "", ""
end

function page:Create(f)
    local toggle = UI.Toggle(f, { "Equipo", "Raids y bosses" }, function(i)
        mode = i
        page:Refresh()
    end)
    toggle:SetPoint("TOPLEFT", 14, -10)
    toggle:SetValue(1)

    side = CreateFrame("Frame", nil, f)
    side:SetPoint("TOPLEFT", 0, -46)
    side:SetPoint("BOTTOMLEFT")
    side:SetWidth(SIDE_W)
    local bg = UI.Solid(side, "BACKGROUND", C.footer)
    bg:SetAllPoints()
    local edge = UI.Solid(side, "BORDER", C.line)
    edge:SetPoint("TOPRIGHT")
    edge:SetPoint("BOTTOMRIGHT")
    edge:SetWidth(1)
    local sf = CreateFrame("ScrollFrame", nil, side, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -24, 4)
    sideContent = CreateFrame("Frame", nil, sf)
    sideContent:SetSize(SIDE_W - 30, 1)
    sf:SetScrollChild(sideContent)

    body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", SIDE_W, -46)
    body:SetPoint("BOTTOMRIGHT")
    title = UI.Font(body, "GameFontHighlightLarge", nil, 17)
    title:SetPoint("TOPLEFT", 18, -8)
    subtitle = UI.Font(body, nil, C.muted)
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    local line = UI.Solid(body, "BORDER", C.line)
    line:SetPoint("TOPLEFT", 0, -56)
    line:SetPoint("TOPRIGHT", 0, -56)
    line:SetHeight(1)

    local bsf = CreateFrame("ScrollFrame", nil, body, "UIPanelScrollFrameTemplate")
    bsf:SetPoint("TOPLEFT", 18, -64)
    bsf:SetPoint("BOTTOMRIGHT", -30, 4)
    bodyContent = CreateFrame("Frame", nil, bsf)
    bodyContent:SetSize(500, 1)
    bsf:SetScrollChild(bodyContent)
    bodyContent.text = UI.Font(bodyContent, "GameFontHighlight", C.soft, 13)
    bodyContent.text:SetPoint("TOPLEFT")
    bodyContent.text:SetWidth(500)
    bodyContent.text:SetWordWrap(true)
    bodyContent.text:SetJustifyH("LEFT")
    bodyContent.text:SetSpacing(3)
    body.scroll = bsf
end

function page:Refresh()
    if not sideContent then return end
    local list = BuildList()
    if not selected[mode] then
        local me = mode == 1 and DetectEntry()
        selected[mode] = me and EntryKey(me) or list[1].key
    end
    local found
    for _, it in ipairs(list) do if it.key == selected[mode] then found = true end end
    if not found then selected[mode] = list[1].key end

    for i, it in ipairs(list) do
        local b = GetItem(i)
        b.key, b.entry = it.key, it.entry
        b.label:ClearAllPoints()
        b.label:SetPoint("LEFT", 8 + (it.indent or 0), 0)
        b.label:SetWidth(SIDE_W - 50 - (it.indent or 0))
        b.label:SetText(it.label)
        b.label:SetTextColor(it.color[1], it.color[2], it.color[3])
        if it.key == selected[mode] then
            b.bg:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
        else
            b.bg:SetColorTexture(0, 0, 0, 0)
        end
        b:Show()
    end
    for i = #list + 1, #items do items[i]:Hide() end
    sideContent:SetHeight(#list * ITEM_H)

    local t, sub, text = Content(selected[mode], list)
    title:SetText(t)
    subtitle:SetText(sub)
    bodyContent.text:SetText(text)
    bodyContent:SetHeight(bodyContent.text:GetStringHeight() + 10)
    local stamp = mode .. selected[mode]
    if stamp ~= shown then
        shown = stamp
        body.scroll:SetVerticalScroll(0)
    end
end

ns.RegisterPage(page)
