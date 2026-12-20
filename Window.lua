-- Ventana principal con pestañas, y utilidades de interfaz para las páginas
local _, ns = ...

local RequestRoster = (C_GuildInfo and C_GuildInfo.GuildRoster) or GuildRoster
ns.RequestRoster = RequestRoster

---------------------------------------------------------------------------
-- Estilo y utilidades
---------------------------------------------------------------------------
local UI = {}
ns.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8X8"
local CIRCLE = "Interface\\AddOns\\CalvitosGuild\\Media\\circle"
UI.WHITE = WHITE

local C = {
    gold     = { 0.78, 0.64, 0.29 },
    goldText = { 0.90, 0.78, 0.42 },
    bg       = { 0.08, 0.07, 0.055 },
    header   = { 0.12, 0.10, 0.075 },
    footer   = { 0.067, 0.055, 0.04 },
    line     = { 0.23, 0.18, 0.11 },
    card     = { 0.106, 0.09, 0.07 },
    stripe   = { 0.106, 0.09, 0.07 },
    mine     = { 0.14, 0.118, 0.082 },
    badge    = { 0.165, 0.137, 0.094 },
    text     = { 0.95, 0.90, 0.77 },
    soft     = { 0.85, 0.80, 0.68 },
    muted    = { 0.66, 0.61, 0.52 },
    faint    = { 0.44, 0.40, 0.33 },
    green    = { 0.31, 0.68, 0.35 },
    blue     = { 0.42, 0.56, 0.79 },
}
UI.C = C

UI.SIDE = 190 -- menú lateral
UI.WIDTH, UI.HEIGHT = 800 + UI.SIDE, 600 -- las páginas siguen midiendo lo mismo
UI.CONTENT_W = 756 -- ancho útil dentro de una lista con scroll

function UI.Solid(parent, layer, color, alpha)
    local t = parent:CreateTexture(nil, layer)
    t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
    return t
end

-- Círculo de color (las máscaras no funcionan en este cliente: se usa una textura redonda)
function UI.Disc(parent, layer, color, size, sublevel)
    local t = parent:CreateTexture(nil, layer, nil, sublevel)
    t:SetTexture(CIRCLE)
    t:SetVertexColor(color[1], color[2], color[3])
    t:SetSize(size, size)
    return t
end

-- "hace 5 min", "hace 3 h", "hace 2 d"
function UI.Ago(t)
    local d = math.max(0, time() - t)
    if d < 3600 then return ("hace %d min"):format(math.max(1, math.floor(d / 60))) end
    if d < 86400 then return ("hace %d h"):format(math.floor(d / 3600)) end
    return ("hace %d d"):format(math.floor(d / 86400))
end

function UI.Font(parent, template, color, size)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    if size then
        local file, _, flags = fs:GetFont()
        fs:SetFont(file, size, flags)
    end
    fs:SetWordWrap(false)
    return fs
end

function UI.ClassColor(classFile)
    local c = classFile and RAID_CLASS_COLORS[classFile]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

function UI.FormatNumber(n)
    local s = tostring(math.floor((n or 0) + 0.5))
    local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
    return (out:gsub("^%.", ""))
end

function UI.Backdrop(frame, bg, border)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    frame:SetBackdropColor(bg[1], bg[2], bg[3], 1)
    frame:SetBackdropBorderColor(border[1], border[2], border[3], 1)
end

-- Botones tipo "Conectados | Todos"
function UI.Toggle(parent, labels, onChange)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI.Backdrop(f, C.footer, C.line)
    f.buttons = {}
    local x = 3
    for i, label in ipairs(labels) do
        local b = CreateFrame("Button", nil, f)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.label = UI.Font(b)
        b.label:SetPoint("CENTER")
        b.label:SetText(label)
        local w = math.floor(b.label:GetStringWidth() + 26)
        b:SetSize(w, 22)
        b:SetPoint("LEFT", x, 0)
        x = x + w + 2
        b:SetScript("OnClick", function()
            f:SetValue(i)
            onChange(i)
        end)
        f.buttons[i] = b
    end
    f:SetSize(x + 1, 28)
    function f:SetValue(v)
        self.value = v
        for i, b in ipairs(self.buttons) do
            if i == v then
                b.bg:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
                b.label:SetTextColor(C.text[1], C.text[2], C.text[3])
            else
                b.bg:SetColorTexture(0, 0, 0, 0)
                b.label:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
            end
        end
    end
    f:SetValue(1)
    return f
