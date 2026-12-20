# PREFLIGHT -- rana de estanque P1: modelo real = rana chilena (Calyptocephalella gayi)

Cada punto se llena ANTES de generar. `start_asset.py` no registra el asset con un punto
en PENDIENTE o vacío, y Blender no corre hasta que Joan lo aprueba desde su terminal.
Editar este archivo después de aprobado anula la aprobación.

2.ª pasada, Hermes 2026-12-15: incorpora la revisión de Claude (22:41) y las decisiones de
Joan (23:13 y 23:22): rana de 13 cm de alto, huye como conejo y no ataca, zona de golpe
del doble, vida 2 golpes a mano vacía / 1 con arma básica, caza insectos con la lengua,
fauna con vida propia (Rain World). No commitea: los cambios de `frog.*` los coordina
Claude. Se le muestra a Joan para su aprobación desde su terminal.
3.ª pasada, 2026-12-16 00:40: hitbox decidido por Joan = **0,26 m de alto** (el doble del
alto de 0,13 m): esfera r 0,13 m, centro y 0,13 m (cubre y 0..0,26). Figura a escala:
`game/docs/art/_references/frog/hitbox_rana_26cm.png`.
4.ª pasada, Hermes 2026-12-18: Joan decidió que la rana va primero y que se juzgue por lo
real (forma, movimiento y animación definidos). Esta pasada aplica la revisión de Claude
del 18-dic: punto 1b con capturas de juegos terminados; nota de aprobación real (8);
estudio de movimiento con fuentes (punto 0c); las 5 animaciones definidas con duración,
cuadros, poses y fuente; M12 con número; corregidos la etapa 4 (colisión 0,13/0,13), M13 y
la pregunta 1 (galería, no diario); agregada la lengua de 0,25 m a las preguntas. Por
decisión de Joan (18-dic), lo que la rana hace en el mundo (comer/refugio/huida y sus
necesidades en `frog.gd`) queda fuera de esta tanda: esta tanda es el modelo y sus
animaciones; la vida 30, el daño 0 y el comportamiento se aplican después, cuando la
galería sea más amplia.
5.ª pasada, 2026-12-18 (tarde): aplica la revisión de Claude del 18-dic: cada número de
movimiento queda declarado como referencia de otra especie y se justifica el despegue de
0,23 s frente a 0,68 s; `MOB_SCALE` de la tortuga corregido a 3.4; `hop_interval` 1,2 s
declarado cadencia de juego (pregunta 8); M12 con control negativo en grados, tolerancias
propias y f3 = 43 %; cuadros de `eat` con la aritmética a 30 fps; punto 1b a 3 juegos y sin
barro; 13 huesos contados (antes decía ≤12); pie 0,06 de largo × 0,08 de ancho; M15: el
movimiento se mira corriendo (video o galería).
6.ª pasada, 2026-12-19: Joan respondió las preguntas 4 a 8 (solo adulta y renacuajos como
ambiente; 1 modelo café-oliva, la variedad de color será por especie; tope de 6.000 más
una segunda versión de 12.000 para comparar; lengua 35 cm (Joan, 19-dic; antes 25); ritmo entre saltos ≈ 2 s, se
afina en la galería). Quedan abiertas las preguntas 1, 2 y 3, para después.

## 0. QUÉ ES
<!-- Qué es la cosa, cómo funciona, cómo es normalmente. Cada frase termina en un NÚMERO o en una ORIENTACIÓN; la prosa que no baja a geometría no se construye. -->
Rana chica de la orilla del agua del P1: **huye como un conejo y no ataca**; come insectos
con la lengua y se refugia en el agua. Modelo real: la **rana chilena**
(*Calyptocephalella gayi*), a tamaño natural de una hembra grande: **SVL 0,31 m** de hocico
a cloaca y **0,13 m de alto** sentada (decisión de Joan). Cabeza ancha de **0,14 m**,
**0,115 m** de largo; cuerpo de **0,155 m** de ancho; ojo de **0,022 m**, saliente y
dorado, arriba y a los lados; tímpano de **0,012 m** detrás del ojo; boca de **0,125 m**
de ancho. Patas traseras **largas y plegadas en reposo**: extendidas miden **0,28 m**
(fémur 0,10, tibia-fíbula 0,09, tarso 0,03, pie 0,06), pie palmeado de **0,06 m de largo × 0,08 m de ancho**
con 5 dedos; delanteras cortas, **0,04 m**, con 4 dedos sin membrana. Piel café-oliva con
**verrugas de 1–3 mm** en el dorso, granulos finos en los flancos, vientre crema. Agachada
en reposo, panza y muslos apoyados, rodilla adelante y tobillo atrás. Lengua de **0,10 m**
en reposo (≈1/3 del cuerpo) anclada al frente de la boca; alcanza **0,35 m** al insecto
(decisión de Joan del 19-dic, para que cace moscas más altas y la animación se lea; el animal
real da 0,25 m: lengua 0,13 m + estirón del cuerpo). Entrega: **1 GLB** (`frog_dp_01.glb`), adulto
café-oliva, y una **segunda versión de 12.000 triángulos** del mismo generador para
comparar (decisión de Joan, 19-dic). Sin coloraciones: la variedad de color será por
especie, con sapo de rulo y sapito de cuatro ojos después y aparte (decisión de Joan,
19-dic). Solo adulta: los renacuajos quedan como ambiente en un lago o estanque, no como
mobs (decisión de Joan, 19-dic).

## 0b. CON QUÉ TRUCO
<!-- Técnica establecida de la familia. Si no se sabe cuál es, decirlo. Si está DESCARTADA, no se usa. -->
La ficha de métodos del bestiario (`_bestiary_visual_bible.md` §5, auditoría 2026-06-09)
manda las criaturas orgánicas por **pack re-skin** (gltf importado + material override)
«porque bpy no hace anatomía curva + rig + ciclo de caminar». Eso queda **descartado**: el
juego ya tiene un animal propio hecho en bpy (la tortuga, `build_turtle.py`: malla única
por piezas, shape keys, animaciones por NLA, MOB_SCALE declarada) y Joan retiró los
modelos gratuitos el 2026-12-15.

Técnica de esta entrega: **loft de secciones elípticas + armadura (huesos) + armature
para las patas, mandíbula y lengua**, con shape keys solo para lo blando (garganta,
párpados). Por qué huesos y no shape keys para las patas: una pata que gira 0–150° con una
sola shape key se aplasta a medio camino (la mezcla es lineal; lo marcó Claude). Con huesos
cada segmento es rígido, cada vértebra pesa en 1–2 huesos y la rotación interpola en
esférico; las animaciones se exportan por NLA como en la tortuga (`glb_export.py`), con
`AnimationPlayer` = 5 pistas: `idle-loop`, `hop-loop`, `eat`, `hit`, `death`.
Cómo se mide que no se aplasta: ángulo de rodilla (cadera-rodilla-tobillo, 180° = recta)
del GLB a los 50 % del despegue (cuadro f3, 43 % del tramo; ver 0c) contra el esperado
**47° ±8°** (reposo 16° ±5°, fin del despegue 144° ±8°; referencia de otra especie, M12;
las tolerancias son mías). Control negativo en grados: la misma pata hecha con shape key
única (plan B), medida igual entre los vértices de los extremos, da **≤39°** a mitad del
despegue (no llega a 47° ±8°) y encoge >30 %.

## 0c. MOVIMIENTO Y ANIMACIONES (estudio, 2026-12-18)

Lo que se mueve es una rana **pesada y acuática**: salta corto (1,2–2 largos de cuerpo,
como *Xenopus laevis*) y aterriza de panza si el salto es largo; una rana terrícola salta
2–4 largos. Se toma el extremo acuático (Li et al. 2021) y un despegue a 40° (Astley et
al. 2013: los mejores saltos de toro entre 38–44°). Fuentes: estudios de video de alta
velocidad, no fotos quietas.

**De qué especie es cada número.** No hay cinemática publicada de *Calyptocephalella gayi*:
todo lo de abajo es **referencia de otra especie**, no medida de ella. *Lithobates pipiens*
(saltadora liviana; Johnson 2019, Noel 2017), *Rana dybowskii* (terrícola) y *Xenopus
laevis* (acuática pesada; Li 2021), *Rana catesbeiana* (bullfrog; Astley 2013), *Bufo
marinus / Rhinella marina* (sapo terrícola; Nishikawa & Gans 1996, Keeffe 2022). De
*C. gayi* solo son propias las medidas de forma (fotos y ficha) y la conducta citada
(Wikipedia); el movimiento se toma por analogía con la acuática pesada y se cierra con la
física del propio modelo.
El despegue usa **0,23 s** (Johnson 2019, *L. pipiens*: 225,3 ± 8,3 ms de inicio a
extensión máxima) y no los 0,58–0,68 s de Li 2021 porque Li mide la fase entera hasta que
las traseras dejan el suelo, con las delanteras y la postura previas incluidas (Wang 2014:
el 63,2 % del despegue es con las delanteras todavía apoyadas); además 0,68 s no cierra con
la física: con la pierna del modelo (0,28 m) y v0 = 2,49 m/s, T = 2L/v0 = 0,22 s, mientras
que 0,68 s sobre 0,28 m implicaría v0 ≈ 0,8 m/s y un salto de 0,07 m. Los tiempos de comer
también son de *Bufo marinus* / *Rhinella marina*: referencia, porque no hay medida de
*C. gayi*.

