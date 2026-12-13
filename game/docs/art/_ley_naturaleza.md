# La lógica de la naturaleza — la ley que explica cada cosa que se coloca

Regla de Joan (2026-12-08): **nada está porque sí.** Todo lo que el jugador ve tiene un motor que lo
explica, y si no puedes nombrar el motor, no se coloca. Bajo un árbol hay sombra; la sombra da refugio;
el refugio trae insectos, aves, plantas que no resisten el sol y hongos. La cadena se puede seguir, y
seguirla es el trabajo.

Esto no es ambientación: es el mismo criterio que el estudio de desgaste aplica a una tabla de moho,
pero sobre el mundo entero. Y es multiplicación otra vez — un puñado de motores produce todos los
props, todos los spawns y toda la variación, en vez de decidir objeto por objeto.

---

## 1. Los seis motores

| Motor | Qué hace físicamente | Qué produce (cadena) | Se mide como |
|---|---|---|---|
| **Agua** | humedad lateral, sedimento, temperatura estable | juncos y pasto alto en el borde; árboles con raíz al aire; piedras redondeadas en el cauce y angulosas fuera; animales que beben; depredadores cerca del agua | distancia al cauce; cobertura de vegetación húmeda |
| **Sombra** | baja la radiación y la evaporación | suelo más fresco y húmedo; musgo y helechos; insectos; aves insectívoras; hongos sobre madera muerta; plantas que no resisten el sol | % de cobertura de dosel sobre el punto |
| **Sustrato** | dónde se puede arraigar | líquenes en roca desnuda; musgo solo donde hay suelo; raíces que levantan piedra | tipo de suelo bajo el punto |
| **Pendiente** | el agua escurre y arrastra | grava y roca en pendiente; nada de moho en la cara que escurre; cárcavas | gradiente local |
| **Viento / exposición** | seca, pule y deposita | aristas pulidas de un lado; nieve solo en caras al cielo; árboles inclinados; salitre en la cara que recibe | orientación de la cara |
| **Tiempo** | la colonización tarda | madera nueva sin musgo aunque esté mojada; madera vieja colonizada; el desgaste cuenta años, no humedad | edad relativa del objeto |

**El orden importa**: agua y sombra deciden *qué puede vivir*; sustrato y pendiente deciden *dónde*;
viento y tiempo deciden *cómo se ve*. Un objeto que falla en el primero no se arregla con el último.

---

## 2. El ejemplo de Joan, entero

**Sombra de un árbol.** El árbol proyecta sombra → la sombra baja la radiación y la evaporación → el
suelo bajo el árbol queda más fresco y húmedo que el pasto de al lado → ahí crecen musgo, helechos y
plantas de sombra → los insectos se refugian → las aves insectívoras vienen a comer → los hongos
aparecen en la madera muerta que cae → y el jugador, sin que nadie le diga nada, entiende que ese
lugar es distinto del pasto abierto.

Qué significa para el juego, en concreto:

- **Props**: bajo cada árbol grande hay una probabilidad de helechos, hongos y pasto bajo; fuera del
  dosel, pasto alto y seco. No es aleatorio: es función de la cobertura.
- **Spawns**: los insectos y las aves no se reparten por el mapa, se concentran donde hay dosel. Eso
  hace que el bosque se sienta vivo sin subir la densidad global.
- **Desgaste**: el musgo solo aparece donde hay sombra **y** tiempo. Un tronco recién caído en el
  mismo lugar está limpio.
- **Lectura del jugador**: la sombra se vuelve información — dónde descansar, dónde hay que mirar.

---

## 3. Lo que ya está implementado (la ley existe a pedazos)

No hay que inventar el sistema: el piso 1 ya calcula dos de los motores.

- `_wetness_at(x, z)` — humedad por distancia al cauce (`floor1_prairie.gd:2013`).
- `_dryness_at(x, z)` — sequedad por ruido y humedad (`:2026`).
- `p1_terrain.gdshader` — usa esos dos campos por vértice (UV2.x mojado, UV2.y seco) para mezclar
  pasto, seco, barro y grava; el shader ya sabe dónde está el agua aunque el jugador no la vea.
