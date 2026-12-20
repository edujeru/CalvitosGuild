# CalvitosGuild · Documento funcional

> **Versión documentada: 1.5.0**
> Este documento describe qué hace el addon y cómo funciona por dentro. Hay que actualizarlo cada vez que se añada, cambie o quite algo, en el mismo cambio que el código.

---

## 1. Qué es

**CalvitosGuild** es el addon de la hermandad **Calvitos** para el cliente `_forever_` (Interface 16001, en español).

- Reúne en una ventana la información de la hermandad: miembros, profesiones, encargos, mazmorras, ranking y sugerencias.
- Añade avisos y extras divertidos: bienvenida, frase de entrada, subidas de nivel, muertes por caída y ruleta del grupo.

**Principio básico:** el juego no deja ver profesiones ni estadísticas de otros jugadores. Por eso cada miembro con el addon **envía sus propios datos** por un canal oculto de la hermandad. Cada uno **guarda en su ordenador** lo que recibe, y así se ve aunque esa persona esté desconectada.

**Consecuencia:** solo aparecen los datos de quien tiene el addon instalado.

---

## 2. Cómo se abre

| Acción | Resultado |
|---|---|
| `/cg` o clic izquierdo en el botón del minimapa | Abre/cierra la ventana |
| Clic derecho en el botón del minimapa | Muestra los comandos en el chat |
| Arrastrar el botón del minimapa | Lo mueve alrededor del minimapa (siempre pegado al borde, mida lo que mida) |
| `Escape` | Cierra la ventana |

La ventana mide 990×600 y se puede arrastrar.

- **Cabecera:** logo, nombre de la hermandad y *"X conectados · Y con addon · Z miembros"*.
- **Pie:** una ayuda distinta en cada pestaña.

---

## 3. Pestañas

Se eligen en un **menú lateral** con icono, agrupado en **Hermandad** (Miembros, Chat, Banco), **Oficios** (Encargos, Profesiones), **Aventura** (Raids, Mazmorras, Ranking) y **Addon** (Sugerencias). La ventana mide 990 × 600.

**Ordenar tablas:** en Miembros, Profesiones, Encargos (abiertos e histórico) y Sugerencias se puede pulsar el título de una columna. Primer clic ordena (texto de la A a la Z; números y fechas de mayor a menor), el segundo invierte y el tercero vuelve al orden normal. Las filas sin dato van al final. En Sugerencias, pulsar *Más votadas / Recientes* quita el orden por columna. Mazmorras ordena por sus dos columnas; Ranking son tarjetas y no se ordena. El orden elegido no se guarda entre sesiones.

**Nombres:** en todas las pestañas, avisos y la ruleta se muestra **nombre y apellido**. Por dentro, los datos se guardan y sincronizan solo con el nombre (`ns.ShortName`); el apellido se toma de la lista de la hermandad (`ns.FullName`). Límite conocido: dos miembros con el mismo nombre de pila compartirían datos.

### 3.1 Miembros
- Lista de la hermandad con nombre (en el color de su clase), nivel, clase, zona, rango y nota.
- Filtro **Conectados / Todos** y buscador por nombre.
- A los desconectados se les muestra *"hace X"* en lugar de la zona, y su fila sale atenuada.
- **Clic:** susurrar. **Clic derecho:** invitar al grupo. Ambos usan nombre y apellido (`ns.Whisper` fija el destinatario sin pasar por `/w`). Pasando el ratón se ve la ficha completa.
- Tu fila va resaltada.
- **Alters:** el addon sabe qué personajes son de la misma cuenta (ver 6). En la columna Nota sale *"Main (+N)"* o *"Alter de X"* si la nota está vacía, y la ficha lista los demás personajes. El botón **Solo mains** oculta los alters, y el buscador también encuentra a un jugador por el nombre de cualquiera de sus personajes.