**Fases del salto** (Li et al. 2021, *Ecol Evol*, 2 especies, video alta velocidad):
preparación → despegue (las patas traseras extienden; las delanteras se levantan antes,
un 63,2 ± 4,1 % del despegue es con las delanteras todavía en el suelo, Wang et al. 2014) →
vuelo (miembros recogidos y extendidos para amortiguar) → aterrizaje.
Duración de cada fase, media ± DE (Li et al. 2021, Table 3):

| Fase | *Rana dybowskii* (terrícola) | *Xenopus laevis* (acuática) | Uso en la rana |
|---|---|---|---|
| Distancia | 2–4 largos de cuerpo (BL) | 1,2–2 BL | 0,62 m = 2 BL de 0,31 (tope del rango de *Xenopus*; referencia) |
| Preparación | 0,75 ± 0,3 s | 1,14 ± 0,2 s | `hop_interval` **2,0 s** (Joan, 19-dic: más lento para poder pegarle; referencia, no medida: deja 1,20 s de reposo) |
| Despegue (inicio → traseras fuera; incluye delanteras y postura) | 0,58 ± 0,2 s | 0,68 ± 0,2 s | no se usa: se usa el tramo inicio → extensión máxima, 0,23 s (referencia *L. pipiens*, ver arriba) |
| Vuelo | 0,6 ± 0,4 s | sin fase clara (aterriza de panza) | 0,33 s (calculado, ver abajo) |
| Aterrizaje y recuperación | 3,22 ± 0,6 s | 4,65 ± 0,78 s | 0,23 s en `hop-loop`; el resto es `idle-loop` |
| Estrategia de aterrizaje | manos-vientre-patas | panza primero | manos-vientre-patas (patas delanteras cortas, 0,04 m) |

**Números del salto de la partida** (física del proyecto: gravedad 9,8 m/s², medida con
Godot headless en `game/project.godot`, no está sobreescrita; hoy `frog.gd:16-17,69-71`
usa 3,5 de empuje, 1,2 s e intervalo, y `speed*1.5` = 3,6 m/s horizontales: son los del
slime, se reemplazan):
- distancia 0,62 m (2 BL; Li 2021) y ángulo de despegue 40° (Astley 2013) → v0 = 2,49 m/s
  (vx 1,91, vy 1,60); altura máxima 0,13 m = un alto de cuerpo; tiempo de vuelo 0,33 s
  (calculado con balística: R = v0²·sen 2θ/g; h = (v0·senθ)²/2g; t = 2v0·senθ/g).
- despegue 0,23 s: Johnson 2019 midió 225,3 ± 8,3 ms (video de alta velocidad, *Lithobates
  pipiens*) y sale igual con T = 2L/v0 para la pierna extendida (0,28 m): 0,22 s.
- `hop_interval` **2,0 s** (Joan, 19-dic: «ritmo más lento para poder pegarle», cerca de 2 s
  entre saltos, se afina en la galería): el salto visible dura 0,80 s, así que el reposo
  entre saltos queda en **1,20 s**, del orden de la preparación real de *Xenopus*
  (1,14 ± 0,2 s, Li 2021; referencia de otra especie). Hoy `frog.gd` usa 1,2 s (dejaría
  0,40 s de reposo): se cambia en la etapa 4 con Claude.
- ángulos de las articulaciones en el despegue, a 0 / 50 / 100 % de su duración (Johnson
  2019, tabla del perfil medio, salto; 180° = recta): rodilla 16 / 47 / 144° (máximo del
  texto 144,1 ± 2,7°), tobillo 46 / 55 / 156° (máx. 156,0 ± 2,6°), cadera 68 / 107 / 152°
  (máx. 152,2 ± 1,9°), urosacral 154,5 / — / 163,7° (máx. 163,7 ± 1,4°). Pico de rodilla a
  los 214,6 ± 10 ms de 225,3 ms (95 % del despegue).
- referencia terrícola: *Lithobates pipiens* salta 601 ± 56 mm a 3,1 ± 0,3 m/s y 30,4 ± 1,3°
  (Johnson 2019) y un salto casi máximo de 59 ± 1 cm (>9 BL) a 54 ± 1° (PLOS One 2017);
  *Rana catesbeiana* de concurso llegó a 2,2 m, con 38–44° como mejores ángulos (Astley
  2013). No se usa: la rana es acuática y pesada.
- en el vuelo el cuerpo se endereza con las patas traseras (righting aéreo) y aterriza con
  las delanteras extendidas hacia adelante; la rodilla baja de 144° a ~100° en el ápice
  (f12) y el codo queda a ~90° listo para el apoyo (Li 2021, Fig. 2–4; lectura de la
  figura, no número de tabla).

**Las 5 animaciones, definidas** (FPS de autoría 30 — la tortuga usa 24; glTF guarda
segundos, así que el fps solo fija la rejilla: 1 cuadro = 33 ms; la lengua y la mandíbula
de `eat` se muestrean a 60 fps, 1 cuadro = 17 ms):

| Pista NLA | Duración | Cuadros | Poses clave | Fuente de los tiempos |
|---|---|---|---|---|
| `idle-loop` | 2,000 s | 60 @30, loop | f0–f20–f40–f60: tres bombeos de garganta (garganta 0 →1,4× →0, período 0,667 s = 1,5 Hz); ojos abiertos; el parpadeo NO va dentro del loop | oscilación bucal 90 ± 3,2 min⁻¹ (JEB 1990, *Rana pipiens*, referencia de otra especie); un bombeo = 0,67 s. Rana en reposo parpadea cada 0–5 min (Chai 2011, ARAV): parpadeo como evento aparte de 4 cuadros (0,13 s), disparado por código cada 15–120 s o al acercarse el jugador |
| `hop-loop` | 0,800 s | 24 @30, loop | **f0** agachada (rodilla 16°, tobillo 46°, cadera 68°); **f3** (0,100 s = 43 % del despegue; el 50 % cae entre f3 y f4) rodilla 47°, tobillo 55°, cadera 107°; **f7** fin de despegue, extensión máxima (rodilla 144°, tobillo 156°, cadera 152°, urosacral 164°), delanteras levantadas desde f4; **f12** ápice 0,13 m, cuerpo a 0°, rodilla ~100°, delanteras adelante (codo ~90°); **f17** manos tocan suelo; **f19** panza toca, compresión −0,012 m; **f21** patas traseras plantadas; **f24** = f0 (loop limpio) | fases Li 2021; ángulos Johnson 2019 (*L. pipiens*, referencia de otra especie, tabla); ápice y vuelo calculados (arriba) |
| `eat` | 0,400 s | 12 @30 + llaves de lengua/mandíbula a 60 fps | f0 reposo; f0–f2 boca abre 0→25° (2 cuadros = 67 ms; el real 78 ± 4 ms, dentro de 1 cuadro) y el cuerpo estira +0,12 m; f2–f3 lengua de 0,10 a 0,13 m (1 cuadro = 33 ms; real 31 ± 1 ms); **f3–f5 sostenida 2 cuadros** (67 ms; el real 17 ± 1 ms: se sostiene ×4 para que se lea); f5–f8 retrae (3 cuadros = 100 ms; real 104 ± 9 ms), ojos se hunden/parpadean en f6–f9 (4 cuadros, elección); f8–f12 cierra boca (4 cuadros = 133 ms; real 129 ± 10 ms); f12 = f0 | Nishikawa & Gans 1996 (*Bufo marinus*, referencia de otra especie: boca 78±4, protracción 31±1, en presa 17±1, retracción 104±9, cierre 129±10 ms; captura 340±15 ms); XROMM 2022 (*R. marina*: ciclo 1,52 s; protracción 45,6 ms; retracción 136 ms = 3×); 0,07 s de captura en *R. pipiens* (Noel 2017) = 2,1 cuadros a 30 fps: por eso el latigazo va muestreado a 60 fps y con sostén |
| `hit` | 0,333 s | 10 @30, una vez | f0 reposo; f2 flinch máximo (cuerpo comprime 0,015 m, rodilla 16°→30°, ojos hundidos 80 %, cabeza abajo 10°); f6 rebote; f10 reposo | no hay tiempo biológico publicado de «golpe»: elección de juego; el ojo se hunde al iniciar el movimiento (Witzmann 2019) y al tragar (JEB 2004). Orden de magnitud: tortuga `hit` 16 cuadros a 24 fps = 0,67 s |
| `death` | 0,600 s | 18 @30, una vez, mantiene el último cuadro | f0 reposo; f3 colapso (patas abiertas, cuerpo baja 0,01 m, ojos cerrados); f6–f12 giro de 180° a panza arriba (hueso raíz, como la tortuga); f12–f16 patas encogidas (rodilla 60°), mandíbula 10°; f18 quieta | una rana viva se endereza en <0,5 s puesta boca arriba (Holmes, *The Biology of the Frog*, anterior a sep-2026); la muerta no se endereza: es la señal legible. Pose y tiempos de detalle = elección de juego |

