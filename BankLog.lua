-- PRUEBA: ¿deja el cliente leer el registro del banco de la hermandad?
-- /cg bancolog con el banco abierto: pide el registro de cada pestaña y del
-- dinero, y escribe en el chat cuántos movimientos devuelve y los primeros.
local _, ns = ...

local armed
local ev = CreateFrame("Frame")

local function P(text) print("|cffffd100[CG banco]|r " .. text) end

local function Dump(tab)
    if tab > (MAX_GUILDBANK_TABS or 8) then
        local n = GetNumGuildBankMoneyTransactions and GetNumGuildBankMoneyTransactions() or 0
        P(("Dinero: %d movimientos"):format(n))
        for i = 1, math.min(n, 3) do
            P("   " .. table.concat({ tostringall(GetGuildBankMoneyTransaction(i)) }, " | "))
        end
        return
    end
    local n = GetNumGuildBankTransactions and GetNumGuildBankTransactions(tab) or 0
    local tabName = GetGuildBankTabInfo and GetGuildBankTabInfo(tab) or "?"
    P(("Pestaña %d (%s): %d movimientos"):format(tab, tostring(tabName), n))
    for i = 1, math.min(n, 3) do
        P("   " .. table.concat({ tostringall(GetGuildBankTransaction(tab, i)) }, " | "))
    end
end

function ns.BankLogTest()
    if not (QueryGuildBankLog and GetNumGuildBankTransactions and GetGuildBankTransaction) then
        P("este cliente no tiene la API del registro del banco.")
        return
    end
    local frame = _G.GuildBankFrame
    if not (frame and frame:IsShown()) then
        P("abre primero el banco de la hermandad (junto al banquero) y repite /cg bancolog.")
        return
    end
    armed = true
    ev:RegisterEvent("GUILDBANKLOG_UPDATE")
    local tabs = GetNumGuildBankTabs and GetNumGuildBankTabs() or 0
    P(("pidiendo el registro de %d pestañas y del dinero..."):format(tabs))
    for tab = 1, tabs + 1 do
        local q = tab <= tabs and tab or (MAX_GUILDBANK_TABS or 8) + 1
        C_Timer.After((tab - 1) * 1.5, function() QueryGuildBankLog(q) end)
    end
    C_Timer.After((tabs + 1) * 1.5 + 2, function()
        armed = false
        ev:UnregisterEvent("GUILDBANKLOG_UPDATE")
        P("fin de la prueba.")
    end)
end

local lastShown = {}
ev:SetScript("OnEvent", function()
    if not armed then return end
    -- El evento no dice qué pestaña es: se vuelca la que se acaba de pedir
    local tabs = GetNumGuildBankTabs and GetNumGuildBankTabs() or 0
    for tab = 1, tabs do
        local n = GetNumGuildBankTransactions(tab) or 0
        if n > 0 and lastShown[tab] ~= n then
            lastShown[tab] = n
            Dump(tab)
        end
    end
    local money = GetNumGuildBankMoneyTransactions and GetNumGuildBankMoneyTransactions() or 0
    if money > 0 and lastShown.money ~= money then
        lastShown.money = money
        Dump((MAX_GUILDBANK_TABS or 8) + 1)
    end
end)
