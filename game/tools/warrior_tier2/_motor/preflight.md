# PREFLIGHT -- humano guerrero equipado (warrior_ tier 2 del titulo)

Asset: el Warrior de la pantalla de inicio con el EQUIPO TIER 2 del demo (nivel 10). Es a la vez la
primera FORMA tier 2 del Warrior para el sistema de equipo tipo Metin2 (contrato §3c).
Carpeta: `game/tools/warrior_tier2/`. Base name: `warrior_`. Borrador 2026-11-24; revisión 2026-11-27 (cara Skyrim en vez de "mezcla", tras E1 v1 5/10); revisión 2026-11-28 = E1 v3 (tras E1 v2 5/10: "maniquí vacío", barba cuadrada, pelo de hilos sobre fondo negro; Joan eligió la cara de ~5.000 tris); revisión 2026-11-28 tarde = E1 v4 (tras E1 v3 4–5/10: cejas desproporcionadas, pelo mal; Joan eligió él mismo un humano del generador aleatorio de MPFB, `warrior_v4_elegido.blend`), sin aprobar.
Medidas en metros contra el jugador de 1,80 m (landmarks de `_char_build_brief.md` §5:
pie 0,07 · rodilla 0,50 · entrepierna 0,90 · cintura 1,10 · pecho 1,32 · hombro 1,47 ·
mentón 1,56 · tope 1,80; cabeza 0,24; hombro medido en el cuerpo v1 0,603).

## 0. QUÉ ES
- Un hombre de 1,80 m, ancho y de centro bajo (canon §3.1 brief), que lleva ropa de aventurero de nivel bajo: TELA y CUERO acolchado como base, y METAL solo en 5 piezas chicas (1 peto + 2 hombreras + 2 rodilleras). El metal cubre el pecho de 1,50 a 1,14 m y termina ANTES de la cintura (1,10 m), como en Klein (warrior_anime/25) y Casca (01).
- La ropa se pone en capas de adentro hacia afuera, y cada capa es más corta o más chica que la de abajo: pantalón (1,10 → 0,16 m) < túnica (1,53 → 0,66 m) < peto (1,50 → 1,14 m) < cinturón (1,00–1,065 m) < capa (1,48 → 0,98 m, solo espalda). Orden radial: piel 0 · túnica +6 mm · peto +15 mm sobre la túnica · cinturón +8 mm sobre la túnica · capa +20 mm sobre la túnica en la espalda.
- La tela cuelga por gravedad: los pliegues grandes de la túnica y la capa son VERTICALES (±10°) y nacen de donde la tela se sostiene (hombros, clasps de la capa en las clavículas a 1,47 m, cinturón a 1,03 m). Bajo el cinturón la túnica se abre en 2 paneles (frente/espalda) con 2 tajos laterales de 0,88 a 0,66 m, porque una túnica cerrada no deja subir el muslo al sentarse.
- El pantalón es ANCHO y va POR FUERA de la bota (Joan 2026-11-24): diámetro 0,20 m en la rodilla y 0,22 m en el ruedo, ruedo a 0,16 m del suelo, tapando la caña de la bota (tope 0,30 m). Lo que se ve de la bota es el pie y los últimos 0,16 m; el ruedo se arruga en 2–3 pliegues horizontales sobre el empeine.
- El metal no flota ni se pega: el peto CUELGA de 2 correas de 0,04 m que pasan sobre los hombros y se cruzan en la espalda, más 1 correa horizontal a 1,22 m (Bell 05, Agil 28); las hombreras cuelgan del arnés y apoyan sobre el deltoides; las rodilleras se atan con 1 correa de 0,03 m detrás de la rodilla.
- La cabeza va DESCUBIERTA (sin casco ni cintillo, canon neutro 2026-11-24): pelo #241A14 visible, cara REALISTA tipo Skyrim vanilla (Joan 2026-11-27: "iría más por skyrim"; los mapas tienen que poder dar soledad, miedo y terror además de paz, y Metin2 no calza; reemplaza la "mezcla" del contrato §0, que se reescribe aparte). Traducido a geometría: proporciones reales (ojo de ancho 0,030 m, sin agrandar), arco de la ceja adelantado sobre el ojo (rampa R6), ojo hundido bajo esa ceja, pómulo y ángulo de mandíbula como planos que agarran la luz del fuego; el detalle fino (barba de días, desgaste, cicatrices) va en textura y normal, no en malla (skyrim_faces síntesis (a) 1–6). E1 v4 (Joan 2026-11-28 tarde): la CARA Y EL CUERPO son los del humano que Joan eligió del lote aleatorio de MPFB (`warrior_tier2/warrior_v4_elegido.blend`, "el segundo, al lado del poste, casi el mismo porte"), tal cual: yo NO muevo sus rasgos. Lo que agrego: ojos con color de iris, cejas, barba, pelo y piel pintada. Si en el archivo queda más de un humano además del guerrero v1, el elegido es el más cercano al poste de 1,80 m; si eso no deja uno solo, se para y se le pregunta a Joan. (Historia, E1 v3:) la cara cambia como UNA anatomía coherente, al estilo de los editores de personaje (controles de cara de MPFB: ceja, ojos, pómulo, nariz, boca, mentón, mandíbula juntos), no como morph suelto por rasgo; ojos chicos y hundidos bajo la ceja; CEJAS de pelo reales (la v2 no tenía y es lo que más la hace maniquí); pelo = undercut vikingo (hair_undercut_viking 01/02: laterales rapados con sombra de pelo, franja central peinada atrás, cola por la espalda) hecho con un CONTROLADOR propio paramétrico del que el undercut es un preset; barba corta cerrada que SIGUE la mandíbula (nace del contorno de la cara, no un bloque). Piel expuesta = cabeza, cuello, manos (dedos libres) y una franja de antebrazo de ~0,07 m entre la manga (codo +0,03 m) y el brazal (0,17 m desde la muñeca) (contrato §0, warrior_archetype c.1).
- Cada pieza REEMPLAZA su región del cuerpo, no la viste (contrato §3c): el cuerpo debajo se oculta con MASK y la pieza usa el mismo esqueleto. Regiones que oculta este set: torso, pelvis, brazo_sup L/R, muslo L/R, pierna L/R, pie L/R (10 de 16); quedan visibles cabeza, cuello, mano L/R y antebrazo L/R (6 de 16).
- En la pantalla de inicio está SENTADO a la derecha del fuego, mirando hacia -x (al fuego y al rescate), con la cabeza a 1,15–1,22 m del suelo (placeholder `title_screen.gd:517`: cápsula de 1,1 m en (1,0; 0,55; 0,6)), y en el juego está de pie en A-pose/rig: el mismo modelo, dos poses.

