-- Aviso genérico en pantalla (caídas, encargos...). Se muestran de uno en uno.
local _, ns = ...

local FONT = "Fonts\\FRIZQT__.TTF"
local HOLD = 4

-- Quita códigos de color/enlaces y separadores, y recorta sin romper tildes
function ns.CleanText(text, maxLen, strip)
    text = (text or ""):gsub("|", ""):gsub("[\r\n]", " ")
    if strip then text = text:gsub(strip, "") end
    text = strtrim(text)
    if maxLen and #text > maxLen then
        text = text:sub(1, maxLen):gsub("[\192-\255][\128-\191]*$", "")
    end
    return text
end

local queue, showing, banner = {}, false, nil

local function Create()
    local f = CreateFrame("Frame", "CalvitosGuildBanner", UIParent)
    f:SetFrameStrata("HIGH")
    f:SetSize(760, 70)
    f:SetPoint("TOP", 0, -260)
    f:EnableMouse(false)
    f:Hide()

    f.band = f:CreateTexture(nil, "BACKGROUND")
    f.band:SetColorTexture(0, 0, 0, 0.6)
    f.band:SetAllPoints()
    f.lines = {}
    for _, side in ipairs({ "TOP", "BOTTOM" }) do
        local line = f:CreateTexture(nil, "BORDER")
        line:SetPoint(side .. "LEFT")
        line:SetPoint(side .. "RIGHT")
        line:SetHeight(2)
        f.lines[#f.lines + 1] = line
    end

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(44, 44)
    f.icon:SetPoint("LEFT", 16, 0)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    f.title = f:CreateFontString(nil, "OVERLAY")
    f.title:SetFont(FONT, 20, "OUTLINE")
    f.title:SetPoint("TOP", 20, -12)
    f.title:SetWidth(660)
    f.title:SetWordWrap(false)

    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(FONT, 14, "OUTLINE")
    f.text:SetPoint("TOP", f.title, "BOTTOM", 0, -6)
    f.text:SetWidth(660)
    f.text:SetWordWrap(false)
    f.text:SetTextColor(0.95, 0.90, 0.77)

    local anim = f:CreateAnimationGroup()
    local fadeIn = anim:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.25)
    fadeIn:SetOrder(1)
    local fadeOut = anim:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0)
    fadeOut:SetDuration(0.8)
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
        banner = Create()
        banner.anim:SetScript("OnFinished", ShowNext)
    end
    local c = item.color or { 1, 0.82, 0.2 }
    for _, line in ipairs(banner.lines) do line:SetColorTexture(c[1], c[2], c[3], 0.85) end
    banner.title:SetText(item.title)
    banner.title:SetTextColor(c[1], c[2], c[3])
    banner.text:SetText(item.text or "")
    banner.icon:SetTexture(item.icon)
    banner.icon:SetShown(item.icon ~= nil)
    banner:SetAlpha(1)
    banner:Show()
    banner.anim:Stop()
    banner.anim:Play()
    if item.sound then PlaySound(item.sound) end
end

-- ns.Banner{ title=, text=, icon=, color={r,g,b}, sound= }
function ns.Banner(item)
    queue[#queue + 1] = item
    if not showing then ShowNext() end
end
