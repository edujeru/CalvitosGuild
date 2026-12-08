-- Ruleta del grupo: /cg ruleta [motivo]
-- Elige al azar a un miembro del grupo. Todos los del grupo que tengan el
-- addon ven la misma ruleta girando, y el resultado se anuncia en el chat
-- del grupo para los que no lo tienen.
local _, ns = ...

local PREFIX = "CalvitosGuild"
local GOLD = { 1, 0.82, 0.2 }
local STEPS = 30
local HOLD = 4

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

local function CreateRouletteFrame()
    local f = CreateFrame("Frame", "CalvitosGuildRoulette", UIParent, "BackdropTemplate")
    f:SetSize(420, 190)
    f:SetPoint("CENTER", 0, 140)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
    f:SetBackdropColor(0.08, 0.07, 0.055, 0.95)
    f:SetBackdropBorderColor(0.78, 0.64, 0.29, 1)
    f:Hide()

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -12)
    f.title:SetText("RULETA")
    f.reason = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.reason:SetPoint("TOP", f.title, "BOTTOM", 0, -4)
    f.reason:SetWidth(390)
    f.reason:SetWordWrap(false)

    -- Ventana de la ruleta: nombre anterior, actual y siguiente
    local slot = f:CreateTexture(nil, "BORDER")
    slot:SetColorTexture(0, 0, 0, 0.55)
    slot:SetPoint("TOPLEFT", 20, -62)
    slot:SetPoint("TOPRIGHT", -20, -62)
    slot:SetHeight(92)
    local mark = f:CreateTexture(nil, "ARTWORK")
    mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.18)
    mark:SetPoint("LEFT", slot, "LEFT", 0, 0)
    mark:SetPoint("RIGHT", slot, "RIGHT", 0, 0)
    mark:SetHeight(36)
    for _, side in ipairs({ "LEFT", "RIGHT" }) do
        local arrow = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        arrow:SetPoint(side, slot, side, side == "LEFT" and 8 or -8, 0)
        arrow:SetText(side == "LEFT" and ">" or "<")
    end

    f.prev = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.prev:SetPoint("CENTER", slot, "CENTER", 0, 30)
    f.prev:SetAlpha(0.35)
    f.cur = f:CreateFontString(nil, "OVERLAY")
    f.cur:SetFont("Fonts\\FRIZQT__.TTF", 24, "OUTLINE")
    f.cur:SetPoint("CENTER", slot, "CENTER")
    f.next = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.next:SetPoint("CENTER", slot, "CENTER", 0, -30)
    f.next:SetAlpha(0.35)

    f.result = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.result:SetPoint("BOTTOM", 0, 12)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    return f
end

local function ShowAt(list, i)
    local n = #list
    local function At(k) return list[((k - 1) % n) + 1] end
    frame.prev:SetText(Colorize(At(i - 1)))
    frame.cur:SetText(Colorize(At(i)))
    frame.next:SetText(Colorize(At(i + 1)))
end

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
    frame.reason:SetText(reason ~= "" and ("«" .. reason .. "»") or ("Lanzada por " .. launcher))
    frame.result:SetText(reason ~= "" and ("Lanzada por " .. launcher) or "")
    frame:SetAlpha(1)
    frame:Show()

    -- Pasos que se van frenando; el último cae en el ganador
    local step, elapsed = 0, 0
    local start = winner - STEPS
    local function Interval(s) return 0.04 + (s / STEPS) ^ 3 * 0.45 end
    ShowAt(list, start)
    frame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed < Interval(step) then return end
        elapsed = 0
        step = step + 1
        ShowAt(list, start + step)
        if step < STEPS then
            PlaySound(856)
            return
        end
        self:SetScript("OnUpdate", nil)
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
    if not channel then
        ns.Print("tienes que estar en un grupo para usar la ruleta.")
        return
    end
    local list = GroupMembers()
    if #list < 2 then
        ns.Print("hacen falta al menos 2 personas en el grupo.")
        return
    end
    if spinning or GetTime() - lastLaunch < 8 then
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
