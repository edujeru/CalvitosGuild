-- Tablón de encargos: alguien pide algo de una profesión y a los que la
-- tienen les llega un aviso. Pueden responder "Yo te lo hago".
--
-- Cada encargo es de su autor: solo él lo publica, lo vuelve a enviar al
-- conectarse y lo cierra. Las ofertas las envía cada uno y las reenvía si
-- ve que el autor aún no las tiene (por si estaba desconectado).
--
-- Al cerrarse, el encargo pasa al histórico (30 días): entregado (con quién
-- lo hizo), cancelado o caducado. El autor y quien lo hizo lo reenvían al
-- conectarse, para que les llegue también a los que estaban desconectados.
local _, ns = ...

local PREFIX = "CalvitosGuild"
local MAX_TEXT = 100
local MAX_OPEN = 5
local EXPIRE = 14 * 24 * 3600
local HISTORY_KEEP = 30 * 24 * 3600
local ICON_OFFER = "Interface\\Icons\\INV_Misc_Coin_01"
local GREEN = { 0.45, 0.85, 0.45 }

local function Me() return ns.ShortName(UnitName("player")) end
local function DB() return CalvitosGuildDB.orders end
local function Done() return CalvitosGuildDB.ordersDone end
local function History() return CalvitosGuildDB.orderHistory end
local function Key(author, id) return author .. "#" .. id end