- `_scatter_stream_reeds()` (`:5379`) — juncos en la orilla: agua → vegetación de borde.
- `_scatter_understory_mushrooms()` (`:7004`) — hongos bajo los árboles: sombra → hongos.
- `_scatter_stream_banks()`, `_scatter_stream_channel_rocks()`, `_scatter_stream_trees()` — sedimento
  y cauce tratados por separado.

O sea: **agua y sombra ya funcionan**. Faltan sustrato, pendiente, viento y tiempo, que son los que
explican el desgaste y las caras.

---

## 4. La regla de aprobación (lo que evita el «porque sí»)

Cada prop, cada spawn y cada mancha de desgaste se anota con **su motor y su cadena**. Si un elemento
no puede nombrar los dos, no entra al mapa:

| Elemento | Motor | Cadena | Se verifica con |
|---|---|---|---|
| juncos en la orilla | agua | humedad lateral → raíz en suelo blando | distancia al cauce < 3 m |
| hongos bajo el árbol | sombra + tiempo | dosel → humedad → madera muerta | cobertura de dosel y edad del tronco |
| líquenes en la roca | sustrato | roca desnuda, sin suelo | tipo de superficie |
| arena apilada en la base | viento | el viento deposita al pie del obstáculo | orientación respecto al viento |
| madera sin musgo | tiempo | colonización reciente | edad relativa vs vecinos |

Y el control, igual que en el estudio de desgaste: **se busca un caso que DEBE fallar.** Un prop en
pasto abierto sin dosel y sin agua que tenga musgo es un error, y el verificador tiene que encontrarlo.
Si el verificador no encuentra nada, no es que el mapa esté limpio: es que el verificador está ciego.

---

## 5. Qué NO es esta ley

- **No es simulación.** No hay ecosistema corriendo: hay reglas que se leen. El jugador no necesita
  que el ave coma insectos de verdad, necesita que el ave esté donde estaría.
- **No es física real.** Es una excusa coherente y legible; si la regla real no se lee a la distancia
  de juego, se exagera (misma decisión que con el desgaste por tiempo).
- **No decide el arte.** Decide la colocación y el desgaste; la forma y el color siguen siendo de Joan.

---

## 6. Cómo se sigue

1. Los seis motores se calculan como campos sobre el terreno (agua y sombra ya están; faltan cuatro).
2. Los props y los spawns declaran qué campo consumen.
3. El desgaste (V1–V7 del estudio) usa esos campos en vez de números sueltos.
4. Un verificador recorre el mapa y lista lo que no tiene motor. Su primera corrida **debe** encontrar
   algo, o no sirve.

---

## 7. Acotado a una sola regla: la madera muerta

Decisión de Joan (2026-12-08): no se implementan los seis motores. Se acota a lo que la naturaleza
esperaría, con **dos campos y una tabla**. La madera muerta es el caso de prueba.

**Los dos campos** ya existen o son baratos: **humedad** (`_wetness_at`, ya en el código) y **luz**
(¿está bajo dosel o a cielo abierto?).

| Madera muerta en... | Qué pasa | Qué se ve | Cobertura de verde (medida) |
|---|---|---|---|
| **bosque, bajo dosel** | no se seca: la colonización gana | musgo y helechos encima, hongos, se pudre blanda | **70,9 %** (tronco podrido en el suelo del bosque, foto CC0) |
| **claro o suelo mojado a cielo abierto** | se moja y se seca en ciclos: no alcanza a colonizar | madera gris, hierba alrededor, insectos debajo; poco o nada de musgo | **1,9 %** (pasarela de madera mojada, foto CC BY) |
| **árido o sol directo sostenido** | se seca: la colonización no ocurre | madera blanqueada y agrietada, arena en las juntas; refugio de insectos y reptiles, no de plantas | **0,0 %** (madera desgastada seca, librería) |

