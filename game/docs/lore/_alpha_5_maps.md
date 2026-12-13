# Los 5 Mapas Alpha — Dungeon Party

**Versión**: 0.1
**Fecha**: 2026-07-03
**Estado**: Cierra CLAUDE.md próximos pasos paso 4 (pendiente desde scope reset 2026-05-18).
**Fuente**: Entrevista de mundo con Joan — 2026-07-02/03. Ver `_mundo_entrevista.md` para el detalle.
**Regla editorial**: solo lo decidido en la entrevista. Lo no-decidido marcado ⌛.

> Filtro activo: *"¿esto sale en el video de 10 min del demo?"*
> P1 y la antesala de P2 salen en el video. P3/P4/P5 son boceto sin revisar en esta entrevista.

---

## Flujo de entrada + ciudad (decidido 2026-07-03)

**Flujo**:
1. Menú principal (Jugar / Opciones / Controles / Extras)
2. Crear personaje cross-mundos estilo Valheim — el PJ vive fuera del mundo; los mundos son saves
3. Selector de personajes estilo Diablo 2 — nombre / nivel / mini-preview equipado (ya implementado)
4. Selección de mundo — local para el demo; multiplayer post-demo = Steam (principal) + código de sala (fallback multi-plataforma)

**Ciudad hub**:
- **Nace con identidad chilena** (referencia: Valparaíso — cerros, casas de colores, palafitos, tejuela)
- La **multicultura se agrega con updates** a medida que el juego avanza y jugadores internacionales fomentan el estilo de su barrio
- **Cerca de la torre = ruinas** con flujo de gente (hubo una destrucción previa)
- **Pasado nivel 5**: la ciudad se reconstruye (world-state colectivo — implementación post-alfa)
- **Taverna** = spawn/dormitorio · **Gremio** = misiones/lore · **Comercio** = items básicos útiles hasta ~P5; después pierde peso vs crafteo/recompensas de dungeon (dungeon que regenera cada 6-12h — semilla post-alfa)
- **Intro estilo Genshin**: vuelta por la city → misión te manda a descubrir la torre; tutorial orgánico (un NPC que ofrece pelear y se va al primer hechizo)

---

## Los 5 Mapas — Tabla

| # | Nombre / Bioma | Feel | Clima | Mobs clave | Mini subjefes | Boss de zona | Transición salida |
|---|---|---|---|---|---|---|---|
| **P1** | Pradera Interior — ⌛ nombre oficial pendiente (Erindar: sin confirmar ni descartar) | "Pradera INMENSA — no esperabas que la torre fuera tan grande por dentro; hay vida, naturaleza dentro de ella." MUNDO HUMANO: fauna real, solo 2 entidades mágicas pasivas y conocidas | Luminoso-cristal, quieto | Lobos, pájaros cazando, mariposas, ratas, abejas, bandidos (intrusos). Candidatos alpha: oso territorial, cocodrilos en ríos, capibaras (neutral), depredador acechador en bosque denso, plantas/frutas recolectables | **Golem** — pasivo, dormido, despierta SOLO al ser atacado · **Oso** — territorial, ataca al verte | **King Slime** — en un trono dentro de una construcción chica (mini castillo / plazoleta ⌛), pelea OBLIGATORIA | Escalera que aparece detrás del trono al romperse o morir el rey (P2 está ABAJO — se desciende) |
| **P2** | ⌛ Nombre pendiente. (Los nombres de los pisos que hay en estos docs los puso el agente, no Joan: 2026-12-08) | Adentrarse en la FANTASÍA. Bosque oscuro con luz de luna llena, árboles con luces fluorescentes estilo Kimetsu. Tono místico/élfico, más oscuro que P1. Referencia sensación: "el bosque vivo que te observa" (Chiloé — feel, no catálogo literal) | Lluvia tormentosa / niebla | Búhos, serpientes entre arbustos, polillas gigantes. Criaturas: NATURALEZA CREADA endémica de la torre (criterio Axlin — NO se copian mitologías). Fichas de criaturas ⌛ | ⌛ por definir | ⌛ por definir | — |
| **P3** | **La Caverna que se Seca** (declarado 2026-12-08) | Caverna amplia que empieza húmeda y termina seca: la roca pierde moho y gana costra a medida que el jugador avanza. No es cambio de escenario, es un gradiente dentro del piso | Húmedo → árido | ⌛ fauna de humedad al principio, de sequedad al final | ⌛ | ⌛ | El techo se abre: una boca de piedra y del otro lado no hay sombra, hay arena |
| **P4** | **El Desierto → montaña** («Al-Samum» es nombre del agente) | Tormenta de arena y, al final, la arena **empieza a subir**: dunas → roca → montaña → nieve. Es la única subida del calentamiento | Árido → frío | Djinn de arena, escorpión, serpiente, esfinge (boceto) | ⌛ | Rey Djinn (boceto) | La línea de nieve: se cruza caminando cuesta arriba |
| **P5** | **El Hielo — cripta nórdica y segunda ciudad** (declarado 2026-12-08; «Jötunheim» es nombre del agente) | Glaciares y ruinas a escala de gigante, noche con aurora boreal, la cripta que ya existía antes de que llegara nadie, y arriba la **segunda ciudad** del juego, que crece con el post-intro | Frío | Jötunn menor, lobo ártico, cuervos exploradores, araña de hielo (del boceto de Jotunheim) | Jarl-Jötunn (boceto) | **El Cuervo** — jefe de RANGO, cierra el calentamiento | No hay piso siguiente: la cripta da al Umbral, que es post-intro |

