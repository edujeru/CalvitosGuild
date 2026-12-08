-- Estadísticas del personaje (Personaje > Estadísticas) para Mazmorras y Ranking.
-- Las estadísticas se buscan por nombre. Si alguna no se encuentra, se puede
-- asignar a mano con /cg stats <texto> y /cg asignar <clave> <id>.
local _, ns = ...

-- Frases que se buscan en el nombre de la estadística (en minúsculas)
local PATTERNS = {
    -- Solo las del mundo abierto, sin contar campos de batalla
    hk     = { "muertes con honor en el mundo", "muertes honorables en el mundo", "world honorable kills" },
    fish   = { "peces pescados", "pescados", "fish caught" },
    quests = { "misiones completadas", "misiones finalizadas", "quests completed" },
    deaths = { "muertes por caída", "muertes por caida", "muertes por caídas", "deaths from falling" },
    dung   = { "mazmorras completadas", "dungeons completed" },
    camp   = { "veces que has acampado" },
}
local KEY_NAMES = {
    hk = "muertes con honor en el mundo", fish = "peces pescados", quests = "misiones completadas",
    deaths = "muertes por caída", dung = "mazmorras completadas", camp = "veces acampado",
}
-- Categorías de estadísticas que se consideran "mazmorras"
local DUNGEON_WORDS = { "mazmorra", "dungeon" }

-- "Muertes de Edwin VanCleef (Minas de la Muerte)" -> "Minas de la Muerte"
-- "Muertes de Minas de la Muerte"                  -> "Minas de la Muerte"
local PREFIXES = {
    "^[Mm]uertes? del?%s+", "^[Mm]uertes? en%s+", "^[Vv]ictorias? en%s+",
    "^[Cc]ompletad[ao]s?:?%s+", "^[Kk]ills? of%s+",
}
function ns.DungeonName(stat)
    local inside = stat:match("%(([^%)]+)%)%s*$")
    if inside then return strtrim(inside) end
    local n = stat
    for _, p in ipairs(PREFIXES) do n = n:gsub(p, "") end
    return strtrim(n)
end

-- Estadísticas de la categoría de mazmorras que son totales, no una mazmorra
-- concreta: "5 j.", "10 j.", "mazmorra y banda", "Total de..."
local COUNTER_PATTERNS = { "%d+%s*j%.?", "mazmorras? y bandas?", "^total", " total", "jugadores" }
function ns.IsDungeonCounter(rawName, cleanName)
    for _, text in ipairs({ strlower(rawName or ""), strlower(cleanName or "") }) do
        for _, p in ipairs(COUNTER_PATTERNS) do
            if text:find(p) then return true end
        end
    end
    return false
end

local function ParseNumber(v)
    if v == nil then return 0 end
    v = tostring(v)
    if v == "--" or v == "" then return 0 end
    return tonumber((v:gsub("[^%d]", ""))) or 0
end

local function HasWord(text, words)
    text = strlower(text or "")
    for _, w in ipairs(words) do
        if text:find(w, 1, true) then return true end
    end
    return false
end

