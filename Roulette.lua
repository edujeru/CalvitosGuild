-- Ruleta del grupo: /cg ruleta [motivo]
-- Ruleta de casino de 36 números. Cada miembro del grupo tiene un color y
-- los números se reparten alternando colores. Si no se dividen exactos, los
-- números sobrantes son verdes: si la bola cae ahí, se repite la tirada.
-- Todos los del grupo con el addon ven exactamente las mismas tiradas, y el
-- resultado se anuncia en el chat del grupo para los que no lo tienen.
local _, ns = ...

local MEDIA = "Interface\\AddOns\\CalvitosGuild\\Media\\"
local WEDGE, CIRCLE = MEDIA .. "wedge", MEDIA .. "circle"
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TAU, TOP = math.pi * 2, math.pi / 2
local POCKETS = 36
local SEG = TAU / POCKETS
local DURATION = 6   -- segundos de cada giro
local REPEAT_PAUSE = 2.2
local HOLD = 6       -- segundos que se queda el resultado
local MAX_ROLLS = 5

-- Orden de los números en una ruleta europea (sin el 0)
local ORDER = { 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
    5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26 }

-- Un color por jugador; los claros llevan el número en oscuro
local PALETTE = {
    { 0.90, 0.28, 0.30 }, { 0.24, 0.56, 0.87 }, { 0.96, 0.85, 0.04, dark = true }, { 0.19, 0.64, 0.42 },
    { 0.65, 0.44, 0.88 }, { 0.97, 0.53, 0.18, dark = true }, { 0.12, 0.71, 0.65, dark = true },
    { 0.91, 0.24, 0.51 }, { 0.93, 0.90, 0.84, dark = true }, { 0.55, 0.42, 0.25 },
}
local REPEAT = { 0.05, 0.38, 0.17 }
local GOLD = { 0.90, 0.78, 0.42 }
local CREAM = { 0.95, 0.90, 0.77 }

-- Medidas (ruleta de 300 px; las casillas van del 64 % al 90 % del radio)
local SIZE = 300
local R = SIZE / 2
local R_NUM, R_TRACK, R_BALL_END = 117, 141, 102

local frame, spinning, lastLaunch = nil, false, 0

local function GroupChannel()
    if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end