## 0b. CON QUÉ TRUCO
- Cuerpo: base MPFB con helpers (técnica establecida del router `humano`, `recetas/mpfb_human.py`), el MISMO cuerpo de `char_warrior_male_mh.blend` (macros gender 1,0 · age 0,58 · muscle 0,86 · weight 0,62 · proportions 0,42, `_char_warrior_male_v1.md` §3). No se infla el cuerpo: la masa la pone el equipo (v1 §6 regla 5).
- Ropa y armadura: familia "tela sobre cuerpo" + "armadura por capas". Técnica establecida del juego: la pieza REEMPLAZA la región + MASK (contrato §3c), construida como CÁSCARA a partir de las caras de la región del cuerpo, empujada hacia afuera, con los pliegues grandes modelados y sin simulación (contrato §3b "tela modelada plegada"; `_modeling_knowledge_base.md` §Clothing/garments). No está en el registro del motor: se declara `--custom ropa`.
- Metal duro (peto, hombreras, rodilleras, hebillas): cáscara de la región + Solidify SOLO en bordes libres + bisel + Weighted Normal (KB §Hard-surface), hebillas y correas con geometría (techo Skyrim, contrato §3b).
- Pelo E1 v4 = el mismo controlador con el preset `undercut_vikingo` CORREGIDO contra hair_undercut_viking 01 (en v3 salió mohicano: rapado 92 mm sobre la oreja, franja delgada y plana): línea del rapado a la altura de la sien, 20–40 mm sobre el tope de la oreja; franja ancha = 45–55 % del ancho del cráneo visto desde arriba; volumen arriba 40–60 mm, peinado atrás, bajando a 10–15 mm en la coronilla trasera; cola que nace en la coronilla, con 2–3 mechones y un amarre de cuero; laterales rapados con sombra de pelo al ras VISIBLE (valor más oscuro que la piel, con dirección), no calvos.
- Pelo (E1 v3): CONTROLADOR propio `warrior_hair_ctl` (función con parámetros, no un pelo fijo): altura de la línea del rapado sobre la oreja, ancho de la franja, largo y caída de la cola, número de trenzas, volumen sobre el cráneo (mm), dirección de peinado, color raíz→punta, densidad de cards. El undercut vikingo es el PRIMER preset; cambiar de peinado = otro preset, sin tocar código. Construcción: lateral rapado = color + normal en la textura de piel (sombra de pelo al ras con dirección, hair_undercut_viking síntesis 2); franja = cap pegado al cráneo (5–15 mm, head_anatomy_metahuman "pelo pegado") con textura de pelo con dirección (NO negro: el color del pelo con raíces más oscuras), encima cards que siguen guías sobre el cráneo hacia la nuca, solapadas, y la cola como cards en abanico + 1 amarre. Atlas de cards NUEVO con color, raíz oscura, punta clara y brillo en la dirección del mechón (la v2 tenía mechones grises sobre alfa y en el render se leían como hilos sobre negro). Cap opaco + cards con alpha en capas + mechones sueltos (router `pelo`, KB §Hair three-layer).
- Cejas y barba (E1 v3): cejas = 2 tiras de cards cortas sobre el reborde óseo, densas adentro y afinándose afuera (head_anatomy_metahuman "Ojos"), más sombra en la textura. Barba corta = máscara en la textura de piel que se calcula desde la malla (contorno de mandíbula, mejillas bajo el pómulo, bigote, mentón; borde de mejilla difuso) + normal de pelo corto + una capa fina de cards de ≤ 8 mm SOLO en el contorno de la mandíbula y el mentón para que la silueta tenga pelo. Prohibido el bloque: la barba sigue la superficie (offset ≤ 8 mm medido). E1 v4: la textura de barba es pelo corto DENSO con dirección (hacia abajo en mejillas, hacia el mentón en el cuello), no puntos (en v3 de perfil se leía como granos).
- Piel E1 v4: variación de color, no naranja pareja: más roja en nariz, orejas, mejillas y nudillos; más oscura y fría en la zona de barba y en las sienes rapadas; valor que varía en manchas grandes suaves (sin sombra horneada, gate `bake_shading_check`). Ojos: iris con color (R11), esclera gris-rosada, no blanca pura (head_anatomy_metahuman "Colores"). DESCARTADAS y no se usan: `polygon_shells`, `offset_shell`, `blade_sticks_mane` (router `pelo`; contrato §5 fila hair_polygon_shells "técnica descartada"). El pelo actual de 38 placas (`gen_char_hair_plates.py`) es de la familia descartada y no se reusa.
- Cabeza E1 v4: la cara densa es la del humano elegido por Joan (MPFB, misma topología base que v1, así sirven los mismos grupos, UV y regiones). Retopología a 5.000 (4.250–5.000) + normal horneado desde la densa, igual que v2/v3. Sin targets agregados por mí: R8 queda descartada (v3 4–5/10). Su cuerpo reemplaza al de v1 para este set (Joan lo eligió por porte); se re-miden altura, hombro y cabezas y se reportan contra v1 (1,800 m, 0,603 m, 7,5).
- Cabeza: no se usa `realistic_head_dilated` (descartada por el router `humano`). E1 v3: la cara se arma con los TARGETS DE CARA de MPFB (instalados, verificado 2026-11-28: carpetas eyebrows 6, eyes 72+, cheek 16, chin 15, nose 42, mouth 44, forehead 8, head 27, ears 44 targets) aplicados juntos sobre la base de v1, como un editor de personaje: cada variante de R8 es un juego COMPLETO de valores (ceja adelante/abajo, ojo más chico y hundido, párpado superior que tape el tercio del iris, pómulo, mandíbula y mentón más anchos, nariz con puente, labio), sin dilatar el cráneo, que mantiene 7,5 cabezas. El morph suelto de R6 (v2) queda como control. Los targets se aplican a la malla densa ANTES de la retopología, así la forma entra en la de 5.000 y en el normal horneado. Después, retopología de la cara (la MPFB tiene 11.212 tris; el pelo de v1 mide 1.772) a cada presupuesto de la rampa R7 (1.700 / 3.000 / 5.000 tris de cara), y normal map horneado desde la malla densa para cada una: así entra el detalle Skyrim (contrato §3b) sin pagar tris. Cada presupuesto se construye POR SEPARADO desde la densa, con sus loops pensados para ese número; ninguno sale de decimar otro (Joan 2026-11-27: "si lo construyes para 1700, en 5000 se ve raro igual"). Textura curtida: barba de días, piel desigual, 0–2 cicatrices según R6.
- Pose sentada: `recetas/pose_solver.py` sobre el rig MPFB `mixamo` (esqueleto común de los 6, Joan 2026-11-24; `add_human_rig` después de cualquier reproporción). Descartado `skin_modifier_skeleton` (router `humano`).
- Brazales en el título: PUESTOS (Joan 2026-11-24). Si la escena los quisiera sueltos (boceto titlescreen "brazaletes sueltos tirados alrededor"), son las MISMAS mallas de `hands` colocadas como prop.

