-- Frases de entrada: cada jugador elige la suya con /cg entrada <frase>.
-- Al entrar al juego se envía a la hermandad y a todos los que tienen
-- el addon les aparece en pantalla.
local _, ns = ...

local MAX_LEN = 120
local FONT = "Fonts\\FRIZQT__.TTF"
local GOLD = { 1, 0.82, 0.2 }
local HOLD = 4

local queue, showing = {}, false
local banner

-- Quita códigos de color/enlaces y recorta sin romper tildes
local function Clean(text)
    text = (text or ""):gsub("|", ""):gsub("[\r\n]", " ")
    text = strtrim(text)
    if #text > MAX_LEN then
        text = text:sub(1, MAX_LEN):gsub("[\192-\255][\128-\191]*$", "")
    end
    return text
end

local function CreateBanner()
    local f = CreateFrame("Frame", "CalvitosGuildEntrance", UIParent)
    f:SetFrameStrata("HIGH")
    f:SetSize(1000, 96)
    f:SetPoint("TOP", 0, -150)
    f:EnableMouse(false)
    f:Hide()

    local band = f:CreateTexture(nil, "BACKGROUND")
    band:SetColorTexture(0, 0, 0, 0.6)
    band:SetAllPoints()
    for _, side in ipairs({ "TOP", "BOTTOM" }) do
        local line = f:CreateTexture(nil, "BORDER")
        line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.85)
        line:SetPoint(side .. "LEFT")
        line:SetPoint(side .. "RIGHT")
        line:SetHeight(2)
    end

    f.name = f:CreateFontString(nil, "OVERLAY")
    f.name:SetFont(FONT, 17, "OUTLINE")
    f.name:SetPoint("TOP", 0, -14)

    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(FONT, 26, "OUTLINE")
    f.text:SetPoint("TOP", f.name, "BOTTOM", 0, -8)
    f.text:SetWidth(960)
    f.text:SetWordWrap(true)
    f.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    f.text:SetShadowOffset(2, -2)

    local anim = f:CreateAnimationGroup()
    local fadeIn = anim:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.3)
    fadeIn:SetOrder(1)
    local fadeOut = anim:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0)
    fadeOut:SetDuration(1)
    fadeOut:SetStartDelay(HOLD)
    fadeOut:SetOrder(2)
    f.anim = anim
    return f
end

local function ShowNext()
    local item = table.remove(queue, 1)
    if not item then
        showing = false
        if banner then banner:Hide() end
        return
    end
    showing = true
    if not banner then
        banner = CreateBanner()
        banner.anim:SetScript("OnFinished", ShowNext)
    end

    local m = ns.RosterMap and ns.RosterMap()[item.name]
    local r, g, b = 1, 1, 1
    if m and m.class and RAID_CLASS_COLORS[m.class] then
        local c = RAID_CLASS_COLORS[m.class]
        r, g, b = c.r, c.g, c.b
    end
    banner.name:SetText(item.name .. " se ha conectado")
    banner.name:SetTextColor(r, g, b)
    banner.text:SetText("«" .. item.text .. "»")
    banner:SetAlpha(1)
    banner:Show()
    banner.anim:Stop()
    banner.anim:Play()
    PlaySound(8959)
    ns.Print(("|cff%02x%02x%02x%s|r: «%s»"):format(math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), item.name, item.text))
end

function ns.ShowEntrance(name, text)
    text = Clean(text)
    if text == "" then return end
    queue[#queue + 1] = { name = name, text = text }
    if not showing then ShowNext() end
end

-- Llega la frase de otro jugador
ns.dataHandlers.E = function(sender, data)
    if CalvitosGuildDB.entranceAlerts then ns.ShowEntrance(sender, data) end
end

-- /cg entrada [frase | borrar | probar]
function ns.SetEntrance(raw)
    local me = UnitName("player")
    local current = CalvitosGuildDB.myEntrance[me]
    local lower = strlower(raw or "")
    if lower == "" then
        if current then
            ns.Print("tu frase de entrada es: «" .. current .. "»")
        else
            ns.Print("aún no tienes frase de entrada.")
        end
        print("  /cg entrada <frase> - elegir tu frase")
        print("  /cg entrada probar - verla como la verán los demás")
        print("  /cg entrada borrar - quitarla")
    elseif lower == "borrar" then
        CalvitosGuildDB.myEntrance[me] = nil
        ns.Print("frase de entrada borrada.")
    elseif lower == "probar" then
        if current then ns.ShowEntrance(me, current) else ns.Print("aún no tienes frase de entrada.") end
    else
        local text = Clean(raw)
        CalvitosGuildDB.myEntrance[me] = text
        ns.Print("frase guardada. Así la verán los demás cuando entres:")
        ns.ShowEntrance(me, text)
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, _, isInitialLogin)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    if not isInitialLogin then return end
    -- Al entrar al juego (no en /reload), envía tu frase a la hermandad
    C_Timer.After(6, function()
        local text = CalvitosGuildDB.myEntrance[UnitName("player")]
        if text and text ~= "" then ns.SendData("E", text) end
    end)
end)
