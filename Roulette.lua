-- Ruleta del grupo: /cg ruleta [motivo]
-- Una ruleta de casino con una casilla por cada miembro del grupo. La rueda
-- gira, la bola da vueltas en sentido contrario y cae en el ganador.
-- Todos los del grupo con el addon ven exactamente la misma tirada, y el
-- resultado se anuncia en el chat del grupo para los que no lo tienen.
local _, ns = ...

local PREFIX = "CalvitosGuild"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local DURATION = 6   -- segundos que dura el giro
local HOLD = 5       -- segundos que se queda el resultado en pantalla
local TAU = math.pi * 2

-- Medidas de la rueda (radios en píxeles)
local R_RIM, R_TRACK, R_POCKET, R_FELT, R_NAME, R_HUB = 150, 138, 116, 96, 70, 22

local RED   = { 0.70, 0.10, 0.10 }
local BLACK = { 0.08, 0.08, 0.08 }
local GREEN = { 0.05, 0.38, 0.17 }
local GOLD  = { 0.90, 0.75, 0.30 }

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
        local name = UnitName(unit)
        if name and name ~= "" and name ~= UNKNOWNOBJECT then
            name = ns.ShortName(name)
            if not seen[name] then
                seen[name] = true
                list[#list + 1] = { name = name, class = select(2, UnitClass(unit)) }
            end
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

local function Colorize(item)
    local c = item.class and RAID_CLASS_COLORS[item.class]
    if not c then return item.name end
    return ("|cff%02x%02x%02x%s|r"):format(math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), item.name)
end

local function Disc(parent, layer, sub, size, color, alpha)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
    t:SetSize(size, size)
    t:SetPoint("CENTER")
    if t.SetMask then t:SetMask(MASK) end
    return t
end

