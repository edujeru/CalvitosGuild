-- Contenido de la pestaña Raids. Para rellenar o corregir datos solo hay que
-- tocar este archivo; la interfaz (Pages/Raids.lua) no cambia.
-- Fuente: guías de method.gg/wow-forever (resumidas con palabras propias).
-- Lo que falta se marca con P (sale en rojo como PENDIENTE).
local _, ns = ...

local P = "|cffff5555PENDIENTE|r"

---------------------------------------------------------------------------
-- Raids, en el orden en que se hacen
---------------------------------------------------------------------------
ns.RAIDS = {
    {
        name = "Onyxia's Lair", size = 40, level = 60, entrance = "Marisma de Dustwallow",
        text = "Una sola boss. Hace falta mucha gente: 2-4 tanques, 6-8 sanadores y unos 30 de daño.",
        bosses = {
            { name = "Onyxia", text = "Necesita 2-4 tanques, 6-8 sanadores y unos 30 de daño.\n\nHabilidades: aliento de fuego y barrido frontal, barrido de cola y golpe de ala que empujan, bola de fuego que borra la amenaza y rugido de miedo.\n\nFases: suelo, aire con crías (al 65%) y suelo con miedo (al 40%).\n\n|cffffd100Error típico:|r que el tanque sea el primero en amenaza durante la fase aérea, porque la bola de fuego se la borra.\n\n|cffffd100Consejo:|r lleva Protección contra el miedo (o ten un sacerdote que la ponga) para la última fase." },
        },
    },
    {
        name = "The Barrow Deeps", size = 10, level = 60, entrance = "Monte Hyjal, Cuna del Invierno o Blackmaw Hold",
        text = "Raid de 10 jugadores. Casi todos los bosses piden 2 tanques, 2 sanadores y 6 de daño.",
        bosses = {
            { name = "Chillhowl", text = "2 tanques, 2 sanadores y 6 de daño. Combate de una fase y ritmo rápido.\n\nLos tanques se reparten las acumulaciones de Frío amargo alternando el Golpe glacial, y tanquean cerca del borde para no llenar el centro de charcos de hielo. Todos se separan 5 metros por las estalagmitas y el lanzamiento de nieve.\n\n|cffffd100Error típico:|r quedarse a menos de 20 metros del jefe al terminar la Ventisca (el tirón gélido te acerca)." },
            { name = "Elder Tangleclaw", text = "1-2 tanques, 2 sanadores y 6-7 de daño. Lo importante son los tótems que invoca. Prioridad de daño: Aguas trituradoras, fuego, viento, agua, tierra y por último el jefe.\n\nEl tanque aguanta el viento (acumula velocidad de ataque) y recoge los adds de tierra; los sanadores cubren el fuego.\n\n|cffffd100Error típico:|r no guardar cooldowns para el Resurgir totémico al 30%, que activa cuatro tótems a la vez." },
            { name = "Khalith the Dreadspinner", text = "1 tanque, 2 sanadores y 7 de daño. Son dos jefes (con Arrax) y deben morir casi a la vez: el que queda vivo se enfurece.\n\nEl tanque mantiene a Arrax. Quien sea objetivo de Fijación da vueltas cerca de Arrax, alguien ralentiza a Khalith todo el combate, se libera a quien quede en el capullo y se disipa la Plaga ruinosa (veneno).\n\n|cffffd100Error típico:|r que uno de los dos muera antes que el otro." },
            { name = "Well of Sorrow", text = "1-2 tanques, 2 sanadores y 6-7 de daño. Es una carrera de daño con enrage hacia los 4-5 minutos.\n\nPoder abrumador cae sobre tres jugadores: deben hacer el máximo daño y limpiar sus acumulaciones pisando los charcos verdes de Lágrimas corruptas, separados unos 8 metros. Los sanadores cubren la Inundación y el tanque el Prensado hidráulico.\n\n|cffffd100Error típico:|r que nadie esté en cuerpo a cuerpo del pozo, porque el Torbellino violento daña a todo el grupo." },
            { name = "Amethrax", text = "2 tanques, 2 sanadores y 6 de daño. El combate gira alrededor de los tanques.\n\nQuiebra de cristal es un frontal con retroceso que resetea la amenaza y apila Heridas dentadas (más daño recibido): los tanques se intercambian tras cada golpe, y quien tiene al jefe se pone contra la pared. El grupo rota en sentido horario cuando salen las amatistas inestables.\n\n|cffffd100Error típico:|r no cambiar de tanque tras cada Quiebra, o no dejar espacio al moverse." },
            { name = "Del'lynar Songwood", text = "2 tanques, 2 sanadores y 6 de daño. Se divide el grupo en dos equipos de tanque, sanador y 3 de daño.\n\nLas Órbitas arcanas caen sobre un tanque: un equipo las absorbe alternando, y el otro tanque provoca para cambiar. Se evitan las imágenes arcanas y, cada dos órbitas, todos corren al lado opuesto por el Avance inexorable. Aléjate del objetivo de Tempestad rúnica.\n\n|cffffd100Error típico:|r que el mismo equipo absorba dos órbitas seguidas." },
            { name = "Ravus and Darlissa", text = "2 tanques, 2 sanadores y 6 de daño. Los dos jefes comparten habilidades: hay que tanquearlos separados para evitar Locura de amor.\n\nRavish golpea a los tanques y Pasión nova alcanza a todos a 30 metros. Los charcos de Out With a Bang se llevan a los bordes. Atracción primal encanta al jugador más lejano: un cuerpo a cuerpo por lado hace de cebo y se libera al bajar al 50%.\n\n|cffffd100Error típico:|r que los dos jefes se acerquen entre sí." },
            { name = "Sonya Darkhallow", text = "2 tanques, 2 sanadores y 6 de daño. Hay pausas al 75, 50 y 25%.\n\nEn la fase principal el tanque se planta contra la pared por la Patada forzada y, tras Golpe de sombra, se intercambia la provocación. En la pausa el grupo rodea la sala mientras ella se teletransporta, evitando las Trampas de la noche. Al 25% sale el Avatar de venganza: hay que matarlo cuanto antes.\n\n|cffffd100Error típico:|r no cambiar la provocación tras Golpe de sombra o dejar vivo al avatar." },
            { name = "Umbrinoth", text = P },
        },
    },
    {
        name = "Hyjal Summit", size = 20, level = 60, entrance = "Monte Hyjal",
        text = "Raid de 20 jugadores con 13 bosses. Hay muchas disipaciones y movimiento, y varios combates castigan mucho el error.",
        bosses = {
            { name = "Bandalar", text = "2-3 tanques: uno sobre el jefe y los demás recogiendo los Treants de Force of Nature, que llegan cada minuto. Wild Slash es un frontal: se gira al jefe. Los sanadores mantienen a los tanques.\n\nHeaven's Wrath marca a tres jugadores: separaos unos 10 metros y disipa pronto Entangling Roots.\n\n|cffffd100Error típico:|r no dispersarse o dejar las raíces sin disipar." },
            { name = "Ancient of Decay", text = "2-3 tanques que se cambian por Rotting Breath cada 1-2 acumulaciones.\n\nMycosis se disipa a dos jugadores, pero solo en la zona asignada, porque deja hongos que aplican Spore-Scarred acumulable. Durante Putrefaction el grupo se mueve junto y lo mínimo.\n\n|cffffd100Error típico:|r disipar Mycosis en cualquier sitio y llenar la sala de hongos." },
            { name = "Time-Lost Battalion", text = "Tres jefes en orden: Vaelorian, Basaltus y Astraea, con solapamiento al 50 y 40%. Un tanque sostiene al jefe activo y el otro recoge los adds; tras Metamorphosis hay que volver a provocar.\n\nEsquiva Boulder Toss y decursa Curse of the Mountain. En Astraea cura el daño mientras se rompe el escudo Prismatic Aegis.\n\n|cffffd100Error típico:|r atacar al jefe inactivo o no esquivar Boulder Toss." },
            { name = "Sylvestris Dusksong", text = "Tres fases con vida compartida entre Sylvestris y Stormwraith. Dos tanques cambian de jefe en Charged Shot (provocando durante el lanzamiento) y vigilan Rupture cada 2-3 acumulaciones.\n\nRicochet, Storm Leap y Rain of Arrows se evitan separándose unos 11 metros. Ruination se decursa de inmediato.\n\n|cffffd100Error típico:|r agruparse y no decursar a tiempo." },
            { name = "Old Gloomlurker", text = "Una sola fase con niebla: Unnerving Mist limita la visión a 23 metros, así que conviene poner marcadores en el perímetro.\n\nCada 45 segundos sale un Mist-Forgotten Horror que se cura cerca del jefe: dos sanadores con daño lo buscan y lo matan sin tanquearlo. El tanque aleja al jefe del Horror y provoca tras Mournful Blow.\n\n|cffffd100Error típico:|r perder de vista al jefe y a los tanques en la niebla." },
            { name = "Gharalis the Abyssal", text = "Gharalis y Kathris se alternan: al morir él, ella aparece 30 segundos y el combate acaba al 40% de Kathris. Antes hay que recoger cuatro Perlas de Elune sin atraer manadas.\n\nReeking Miasma se quita entrando al agua, así que conviene pelear cerca de ella. Se provoca tras cada Vicious Bite y se evitan los charcos de Rotting Spit.\n\n|cffffd100Error típico:|r no bajar a Kathris al 40% en esos 30 segundos." },
            { name = "Kathris the Haunted", text = "Comprobación de daño exigente. En la fase principal se provoca tras cada Shrouding Bolt, se interrumpe Shriek y se decursa Tortured Mind en 12 segundos.\n\nEn cada intermedio (30, 20 y 10%) Soul Tether aplica Soul Rip a 5, 8 y 10 jugadores: sus fantasmas se alejan del jefe y reciben aturdimientos.\n\n|cffffd100Error típico:|r no interrumpir Shriek o dejar que un fantasma llegue a Kathris." },
            { name = "Anara Chillwind", text = "Combate de disipación y movimiento con castigos fuertes. En la fase Arcane, los Lunar Mark se disipan en una zona segura (no al instante) y el grupo se mueve al caer Starfall. Lunar Fire pide cambio de tanque y disipar al tanque lejos del grupo.\n\nEn la fase Shadow, Umbral Mark se trata igual y hay que alejarse de Singularity.\n\n|cffffd100Error típico:|r disipar al instante o quedarse dentro de Starfall." },
            { name = "Elder Minderel", text = "Fase 1: sanar a Ala'ro al 100% mientras se separan las dos cazadoras y se aturden los Druid of the Claw, que matan de un golpe.\n\nFase 2: un tanque sostiene al jefe y se provoca tras cada Faerie Fire; se esquiva Cyclone y todo el grupo ayuda a disipar Bloom, Wither y Enfeeble.\n\n|cffffd100Error típico:|r que un Claw alcance a alguien o dejar las disipaciones solo a los sanadores." },
            { name = "Tracker Stillwind", text = "Necesita 2 tanques y 5 sanadores. Alterna cada 45 segundos entre dos fases.\n\nFiery Armaments: esquivar Multi-Shot, curar Serrated Barb y el daño del tanque por Burning Blade.\nFrosted Armaments: cambiar de tanque tras Pierce Armor, evitar las trampas de Freezing Arrow y los empujes de Howling Wind.\n\n|cffffd100Error típico:|r que Howling Wind te saque de la arena (mata) o pisar trampas sin plan." },
            { name = "Council of Thorns", text = "Cuatro jefes con vida compartida y auras de 20 metros: cuatro tanques, uno por jefe.\n\nMave Whisperwind debe ser interrumpido siempre en Tranquility (ideal un guerrero tanque). Baelin necesita un sanador dedicado y un cazador con Disparo tranquilizante para Tiger's Fury. Lady Starsong pide disipar al instante Moonfire y Mass Insect Swarm. Elder Sendariel: un paladín tanque para los Treants y evitar Hurricane.\n\n|cffffd100Error típico:|r fallar las interrupciones de Tranquility." },
            { name = "Nythus the Dreambound", text = "Dos fases alternas basadas en posicionamiento y raíces. El tanque principal coloca al jefe a la izquierda y el secundario va con el grupo a la derecha; se provoca tras 1-2 acumulaciones de Breath of Decay.\n\nCrushing Brambles enraiza a 5 jugadores: hay que liberarlos ya o mueren. Emerald Lightning se reparte entre dos ranged centrales. Aviso de la guía: Unstable Dream está roto y solo ocurre una vez.\n\n|cffffd100Error típico:|r no liberar a los enraizados." },
            { name = "The Wild King", text = P },
        },
    },
}