Fichas por piso en `game/docs/lore/_floor_sketches.md` (P3 y P5 reescritos el 2026-12-08; el Umbral
pasó a ser post-intro).

---

## El camino hasta el Cuervo (el recorrido del calentamiento)

> **Declarado por Joan el 2026-12-08.** Esto es el esqueleto del recorrido; las mecánicas marcadas
> «propuesta» no están decididas y las marcadas ⌛ no existen.

**La forma: se baja tres veces y se sube una.** P1 es una pradera dentro de una caverna; P2 y P3 son
descensos; P4 empieza en el punto más bajo de todo el juego —la arena— y termina **subiendo** una
montaña hasta la línea de nieve; P5 está arriba, en el hielo. El Cuervo está en la cima, no en el fondo.

Por qué esa forma funciona: el jugador empieza cayendo hacia lo desconocido y termina subiendo a un
lugar donde ya vive gente. La segunda ciudad está arriba porque es el punto al que la gente **puede**
llegar — y el descenso previo es lo que hace que llegar se sienta ganado.

| Tramo | Cómo se entra | Qué lo cierra | Lo que enseña (propuesta) | Qué cambia en el mundo al salir |
|---|---|---|---|---|
| P1 Pradera | desde la ciudad, a pie | **King Slime**; escalera detrás del trono | movimiento y combate: lo familiar | aparecen caminos de la aldea hacia la torre |
| P2 Bosque | la escalera que baja | ⌛ jefe (El Vigilante era boceto del agente) | orientación con vista reducida y santuarios | llega gente nueva a la aldea |
| P3 Caverna | la grieta al fondo del bosque | ⌛ | leer el entorno: el agua que se va | caminos humanos más directos dentro de la torre |
| P4 Desierto → montaña | la boca de piedra del final de P3 | ⌛ jefe de zona (Rey Djinn era boceto del agente) | calor primero, frío después; ascenso | la aldea pasa a asentamiento |
| P5 Hielo, cripta, ciudad | la línea de nieve, caminando cuesta arriba | **El Cuervo** | la ciudad como hub: tienda, gremio, dormir | la segunda ciudad queda establecida |
| Post-intro | la cripta, detrás del Cuervo | — | — | — |

**Nada de esto está implementado.** Los `floor*.gd` siguen con los biomas viejos; el orden de la tabla
es diseño, no código.