### 3.2 Profesiones
- **Columnas:**
  - Dos profesiones principales, con icono, nivel actual/máximo y barra.
  - Cocina, Pesca y Primeros auxilios.
- Filtro **Conectados / Todos** (igual que en Miembros, con *Conectados* marcado al abrir) y buscador por nombre o por profesión (*"Alquimia"*).
- El **nivel máximo** sale en dorado.
- Primero aparecen los que tienen datos. Los que no tienen el addon salen como *"Sin addon: profesiones desconocidas"*.
- Pasando el ratón se ve el detalle y la fecha de la última actualización.

### 3.3 Encargos
Tablón para pedir objetos a otras profesiones.

**Pedir:**
1. Elige una profesión entre los iconos o **Cualquiera**.
2. Escribe qué necesitas (máximo 90 letras) y pulsa **Publicar** o Intro.

También vale `/cg encargo <texto>`, que lo publica para cualquier profesión.

**Avisos:** a quien tenga esa profesión le salen un aviso grande en pantalla y una línea en el chat. Se pueden desactivar con la casilla *"Avisarme de encargos de mis profesiones"*.

**Filtros:**
- **Todos:** todos los encargos abiertos.
- **Para mí:** los de otros que puedo hacer yo (tengo la profesión, o es *Cualquiera*).
- **Míos:** los que he pedido yo.
- **Histórico:** los encargos cerrados (ver más abajo).

**Botón de cada fila:**

| Quién lo ve | Botón | Qué hace |
|---|---|---|
| Alguien que puede hacerlo | **Yo te lo hago** | Te apunta en *"Pueden hacerlo"*. Al autor le sale un aviso y, si está conectado, le llega un susurro automático. |
| Quien ya se ofreció | **Ya lo envié** | Pide confirmación y cierra el encargo para todos como **entregado por ti**. Al autor le sale *"X ya te ha enviado el encargo · Mira tu correo"*. |
| El autor | **Cerrar** | Abre la ventana *"¿Quién te lo hizo?"*. |

- **Clic en la fila:** susurrar al autor. Pasando el ratón se ve el texto completo y quién puede hacerlo.

**Ventana "¿Quién te lo hizo?"** (al cerrar tu propio encargo):
- Desplegable con **toda la hermandad**:
  - Primero los que **se ofrecieron**, resaltados con la etiqueta *"se ofreció"*.
  - Después el resto, primero los conectados.
- Tiene buscador y permite marcar a **varias personas**.
- Si solo se ofreció una persona, ya viene marcada.
- **Entregado:** cierra el encargo como entregado por los elegidos. Solo se activa con al menos una persona marcada.
- **Nadie, cancelar encargo:** cierra el encargo como cancelado.

**Histórico (últimos 30 días):**

| Columna | Contenido |
|---|---|
| Encargo | Icono de profesión (en gris si no se entregó), texto, y fecha de apertura » fecha de cierre |
| Lo pidió | Autor, en el color de su clase |
| Lo hizo | Quién o quiénes lo hicieron y *"tardó X"*; o **Cancelado** / **Caducado** y *"abierto X"* |

- **Estados:**
  - ✅ **Entregado:** con la persona o personas que lo hicieron.
  - ❌ **Cancelado:** el autor lo cerró sin que nadie lo hiciera.
  - ⌛ **Caducado:** pasaron 14 días abierto.
- El tiempo es la diferencia entre la fecha de apertura y la de cierre (*"45 min"*, *"5 h 20 min"*, *"3 d 2 h"*). Pasando el ratón se ven las fechas completas.
- Filtro **Todos / Los míos**. *Los míos* son los que pediste o hiciste tú.
- Botón **Volver a pedir** en los tuyos, o **Pedir lo mismo** en los de otros: publica un encargo igual y te lleva a *Míos*.

**Límites:**
- 5 encargos abiertos por persona.
- Los encargos caducan a los 14 días.
- El histórico guarda 30 días.

