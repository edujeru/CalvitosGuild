-- Pestaña 7: Raids (orden de las raids y estrategia de cada boss)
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
local selected = "order"
local side, sideContent, body, bodyContent, title, subtitle
local items = {}
local shown -- lo último mostrado, para no volver arriba en cada refresco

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
        selected = self.key
        page:Refresh()
    end)
    items[i] = b
    return b
end

local function BuildList()
    local list = { { key = "order", label = "Orden de las raids", color = C.goldText } }
    for ri, raid in ipairs(ns.RAIDS) do
        list[#list + 1] = { key = "r" .. ri, label = ("%d. %s"):format(ri, raid.name), color = C.goldText, raid = ri }
        for bi, boss in ipairs(raid.bosses) do
            list[#list + 1] = { key = ("r%db%d"):format(ri, bi), label = boss.name, color = C.text, indent = 14, raid = ri, boss = bi }
        end
    end
    return list
end

---------------------------------------------------------------------------
-- Contenido
---------------------------------------------------------------------------
local function Content(key, list)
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
    return "", "", ""
end

function page:Create(f)
    side = CreateFrame("Frame", nil, f)
    side:SetPoint("TOPLEFT")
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
    body:SetPoint("TOPLEFT", SIDE_W, 0)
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
    for i, it in ipairs(list) do
        local b = GetItem(i)
        b.key = it.key
        b.label:ClearAllPoints()
        b.label:SetPoint("LEFT", 8 + (it.indent or 0), 0)
        b.label:SetWidth(SIDE_W - 50 - (it.indent or 0))
        b.label:SetText(it.label)
        b.label:SetTextColor(it.color[1], it.color[2], it.color[3])
        if it.key == selected then
            b.bg:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
        else
            b.bg:SetColorTexture(0, 0, 0, 0)
        end
        b:Show()
    end
    for i = #list + 1, #items do items[i]:Hide() end
    sideContent:SetHeight(#list * ITEM_H)

    local t, sub, text = Content(selected, list)
    title:SetText(t)
    subtitle:SetText(sub)
    bodyContent.text:SetText(text)
    bodyContent:SetHeight(bodyContent.text:GetStringHeight() + 10)
    if selected ~= shown then
        shown = selected
        body.scroll:SetVerticalScroll(0)
    end
end

ns.RegisterPage(page)