-- Miembros del grupo, ordenados por nombre (igual para todos)
local function GroupMembers()
    local units = {}
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        for i = 1, GetNumGroupMembers() - 1 do units[#units + 1] = "party" .. i end
    end
    local list, seen = {}, {}
    for _, unit in ipairs(units) do
        local name, surname = UnitName(unit)
        if name and name ~= "" and name ~= UNKNOWNOBJECT then
            name = ns.ShortName(name)
            if not seen[name] then
                seen[name] = true
                local full = (surname and surname ~= "") and (name .. " " .. surname) or ns.FullName(name)
                list[#list + 1] = { name = name, full = full, class = select(2, UnitClass(unit)) }
            end
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    local total = #list
    while #list > #PALETTE do table.remove(list) end -- como mucho 10 colores
    return list, total
end

-- Reparte las 36 casillas: owner[k] = número de jugador, o nil si "se repite".
-- Las casillas sobrantes se reparten por la rueda, no todas juntas.
local function Assign(n)
    local per = math.floor(POCKETS / n)
    local extra = POCKETS - per * n
    local isRepeat = {}
    for j = 0, extra - 1 do isRepeat[math.floor((j + 0.5) * POCKETS / extra)] = true end
    local owner, p = {}, 0
    for k = 0, POCKETS - 1 do
        if not isRepeat[k] then
            owner[k] = p % n + 1
            p = p + 1
        end
    end
    return owner, per, extra
end

-- Círculo de un color (o una textura redonda ya pintada: color = nil)
local function Disc(parent, layer, sub, size, color, alpha, file)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(file or CIRCLE)
    if color then t:SetVertexColor(color[1], color[2], color[3]) end
    t:SetAlpha(alpha or 1)
    t:SetSize(size, size)
    t:SetPoint("CENTER")
    return t
end

local function Font(parent, size, color, layer, font)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(font or "Fonts\\FRIZQT__.TTF", size, "OUTLINE")
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    return fs
end

local function CreateRouletteFrame()
    local f = CreateFrame("Frame", "CalvitosGuildRoulette", UIParent, "BackdropTemplate")
    f:SetWidth(400)
    f:SetPoint("CENTER", 0, 40)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    f:SetBackdropColor(0.078, 0.063, 0.047, 0.97)
    f:SetBackdropBorderColor(0.78, 0.64, 0.29, 1)
    f:Hide()

    f.title = Font(f, 24, GOLD, nil, TITLE_FONT)
    f.title:SetPoint("TOP", 0, -14)
    f.title:SetWidth(350)
    f.title:SetWordWrap(false)
    f.reason = Font(f, 10, { 0.66, 0.59, 0.48 })
    f.reason:SetPoint("TOP", f.title, "BOTTOM", 0, -3)

    -- La rueda, de fuera a dentro: oro, madera, pista, casillas, aro, tapete, estrella, centro
    local w = CreateFrame("Frame", nil, f)
    w:SetSize(SIZE, SIZE)
    w:SetPoint("TOP", 0, -64)
    f.wheel = w
    Disc(w, "BACKGROUND", 0, 300, GOLD)
    Disc(w, "BACKGROUND", 1, 292, nil, 1, MEDIA .. "wood")
    Disc(w, "BORDER", 0, 274, { 0.54, 0.42, 0.16 })
    Disc(w, "BORDER", 1, 271, { 0.10, 0.07, 0.04 })
    Disc(w, "ARTWORK", 0, 196, GOLD)
    Disc(w, "ARTWORK", 1, 190, nil, 1, MEDIA .. "felt")
    local star = Disc(w, "ARTWORK", 2, 124, GOLD, 0.85, MEDIA .. "star")
    star:SetVertexColor(0.78, 0.64, 0.29)
    Disc(w, "OVERLAY", 0, 46, { 0.78, 0.64, 0.29 })
    Disc(w, "OVERLAY", 1, 40, { 0.42, 0.31, 0.11 })
    local c = Font(w, 18, CREAM, "OVERLAY", TITLE_FONT)
    c:SetPoint("CENTER", 0, -1)
    c:SetText("C")

    -- Casillas (un gajo girado y coloreado) y números
    f.pockets, f.nums = {}, {}
    for k = 0, POCKETS - 1 do
        local t = w:CreateTexture(nil, "BORDER", nil, 2)
        t:SetTexture(WEDGE)
        t:SetAllPoints(w)
        f.pockets[k] = t
        local num = Font(w, 10, nil, "ARTWORK")
        num:SetText(ORDER[k + 1])
        f.nums[k] = num
    end

    -- Marcador arriba y bola
    local pointer = w:CreateTexture(nil, "OVERLAY", nil, 3)
    pointer:SetColorTexture(0.90, 0.78, 0.42)
    pointer:SetSize(11, 11)
    pointer:SetPoint("CENTER", 0, R - 2)
    pointer:SetRotation(math.pi / 4)
    f.ball = Disc(w, "OVERLAY", 5, 11, nil, 1, MEDIA .. "ball")

    -- Mientras gira: texto; al final: ficha con el número y el ganador
    f.status = Font(f, 14, { 0.66, 0.59, 0.48 })
    f.status:SetPoint("TOP", w, "BOTTOM", 0, -22)
    f.status:SetWidth(380)
    local box = CreateFrame("Frame", nil, f, "BackdropTemplate")
    box:SetHeight(42)
    box:SetPoint("TOP", w, "BOTTOM", 0, -10)
    box:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    box:SetBackdropColor(0.118, 0.094, 0.067, 1)
    box:SetBackdropBorderColor(0.78, 0.64, 0.29, 1)
    box.chip = Disc(box, "ARTWORK", 0, 30, CREAM)
    box.chip:ClearAllPoints()
    box.chip:SetPoint("LEFT", 12, 0)
    box.num = Font(box, 12, nil, "OVERLAY")
    box.num:SetPoint("CENTER", box.chip)
    box.text = Font(box, 19, GOLD, "OVERLAY", TITLE_FONT)
    box.text:SetPoint("LEFT", box.chip, "RIGHT", 10, 0)
    box:Hide()
    f.box = box

    -- Leyenda
    local lh = Font(f, 10, { 0.78, 0.64, 0.29 })
    lh:SetPoint("TOPLEFT", 22, -430)
    lh:SetText("LEYENDA")
    local lh2 = Font(f, 10, { 0.56, 0.50, 0.41 })
    lh2:SetPoint("TOPRIGHT", -22, -430)
    lh2:SetText("Todos tienen la misma probabilidad")
    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(0.23, 0.18, 0.11)
    line:SetPoint("TOPLEFT", 22, -444)
    line:SetPoint("TOPRIGHT", -22, -444)
    line:SetHeight(1)
    f.legend = {}

    f.footer = Font(f, 10, { 0.49, 0.44, 0.35 })
    f.footer:SetPoint("BOTTOM", 0, 12)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    return f
end

-- Muestra el resultado en la ficha
local function ShowResult(color, number, text)
    local box = frame.box
    box.chip:SetVertexColor(color[1], color[2], color[3])
    box.num:SetText(number)
    box.num:SetTextColor(color.dark and 0.08 or 1, color.dark and 0.06 or 1, color.dark and 0.05 or 1)
    box.text:SetFont(TITLE_FONT, 19, "OUTLINE")
    box.text:SetText(text)
    if box.text:GetStringWidth() > 314 then box.text:SetFont(TITLE_FONT, 15, "OUTLINE") end
    box:SetWidth(math.min(380, box.text:GetStringWidth() + 66))
    frame.status:SetText("")
    box:Show()
end

local function LegendRow(i)
    local row = frame.legend[i]
    if row then return row end
    row = CreateFrame("Frame", nil, frame)
    row:SetSize(170, 22)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.dot = row:CreateTexture(nil, "ARTWORK")
    row.dot:SetTexture(CIRCLE)
    row.dot:SetSize(14, 14)
    row.dot:SetPoint("LEFT", 5, 0)
    row.name = Font(row, 11)
    row.name:SetPoint("LEFT", row.dot, "RIGHT", 7, 0)
    row.name:SetWidth(100)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.count = Font(row, 10, { 0.66, 0.59, 0.48 })
    row.count:SetPoint("RIGHT", -5, 0)
    frame.legend[i] = row
    return row
end

-- Prepara colores, números y leyenda para este grupo
local function Setup(list)
    local n = #list
    local owner, per, extra = Assign(n)
    for k = 0, POCKETS - 1 do
        local c = owner[k] and PALETTE[owner[k]] or REPEAT
        frame.pockets[k]:SetVertexColor(c[1], c[2], c[3])
        frame.pockets[k]:SetAlpha(1)
        frame.nums[k]:SetTextColor(c.dark and 0.08 or 1, c.dark and 0.06 or 1, c.dark and 0.05 or 1)
        frame.nums[k]:SetAlpha(1)
    end

    local entries = {}
    for i, m in ipairs(list) do entries[#entries + 1] = { name = m.full or ns.FullName(m.name), color = PALETTE[i], count = per } end
    if extra > 0 then entries[#entries + 1] = { name = "Se repite", color = REPEAT, count = extra } end
    for i, e in ipairs(entries) do
        local row = LegendRow(i)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", (i - 1) % 2 == 0 and 22 or 208, -450 - math.floor((i - 1) / 2) * 24)
        row.dot:SetVertexColor(e.color[1], e.color[2], e.color[3])
        row.name:SetText(e.name)
        row.name:SetTextColor(CREAM[1], CREAM[2], CREAM[3])
        row.count:SetText(e.count .. " núm.")
        row.bg:SetColorTexture(0, 0, 0, 0)
        row:SetAlpha(1)
        row:Show()
    end
    for i = #entries + 1, #frame.legend do frame.legend[i]:Hide() end
    frame:SetHeight(450 + math.ceil(#entries / 2) * 24 + 32)
    return owner, entries
end

local function Place(region, angle, radius)
    region:ClearAllPoints()
    region:SetPoint("CENTER", frame.wheel, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function DrawWheel(rot)
    for k = 0, POCKETS - 1 do
        local a = TOP - k * SEG + rot
        frame.pockets[k]:SetRotation(a - TOP)
        Place(frame.nums[k], a, R_NUM)
    end
end

local function EaseOut(t, p) return 1 - (1 - t) ^ p end

-- Anima las tiradas (una o varias si cae en "se repite"). La última cae en el ganador.
local function Spin(list, rolls, winnerName, reason, launcher, onDone)
    if not frame then frame = CreateRouletteFrame() end
    local owner, entries = Setup(list)
    local winnerIndex
    for i, m in ipairs(list) do if m.name == winnerName then winnerIndex = i end end
    -- Si mi grupo no coincide del todo con el de quien lanzó, la última tirada
    -- cae en una casilla del ganador para que el resultado sea el mismo.
    if winnerIndex and owner[rolls[#rolls]] ~= winnerIndex then
        for k = 0, POCKETS - 1 do if owner[k] == winnerIndex then rolls[#rolls] = k break end end
    end

    spinning = true
    -- Si se lanzó con una pregunta, la pregunta es el título de la ruleta
    if reason ~= "" then
        frame.title:SetFont(TITLE_FONT, #reason > 30 and 18 or 24, "OUTLINE")
        frame.title:SetText(reason)
        frame.reason:SetText("Casino Calvitos")
    else
        frame.title:SetFont(TITLE_FONT, 26, "OUTLINE")
        frame.title:SetText("CASINO CALVITOS")
        frame.reason:SetText("")
    end
    frame.box:Hide()
    frame.status:SetText("La bola está girando…")
    frame.footer:SetText("Lanzada por " .. launcher .. "  ·  /cg ruleta")
    frame:SetAlpha(1)
    frame:Show()

    local base, roll = 0, 0
    local Next

    local function Finish()
        local k = rolls[#rolls]
        local p = owner[k]
        for j = 0, POCKETS - 1 do
            if owner[j] ~= p then
                frame.pockets[j]:SetAlpha(0.3)
                frame.nums[j]:SetAlpha(0.3)
            end
        end
        for i, row in ipairs(frame.legend) do
            if row:IsShown() then
                local win = i == p
                row:SetAlpha(win and 1 or 0.5)
                if win then
                    row.bg:SetColorTexture(0.165, 0.13, 0.08)
                    row.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
                end
            end
        end
        ShowResult(PALETTE[p] or REPEAT, ORDER[k + 1], "¡Le ha tocado a " .. (entries[p] and entries[p].name or ns.FullName(winnerName)) .. "!")
        PlaySound(888)
        if onDone then onDone() end
        C_Timer.After(HOLD, function()
            spinning = false
            UIFrameFadeOut(frame, 1, 1, 0)
            C_Timer.After(1, function() if not spinning then frame:Hide() end end)
        end)
    end

    Next = function()
        roll = roll + 1
        local target = rolls[roll]
        frame.box:Hide()
        frame.status:SetText(roll > 1 and ("Tirada " .. roll .. ": la bola está girando…") or "La bola está girando…")
        -- La rueda acaba con la casilla elegida arriba; la bola también acaba arriba
        local turn = 4 * TAU + ((target * SEG - base) % TAU)
        local ballTurn = 9 * TAU
        local t, lastPocket, lastTick = 0, nil, 0
        frame:SetScript("OnUpdate", function(self, dt)
            t = t + dt
            local progress = math.min(1, t / DURATION)
            local rot = base + turn * EaseOut(progress, 3)
            DrawWheel(rot)
            local b = TOP + ballTurn * (1 - EaseOut(progress, 2.2))
            local drop = progress < 0.72 and 0 or math.min(1, (progress - 0.72) / 0.2)
            local bounce = (drop > 0 and drop < 1) and math.abs(math.sin(drop * math.pi * 3)) * 6 * (1 - drop) or 0
            local r = R_TRACK - (R_TRACK - R_BALL_END) * drop + bounce
            Place(frame.ball, b, r)
            local pocket = math.floor((b - rot) / SEG)
            if pocket ~= lastPocket and GetTime() - lastTick > 0.06 then
                lastPocket, lastTick = pocket, GetTime()
                if progress < 0.97 then PlaySound(856) end
            end
            if progress < 1 then return end
            self:SetScript("OnUpdate", nil)
            base = (base + turn) % TAU
            if roll < #rolls then
                ShowResult(REPEAT, ORDER[target + 1], "¡Casilla verde! Se repite…")
                PlaySound(847)
                C_Timer.After(REPEAT_PAUSE, Next)
            else
                Finish()
            end
        end)
    end

    DrawWheel(0)
    Next()
end

-- Tiradas hasta caer en un jugador (como mucho MAX_ROLLS)
local function Roll(owner)
    local rolls = {}
    repeat
        rolls[#rolls + 1] = math.random(POCKETS) - 1
    until owner[rolls[#rolls]] or #rolls >= MAX_ROLLS
    if not owner[rolls[#rolls]] then
        local valid = {}
        for k = 0, POCKETS - 1 do if owner[k] then valid[#valid + 1] = k end end
        rolls[#rolls] = valid[math.random(#valid)]
    end
    return rolls
end

local function Launch(list, reason, launcher, channel)
    local owner = Assign(#list)
    local rolls = Roll(owner)
    local won = list[owner[rolls[#rolls]]]
    local winner, shown = won.name, won.full or ns.FullName(won.name)
    if channel then
        C_ChatInfo.SendAddonMessage(ns.PREFIX, ("U|%s|%s|%s"):format(table.concat(rolls, ","), winner, reason), channel)
    end
    Spin(list, rolls, winner, reason, ns.FullName(launcher), channel and function()
        local text = reason ~= "" and ("[Ruleta] %s → ¡%s!"):format(reason, shown)
            or ("[Ruleta] ¡Le ha tocado a %s!"):format(shown)
        SendChatMessage(text, channel)
    end)
end

-- /cg ruleta [motivo]
function ns.Roulette(reason)
    reason = reason or ""
    if spinning then
        ns.Print("espera a que termine la ruleta anterior.")
        return
    end
    -- /cg ruleta prueba: tirada de demostración solo para ti, sin grupo
    if strlower(reason) == "prueba" then
        local _, class = UnitClass("player")
        local list = { { name = ns.ShortName(UnitName("player")), class = class } }
        for _, d in ipairs({ "Thrall", "Jaina", "Uther", "Valeera" }) do list[#list + 1] = { name = d } end
        table.sort(list, function(a, b) return a.name < b.name end)
        Launch(list, "¿A quién le tocará el cofre?", "ti (prueba)")
        return
    end
    local channel = GroupChannel()
    if not channel then
        ns.Print("tienes que estar en un grupo para usar la ruleta.")
        return
    end
    local list, total = GroupMembers()
    if #list < 2 then
        ns.Print("hacen falta al menos 2 personas en el grupo.")
        return
    end
    if total > #list then
        ns.Print(("la ruleta admite %d personas: entran las %d primeras por orden alfabético."):format(#list, #list))
    end
    if GetTime() - lastLaunch < 3 then return end
    lastLaunch = GetTime()
    Launch(list, ns.CleanText(reason, 80), ns.ShortName(UnitName("player")), channel)
end

-- Otro del grupo ha lanzado la ruleta: se ven las mismas tiradas
ns.msgHandlers.U = function(sender, data, channel)
    if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return end
    local rollText, winner, reason = data:match("^([%d,]+)|([^|]+)|(.*)$")
    if not rollText or spinning then return end
    local rolls = {}
    for v in rollText:gmatch("%d+") do
        local k = tonumber(v)
        if k and k >= 0 and k < POCKETS then rolls[#rolls + 1] = k end
    end
    if #rolls == 0 then return end
    Spin(GroupMembers(), rolls, winner, reason or "", ns.FullName(sender))
end