end

-- Caja de búsqueda con texto de ayuda
function UI.SearchBox(parent, width, placeholder, onChange)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(width, 28)
    e:SetAutoFocus(false)
    e:SetFontObject(GameFontHighlightSmall)
    e:SetTextInsets(24, 8, 0, 0)
    UI.Backdrop(e, C.footer, C.line)
    local icon = e:CreateTexture(nil, "OVERLAY")
    icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", 7, -1)
    icon:SetVertexColor(C.muted[1], C.muted[2], C.muted[3])
    local ph = UI.Font(e, "GameFontDisableSmall", C.faint)
    ph:SetPoint("LEFT", 24, 0)
    ph:SetText(placeholder)
    e:SetScript("OnTextChanged", function(self)
        local t = self:GetText() or ""
        ph:SetShown(t == "")
        onChange(strlower(t))
    end)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    e:SetScript("OnEnterPressed", e.ClearFocus)
    return e
end

-- Orden elegido en las cabeceras de una tabla. Sin columna (key = nil) la
-- lista se queda en su orden normal.
local function NewSort(onChange)
    local sort = { buttons = {} }
    function sort:Update()
        for _, b in ipairs(self.buttons) do
            b.arrow:SetShown(b.key == self.key)
            b.arrow:SetTexture(self.asc and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
        end
    end
    function sort:Reset()
        self.key = nil
        self:Update()
    end
    -- Clic: ordenar; segundo clic: al revés; tercero: orden normal
    function sort:Click(key, descFirst)
        if self.key ~= key then
            self.key, self.asc = key, not descFirst
        elseif self.asc == not descFirst then
            self.asc = not self.asc
        else
            self.key = nil
        end
        self:Update()
        onChange()
    end
    -- getters[key](elemento) devuelve el valor a comparar (nil va siempre al final)
    function sort:Apply(list, getters)
        local get = self.key and getters[self.key]
        if not get then return list end
        local pos, val = {}, {}
        for i, item in ipairs(list) do
            local v = get(item)
            pos[item], val[item] = i, type(v) == "string" and strlower(v) or v
        end
        table.sort(list, function(a, b)
            local x, y = val[a], val[b]
            if x == y then return pos[a] < pos[b] end
            if x == nil then return false end
            if y == nil then return true end
            if self.asc then return x < y end
            return x > y
        end)
        return list
    end
    return sort
end

-- Títulos de columna en dorado con línea debajo.
-- cols = { {texto, x, key, mayorPrimero}, ... }. Con onChange, las columnas con
-- key se pueden pulsar para ordenar; devuelve el orden elegido.
function UI.ColumnHeaders(parent, y, cols, onChange)
    local left = 10
    local sort = onChange and NewSort(onChange)
    for _, col in ipairs(cols) do
        local text, x, key, descFirst = unpack(col)
        if sort and key then
            local b = CreateFrame("Button", nil, parent)
            b:SetPoint("TOPLEFT", left + x, y + 4)
            local label = UI.Font(b, "GameFontNormalSmall", C.goldText)
            label:SetPoint("LEFT")
            label:SetText(text)
            b.key = key
            b.arrow = b:CreateTexture(nil, "OVERLAY")
            b.arrow:SetSize(12, 12)
            b.arrow:SetPoint("LEFT", label, "RIGHT", 2, 0)
            b.arrow:Hide()
            b:SetSize(label:GetStringWidth() + 16, 18)
            b:SetScript("OnClick", function() sort:Click(key, descFirst) end)
            b:SetScript("OnEnter", function() label:SetTextColor(1, 1, 1) end)
            b:SetScript("OnLeave", function() label:SetTextColor(C.goldText[1], C.goldText[2], C.goldText[3]) end)
            sort.buttons[#sort.buttons + 1] = b
        else
            local h = UI.Font(parent, "GameFontNormalSmall", C.goldText)
            h:SetPoint("TOPLEFT", left + x, y)
            h:SetText(text)
        end
    end
    local line = UI.Solid(parent, "BORDER", C.line)
    line:SetPoint("TOPLEFT", 0, y - 16)
    line:SetPoint("TOPRIGHT", 0, y - 16)
    line:SetHeight(1)
    return sort
end

-- Lista con scroll. Devuelve el scrollframe y el contenedor de filas.
function UI.Scroll(parent, top, left, width)
    local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", left or 10, top)
    sf:SetPoint("BOTTOMRIGHT", -30, 4)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(width or UI.CONTENT_W, 1)
    sf:SetScrollChild(content)
    return sf, content
end

-- Fila base: fondo, resaltado al pasar el ratón
function UI.Row(content, i, height)
    local r = CreateFrame("Button", nil, content)
    r:SetSize(content:GetWidth(), height)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * height)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.85, 0.4, 0.07)
    return r