Regla de lectura de `eat` (lo que preguntó Claude: la lengua dura 0,07 s = 2 cuadros a
30 fps): lo que se lee no es el latigazo sino el ciclo de 0,34–0,40 s (abre boca, sostiene
la lengua fuera 2 cuadros con el insecto pegado, retrae, cierra y traga con los ojos
hundidos); el hueso `tongue` lleva llaves a 60 fps para que la protracción no sea un
salto entre dos cuadros, y el sostén de 2 cuadros es la licencia declarada (real 17 ms).

## 9. TÉCNICAS CANDIDATAS
<!-- 3 o más técnicas, una por línea (- ...), cada una con ventaja, riesgo y precedente. Una marcada 'elegida' con su razón. -->
- A · **Loft de secciones elípticas** a lo largo del eje hocico-cola (ancho y alto de cada sección tomados de la tabla de medidas), patas como tubos por articulaciones, **armature** con huesos para patas, mandíbula y lengua (pesos asignados por construcción), shape keys solo para garganta y párpados. Ventaja: cada número del punto 0 y 4d es parámetro que el generador comprueba; las rotaciones grandes (patas) no se deforman; se apoya en el método de la tortuga. Riesgo: pesos mal repartidos en la cadera/hombro (se ve en la vista ¾ del salto); rig más trabajo que shape keys. Precedente: `build_turtle.py` (por secciones, NLA) y `mpfb_human.add_human_rig` (huesos en el motor).
- B · **Metaballs** (esferas metabólicas) + remesh + decimate. Ventaja: orgánico rápido. Riesgo: triángulos y topología al azar; UV difíciles; sin huesos. Sin precedente en el motor.
- C · **Solo shape keys** (malla con subdivisión, todo con claves). Ventaja: otra vez el método tortuga, sin armature. Riesgo: las patas a 150° se aplastan a mitad de camino (mezcla lineal = encoge el hueso aparente); suman triángulos sin control. Se deja como plan B solo si fallara el rig.
- D · **Pack re-skin**. Ventaja: rápido. Riesgo: no hay anfibio chileno en los packs; Joan retiró lo gratuito: descartado. Precedente: tortuga/halcón anteriores.
- **Elegida A**: es la única que da a la vez proporciones comprobables (loft) y rotaciones grandes sin aplastar (huesos); la tortuga demuestra que el resto del pipeline (malla única, NLA, GLB) ya existe en el motor, y los huesos ya se usan en los personajes (`mpfb_human.add_human_rig`).

## 13. CATEGORÍA Y HERMANO
<!-- Primera línea, qué es en su mundo (la lee Joan en la ventana de nota): tipo (mob, NPC, jefe, ambiente, prop, estructura, mascota), dónde vive (piso, ciudad, sala) y cómo se comporta (neutral, pasivo, agresivo). Después, la categoría real y el 'hermano' cuya función compartida se reutiliza (o por qué no hay). -->
Mob del piso 1 (pradera, orilla de charco y cauce): rana chica que huye como conejo, no ataca; caza insectos con la lengua y se refugia en el agua.

Categoría real: mob orgánico anfibio, 1 variante (adulto) café-oliva, sin coloraciones (la
variedad será por especie: sapo de rulo y sapito de cuatro ojos, después y aparte; Joan,
19-dic). Hermano
directo: la tortuga (`game/tools/blender/turtle/build_turtle.py`): de ella se reutiliza el
método (malla única por secciones, NLA de 5 pistas — la tortuga usa `idle-loop`,
`move-loop`, `attack`, `hit`, `death`; la rana usa `idle-loop`, `hop-loop`, `eat`, `hit`,
`death`: comparten 3 nombres de 5 — y `MOB_SCALE` declarada). Del lado Godot el hermano es `frog.gd` y `frog.tscn`; propuesta, sin commitear
y **fuera de esta tanda** por decisión de Joan (18-dic): cada punto se aplica con Claude
cuando la galería sea más amplia. Lo que pide el modelo ahora:
- el marcador naranjo (`PlaceholderMarker.make(Vector3(0.45, 0.43, 0.45))`) se reemplaza por el GLB;
- `SphereShape3D`: radio **0,35 → 0,13 m**, centro y **0,35 → 0,13 m** (zona de golpe de
  **0,26 m de alto**, el doble del alto de la rana; esfera de 0,26 m de diámetro, de y = 0 a
  y = 0,26); hoy el colisionador mide 0,70 m y la rana 0,31 de largo (figura
  `_references/frog/hitbox_rana_26cm.png`, decisión de Joan del 2026-12-16);
- comportamiento, para después: `health` **80 → 30** (ver cuenta en el punto 4d), `damage`
  **8 → 0** (no ataca), `attack_range` **3,0 → 0,25** (lengua a insectos, respuesta 7),
  `aggression` NEUTRAL → pasivo que huye; `TONGUE_RANGE` 3.0 de `frog.gd:15` sale;
  `frog.gd` gana las 3 necesidades: comer, refugio (agua), huida. Los gemelos de piso 2–5
  heredan después.

## 16. ENTORNO Y MARCAS
<!-- Las cosas se crean por conveniencia (Joan): dónde vive y qué le hace ese lugar. Bioma, humedad, sol o sombra, temperatura, viento, uso. Por cada superficie, qué marcas deja el entorno y DÓNDE se acumulan (musgo con humedad y sombra, en grietas y en la base; polvo y grietas secas en lo árido; óxido, sal, desgaste donde se toca). Vale igual para rocas, árboles y mobs: el de la jungla no es el del desierto. -->
Dónde vive: P1 templado húmedo, borde de charco/poza o cauce (`water_edge`,
`_cadena_trofica.md` l.53: «si hay ranas, hay charco permanente»). Del barro y el pasto a
la poza; casi siempre húmeda. Luz: de sombra a sol rasante.
Marcas del entorno, por superficie y dónde se acumulan:
- **Panza y cara de abajo**: barro claro y fino, verdín; se seca en placas si se aleja del
  agua. Se acumula en el centro de la panza y bajo la mandíbula (lo que toca el lodo).
- **Planta de los pies y entre los dedos palmeados**: barro oscuro húmedo siempre; es la
  zona que más moja.
- **Muslos y parte baja de las patas traseras**: salpicadura de barro hasta media tibia;
  el borde mojado sube en la pata que apoya.
- **Dorso**: limo oscuro entre las verrugas en las de sombra; en las de sol, piel más seca
  y clara con los granulos marcados. Nada de musgo: un anfibio no carga musgo.
- **Hocico**: rayado suave si raspa piedra; no es marca permanente.
Cómo se hace: barro y verdín en color por vértice (zonas de abajo, muslos y pies) y en el
shader de humedad de Godot; no en la geometría. El dorso no lleva barro.

## 1. REFS CARGADAS
<!-- _references/<X>/ citadas + los docs que aplican, por archivo y sección. Contar imágenes no es cargarlas. -->
Referencias abiertas y miradas (`game/docs/art/_references/frog/`):
- `_references/frog/_synthesis.md` (ficha de Hermes, 2.ª pasada): medidas, proporciones medidas en las fotos, estructura, comportamiento.
- `hitbox_rana_26cm.png` (figura propia, 2026-12-16): la rana a escala con la zona de golpe de 0,26 m (r 0,13) contra la esfera de hoy (r 0,35); se hizo para la decisión de Joan.
- `frog_chilena_gayi02_grau.jpg`: adulta ¾ dorsal, piel café-oliva con verrugas grandes de borde a borde, flancos más claros, ojo dorado saliente, patas traseras plegadas; referencia de silueta y piel. Sobre esta foto se midieron las razones (rejilla de 20 divisiones).
- `frog_chilena_museum_cambridge.jpg`: ejemplar de museo, vista ventral; cuerpo ancho, patas traseras largas, pie palmeado; referencia ventral y de la membrana (medida con rejilla).
- `frog_chilena_foto_grau.jpg`: color y corpulencia.
- `frog_chilena_inat_245011086.jpg` y `frog_chilena_inat_75761079.jpg`: **larvas con cola** (renacuajos): NO se usan para la forma del adulto; solo hábitat.
- `frog_chilena_inat_329826213.jpg`: foto vertical de adulto (se mira antes de construir).
- `game_ref_rdr2_bullfrog.png`, `game_ref_rdr2_toad.png`, `game_ref_ark_beelzebufo.png`, `game_ref_sons_of_the_forest_frog.png`: capturas de juegos terminados, miradas el 2026-12-18 (punto 1b).
- `hitbox_rana_26cm.png`: figura a escala de la zona de golpe (ya en la lista de arriba).

