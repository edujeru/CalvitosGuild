-- Alters: qué personajes son de la misma cuenta.
-- El juego no lo dice, pero los datos guardados del addon son comunes a toda la
-- cuenta: cada personaje que entra se apunta en una lista y la comparte con la
-- hermandad (mensaje largo "A"). También se leen las notas del tipo "Alt de X".
local _, ns = ...

local function Short(name) return ns.ShortName(name) end

local function MyId()
    local db = CalvitosGuildDB
    if not db.accountId then
        db.accountId = ("%x%x"):format(time() % 0xffffff, math.random(0, 0xffffff))
    end
    return db.accountId
end

local function MyChars()
    local list = {}
    for name in pairs(CalvitosGuildDB.myChars) do list[#list + 1] = name end
    table.sort(list)
    return list
end

---------------------------------------------------------------------------
-- Envío y recepción
---------------------------------------------------------------------------
local function Share()
    if not IsInGuild() then return end
    local chars = CalvitosGuildDB.shareAlts and MyChars() or {}
    local main = CalvitosGuildDB.shareAlts and CalvitosGuildDB.mainChar or ""
    ns.SendData("A", ("%s;%s;%s"):format(MyId(), main or "", table.concat(chars, ",")))
end

ns.dataHandlers.A = function(_, data)
    local id, main, chars = data:match("^([^;]+);([^;]*);(.*)$")
    if not id or id == MyId() then return end
    if chars == "" then
        CalvitosGuildDB.alts[id] = nil
        return
    end
    local list = {}
    for name in chars:gmatch("[^,]+") do list[#list + 1] = name end
    CalvitosGuildDB.alts[id] = { main = main ~= "" and main or nil, chars = list }
end

ns.OnSync(Share)

---------------------------------------------------------------------------
-- Índice: nombre -> { main = "X", members = { "X", "Y", ... } }
-- Los personajes de una misma cuenta comparten la misma tabla.
---------------------------------------------------------------------------
local function Link(info, main, name)
    local g = info[main]
    if not g then
        g = { main = main, members = { main } }
        info[main] = g
    end
    g.members[#g.members + 1] = name
    info[name] = g
end

local function NoteTarget(note)
    local n = strlower(note or "")
    local t = n:match("^alt%s+de%s+(%S+)") or n:match("^alt%s*:%s*(%S+)") or n:match("^alt%s+(%S+)")
        or n:match("^reroll%s+de%s+(%S+)") or n:match("^alter%s+de%s+(%S+)")
    return t and t:gsub("[%.,;:!]+$", "")
end

function ns.BuildAlts(roster)
    local info, byName, byLower = {}, {}, {}
    for _, m in ipairs(roster) do
        byName[m.name] = m
        byLower[strlower(m.name)] = m.name
    end

    local db = CalvitosGuildDB
    local groups = {}
    for _, g in pairs(db.alts) do groups[#groups + 1] = g end
    groups[#groups + 1] = { main = db.mainChar, chars = MyChars() }

    -- Cuentas con el addon
    for _, g in ipairs(groups) do
        local members = {}
        for _, name in ipairs(g.chars) do
            if byName[name] and not info[name] then members[#members + 1] = name end
        end
        if #members > 1 then
            local main = g.main
            if not main or not byName[main] or not tContains(members, main) then
                main = members[1]
                for _, name in ipairs(members) do
                    if byName[name].level > byName[main].level then main = name end
                end
            end
            local group = { main = main, members = members }
            for _, name in ipairs(members) do info[name] = group end
        end
    end

    -- Notas de la hermandad: "Alt de X"
    for _, m in ipairs(roster) do
        if not info[m.name] then
            local target = NoteTarget(m.note)
            target = target and byLower[target]
            if target and target ~= m.name then
                Link(info, info[target] and info[target].main or target, m.name)
            end
        end
    end

    -- Principal primero, el resto por nivel
    local seen = {}
    for _, g in pairs(info) do
        if not seen[g] then
            seen[g] = true
            table.sort(g.members, function(a, b)
                if (a == g.main) ~= (b == g.main) then return a == g.main end
                if byName[a].level ~= byName[b].level then return byName[a].level > byName[b].level end
                return a < b
            end)
        end
    end
    return info
end

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
-- /cg main: este personaje es el principal de tu cuenta
function ns.SetMain()
    CalvitosGuildDB.mainChar = Short(UnitName("player"))
    ns.Print(("%s es ahora tu personaje principal."):format(CalvitosGuildDB.mainChar))
    Share()
end

-- /cg alters: compartir o no qué personajes son tuyos
function ns.ToggleShareAlts()
    CalvitosGuildDB.shareAlts = not CalvitosGuildDB.shareAlts
    ns.Print("compartir tus personajes con la hermandad: " .. (CalvitosGuildDB.shareAlts and "activado" or "desactivado"))
    Share()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    CalvitosGuildDB.myChars[Short(UnitName("player"))] = true
    MyId()
    C_Timer.After(10, Share)
end)
