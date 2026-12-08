-- Pestaña: Sugerencias para mejorar el addon (solo las ve tu hermandad)
local _, ns = ...
local UI = ns.UI
local C = UI.C

local ROW_H = 50
local ARROW = "Interface\\Buttons\\Arrow-Up-Up"

local page = {
    order = 6,
    name = "Sugerencias",
    footer = "Solo las ven los miembros de tu hermandad que tienen el addon  ·  Vota las que te gusten",
}
local order = "top"
local content, empty, edit
local rows = {}

local function Ago(t)
    local d = math.max(0, time() - t)
    if d < 3600 then return ("hace %d min"):format(math.max(1, math.floor(d / 60))) end
    if d < 86400 then return ("hace %d h"):format(math.floor(d / 3600)) end
    return ("hace %d d"):format(math.floor(d / 86400))
end

local function Submit()
    if ns.AddSuggestion(edit:GetText()) then
        edit:SetText("")
        edit:ClearFocus()
    end
end

local function GetRow(i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)

    -- Botón de voto: flecha + número
    local v = CreateFrame("Button", nil, r, "BackdropTemplate")
    v:SetSize(46, 38)
    v:SetPoint("LEFT", 8, 0)
    UI.Backdrop(v, C.footer, C.line)
    v.arrow = v:CreateTexture(nil, "ARTWORK")
    v.arrow:SetTexture(ARROW)
    v.arrow:SetSize(16, 16)
    v.arrow:SetPoint("TOP", 0, -3)
    v.count = UI.Font(v, "GameFontHighlight", C.text, 13)
    v.count:SetPoint("BOTTOM", 0, 5)
    v:SetScript("OnClick", function(self)
        local s = self:GetParent().data
        if s then ns.ToggleVote(s) end
    end)
    v:SetScript("OnEnter", function(self)
        local s = self:GetParent().data
        if not s then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if s.author == ns.ShortName(UnitName("player")) then
            GameTooltip:AddLine("No puedes votar tu propia sugerencia", 0.7, 0.7, 0.7)
        else
            GameTooltip:AddLine(s.votes[ns.ShortName(UnitName("player"))] and "Clic: quitar tu voto" or "Clic: votar")
        end
        local names = {}
        for name in pairs(s.votes) do names[#names + 1] = name end
        table.sort(names)
        if #names > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Votos: " .. table.concat(names, ", "), 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    v:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.vote = v

    r.text = UI.Font(r, "GameFontHighlight", C.text, 12)
    r.text:SetPoint("TOPLEFT", 66, -7)
    r.text:SetWidth(560)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(true)
    if r.text.SetMaxLines then r.text:SetMaxLines(2) end
    r.sub = UI.Font(r, nil, C.faint)
    r.sub:SetPoint("BOTTOMLEFT", 66, 6)

    r.delete = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
    r.delete:SetSize(80, 22)
    r.delete:SetPoint("RIGHT", -6, 0)
    r.delete:SetText("Borrar")
    r.delete:SetScript("OnClick", function(self)
        local s = self:GetParent().data
        if s then ns.DeleteSuggestion(s) end
    end)

    r:SetScript("OnEnter", function(self)
        local s = self.data
        if not s then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(s.text, 1, 1, 1, true)
        GameTooltip:AddLine(("%s, %s"):format(s.author, Ago(s.id)), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

function page:Create(f)
    local title = UI.Font(f, "GameFontNormalSmall", C.goldText)
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("¿QUÉ LE AÑADIRÍAS O CAMBIARÍAS AL ADDON?")

    edit = CreateFrame("EditBox", nil, f, "BackdropTemplate")
    edit:SetSize(600, 28)
    edit:SetPoint("TOPLEFT", 14, -30)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(170)
    edit:SetFontObject(GameFontHighlight)
    edit:SetTextInsets(10, 8, 0, 0)
    UI.Backdrop(edit, C.footer, C.line)
    local ph = UI.Font(edit, "GameFontDisableSmall", C.faint)
    ph:SetPoint("LEFT", 10, 0)
    ph:SetText("Ej: que la ruleta tenga sonido de casino, una pestaña de logros…")
    edit:SetScript("OnTextChanged", function(self) ph:SetShown((self:GetText() or "") == "") end)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    edit:SetScript("OnEnterPressed", Submit)
    local send = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    send:SetSize(150, 26)
    send:SetPoint("LEFT", edit, "RIGHT", 10, 0)
    send:SetText("Enviar sugerencia")
    send:SetScript("OnClick", Submit)

    local toggle = UI.Toggle(f, { "Más votadas", "Recientes" }, function(i)
        order = i == 1 and "top" or "new"
        page:Refresh()
    end)
    toggle:SetPoint("TOPLEFT", 14, -70)
    local note = UI.Font(f, nil, C.muted)
    note:SetPoint("TOPRIGHT", -16, -78)
    note:SetText("Solo para los miembros de la hermandad")

    UI.ColumnHeaders(f, -110, { { "VOTOS", 10 }, { "SUGERENCIA", 66 } })
    local _
    _, content = UI.Scroll(f, -130)
    empty = UI.Font(f, nil, C.faint, 12)
    empty:SetPoint("TOP", 0, -170)
end

function page:Refresh()
    if not content then return end
    local me = ns.ShortName(UnitName("player"))
    local list = ns.GetSuggestions(order)
    for i, s in ipairs(list) do
        local r = GetRow(i)
        r.data = s
        local mine = s.author == me
        UI.Stripe(r, i, mine)
        r.text:SetText(s.text)
        local m = ns.RosterMap()[s.author]
        local cr, cg, cb = UI.ClassColor(m and m.class)
        r.sub:SetText(("|cff%02x%02x%02x%s|r  ·  %s"):format(math.floor(cr * 255), math.floor(cg * 255), math.floor(cb * 255), s.author, Ago(s.id)))
        r.vote.count:SetText(s.count)
        local voted = s.votes[me]
        local border = voted and C.gold or C.line
        r.vote:SetBackdropBorderColor(border[1], border[2], border[3], 1)
        r.vote.arrow:SetVertexColor(voted and 1 or 0.6, voted and 0.82 or 0.6, voted and 0.2 or 0.6)
        r.vote:SetAlpha(mine and 0.6 or 1)
        r.delete:SetShown(mine)
        r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #list * ROW_H))
    empty:SetShown(#list == 0)
    empty:SetText(IsInGuild() and "Aún no hay sugerencias. ¡Escribe la primera!" or "No estás en una hermandad")
end

ns.RegisterPage(page)
