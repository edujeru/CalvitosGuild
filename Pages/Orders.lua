-- Pestaña: Tablón de encargos
local _, ns = ...
local UI = ns.UI
local C = UI.C

local X = { text = 42, author = 400, offers = 512 }
local ROW_H = 40

local page = {
    order = 2.5,
    name = "Encargos",
    footer = "Los encargos caducan a los 14 días  ·  Máximo 5 abiertos por persona",
}
local selectedProf, mode = "Any", 1
local content, empty, edit, profLabel
local profButtons, rows = {}, {}

local function Ago(t)
    local d = math.max(0, time() - t)
    if d < 3600 then return ("hace %d min"):format(math.max(1, math.floor(d / 60))) end
    if d < 86400 then return ("hace %d h"):format(math.floor(d / 3600)) end
    return ("hace %d d"):format(math.floor(d / 86400))
end

local function OfferNames(o)
    local names = {}
    for name in pairs(o.offers) do names[#names + 1] = name end
    table.sort(names)
    return names
end

StaticPopupDialogs["CALVITOS_ORDER_SENT"] = {
    text = "¿Ya le has enviado el encargo a %s?\n\nSe cerrará y desaparecerá del tablón de todos.",
    button1 = "Sí, cerrar",
    button2 = "Cancelar",
    OnAccept = function(_, o) if o then ns.CloseOrder(o) end end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local function SelectProf(abbr)
    selectedProf = abbr
    for _, b in ipairs(profButtons) do b.ring:SetShown(b.abbr == abbr) end
    profLabel:SetText(ns.ProfName(abbr))
end

local function Submit()
    if ns.CreateOrder(selectedProf, edit:GetText()) then
        edit:SetText("")
        edit:ClearFocus()
    end
end

local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(26, 26)
    r.icon:SetPoint("LEFT", 8, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.text = UI.Font(r, "GameFontHighlight", C.text, 13)
    r.text:SetPoint("TOPLEFT", X.text, -6)
    r.text:SetWidth(345)
    r.text:SetJustifyH("LEFT")
    r.sub = UI.Font(r, nil, C.faint)
    r.sub:SetPoint("TOPLEFT", r.text, "BOTTOMLEFT", 0, -3)
    r.author = UI.Font(r, "GameFontHighlight", nil, 12)
    r.author:SetPoint("LEFT", X.author, 0)
    r.author:SetWidth(105)
    r.author:SetJustifyH("LEFT")
    r.offers = UI.Font(r, nil, C.green)
    r.offers:SetPoint("LEFT", X.offers, 0)
    r.offers:SetWidth(120)
    r.offers:SetJustifyH("LEFT")

    r.button = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
    r.button:SetSize(108, 22)
    r.button:SetPoint("RIGHT", -6, 0)
    r.button:SetScript("OnClick", function(self)
        local o = self:GetParent().data
        if not o then return end
        local me = ns.ShortName(UnitName("player"))
        if o.author == me then
            ns.CloseOrder(o)
        elseif o.offers[me] then
            StaticPopup_Show("CALVITOS_ORDER_SENT", o.author, nil, o)
        else
            ns.OfferOrder(o)
        end
    end)
    r.button:SetScript("OnEnter", function(self)
        local o = self:GetParent().data
        if not o or o.author == ns.ShortName(UnitName("player")) or not o.offers[ns.ShortName(UnitName("player"))] then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("¿Ya se lo has enviado por correo?")
        GameTooltip:AddLine("Ciérralo para que desaparezca del tablón de todos.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    r.button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    r:SetScript("OnEnter", function(self)
        local o = self.data
        if not o then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(ns.ProfName(o.prof), 1, 0.82, 0)
        GameTooltip:AddLine(o.text, 1, 1, 1, true)
        GameTooltip:AddLine(("Pedido por %s, %s"):format(o.author, Ago(o.id)), 0.7, 0.7, 0.7)
        local names = OfferNames(o)
        if #names > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Pueden hacerlo:", 0.45, 0.85, 0.45)
            for _, n in ipairs(names) do GameTooltip:AddLine("  " .. n, 1, 1, 1) end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Clic: susurrar a " .. o.author, 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        local o = self.data
        if o and o.author ~= ns.ShortName(UnitName("player")) then ChatFrame_OpenChat("/w " .. o.author .. " ") end
    end)
    rows[i] = r
    return r
end

function page:Create(f)
    local title = UI.Font(f, "GameFontNormalSmall", C.goldText)
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("NUEVO ENCARGO")

    -- Iconos de profesión para elegir
    for i, p in ipairs(ns.PROF_TYPES) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(28, 28)
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 32, -30)
        b.abbr = p[1]
        b.ring = UI.Solid(b, "BACKGROUND", C.gold)
        b.ring:SetPoint("TOPLEFT", -2, 2)
        b.ring:SetPoint("BOTTOMRIGHT", 2, -2)
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:SetTexture(ns.ProfIcon(p[1]))
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.15)
        b:SetScript("OnClick", function(self) SelectProf(self.abbr) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns.ProfName(self.abbr))
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        profButtons[i] = b
    end
    profLabel = UI.Font(f, "GameFontHighlight", C.goldText, 13)
    profLabel:SetPoint("TOPLEFT", 14 + #ns.PROF_TYPES * 32 + 8, -37)

    -- Texto del encargo + botón publicar
    edit = CreateFrame("EditBox", nil, f, "BackdropTemplate")
    edit:SetSize(590, 28)
    edit:SetPoint("TOPLEFT", 14, -68)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(90)
    edit:SetFontObject(GameFontHighlight)
    edit:SetTextInsets(10, 8, 0, 0)
    UI.Backdrop(edit, C.footer, C.line)
    local ph = UI.Font(edit, "GameFontDisableSmall", C.faint)
    ph:SetPoint("LEFT", 10, 0)
    ph:SetText("¿Qué necesitas? Ej: Capa de tela rúnica, encantar arma con +15 agilidad…")
    edit:SetScript("OnTextChanged", function(self) ph:SetShown((self:GetText() or "") == "") end)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    edit:SetScript("OnEnterPressed", Submit)
    local publish = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    publish:SetSize(150, 26)
    publish:SetPoint("LEFT", edit, "RIGHT", 10, 0)
    publish:SetText("Publicar")
    publish:SetScript("OnClick", Submit)

    -- Filtro y avisos
    local toggle = UI.Toggle(f, { "Todos", "Para mí", "Míos" }, function(i)
        mode = i
        page:Refresh()
    end)
    toggle:SetPoint("TOPLEFT", 14, -108)
    local check = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("TOPRIGHT", -14, -110)
    check:SetChecked(CalvitosGuildDB.orderAlerts)
    check:SetScript("OnClick", function(self) CalvitosGuildDB.orderAlerts = self:GetChecked() and true or false end)
    local checkLabel = UI.Font(f, nil, C.muted)
    checkLabel:SetPoint("RIGHT", check, "LEFT", -2, 0)
    checkLabel:SetText("Avisarme de encargos de mis profesiones")

    UI.ColumnHeaders(f, -146, {
        { "ENCARGO", X.text }, { "LO PIDE", X.author }, { "PUEDEN HACERLO", X.offers },
    })
    local _
    _, content = UI.Scroll(f, -166)
    empty = UI.Font(f, nil, C.faint, 12)
    empty:SetPoint("TOP", 0, -200)

    SelectProf(selectedProf)
end

function page:Refresh()
    if not content then return end
    local me = ns.ShortName(UnitName("player"))
    local roster = ns.RosterMap()
    local list = {}
    for _, o in ipairs(ns.GetOrders()) do
        local mine = o.author == me
        if mode == 1 or (mode == 2 and not mine and ns.OrderIsForMe(o)) or (mode == 3 and mine) then
            list[#list + 1] = o
        end
    end

    for i, o in ipairs(list) do
        local r = GetRow(i)
        r.data = o
        local mine = o.author == me
        UI.Stripe(r, i, mine)
        r.icon:SetTexture(ns.ProfIcon(o.prof))
        r.text:SetText(o.text)
        r.sub:SetText(("%s  ·  %s"):format(ns.ProfName(o.prof), Ago(o.id)))
        local m = roster[o.author]
        r.author:SetText(o.author)
        r.author:SetTextColor(UI.ClassColor(m and m.class))
        local names = OfferNames(o)
        r.offers:SetText(#names > 0 and table.concat(names, ", ") or "—")
        if mine then
            r.button:SetText("Cerrar")
            r.button:Enable()
        elseif o.offers[me] then
            r.button:SetText("Ya lo envié")
            r.button:Enable()
        else
            r.button:SetText("Yo te lo hago")
            r.button:Enable()
        end
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW_H))

    empty:SetShown(#list == 0)
    empty:SetText(mode == 2 and "No hay encargos para tus profesiones"
        or mode == 3 and "No tienes encargos abiertos"
        or "No hay encargos. ¡Sé el primero en pedir algo!")
end

ns.RegisterPage(page)
