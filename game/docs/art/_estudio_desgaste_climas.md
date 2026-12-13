# Estudio de desgaste por clima — lista de estudio (v2)

Instrumento de producción, no un doc de arte. Objetivo: sacar de referencias reales (Megascans,
CC0, fotos propias) las **reglas de desgaste**, convertirlas en números, y que un mismo prop sirva
en todos los pisos variando cuatro parámetros.

Regla que manda (decisión de Joan, 2026-12-08, `#3369`): **multiplicación, no suma.** Un prop ×
tres regímenes = tres piezas de contenido al costo de una malla y una tabla de números.

**v3 — corregida el 2026-12-08 con la segunda precisión de Joan.** La v2 ponía el hielo al final del
P4 y hacía del P5 un «vacío de dimensiones». No: **el P5 es el hielo con nieve**, una cripta nórdica
donde aparece el Cuervo y donde vive la **segunda ciudad** del juego, que evoluciona con el
post-intro. Y el marco que ordena todo el tramo: los cinco primeros pisos son el **calentamiento**
(mecánicas y dinámicas); lo personalizado viene después.

**v2** seguía el código (`floor3_jotunheim` = hielo, `floor4_alsamum` = desierto) y quedó al revés.
Lo que dice el código hoy sigue anotado abajo, porque un doc que contradice al código sin decirlo es
una trampa.

---

## 1. La escalera declarada (Joan, 2026-12-08)

| Piso | Qué es | Régimen | Lo que manda |
|---|---|---|---|
| P1 Pradera | pradera interior con techo de caverna y «diamante» de luz; lo ya construido | templado-húmedo | moho arriba, línea de agua abajo, nada de sol |
| P2 Bosque | mágico e inmersivo: vida densa, vista reducida, **santuarios escondidos**; flora extravagante de Chile (formas exóticas, colores vibrantes) = la magia del juego | húmedo, sin sol | hongo, liquen, brillo; el color es del material, no del desgaste |
| P3 Caverna | caverna amplia y húmeda que **se va secando** hacia el piso 4 | húmedo → árido | el gradiente: la misma roca pierde moho y gana costra |
| P4 Desierto | arena que **se convierte en montaña**; la montaña es la subida hacia la nieve | árido → frío | abrasión de arena, después roca desnuda |
| P5 Hielo | **hielo con nieve, cripta nórdica**, el Cuervo y la **segunda ciudad** del juego | frío | escarcha, hielo-deshielo, piedra de cripta |

Marco que puso Joan: **P1–P5 son el calentamiento** (aprender mecánicas y dinámicas del juego). Lo
personalizado empieza después. Presupuesto de arte consecuente: en estos cinco pisos se gasta lo
suficiente y reutilizable; el detalle de autor va al post-intro, salvo en los dos lugares que son
identidad de verdad: la cripta del Cuervo y la segunda ciudad.

Lo importante de esta escalera: **no son cinco climas, es un eje con dos costuras.** La humedad baja
(P2 → P4) y el frío sube (P4 → P5, hasta la ciudad de hielo). Por eso el estudio no se hace por piso
sino por **tres regímenes** y **dos costuras**; los pisos son valores en ese eje.

Estado del código hoy, que **no** coincide y no se toca sin el ok de Joan: `game/scenes/levels/`
tiene `floor3_jotunheim.gd` (hielo, sol a −28°), `floor4_alsamum.gd` (desierto, sol a −72°) y
`floor5_umbral.gd` (vacío sin niebla); `lore/_alpha_5_maps.md:38-40` marca P3/P4/P5 como ⌛ sin
revisar; `lore/_floor_sketches.md:181` hace helar el final del P2 y pone Jötunheim en P3. Con la
escalera nueva el hielo se muda del P3 al **P5**, el P3 pasa a caverna y el P4 a desierto→montaña.

### 1.1 La evolución del mundo (declarada 2026-12-08)

El mundo tiene **niveles**, y suben con el piso más profundo que descubriste, no con el reloj:

- **Dentro de la torre**: al principio las rutas son naturales, del terreno o de los mobs del piso;
  cuando el mundo sube aparecen **caminos humanos más directos**. El jugador es descubridor: la
  torre se civiliza a medida que la conoce.
- **Fuera de la torre**: al principio es una **aldea** a la que «le llegó una torre»; cuando el
  mundo sube, la gente se entera y se muda buscando aventura, y la aldea pasa a asentamiento.
- **Multi jugador**: el nivel es del mundo. Si Joan juega solo y después invita, el que entra entra
  a un mundo más avanzado, no a uno nuevo.

Esto ya existía como concepto (`world-state` colectivo, modelo Valheim, post-alfa) y tiene **un solo
ejemplo escrito**: «con el mundo evolucionado, esa misma construcción se ocupa con NPCs»
(`_alpha_5_maps.md:63`). No hay escalera de niveles ni nada en código: `world_state` no aparece en
ningún `.gd`.

**Por qué importa para el desgaste**: la diferencia entre el nivel 1 y el 3 se ve sobre todo en V7 y
en la capa de caminos, no en assets nuevos. Si cada nivel trae su propio set de arte, el costo es
×5; si es una capa de decals de camino + visibilidad de props + una tabla de V7, el costo es una
tabla. Es el caso más limpio de multiplicación que tiene el proyecto.

**Decidido por Joan el 2026-12-10: tres niveles de mundo, no cinco.** Se agrupan como «nadie ha
venido», «llega gente» y «asentado»; cada nivel cuesta una capa de caminos y una lista de props que
aparecen, y los tres cubren los quiebres. La tabla de V7 y la capa de caminos se escriben para esos
tres, no para los cinco pisos.

---

## 2. Las seis variables de desgaste

Toda la tabla se llena con estas seis y nada más.

| # | Variable | Unidad | Cómo se mide en la referencia |
|---|---|---|---|
| V1 | Cobertura biológica (moho, liquen, hongo) | % del área del objeto | máscara de tono (§4) |
| V2 | Línea de agua / humedad ascendente | fracción de la altura (0–1) | altura del borde oscuro ÷ altura total |
| V3 | Decoloración solar | ΔL* en CIELAB | cara expuesta vs cara protegida |
| V4 | Abrasión mecánica (arena, hielo, viento) | mm de redondeo ÷ espesor | radio del borde ÷ espesor de la pieza |
| V5 | Fisuración por ciclo húmedo-seco o hielo-deshielo | nº de grietas/dm² y ancho en mm | conteo en 100×100 mm |
| V6 | Óxido / sal / costra | **diferencia** contra control limpio del mismo material | máscara de tono, ver §4.1 |
| V7 | **Huella humana** (suelo pisado, umbral gastado, hollín, reparación con otro material, marcas) | % del área + orientación, y nº de reparaciones visibles | conteo sobre la foto; es la variable que separa «nadie ha venido» de «aquí vive gente» |

**La orientación es dato, no adorno.** «Óxido 4 %» no sirve; «4 %, en tornillos y borde inferior» sí.

---

## 3. Lista de estudio: 3 regímenes × 3 objetos, más 2 costuras

Tres objetos: **madera estructural, piedra/sillar, hierro forjado**. Son los que existen o van a
existir en todos los pisos, que es lo que hace la comparación posible. Dos referencias por ficha
como mínimo (una escaneada y una CC0 o foto propia).

### Régimen HÚMEDO — P2 bosque y P3 caverna (difieren en luz, no en humedad)

| Objeto | Qué mirar | Qué medir | Va a |
|---|---|---|---|
| Madera estructural | moho en cara superior, podredumbre al contacto con el suelo | V1, V2, V6 | `COLOR_*` de madera + máscara de moho |
| Sillar | base oscurecida, aristas vivas si nadie las golpea | V2, V4 (≈0), V6 | `COLOR_RUIN` / `COLOR_ROCK` |
| Hierro forjado | óxido en juntas y en el apoyo, no en la cara de arriba | V6 con orientación | familia de metal |

### Régimen ÁRIDO — P4, primera mitad (arena)