### 3.4 Mazmorras
- **A la izquierda**, los miembros con datos, ordenados por total de mazmorras hechas.
- **A la derecha**, las mazmorras del elegido:
  - Cuántas veces ha completado cada una, con barra.
  - La más repetida va en dorado; las nunca hechas salen como *"Nunca"*.
- **Arriba:** *mazmorras completadas (X / Y)* y *veces en total*.
- Clic en **MAZMORRA** o **VECES COMPLETADA** para ordenar.
- Los datos salen de *Personaje › Estadísticas*. Se ignoran los totales (*"5 j."*, *"Total…"*) y se agrupan los jefes de una misma mazmorra.

### 3.5 Ranking
Nueve tarjetas, cada una con el **top 5** (medallas oro, plata y bronce) y debajo **Tu posición: X**. Van en 3 columnas y la página tiene scroll.

| Tarjeta | Dato |
|---|---|
| Más letal | Muertes con honor en el mundo (sin campos de batalla) |
| Mejor equipado | Nivel de objeto medio equipado |
| Gran pescador | Peces pescados |
| Rey de mazmorras | Mazmorras completadas |
| Maestro artesano | Suma de puntos de todas las profesiones |
| Cumplidor | Misiones completadas |
| El más torpe | Muertes por caída |
| El más scout | Veces que has acampado |
| Top artesanos | Encargos entregados en los últimos 30 días (del histórico de encargos) |

- Las estadísticas se buscan por su nombre.
- Si en este servidor alguna se llama distinto:
  - `/cg stats <texto>` busca estadísticas.
  - `/cg asignar <clave> <id>` fija una a mano. Claves: `hk`, `fish`, `quests`, `deaths`, `dung`, `camp`.

### 3.6 Sugerencias
Buzón para proponer mejoras del addon, **solo visible para tu hermandad**.

- **Enviar:** cuadro de texto (máximo 170 letras) y **Enviar sugerencia**, o `/cg sugerencia <texto>`.
- **Votar:** botón con flecha y número de votos. Un clic vota, otro clic quita el voto, y pasando el ratón se ve quién ha votado. No se puede votar la propia.
- **Ordenar:** **Más votadas** o **Recientes**.
- **Borrar:** **cualquiera de la hermandad** puede borrar cualquier sugerencia, con confirmación. Al autor le sale en el chat quién la borró.
- Máximo 10 por persona.
- Al llegar una nueva, sale una línea en el chat.
- **Privacidad:** viajan solo por el canal de la hermandad y se guardan **separadas por hermandad**. Si cambias de hermandad, dejas de ver las de la anterior.

### 3.7 Raids
Orden de las raids y estrategia de cada boss.

- Lista lateral con *Orden de las raids* y las raids en orden (Guarida de Onyxia, Las Profundidades del Túmulo, La Cima de Hyjal) con sus bosses debajo. Una raid muestra tamaño, nivel, entrada y lista de bosses; un boss, su estrategia (roles, habilidades, fases y error típico).
- Todo el contenido está en `Data/Raids.lua` (`ns.RAIDS`); rellenarlo no toca la interfaz. Sale en rojo como PENDIENTE lo que falta: Umbrinoth y El Rey Salvaje. Los textos son resúmenes con palabras propias de las guías de method.gg.
- Los nombres de raids, jefes y habilidades están en castellano (traducción propia: pueden no coincidir con los del juego). No hay imágenes de posición (son de terceros).

### 3.8 Chat
Chat de la hermandad dentro de la ventana.

- Muestra los mensajes del canal de hermandad con la hora y el nombre en el color de su clase. Guarda los **últimos 100** (`chatLog`), también los recibidos con la ventana cerrada, y los recupera al reiniciar el juego.
- Un cuadro abajo para escribir (máximo 255 letras); **Enter** envía al chat de hermandad.
- Los enlaces de objetos se pueden pasar el ratón y pulsar. La rueda sube y baja (con Mayús, más rápido).
- No incluye el canal de oficiales.

