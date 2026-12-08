-- Tablón de encargos: alguien pide algo de una profesión y a los que la
-- tienen les llega un aviso. Pueden responder "Yo te lo hago".
--
-- Cada encargo es de su autor: solo él lo publica, lo vuelve a enviar al
-- conectarse y lo cierra. Las ofertas las envía cada uno y las reenvía si
-- ve que el autor aún no las tiene (por si estaba desconectado).
local _, ns = ...

local PREFIX = "CalvitosGuild"
local MAX_TEXT = 100
local MAX_OPEN = 5
local EXPIRE = 14 * 24 * 3600
local ICON_OFFER = "Interface\\Icons\\INV_Misc_Coin_01"
local GREEN = { 0.45, 0.85, 0.45 }

local function Me() return ns.ShortName(UnitName("player")) end
local function DB() return CalvitosGuildDB.orders end
local function Key(author, id) return author .. "#" .. id end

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
local function SendDone(author, id)
    ns.SendData("Z", author .. "~" .. id)
end

local function Done() return CalvitosGuildDB.ordersDone end

local function Changed()
    if ns.RefreshWindow then ns.RefreshWindow() end
end

local function Purge()
    local now = time()
    for key, o in pairs(DB()) do
        if not o.open or now - o.id > EXPIRE or Done()[key] then DB()[key] = nil end
    end
    for key, t in pairs(Done()) do
        if now - t > EXPIRE then Done()[key] = nil end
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
    while DB()[Key(me, id)] do id = id + 1 end
    local o = { author = me, id = id, prof = prof or "Any", text = text, open = true, offers = {} }
    DB()[Key(me, id)] = o
    Publish(o)
    ns.Print(("encargo publicado (%s): %s"):format(ns.ProfName(o.prof), text))
    Changed()
    return true
end

function ns.CloseOrder(o)
    local me = Me()
    local key = Key(o.author, o.id)
    if o.author == me then
        o.open = false
        Publish(o)
    elseif o.offers[me] then
        -- Me hice cargo y ya lo he enviado por correo: lo cierro para todos
        Done()[key] = time()
        SendDone(o.author, o.id)
        ns.Print(("encargo de %s marcado como enviado."):format(o.author))
    else
        return
    end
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

-- Reenvía mis encargos abiertos (al entrar o cuando alguien pide sincronizar)
local lastBroadcast = 0
local function BroadcastMine()
    if GetTime() - lastBroadcast < 20 then return end
    lastBroadcast = GetTime()
    local me, delay = Me(), 0
    for _, o in pairs(DB()) do
        if o.author == me and o.open then
            C_Timer.After(delay, function() Publish(o) end)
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
    -- Ya lo entregaron: si el autor lo vuelve a publicar es que no se enteró
    if Done()[key] then
        SendDone(sender, id)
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
    local author, id = data:match("^([^~]+)~(%d+)$")
    if not author then return end
    id = tonumber(id)
    if time() - id > EXPIRE then return end
    local key = Key(author, id)
    local o = DB()[key]
    -- Solo vale si quien lo dice se había ofrecido (o no conozco el encargo)
    if o and sender ~= author and not o.offers[sender] then return end
    local already = Done()[key]
    Done()[key] = time()
    DB()[key] = nil
    if author == Me() and not already then
        if o then
            ns.Banner({
                title = ("%s ya te ha enviado el encargo"):format(sender),
                text = ("%s: %s  ·  Mira tu correo"):format(ns.ProfName(o.prof), o.text),
                icon = ICON_OFFER, color = GREEN, sound = 888,
            })
        end
        ns.Print(("%s ha marcado tu encargo como enviado. Mira tu correo."):format(sender))
        Publish({ id = id, prof = o and o.prof or "Any", open = false, text = "", offers = {} })
    end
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