---------------------------------------------------------------------------
-- Equipo
---------------------------------------------------------------------------
ns.GEAR_GENERAL = {
    title = "Preparación general",
    text = "|cffffd100Antes de entrar|r\n- Repara el equipo y lleva consumibles: pociones, comida y frascos.\n- Onyxia: lleva Protección contra el miedo (la pone un sacerdote) para la fase final.\n\n|cffffd100Mejor equipo (BiS) y sets|r\nLas guías todavía no tienen listas finales y el juego oculta las estadísticas del botín hasta que alguien lo recoge, así que las fichas de cada clase están por completar: " .. P,
}

local PEND = "Set de tier 1 y bonos: " .. P .. "\nPrioridad de estadísticas: " .. P .. "\nMejor equipo antes de la raid: " .. P .. "\nConsejos de raid: " .. P

-- class: token en inglés; spec: nombre; tabs: pestañas de talentos que la activan;
-- alt: solo se elige a mano
local function G(class, spec, role, tabs, text, alt)
    ns.GEAR[#ns.GEAR + 1] = { class = class, spec = spec, role = role, tabs = tabs, text = text or PEND, alt = alt }
end
ns.GEAR = {}
G("DRUID", "Equilibrio", "Daño", { 1 })
G("DRUID", "Feral (gato)", "Daño", { 2 })
G("DRUID", "Feral (oso)", "Tanque", { 2 }, nil, true)
G("DRUID", "Restauración", "Sanador", { 3 })
G("HUNTER", nil, "Daño", { 1, 2, 3 })
G("MAGE", nil, "Daño", { 1, 2, 3 })
G("PALADIN", "Sagrado", "Sanador", { 1 })
G("PALADIN", "Protección", "Tanque", { 2 })
G("PALADIN", "Reprensión", "Daño", { 3 })
G("PRIEST", "Disciplina", "Sanador", { 1 })
G("PRIEST", "Sagrado", "Sanador", { 2 })
G("PRIEST", "Sombras", "Daño", { 3 }, PEND .. "\n\nConsejo: en Onyxia, la Protección contra el miedo evita que te pongan en fuga en la fase final.")
G("ROGUE", nil, "Daño", { 1, 2, 3 })
G("SHAMAN", "Elemental", "Daño", { 1 })
G("SHAMAN", "Mejora", "Daño", { 2 })
G("SHAMAN", "Restauración", "Sanador", { 3 })
G("WARLOCK", nil, "Daño", { 1, 2, 3 })
G("WARRIOR", "Armas / Furia", "Daño", { 1, 2 })
G("WARRIOR", "Protección", "Tanque", { 3 })