| Objeto | Qué mirar | Qué medir | Va a |
|---|---|---|---|
| Madera blanqueada | decoloración total, vetas abiertas, cero moho, arena en juntas | V3 alto, V1 ≈0, V4 | madera árida |
| Sillar / adobe | salitre, arena apilada en la base, caras cortadas por el viento | V6, V4, V2 | roca árida |
| Metal | brillo en caras al viento, polvo arriba, óxido solo donde se junta agua | V4, V6 | metal árido |

### Régimen FRÍO — P5 (nieve, cripta nórdica, el Cuervo y la segunda ciudad)

Aquí el desgaste no es de un piso de paso: es de un lugar donde la gente vive. Se estudia hielo y
nieve, y además los materiales de cripta y de ciudad, porque es la única zona del calentamiento con
arquitectura de verdad.

| Objeto | Qué mirar | Qué medir | Va a |
|---|---|---|---|
| Piedra | escarcha solo en caras al cielo, aristas rotas por congelación | V5, V6 con orientación, V4 | roca fría |
| Madera partida | grietas longitudinales, astillas en las puntas | V5, V4 | madera fría |
| Hierro | escarcha, poco óxido (frío seco), brillo apagado | V3, V6 | metal frío |

### Costura A — P3 → P4 (el secado)

La misma piedra en tres puntos del gradiente: húmeda (moho alto, V2 alto), secándose (manchas, costra
incipiente), seca (V1 = 0, V6 = sal). **Criterio:** puestas en fila, se lee el recorrido sin cambiar
de modelo.

### Costura B — P4 → P5 (la congelación y el Cuervo)

Arena → roca desnuda → nieve en la misma vista; el umbral donde aparece el Cuervo es el punto de
congelación. **Criterio:** el jugador cruza andando y no ve una línea, ve un cambio.

---

## 4. El instrumento (medir, no mirar)

`game/tools/desgaste_medir.py`: cobertura por máscara de tono, con `--zona` y `--autotest` (tres
controles positivos: musgo, óxido, arena).

1. **Denominador = píxeles del objeto**, nunca del lienzo (usa el alfa).
2. **Control positivo obligatorio.** Piedra de desierto DEBE dar V1 ≈ 0 %; si da 20 %, la máscara mide
   sombra o polvo y el instrumento está ciego (`probe_with_control.py`, LECCIONES 3 y 12).
3. **V2** se reporta como fracción de la altura, no en milímetros sueltos.
4. **V6** se reporta como diferencia contra un control limpio del mismo material (§4.1).
5. La paleta final se samplea de la malla construida, nunca del doc (`sample_base.py`).

### 4.1 Estado del instrumento (probado el 2026-12-08)

Los tres controles disparan y no se pisan. Dos defectos aparecieron midiendo de verdad:

- **El fondo transparente inflaba el denominador.** Los renders de material traen ~30 % del lienzo
  transparente; contar esos píxeles bajaba la cobertura un tercio. Corregido: la misma foto dio
  30,60 % antes y **44,35 %** después.
- **El rango de «óxido» se come la arena seca.** En una foto de arena CC0 (`Ground054`) marcaba
  **37,95 %**. Por eso V6 nunca va en absoluto: va como diferencia contra un control limpio del mismo
  material.

Primera fila real, con CC0 de descarga directa y sin cuenta: musgo sobre tierra húmeda (`Ground037`)
**44,35 %**; arena (`Ground054`) **0,00 %**. El control negativo se cumple.

---

## 5. Formato de salida (una fila por objeto y régimen)

| régimen | objeto | ref 1 | ref 2 | V1 % | V2 0–1 | V3 ΔL* | V4 mm | V5 nº/dm² | V6 Δ% + dónde | nota de ojo |
|---|---|---|---|---|---|---|---|---|---|---|
| húmedo (P1) | madera estructural — material | ambientCG `WoodSiding008` (madera desgastada seca) | ambientCG `Ground037` (superficie con musgo) | **0,0 % / 44,35 %** | ⌛ | ⌛ | ⌛ | ⌛ | ⌛ | la referencia seca no tiene una sola mota de verde; la húmeda está tapada de musgo |
| húmedo (P1) | madera estructural — foto | Wikimedia Commons, tronco podrido con liquen y musgo (CC0), recortado al tronco | Wikimedia Commons, pasarela de madera mojada (CC BY 2.0), recortada a las tablas | **70,9 % / 1,9 %** | ⌛ | ⌛ | ⌛ | ⌛ | ⌛ | el tronco está colonizado casi entero; la tabla mojada casi no tiene verde |