## 9. TÉCNICAS CANDIDATAS
Cuerpo base:
- mpfb_human_base sobre `char_warrior_male_mh.blend` (macros fijados): ventaja anatomía aceptada por Joan y medida (1,800 m, 7,50 cabezas, hombro 0,603) y cara ya realista, que es el objetivo Skyrim; riesgo cara MPFB densa (11.212 tris) que obliga a retopología; precedente rem v8 + guerrero v1. ELEGIDA: es la única base con anatomía ya aprobada y medida, y bajo el equipo el cuerpo se oculta en 10 de 16 regiones.
- Base Quaternius "Ultimate Modular Men": ventaja ya rigeada y animable con la librería universal; riesgo descartada por el brief §0 (cuerpos propios por clase, hombros a 6 cm entre clases); precedente `char_warrior_base.gltf`.
- Skin modifier sobre esqueleto: DESCARTADA por el router `humano` (tubos, rem v7).
Ropa de tela (túnica, pantalón, capa):
- Cáscara de región + offset + pliegues grandes modelados + MASK (shell_region_replace): ventaja cero clipping por construcción, rig gratis por Data Transfer de pesos; riesgo pliegues que no leen si se modelan chicos (< 1,5 cm); precedente contrato §3c + KB §Clothing. ELEGIDA porque es la técnica que el contrato fija y la única que encaja con el reemplazo por región.
- Simulación de tela congelada (cloth sim → shape key): ventaja caída real en la pose sentada; riesgo el drape es pose-específico y el contrato §3b deja la simulación AFUERA; precedente ninguno en el juego.
- Prenda separada conformada con `bvh_glue` sobre el cuerpo completo: ventaja receta registrada; riesgo vuelve el problema de clipping que §3c elimina, y el cuerpo debajo cuesta tris; precedente mouth_lip (no ropa).
Metal (peto, hombreras, rodilleras):
- Cáscara de región + Solidify en bordes libres + bisel 2 mm + Weighted Normal: ventaja silueta limpia y canto que agarra la luz del fuego; riesgo Solidify Simple explota con bordes abiertos (anti-receta, Blender #110057); precedente KB §Hard-surface. ELEGIDA, con `preflight_destructivo.py` antes de cada Solidify.
- Bloque booleano esculpido por separado: ventaja control del perfil; riesgo no copia la curvatura del torso y despega 2–4 cm; precedente ninguno.
- Pintado sobre la túnica (albedo/normal): DESCARTADA por contrato §3b ("armadura: capas modeladas, hebillas con geometría") y por la anti-receta de rasgos nítidos por vertex paint.
Correas, hebillas, vendas:
- Tira paramétrica construida sobre la superficie + `bvh_glue` con offset 2–3 mm: ventaja no se entierra; riesgo z-fight bajo outline; precedente ribbon_tinta / mouth_lip. ELEGIDA para correas y vendas que cambian la silueta (correas del peto, extremos sueltos de vendas).
- Solidify de un ribbon conformado: DESCARTADA (anti-receta: lo entierra).
- Solo normal map: ventaja 0 tris; riesgo una correa no cambia de silueta y se lee calcomanía; precedente KB "folds MICRO = texture". Se usa solo para costuras y acolchado (espaciado 4 cm = 14 px a 2 m).
Rasgos de cara (E1 v4):
- Humano del generador aleatorio de MPFB elegido por Joan: ventaja la cara la juzga quien la ve bien (Joan), en vez de traducir refs a números; topología y UV de MPFB iguales a v1; precedente ninguno. ELEGIDA.
Rasgos de cara (E1 v3, historia):
- Targets de cara de MPFB juntos (preset de editor): ventaja anatomía coherente (los targets están hechos para combinarse sobre esta malla y mantienen proporciones), es lo que Joan pidió ("como lo hacen los que editan caras"); riesgo valores chicos invisibles (LECCIONES "valores correctos e invisibles", R6 v2 casi no se distinguía); precedente cuerpo v1 por macros MPFB. ELEGIDA, con pasos grandes y medidos en mm.
- Morph local por rasgo en mm (R6 v2): ventaja control exacto; riesgo cada rasgo se mueve solo y la cara pierde coherencia (v2 5/10); precedente E1 v2. Queda como CONTROL.
- Escultura manual de la densa: ventaja máxima libertad; riesgo no es reproducible por parámetros ni sirve para las otras 5 clases; precedente ninguno. DESCARTADA.
Cejas:
- Cards cortas sobre el reborde + sombra en textura: ventaja silueta de ceja real a 0,7 m y lectura a 2 m; riesgo cards que flotan; precedente cards del pelo. ELEGIDA, pegadas con `bvh_glue` proud 1–2 mm.
- Solo textura: ventaja 0 tris; riesgo a 0,7 m se lee pintada; precedente v2 (no se veía ceja). Solo como base bajo las cards.
Barba:
- Máscara de textura calculada desde la malla + normal + cards ≤ 8 mm en el contorno: ventaja sigue la mandíbula por construcción, silueta con pelo; riesgo borde duro de la máscara; precedente ninguno en el juego. ELEGIDA.
- Cáscara offset de la zona de barba (v2 variante c): DESCARTADA, salió bloque cuadrado (Joan 2026-11-28) y es la familia `offset_shell` descartada.
Pelo:
- Controlador paramétrico `warrior_hair_ctl` (presets) que genera cap + cards por guías sobre el cráneo: ventaja cambiar peinado = cambiar preset (Joan: "el pelo también debería poder cambiarse así"), sirve para las otras clases; riesgo más código antes del primer resultado; precedente generador de cards de v1/v2. ELEGIDA.
- Cap opaco desde `scalp` + cards con alpha en capas nuca → lados → frente (fijo, sin controlador): ventaja cobertura 100 % por construcción (30,3 % → 0,1 % expuesto, KB §Hair); riesgo no existe `toon_hair.gdshader` en el juego (verificado 2026-11-24: 0 archivos; control: la misma búsqueda encontró `_review_skin_tones/`); precedente guerrero 2026-08-15. ELEGIDA (técnica establecida del router `pelo`).
- Placas conformadas (38 placas actuales): DESCARTADA (familia polygon_shells/offset_shell).
- Cáscaras offset: DESCARTADA (router `pelo`).
Retopología de la cara (MPFB 11.212 → 1.700 / 3.000 / 5.000, una malla por presupuesto):
- Proxy de baja de MakeHuman/MPFB: ventaja topología de cara pensada para animar y mismos UV; riesgo NO está instalado (verificado 2026-11-27: la carpeta de datos de la extensión MPFB solo trae `3dobjs/base.obj`, objetivos, UV y rigs; control: la misma búsqueda encontró `base.obj`) y traerlo es descargar el pack de sistema de MakeHuman; además da UNA densidad, no tres. Descartada para esta rampa.
- Quadriflow remesh de la cara densa con `target_faces` por presupuesto, guías de borde en el contorno de ojos, boca y orejas (`use_preserve_sharp` + costuras marcadas en esos anillos), reproyección (shrinkwrap) y normal horneado desde la densa: ventaja densidad exacta por presupuesto, quads, cada una con sus propios loops; riesgo loops que no siguen ojo y boca (mala deformación al hablar o parpadear); precedente KB §Rigging (loops en articulaciones). ELEGIDA: es la única que construye tres presupuestos por separado sin descargar nada.
- Decimate collapse como malla final: DESCARTADA (KB "decimate ≠ retopo", premortem "murió al animar").
Pose sentada:
- A-pose de modelado → rig MPFB → `pose_solver` (aim + two_bone_ik) para el título: ventaja un solo modelo para juego y título; riesgo la tela se comprime en cadera/rodilla; precedente rem v8 de rodillas. ELEGIDA.
- Modelar sentado directamente: ventaja drape perfecto en el título; riesgo dos modelos, no se rigea, rompe la forma tier 2 del juego; precedente ninguno.
- Shape key correctiva de pose sentada sobre el modelo rigeado: complemento de la elegida, solo donde la tela atraviesa (> 3 mm) en la pose.

## 13. CATEGORÍA Y HERMANO
Personaje (Warrior jugable / NPC de escena), vive en la pantalla de inicio (salón de tumba, sentado junto a la fogata) y en el juego como jugador o compañero de party; comportamiento neutral, en reposo (sentado, fuma, observa el rescate).
- Categoría real del router: `humano` (+ `pelo` para la ranura de la cabeza). Hermanos cuya función se reutiliza: `char_warrior_male_mh.blend` (cuerpo, macros y auditoría de `gen_char_warrior_male_mh.py`), `recetas/mpfb_human.py` (`region_ids` ya etiqueta regiones por prefijo de hueso: es la base de los grupos de región del §3c), `recetas/pose_solver.py` y `reproportion_humanoid.py` (rem v8), `game/tools/blender/measure_hair_coverage.py` (su método emisivo se reusa para medir cuerpo visible bajo el equipo).
- Forma = por clase y por tier (contrato §3c): este set es la forma Warrior tier 2. Material (rojo tierra/cuero/hierro) y marcador (ninguno: tier 2 sin mob) son capas aparte, así que la forma se construye con UV propias para cambiar material después sin tocar malla.
- Alcance, decisión: espada (`main_hand`), escudo (`off_hand`) y pipa quedan FUERA y son assets HERMANOS (familia "prop"/RPG weapons, rígidos, origen en el agarre, KB §RPG weapons y §Small accessories). Razones: (1) en el título no los lleva puestos: espada y escudo están apoyados en el muro (`title_screen.gd:518-526`, escudo r=0,38 m, espada 1,05 m); (2) son de otra familia y otro tope (2.200 y 1.600 tris, research §3); (3) se intercambian por ítem sin tocar el cuerpo. Se dejan definidos los SOCKETS: mano derecha (agarre de espada y pipa), antebrazo izquierdo (escudo), cadera izquierda (vaina, si se decide). Precedentes existentes para esos hermanos: `Sword_Bronze.gltf` y `Shield_Wooden.gltf` de Quaternius en `assets/art/_raw/`.
- Asiento (bloque de escombro de 0,25 m): escena, no asset. Brazales: puestos en el título (Joan 2026-11-24).

## 16. ENTORNO Y MARCAS
- Dónde vive: salón de tumba antigua bajo tierra (titlescreen/_synthesis.md "tumba antigua, no dungeon genérico"): sin sol, aire quieto (el humo sube vertical), seco y polvoriento con algo de humedad donde las raíces rompieron el techo; ~10–14 °C (estimado, subterráneo); luz = fogata cálida a 1,6 m a su izquierda (-x) + antorcha del pasillo a la derecha. Uso: veterano que viene peleando y caminando por piedra y polvo, y ahora descansa sentado.
- Pantalón: polvo de tumba ocre gris (#7A6E5E) subiendo desde el ruedo hasta 0,20 m del suelo, más denso abajo; 2 parches de roce/polvo de 0,08 m en las rodillas (se arrodilla) bajo y alrededor de la rodillera.
- Botas: polvo hasta 0,12 m, punta raspada (cuero más claro #6A4E38 en 0,04 m de la puntera), suela gastada en el talón; nada de barro húmedo (piso seco).
- Túnica: ruedo deshilachado con 3–4 muescas modeladas (cambian silueta) de 1–3 cm; polvo en los últimos 0,06 m del ruedo; la parte de atrás que apoya en el asiento con polvo en la pose sentada (textura de la variante título, no del modelo de juego).
- Capa: ruedo con polvo en los últimos 0,08 m y 2 desgarros chicos; lana mate sin brillo.
- Metal (peto, hombreras, rodilleras): hierro oscuro #2E3034 con desgaste a plata oxidada #B8B8B0 SOLO en aristas convexas (3–6 mm, donde roza), óxido marrón (#6B4A33) en los remaches y en la junta de las láminas (humedad retenida), 2–3 abolladuras chicas en el peto (normal map, 1–2 mm).
- Cuero (brazales, cinturón, bolsos, botas, correas): más claro y agrietado en los pliegues de uso (muñeca, hebilla del cinturón), oscurecido por grasa de manos en el brazal derecho.
- Mano derecha: dedos índice y pulgar con hollín leve de la pipa (#3A3330 al 30 %). Nada de hollín general: la fogata está a 1,6 m.
- Sin musgo ni verdín: el guerrero no vive en la tumba, está de paso; el verde es de las raíces del techo, no de él.
- Sin sombra horneada: el polvo va por ALTURA y por zona de contacto, nunca por oclusión (feedback_la_luz_hace_la_sombra; gate `bake_shading_check.py`, r > -0,3).

## 1. REFS CARGADAS
- `game/docs/art/_references/warrior_anime/_synthesis.md` leída entera: síntesis (a) 1–6, tabla (b) pierna/pie/proporción, "Decisiones de Joan (2026-11-24)", propuesta por ranura. Imágenes MIRADAS (no contadas): 25 Klein turnaround (peto oscuro con arnés, hombreras de láminas, túnica roja, pantalón ancho), 13 Brain sheet (muñequeras, cinturón con faja, botas con vendas, veterano sin armadura), 05 Bell equipment sheet (peto de una pieza con correas, cinturón con bolsos, vuelta completa), 01 Casca (peto que termina en la cadera, capa corta roja). 31 Benimaru citada por la síntesis (silueta solo con tela).
- E1 v3 (2026-11-28): `hair_undercut_viking/_synthesis.md` entera + imagen 01 MIRADA (lateral rapado alto, franja peinada atrás, cola larga por la espalda, barba corta cerrada); `head_anatomy_metahuman/_synthesis.md` entera + imagen 01 MIRADA (ceja densa adentro sobre el reborde, párpado que tapa el tercio superior del iris, labio inferior más lleno, línea de pelo con entradas) y sus 6 proporciones medibles; `character_creation_easy/_synthesis.md` (benchmark de acabado de personaje). E1 v2 MIRADA: `_runs/e1_v2/views/warrior_sheet_0.7m_frente.png` y `_perfil.png` (sin cejas, pelo casco, barba bloque, piel naranja pareja, puntos oscuros en el cuello) y `warrior_hair_atlas.png` (mechones GRISES sobre alfa, sin color propio).
- `game/docs/art/_references/skyrim_faces/_synthesis.md` (escrita 2026-11-27) y sus 5 imágenes MIRADAS: 01 y 03 son de Skyrim moddeado (piel de alta, luz ENB), 04 es vanilla (25 NPC con nombre). Objetivo = forma de 04 + clima de luz de 03 (fuego, sombra de ceja sobre los ojos).
- `warrior_archetype/_synthesis.md`: (a) 1–6, (b) registro veterano curtido, (b.2) hombrera asimétrica / dos armas, (c.1) piel expuesta = rostro/cuello/manos/antebrazo, (c.2) cuello y trapecio, (c.3) cara ósea.
- `titlescreen/_synthesis.md`: "Pase de detalle 2026-08-08 → El guerrero" (sentado, quizá sin casco, escudo y espada contra la pared, brazaletes sueltos alrededor), "Forma — composición", "La antorcha define la luz". Boceto `titlescreen_sketch_hand_scene.jpg` MIRADO: guerrero sentado bajo con pelo largo, pipa a la boca, escudo redondo con umbo y espada vertical detrás a la derecha.
- `game/scenes/ui/title_screen.gd:471-526` (placeholders, luz del fuego `omni_range 1.5`) y `:17-18,242-247` (CAM_POS (-0,3; 1,6; 7,4), fov 58).
- `art/_asset_creation_contract.md` §0 (primera persona, base + equipo, cara MEZCLA, silueta y color por clase, tamaño de uso), §2 (composición, 152 grupos), §3 (presupuesto), §3b (techo Skyrim), §3c (forma/material/marcador, REEMPLAZA + MASK, regiones mínimas, tabla Warrior torso / brazo_sup+antebrazo / muslo+pierna), §5 (fila tela colgante "modelada plegada").
- `art/_char_build_brief.md` §2.1 silueta=geometría / superficie=textura, §2.2 albedo+normal+roughness, §2.7 anti-clon, §3.1 canon guerrero y paleta, §4.4 vistas, §5 números fijos.
- `art/_char_warrior_male_v1.md` §3 macros y medidas, §6 reglas 2 (shape keys), 3 (dos luces), 5 (masa del equipo).
- `art/_modeling_knowledge_base.md` §Rigging, §Shading, §Hair three-layer, §Clothing/garments, §Hard-surface, §Small accessories, §RPG weapons.
- `game/shared/systems/equipment.gd:7-25` (12 ranuras; este set cubre chest, hands, legs, feet, belt, cape).
- `~/proyectos/motor-blender/research/tris_humanoid_equipado.md` §0–§4 (topes provisionales).
- `~/proyectos/motor-blender/recetas/mpfb_human.py` gotchas 1–6; `CREATION_PROTOCOL.md` §1, §2c, §2d, §3.

## 1b. REFS DE JUEGO
- Skyrim, Farkas (`warrior_archetype/07_skyrim_farkas.jpg`, render in-game, MIRADO): geometría = placas del peto, hombreras, faldón de cuero por paneles, cinturón con hebilla grande, grebas; textura/normal = grabados, costuras, piel en los bordes, vendas del antebrazo; desgaste = brillo pintado en aristas + oscuro en el fondo del grabado. Polígonos: SIN cifra verificable (research §1). Es el techo de fidelidad (contrato §3b).
- Skyrim vanilla, grilla de NPC (`skyrim_faces/04_skyrim_npc_grid.png`, render in-game, MIRADO): caras de proporción real; geometría = solo la forma general de cráneo, ceja, nariz y mandíbula; textura/normal = barba de días, suciedad, piel desigual, pintura de guerra; iluminación pone la banda de sombra bajo la ceja. Polígonos: SIN cifra verificable. Es el objetivo de la cara.
- SAO, Agil (`warrior_anime/28_sao_agil.jpg`, render de juego, MIRADO): peto frontal de una pieza colgado de 2 correas al hombro (sin espaldar), pantalón ancho, brazales de cuero; geometría = peto, correas, hebilla; textura = sombreado plano anime, casi sin desgaste. Polígonos sin cifra. Confirma "peto frontal + arnés" como forma de juego terminado.
- Path of Exile, personaje con capa (`poe_visual_bar/poe_dock_ruins_skill_vfx_cape.jpeg`): la capa lee como tela por pliegues grandes de geometría que atrapan luz y sombra (brief §2.3). Cifra oficial PoE 2011: ~1.500 tris por personaje (research §1, dev diary GGG), isométrico.
- Diablo II Resurrected, Bárbaro (`warrior_archetype/11`, arte oficial, NO render in-game): medido en v1 §6 regla 5: brazos a la par del blockout y piernas 25 % más finas; la masa la ponen botas y faldón.
- Hueco declarado: no hay en el repo ninguna imagen de personaje equipado de Valheim, Metin2 ni Dark and Darker (`dark_and_darker_faces/` solo tiene `_synthesis.md`), y ninguno de los tres tiene cifra de tris pública (research §1). El tope se fija por la prueba de calidad (punto 5), no por estas refs.

## 10. INVESTIGACIÓN VISUAL
- Klein, `warrior_anime/25` (vista frontal, figura ≈ 430 px de suela a coronilla, medido a ojo sobre la imagen): tope del peto 0,84 H → 1,51 m; fondo del peto 0,58 H → 1,05 m; ruedo de la túnica 0,42 H → 0,75 m; tope de vendas de canilla 0,19 H → 0,33 m; hombrera de 3 láminas ≈ 0,21 m de alto.
- Casca, `warrior_anime/01` (figura ≈ 950 px): fondo del peto 0,56 H → 1,01 m; ruedo de la capa corta 0,58 H → 1,04 m; capa solo en espalda y hombros, faldón de tela bajo el peto.
- Brain, `warrior_anime/13` (figura ≈ 420 px): cinturón a 0,62 H → 1,11 m; muñequera ≈ 0,09 m; bota alta hasta 0,30 H → 0,54 m (pierna metida: el caso que Joan descartó para pantalón ancho).
- Bell, `warrior_anime/05`: peto de una pieza solo frontal con correas cruzadas; 2–3 bolsos colgando del cinturón a la cadera, del tamaño de la mano (≈ 0,12 × 0,10 m).
- Antropometría (recordado, sin verificar en esta sesión: ANSUR II / Drillis-Contini vía `recetas/canon/humano.py`): altura sentado ≈ 0,52 H → 0,94 m; antebrazo ≈ 0,146 H → 0,26 m; brazo ≈ 0,186 H → 0,33 m; flexión máxima de cadera ≈ 120°.
- `title_screen.gd` (medido en código): cámara a 7,0 m del guerrero, fov 58° → 139 px/m a 1080 p → cuerpo sentado ≈ 160 px, cabeza ≈ 33 px. Cámara del jugador (fov por defecto 75°, sin override encontrado en `scenes/player`): 352 px/m a 2 m (cabeza 84 px), 70 px/m a 10 m (cabeza 17 px), 35 px/m a 20 m (cuerpo 63 px).

| Parámetro | Valor | Unidad | Fuente |
|---|---|---|---|
| tope peto | 1,50 | m | Klein 25 (1,51) |
| fondo peto | 1,14 (rampa 1,08/1,14/1,20) | m | Klein 1,05 · Casca 1,01 · síntesis (a.1) "termina antes de la cintura" (1,10) |
| ancho peto (frente) | 0,34 + 2 × 0,12 de envoltura lateral | m | ancho de torso medido en vivo a 1,32 m + 0,015 de holgura (se deriva de la malla, LECCIONES 8) |
| ruedo túnica | 0,66 (rampa 0,58/0,66/0,75) | m | Klein 0,75; debe quedar ≥ 0,09 m sobre el tope de la rodillera (0,565) |
| hombrera | 0,15 × 0,13, 2 láminas de 0,07 solapadas 0,015 | m | Klein (0,21, más grande) bajado a "chicas" (síntesis a.1) |
| rodillera | 0,11 ancho × 0,13 alto, centro 0,50 | m | brief §5 rodilla 0,50 |
| cinturón | 0,065 ancho, 1,00–1,065, hebilla 0,07 × 0,06 × 0,012 | m | Brain 1,11 bajado a cadera (centro bajo, contrato §0) |
| bolsos | 2: 0,13 × 0,10 × 0,05 (cadera der.) y 0,11 × 0,09 × 0,045 (atrás izq.) | m | Bell 05 |
| capa | clasps 1,47; ruedo 0,98; ancho de ruedo 0,70; 5–7 pliegues de 0,02–0,03 | m | Casca 1,04 |
| pantalón | Ø 0,20 rodilla, Ø 0,22 ruedo, ruedo a 0,16 | m | Klein/Gyomei pierna ancha + decisión Joan |
| bota | caña hasta 0,30, suela 0,025, largo de pie 0,27 + 0,015 | m | Brain 13 (bajada bajo el pantalón) |
| brazal | 0,17 desde la muñeca (≈ 2/3 del antebrazo de 0,26) | m | Brain 13 + antropometría |
| altura sentado (coronilla) | 1,15–1,22 | m | asiento 0,25 + 0,94 sentado − inclinación 10° |

## 2. LECCIONES APLICABLES
- Pelo del guerrero 2026-08-15/22 (LECCIONES 6, REGLAS §1): placas/cáscaras = gorro y agujeros → cap + cards con alpha; las placas actuales no se reusan.
- Tortuga, húmero bajo el caparazón (LECCIONES 2, CREATION_PROTOCOL §2d) → cada parámetro estructural lleva su condición de VISIBILIDAD con SystemExit: rodillera bajo el ruedo de la túnica, pantalón por fuera de la bota, hombrera bajo la capa, peto bajo la capa (punto 11).
- Métricas ciegas / banco sin control (LECCIONES 3, 12) → la prueba de tris lleva un control de 3.000 que DEBE verse peor; la medición de cuerpo visible lleva un control (sin cinturón) que DEBE mostrar piel.
- Tortuga sin renglón estructural (LECCIONES 5, hueco del router `humano`) → 4d escribe plano/ángulo/límite por cada parte móvil del equipo.
- Ojos sin cejas (LECCIONES 7) → el MASK se arma desde la lista COMPLETA de 16 regiones y falla si alguna no está ni oculta ni en la lista de expuestas.
- Codo contra ancho viejo (LECCIONES 8) → ancho del peto, offset y largos se derivan de la malla evaluada, no se copian de esta tabla.
- 4 mobs blancos un mes (LECCIONES 9) → materiales como imagen o FLOAT_COLOR, verificado con `_glb_truth_render.py` y en Godot.
- Muro de la tumba, 38.842 tris (LECCIONES 16) → tope declarado antes (4e) y fijado por prueba (5).
- Guerrero v1 §6 regla 2 (ojo a 1,545 vs 1,686 por shape keys) → las cáscaras se sacan de la malla EVALUADA (`evaluated_mesh.py`).
- Guerrero v1 §6 regla 5 (Bárbaro: masa del equipo) → no se toca el dial de músculo; el ancho sale de la ropa.
- Guerrero v1 §6 regla 3 (cuatro luces aplanan) → vistas con DOS luces (key cálido + contraluz frío).
- rem v8 (cabeza dilatada, router) → la mezcla de cara no dilata el cráneo.
- E1 v3 4–5/10 (Joan 2026-11-28): (1) traducir refs a valores de targets se pasó de rango (4 controles > 1,0) y dio ceja de cavernícola → la cara la elige Joan; (2) el preset del pelo se midió mal (rapado 92 mm sobre la oreja = mohicano) → M11 ahora mide la línea del rapado con tope; (3) la barba en puntos se lee como granos → textura de pelo corto con dirección; (4) piel naranja pareja → variación de color.
- E1 v2 5/10 (Joan 2026-11-28): (1) sin cejas = maniquí, aunque la forma mejore → cejas son pieza obligatoria; (2) barba por cáscara = bloque cuadrado → la barba nace de la superficie y del contorno de la mandíbula; (3) atlas gris sobre alfa = hilos sobre negro → atlas con color, raíz y brillo, y cap con textura de pelo debajo; (4) rasgos movidos uno a uno = cara incoherente → targets de cara juntos; (5) refs de pelo y anatomía existían y no se cargaron → barrido de `_references` por parte (skill blender-asset-smith).
- Rocas con "musgo" pintado parejo (REGLAS §1, punto 16) → polvo por altura y contacto, no parejo.

## 3. RECETAS DEL MOTOR
- `mpfb_human.py`: `mpfb_human_base`, `add_human_rig` (después de cualquier reproporción), `strip_helpers`, `region_ids` (base de los 14 grupos de región).
- `evaluated_mesh.py`: `morphed_coords` para construir cáscaras sobre la malla con shape keys.
- `pose_solver.py`: `aim`, `two_bone_ik`, `orient_palm`, `eval_points` para la pose sentada y la mano con la pipa.
- `bvh_glue.py`: correas, hebillas y vendas pegadas proud 2–3 mm.
- `preflight_destructivo.py`: antes de cada Solidify de bordes libres (peto, hombreras, rodilleras, capa).
- `bake_procedural.py` + `bake_shading_check.py`: desgaste y polvo a imagen/FLOAT_COLOR, gate sin sombra pintada.
- `material_swatch.py`: probar tela, cuero y hierro sobre CUBOS antes de vestir.
- `mesh_quality.py` (tope de tris por pieza), `gltf_check.py`, `physics.py` (interpenetración BVH entre piezas, en A-pose y sentado), `scale_ref.py` (poste 1,80 m), `views.py`, `rubric.py`.
- Del juego: `measure_hair_coverage.py` (método emisivo para cuerpo visible), `preview_char_toon.py`, `_glb_truth_render.py`.
- No aplican: `surface_decal.py` (sin gráfica, punto 14), `sillar_wall.py`/`stone_theme.py` (arquitectura), `reproportion_humanoid.py` (proporciones realistas, no se reproporciona).
- Anti-recetas respetadas: no Solidify sobre ribbon conformado; no rasgos nítidos por vertex paint; no Solidify Simple con bordes abiertos sin `preflight_destructivo`.

## 4. MÉTRICA DE ÉXITO
Definida antes de construir; cada una con control que DEBE fallar:
- M1 silueta (negro sobre claro, frente ortográfico): ancho en hombros con hombreras ≥ 0,66 m (cuerpo 0,603) y ancho a 0,95 m (cinturón + bolsos + túnica) ≥ 0,80 × el de hombros. Control: el cuerpo desnudo v1 debe dar < 0,80 (tabla c.2 de warrior_archetype: cadera 0,194 / hombro 0,273 = 0,71).
- M2 cuerpo visible bajo el equipo: cuerpo emisivo blanco, equipo negro, 6 vistas ortográficas + cenital: piel visible FUERA de cabeza/cuello/manos/franja de antebrazo = 0,0 %. Control: sin cinturón → > 0,5 % en la cintura.
- M3 pantalón por fuera de la bota: 36 rayos horizontales desde afuera a z = 0,20 m golpean primero el pantalón en 36/36. Control: pantalón metido (ruedo a 0,32 m dentro de la caña) → 0/36.
- M4 interpenetración (`physics.py` BVH) entre piezas y con el cuerpo visible: 0 penetraciones > 3 mm en A-pose y en la pose sentada. Control: rodillera sin offset → dispara.
- M5 sin sombra pintada: `bake_shading_check` r > -0,3 en cada material. Control propio del gate.
- M6 tris por pieza ≤ el tope elegido por Joan en la rampa R1 (gate `mesh_quality`, FAIL si se pasa).
- M7 paleta: albedo muestreado de la malla (`sample_base.py`) a ΔE ≤ 8 de los hex declarados.
- M8 lectura a tamaño de uso: a 20 m (cámara jugador) la silueta negra del guerrero se distingue del cuerpo desnudo por M1; en la cámara del título (7 m, fov 58) la cabeza mide ≥ 30 px.
- M9 cabeza (E1 v3): la cara ≤ 5.000 tris y ≥ 4.250 (elegida por Joan 2026-11-28, la de 4.675 de v2), construida para ese número; pelo, cejas y barba aparte con su propio tope (4e); control: la densa de 11.212 DEBE fallar. Y cada una conserva la silueta: desvío máximo contra la densa ≤ 2 mm en el perfil y el contorno frontal (control: una decimación pelada de la densa a 1.700 DEBE pasarse de ese valor o deformar los anillos de ojo y boca), y arco de la ceja adelantado respecto de v1 en el valor elegido de R6 ± 1 mm, medido en la malla evaluada sobre la línea media de la pupila (control: v1 da 0 mm). (En v3 la ceja la mueve R8; la medición se mantiene.)
- M10 proporciones (head_anatomy_metahuman, ±10 %): distancia entre ojos = 1 ancho de ojo; línea de ojos a la mitad de coronilla→mentón; base de nariz a la mitad entre ojos y mentón; boca a 1/3 entre nariz y mentón; comisuras bajo las pupilas (±3 mm); oreja entre ceja y base de nariz. Párpado superior tapa ≥ 25 % del iris de frente. Control: una variante con ojos escalados +20 % DEBE fallar el párpado.
- M10 en v4: se mide y se reporta, NO bloquea (la cara la eligió Joan).
- M11 pelo: 0 % de cuero visible dentro de la franja en 6 vistas a 0,7 m (render emisivo); en costados y nuca el cap despega ≤ 15 mm del cráneo; la línea del rapado queda entre 20 y 40 mm sobre el tope de la oreja (control: el preset de v3, 92 mm, DEBE fallar); la franja mide 45–55 % del ancho del cráneo desde arriba y su volumen arriba 40–60 mm (control: v3 DEBE fallar); cola visible desde atrás y desde 3/4. Atlas: ningún texel opaco con valor < 15 % del color del pelo (sin negro). Control: el atlas gris de v2 DEBE fallar.
- M12 barba y cejas: la barba queda a ≤ 8 mm de la piel en el 95 % de sus vértices (sigue la mandíbula); el contorno de la barba en perfil sigue el de la mandíbula a ≤ 10 mm. Cejas presentes: 2 tiras, a ≤ 2 mm del reborde. Control: la barba cáscara de v2 variante c DEBE fallar el 8 mm.
¿Puede la métrica ver el defecto? M1 ve "falta masa", M2 ve huecos y clipping de región, M3 ve pantalón metido, M4 ve atravesamientos en la pose; NINGUNA ve "se ve feo/plástico": eso queda en la rúbrica y en la nota de Joan.

## 4d. PARÁMETROS
MEDIDA: las del punto 10 (tabla), más: túnica con manga hasta codo + 0,03 m, cuello a 1,53 m, tajos laterales de 0,88 a 0,66 m; offsets radiales túnica 6 mm, peto 15 mm sobre túnica, capa 20 mm sobre túnica; bisel del metal 2 mm, canto visible del metal 5 mm; correas 0,04 m (peto) y 0,03 m (rodillera), grosor 4 mm; cantidad: 1 peto, 2 hombreras × 2 láminas, 2 rodilleras, 2 brazales, 1 cinturón + 1 hebilla + 2 bolsos, 1 capa + 2 clasps, 2 botas, 1 túnica, 1 pantalón. Sin velocidad (no hay simulación). Pose sentada: asiento 0,25 m, cadera a 0,35 m, muslo 7° sobre la horizontal con el pie adelantado (tibia 40° de la vertical), torso 10° hacia adelante, flexión de cadera ≈ 107° (< 120° máximo), yaw del cuerpo hacia -x.
ESTRUCTURA (parte móvil → plano, ángulo, límite):
- Hombrera: plano tangente al deltoides, ángulo 25° bajo la horizontal hacia afuera, peso rígido 100 % al hueso del brazo superior; límite: abducción 0–90° sin tocar peto ni cuello (holgura ≥ 0,01 m).
- Rodillera: plano frontal de la rótula, normal hacia adelante a 0° en reposo, peso 100 % a la pierna (tibia); límite: flexión 0–110° (sentado ≈ 100°) sin penetrar el pantalón del muslo > 3 mm.
- Capa: plano coronal de la espalda, cuelga vertical ±10° desde los clasps; pesos en gradiente por 3 huesos de columna; límite: con el torso 10° adelante el ruedo se despega ≤ 0,08 m de la espalda y queda ≥ 0,02 m sobre el asiento.
- Paneles de la túnica bajo el cinturón: plano frontal (frente) y frontal (espalda), pesos 60 % pelvis / 40 % muslo; límite: muslo a 7°–21° sobre la horizontal sin que el panel atraviese el muslo (los tajos dejan pasar la pierna).
- Manga: borde en el plano del codo + 0,03 m; límite: flexión de codo 0–130° (pipa ≈ 110°) sin dejar ver el brazo superior (M2).
- Bolsos y hebilla: rígidos, 100 % pelvis; plano tangente a la cadera, ángulo 0° respecto del cinturón; límite: muslo a 21° no los atraviesa.
- Pantalón en la bota: el ruedo sigue a la tibia (100 % pierna), límite: tobillo ±30° sin que la caña de la bota asome por fuera (M3).

## 11. VISIBILIDAD
- Hombrera (25°, holgura 0,01): frente, 3/4 y silueta; condición: asoma ≥ 0,03 m por fuera del contorno del hombro en el frente y no la tapa la capa (la capa empieza en el clasp, por DENTRO de la hombrera).
- Rodillera: frente, perfil y título; condición: tope 0,565 m ≤ ruedo de la túnica − 0,09 m; si el ruedo de la rampa queda a < 0,09 m, SystemExit.
- Capa: atrás, perfil, 3/4 alto; condición: el ruedo (0,98 m) queda bajo el cinturón (1,00 m) para que la capa no tape el cinturón de frente y sí lo cubra de atrás.
- Tajos de la túnica: perfil y título (sentado); condición: con el muslo a 7° el tajo abre ≥ 0,05 m.
- Pantalón sobre la bota: perfil, bajo y ojo de jugador 2 m; condición M3.
- Peto: frente y título; condición: su fondo 1,14 m queda 0,075 m sobre el tope del cinturón (1,065 m), con la túnica a la vista entre los dos; con R3 = 1,08 el peto baja por DETRÁS del cinturón 0,015 m, y si quedara por delante, SystemExit.
- Franja de antebrazo expuesta (≈ 0,07 m): frente y macro; condición: 0,05–0,10 m medida en la malla; fuera de eso SystemExit.
- Bolsos: 3/4 y atrás; condición: sobresalen ≥ 0,04 m del contorno de la cadera en el frente (aportan al ancho bajo de M1).

## 4b. COMPOSICIÓN
- Respeta (contrato §2): `ears` (el pelo cae alrededor), ojos y `lips` (nada los cubre), `fingernails` (las vendas dejan los dedos libres), cuello y trapecio a la vista (el cuello de la túnica a 1,53 m no sube sobre el trapecio, warrior_archetype c.2), franja de antebrazo.
- Oculta con MASK (contrato §3c, tabla Warrior): torso y pelvis (túnica + peto), brazo_sup L/R (manga), muslo L/R y pierna L/R (pantalón), pie L/R (bota). El antebrazo NO se oculta entero: la manga lo solapa 0,03 m y el brazal 0,17 m, y lo de en medio es piel.
- Regiones a crear una vez desde `region_ids` + joints: torso · pelvis · brazo_sup_{L,R} · antebrazo_{L,R} · mano_{L,R} · muslo_{L,R} · pierna_{L,R} · pie_{L,R} · cuello · cabeza (16). Cada pieza declara qué regiones oculta.
- Solape mínimo entre piezas vecinas 0,02 m (manga/brazal no, ahí hay piel a propósito; túnica/pantalón, pantalón/bota, cinturón/túnica sí).

## 4c. PRESUPUESTO
No se modela:
- El cuerpo bajo el equipo (10 regiones ocultas por MASK, se van en el export).
- El espaldar del peto (no existe: peto frontal + arnés, Agil 28 / Bell 05) y el interior del peto (lo tapa la túnica).
- El forro interno de la capa como malla aparte: un Solidify de 5 mm da las dos caras.
- Interior de bolsos, bota por dentro, la caña de la bota bajo el pantalón por encima de 0,18 m (no se ve: M3).
- Dibujo de la suela: normal map (la vista bajo lo muestra solo a contraluz).
- Costuras, acolchado de la túnica (espaciado 4 cm = 14 px a 2 m), grano del cuero y veta del metal: normal + roughness, no geometría (brief §2.1).
- Poros: en ningún soporte (contrato §3b).
- Espada, escudo, pipa, asiento y humo: assets hermanos o escena (punto 13).
Sí se modela aunque sea chico porque cambia silueta o lo pide el techo Skyrim: hebillas, clasps, correas, extremos sueltos de vendas (2 tiras de 0,10 m), muescas del ruedo.

## 4f. ESTRUCTURA PORTANTE
No es arquitectura, pero hay carga y por dónde baja:
- Peto: su peso baja por 2 correas al trapecio (sobre los hombros, cruzadas en la espalda) y 1 correa a las costillas a 1,22 m; por eso las correas son geometría visible sobre la túnica y el peto no apoya en la cintura.
- Hombreras: cuelgan del arnés del peto, apoyan en el deltoides; sin arnés flotarían.
- Cinturón: apoya en la cresta ilíaca (1,00–1,065 m), no en la cintura (1,10 m), y carga los 2 bolsos; los bolsos cuelgan vertical bajo su presilla.
- Capa: cuelga de 2 clasps en las clavículas (1,47 m); los pliegues irradian hacia abajo desde los clasps, verticales ±10°.
- Pantalón: lo sostiene el cordón de cintura bajo la túnica; su ruedo descansa sobre el empeine y por eso se arruga en 2–3 pliegues.
- Sentado: el peso baja por las tuberosidades isquiáticas al asiento de 0,25 m; la túnica de atrás se comprime contra el asiento (correctiva de pose si penetra > 3 mm).
Gate: M4 (interpenetración) + condición de visibilidad de correas (cada correa toca su pieza y el hombro con distancia ≤ 3 mm).

## 4e. EFICIENCIA
Tope PROVISIONAL hasta la prueba de calidad (punto 5, rampa R1), con los anclajes de `research/tris_humanoid_equipado.md` §1 y §3 al lado: PoE 2011 ~1.500 (oficial, isométrico), BotW rip ~9.600, Genshin ~17.600 (anécdota), Hunt 35.000–70.000 (oficial, shooter AAA); Skyrim, Valheim, Metin2 y Dark and Darker SIN cifra verificable.
- Cap duro de juego LOD0, personaje completo con armas: 18.000 tris. Sin armas (este asset): 14.200 (18.000 − 2.200 espada − 1.600 escudo).
- Cabeza en E1 v3 (Joan eligió 2026-11-28 la cara de ~5.000): cara 5.000 + pelo (cap + cards + cola) ≤ 3.000 + cejas ≤ 200 + cards de barba ≤ 600 = ranura cabeza ≤ 8.800. Reemplaza los 3.500 de abajo: los 5.300 de diferencia salen de la reserva (1.000) y de bajar el cap provisional del personaje; queda registrado para R1, que decide si el total entra o si el pelo baja.
- Reparto por ranura (research §3): cabeza (cara + pelo) 3.500 · chest (túnica + peto + hombreras) 3.000 · hands (brazales + vendas + manos) 1.000 · legs (pantalón + rodilleras) 2.500 · feet 1.200 · belt (+ bolsos) 700 · cape 1.300 = 13.200 + reserva 1.000.
- Pantalla de título: cap 28.000 para la escena del héroe (personaje + espada + escudo apoyados), solo si NO se reusa el modelo de juego.
- Construcción a detalle completo (fuente de la prueba): ≤ 45.000 tris, para tener de dónde decimar.
- Valor final: el que Joan elija en R1, registrado como "fuente: prueba de calidad de Joan". Pasarse del elegido = FAIL (M6).

## 12. RELIEVE Y SUPERFICIE DE CERCA
llega: sí. Un compañero puede pararse a 0,70 m (2 cápsulas de r = 0,35, `base_player.gd`), y el preview de character_select lo muestra de cerca (distancia sin medir: abierto). A 0,70 m y fov 75° hay ≈ 1.000 px/m; a 2 m, 352 px/m.
- Pliegues grandes de túnica y capa (amplitud ≥ 0,015 m): geometría.
- Pliegues medios (5–15 mm) y arrugas del ruedo del pantalón bajo 0,01 m: normal map.
- Acolchado de la túnica (líneas cada 0,04 m, 2 mm de relieve): normal map.
- Costuras (1 mm): normal map.
- Metal: canto 5 mm y bisel 2 mm en geometría; abolladuras 1–2 mm y rayas en normal; desgaste de aristas en albedo + roughness.
- Cuero: grano y grietas 0,5 mm en normal + roughness; cantos de correas 4 mm en geometría.
- Remaches (Ø 6 mm, 1 mm de alto): normal map, salvo los 4 del peto en el borde de silueta (geometría).
- Pelo: cards con alpha con color propio (raíz oscura, punta clara, brillo en dirección del mechón); lateral rapado en textura de piel + normal; cejas en cards; barba en textura + normal + cards cortas en el contorno. Cara: arrugas grandes, cicatrices y forma fina de la densa en normal horneado (techo Skyrim), barba de días en albedo + normal, sin poros.
- Roughness separa materiales (brief §2.2): tela 0,85 · cuero 0,6 · hierro 0,35–0,5 · desgaste de arista 0,25.

## 14. GRÁFICAS
sin gráfica: revisados Klein 25 (rombos blancos en el peto), Casca 01 (escudito dorado en el cuello de la capa) y Bell 05 (sin gráfica); el canon es neutro sin marcador cultural (Joan 2026-11-24, brief §3.1) y el tier 2 no tiene marcador de mob (contrato §3c "tier 0 sin marcador"; tier 2 de demo sin set de mob). El emblema, si lo hay, va en el escudo, que es otro asset.

## 5. RAMPA
Elige Joan; yo no elijo valores (REGLAS §1):
- R1 TRIS (prueba de calidad aprobada por Joan): construir a detalle completo (≤ 45.000), decimar a 6.000 / 12.000 / 18.000 / 28.000 + CONTROL 3.000 que debe verse peor; render de cada uno a 2 m (compañero), 10 m y 20 m con la cámara del jugador (fov 75°, ojo a 1,65 m) y en la cámara exacta del título (CAM_POS (-0,3; 1,6; 7,4), fov 58). Joan elige el más bajo sin pérdida visible; se registra "fuente: prueba de calidad de Joan" y reemplaza el 14.200 provisional. La decimación es el INSTRUMENTO; la malla final se construye a ese presupuesto con loops en las articulaciones (KB "decimate ≠ retopo").
- R2 ruedo de la túnica: 0,58 / 0,66 / 0,75 m.
- R3 fondo del peto: 1,08 / 1,14 / 1,20 m.
- R4 color de la capa: azul andino #2E4560 / negro lana #2A2522 / rojo tierra #6B2A20.
- R5 saturación de la túnica (familia rojo tierra): #6B2A20 (canon) / #622E26 (−20 %) / #5B302A (−35 %).
- R7 tris de cara: RESUELTO, Joan 2026-11-28 eligió la de 5.000 ("de los 4.700 sería re bien"). No se repite.
- R8 (E1 v3) anatomía de cara con targets MPFB, tres presets completos de editor + CONTROL v2 (5.000 b): (a) "curtido": ceja adelante y abajo, ojo −10 % y hundido, pómulo +, mandíbula y mentón +, labio superior fino; (b) "veterano duro": lo de (a) más fuerte + nariz con puente marcado y algo torcida, entrecejo bajo; (c) "nórdico": cara más larga, pómulo alto, mandíbula ancha, ojos chicos, ceja recta. Cada uno lleva sus valores de target escritos en el generador. Con cejas, pelo y barba puestos en los cuatro.
- R8: descartada en v4 (la cara la eligió Joan del lote aleatorio).
- R11 color de ojos: avellana / gris azulado / café oscuro.
- R9 color del pelo y barba: castaño claro #6B4E35 / rubio oscuro #8A6A45 (refs undercut 01/02) / castaño oscuro #3B2A1E. La barba un tono más oscuro que el pelo.
- (R6 y R7 de v2, se conservan como historia) R6 cara Skyrim (morph local en milímetros, cráneo intacto; la v1 con ojos +5/+8 % no se distinguía, LECCIONES "valores correctos e invisibles", así que los pasos son grandes): (a) ceja adelantada 3 mm + barba de días en textura · (b) ceja 6 mm, ojo hundido 2 mm, planos de pómulo y mandíbula marcados, barba de días + piel curtida · (c) ceja 9 mm, ojo hundido 4 mm, planos fuertes, barba corta en cards + 1 cicatriz. CONTROL: la v1 tal cual, que debe leerse menos Skyrim que las tres. Las cuatro se renderizan con la luz de fuego lateral del título y a 2 m con la cámara del jugador.
- R7 triángulos de la cara: 1.700 / 3.000 / 5.000, cada una retopologizada por separado para su número con su normal horneado (punto 0b). REFERENCIA (no se elige): la cara densa de 11.212 al lado, para ver cuánto se pierde. Hoja de juicio v2 = grilla R6 × R7. Hoja de juicio v4 = grilla R9 × R11 sobre el humano elegido a 5.000, con el humano elegido SIN nada (como salió del lote) de control, de frente, 3/4, perfil y atrás, a 0,7 m, 2 m y en la cámara del título con el fuego encendido, más las refs al lado. Hoja de juicio v3 = grilla R8 × R9 sobre la cara de 5.000, de frente, 3/4, perfil y atrás (cola), a 0,7 m, 2 m y en la cámara del título, más la imagen de ref al lado (hair_undercut_viking 01 y head_anatomy_metahuman 01).
Paleta fija fuera de rampa: piel #A8724E, pelo #241A14, pantalón crudo #8A7F6A, cuero #4A3324, hierro #2E3034 con arista #B8B8B0, vendas #A89F8C, polvo #7A6E5E.

## 6. VISTAS DE JUICIO
Todas con el poste de 1,80 m y dos luces (key cálido + contraluz frío):
- Frente ortográfico, perfil, 3/4 a altura de ojo, atrás (nuca + capa), cenital (hombros, capa, coronilla del pelo), bajo (ruedo del pantalón sobre la bota) — lista del router `humano`.
- Silueta negra sobre claro (M1), frente y 3/4.
- Macro de placa (peto, hebilla, rodillera) — router `macro_placa`.
- Ojo de jugador: cámara a 1,65 m, fov 75°, a 2 m, 10 m y 20 m.
- Cámara exacta del título con la pose sentada y las luces reales de `title_screen.gd`.
- Pose sentada orbitada (feedback_orbitar_siempre): 8 azimuts para cadera, rodilla y capa sobre el asiento.
- Coverage emisiva de M2 en 6 vistas.

## 7. LECTURA DEL RESULTADO
La pregunta no es "¿están las 9 piezas?" sino "¿se lee como UN veterano con ropa que es suya?":
- ¿Las capas se apoyan una sobre otra (correas que presionan la túnica, pantalón que se arruga sobre la bota, cinturón que junta la tela) o parecen cáscaras flotando?
- ¿El metal cuelga de algo visible o flota?
- ¿Sentado, la tela se comprime y se abre por los tajos, o se atraviesa con la pierna?
- ¿Al lado de Klein 25 y Brain 13, se lee el mismo registro (anime de nivel bajo) con el cuerpo de Brain/Gyomei?
- ¿A 20 m, en negro, se distingue de un mago (columna) y de un arquero (asimétrico)?
- ¿Se lee una PERSONA (cejas, ojos con párpado, pelo con textura y volumen, barba que sigue la cara) o un maniquí? ¿El peinado se reconoce como el de hair_undercut_viking 01 de perfil?
- ¿La cara se lee como un NPC de Skyrim vanilla (04) a la luz del fuego: hombre curtido con la ceja sombreando los ojos, o como maniquí limpio de MPFB?
Se mira el render en Godot (`_glb_truth_render.py` + escena del título), no solo el de Blender.

## 15. PREMORTEM
Ya falló en el juego. Qué lo mató y cómo se previene:
- Murió en la pantalla de título con la luz mal leída: (corregido 2026-11-28) el fuego NO se queda en 1,5 m: `title_screen.gd:179` lo abre de 1,5 a 7,5 m al encenderse, así que alcanza al guerrero a 1,6 m. El riesgo real es juzgar con un fotograma del inicio de la animación. Prevención: render de juicio con el fuego ya encendido (alcance 7,5 m).
- Murió por "maniquí" otra vez: forma correcta sin cejas ni pelo con textura (E1 v2). Prevención: M11 + M12 + la pregunta de persona del punto 7 antes de reportar.
- Murió al animar: se envió una variante DECIMADA de la prueba y los codos/rodillas colapsan. Prevención: R1 elige presupuesto, la malla final se arma con loops; la pose sentada sobre la variante elegida es parte del gate M4.
- Murió blanco en Godot: materiales de nodos no exportan (LECCIONES 9). Prevención: imágenes/FLOAT_COLOR + `_glb_truth_render.py`.
- Murió con huecos de piel en codo y cintura al moverse: MASK sin solape. Prevención: solape 0,02 m + M2 en A-pose Y sentado.
- Murió con la pierna atravesando la túnica al sentarse. Prevención: tajos + pesos por panel + M4 sentado + correctiva.
- Murió con el pelo roto: cards con alpha sin `toon_hair.gdshader` (no existe hoy) → el `toon_basic` con `cull_back` corta las cards. Prevención: el shader derivado (contrato §3b) es prerequisito del pelo; sin él, el pelo no se juzga en Godot.
- Murió en el rig: el brief §4.3 pide UN esqueleto compartido por los 6 personajes. Prevención: esqueleto común = `rig.mixamo` de MPFB (decisión Joan 2026-11-24) desde la primera pieza; las animaciones que el juego use hoy se revisan contra los nombres `mixamorig:*` antes de E4.
- Murió porque la cara no se aprobó y se rehizo todo (ya pasó una vez: E1 v1 5/10 con "mezcla"). Prevención: R6 primero, sobre la cabeza sola, con pasos que se vean, antes de vestir.
- Murió con cara de cera en el juego: la retopología perdió la forma y el normal horneado no se exportó. Prevención: el normal va como imagen, se mira en `_glb_truth_render.py` y en Godot con la luz del título.
- Murió "tanque": se infló el cuerpo además del equipo (v1 §6 regla 5). Prevención: macros congelados; M1 mide la masa sobre el cuerpo v1.

## 8. ¿SE CONSTRUYE?
SÍ, por etapas y con la CABEZA PRIMERO (Joan, 2026-11-24: "dale, parte por la cabeza"). Los 3 riesgos que bloqueaban quedaron resueltos así:
1. Esqueleto — RESUELTO (Joan, 2026-11-24): `rig.mixamo` de MPFB (52 huesos, nombres `mixamorig:*`) es el esqueleto común de los 6 humanos "por el momento". Cada hueso se ubica desde vértices o joints del cuerpo (estrategias MEAN/CUBE), así que se ajusta a alto y ancho de cada cuerpo con los mismos nombres; pesos de MPFB (`weights.mixamo.json`). Los rigs exóticos (mobs) se resuelven aparte cuando lleguen. `add_human_rig` hoy pide el rig `default`: hay que pasarle `mixamo`.
2. Brazales en el título — RESUELTO (Joan, 2026-11-24): puestos en `hands`. Razón de Joan: "en una dungeon tampoco puedes despreocuparte y sacarte todo el equipo" — descansa junto al fuego, pero alerta: todo el equipo puesto, armas al alcance.
3. Cara y pelo — RESUELTO (Joan, 2026-11-24; estilo cambiado a Skyrim el 2026-11-27): la cabeza va primero y sola (R6 + retopología + pelo cap+cards), y se viste recién cuando Joan la apruebe. El pelo se juzga en Blender; en Godot se juzga recién cuando exista `toon_hair.gdshader`.
Otros riesgos abiertos, no bloqueantes: presupuesto de la ranura cabeza (≤ 8.800 contra 3.500 provisional, lo decide R1); distancia del preview de character_select sin medir; refs de juego sin Valheim/Metin2/Dark and Darker; antropometría recordada, no verificada.
Plan por etapas: E1 cabeza (v4: humano elegido por Joan → retopología a 5.000 + normal horneado; pelo con el preset undercut corregido; cejas; barba de pelo corto denso; piel con variación; iris R11; color R9). (Historia v3: targets de cara MPFB R8 sobre la densa → retopología a 5.000 + normal horneado; cejas; barba que sigue la mandíbula; pelo por el controlador `warrior_hair_ctl` con el preset undercut vikingo; R9 color; sobre el cuerpo v1) · E2 materiales en cubos · E3 grupos de región + MASK · E4 piezas en A-pose (R2–R5) · E5 rig mixamo + pose sentada · E6 prueba de tris R1 · E7 render del título. Cada etapa se abre en Blender para que Joan confirme (feedback_mostrar_etapa_en_blender).
