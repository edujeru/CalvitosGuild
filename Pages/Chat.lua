-- Pestaña 8: Chat de la hermandad. Muestra el chat de hermandad (también lo que
-- llegó con la ventana cerrada, los últimos mensajes) y permite escribir.
local _, ns = ...
local UI = ns.UI
local C = UI.C

local MAX_SAVED = 100 -- mensajes que se guardan entre sesiones

local page = {
    order = 8,
    name = "Chat",
    footer = "Chat de la hermandad  ·  Enter para enviar  ·  Rueda del ratón para subir",
}
local chat, edit

local function Line(entry)
    return ("|cff808080%s|r %s: %s"):format(date("%H:%M", entry.t), ns.ColorName(entry.who), entry.text)
end

local function Add(entry)
    if chat then chat:AddMessage(Line(entry)) end
end

---------------------------------------------------------------------------
-- Registro (funciona aunque la ventana esté cerrada)
---------------------------------------------------------------------------
local function Record(text, author)
    local log = CalvitosGuildDB.chatLog
    local entry = { t = time(), who = ns.ShortName(author), text = text }
    log[#log + 1] = entry
    while #log > MAX_SAVED do table.remove(log, 1) end
    Add(entry)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_GUILD")
ev:SetScript("OnEvent", function(_, _, text, author)
    if CalvitosGuildDB and CalvitosGuildDB.chatLog and author and text then Record(text, author) end
end)

---------------------------------------------------------------------------
-- Página
---------------------------------------------------------------------------
local function Send()
    local text = strtrim(edit:GetText() or "")
    if text == "" then return end
    if not IsInGuild() then
        ns.Print("no estás en una hermandad.")
        return
    end
    SendChatMessage(text, "GUILD")
    edit:SetText("")
end

function page:Create(f)
    chat = CreateFrame("ScrollingMessageFrame", nil, f)
    chat:SetPoint("TOPLEFT", 14, -12)
    chat:SetPoint("BOTTOMRIGHT", -14, 52)
    chat:SetFontObject(GameFontHighlight)
    chat:SetJustifyH("LEFT")
    chat:SetMaxLines(300)
    chat:SetFading(false)
    chat:SetIndentedWordWrap(true)
    chat:SetHyperlinksEnabled(true)
    chat:EnableMouseWheel(true)
    chat:SetScript("OnMouseWheel", function(self, delta)
        for _ = 1, IsShiftKeyDown() and 10 or 3 do
            if delta > 0 then self:ScrollUp() else self:ScrollDown() end
        end
    end)
    chat:SetScript("OnHyperlinkClick", function(_, link, text, button) SetItemRef(link, text, button) end)
    chat:SetScript("OnHyperlinkEnter", function(self, link)
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        GameTooltip:SetHyperlink(link)
        GameTooltip:Show()
    end)
    chat:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)

    edit = CreateFrame("EditBox", nil, f, "BackdropTemplate")
    edit:SetPoint("BOTTOMLEFT", 14, 14)
    edit:SetPoint("BOTTOMRIGHT", -14, 14)
    edit:SetHeight(28)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(255)
    edit:SetFontObject(GameFontHighlight)
    edit:SetTextInsets(10, 8, 0, 0)
    UI.Backdrop(edit, C.footer, C.line)
    local ph = UI.Font(edit, "GameFontDisableSmall", C.faint)
    ph:SetPoint("LEFT", 10, 0)
    ph:SetText("Escribe un mensaje para la hermandad…")
    edit:SetScript("OnTextChanged", function(self) ph:SetShown((self:GetText() or "") == "") end)
    edit:SetScript("OnEnterPressed", Send)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)

    -- Los mensajes guardados de antes
    local roster = ns.RosterMap()
    for _, entry in ipairs(CalvitosGuildDB.chatLog) do
        local m = roster[entry.who]
        local r, g, b = UI.ClassColor(m and m.class)
        chat:AddMessage(("|cff808080%s|r |cff%02x%02x%02x%s|r: %s"):format(
            date("%H:%M", entry.t), math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), ns.FullName(entry.who), entry.text))
    end
    chat:ScrollToBottom()
end

function page:Refresh() end

ns.RegisterPage(page)
