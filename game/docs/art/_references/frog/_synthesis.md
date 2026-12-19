# Rana de estanque P1 — modelo real: la rana chilena (Calyptocephalella gayi)

Ficha de Hermes, 2.ª pasada (2026-12-15, tras la revisión de Claude y las decisiones de
Joan). Canon de juego: `_floor1_integral_plan.md` TIER 2 §5; `frog.gd` existente.

## Decisiones de Joan (2026-12-15, por Claude)

- Rana **chica**: **13 cm de alto** sentada (su palabra: «podría ser de 13 de alto, eso la
  hace grande, pero no tanto»).
- **Huye como un conejo**; **no ataca** al jugador. Sale el latigazo-daño y el daño 8.
- **Zona de golpe del doble** (40 cm; hoy el colisionador es esfera de radio 0,35 m).
- **Vida: 2 golpes a mano vacía, 1 con el arma básica.**
- **Caza insectos con la lengua** (gesto de vida, no ataque).
- Aspiración: **fauna con vida propia** tipo Rain World (necesidades: comer, refugio en el
  agua, huir). Cadena trófica de `_cadena_trofica.md` l.53: come insectos; la comen
  serpiente, pájaro, araña; marca el charco con huevos.
- El mapa/piso 1 es el más realista de la torre (lo real → fantástico en aumento hasta el 5).

## Por qué la rana chilena

Anfibio nativo más grande de Chile; vive en aguas tranquilas y profundas del Chile central
(Coquimbo–Los Lagos); muy acuática. Encaja con el P1 (Chile central) y con el papel
ecológico del canon. La especie real da proporciones y color; el nombre en juego sigue
siendo «Rana» (`display_name`).

## Imágenes (Wikimedia Commons, abiertas y miradas)

| Archivo | Qué se ve | Autor / licencia |
|---|---|---|
| `frog_chilena_gayi02_grau.jpg` | **ADULTA** ¾ dorsal sobre madera mojada: piel café-oliva con **verrugas grandes en todo el dorso**, flancos más claros, **ojo dorado saliente**, patas traseras plegadas, cabeza ancha. Referencia principal de silueta y piel. | José Grau / CC BY-SA 2.5 |
| `frog_chilena_museum_cambridge.jpg` | Ejemplar de museo (*Caudiverbera caudiverbera*), **vista ventral**: cuerpo muy ancho (espécimen inflado), cabeza ancha, brazos cortos, **patas traseras largas, pie palmeado grande**. Referencia de proporciones ventrales y membrana. | Emőke Dénes / CC BY-SA 4.0 |
| `frog_chilena_foto_grau.jpg` | Rana chilena adulta: color y corpulencia. | José Grau / CC BY-SA 3.0 |
| `frog_chilena_inat_245011086.jpg` | **Renacuajo con cola** (larva): no se usa para la forma del adulto; hábitat. | Katherin Solis-Lufí / CC BY 4.0 |
| `frog_chilena_inat_75761079.jpg` | **Renacuajo/froglet con cola**: tampoco es adulto; hábitat de orilla de piedra. | Asiel Olivares / CC BY 4.0 |
| `frog_chilena_inat_329826213.jpg` | Foto vertical de adulto (se mira antes de construir). | nitsuga74 / CC BY 4.0 |

## Proporciones medidas en NUESTRAS fotos (rejilla de 20 divisiones, a ojo; ±10 %)

Hecho sobre `frog_chilena_gayi02_grau.jpg` (dorsal) y `frog_chilena_museum_cambridge.jpg`
(ventral); las razones de otras especies (Odorrana, Mini scule, Leptobrachella) quedan solo
como respaldo del método, no mandan.

| Razón | Medida en nuestras fotos | Notas |
|---|---|---|
| ancho de cabeza / SVL | **0,45** | dorsal: ~180 px de ~400 px; ventral ~0,44 |
| largo de cabeza / SVL (hocico a mandíbula) | **0,37** | dorsal ~150 px de ~400 |
| ojo (diámetro) / SVL | **0,07** | ~28 px de ~400; ojo saliente y dorado |
| ancho del cuerpo / SVL | **0,50** | animal vivo; el de museo está inflado (~0,8) |
| pata trasera extendida / SVL | **0,90** | plegada se ve ~0,7 SVL; sumando articulaciones 0,85–0,95 |
| alto sentada / SVL | **0,42** | fijado por Joan: 0,13 de alto ⇒ 0,31 SVL |
| tímpano / ojo | 0,55 | de la literatura (respaldo), se ve como disco detrás del ojo |