### 3.9 Banco
Registro del banco de la hermandad, en el menú bajo **Hermandad**.

- **Dinero → Total por persona:** ingresado, retirado y balance de cada miembro, de mayor a menor ingreso (se puede ordenar por cualquier columna). Arriba, el total ingresado y retirado. Las reparaciones pagadas por la hermandad cuentan como retirado.
- **Dinero → Historial:** cuándo, quién, ingresa/retira/reparación y cantidad.
- **Objetos:** cuándo, quién, **Deja** o **Coge**, objeto (con su ficha al pasar el ratón) y cantidad. Filtro *Todo / Lo que dejan / Lo que cogen*. Los movimientos entre pestañas del banco no se muestran.
- Buscador por persona (y por objeto en Objetos).
- **Cómo se rellena:** al abrir el banco, el addon lee el registro de las pestañas que tu rango permite y el del dinero, añade lo que no tenía y lo envía a la hermandad. También al meter o sacar algo con el banco abierto.
- **Límites:** el juego solo guarda los últimos movimientos de cada pestaña (unos 25), así que si nadie con el addon abre el banco durante un tiempo, los más antiguos se pierden y los totales cuentan solo lo registrado. La hora es aproximada (el juego dice *"hace 3 h"*), y dos movimientos idénticos en la misma hora podrían contarse como uno si el primero ya no está en el registro.
- Se guardan hasta 1.000 movimientos de cada tipo; los de dinero más antiguos siguen sumando en los totales.

---

## 4. Avisos y extras

| Función | Cuándo | Qué se ve | Se desactiva con |
|---|---|---|---|
| **Bienvenida** | Al entrar al juego o hacer `/reload` | *"DISFRUTA DEL CAMINO · Hermandad Calvitos"* en grande, con sonido | No (`/cg bienvenida` para verla otra vez) |
| **Frase de entrada** | Al entrar al juego (no en `/reload`) | A los demás: *"X se ha conectado"* + tu frase en grande | `/cg entradas` (dejar de ver las de otros) |
| **Subida de nivel** | Cuando alguien de la hermandad sube | Aviso de banda + chat + sonido. `/cg felicitar` le felicita en el chat de hermandad | `/cg avisos` |
| **Anunciar tu nivel** | Cuando subes tú | *"¡He subido a nivel X!"* en el chat de hermandad | `/cg anunciar` |
| **Muerte por caída** | Cuando alguien muere por caída | Aviso rojo con una frase graciosa al azar y *"unos X metros"* | `/cg caidas` |
| **Ruleta** | `/cg ruleta [pregunta]` en grupo | Ruleta de casino para todo el grupo | — |

**Alters:** los datos guardados del addon son comunes a toda la cuenta, así que cada personaje que entra se apunta en `myChars` y la lista se envía a la hermandad 10 s después de entrar. Solo se reconocen personajes que hayan entrado con el addon; además se leen las notas *"Alt de X"*, *"Alter de X"*, *"Alt: X"* o *"Reroll de X"*. El principal es el que se marca con `/cg main` o, si no, el de más nivel.

**Subida de nivel:** quien tiene el addon la avisa al momento a los demás. La lista de la hermandad nunca baja un nivel ya conocido (evita avisos dobles). Para el resto, se revisa la lista de la hermandad cada 30 segundos.

**Frase de entrada:**
- `/cg entrada <frase>` la guarda (máximo 120 letras); es una por personaje.
- `/cg entrada probar` la muestra como la verán los demás.
- `/cg entrada borrar` la quita.

**Muerte por caída:**
- El juego no deja leer el registro de combate a los addons, así que se detecta así: si mueres justo al aterrizar (menos de 1 s) tras más de 0,9 s cayendo, ha sido por caída.
- La altura se calcula a partir del tiempo en el aire.

