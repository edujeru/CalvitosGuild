-- Buzón de sugerencias para mejorar el addon.
-- Viajan solo por el canal oculto de la HERMANDAD, así que únicamente las ven
-- los miembros de tu hermandad que tengan el addon. Se guardan por hermandad:
-- si cambias de hermandad, no ves las de la anterior.
--
-- Cada sugerencia es de su autor (la publica y la reenvía al conectarse). Los
-- votos los envía cada uno y los reenvía si el autor no los tiene.
-- Cualquiera de la hermandad puede borrar una sugerencia. Queda una marca de
-- borrada, que reenvían quien la borró y el autor, para que no reaparezca.
local _, ns = ...

local MAX_TEXT = 180
local MAX_OPEN = 10
local RESEND_DELETED = 60 * 24 * 3600

local function Me() return ns.ShortName(UnitName("player")) end
local function Key(author, id) return author .. "#" .. id end

-- Sugerencias de mi hermandad actual (nil si no estoy en una o aún no se sabe)
local function DB()
    local guild = IsInGuild() and GetGuildInfo("player")
    if not guild then return nil end
    CalvitosGuildDB.suggestions[guild] = CalvitosGuildDB.suggestions[guild] or {}
    return CalvitosGuildDB.suggestions[guild]
end

-- Marcas de borradas de mi hermandad
local function Deleted()
    local guild = IsInGuild() and GetGuildInfo("player")
    if not guild then return nil end
    CalvitosGuildDB.suggestionsDeleted[guild] = CalvitosGuildDB.suggestionsDeleted[guild] or {}
    return CalvitosGuildDB.suggestionsDeleted[guild]
end

local function SendDeleted(author, id, by) ns.SendData("R", ("%s~%d~%s"):format(author, id, by)) end

local function Changed()
    if ns.RefreshWindow then ns.RefreshWindow() end
end