end

function UI.Stripe(r, i, isMine)
    if isMine then
        r.bg:SetColorTexture(C.mine[1], C.mine[2], C.mine[3], 1)
    elseif i % 2 == 0 then
        r.bg:SetColorTexture(C.stripe[1], C.stripe[2], C.stripe[3], 1)
    else
        r.bg:SetColorTexture(0, 0, 0, 0)
    end
end

-- Punto de color + nombre de clase
function UI.NameCell(r, x, width)
    r.dot = UI.Disc(r, "ARTWORK", { 1, 1, 1 }, 9)
    r.dot:SetPoint("LEFT", x, 0)
    r.name = UI.Font(r, "GameFontHighlight", nil, 13)
    r.name:SetPoint("LEFT", x + 14, 0)
    r.name:SetWidth(width)
    r.name:SetJustifyH("LEFT")
end

function UI.SetName(r, name, classFile)
    local cr, cg, cb = UI.ClassColor(classFile)
    r.dot:SetVertexColor(cr, cg, cb)
    r.name:SetText(name)
    r.name:SetTextColor(cr, cg, cb)
end

-- Etiqueta con el nivel
function UI.LevelCell(r, x)
    r.badge = UI.Solid(r, "BORDER", C.badge)
    r.badge:SetSize(28, 18)
    r.badge:SetPoint("LEFT", x, 0)
    r.level = UI.Font(r, nil, C.text)
    r.level:SetPoint("CENTER", r.badge)
end

-- Barra de progreso fina
function UI.Bar(parent, width, height)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(width, height)
    bar:SetStatusBarTexture(WHITE)
    local bg = UI.Solid(bar, "BACKGROUND", C.badge)
    bg:SetAllPoints()
    function bar:SetProgress(value, max, color)
        self:SetMinMaxValues(0, math.max(max or 1, 1))
        self:SetValue(value or 0)
        color = color or ((max or 0) > 0 and (value or 0) >= max and C.gold or C.green)
        self:SetStatusBarColor(color[1], color[2], color[3])
    end
    return bar
end