Lo que estos tres números dicen, y es lo que hace la regla barata: **el agua sola no produce musgo; la
sombra sostenida sí.** Los tres casos tienen agua disponible en algún momento. Lo que separa el 70,9 %
del 1,9 % es la luz.

### Cómo se aplica (una condición, no un sistema)

- Un tronco bajo dosel **debe** tener verde y hongos; si está limpio, es un error.
- Un tronco a cielo abierto **no debe** tener musgo; si lo tiene, es un error.
- El mismo criterio sirve para el P2 (todo bajo dosel), el P4 (todo a cielo abierto) y el P5 (a cielo
  abierto pero con nieve, que es otro estado, ⌛).

### Lo que ya está y lo que falta (medido en el código)

- **Hongos**: `_scatter_understory_mushrooms()` (`floor1_prairie.gd:7004`) ya recorre `_tree_positions`
  — o sea, ya usa la sombra. Bien.
- **Árboles muertos**: `_scatter_dead_trees()` (`:6939`) usa `_random_open_pos()` → `_is_open_ground()`
  (`:7385`, `:7400`), que comprueba borde, entrada, agua y claros de POI, **pero no el dosel**. Hoy un
  tronco puede caer bajo el árbol o en medio del pasto abierto y verse exactamente igual. Es el primer
  caso que un verificador encontraría.

---

## 8. Primera pasada del verificador (estática, P1)

Pasada del 2026-12-08 sobre las **14 funciones de dispersión** de `floor1_prairie.gd`: para cada una,
qué campo del terreno consulta antes de colocar.

**Resultado: 12 de 14 consultan al menos un campo natural; 2 no consultan ninguno.**

| Función | Campos que consulta | Veredicto |
|---|---|---|
| `_scatter_stream_reeds` | humedad, sequedad, micro-bioma, sombra, árboles | ejemplar |
| `_scatter_stream_banks` / `_channel_rocks` / `_stream_trees` | ancho del cauce, cota del agua, radio del muro | agua, correcto |
| `_scatter_ground_detail` | bosque, humedad, roca | correcto |
| `_scatter_biome_belts` / `_forest_patches` | bosque, agua | correcto |
| `_scatter_cluster` / `_clumps` | agua | correcto |
| `_scatter_understory_mushrooms` | árboles, roca | correcto |
| `_scatter_outcrop_rocks` | roca (outcrop) | correcto |
| **`_scatter_dead_trees`** | **ninguno** (solo POI y borde) | **sin motor** |
| **`_scatter_pool`** | **ninguno** (solo POI y borde) | **sin motor** |

### Corrección de mi primera pasada

La primera pasada dio cuatro «sin motor» y estaba mal: buscaba los nombres equivocados y no veía
`_forest_at` ni `_outcrop_noise`. Los instrumentos ciegos también fallan hacia el otro lado —dan
faltantes que no existen— y eso se detecta leyendo la función, no el resumen. Quedan dos, y son dos.

### El caso de la madera muerta, resuelto por el propio código

`_shade_at(x, z)` **ya existe** (`floor1_prairie.gd:5858`): devuelve 1.0 justo debajo de un árbol y
baja a 0 a los 12 m. Y `_humidity_at(x, z, pois)` también (`:5837`, humedad por distancia al cauce).

O sea que la regla de §7 no necesita código nuevo: `_scatter_dead_trees` debería consultar
`_shade_at()` y, según el valor, pedir el estado de madera que corresponda (colonizada bajo dosel,
gris a cielo abierto). Los hongos ya lo hacen. Los troncos son los únicos que no.

**Aviso al tocarlo**: cambiar la condición de colocación cambia cuántos tiros da `_random_open_pos` y
con eso el stream de RNG de todo el mapa (el propio código lo advierte en `:6940`). La pradera se
regenera entera; no es un cambio neutro.

**Decidido por Joan el 2026-12-10: no se aplica todavía.** Primero se rediseñan los escenarios
(bocetos y mapas), y la regeneración de la pradera se hace una sola vez con ese rediseño encima.
Aplicarlo ahora gastaría la regeneración para un mapa que va a cambiar.