**Primera pasada del P1 (2026-12-08).** Se midieron tres maderas CC0 de descarga directa y una
superficie con musgo, sin cuenta y sin Blender: `WoodSiding008` (0,0 % de musgo), `Wood099` (0,0 %),
`Wood096` (0,0 %, con 17,1 % de «sal» en las zonas claras) y `Ground037` (44,35 % de musgo). El
control funciona: una madera seca da cero y una superficie con musgo da 44.

**El par de fotos enseña más que el par de materiales.** Medido el 2026-12-08 sobre fotos reales de
Wikimedia Commons (licencias libres, descarga directa, sin cuenta): un tronco podrido en el suelo del
bosque da **70,9 %** de cobertura verde recortando la zona del tronco (y da lo mismo recortar más o
menos: 70,93 % y 70,45 %), mientras una pasarela de madera mojada da **1,9 %**. O sea: **estar mojado
no produce musgo; estar colonizado sí.** La humedad es la condición, el tiempo es la causa.

Consecuencia para el P1 (propuesta): si un jugador cruza el piso en veinte minutos, el desgaste por
tiempo no se va a leer solo — hay que exagerarlo o atarlo a algo que el jugador vea cambiar (el agua
que baja, el musgo que se apaga hacia el P4).

**Procedencia y licencias:** Wikimedia Commons sirve para esto y es la fuente limpia — las fotos se
pueden medir y citar, y algunas son CC0. Google Imágenes sirve para *mirar*, pero sus fotos tienen
dueño: no se descargan al proyecto ni se usan como textura.

**El hueco que apareció:** en CC0 no hay madera estructural *con musgo* — la búsqueda «wood moss»
devuelve madera desgastada, no madera colonizada. Para la fila del P1 hace falta una foto propia de
madera húmeda o una ficha de Megascans. Eso ya es dato: la referencia que falta no es de forma, es de
situación.

**Lección para el estudio:** el nombre del archivo no prueba el fenómeno. `WoodSiding008` salió de una
búsqueda con «moss» y no tiene musgo; el medidor dijo 0 % y tenía razón. Antes de anotar una fila, se
mira la imagen.

De ahí salen los **cuatro números por régimen** que pide el shader (moho, agua, abrasión, costra) y
la orientación de cada uno.

---

## 6. Dónde aterrizan los números

- P1: `_make_material()` (`floor1_prairie.gd:7826`) es el único punto de material de las superficies
  procedurales y tiene 21 constantes `COLOR_*`.
- P2–P5: `BiomeConfig` centraliza cielo, niebla, sol y suelo; el desgaste de props debe colgar de ahí.
- **Falta una pieza de código, y es una sola**: el shader toon acepta hoy `albedo_color` y color de
  vértice. Para desgaste por máscara hace falta un atributo por vértice de 4 canales (moho, agua,
  abrasión, costra) o reutilizar UV2, como ya hace `p1_terrain.gdshader` (UV2.x mojado, UV2.y seco).
  Se propone UV2 por reutilizar lo que ya existe.
- Ningún escaneo entra al juego como arte: se estudia, se anota el número, y el prop se pinta con la
  paleta del piso.

---

## 7. Qué NO hace este estudio

- No modela nada. No cambia ningún `.blend`.
- No renombra pisos ni toca `floor*.gd`: la escalera nueva está declarada, no implementada.
- No requiere la cuenta de Epic ni la biblioteca completa: alcanzan fichas públicas y CC0 de descarga
  directa.
- No fija gustos: la dirección de arte sigue siendo de Joan. Esto solo mide desgaste.