Documentos que mandan, por sección:
- `game/docs/_floor1_integral_plan.md` TIER 2 §5 (l.135-160): papel, hábitat, salto de slime. Sus números viejos (HP 80, dmg 8, lengua 3 m) quedan reemplazados por las decisiones de Joan del 2026-12-15 (13 cm, huye, vida por golpes, lengua a insectos 0,25 m).
- `game/docs/art/_cadena_trofica.md` l.53 y l.117: come insectos; la comen serpiente/pájaro/araña; charco permanente.
- `game/docs/art/_art_canon.md` §17 (l.1341): vara PoE, silueta = geometría, superficie = textura, PBR suave, saturación solo lo mágico (§17.2.5).
- `game/docs/art/_bestiary_visual_bible.md` §5 y tabla P1.
- `game/docs/art/_ley_naturaleza.md` §1 y §7 (humedad, sombra; anfibio no lleva musgo).
- `game/docs/art/_references/turtle/_synthesis.md` y `build_turtle.py:33-46` (escala declarada; allometría).
- `game/docs/art/_mob_style_contract.md`, `_mob_pipeline.md`, `_rubrica_evaluacion.md` (nota = la dimensión más baja) y `_asset_creation_contract.md` l.46 (silueta y color antes que detalle).
- `agent-stack/hermes/encargos/investigacion_juego_mundos_con_logica.md` l.33 y l.76 (Rain World: fauna con necesidades de comida, refugio y huida, no patrullas).

## 1b. REFS DE JUEGO
<!-- 3 a 5 juegos terminados que hacen lo mismo, con imagen: polígonos, qué es geometría y qué textura/normal, cómo se ve el desgaste. -->
Tres juegos terminados con anfibios realistas (4 capturas, miradas el 2026-12-18; las dos
de RDR2 son del mismo juego y, según la revisión, el mismo modelo base con otro color),
más dos filas del propio juego que sirven de vara de presupuesto (medidas hoy):

| Juego (imagen local en `_references/frog/`) | Polígonos | Geometría | Textura / normal | Desgaste |
|---|---|---|---|---|
| Red Dead Redemption 2 — American Bullfrog `a_c_frogbull_01` (2018), `game_ref_rdr2_bullfrog.png` | no publicado | cuerpo, patas y dedos por malla simple; ojos como globos; boca por línea de malla | piel oliva con manchas oscuras y verrugas por textura; brillo húmedo; ojo dorado | piel húmeda y más oscura en patas y flancos; vientre claro; sin barro visible |
| Red Dead Redemption 2 — Toad `a_c_toad_01` (2018), `game_ref_rdr2_toad.png` | no publicado | cuerpo rechoncho, patas cortas, ojos salientes | piel café-rojiza con manchas grandes y verrugas por textura; ojo oscuro | sin barro visible: piel mate y verrugosa |
| ARK: Survival Evolved — Beelzebufo (2015), `game_ref_ark_beelzebufo.png` | no publicado | cuerpo ancho y plano, dedos y espinas del dorso por malla | piel con escamas y pliegues por textura; 3 variantes de color | sin barro visible: piel húmeda |
| Sons of the Forest — rana (parche 7, 2023), `game_ref_sons_of_the_forest_frog.png` | no publicado | cuerpo y patas simples; ojos salientes; encima de un nenúfar | piel verde oliva con motas y brillo mojado por textura | piel mojada; sin barro visible |
| Turtle del juego (`enemies/small/turtle_dp_01.glb`, medido hoy) | 13.048 tris, 16 MB | caparazón y cuerpo por secciones | piel y escudo en textura | colores de barro |
| Hawk del juego (`enemies/flying/hawk_dp_01.glb`, medido hoy) | 5.688 tris, 1,24 MB | cuerpo, alas y cabeza | plumas por textura | — |
| Rangos publicados (arte 2D/3D, disciplina 11) | mob chico 2.000–8.000 | — | 1024 px 1 material | — |

Los polígonos de los tres juegos no están publicados en las wikis revisadas
(no verificado); el presupuesto se contrasta con piezas de rana realistas publicadas:
- Paquete «Frogs 3D Model Pack Small» (CGTrader, 2025): American Bullfrog de **6.086 tris**
  a 0,28 × 0,19 × 0,08 m, PBR con normal, 1.024 px — casi el mismo tamaño que la nuestra.
- Paquete «American Bullfrog» de la Unity Asset Store (Dibia Digital, 2022): 7.364–42.461
  vértices, 119 huesos, 50 animaciones (incluye Idle, Jump, Eat, Get_Hit, Death).
- Paquete «Realistic Frog 3D Model Game-Ready» (CGTrader, 2025): 9.556 tris, 4.785 vértices,
  mapas 4K (base, normal, roughness, AO).

Lo que se toma: en los tres juegos la piel (manchas, verrugas, brillo húmedo) va en
textura y el cuerpo, patas y ojos en malla simple; en las 4 capturas no se ve barro: la
piel está mojada (el barro en patas y panza es la marca del entorno del punto 16, pintada,
no un rasgo de las refs). Nuestra rana (≤6.000 tris, 13 huesos, 1.024 px) queda en el
extremo liviano de lo publicado para una rana realista del mismo tamaño. De RDR2 se toma
además la nota de su wiki: el bullfrog «huye a saltos torpes» al ver al jugador, que es el
estilo que se busca al huir.

## 10. INVESTIGACIÓN VISUAL
<!-- 4 o más fuentes, una por línea (- ...). Tabla de parámetros: valor, unidad y fuente. -->
- Leída: Wikipedia es, *Calyptocephalella gayi*: talla 15–25 cm (excepcional 35), peso 0,5–2 kg, color amarillo/café/verde con maduros verde claro y viejos grises, acuática, Chile central (Coquimbo–Los Lagos).
- Leída: Wikipedia en, *Calyptocephalella*: macho hasta 15,5 cm SVL, hembra hasta 32 cm; cabeza ancha y boca grande; 0,5–1 kg (raro 3); aguas profundas; 1.000–16.000 huevos; renacuajo >10 cm.
- Leída: *Odorrana leishanensis* PMC10897836: definiciones ED/SL/HDW/HDL/TD; ED 0,73 SL, TD 0,68 ED, HDW/HDL 1,14.
- Leída: AmphibiaWeb *Mini scule*: HLL 154 % SVL, muslo 44 % SVL.
- Leída: *Leptobrachella yunkaiensis* PMC12658442: TD 0,44 ED; narina más cerca de la punta que del ojo.
- Leídas (imagen + rejilla): las seis fotos de `_references/frog/`; las razones de la ficha (cabeza/SVL 0,45; ojo 0,07; pata trasera 0,90; cuerpo 0,50) salen de medir sobre `gayi02` y la ventral del museo.
- Extracto: JEB «The tongue as a gripper» (journals.biologists.com, 221:jeb176289): la lengua de *Rana pipiens* se extiende a 130 % de su longitud; anclada al frente de la mandíbula.
- Extracto: Three Rivers Park District y biologyinsights: la lengua es ≈ 1/3 del cuerpo; el latigazo sale y vuelve en ≈ 0,07 s.
- Leída: `_references/turtle/_synthesis.md` y `build_turtle.py:33-46`: escala declarada y allometría.
- Medido hoy: tris de tortuga 13.048, halcón 5.688, slime 7.200, king_slime 8.108, serpiente 300.
- Medido hoy: gravedad del proyecto **9,8 m/s²** (`physics/3d/default_gravity`, leída con Godot 4.6.3 headless; `game/project.godot` no la sobreescribe); `frog.gd:16-17,33,69-71`: hop_force 3,5 (usado como velocidad vertical, `velocity.y = hop_force`), hop_interval 1,2 s, speed 2,4, horizontal `speed*1.5` = 3,6 m/s; `versions.py:492`: «¿Qué nota le pones? 8 o más la aprueba»; tortuga: FPS 24 (`build_turtle.py:816`), `hit` 16 cuadros e `idle-loop` 72 (`build_turtle.py:1036-1040`).
- Leída (PDF; video de alta velocidad): Johnson 2019, tesis SIUE, *Lithobates pipiens*: despegue 225,3 ± 8,3 ms; velocidad 3,1 ± 0,3 m/s; ángulo 30,4 ± 1,3°; distancia 601 ± 56 mm; rodilla 16,0 ± 1,1 → 144,1 ± 2,7° (perfil 16 / 47 / 144° a 0 / 50 / 100 %); tobillo 41,6 ± 4,2 → 156,0 ± 2,6° (46 / 55 / 156°); cadera 67,9 ± 2,8 → 152,2 ± 1,9° (68 / 107 / 152°); urosacral 143,3 ± 1,0 → 163,7 ± 1,4°; pico de rodilla 214,6 ± 10 ms; el salto dura 225,3 ms.
- Leída: Li et al. 2021, *Ecol Evol* 11:7569-7578, *Rana dybowskii* y *Xenopus laevis* (video alta velocidad): 4 fases; Tabla 3: distancia 2–4 / 1,2–2 BL, preparación 0,75 ± 0,3 / 1,14 ± 0,2 s, despegue 0,58 ± 0,2 / 0,68 ± 0,2 s, vuelo 0,6 ± 0,4 s / sin fase de vuelo, aterrizaje 3,22 ± 0,6 / 4,65 ± 0,78 s; aterrizaje «hands-belly-feet» vs «belly-flops».
- Extracto: Wang et al. 2014, *J Exp Zool A* 321A:324-333, *Rana dybowskii*: la fase 1 del despegue (hasta que las delanteras dejan el suelo) es el 63,2 ± 4,1 % del despegue total.
- Leída (parcial): Astley et al. 2013, *J Exp Biol* 216:3947-3953, 3.124 saltos de *Rana catesbeiana*: 58 % superó el máximo de laboratorio (1,295 m); el más largo 2,2 m; mejores ángulos 38–44° (óptimo balístico 39–42°); medias 1,1 m (público) y 1,5 m (profesionales).
- Leída: Moo et al. 2017, PLOS One 12(3):e0173415, *Lithobates pipiens*: salto casi máximo 59 ± 1 cm (>9 BL) a 54 ± 1°.
- Leída: Astley & Roberts 2012, *Biol Lett* 8:386-389, *Rana pipiens*: velocidad 161 ± 30 cm/s; pre-carga 107 ± 42 ms; extensión de tobillo 49 ± 16 ms (primer 50 %) y 55 ± 17 ms (segundo 50 %); ángulo de tobillo 53 ± 7° + 53 ± 8°.
- Leída: Keeffe et al. 2022, *Integr Org Biol* 4:obac045 (XROMM, *Rhinella marina*): ciclo de alimentación 1,52 ± 0,28 s; protracción 45,56 ± 1,84 ms; retracción 136,44 ± 7,63 ms (3× la protracción); lengua estira 80,52 ± 1,97 % del cráneo.
- Leída (PDF): Nishikawa & Gans 1996, *J Exp Biol* (inglés), *Bufo marinus*: boca abre 78 ± 4 ms; protracción 31 ± 1 ms; lengua en presa 17 ± 1 ms; retracción 104 ± 9 ms; cierre 129 ± 10 ms; captura completa 340 ± 15 ms; aceleración de la lengua >310 m/s².
- Leída: Noel et al. 2017, *J R Soc Interface* 14:20160764, *Rana pipiens* (video 1.400 fps): captura en **<0,07 s**; el insecto siente hasta 120 m/s².
- Extracto: *J Exp Biol* 154:537 (1990), *Rana pipiens*: oscilación bucal 90 ± 3,2 min⁻¹ (1,5 Hz, 0,67 s por bombeo); ventilación pulmonar 6,3 ± 0,8 min⁻¹.
- Leída (PDF): Chai 2011, ARAV Proceedings, «The Amphibian Eye»: en anuros los párpados no son móviles; una membrana translúcida baja pasivamente cuando el músculo retractor hunde el ojo; rana en reposo cierra los párpados cada **0–5 minutos**; parpadea al tragar, por irritación, luz y objetos que se acercan.
- Extracto: Witzmann et al. 2019, *Integr Org Biol* 1:obz011: el bullfrog hunde los ojos al comenzar el movimiento del cuerpo.
- Extracto: *J Exp Biol* 207:1361 (2004), *Rana pipiens*: los ojos se retraen y cierran durante la deglución, bilateral o unilateralmente.
- Extracto: PubMed 35816007, *Rana rugulosus*: el enderezamiento aéreo lo hacen las patas traseras con sus giros.
- Extracto: Holmes, *The Biology of the Frog* (1907, anterior a sep-2026): una rana puesta boca arriba se endereza en <0,5 s.
- Extracto: Red Dead Wiki, Bullfrog (consultada 2026-12-18): en RDR2 el bullfrog «huye a saltos torpes» al ver al jugador.
- Extracto: AmphibiaWeb *Calyptocephalella gayi* y Wikipedia (es/en): al ser amenazada infla el cuerpo, abre la boca y salta hacia el oponente, o escapa zambulléndose.