local function Split(s)
    local t = {}
    for name in (s or ""):gmatch("[^,]+") do t[#t + 1] = name end
    return t
end

-- Quiénes lo entregaron según la marca de "ya entregado" (antes era solo la hora)
local function DoneBy(d)
    return type(d) == "table" and Split(d.by) or {}
end

-- Formato: id~prof~abierto~texto~oferta1,oferta2
local function Encode(o)
    local offers = {}
    for name in pairs(o.offers) do offers[#offers + 1] = name end
    return table.concat({ o.id, o.prof, o.open and 1 or 0, o.text, table.concat(offers, ",") }, "~")
end

local function Publish(o)
    ns.SendData("O", Encode(o))
end

local function SendOffer(o)
    ns.SendData("X", o.author .. "~" .. o.id)
end

-- Quien se hizo cargo avisa de que ya lo ha enviado (cierra el encargo)
local function SendDone(author, id, resolvers)
    ns.SendData("Z", ("%s~%d~%s"):format(author, id, table.concat(resolvers, ",")))
end

-- Histórico. Estados: d = entregado, c = cancelado, e = caducado
-- Formato: autor~id~prof~estado~cerrado~quien1,quien2~texto
local function EncodeHistory(h)
    return table.concat({ h.author, h.id, h.prof, h.status, h.closed, table.concat(h.resolvers, ","), h.text }, "~")
end

local function PublishHistory(h)
    ns.SendData("H", EncodeHistory(h))
end

local function Record(o, status, resolvers, closed, src)
    local h = {
        author = o.author, id = o.id, prof = o.prof or "Any", text = o.text or "",
        status = status, resolvers = resolvers or {}, closed = closed or time(), src = src or Me(),
    }
    History()[Key(o.author, o.id)] = h
    return h
end

local function Changed()
    if ns.RefreshWindow then ns.RefreshWindow() end
end

local function Purge()
    local now, me = time(), Me()
    for key, o in pairs(DB()) do
        if Done()[key] or History()[key] or not o.open then
            DB()[key] = nil
        elseif now - o.id > EXPIRE then
            -- Mis encargos caducados pasan al histórico
            if o.author == me then PublishHistory(Record(o, "e", {}, o.id + EXPIRE)) end
            DB()[key] = nil
        end
    end
    for key, d in pairs(Done()) do
        local t = type(d) == "table" and d.t or d
        if now - (t or 0) > EXPIRE then Done()[key] = nil end
    end
    for key, h in pairs(History()) do
        if now - h.closed > HISTORY_KEEP then History()[key] = nil end
    end
end

-- Encargos abiertos, ordenados del más nuevo al más viejo
function ns.GetOrders()
    Purge()
    local list = {}
    for _, o in pairs(DB()) do list[#list + 1] = o end
    table.sort(list, function(a, b) return a.id > b.id end)
    return list
end

-- Histórico de los últimos 30 días, del cierre más reciente al más viejo.
-- onlyMine: solo los que pedí o hice yo.
function ns.GetOrderHistory(onlyMine)
    Purge()
    local me, list = Me(), {}
    for _, h in pairs(History()) do
        if not onlyMine or h.author == me or tContains(h.resolvers, me) then list[#list + 1] = h end
    end
    table.sort(list, function(a, b) return a.closed > b.closed end)
    return list
end

-- Encargos entregados por cada persona en los últimos 30 días (para el ranking)
function ns.OrderCraftCounts()
    Purge()
    local counts = {}
    for _, h in pairs(History()) do
        if h.status == "d" then
            for _, name in ipairs(h.resolvers) do counts[name] = (counts[name] or 0) + 1 end
        end
    end
    return counts
end

-- ¿Este encargo es para mí? (tengo esa profesión, o vale cualquiera)
function ns.OrderIsForMe(o)
    if o.prof == "Any" then return true end
    return ns.ProfAbbrs(Me())[o.prof] ~= nil
end

function ns.CreateOrder(prof, text)
    text = ns.CleanText(text, MAX_TEXT, "~")
    if text == "" then
        ns.Print("escribe qué necesitas.")
        return false
    end
    if not IsInGuild() then
        ns.Print("no estás en una hermandad.")
        return false
    end
    local me, open = Me(), 0
    for _, o in pairs(DB()) do if o.author == me and o.open then open = open + 1 end end
    if open >= MAX_OPEN then
        ns.Print(("ya tienes %d encargos abiertos. Cierra alguno antes."):format(MAX_OPEN))
        return false
    end
    local id = time()
    while DB()[Key(me, id)] or History()[Key(me, id)] do id = id + 1 end
    local o = { author = me, id = id, prof = prof or "Any", text = text, open = true, offers = {} }
    DB()[Key(me, id)] = o
    Publish(o)
    ns.Print(("encargo publicado (%s): %s"):format(ns.ProfName(o.prof), text))
    Changed()
    return true
end

-- Cierra un encargo.
--  - El autor dice quiénes se lo hicieron (resolvers); si no hay nadie, queda cancelado.
--  - Quien se ofreció lo marca como enviado por él.
function ns.CloseOrder(o, resolvers)
    local me = Me()
    local key = Key(o.author, o.id)
    local h
    if o.author == me then
        resolvers = resolvers or {}
        o.open = false
        Publish(o)
        h = Record(o, #resolvers > 0 and "d" or "c", resolvers)
        ns.Print(#resolvers > 0 and ("encargo entregado por %s."):format(table.concat(resolvers, ", "))
            or "encargo cancelado.")
    elseif o.offers[me] then
        resolvers = { me }
        Done()[key] = { t = time(), by = me }
        SendDone(o.author, o.id, resolvers)
        h = Record(o, "d", resolvers)
        ns.Print(("encargo de %s marcado como enviado."):format(o.author))
    else
        return
    end
    PublishHistory(h)
    DB()[key] = nil
    Changed()
end

function ns.OfferOrder(o)
    local me = Me()
    if o.author == me or o.offers[me] then return end
    o.offers[me] = time()
    SendOffer(o)
    -- Susurro al autor si está conectado, para que se entere aunque no mire el tablón
    local m = ns.RosterMap()[o.author]
    if m and m.online then
        SendChatMessage(("[Encargos] ¡Puedo hacerte tu encargo! (%s: %s)"):format(ns.ProfName(o.prof), o.text), "WHISPER", nil, o.author)
    end
    ns.Print(("le has dicho a %s que puedes hacerle el encargo."):format(o.author))
    Changed()
end

-- Reenvía mis encargos abiertos y el histórico que me toca (el que pedí o
-- el que entregué yo primero), al entrar o cuando alguien pide sincronizar.
local lastBroadcast = 0
local function BroadcastMine()
    if GetTime() - lastBroadcast < 20 then return end
    lastBroadcast = GetTime()
    Purge()
    local me, delay = Me(), 0
    for _, o in pairs(DB()) do
        if o.author == me and o.open then
            C_Timer.After(delay, function() Publish(o) end)
            delay = delay + 1
        end
    end
    for _, h in pairs(History()) do
        if h.author == me or h.resolvers[1] == me then
            C_Timer.After(delay, function() PublishHistory(h) end)
            delay = delay + 1
        end
    end
end

local function Alert(o)
    if not CalvitosGuildDB.orderAlerts or not ns.OrderIsForMe(o) then return end
    ns.Banner({
        title = ("Nuevo encargo de %s"):format(o.author),
        text = ("%s: %s"):format(ns.ProfName(o.prof), o.text),
        icon = ns.ProfIcon(o.prof), sound = 8959,
    })
    ns.Print(("|cffffd100nuevo encargo|r de %s (%s): %s  —  /cg encargos para verlo"):format(o.author, ns.ProfName(o.prof), o.text))
end

-- Llega un encargo (nuevo, actualizado o cerrado) de su autor
ns.dataHandlers.O = function(sender, data)
    local id, prof, open, text, offers = data:match("^(%d+)~(%a+)~(%d)~([^~]*)~?(.*)$")
    if not id then return end
    id = tonumber(id)
    local key = Key(sender, id)
    if open == "0" then
        DB()[key] = nil
        Changed()
        return
    end
    if time() - id > EXPIRE then return end
    -- Ya está cerrado: si el autor lo vuelve a publicar es que no se enteró
    local d, h = Done()[key], History()[key]
    if d or h then
        if h and h.status == "d" then SendDone(sender, id, h.resolvers)
        elseif d then SendDone(sender, id, DoneBy(d)) end
        return
    end
    local o = DB()[key]
    local isNew = not o
    if isNew then
        o = { author = sender, id = id, offers = {} }
        DB()[key] = o
    end
    o.prof, o.text, o.open = prof, text, true
    local known = {}
    for name in (offers or ""):gmatch("[^,]+") do
        known[name] = true
        o.offers[name] = o.offers[name] or time()
    end
    -- Si yo ofrecí y el autor no lo sabe, se lo vuelvo a decir
    local me = Me()
    if o.offers[me] and not known[me] then SendOffer(o) end
    if isNew then Alert(o) end
    Changed()
end

-- Alguien se ofrece a hacer un encargo
ns.dataHandlers.X = function(sender, data)
    local author, id = data:match("^([^~]+)~(%d+)$")
    if not author then return end
    local o = DB()[Key(author, tonumber(id))]
    if not o or o.offers[sender] then return end
    o.offers[sender] = time()
    if author == Me() then
        ns.Banner({
            title = ("¡%s puede hacerte el encargo!"):format(sender),
            text = ("%s: %s"):format(ns.ProfName(o.prof), o.text),
            icon = ICON_OFFER, color = GREEN, sound = 888,
        })
        ns.Print(("%s puede hacerte el encargo «%s». Susúrrale para quedar."):format(sender, o.text))
        Publish(o) -- para que todos vean la oferta
    end
    Changed()
end

-- Quien se hizo cargo lo ha enviado: el encargo se cierra para todos
ns.dataHandlers.Z = function(sender, data)
    local author, id, by = data:match("^([^~]+)~(%d+)~?(.*)$")
    if not author then return end
    id = tonumber(id)
    if time() - id > EXPIRE then return end
    local key = Key(author, id)
    local resolvers = Split(by)
    if #resolvers == 0 then resolvers = { sender } end
    local o = DB()[key]
    local already = Done()[key]
    Done()[key] = { t = time(), by = table.concat(resolvers, ",") }
    DB()[key] = nil
    if o and not History()[key] then Record(o, "d", resolvers, nil, resolvers[1]) end
    if author == Me() and not already then
        if o then
            ns.Banner({
                title = ("%s ya te ha enviado el encargo"):format(table.concat(resolvers, ", ")),
                text = ("%s: %s  ·  Mira tu correo"):format(ns.ProfName(o.prof), o.text),
                icon = ICON_OFFER, color = GREEN, sound = 888,
            })
        end
        ns.Print(("%s ha marcado tu encargo como enviado. Mira tu correo."):format(table.concat(resolvers, ", ")))
        Publish({ id = id, prof = o and o.prof or "Any", open = false, text = "", offers = {} })
        if History()[key] then PublishHistory(History()[key]) end
    end
    Changed()
end

-- Llega una entrada del histórico (del autor o de quien lo entregó)
ns.dataHandlers.H = function(sender, data)
    local author, id, prof, status, closed, by, text =
        data:match("^([^~]+)~(%d+)~(%a+)~(%a)~(%d+)~([^~]*)~(.*)$")
    if not author then return end
    id, closed = tonumber(id), tonumber(closed)
    if time() - closed > HISTORY_KEEP then return end
    local resolvers = Split(by)
    -- Solo cuentan el autor o alguien que lo entregó
    if sender ~= author and not tContains(resolvers, sender) then return end
    local key = Key(author, id)
    local old = History()[key]
    -- Lo que diga el autor manda sobre lo que diga otro
    if old and old.src == author and sender ~= author then return end
    History()[key] = {
        author = author, id = id, prof = prof, text = text, status = status,
        resolvers = resolvers, closed = closed, src = sender,
    }
    DB()[key] = nil
    Changed()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(self, event, prefix, msg, channel, sender)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(10, BroadcastMine)
    elseif prefix == PREFIX and channel == "GUILD" and msg == "Q" then
        if ns.ShortName(sender) ~= Me() then BroadcastMine() end
    end
end)