-- Lista de todas las estadísticas: { id, name, value, catName, isDungeon }
local function AllStatistics()
    if not (GetStatisticsCategoryList and GetCategoryNumAchievements and GetStatistic) then return nil end
    local out = {}
    for _, cat in ipairs(GetStatisticsCategoryList()) do
        local catName, parent = GetCategoryInfo(cat)
        local parentName = parent and parent > 0 and GetCategoryInfo(parent) or ""
        local isDungeon = HasWord(catName, DUNGEON_WORDS) or HasWord(parentName, DUNGEON_WORDS)
        for i = 1, GetCategoryNumAchievements(cat) do
            local id, name = GetAchievementInfo(cat, i)
            if id and name then
                out[#out + 1] = { id = id, name = name, value = GetStatistic(id), catName = catName or "", isDungeon = isDungeon }
            end
        end
    end
    return out
end

local function AverageItemLevel()
    if GetAverageItemLevel then
        local _, equipped = GetAverageItemLevel()
        if equipped and equipped > 0 then return math.floor(equipped * 10 + 0.5) / 10 end
    end
    local total, count = 0, 0
    for slot = 1, 18 do
        if slot ~= 4 then -- sin la camisa
            local link = GetInventoryItemLink("player", slot)
            if link then
                local _, _, _, ilvl = GetItemInfo(link)
                if ilvl then total, count = total + ilvl, count + 1 end
            end
        end
    end
    return count > 0 and math.floor(total / count * 10 + 0.5) / 10 or 0
end

local function Collect()
    local metrics, dungeons = {}, {}
    local stats = AllStatistics()
    local overrides = CalvitosGuildDB.statIds

    if stats then
        for key, pats in pairs(PATTERNS) do
            if overrides[key] then
                metrics[key] = ParseNumber(GetStatistic(overrides[key]))
            else
                for _, pat in ipairs(pats) do
                    for _, s in ipairs(stats) do
                        if strlower(s.name):find(pat, 1, true) then
                            metrics[key] = ParseNumber(s.value)
                            break
                        end
                    end
                    if metrics[key] then break end
                end
            end
        end
        -- Una fila por mazmorra. Si hay varias estadísticas de la misma
        -- (un jefe cada una), se queda la cifra más alta.
        local byName = {}
        for _, s in ipairs(stats) do
            local clean = s.isDungeon and ns.DungeonName(s.name)
            if clean and clean ~= "" and not ns.IsDungeonCounter(s.name, clean) then
                local name = clean:gsub("[;=]", "")
                local count = ParseNumber(s.value)
                local d = byName[name]
                if d then
                    d.c = math.max(d.c, count)
                elseif #dungeons < 40 then
                    d = { n = name, c = count }
                    byName[name] = d
                    dungeons[#dungeons + 1] = d
                end
            end
        end
    end

    if (metrics.dung or 0) == 0 then
        local sum = 0
        for _, d in ipairs(dungeons) do sum = sum + d.c end
        metrics.dung = sum
    end
    metrics.ilvl = AverageItemLevel()
    return metrics, dungeons
end

---------------------------------------------------------------------------
-- Guardar, enviar y recibir
---------------------------------------------------------------------------
local function Entry(name)
    local s = CalvitosGuildDB.stats[name]
    if not s then
        s = { metrics = {}, dungeons = {} }
        CalvitosGuildDB.stats[name] = s
    end
    return s
end

local function EncodeMetrics(m)
    local parts = {}
    for k, v in pairs(m) do parts[#parts + 1] = k .. "=" .. tostring(v) end
    return table.concat(parts, ";")
end
local function DecodeMetrics(data)
    local m = {}
    for k, v in data:gmatch("(%a+)=([%d%.]+)") do m[k] = tonumber(v) end
    return m
end
local function EncodeDungeons(list)
    local parts = {}
    for _, d in ipairs(list) do parts[#parts + 1] = d.n .. "=" .. d.c end
    return table.concat(parts, ";")
end
local function DecodeDungeons(data)
    local list = {}
    for n, c in data:gmatch("([^;=]+)=(%d+)") do list[#list + 1] = { n = n, c = tonumber(c) } end
    return list
end

local function Changed()
    if ns.RefreshWindow then ns.RefreshWindow() end
end

ns.dataHandlers.M = function(sender, data)
    local s = Entry(sender)
    s.metrics, s.time = DecodeMetrics(data), time()
    Changed()
end
ns.dataHandlers.D = function(sender, data)
    local s = Entry(sender)
    s.dungeons, s.time = DecodeDungeons(data), time()
    Changed()
end

local lastM, lastD, lastSent = nil, nil, 0
-- force = true para enviar aunque no haya cambiado nada (cuando alguien lo pide)
function ns.BroadcastStats(force)
    if not CalvitosGuildDB then return end
    local metrics, dungeons = Collect()
    local s = Entry(UnitName("player"))
    s.metrics, s.dungeons, s.time = metrics, dungeons, time()
    Changed()

    local m, d = EncodeMetrics(metrics), EncodeDungeons(dungeons)
    if not force and m == lastM and d == lastD then return end
    if GetTime() - lastSent < 15 then return end
    lastM, lastD, lastSent = m, d, GetTime()
    ns.SendData("M", m)
    ns.SendData("D", d)
end

ns.OnSync(function() ns.BroadcastStats(true) end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    C_Timer.After(12, function() ns.BroadcastStats(true) end)
    C_Timer.NewTicker(300, function() ns.BroadcastStats(false) end)
end)

---------------------------------------------------------------------------
-- Diagnóstico
---------------------------------------------------------------------------
-- /cg stats            -> lista de categorías
-- /cg stats <texto>    -> busca estadísticas por nombre
function ns.DebugStats(text)
    local stats = AllStatistics()
    if not stats then
        ns.Print("este cliente no deja leer las estadísticas desde un addon.")
        return
    end
    if text == "" then
        local seen, order = {}, {}
        for _, s in ipairs(stats) do
            if not seen[s.catName] then
                seen[s.catName] = { n = 0, dungeon = s.isDungeon }
                order[#order + 1] = s.catName
            end
            seen[s.catName].n = seen[s.catName].n + 1
        end
        ns.Print(("%d estadísticas en %d categorías:"):format(#stats, #order))
        for _, name in ipairs(order) do
            print(("  %s (%d)%s"):format(name, seen[name].n, seen[name].dungeon and " |cff33ff99<- mazmorras|r" or ""))
        end
        print("  Busca con: /cg stats <texto>")
        return
    end
    local found = 0
    for _, s in ipairs(stats) do
        if strlower(s.name):find(text, 1, true) or strlower(s.catName):find(text, 1, true) then
            found = found + 1
            if found <= 30 then
                print(("  [%d] %s > %s = |cffffd100%s|r"):format(s.id, s.catName, s.name, tostring(s.value)))
            end
        end
    end
    ns.Print(("%d resultados para «%s»%s"):format(found, text, found > 30 and " (mostrando 30)" or ""))
    -- Qué ha detectado el addon para cada clave
    local metrics = Collect()
    for key, label in pairs(KEY_NAMES) do
        print(("  %s (%s): %s"):format(key, label, tostring(metrics[key] or "no encontrado")))
    end
end

-- /cg asignar <clave> <id>
function ns.AssignStat(key, id)
    id = tonumber(id)
    if not PATTERNS[key] or not id then
        ns.Print("uso: /cg asignar <clave> <id>. Claves: hk, fish, quests, deaths, dung, camp")
        return
    end
    CalvitosGuildDB.statIds[key] = id
    ns.Print(("%s = estadística %d (valor actual: %s)"):format(key, id, tostring(GetStatistic(id))))
    ns.BroadcastStats(true)
end