| Parámetro | Valor | Unidad | Fuente |
|---|---|---|---|
| SVL típico | 15–25 (hasta 32) | cm | Leída, Wikipedia es/en |
| peso | 0,5–1 (raro 3) | kg | Leída, Wikipedia en |
| color | café / verde / amarillo; verde clara madura, gris vieja | — | Leída, Wikipedia es/en |
| alto sentada (decisión de Joan) | 13 | cm | Joan 23:22, vía Claude |
| SVL del modelo | 0,31 | m | 0,13 / 0,42 (razón medida en foto) |
| ancho de cabeza / SVL | 0,45 | razón | medida en foto (dorsal) |
| ojo / SVL | 0,07 | razón | medida en foto (dorsal) |
| pata trasera extendida / SVL | 0,90 | razón | medida en foto (dorsal) |
| cuerpo / SVL | 0,50 | razón | medida en foto (dorsal) |
| tímpano / ojo | 0,55 | razón | Leída, PMC10897836/PMC12658442 (respaldo) |
| lengua en reposo | 1/3 del cuerpo = 0,10 | m | Extracto, Three Rivers / biologyinsights |
| lengua extendida | 130 % de su largo = 0,13 | m | Extracto, JEB 221:jeb176289 |
| alcance del latigazo (boca al insecto) | 0,25 | m | lengua + estirón del cuerpo (≈0,8 SVL): estimación mía |
| latigazo completo | <0,07 | s | Leída, Noel 2017 (*R. pipiens*, video 1.400 fps); Nishikawa & Gans 1996: captura 0,340 s |
| despegue del salto (0→extensión máxima) | 225,3 ± 8,3 | ms | Leída, Johnson 2019 |
| ángulo de despegue (usado) | 40 (mejores 38–44) | ° | Leída, Astley 2013 |
| distancia del salto (usada) | 0,62 = 2 BL | m | Leída, Li 2021 (*Xenopus* 1,2–2 BL) |
| v0 del salto (calculada) | 2,49 (vx 1,91, vy 1,60) | m/s | calculada con g 9,8 y 0,62 m a 40° |
| altura del ápice (calculada) | 0,13 = 1 alto de cuerpo | m | calculada (balística) |
| tiempo de vuelo (calculado) | 0,33 | s | calculado (balística) |
| preparación de *Xenopus* (no se usa: `hop_interval` 1,2 es cadencia de juego) | 1,14 ± 0,2 | s | Leída, Li 2021 |
| rodilla a 0 / 50 / 100 % del despegue | 16 / 47 / 144 | ° | Leída, Johnson 2019 (tabla) |
| tobillo a 0 / 50 / 100 % | 46 / 55 / 156 | ° | Leída, Johnson 2019 (tabla) |
| cadera a 0 / 50 / 100 % | 68 / 107 / 152 | ° | Leída, Johnson 2019 (tabla) |
| urosacral mínimo / máximo | 154,5 / 163,7 | ° | Leída, Johnson 2019 |
| oscilación bucal en reposo | 90 ± 3,2 (1,5 Hz; 0,67 s) | min⁻¹ | Extracto, *J Exp Biol* 1990 |
| protracción de la lengua | 31 ± 1 (45,6 ± 1,8) | ms | Leída, Nishikawa & Gans 1996 / Keeffe 2022 |
| lengua en presa | 17 ± 1 (sostenida 67 en la animación) | ms | Leída, Nishikawa & Gans 1996 |
| retracción de la lengua | 104 ± 9 (136,4 ± 7,6) | ms | Leída, Nishikawa & Gans 1996 / Keeffe 2022 |
| captura completa | 340 ± 15 | ms | Leída, Nishikawa & Gans 1996 |
| parpadeo en reposo | cada 0–5 | min | Leída, Chai 2011 |
| enderezamiento desde boca arriba | <0,5 | s | Extracto, Holmes (1907, anterior) |
| MOB_SCALE | 1,0 (tamaño natural de hembra grande) | veces | decisión: 0,31 SVL está en el rango real 15–32 cm |

## 2. LECCIONES APLICABLES
<!-- <asset previo con el mismo fallo de forma> -> <regla>. -->
- tortuga (`build_turtle.py:38-39`) -> la escala se DECLARA en el generador: la tortuga del juego tiene `MOB_SCALE = 3.4` (3,4× una tortuga real); la rana tiene `MOB_SCALE = 1.0` sobre 31 cm reales de hembra grande; sin eso nadie distingue una decisión de un error (los árboles quedaron semanas a tamaño de arbusto).
- tortuga, allometría -> las proporciones salen de la hembra grande (foto propia), no de agrandar una rana chica.
- **shape keys lineales contra rotaciones grandes** (revisión de Claude, 22:41) -> pata de 0–150° con una sola clave se aplasta a medio camino: **huesos** para patas, mandíbula y lengua; shape keys solo para garganta y párpados. Regla (M12): ángulo de rodilla a los 50 % del despegue (f3) 47° ±8° (tolerancias mías; la fuente da 16,0 ± 1,1° en reposo y 144,1 ± 2,7° al final); control negativo en grados: la pata con shape key única da ≤39° a mitad del despegue (y encoge >30 %).
- tree_pack v2, «base flotando» -> la panza y las patas se miden contra z = 0: fondo del AABB entre −0,02 y 0,00 m.
- tree_pack v2, «hilo» y «bate» -> cada proporción de la tabla es parámetro con rango y el generador hace `SystemExit` si se sale ±10 %.
- bestiario §5 «bpy no hace anatomía curva: sale caja deformada» -> la tortuga en bpy sí puede: se juzga con silueta negra y razón alto/ancho (punto 4).
- slime (patrón hop) -> no se inventa locomoción: los números que usa hoy `frog.gd` (hop_force 3,5, hop_interval 1,2 s, speed 2,4 m/s, horizontal 3,6) son los del slime; para la rana se reemplazan por los de una rana real (punto 0c): 0,62 m a 40°, v0 2,49 m/s (vy 1,60); `hop_interval` **2,0 s** por decisión de Joan (19-dic: ritmo más lento para poder pegarle; deja 1,20 s de reposo, del orden de la preparación de *Xenopus*, 1,14 s; ver 0c); `hop-loop` (0,80 s) acompaña al salto e `idle-loop` llena el reposo.
- tree_pack v2: sombra pintada -> `bake_shading_check.py`; la panza no se oscurece a mano, se pinta con barro (cromaticidad, no brillo).
- 0 que no prueba ausencia -> al buscar renacuajos en las fotos se miraron las imágenes: 2 de 6 son larvas.
- **cantidades del juego**: buscar los números de daño con control (grep en `shared/skills`, `item_database.gd`, `damage_formula.gd`) y no suponerlos: la vida de 30 sale de ahí (punto 4d).