-- Formato: id~abierta~texto~votante1,votante2
local function Encode(s)
    local voters = {}
    for name in pairs(s.votes) do voters[#voters + 1] = name end
    return table.concat({ s.id, s.open and 1 or 0, s.text, table.concat(voters, ",") }, "~")
end

local function Publish(s) ns.SendData("S", Encode(s)) end
local function SendVote(s, on) ns.SendData("L", ("%s~%d~%d"):format(s.author, s.id, on and 1 or 0)) end

function ns.GetSuggestions(order)
    local db = DB()
    local list = {}
    if not db then return list end
    for _, s in pairs(db) do list[#list + 1] = s end
    local function Votes(s) local n = 0 for _ in pairs(s.votes) do n = n + 1 end return n end
    for _, s in ipairs(list) do s.count = Votes(s) end
    table.sort(list, function(a, b)
        if order == "top" and a.count ~= b.count then return a.count > b.count end
        return a.id > b.id
    end)
    return list
end

function ns.AddSuggestion(text)
    local db = DB()
    if not db then
        ns.Print("tienes que estar en una hermandad para enviar sugerencias.")
        return false
    end
    text = ns.CleanText(text, MAX_TEXT, "~")
    if #text < 5 then
        ns.Print("escribe tu sugerencia (al menos unas palabras).")
        return false
    end
    local me, open = Me(), 0
    for _, s in pairs(db) do if s.author == me then open = open + 1 end end
    if open >= MAX_OPEN then
        ns.Print(("ya tienes %d sugerencias. Borra alguna antes de añadir otra."):format(MAX_OPEN))
        return false
    end
    local id = time()
    while db[Key(me, id)] do id = id + 1 end
    local s = { author = me, id = id, text = text, open = true, votes = {} }
    db[Key(me, id)] = s
    Publish(s)
    ns.Print("sugerencia enviada a la hermandad. ¡Gracias!")
    Changed()
    return true
end

function ns.DeleteSuggestion(s)
    local db, deleted = DB(), Deleted()
    if not db or not deleted then return end
    local me, key = Me(), Key(s.author, s.id)
    if s.author == me then
        s.open = false
        Publish(s) -- así lo entienden también las versiones antiguas
    end
    deleted[key] = { t = time(), by = me }
    SendDeleted(s.author, s.id, me)
    db[key] = nil
    Changed()
end

function ns.ToggleVote(s)
    local me = Me()
    if s.author == me then return end
    local on = not s.votes[me]
    s.votes[me] = on or nil
    SendVote(s, on)
    Changed()
end

-- Reenvía mis sugerencias (al entrar o cuando alguien pide sincronizar)
local lastBroadcast = 0
local function BroadcastMine()
    local db = DB()
    if not db or GetTime() - lastBroadcast < 20 then return end
    lastBroadcast = GetTime()
    local me, delay = Me(), 0
    for _, s in pairs(db) do
        if s.author == me then
            C_Timer.After(delay, function() Publish(s) end)
            delay = delay + 1
        end
    end
    for key, d in pairs(Deleted()) do
        local author, id = key:match("^(.+)#(%d+)$")
        if (d.by == me or author == me) and time() - d.t < RESEND_DELETED then
            C_Timer.After(delay, function() SendDeleted(author, id, d.by) end)
            delay = delay + 1
        end
    end
end

local reminded = {} -- recordatorios de borrado ya enviados en esta sesión

-- Llega una sugerencia de su autor (nueva, actualizada o borrada)
ns.dataHandlers.S = function(sender, data)
    local db = DB()
    if not db then return end
    local id, open, text, voters = data:match("^(%d+)~(%d)~([^~]*)~?(.*)$")
    if not id then return end
    id = tonumber(id)
    local key, deleted = Key(sender, id), Deleted()
    if open == "0" then
        deleted[key] = deleted[key] or { t = time(), by = sender }
        db[key] = nil
        Changed()
        return
    end
    -- Ya se borró y el autor no se enteró: se lo recuerdo
    if deleted[key] then
        if not reminded[key] then
            reminded[key] = true
            SendDeleted(sender, id, deleted[key].by)
        end
        return
    end
    local s = db[key]
    local isNew = not s
    if isNew then
        s = { author = sender, id = id, votes = {} }
        db[key] = s
    end
    s.text, s.open = text, true
    -- Los votos que sabe el autor; el mío lo decido yo
    local me, known = Me(), {}
    for name in (voters or ""):gmatch("[^,]+") do known[name] = true end
    local mine = s.votes[me]
    s.votes = {}
    for name in pairs(known) do s.votes[name] = true end
    s.votes[me] = mine
    if (mine and not known[me]) or (not mine and known[me]) then SendVote(s, mine) end
    if isNew then
        ns.Print(("|cffffd100nueva sugerencia|r de %s: %s  —  /cg sugerencias"):format(ns.FullName(sender), text))
    end
    Changed()
end

-- Alguien ha borrado una sugerencia
ns.dataHandlers.R = function(_, data)
    local db, deleted = DB(), Deleted()
    if not db then return end
    local author, id, by = data:match("^([^~]+)~(%d+)~([^~]+)$")
    if not author then return end
    local key = Key(author, tonumber(id))
    local s, isNew = db[key], not deleted[key]
    deleted[key] = deleted[key] or { t = time(), by = by }
    db[key] = nil
    if isNew and s and author == Me() and by ~= author then
        ns.Print(("%s ha borrado tu sugerencia: «%s»"):format(ns.FullName(by), s.text))
    end
    Changed()
end

-- Alguien vota o quita su voto
ns.dataHandlers.L = function(sender, data)
    local db = DB()
    if not db then return end
    local author, id, on = data:match("^([^~]+)~(%d+)~(%d)$")
    if not author then return end
    local s = db[Key(author, tonumber(id))]
    if not s then return end
    s.votes[sender] = on == "1" or nil
    if author == Me() then Publish(s) end -- para que todos vean el voto
    Changed()
end

ns.OnSync(BroadcastMine)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    C_Timer.After(14, BroadcastMine)
end)