**Ruleta de casino:**
- 36 números en el orden de una ruleta europea (sin el 0).
- Cada miembro del grupo tiene un color, hasta 10 personas, ordenadas por nombre. Si hay más, entran las 10 primeras y se avisa.
- Los números se reparten **alternando colores**. Si no se dividen exacto, los sobrantes son **verdes**: si la bola cae ahí, *"¡Casilla verde! Se repite…"* (máximo 5 tiradas).
- **Todos tienen la misma probabilidad** porque tienen el mismo número de casillas.
- La pregunta pasa a ser el **título** de la ruleta: `/cg ruleta ¿A quién le tocará el cofre?`.
- Quien la lanza decide las tiradas al azar y las envía al grupo, así que todos los que tienen el addon ven exactamente lo mismo. El resultado se anuncia en el chat del grupo para los que no lo tienen.
- `/cg ruleta prueba` hace una demostración sin grupo.

---

## 5. Comandos

| Comando | Qué hace |
|---|---|
| `/cg` | Abrir/cerrar la ventana |
| `/cg ayuda` | Lista de comandos (también sale con cualquier comando desconocido) |
| `/cg entrada [frase \| probar \| borrar]` | Tu frase de entrada |
| `/cg entradas` | Ver o no las frases de los demás |
| `/cg main` | Marca el personaje actual como el principal de tu cuenta |
| `/cg alters` | Compartir o no con la hermandad qué personajes son tuyos (por defecto, sí) |
| `/cg bancolog` | Cuántos movimientos del banco hay guardados y leídos en la última apertura |
| `/cg encargos` | Abrir la pestaña Encargos |
| `/cg encargo <texto>` | Pedir algo a cualquier profesión |
| `/cg sugerencias` | Abrir la pestaña Sugerencias |
| `/cg sugerencia <texto>` | Enviar una sugerencia |
| `/cg ruleta [pregunta]` | Ruleta del grupo (`prueba` = demostración) |
| `/cg caidas` | Avisos de muertes por caída sí/no |
| `/cg avisos` | Avisos de nivel de otros sí/no |
| `/cg anunciar` | Anunciar tus subidas sí/no |
| `/cg felicitar` | Felicitar al último que subió de nivel |
| `/cg bienvenida` | Ver otra vez la bienvenida |
| `/cg minimap` | Mostrar/ocultar el botón del minimapa |
| `/cg quien` | Quién tiene el addon y qué versión |
| `/cg sync` | Enviar tus datos y pedir los de los demás |
| `/cg prof` | Qué profesiones tuyas detecta el addon |
| `/cg stats [texto]` | Ver/buscar estadísticas del personaje |
| `/cg asignar <clave> <id>` | Fijar a mano una estadística del ranking |
| `/cg debug` | Ver en el chat cada mensaje oculto que llega |

---

## 6. Sincronización

Todos los mensajes van con el prefijo oculto `CalvitosGuild` por el canal **GUILD**, salvo la ruleta, que va por el del grupo.

**Al entrar al juego:**

| Segundos | Qué se envía |
|---|---|
| 5 | Tus profesiones y `Q` (pide a todos que reenvíen lo suyo) |
| 6 | Tu frase de entrada (solo al entrar, no en `/reload`) |
| 10 | Tus encargos abiertos y tu histórico |
| 12 | Tus estadísticas (y después cada 5 minutos si han cambiado) |
| 14 | Tus sugerencias |

- **Al recibir `Q`**, cada uno reenvía sus profesiones, estadísticas, encargos, histórico y sugerencias (`/cg sync` hace lo mismo a mano).
- **Límites anti-saturación:**
  - Profesiones: como mucho un envío cada 10 s.
  - Estadísticas: uno cada 15 s.
  - Encargos y sugerencias: uno cada 20 s.
  - Los mensajes largos se trocean en partes de 220 caracteres separadas 0,25 s.