## 3. RECETAS DEL MOTOR
<!-- Cuáles (o: ninguna aplica, porque <razón>). -->
Aplican: `glb_export.py` (export_glb con banderas explícitas), `gltf_check.py`,
`bake_procedural.py` (solo `image_to_blender_srgb_verified` para la textura de piel),
`paint_por_geometria.py` (zonas de color por criterio 3D: dorso/panza/muslos/pies),
`mesh_quality.py`, `scale_ref.py` (maniquí 1,80 m), `views.py`, `use_size.py`,
`verdict.py`, `rubric.py`, `probe_with_control.py`, `bake_shading_check.py`.
No aplican: `biome_*`, `bvh_glue`, `mpfb_human_base` (es humanoide), `reproportion_humanoid`,
`pose_solver` (es de humanoides), `bake_procedural_to_float_color`.
Nota: el router no tiene categoría anfibio (`route_all("rana de estanque")` = []): se
declara `--allow-unknown` con esta razón y las 4 partes van por `--custom` (así quedó el
manifiesto de esta carpeta). Ojo: el motor tampoco tiene receta de decimate+bake normal
(eso es del cristal de después).

## 4. MÉTRICA DE ÉXITO
<!-- El número que decide, definido ANTES de construir. ¿Puede esta métrica VER el defecto que busco? -->
Lo que decide: la **nota de Joan ≥ 8** («¿Qué nota le pones? 8 o más la aprueba»,
`motor-blender/recetas/versions.py:492`; tortuga y halcón quedaron en 8/10). El gate
técnico del motor (gates PASS + rubric PASS, `rubric.py`) es previo y no es la nota: la
nota la pone Joan. Antes de mostrarle nada, todo esto pasa; cada sonda se prueba contra el
marcador naranjo actual y contra una caja (control negativo), que DEBEN fallar.

| # | Métrica (sobre el GLB exportado) | Pasa si | Control que debe fallar |
|---|---|---|---|
| M1 | apoyo: fondo del AABB | entre −0,02 y 0,00 m | marcador subido; caja flotando |
| M2 | proporciones: cabeza/SVL, ojo/SVL, pata trasera/SVL, alto/SVL, cuerpo/SVL | cada razón ±10 % de la tabla (0,45; 0,07; 0,90; 0,42; 0,50) | el marcador (razones 1,5 / 0 / 0 / 1,4 / 1) |
| M3 | silueta cenital: ancho máximo (con muslos) / largo total | 0,55–0,75 | marcador (1,00 = caja) |
| M4 | silueta de perfil: alto / largo | 0,42 ±10 % (0,38–0,46) | marcador (0,95) |
| M5 | patas traseras plegadas: rodilla adelante, tobillo atrás, dentro del contorno dorsal | rodilla y tobillo a ≤ 0,02 m del cuerpo o apoyados | marcador (no hay patas) |
| M6 | triángulos | versión A ≤ 6.000; versión B ≤ 12.000 (comparación) | tortuga 13.048 (fuera del tope a propósito) |
| M7 | materiales / draw calls | 1 / 1 | — |
| M8 | textura de piel: energía de alta frecuencia (verrugas) en el dorso por banda | > control liso | piel lisa uniforme |
| M9 | sombra pintada: `bake_shading_check` | sin oscurecer la panza a mano | rampa 0,34 del tree_pack |
| M10 | glTF válido | 0 errores | — |
| M11 | lectura a distancia de juego: silueta negra a 6 m reconocida como rana | Joan dice «se lee rana» | el marcador (tubo): no |
| M12 | huesos: ángulo de rodilla (cadera-rodilla-tobillo, 180° = recta) del GLB, medido en reposo, a los 50 % del despegue (cuadro f3, 43 %) y al final del despegue | reposo 16° ±5; 50 % = **47° ±8**; final = 144° ±8. Valores de *L. pipiens* como referencia de otra especie (Johnson 2019, tabla: 16 / 47 / 144; tobillo 46 / 55 / 156; cadera 68 / 107 / 152); las tolerancias ±5 y ±8 son mías (la fuente da SE ±1,1–2,7°) | control negativo en grados: la pata con shape key única (plan B), medida igual entre los vértices de los extremos, da **≤39°** a mitad del despegue (falla los 47 ±8°) y encoge >30 %; una pata sin huesos ni clave se mide igual por sus vértices |
| M13 | colisionador propuesto: esfera r 0,13 centrada en y 0,13 (26 cm de alto) | cubre el alto de la rana (0..0,26) y a lo ancho; a lo largo el cuerpo sobresale 2,5 cm por punta, aceptado | la esfera vieja (r 0,35, de 0 a 0,70): sobra 0,44 m por arriba |
| M14 | animaciones exportadas por NLA: 5 pistas con su nombre y duración | `idle-loop` 2,000 s, `hop-loop` 0,800 s, `eat` 0,400 s, `hit` 0,333 s, `death` 0,600 s; `-loop` sin salto entre el primer y el último cuadro; `tongue` con llaves de 60 fps en `eat` | control negativo (falla a propósito): la tortuga, con otras pistas (`move-loop`, `attack`) y otras duraciones |
| M15 | movimiento **corriendo** mirado: video de las 5 pistas o la galería P1 con la animación puesta (2 saltos seguidos, 1 `eat`, 1 `hit`, 1 `death`), cámara a 1,65 m y a 2 m | se ve que salta y aterriza como rana (no como pelota), que el loop entre saltos no salta y que la lengua se lee; se mira el video o la galería, no poses quietas | el marcador (no tiene animación) |

¿Puede ver el defecto? «Sale caja / juguete / no es rana»: lo ven M2–M5, M11; las verrugas
M8; el aplastamiento del salto M12; el tamaño contra el colisionador M13; animación
ausente, con otro nombre o que salta al repetir: M14; el salto que al correr se ve como
pelota o la lengua que no se lee: M15.

## 4d. PARÁMETROS
<!-- MEDIDA: cuánto mide, cuántos hay, a qué velocidad. ESTRUCTURA: por cada parte móvil, su plano, su ángulo respecto del cuerpo y su límite; o escribir 'sin partes móviles'. -->
MEDIDA: SVL 0,31 m; alto sentada 0,13 m; cabeza 0,14 ancho × 0,115 largo; cuerpo 0,155 de
ancho; ojo 0,022 m; tímpano 0,012 m; pata trasera 0,28 m extendida (fémur 0,10,
tibia-fíbula 0,09, tarso 0,03, pie 0,06 de largo × 0,08 de ancho); mano 0,04 m; boca 0,125 m de
ancho; verrugas 1–3 mm; lengua 0,10 m en reposo, 0,13 extendida, alcance 0,25 m.

VIDA Y DAÑO (calculados con el código; clase guerrero, nivel 1, FUE 5):
- mano vacía (combo, base 15): 15 × (1+0,02·5) × (1+0,03·1) × 1,5 = **25,49** → 2 golpes = 50,98.
- arma básica (espada oxidada: +5 daño y +1 FUE): 20 × (1+0,02·6) × 1,03 × 1,5 = **34,61** → 1 golpe.
- **vida propuesta = 30** (hoy 80): necesita 2 golpes desarmado y 1 con la espada oxidada.
  (Mago y clérigo tienen clase ×1,0: desarmado 17,0 y con garrote 23,1 → 2 y 2 golpes; se
  avisa a Joan en la pregunta 2.) El golpe pesado (35) da 59,5: 1 golpe.
- `damage` de la rana = **0** (no ataca; huye).

MOVIMIENTO (punto 0c): salto de 0,62 m (2 largos de cuerpo; *Xenopus* 1,2–2 BL, Li 2021),
ángulo 40° (Astley 2013), v0 2,49 m/s (vx 1,91, vy 1,60), ápice 0,13 m, vuelo 0,33 s;
despegue 0,23 s (referencia *L. pipiens*) y `hop-loop` 0,80 s; `hop_interval` **2,0 s**
(Joan, 19-dic: ritmo más lento para poder pegarle; se afina en la galería), o sea 1,20 s
de reposo que llena `idle-loop` (bombeo de garganta 1,5 Hz, JEB 1990). Propuesta para
`frog.gd` (fuera de esta tanda, con Claude): `hop_force` 3,5 → **1,60** (es la velocidad
vertical: `frog.gd:71` hace `velocity.y = hop_force`), horizontal `speed*1.5` 3,6 →
**1,91** (`speed` × 0,8), `hop_interval` 1,2 → **2,0**, y el impulso al empezar
`hop-loop`; huye saltando hacia el agua, no persigue. Colisionador
(decisión de Joan, 2026-12-16): esfera r 0,13 m, centro y 0,13 m = 0,26 m de alto, el doble
del alto de la rana; hoy es r 0,35 / y 0,35. A lo largo la rana mide 0,31 m, así que con la
esfera de 0,26 m sobran 2,5 cm por punta (figura `_references/frog/hitbox_rana_26cm.png`).