## Medidas del modelo (metros del juego)

La rana mide **0,31 m de hocico a cloaca** (0,13 / 0,42): es una **hembra grande real** de
la especie (rango real 15–32 cm). O sea, escala natural, sin agrandar (`MOB_SCALE = 1,0`
sobre esa hembra). Sigue calzando con la huella del marcador actual de 0,45 m.

| Parámetro | Valor | Unidad | Origen |
|---|---|---|---|
| SVL (hocico a cloaca) | **0,31** | m | 0,13 de alto / 0,42 |
| alto sentada (hasta el lomo) | **0,130** | m | decisión de Joan |
| ancho máximo de cabeza | **0,14** | m | 0,45 × SVL (medida en foto) |
| largo de cabeza (hocico a mandíbula) | **0,115** | m | 0,37 × SVL (medida en foto) |
| ancho del cuerpo | **0,155** | m | 0,50 × SVL (medida en foto) |
| ojo, diámetro | **0,022** | m | 0,07 × SVL (medida en foto) |
| tímpano, diámetro | **0,012** | m | 0,55 × ojo (literatura) |
| abertura de boca (ancho) | **0,125** | m | 0,9 × ancho de cabeza |
| pata trasera extendida (cadera a punta del 4.º dedo) | **0,28** | m | 0,90 × SVL (medida en foto) |
| ídem: fémur / tibia-fíbula / tarso / pie | 0,10 / 0,09 / 0,03 / 0,06 | m | reparto sobre 0,28 |
| pie palmeado: largo × ancho, 5 dedos | 0,08 × 0,06 | m | est. sobre foto ventral |
| mano: 4 dedos sin membrana | 0,04 | m | est. sobre foto ventral |
| verrugas dorsales | 1–3 | mm de alto | est. sobre foto de Grau |
| lengua en reposo (punta a su anclaje) | **0,10** | m | ≈ 1/3 del cuerpo (fuente en el preflight, punto 10) |
| lengua extendida (130 % de su largo) | 0,13 | m | JEB, *Rana pipiens* |
| alcance del latigazo (boca al insecto) | **0,25** | m | lengua + estirón del cuerpo (≈ 0,8 × SVL) |
| velocidad del latigazo | 0,07 | s | fuente doble (punto 10) |

## Estructura (partes que se mueven)

- **Mandíbula inferior**: bisagra transversal a la altura de la comisura; 0–25° para comer
  (boca de insecto) y 0–35° como bostezo; la piel de la garganta estira hasta 1,25×.
- **Lengua**: anclada al frente de la boca (como las ranas de verdad), sale hacia adelante
  y vuelve; extensión 0,10 → 0,13 m (+ estirón del cuerpo) hacia el insecto.
- **Párpados**: 0–80 % de cierre; los dos ojos juntos.
- **Patas traseras**: cadera, rodilla, tobillo, pie; reposo plegado (rodilla adelante,
  tobillo atrás); extensión 0–150° en el salto; límite: el tobillo no cruza la mandíbula.
- **Patas delanteras**: brazo 0–60°; amortiguan la caída.
- **Garganta (saco vocal)**: infla 0–100 % de volumen; en reposo plano.

## Comportamiento que la rana debe verse haciendo

- **Huir**: salto hacia el agua (refugio) cuando el jugador se acerca; no persigue ni pega.
- **Comer**: latigazo corto a un insecto cercano (0,25 m) y vuelta a su sitio.
- **Reposo**: agachada en el borde, respira, párpadea, gira la cabeza al bicho.

## Lo que evita que se lea «de fantasía» (piso 1)

Proporciones de rana real (cabeza ancha, ojo dorado saliente, tímpano, patas largas
plegadas), piel café-oliva con bultos reales y granulos finos, vientre crema; sin colores
saturados, sin brillo mágico, sin cuernos, crestas luminosas ni veneno que brille.
