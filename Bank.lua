-- Registro del banco de la hermandad.
-- El juego solo da los últimos movimientos de cada pestaña, y solo con el banco
-- abierto. Cada vez que alguien con el addon lo abre se leen, se añaden los que
-- no se tenían y se envían a la hermandad (mensaje largo "B").
local _, ns = ...

local MAX_ENTRIES = 1000 -- por tipo; lo más antiguo pasa al acumulado
local SYNC_ENTRIES = 80  -- lo que se reenvía cuando alguien sincroniza

local MONEY_KIND = { deposit = "+", withdraw = "-", repair = "r", withdrawForTab = "-" }
local ITEM_KIND = { deposit = "+", withdraw = "-" }

local open = false
local lastRead -- resumen de la última lectura, para /cg bancolog

local function Now() return (GetServerTime or time)() end

-- Datos de la hermandad actual
function ns.BankData()
    local guild = IsInGuild() and GetGuildInfo("player")
    if not guild then return end
    local data = CalvitosGuildDB.bank[guild]
    if not data then
        data = { money = {}, items = {}, archive = {}, cut = { money = 0, items = 0 } }
        CalvitosGuildDB.bank[guild] = data
    end
    return data
end

---------------------------------------------------------------------------
-- Unir movimientos sin duplicar
-- El juego no da identificador ni hora exacta ("hace 3 h"), así que un
-- movimiento es el mismo si coinciden persona, tipo, cosa, cantidad y la hora
-- aproximada. Cada guardado casa como mucho con uno leído, para que dos
-- ingresos iguales seguidos cuenten como dos.
---------------------------------------------------------------------------
local function Key(e) return e.who .. "|" .. e.k .. "|" .. (e.id or "") .. "|" .. e.n end

local function Tolerance(t)
    -- los de hace más de un mes llegan con la fecha mucho menos precisa
    return (Now() - t > 30 * 86400) and 3 * 86400 or 3900
end