**Quién manda sobre cada dato:**
- **Profesiones y estadísticas:** cada uno las suyas.
- **Encargos y sugerencias:** son de su **autor**. Solo él los publica y los reenvía, y solo él cierra sus encargos. Las ofertas y los votos los envía cada uno, y los reenvía si ve que el autor aún no los tiene, por ejemplo porque estaba desconectado.
- **"Ya lo envié":** queda una marca de *entregado* durante 14 días. Si el autor estaba desconectado y vuelve a publicar el encargo, quien tenga la marca se lo recuerda y el encargo se cierra solo.
- **Borrar sugerencias:** puede cualquiera. Queda una marca de borrada que reenvían quien la borró y el autor (durante 60 días). Si alguien vuelve a publicar una borrada, se le recuerda. Los que tengan la 1.0.0 no ven los borrados hechos por otros.
- **Histórico:**
  - Lo reenvían el autor y el primero que lo hizo, para que llegue también a quien no estaba conectado.
  - Solo se aceptan entradas que envíe el autor o alguien que lo hizo, y lo que diga el autor manda.
  - El autor registra como *caducados* sus encargos de más de 14 días la próxima vez que se conecta.

### Mensajes

| Mensaje | Contenido |
|---|---|
| `W` / `V\|versión` | Pregunta y respuesta de versión (`/cg quien`) |
| `Q` | Pedir sincronización |
| `P\|…` | Profesiones: `nombre:nivel:máximo:tipo:icono;…` |
| `F\|metros` | Muerte por caída |
| `N\|nivel` | He subido de nivel |
| `C\|B\|…` | Movimientos del banco: `M,hora,quién,tipo,cobre` e `I,hora,quién,tipo,objeto,cantidad` |
| `C\|A\|…` | Alters: `idCuenta;principal;personaje,personaje…` (sin personajes = dejar de compartir) |
| `U\|tiradas\|ganador\|pregunta` | Ruleta (canal del grupo) |
| `C\|tipo\|i\|n\|trozo` | Mensaje largo troceado, de los tipos de abajo |
| ↳ `M` | Estadísticas: `clave=valor;…` |
| ↳ `D` | Mazmorras: `nombre=veces;…` |
| ↳ `E` | Frase de entrada |
| ↳ `O` | Encargo: `id~profesión~abierto~texto~ofertas` |
| ↳ `X` | Oferta: `autor~id` |
| ↳ `Z` | Encargo enviado: `autor~id~quienes` |
| ↳ `H` | Histórico: `autor~id~profesión~estado~cerrado~quienes~texto` (estado `d`/`c`/`e`) |
| ↳ `S` | Sugerencia: `id~abierta~texto~votantes` |
| ↳ `L` | Voto: `autor~id~1\|0` |
| ↳ `R` | Sugerencia borrada: `autor~id~quién` |

---

## 7. Datos guardados (`CalvitosGuildDB`)

| Clave | Contenido |
|---|---|
| `minimap` | Ángulo y si está oculto el botón |
| `levelAlerts`, `announceOwn`, `entranceAlerts`, `fallAlerts`, `orderAlerts` | Interruptores de avisos |
| `profs` | Profesiones de la hermandad: nombre → lista y fecha |
| `stats` | Estadísticas y mazmorras: nombre → métricas, mazmorras y fecha |
| `statIds` | Estadísticas fijadas a mano con `/cg asignar` |
| `myEntrance` | Tu frase de entrada, por personaje |
| `orders` | Encargos abiertos: `autor#id` → encargo |
| `ordersDone` | Marcas de *entregado* (14 días) |
| `orderHistory` | Histórico de encargos (30 días) |
| `accountId`, `myChars`, `mainChar`, `shareAlts` | Identificador de tu cuenta, personajes tuyos que han entrado con el addon, tu principal y si se comparten |
| `alts` | Cuentas de otros: id → principal y personajes |
| `bank` | Registro del banco por hermandad: dinero, objetos, acumulado y última lectura |
| `chatLog` | Últimos 100 mensajes del chat de hermandad |
| `suggestions` | Sugerencias: hermandad → `autor#id` → sugerencia |
| `suggestionsDeleted` | Marcas de sugerencias borradas: hermandad → `autor#id` → cuándo y quién |
| `dataRev` | Versión del formato de datos (migraciones) |