ESTRUCTURA, por parte móvil (hueso, plano, ángulo, límite) — **13 huesos**: `root` (columna/raíz) 1, muslo `thigh` 2, tibia `shin` 2, pie `foot` 2, brazo `brazo` (húmero) 2, antebrazo `antebrazo` (radio-cúbito) 2, mandíbula `jaw` 1, lengua `tongue` 1:
- raíz / columna (hueso `root`): plano sagital; orienta el cuerpo entero (pitch en el despegue, 0° en el ápice, giro de 180° en `death`, como la tortuga); urosacral 154 → 164° al final del despegue (Johnson 2019).
- mandíbula inferior (hueso `jaw`): plano transversal horizontal a la altura de la
  comisura; 0–25° cerrada→abierta para comer (0–35° en bostezo); límite: piel de garganta
  estira ≤1,25× (shape key `garganta`) sin cortar.
- lengua (hueso `tongue`): plano del piso de la boca, anclada al frente (como la real);
  plegada 0,10 m en reposo → 0,13 m extendida; límite: no sale de la boca más de 0,13 m
  (el resto del alcance lo pone el estirón del cuerpo en el script, `eat`).
- párpados (shape key `parpados`): el ojo se hunde y la membrana baja; 0–80 % de cierre;
  los dos ojos juntos, o uno solo al tragar (JEB 2004).
- patas traseras (huesos `thigh`, `shin`, `foot` por lado): plano del flanco; ángulo de
  rodilla (cadera-rodilla-tobillo, 180° = recta) 16° en reposo → 47° a mitad del despegue →
  144° al final del despegue; tobillo 46 → 55 → 156°; cadera 68 → 107 → 152°; urosacral
  154 → 164° (Johnson 2019); límite: en el ápice la rodilla vuelve a ~100° (f12) y el
  tobillo no cruza la mandíbula (M12).
- patas delanteras (huesos `brazo` y `antebrazo` por lado): apoyo y caída; codo (brazo-antebrazo) 63° (mínimo) → 137°
  (máximo) y muñeca 107° → 170° (Johnson 2019); en `hop-loop` las delanteras se levantan
  desde f4 y se extienden hacia adelante en el vuelo (codo ~90° en el ápice); límite: no se
  hunden en el vientre.
- garganta (shape key `garganta`): 0–100 % (1,4×); en reposo plana; bombeo a 1,5 Hz
  (0,67 s por ciclo) en `idle-loop`.

## 11. VISIBILIDAD
<!-- Cada parámetro de estructura dice en qué vista se ve. -->
- Ancho y largo de cabeza (M2): dorsal y frontal.
- Ojo saliente dorado y tímpano (M2): perfil y ¾.
- Alto sentada y flanco (M2): perfil.
- Patas plegadas, rodilla adelante y tobillo atrás (M5): dorsal y perfil; el apoyo en el
  suelo, de perfil a ras de suelo y desde abajo (M1).
- Verrugas (M8): macro a 0,5 m del dorso y a 2 m.
- Boca abierta y piel de garganta: ¾ frontal con la mandíbula en 25°.
- Lengua extendida: ¾ frontal en el frame de `eat` (0,13 m).
- Pies palmeados: dorsal y planta (desde abajo).
- Aplastamiento del salto (M12): perfil en f3 (43 % del despegue), f7 (fin del despegue) y f12 (ápice, rodilla ~100°).
- Animaciones (M14/M15): `idle-loop` en f10 (garganta llena), `eat` en f4 (lengua fuera, 0,13 m), `hit` en f2, `death` en f18 (panza arriba); **y el movimiento corriendo** (video de las 5 pistas o la galería P1, M15), no solo las poses.

## 4b. COMPOSICIÓN
<!-- Qué zonas respeta y qué oculta. -->
Respeta: la silueta agachada de rana (cabeza ancha, cuerpo que baja a la cadera, muslos
grandes plegados a los lados), ojos arriba y a los lados, línea de la boca ancha, panza
baja apoyada. Oculta: el interior de la boca (oscuro), la cara de abajo del pie cuando se
apoya, el nacimiento de la lengua, la articulación de la cadera bajo el pliegue del muslo.

## 4c. PRESUPUESTO
<!-- Qué NO se modela porque no se ve. -->
No se modela: cada verruga individual (normal map y color), el interior de la boca más allá
de la lengua y la garganta, los dientes (las ranas no tienen), la membrana con grosor (una
cara), las narinas internas, los huevos, los renacuajos (larvas: quedan como ambiente de lago o estanque, no son mobs; Joan, 19-dic), ni LOD a mano
(Godot los genera; la rana además se coloca cerca porque huye). Los huesos son **13** (lista en 4d) y cada
vértice pesa en 1–2 huesos: lo mínimo para que las patas no se aplasten.

## 4f. ESTRUCTURA PORTANTE
<!-- (Arquitectura) qué carga qué, por dónde baja el peso, apoyo/traba/hilada. Si no aplica, decir por qué. -->
No aplica: es un animal, no arquitectura. Exigencia de forma: la panza y los muslos
descansan en el suelo, la cadera a la altura del cuerpo y la rodilla no queda en el aire
(M1 y M5).

## 4e. EFICIENCIA
<!-- Tope de triángulos declarado, con el número de las refs de juego al lado. -->
Tope: **≤ 6.000 triángulos**, 1 material, 1 textura de 1024 px (color) + normal map de
1024, armadura de 13 huesos. Medido hoy en los GLB del juego: tortuga 13.048, halcón
5.688, slime 7.200, king_slime 8.108, serpiente 300. La rana queda casi igual al halcón
(5.688, +5 %) y menos de la mitad de la tortuga: es un mob de ribera que puede haber
varios a la vez en el charco. Costo: 6.000 tris ≈ 3.000 vértices ≈ 144 kB de malla
(48 B/vértice) + pesos (≈ 24 kB estimados); 1 draw call; textura 1024 con su normal
≈ 2–3 MB en tarjeta (estimación), como el halcón (1,24 MB en disco). **Versión B de 12.000
triángulos** (decisión de Joan, 19-dic): mismo generador, mismas vistas y M6–M15, para
comparar el uso de triángulos por tamaño; queda justo bajo la tortuga (13.048). La entrega
es la de 6.000; la B es comparación A/B. Más liviano: 3.500.

## 12. RELIEVE Y SUPERFICIE DE CERCA
<!-- Primera línea: 'llega: sí' o 'llega: no' (¿el jugador puede llegar hasta ahí?). Luego la distancia mínima de cámara y, por superficie, profundidad del relieve y cómo se hace (geometría / mapa de relieve / plano). -->
llega: sí. La rana huye, pero el jugador la alcanza hasta tocarla: distancia mínima de
cámara ≈ 0,5 m.
- Verrugas del dorso: 1–3 mm, en geometría gruesa (bultos por desplazamiento de vértices,
  8–12 bultos grandes) + normal map para los granulos finos.
- Ojos: geometría (globos salientes), pupila e iris en textura; párpado en geometría.
- Tímpano: relieve de 0,5 mm, en geometría o normal map.
- Boca y mandíbula: geometría (comisura y labio son malla).
- Flancos y vientre: lisos; granulos de 0,5 mm solo en normal map.
- Lengua: malla plana en la boca (anclada al frente).
- Pies: membrana en geometría (una sola cara); barro en color.

## 14. GRÁFICAS
<!-- Estampados, logos o dibujos del objeto, que se recrean en esta entrega; o 'sin gráfica: <qué se revisó>'. -->
sin gráfica: revisé las 6 fotos de `_references/frog/`, la ficha y la regla del acto 1
(`_diseno_capas_mundo.md` §2.4: nada tocado por gente en el P1). La rana no lleva marcas,
anillos, letreros ni dibujos; solo manchas, verrugas y el barro del punto 16.

## 5. RAMPA
<!-- N variantes del parámetro dudoso; elige Joan. -->
Tamaño fijado por Joan (13 cm de alto). Queda un par dudoso, en un render antes de gastar
el GLB:
- Boca: comisura antes del ojo / pasada por detrás del ojo (como la foto de Grau).
La coloración salió de la rampa (Joan, 19-dic): 1 modelo café-oliva y la variedad de color
será por especie, con sapo de rulo y sapito de cuatro ojos después y aparte.
Lo que elija Joan queda para la rana y sus gemelos de los pisos 2–5.