local function Merge(data, kind, incoming)
    local list = data[kind]
    local byKey, used, added = {}, {}, {}
    for _, e in ipairs(list) do
        local key = Key(e)
        byKey[key] = byKey[key] or {}
        table.insert(byKey[key], e)
    end
    for _, e in ipairs(incoming) do
        local best, bestDiff
        for _, old in ipairs(byKey[Key(e)] or {}) do
            local diff = math.abs(old.t - e.t)
            if not used[old] and diff <= Tolerance(e.t) and (not bestDiff or diff < bestDiff) then
                best, bestDiff = old, diff
            end
        end
        if best then
            used[best] = true
            best.link = best.link or e.link
        elseif e.t > data.cut[kind] then
            added[#added + 1] = e
        end
    end
    for _, e in ipairs(added) do list[#list + 1] = e end

    if #added > 0 then
        table.sort(list, function(a, b) return a.t > b.t end)
        while #list > MAX_ENTRIES do
            local old = table.remove(list)
            data.cut[kind] = math.max(data.cut[kind], old.t)
            if kind == "money" then
                local a = data.archive[old.who] or { inc = 0, out = 0 }
                if old.k == "+" then a.inc = a.inc + old.n else a.out = a.out + old.n end
                data.archive[old.who] = a
            end
        end
        if ns.BankChanged then ns.BankChanged() end
    end
    return added
end

---------------------------------------------------------------------------
-- Envío y recepción
---------------------------------------------------------------------------
local function Send(money, items)
    local out = {}
    for _, e in ipairs(money) do out[#out + 1] = ("M,%d,%s,%s,%d"):format(e.t, e.who, e.k, e.n) end
    for _, e in ipairs(items) do out[#out + 1] = ("I,%d,%s,%s,%d,%d"):format(e.t, e.who, e.k, e.id, e.n) end
    if #out > 0 then ns.SendData("B", table.concat(out, ";")) end
end

ns.dataHandlers.B = function(_, payload)
    local data = ns.BankData()
    if not data then return end
    local money, items = {}, {}
    for part in payload:gmatch("[^;]+") do
        local f = { strsplit(",", part) }
        local t, who, k = tonumber(f[2]), f[3], f[4]
        if t and who and k then
            if f[1] == "M" and tonumber(f[5]) then
                money[#money + 1] = { t = t, who = who, k = k, n = tonumber(f[5]) }
            elseif f[1] == "I" and tonumber(f[5]) and tonumber(f[6]) then
                items[#items + 1] = { t = t, who = who, k = k, id = tonumber(f[5]), n = tonumber(f[6]) }
            end
        end
    end
    Merge(data, "money", money)
    Merge(data, "items", items)
end

ns.OnSync(function()
    local data = ns.BankData()
    if not data then return end
    local money, items = {}, {}
    for i = 1, math.min(#data.money, SYNC_ENTRIES) do money[i] = data.money[i] end
    for i = 1, math.min(#data.items, SYNC_ENTRIES) do items[i] = data.items[i] end
    Send(money, items)
end)

---------------------------------------------------------------------------
-- Lectura del registro
---------------------------------------------------------------------------
local function When(year, month, day, hour)
    return Now() - (((year or 0) * 365 + (month or 0) * 30 + (day or 0)) * 24 + (hour or 0)) * 3600
end

local function MoneyTab() return (MAX_GUILDBANK_TABS or 8) + 1 end

local function Query()
    if not (open and QueryGuildBankLog) then return end
    local tabs = GetNumGuildBankTabs and GetNumGuildBankTabs() or 0
    local n = 0
    for tab = 1, tabs do
        if select(3, GetGuildBankTabInfo(tab)) then -- solo las que puedo ver
            C_Timer.After(n * 0.3, function() QueryGuildBankLog(tab) end)
            n = n + 1
        end
    end
    C_Timer.After(n * 0.3, function() QueryGuildBankLog(MoneyTab()) end)
end

-- Lee todas las pestañas a la vez (así dos movimientos iguales cuentan dos)
local function Read()
    local data = ns.BankData()
    if not (data and GetNumGuildBankTransactions) then return end
    local money, items = {}, {}

    local tabs = GetNumGuildBankTabs and GetNumGuildBankTabs() or 0
    for tab = 1, tabs do
        for i = 1, GetNumGuildBankTransactions(tab) or 0 do
            local kind, name, link, count, _, _, year, month, day, hour = GetGuildBankTransaction(tab, i)
            local id = link and tonumber(link:match("item:(%d+)"))
            if ITEM_KIND[kind] and name and id then
                items[#items + 1] = { t = When(year, month, day, hour), who = ns.ShortName(name),
                    k = ITEM_KIND[kind], id = id, n = math.max(count or 1, 1), link = link }
            end
        end
    end
    for i = 1, GetNumGuildBankMoneyTransactions and GetNumGuildBankMoneyTransactions() or 0 do
        local kind, name, amount, year, month, day, hour = GetGuildBankMoneyTransaction(i)
        if MONEY_KIND[kind] and name and amount and amount > 0 then
            money[#money + 1] = { t = When(year, month, day, hour), who = ns.ShortName(name),
                k = MONEY_KIND[kind], n = amount }
        end
    end

    lastRead = ("última lectura: %d movimientos de objetos y %d de dinero"):format(#items, #money)
    data.readAt = Now()
    Send(Merge(data, "money", money), Merge(data, "items", items))
    if ns.BankChanged then ns.BankChanged() end
end

-- Agrupa las llamadas seguidas en una sola
local function Debounce(fn, delay)
    local timer
    return function()
        if timer then timer:Cancel() end
        timer = C_Timer.NewTimer(delay, fn)
    end
end
local ReadSoon = Debounce(Read, 1.5)
local QuerySoon = Debounce(Query, 2)

local function SetOpen(state)
    if state and not open then
        open = true
        C_Timer.After(0.5, Query)
        C_Timer.After(5, Read) -- por si el juego no avisa de que han llegado
    elseif not state then
        open = false
    end
end

local guildBanker = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker
local ev = CreateFrame("Frame")
for _, event in ipairs({ "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
    "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "GUILDBANKLOG_UPDATE", "GUILDBANKBAGSLOTS_CHANGED",
    "GUILDBANK_UPDATE_MONEY" }) do
    pcall(ev.RegisterEvent, ev, event) -- no todos existen en todos los clientes
end
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "GUILDBANKFRAME_OPENED" then
        SetOpen(true)
    elseif event == "GUILDBANKFRAME_CLOSED" then
        SetOpen(false)
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if arg1 == guildBanker then SetOpen(true) end
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if arg1 == guildBanker then SetOpen(false) end
    elseif event == "GUILDBANKLOG_UPDATE" then
        ReadSoon()
    elseif open then
        QuerySoon() -- alguien acaba de meter o sacar algo
    end
end)

-- /cg bancolog: diagnóstico
function ns.BankDiagnose()
    local data = ns.BankData()
    if not data then
        ns.Print("no estás en una hermandad.")
        return
    end
    ns.Print(("banco: %d movimientos de dinero y %d de objetos guardados."):format(#data.money, #data.items))
    ns.Print(lastRead or "en esta sesión aún no se ha leído el banco: ábrelo junto al banquero.")
end