local function CreateRouletteFrame()
    local f = CreateFrame("Frame", "CalvitosGuildRoulette", UIParent, "BackdropTemplate")
    f:SetSize(380, 470)
    f:SetPoint("CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    f:SetBackdropColor(0.06, 0.05, 0.04, 0.96)
    f:SetBackdropBorderColor(0.78, 0.64, 0.29, 1)
    f:Hide()

    f.title = f:CreateFontString(nil, "OVERLAY")
    f.title:SetFont("Fonts\\FRIZQT__.TTF", 20, "OUTLINE")
    f.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    f.title:SetPoint("TOP", 0, -12)
    f.title:SetText("CASINO CALVITOS")
    f.reason = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.reason:SetPoint("TOP", f.title, "BOTTOM", 0, -4)
    f.reason:SetWidth(350)
    f.reason:SetWordWrap(false)

    -- La rueda: madera, pista de la bola, casillas, tapete y centro
    local wheel = CreateFrame("Frame", nil, f)
    wheel:SetSize(R_RIM * 2, R_RIM * 2)
    wheel:SetPoint("TOP", 0, -64)
    f.wheel = wheel
    Disc(wheel, "BACKGROUND", 0, R_RIM * 2 + 6, GOLD)
    Disc(wheel, "BACKGROUND", 1, R_RIM * 2, { 0.32, 0.18, 0.08 })
    Disc(wheel, "BORDER", 0, R_TRACK * 2, { 0.14, 0.09, 0.05 })
    Disc(wheel, "BORDER", 1, (R_POCKET + 14) * 2, GOLD, 0.6)
    Disc(wheel, "BORDER", 2, (R_POCKET + 13) * 2, { 0.10, 0.07, 0.04 })
    Disc(wheel, "ARTWORK", 0, R_FELT * 2, GREEN)
    Disc(wheel, "ARTWORK", 1, R_HUB * 2 + 4, GOLD)
    Disc(wheel, "ARTWORK", 2, R_HUB * 2, { 0.55, 0.42, 0.15 })
    local logo = wheel:CreateTexture(nil, "ARTWORK", nil, 3)
    logo:SetSize(R_HUB * 2 - 6, R_HUB * 2 - 6)
    logo:SetPoint("CENTER")
    logo:SetTexture(ns.LOGO)
    if logo.SetMask then logo:SetMask(MASK) end

    -- Marcador arriba: donde cae la bola ganadora
    local pointer = wheel:CreateTexture(nil, "OVERLAY", nil, 2)
    pointer:SetColorTexture(GOLD[1], GOLD[2], GOLD[3])
    pointer:SetSize(14, 14)
    pointer:SetPoint("CENTER", 0, R_RIM + 2)
    pointer:SetRotation(math.pi / 4)

    -- La bola
    f.ball = Disc(wheel, "OVERLAY", 5, 11, { 0.97, 0.97, 0.95 })
    f.ballShine = Disc(wheel, "OVERLAY", 6, 4, { 1, 1, 1 })

    f.pockets, f.names = {}, {}

    f.result = f:CreateFontString(nil, "OVERLAY")
    f.result:SetFont("Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
    f.result:SetPoint("BOTTOM", 0, 44)
    f.result:SetWidth(350)
    f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.sub:SetPoint("BOTTOM", 0, 20)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    return f
end

-- Prepara una casilla y un nombre por jugador
local function Setup(list)
    local n = #list
    local w = frame.wheel
    local chip = math.max(8, math.min(24, TAU * R_POCKET / n * 0.8))
    local fontSize = n <= 6 and 12 or n <= 10 and 10 or 8
    for i = 1, math.max(n, #frame.pockets) do
        local p, label = frame.pockets[i], frame.names[i]
        if i <= n then
            if not p then
                p = w:CreateTexture(nil, "ARTWORK", nil, 4)
                if p.SetMask then p:SetMask(MASK) end
                frame.pockets[i] = p
                label = w:CreateFontString(nil, "OVERLAY")
                frame.names[i] = label
            end
            local color = i % 2 == 1 and RED or BLACK
            if n % 2 == 1 and i == n then color = GREEN end -- impar: la última, verde como el 0
            p:SetColorTexture(color[1], color[2], color[3])
            p:SetSize(chip, chip)
            p.base = color
            label:SetFont("Fonts\\FRIZQT__.TTF", fontSize, "OUTLINE")
            local name = list[i].name
            if n > 10 then name = name:sub(1, 5):gsub("[\192-\255][\128-\191]*$", "") end
            label:SetText(n > 20 and "" or Colorize({ name = name, class = list[i].class }))
            label:SetAlpha(1)
            p:Show(); label:Show()
        elseif p then
            p:Hide(); label:Hide()
        end
    end
end

local function Place(tex, angle, radius)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", frame.wheel, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function EaseOut(t, p) return 1 - (1 - t) ^ p end

-- Lanza la animación. Termina siempre en el ganador.
local function Spin(list, winnerName, reason, launcher, onDone)
    local winner
    for i, item in ipairs(list) do if item.name == winnerName then winner = i end end
    if not winner then
        list[#list + 1] = { name = winnerName }
        winner = #list
    end
    if not frame then frame = CreateRouletteFrame() end
    spinning = true
    local n = #list
    local seg = TAU / n
    Setup(list)
    frame.reason:SetText(reason ~= "" and ("«" .. reason .. "»") or "")
    frame.result:SetText("")
    frame.sub:SetText("Lanzada por " .. launcher)
    frame:SetAlpha(1)
    frame:Show()

    -- La rueda gira hacia un lado y acaba con el ganador arriba; la bola
    -- gira hacia el otro y acaba también arriba, dentro de su casilla.
    local top = math.pi / 2
    local wheelTurn = 4 * TAU + (winner - 1) * seg
    local ballTurn = 9 * TAU
    local t, lastPocket, lastTick = 0, nil, 0

    local function Draw(progress)
        local rot = wheelTurn * EaseOut(progress, 3)
        for i = 1, n do
            local a = top - (i - 1) * seg + rot -- al final, el ganador queda arriba
            Place(frame.pockets[i], a, R_POCKET)
            Place(frame.names[i], a, R_NAME)
        end
        local b = top + ballTurn * (1 - EaseOut(progress, 2.2))
        -- La bola corre por la pista y al final se mete en las casillas
        local drop = progress < 0.72 and 0 or math.min(1, (progress - 0.72) / 0.2)
        local bounce = drop > 0 and drop < 1 and math.abs(math.sin(drop * math.pi * 3)) * 6 * (1 - drop) or 0
        local r = R_TRACK - 6 - (R_TRACK - 6 - R_POCKET) * drop + bounce
        Place(frame.ball, b, r)
        frame.ballShine:ClearAllPoints()
        frame.ballShine:SetPoint("CENTER", frame.wheel, "CENTER", math.cos(b) * r - 2, math.sin(b) * r + 2)
        -- Clic cada vez que la bola pasa por una casilla
        local pocket = math.floor((b - rot) / seg)
        if pocket ~= lastPocket and GetTime() - lastTick > 0.06 then
            lastPocket, lastTick = pocket, GetTime()
            if progress < 0.97 then PlaySound(856) end
        end
    end

    Draw(0)
    frame:SetScript("OnUpdate", function(self, dt)
        t = t + dt
        local progress = math.min(1, t / DURATION)
        Draw(progress)
        if progress < 1 then return end
        self:SetScript("OnUpdate", nil)

        -- Ganador: casilla dorada y el resto apagado
        for i = 1, n do
            if i == winner then
                frame.pockets[i]:SetColorTexture(GOLD[1], GOLD[2], GOLD[3])
            else
                frame.names[i]:SetAlpha(0.3)
            end
        end
        self.result:SetText("¡Le ha tocado a " .. Colorize(list[winner]) .. "!")
        PlaySound(888)
        if onDone then onDone() end
        C_Timer.After(HOLD, function()
            spinning = false
            UIFrameFadeOut(self, 1, 1, 0)
            C_Timer.After(1, function() if not spinning then self:Hide() end end)
        end)
    end)
end

-- /cg ruleta [motivo]
function ns.Roulette(reason)
    local channel = GroupChannel()
    -- /cg ruleta prueba: tirada de demostración solo para ti, sin grupo
    if strlower(reason or "") == "prueba" then
        if spinning then return end
        local _, class = UnitClass("player")
        local list = { { name = ns.ShortName(UnitName("player")), class = class } }
        for _, d in ipairs({ { "Thrall", "SHAMAN" }, { "Jaina", "MAGE" }, { "Uther", "PALADIN" }, { "Valeera", "ROGUE" } }) do
            list[#list + 1] = { name = d[1], class = d[2] }
        end
        table.sort(list, function(a, b) return a.name < b.name end)
        Spin(list, list[math.random(#list)].name, "Tirada de prueba", "ti")
        return
    end
    if not channel then
        ns.Print("tienes que estar en un grupo para usar la ruleta.")
        return
    end
    local list = GroupMembers()
    if #list < 2 then
        ns.Print("hacen falta al menos 2 personas en el grupo.")
        return
    end
    if spinning or GetTime() - lastLaunch < DURATION + 2 then
        ns.Print("espera a que termine la ruleta anterior.")
        return
    end
    lastLaunch = GetTime()
    reason = ns.CleanText(reason, 80)
    local winner = list[math.random(#list)].name
    local me = ns.ShortName(UnitName("player"))
    C_ChatInfo.SendAddonMessage(PREFIX, "R|" .. winner .. "|" .. reason, channel)
    Spin(list, winner, reason, me, function()
        local text = reason ~= "" and ("[Ruleta] %s → ¡le toca a %s!"):format(reason, winner)
            or ("[Ruleta] ¡Le ha tocado a %s!"):format(winner)
        SendChatMessage(text, channel)
    end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, _, prefix, msg, channel, sender)
    if prefix ~= PREFIX then return end
    if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return end
    local winner, reason = msg:match("^R|([^|]+)|(.*)$")
    if not winner then return end
    sender = ns.ShortName(sender)
    if sender == ns.ShortName(UnitName("player")) or spinning then return end
    Spin(GroupMembers(), winner, reason or "", sender)
end)