---

## P1 → P2: Boss + Transición en detalle

> **Corrección 2026-11-27 (Joan):** la versión anterior de esta sección ("King Slime al frente de
> un acantilado, descenso por el borde") NO tiene respuesta de Joan que la respalde en
> `_mundo_entrevista.md`; fue una síntesis del agente escrita como decisión. Queda reemplazada por
> lo que sigue, que sí es de Joan.

**La pradera** (Joan, 2026-11-27): se ve como una pradera ilimitada o muy grande, normal; recién al
acercarte a la muralla te das cuenta de que hay muro y no es infinita. El terreno es real e
irregular (claros, bosques, ríos que van a alguna parte), NO un platillo que converge al centro.

**King Slime** (Joan, 2026-11-27):
- Está en un **trono**, dentro de una construcción chica de la pradera: mini castillo, plazoleta,
  pabellón o patíbulo (⌛ cuál de esas).
- Pelea **OBLIGATORIA** — el boss ES el paso.
- Al romperse el trono o morir el rey, **detrás del trono aparece una escalera que baja** al P2.
- Con el mundo evolucionado (world-state), esa misma construcción se ocupa con **NPCs**.

**El agua** (Joan, 2026-11-27): los ríos terminan en un **pozón**, no un lago grande: un lugar donde
se acumula el agua de varios cauces, como un oasis dentro de la pradera. Lectura física: es una
cuenca cerrada en un bajo del terreno; no tiene salida y pierde agua por infiltración, así que el
terreno alrededor es más húmedo y verde (juncos, barro, pasto más alto) que la pradera seca.

**Abierto ⌛**: dónde queda la construcción en la pradera; si el núcleo de cristal (desbloqueo
world-state colectivo) se mantiene; la secuencia exacta de bajada; dónde queda el pozón.

**Aspecto King Slime**: ⌛ pendiente-referencia visual de Joan. Para el demo alcanza el modelo actual + material iridiscente/denso.
**Ataques/fases**: ya diseñados (4 fases implementadas) — ver implementación existente.

---

## P2 — Alcance del Demo

El demo incluye la **antesala del P2** (~un cuarto de la historia del segundo piso, gancho para lo que viene):
1. Cruce post-boss → bajada por la escalera detrás del trono
2. 2-3 min de bosque (cambio sensorial total: lluvia, oscuridad, árboles con luces fluorescentes)
3. Algo te observa (silueta que desaparece)
4. Corte "continuará"

Es el **shot más caro del demo**. Va después de que P1 esté video-ready.
**Primer candidato a recorte** si aprieta el tiempo — fallback: solo el descenso como cliffhanger.

---

## Principios del sistema de torre (decididos 2026-07-03)

1. **Climas por piso = identidad**: cada piso tiene clima propio (P1 = luminoso/cristal/quieto · P2 = lluvia tormentosa/niebla · P3 = caverna húmeda que se seca · P4 = arena que sube a montaña · P5 = hielo con aurora). Actualizado 2026-12-08.
2. **Torre bidireccional**: la torre se recorre hacia arriba Y hacia abajo. P1→P2 y P2→P3 = descenso; P4 = el punto más bajo y luego **ascenso** a la nieve; P5 = arriba. El Cuervo está en la cima. Actualizado 2026-12-08.
3. **Gradiente humano → fantasía**: P1 = mundo humano (fauna real, 2 entidades mágicas) · P2+ = naturaleza creada, fantasía creciente. Clarifica el "gradiente de realidad" del canon previo.
4. **World-state colectivo del gate**: el núcleo del King Slime abre el paso P1→P2 para todo el servidor — modelo Valheim por mundo
5. **Early access incremental**: el juego se actualiza y la historia crece con cada update (estilo Valheim / Hades / Vampire Survivors)

---

*Entrevista Joan 2026-07-02/03. Cierra CLAUDE.md próximos pasos paso 4.*
