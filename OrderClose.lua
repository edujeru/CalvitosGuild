-- Ventana para cerrar un encargo propio: "¿Quién te lo hizo?"
-- Desplegable con la hermandad (primero los que se ofrecieron) y selección
-- múltiple. Si no eliges a nadie, el encargo queda como cancelado.
local _, ns = ...
local UI = ns.UI
local C = UI.C

local ROW_H = 22
local LIST_ROWS = 10
local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"

local dialog, list, label, deliver, order
local selected, picked = {}, {} -- picked: orden en que se eligieron
local filter = ""
local rows = {}

local function Candidates()
    local me = ns.ShortName(UnitName("player"))
    local roster = ns.RosterMap()
    local out, seen = {}, { [me] = true }
    local offers = {}
    for name in pairs(order.offers) do offers[#offers + 1] = name end
    table.sort(offers)
    for _, name in ipairs(offers) do
        if not seen[name] then
            seen[name] = true
            local m = roster[name]
            out[#out + 1] = { name = name, class = m and m.class, online = m and m.online, offered = true }
        end
    end
    local rest = {}
    for name, m in pairs(roster) do
        if not seen[name] then rest[#rest + 1] = m end
    end
    table.sort(rest, function(a, b)
        if a.online ~= b.online then return a.online end
        return a.name < b.name
    end)
    for _, m in ipairs(rest) do
        out[#out + 1] = { name = m.name, class = m.class, online = m.online }
    end
    if filter == "" then return out end
    local filtered = {}
    for _, c in ipairs(out) do
        if strlower(ns.FullName(c.name)):find(filter, 1, true) then filtered[#filtered + 1] = c end
    end
    return filtered
end

local function UpdateLabel()
    if #picked == 0 then
        label:SetText("Elige quién te lo hizo…")
        label:SetTextColor(C.faint[1], C.faint[2], C.faint[3])
        deliver:Disable()
    else
        label:SetText(ns.FullNames(picked))
        label:SetTextColor(C.text[1], C.text[2], C.text[3])
        deliver:Enable()
    end
end

local function Toggle(name)
    if selected[name] then
        selected[name] = nil
        for i, n in ipairs(picked) do
            if n == name then table.remove(picked, i) break end
        end
    else
        selected[name] = true
        picked[#picked + 1] = name
    end
    UpdateLabel()
end

local function GetRow(content, i)
    if rows[i] then return rows[i] end
    local r = UI.Row(content, i, ROW_H)
    r.box = CreateFrame("Frame", nil, r, "BackdropTemplate")
    r.box:SetSize(14, 14)
    r.box:SetPoint("LEFT", 6, 0)
    UI.Backdrop(r.box, C.footer, C.line)
    r.check = r.box:CreateTexture(nil, "OVERLAY")
    r.check:SetTexture(CHECK)
    r.check:SetSize(20, 20)
    r.check:SetPoint("CENTER", 1, 0)
    r.name = UI.Font(r, "GameFontHighlight", nil, 12)
    r.name:SetPoint("LEFT", 28, 0)
    r.tag = UI.Font(r, nil, C.green)
    r.tag:SetPoint("RIGHT", -8, 0)
    r:SetScript("OnClick", function(self)
        Toggle(self.who)
        self.check:SetShown(selected[self.who] ~= nil)
    end)
    rows[i] = r
    return r
end

local function RefreshList()
    local content = list.content
    local cands = Candidates()
    for i, c in ipairs(cands) do
        local r = GetRow(content, i)
        r.who = c.name
        r.bg:SetColorTexture(0, 0, 0, 0)
        if c.offered then r.bg:SetColorTexture(C.mine[1], C.mine[2], C.mine[3], 1) end
        r.name:SetText(ns.FullName(c.name))
        r.name:SetTextColor(UI.ClassColor(c.class))
        r.name:SetAlpha(c.online and 1 or 0.6)
        r.tag:SetText(c.offered and "se ofreció" or (c.online and "|cff888888conectado|r" or ""))
        r.check:SetShown(selected[c.name] ~= nil)
        r:Show()
    end
    for i = #cands + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, #cands * ROW_H))
    list.empty:SetShown(#cands == 0)
end

local function Create()
    local f = CreateFrame("Frame", "CalvitosGuildCloseOrder", UIParent, "BackdropTemplate")
    f:SetSize(400, 196)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:SetBackdrop({ bgFile = UI.WHITE, edgeFile = UI.WHITE, edgeSize = 2 })
    f:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], 0.98)
    f:SetBackdropBorderColor(C.gold[1], C.gold[2], C.gold[3], 1)
    tinsert(UISpecialFrames, f:GetName())

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    local title = UI.Font(f, "GameFontNormalSmall", C.goldText)
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("CERRAR ENCARGO · ¿QUIÉN TE LO HIZO?")

    f.text = UI.Font(f, "GameFontHighlight", C.text, 13)
    f.text:SetPoint("TOPLEFT", 16, -34)
    f.text:SetWidth(368)
    f.text:SetJustifyH("LEFT")
    f.text:SetWordWrap(true)

    -- Desplegable
    local drop = CreateFrame("Button", nil, f, "BackdropTemplate")
    drop:SetSize(368, 28)
    drop:SetPoint("TOPLEFT", 16, -74)
    UI.Backdrop(drop, C.footer, C.line)
    label = UI.Font(drop, "GameFontHighlight", C.text, 12)
    label:SetPoint("LEFT", 10, 0)
    label:SetPoint("RIGHT", -28, 0)
    label:SetJustifyH("LEFT")
    local arrow = drop:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(22, 22)
    arrow:SetPoint("RIGHT", -3, 0)
    local hl = drop:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.85, 0.4, 0.07)

    -- Lista desplegada
    list = CreateFrame("Frame", nil, f, "BackdropTemplate")
    list:SetSize(368, 40 + LIST_ROWS * ROW_H)
    list:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 0, -2)
    list:SetFrameLevel(f:GetFrameLevel() + 20)
    list:EnableMouse(true)
    UI.Backdrop(list, C.header, C.gold)
    local search = UI.SearchBox(list, 352, "Buscar en la hermandad…", function(t)
        filter = t
        RefreshList()
    end)
    search:SetPoint("TOPLEFT", 8, -6)
    local sf = CreateFrame("ScrollFrame", nil, list, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 4, -38)
    sf:SetPoint("BOTTOMRIGHT", -26, 4)
    list.content = CreateFrame("Frame", nil, sf)
    list.content:SetSize(336, 1)
    sf:SetScrollChild(list.content)
    list.empty = UI.Font(list, nil, C.faint)
    list.empty:SetPoint("TOP", 0, -50)
    list.empty:SetText("Nadie coincide")
    list.search = search
    list:Hide()

    drop:SetScript("OnClick", function()
        if list:IsShown() then
            list:Hide()
        else
            list:Show()
            RefreshList()
        end
    end)

    local hint = UI.Font(f, nil, C.faint)
    hint:SetPoint("TOPLEFT", 16, -112)
    hint:SetText("Puedes elegir a varios. Si nadie te lo hizo, queda como cancelado.")

    deliver = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    deliver:SetSize(180, 26)
    deliver:SetPoint("BOTTOMLEFT", 16, 16)
    deliver:SetText("Entregado")
    deliver:SetScript("OnClick", function()
        local o, who = order, { unpack(picked) }
        f:Hide()
        ns.CloseOrder(o, who)
    end)
    local cancel = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    cancel:SetSize(180, 26)
    cancel:SetPoint("BOTTOMRIGHT", -16, 16)
    cancel:SetText("Nadie, cancelar encargo")
    cancel:SetScript("OnClick", function()
        local o = order
        f:Hide()
        ns.CloseOrder(o, {})
    end)

    f:SetScript("OnHide", function() list:Hide() end)
    dialog = f
end

function ns.ShowCloseOrder(o)
    if not dialog then Create() end
    order = o
    wipe(selected)
    wipe(picked)
    filter = ""
    list.search:SetText("")
    -- Si solo se ofreció una persona, ya viene marcada
    local offers = {}
    for name in pairs(o.offers) do offers[#offers + 1] = name end
    if #offers == 1 then Toggle(offers[1]) end
    dialog.text:SetText(("|cffe6c76b%s:|r %s"):format(ns.ProfName(o.prof), o.text))
    UpdateLabel()
    list:Hide()
    dialog:Show()
end