---

## 8. Estructura del código

| Archivo | Responsabilidad |
|---|---|
| `CalvitosGuild.toc` | Versión, datos guardados y orden de carga |
| `CalvitosGuild.lua` | Arranque, valores por defecto, migraciones, botón del minimapa, comandos `/cg` y diagnóstico de acciones bloqueadas |
| `Comm.lua` | **Único receptor** de mensajes ocultos: `ns.Send`, `ns.SendData`, `ns.dataHandlers`, `ns.msgHandlers`, `ns.OnSync`, `/cg sync`, `/cg quien`, `/cg debug` |
| `Banner.lua` | Aviso genérico en pantalla con cola (`ns.Banner`) y limpieza de texto (`ns.CleanText`) |
| `Professions.lua` | Leer, enviar y guardar profesiones; tipos e iconos de profesión |
| `Stats.lua` | Leer estadísticas y mazmorras, enviarlas, `/cg stats`, `/cg asignar` |
| `LevelUp.lua` | Avisos de subida de nivel y `/cg felicitar` |
| `Welcome.lua` | Bienvenida al entrar |
| `Entrance.lua` | Frases de entrada |
| `Fall.lua` | Detección y avisos de muertes por caída |
| `Roulette.lua` | Ruleta de casino del grupo |
| `Orders.lua` | Lógica y sincronización de encargos e histórico |
| `Suggestions.lua` | Lógica y sincronización de sugerencias |
| `Data/Raids.lua` | Contenido de la pestaña Raids (raids y bosses) |
| `Bank.lua` | Lectura, unión y sincronización del registro del banco |
| `Alts.lua` | Alters: lista de personajes de tu cuenta, envío y `ns.BuildAlts` |
| `Window.lua` | Ventana, pestañas, componentes de interfaz (`ns.UI`) y datos de la hermandad (`ns.GetRoster`, `ns.RosterMap`, `ns.ColorName`) |
| `OrderClose.lua` | Ventana *"¿Quién te lo hizo?"* |
| `Pages/*.lua` | Una pestaña cada uno: Members (1), Professions (2), Orders (3), Dungeons (4), Ranking (5), Suggestions (6), Raids (7), Chat (8), Bank (9) |
| `Media/*.tga` | Logo, círculo (discos de color) y piezas de la ruleta (gajo, madera, tapete, estrella, bola) |

**Limitaciones del cliente que condicionan el diseño:**
- `COMBAT_LOG_EVENT_UNFILTERED` está prohibido: provoca el aviso de *acción bloqueada*.
- `SetMask` no recorta las texturas, así que los círculos se pintan con `Media/circle.tga` coloreada (`UI.Disc`).
- Los mensajes ocultos tienen un máximo de 255 caracteres; por eso los largos se trocean.

---

## 9. Publicación

1. Sube `## Version` en `CalvitosGuild.toc`.
2. Añade los cambios a `CHANGELOG.md` y **actualiza este documento**.
3. Haz commit y push a `main`.
4. Crea y sube la etiqueta: `git tag vX.Y.Z` y `git push origin vX.Y.Z`.
5. GitHub Actions comprueba la sintaxis de todos los `.lua` (`check.yml`, también en cada subida a `main`) y, solo si pasa, `release.yml` empaqueta el addon y lo sube a CurseForge (proyecto 1849001).

`README.md`, `DESCRIPTION.md` y este documento no van dentro del addon publicado (ver `.pkgmeta`).