-- Lista lateral de miembros (Mazmorras)
function UI.MemberList(parent, width, onSelect)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT")
    f:SetPoint("BOTTOMLEFT")
    f:SetWidth(width)
    local bg = UI.Solid(f, "BACKGROUND", C.footer)
    bg:SetAllPoints()
    local edge = UI.Solid(f, "BORDER", C.line)
    edge:SetPoint("TOPRIGHT")
    edge:SetPoint("BOTTOMRIGHT")
    edge:SetWidth(1)
    local title = UI.Font(f, "GameFontNormalSmall", C.goldText)
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("MIEMBRO")

    local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 0, -32)
    sf:SetPoint("BOTTOMRIGHT", -24, 4)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(width - 24, 1)
    sf:SetScrollChild(content)

    local buttons = {}
    function f:SetItems(items, selected)
        for i, item in ipairs(items) do
            local b = buttons[i]
            if not b then
                b = UI.Row(content, i, 30)
                b.mark = UI.Solid(b, "ARTWORK", C.gold)
                b.mark:SetPoint("TOPLEFT")
                b.mark:SetPoint("BOTTOMLEFT")
                b.mark:SetWidth(2)
                b.name = UI.Font(b, "GameFontHighlight", nil, 12)
                b.name:SetPoint("LEFT", 12, 0)
                b.name:SetWidth(width - 80)
                b.name:SetJustifyH("LEFT")
                b.sub = UI.Font(b, nil, C.faint)
                b.sub:SetPoint("RIGHT", -6, 0)
                b:SetScript("OnClick", function(self) onSelect(self.item.name) end)
                buttons[i] = b
            end
            b.item = item
            b.name:SetText(ns.FullName(item.name))
            b.name:SetTextColor(UI.ClassColor(item.class))
            b.sub:SetText(item.sub or "")
            local sel = item.name == selected
            b.mark:SetShown(sel)
            if sel then
                b.bg:SetColorTexture(C.mine[1], C.mine[2], C.mine[3], 1)
            else
                b.bg:SetColorTexture(0, 0, 0, 0)
            end
            b:Show()
        end
        for i = #items + 1, #buttons do buttons[i]:Hide() end
        content:SetHeight(math.max(1, #items * 30))
    end
    return f
end

---------------------------------------------------------------------------
-- Datos de la hermandad
---------------------------------------------------------------------------
local fullNames = {} -- nombre -> "Nombre Apellido"

function ns.GetRoster()
    local list = {}
    if not IsInGuild() then return list end
    for i = 1, GetNumGuildMembers() do
        local name, rankName, rankIndex, level, classLocal, zone, note, _, online, _, classFile = GetGuildRosterInfo(i)
        if name then
            local y, mo, d, h
            if GetGuildRosterLastOnline then y, mo, d, h = GetGuildRosterLastOnline(i) end
            local short, full = ns.ShortName(name), ns.CleanFullName(name)
            fullNames[short] = full
            list[#list + 1] = {
                name = short, full = full, rank = rankName or "", rankIndex = rankIndex or 99, level = level or 0,
                classLocal = classLocal or "", class = classFile, zone = zone or "",
                note = note or "", online = online and true or false,
                lastOnline = { y or 0, mo or 0, d or 0, h or 0 },
            }
        end
    end
    return list
end

-- Abre el chat para susurrar a "Nombre Apellido". Se fija el destinatario
-- directamente: si se escribe "/w Nombre Apellido", el chat solo coge el nombre.
function ns.Whisper(name)
    local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
    open("")
    local box = (ChatFrameUtil and ChatFrameUtil.GetActiveWindow or ChatEdit_GetActiveWindow)()
    if not box then return end
    box:SetAttribute("chatType", "WHISPER")
    box:SetAttribute("tellTarget", name)
    if box.UpdateHeader then box:UpdateHeader() else ChatEdit_UpdateHeader(box) end
end

function ns.RosterMap()
    local map = {}
    for _, m in ipairs(ns.GetRoster()) do map[m.name] = m end
    return map
end

-- "Nombre Apellido" de un miembro (o el nombre tal cual si no se conoce)
function ns.FullName(name)
    if not fullNames[name] then ns.GetRoster() end
    return fullNames[name] or name
end

-- "Nombre Apellido, Nombre Apellido" a partir de una lista de nombres
function ns.FullNames(list)
    local out = {}
    for i, name in ipairs(list) do out[i] = ns.FullName(name) end
    return table.concat(out, ", ")
end

-- Nombre con el color de su clase, para el chat y los avisos
function ns.ColorName(name, roster)
    local m = (roster or ns.RosterMap())[name]
    local r, g, b = UI.ClassColor(m and m.class)
    return ("|cff%02x%02x%02x%s|r"):format(math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), ns.FullName(name))
end

function ns.SortMembers(list)
    table.sort(list, function(a, b)
        if a.online ~= b.online then return a.online end
        if a.level ~= b.level then return a.level > b.level end
        return a.name < b.name
    end)
end

function ns.LastOnlineText(m)
    local y, mo, d, h = unpack(m.lastOnline)
    if y > 0 then return ("hace %d año%s"):format(y, y > 1 and "s" or "") end
    if mo > 0 then return ("hace %d mes%s"):format(mo, mo > 1 and "es" or "") end
    if d > 0 then return ("hace %d d"):format(d) end
    if h > 0 then return ("hace %d h"):format(h) end
    return "hace un rato"
end

---------------------------------------------------------------------------
-- Páginas
---------------------------------------------------------------------------
ns.pages = {}
function ns.RegisterPage(page)
    ns.pages[#ns.pages + 1] = page
    table.sort(ns.pages, function(a, b) return a.order < b.order end)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local window, current, ticker
local tabs = {}

local function Refresh()
    if not window or not window:IsShown() then return end
    if IsInGuild() then
        local online, withAddon, total = 0, 0, 0
        for _, m in ipairs(ns.GetRoster()) do
            total = total + 1
            if m.online then
                online = online + 1
                if CalvitosGuildDB.profs[m.name] or CalvitosGuildDB.stats[m.name] then withAddon = withAddon + 1 end
            end
        end
        window.subtitle:SetText(("%d conectados · %d con addon · %d miembros"):format(online, withAddon, total))
    else
        window.subtitle:SetText("No estás en una hermandad")
    end
    local page = ns.pages[current]
    if page and page.frame then page:Refresh() end
end
ns.RefreshWindow = Refresh

local function ShowPage(index)
    current = index
    for i, page in ipairs(ns.pages) do
        tabs[i]:SetActive(i == index)
        if i == index then
            if not page.frame then
                page.frame = CreateFrame("Frame", nil, window)
                page.frame:SetPoint("TOPLEFT", 2 + UI.SIDE, -66)
                page.frame:SetPoint("BOTTOMRIGHT", -2, 32)
                page:Create(page.frame)
            end
            page.frame:Show()
            window.footerText:SetText(page.footer or "")
        elseif page.frame then
            page.frame:Hide()
        end
    end
    Refresh()
end

-- Menú lateral: grupos en el orden en que salen
local MENU = {
    { "HERMANDAD", { "Miembros", "Chat", "Banco" } },
    { "OFICIOS", { "Encargos", "Profesiones" } },
    { "AVENTURA", { "Raids", "Mazmorras", "Ranking" } },
    { "ADDON", { "Sugerencias" } },
}
local ICONS = {
    Miembros = "Interface\\Icons\\INV_Misc_GroupNeedMore",
    Banco = "Interface\\Icons\\INV_Misc_Bag_10",
    Chat = "Interface\\Icons\\INV_Letter_15",
    Encargos = "Interface\\Icons\\INV_Scroll_03",
    Profesiones = "Interface\\Icons\\Trade_BlackSmithing",
    Raids = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
    Mazmorras = "Interface\\Icons\\INV_Misc_Key_03",
    Ranking = "Interface\\Icons\\INV_Misc_Coin_01",
    Sugerencias = "Interface\\Icons\\INV_Misc_Note_01",
}

local function CreateTab(parent, text, index)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(UI.SIDE, 36)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.85, 0.4, 0.07)
    b.mark = UI.Solid(b, "BORDER", C.gold)
    b.mark:SetPoint("TOPLEFT")
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetWidth(3)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("LEFT", 14, 0)
    icon:SetTexture(ICONS[text])
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.label = UI.Font(b, "GameFontHighlight", nil, 14)
    b.label:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    b.label:SetText(text)
    b:SetScript("OnClick", function() ShowPage(index) end)
    function b:SetActive(active)
        self.mark:SetShown(active)
        if active then
            self.bg:SetColorTexture(C.line[1], C.line[2], C.line[3], 0.8)
            self.label:SetTextColor(C.goldText[1], C.goldText[2], C.goldText[3])
        else
            self.bg:SetColorTexture(0, 0, 0, 0)
            self.label:SetTextColor(C.text[1], C.text[2], C.text[3])
        end
    end
    return b
end

-- Crea los botones del menú. Una página que no esté en MENU sale al final.
local function CreateMenu(f)
    local byName, placed = {}, {}
    for i, page in ipairs(ns.pages) do byName[page.name] = i end
    local y = -68
    local function Button(i)
        local tab = CreateTab(f, ns.pages[i].name, i)
        tab:SetPoint("TOPLEFT", 2, y)
        tab:SetFrameLevel(f:GetFrameLevel() + 2)
        tabs[i], placed[i] = tab, true
        y = y - 36
    end
    for _, group in ipairs(MENU) do
        local title = UI.Font(f, "GameFontNormalSmall", C.muted)
        title:SetPoint("TOPLEFT", 16, y - 8)
        title:SetText(group[1])
        y = y - 26
        for _, name in ipairs(group[2]) do
            if byName[name] then Button(byName[name]) end
        end
    end
    for i in ipairs(ns.pages) do
        if not placed[i] then Button(i) end
    end
end

local function CreateWindow()
    local f = CreateFrame("Frame", "CalvitosGuildFrame", UIParent, "BackdropTemplate")
    f:SetSize(UI.WIDTH, UI.HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    f:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], 0.97)
    f:SetBackdropBorderColor(C.gold[1], C.gold[2], C.gold[3], 1)
    tinsert(UISpecialFrames, f:GetName()) -- se cierra con Escape
    window = f

    -- Cabecera
    local header = UI.Solid(f, "BORDER", C.header)
    header:SetPoint("TOPLEFT", 2, -2)
    header:SetPoint("TOPRIGHT", -2, -2)
    header:SetHeight(62)

    -- Logo dentro de un aro dorado (el logo cabe entero dentro del círculo)
    local ring = UI.Disc(f, "ARTWORK", C.gold, 46)
    ring:SetPoint("TOPLEFT", 12, -10)
    local inner = UI.Disc(f, "ARTWORK", C.bg, 42, 1)
    inner:SetPoint("CENTER", ring)
    local logo = f:CreateTexture(nil, "ARTWORK", nil, 2)
    logo:SetSize(29, 29)
    logo:SetPoint("CENTER", ring)
    logo:SetTexture(ns.LOGO)

    local title = UI.Font(f, "GameFontNormalLarge", C.gold, 18)
    title:SetPoint("TOPLEFT", ring, "TOPRIGHT", 12, -6)
    title:SetText("Calvitos")
    f.subtitle = UI.Font(f, nil, C.muted)
    f.subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -12)

    -- Menú lateral
    local tabLine = UI.Solid(f, "BORDER", C.line)
    tabLine:SetPoint("TOPLEFT", 2, -64)
    tabLine:SetPoint("TOPRIGHT", -2, -64)
    tabLine:SetHeight(1)
    local side = UI.Solid(f, "BORDER", C.footer)
    side:SetPoint("TOPLEFT", 2, -65)
    side:SetPoint("BOTTOMLEFT", 2, 32)
    side:SetWidth(UI.SIDE)
    local sideLine = UI.Solid(f, "ARTWORK", C.line)
    sideLine:SetPoint("TOPLEFT", side, "TOPRIGHT", -1, 0)
    sideLine:SetPoint("BOTTOMLEFT", side, "BOTTOMRIGHT", -1, 0)
    sideLine:SetWidth(1)
    CreateMenu(f)

    -- Pie
    local footer = UI.Solid(f, "BORDER", C.footer)
    footer:SetPoint("BOTTOMLEFT", 2, 2)
    footer:SetPoint("BOTTOMRIGHT", -2, 2)
    footer:SetHeight(30)
    local fline = UI.Solid(f, "BORDER", C.line)
    fline:SetPoint("BOTTOMLEFT", footer, "TOPLEFT")
    fline:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT")
    fline:SetHeight(1)
    f.footerText = UI.Font(f, "GameFontDisableSmall", C.faint)
    f.footerText:SetPoint("LEFT", footer, "LEFT", 14, 0)

    f:SetScript("OnShow", function()
        RequestRoster()
        Refresh()
        ticker = C_Timer.NewTicker(20, RequestRoster)
    end)
    f:SetScript("OnHide", function()
        if ticker then ticker:Cancel(); ticker = nil end
    end)

    f:Hide()
    ShowPage(1)
end

function ns.ToggleOnline()
    if not window then CreateWindow() end
    window:SetShown(not window:IsShown())
end

-- Abre la ventana en una pestaña concreta
function ns.OpenPage(name)
    if not window then CreateWindow() end
    window:Show()
    for i, page in ipairs(ns.pages) do
        if page.name == name then ShowPage(i) end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GUILD_ROSTER_UPDATE")
ev:SetScript("OnEvent", Refresh)