## 6. VISTAS DE JUICIO
<!-- Frente, perfil, 3/4 + ingratas (nuca, cenital) + tamaño de uso. -->
- Por mesa: frente, perfil, ¾ alto, atrás, cenital y desde abajo (`views.py`), con el
  maniquí de 1,80 m (`scale_ref.py`); más macro de la piel del dorso, de los ojos y de un
  pie.
- Tamaño de uso: cámara a 1,65 m a 1 m, 3 m y 6 m (`use_size.py`), y silueta negra a 6 m
  (D1 de la rúbrica).
- Tres poses de `hop-loop` en perfil (f3 a mitad del despegue, f7 fin del despegue, f12 ápice), `eat` en f4 con la lengua fuera y `death` en f18 panza arriba.
- **Movimiento corriendo (obligatorio, M15)**: las 5 pistas puestas a correr —en la galería P1 con el AnimationPlayer, o un video de 4 s por pista (idle, 2 saltos seguidos, eat, hit, death) grabado a 30 fps y mirado cuadro a cuadro—. Las poses quietas de arriba no lo reemplazan: es lo que pidió Joan (ver el movimiento, no solo la forma).
- La verdad en Godot: la galería P1 (`game/scenes/dev/p1_gallery.tscn`) con el GLB girado
  360° y la silueta negra; se compara al lado del marcador, que no se borra hasta que Joan
  apruebe.

## 7. LECTURA DEL RESULTADO
<!-- ¿Encaja? ¿Se fusiona con la malla? No '¿está puesto?'. -->
No se pregunta «¿está la rana?» sino:
- ¿Se lee como una rana de verdad a 2 m, agachada y con la panza en el barro?
- ¿Se reconoce como la MISMA especie que la foto de la hembra grande (café-oliva, sin otras coloraciones)?
- ¿La boca abierta y la lengua que sale se leen sin cortar la piel de la garganta?
- ¿Las patas traseras plegadas se leen como piernas, no como bultos, y de verdad saltan
  (M12) sin encogerse?
- ¿Da ganas de perseguirla (se ve viva y huidiza) sin parecer adorable de más?
- ¿Al correr la animación se ve una rana saltando (agacha, estira, vuela, cae de panza) y no una pelota que rebota?
- ¿Sobra algo de «dibujo animado» (ojo gigante, sonrisa, colores neón)?
- ¿La humedad y el barro cuentan que vive al borde del agua?

## 15. PREMORTEM
<!-- Imagina que ya falló en el juego: qué lo mató y cómo se previene. -->
1. **Se lee juguete de plástico** (liso, brillante): M8, verrugas por desplazamiento + normal map, cromaticidad de las fotos.
2. **Flota o se hunde**: M1 y vista de perfil a ras del suelo.
3. **Piernas como bultos**: M5 + dorsal + macro del muslo.
4. **Cara de dibujo animado** (ojo grande, boca sonriente): M2 con el ojo a 0,022 m (0,07 SVL) y comisura recta.
5. **Proporción de rana chica agrandada**: M2 con foto de la hembra grande (cabeza 0,45; pata ≤0,90 SVL).
6. **Es tan chica que no se ve o no se le da**: M13: el colisionador de 26 cm de alto (r 0,13, doble del alto de la rana) y color que contrasta con el pasto; no se achica más.
7. **La boca abierta corta la piel de garganta**: hueso `jaw` + shape key `garganta` con tope 1,25×; se ve en ¾ frontal a 25°.
8. **Barro como sombra**: M9 y `bake_shading_check`.
9. **Textura «moteada»** (canon §17.2.2): manchas desde la cromática de las fotos, no ruido; macro a 0,5 m.
10. **Verde neón de fantasía en P1**: saturación solo lo mágico (§17.2.5); base café-oliva de la foto de Grau.
11. **Las patas se aplastan a medio salto** (shape key lineal): huesos + M12; si el rig no sale, huecos intermedios en las claves (plan B del punto 9) y se mide igual.
12. **El colisionador queda enorme** (r 0,35 de hoy, 0,70 m para una rana de 0,31): se cambia a r 0,13/y 0,13 (26 cm de alto, decisión de Joan; pregunta 2, M13); si no se cambia, la rana sería un blanco fácil y mentiría en la primera persona.
13. **La lengua sale del pico o no se lee**: hueso `tongue` en el plano de la boca; `eat` a 0,13 m + estirón del cuerpo; se ve en ¾ frontal.
14. **El agua nunca llega**: la rana huye pero el agua está lejos y se corre sin rumbo: el script usa `_dist_sq_to_streams` para elegir el lado de huida (frog.gd).
15. **Costo de intentos**: cada etapa se reporta con su número y qué le faltó al motor (tabla en el punto 8).

## 8. ¿SE CONSTRUYE?
<!-- Si el plan ya muestra un defecto visible o un riesgo sin resolver, NO se genera: se repiensa. -->
Sí, por etapas, cuando Joan apruebe este archivo y conteste las preguntas. Claude lo
revisó dos veces (15-dic 22:41 y 18-dic) y esta 4.ª pasada aplica lo que pidió el 18-dic.
Por decisión de Joan (18-dic) esta tanda es el modelo y sus animaciones; lo que la rana
hace en el mundo va después. Etapas: (0) controles: marcador y caja deben fallar M1–M5;
(1) malla gris: cuerpo, cabeza y ojos, vistas de juicio; parada para Joan; (2) huesos y
patas, boca, lengua y las 5 animaciones (`idle-loop`, `hop-loop`, `eat`, `hit`, `death`),
con M12 y M14; (3) piel (textura + barro), GLB de entrega de 6.000 triángulos + versión B
de 12.000 del mismo generador para comparar, gates, galería con la zona de golpe (M13);
(3b) **movimiento corriendo mirado** en la galería o en video de las 5 pistas (M15), antes
de pedir la nota; (4) fuera de esta tanda: cambios de comportamiento en `frog.gd`/`frog.tscn` (necesidades,
huida al agua, vida 30, daño 0), con Claude; el colisionador r 0,13 / y 0,13 se cambia al
entregar el GLB.

Registro de intentos (para medir qué le faltó al motor):
| Intento | Qué se hizo | Qué le faltó al motor |
|---|---|---|
| 0 | ficha + preflight | el router no tiene categoría anfibio (se usa `--allow-unknown`); no hay receta de rig de animal cuadrúpedo (la tortuga es pure shape keys); no hay receta de decimate+bake normal (será para el cristal) |
| 1 | (se anota al construir) | (se anota) |

**Respondido por Joan (2026-12-16):** la zona de golpe va en **26 cm de alto** (el doble del
alto de 0,13 m). Queda como esfera r 0,13 m, centro y 0,13 m (figura
`_references/frog/hitbox_rana_26cm.png`). Como la rana mide 0,31 de largo, la esfera deja
2,5 cm fuera por punta; si eso molesta, se estira la zona de golpe a 0,31 en el largo.

Preguntas que quedan (Joan las deja para después: 1, 2 y 3):
1. **¿La esfera de 26 cm está bien o la estiro a 0,31 de largo?** Recomiendo la esfera
   (como el dibujo): es el doble del alto, se lee en la galería (la zona de golpe en la
   galería del piso 1, como pidió Joan el 17-dic) y no la alarga.
2. **Vida 30** (hoy 80). Con el guerrero (×1,5) el golpe desarmado hace 25,49 (2 golpes) y
   la espada oxidada 34,6 (1 golpe). Mago y clérigo (×1,0) harían 17,0 / 23,1: 2 y 2 golpes.
   ¿La cuenta es con el guerrero? Recomiendo sí; daño de la rana = 0.
3. **Colisionador** en `frog.tscn`: esfera radio 0,35 → **0,13**, centro y 0,35 → **0,13**
   (de 0,70 m a 0,26 m de alto). Lo proponemos; Claude lo revisa y lo cambia, sin commitear.
   ¿Ok?

Respondidas por Joan (2026-12-19):
4. **Solo adulta.** Los renacuajos quedan como ambiente en un lago o estanque, no como mobs.
5. **Un solo modelo café-oliva.** La variedad de color será por especie: sapo de rulo y
   sapito de cuatro ojos, después y aparte.
6. **Sí al tope de 6.000 triángulos, 1.024 px y 13 huesos**, y además una **segunda
   versión de 12.000 triángulos** (mismo generador, mismas vistas) para comparar el uso de
   triángulos por tamaño.
7. **Lengua 0,25 m**, como propuesto (0,10 en reposo, 0,13 extendida + 0,12 de estirón).
8. **Ritmo más lento para poder pegarle**: `hop_interval` ≈ 2,0 s entre saltos (se afina en
   la galería).

Huecos abiertos: (a) cerrado en esta pasada: el punto 1b tiene 4 capturas miradas de 3
juegos terminados (RDR2, ARK y Sons of the Forest); los polígonos de esos modelos no están
publicados y el presupuesto se contrasta con piezas de rana realistas publicadas; (b)
queda la vida para mago y clérigo (depende de la respuesta 2); (c) declarado: la amenaza
de *Calyptocephalella* (infla el cuerpo, abre la boca, salta hacia el oponente; Wikipedia
es/en) NO es una sexta pista en esta tanda: si Joan la quiere, se agrega como pista
aparte.
