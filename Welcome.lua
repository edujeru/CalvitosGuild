-- Mensaje gigante al entrar al juego: "DISFRUTA DEL CAMINO"
local _, ns = ...

local TEXT = "DISFRUTA DEL CAMINO"
local SUBTEXT = "Hermandad Calvitos"
local FONT = "Fonts\\FRIZQT__.TTF"
local GOLD = { 1, 0.82, 0.2 }
local HOLD = 5 -- segundos que se queda en pantalla

local banner

local function CreateBanner()
    local f = CreateFrame("Frame", "CalvitosGuildWelcome", UIParent)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetAllPoints(UIParent)
    f:EnableMouse(false)
    f:Hide()

    -- Banda oscura que cruza toda la pantalla
    local band = f:CreateTexture(nil, "BACKGROUND")
    band:SetColorTexture(0, 0, 0, 0.65)
    band:SetPoint("LEFT", UIParent, "LEFT")
    band:SetPoint("RIGHT", UIParent, "RIGHT")
    band:SetPoint("CENTER", 0, 80)
    band:SetHeight(190)

    -- Líneas doradas arriba y abajo
    for _, side in ipairs({ "TOP", "BOTTOM" }) do
        local line = f:CreateTexture(nil, "BORDER")
        line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.9)
        line:SetPoint(side .. "LEFT", band, side .. "LEFT")
        line:SetPoint(side .. "RIGHT", band, side .. "RIGHT")
        line:SetHeight(3)
    end

    -- Contenedor del texto (es lo que se anima con zoom)
    local holder = CreateFrame("Frame", nil, f)
    holder:SetSize(1400, 190)
    holder:SetPoint("CENTER", band)

    local title = holder:CreateFontString(nil, "OVERLAY")
    title:SetFont(FONT, 76, "THICKOUTLINE")
    title:SetPoint("CENTER", 0, 18)
    title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    title:SetShadowColor(0, 0, 0, 1)
    title:SetShadowOffset(4, -4)
    title:SetText(TEXT)

    local sub = holder:CreateFontString(nil, "OVERLAY")
    sub:SetFont(FONT, 22, "OUTLINE")
    sub:SetPoint("TOP", title, "BOTTOM", 0, -12)
    sub:SetTextColor(0.95, 0.90, 0.77)
    sub:SetText(SUBTEXT)

    -- Animación: aparece de golpe con zoom, se queda y se desvanece
    local intro = holder:CreateAnimationGroup()
    local zoom = intro:CreateAnimation("Scale")
    if zoom.SetScaleFrom then
        zoom:SetScaleFrom(1.6, 1.6)
        zoom:SetScaleTo(1, 1)
    end
    zoom:SetDuration(0.45)
    zoom:SetSmoothing("OUT")

    local show = f:CreateAnimationGroup()
    local fadeIn = show:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.35)
    fadeIn:SetOrder(1)
    local fadeOut = show:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0)
    fadeOut:SetDuration(1.5)
    fadeOut:SetStartDelay(HOLD)
    fadeOut:SetOrder(2)
    show:SetScript("OnFinished", function() f:Hide() end)

    f.Play = function()
        f:SetAlpha(1)
        f:Show()
        show:Stop()
        intro:Stop()
        show:Play()
        intro:Play()
    end
    return f
end

function ns.ShowWelcome()
    if not banner then banner = CreateBanner() end
    banner.Play()
    PlaySound(8959) -- sonido de aviso de banda
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, _, isInitialLogin, isReloadingUi)
    -- Al entrar al juego y al hacer /reload (no al cambiar de zona)
    if isInitialLogin or isReloadingUi then
        -- Un pequeño retraso para que la pantalla de carga haya desaparecido
        C_Timer.After(1.5, ns.ShowWelcome)
    end
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
end)
