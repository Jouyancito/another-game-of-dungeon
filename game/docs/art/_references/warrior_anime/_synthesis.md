# warrior_anime — el guerrero con vestuario anime, tier 2 (2026-11-24)

**Joan dijo:** "creo que me iría más por un vestuario estilo anime" y después pidió guerreros de
Berserk, DanMachi, Demon Slayer, Overlord, Frieren, Shangri-La Frontier, Sword Art Online y
Tensura: "ellos tienen buenos guerreros".

**Para qué es este folder.** El primer guerrero que se modela es el de la pantalla de inicio,
sentado junto al fuego, vestido con el **tier 2** del demo (decisión 2026-11-24): tela y cuero
acolchado, hombreras y rodilleras sueltas, metal sólo en piezas chicas. Este folder fija cómo
se ve ese tier en clave anime. Complementa a `warrior_archetype/` (registro veterano curtido,
silueta, desgaste), no lo reemplaza.

## Método

Búsqueda en Google Imágenes desde el navegador de Joan, una o dos consultas por obra. Las
imágenes se revisaron en lámina antes de guardar; se descartó fanart dudoso, figuras de PVC
que repetían a otra imagen, y resultados borrosos. Fuente exacta de cada una en
`_sources.txt`. **Sin commit**: el repo es público y hace push solo.

## Imágenes

| # | Obra — sujeto | Qué se ve | Uso |
|---|---|---|---|
| 01 | Berserk — Casca (Edad de Oro) | peto metálico, hombreras chicas, capa roja, faldón de tela, mallas y botas de cuero | **tier 2 casi exacto** |
| 02 | Berserk — Guts (Edad de Oro) | capa roja larga, armadura liviana, espada | silueta con capa |
| 03 | Berserk — Guts y Griffith | contraste liviano vs. placa | contraste |
| 04 | Berserk — Griffith | placa completa | lo que el tier 2 NO es |
| 05 | DanMachi — Bell, hoja de equipo | chaqueta corta, peto de una pieza, cinturón con bolsos, porta-cuchillo en muslo, botas, mochila despiezada | **hoja de vuelta completa** |
| 06 | DanMachi — Bell, hoja de armadura | protectores de brazo y pierna sobre traje oscuro | progresión de equipo |
| 07 | DanMachi — Bell, hoja de chaqueta | ropa de aventurero sin metal | tier 0 |
| 08 | DanMachi — Bell | peto chico sobre chaqueta | tier 1 |
| 09–12 | Demon Slayer — Gyomei | haori ancho, uniforme negro, pantalón ancho, vendas blancas en las piernas, sandalias | silueta pesada sólo con tela |
| 13 | Overlord — Brain, hoja de personaje | camisa de manga corta, muñequeras, cinturón con faja colgante, correas en muslo, botas con vendas, katana | **hoja de vuelta completa**, veterano sin armadura |
| 14 | Overlord — Brain | primer plano, misma ropa | rostro y textura |
| 15 | Overlord — Brain, Gazef, Climb | tres registros juntos | escala de equipo |
| 16 | Overlord — Climb | placa blanca completa | contraste |
| 17, 19 | DanMachi — Welf | herrero, ropa de trabajo, venda en la frente | tier 1 |
| 18 | DanMachi — Gareth | enano con armadura pesada | contraste |
| 20 | DanMachi — grupo | elenco completo | escala |
| 21–23 | Frieren — Stark | chaleco sobre camisa, sin metal | tier 0–1 bien resuelto |
| 24 | Frieren — Eisen (espalda) | casco con cuernos, capa larga | silueta enana pesada |
| 25–27 | SAO — Klein, hojas de personaje | peto oscuro laqueado con arnés, hombreras chicas, túnica roja, pantalón ancho claro, vendas en espinillas, sandalias, bandana | **tier 2 casi exacto, vuelta completa** |
| 28 | SAO — Agil | guerrero grande, render de juego | proporción robusta |
| 29–30 | Shangri-La Frontier | escenas de grupo | flojo: no hay diseños de guerrero claros |
| 31–32 | Tensura — Benimaru, hoja de vuelta | ropa japonesa en capas, faldón ancho, sin armadura | silueta fuerte sólo con tela |
| 33 | Tensura — soldado | placas articuladas azules sobre ropa oscura | tier 3 |
| 34 | Tensura — Gazel Dwargo | rey enano, primer plano | rostro barbado |
| 35–36 | Tensura — samurái y caballeros | armadura pesada en escena | contraste |

**Las cuatro hojas de vuelta completa** (05, 13, 25, 31) son lo más valioso del folder: dan
frente, perfil y espalda del mismo personaje, que es lo que se necesita para modelar.

## Síntesis — qué hace "guerrero anime de nivel bajo"

### (a) Lo que se repite en casi todas

1. **La tela es la base, el metal es UNA pieza.** Klein, Casca y Bell llevan un solo peto sobre
   la ropa; todo lo demás es tela, cuero y vendas. El metal cubre el pecho y termina antes de
   la cintura. Es exactamente la regla del tier 2 que fijó Joan ("prácticamente telas, quizás
   hombreras o rodilleras").
2. **Vendas en espinillas y antebrazos.** Klein, Brain, Gyomei y Welf. Es geometría barata, se
   lee "guerrero" a distancia, y tapa las articulaciones donde la tela haría pliegues caros.
3. **El cinturón es estructural.** Bell, Brain y Klein tienen cinturón ancho con bolsos, faja
   o correas. Separa torso de piernas en la silueta y justifica la ranura `belt`.
4. **Una prenda grande da la silueta.** Capa (Casca, Guts), haori (Gyomei), faldón ancho
   (Benimaru) o pantalón ancho (Klein, Gyomei). Sin armadura pesada, la masa del contorno la
   pone la tela.
5. **La cabeza va descubierta.** Ningún guerrero de nivel bajo usa casco: bandana (Klein,
   Welf), pelo suelto o nada. El casco aparece recién en el registro pesado (Eisen, Climb).
   Calza con la pantalla de inicio, donde la cara junto al fuego es parte de la escena.
6. **Un color fuerte sobre base neutra.** Rojo en Klein, Casca y Benimaru; amarillo en Bell;
   verde oliva en Gyomei. El resto es negro, blanco, marrón o gris.

### (b) Dónde varían — elegir a propósito

| Decisión | Opción A | Opción B |
|---|---|---|
| Pierna | **ancha** y suelta, recogida con vendas (Klein, Gyomei, Benimaru) | **ajustada** y metida en botas (Bell, Casca, Brain) |
| Pie | sandalia con vendas (Klein, Gyomei) | bota de cuero (Bell, Brain, Casca) |
| Proporción | esbelto (Klein, Bell, Stark) | robusto (Gyomei, Brain, Agil) |

## Cruce con el canon vigente

- **Proporción.** `_char_build_brief.md` §3.1 fija al Warrior **ancho y robusto, centro de
  gravedad bajo**. De las refs, eso es Gyomei, Brain y Agil, no Klein ni Bell. Lo coherente es
  **el equipo de Klein sobre el cuerpo de Brain o Gyomei**.
- **Paleta.** El canon fija azul andino `#2E4560`, plata oxidada `#B8B8B0` y rojo tierra
  `#6B2A20`. El rojo de Klein y Casca cae en la familia del rojo tierra: puede ser el color
  fuerte de (a.6) sin romper el canon, si se baja de saturación.
- **Rostro — decidido (Joan, 2026-11-24): mezcla**, "no tan animada, pero no realista". El
  contrato §0 quedó actualizado.

## Decisiones de Joan (2026-11-24)

- **Rostro:** mezcla entre anime y realista.
- **Pierna:** el pantalón va **por fuera de la bota**. Regla general por prenda: lo ajustado
  (tipo pitillo) puede ir dentro de la bota; lo ancho o cargo nunca.
- **Pie:** botas primero.
- **Canon neutro:** sin trarilonko ni marcador cultural. Lo cultural queda como extra para
  misiones y objetos ("el lore lo podemos dar a través del juego").

## Propuesta para el guerrero tier 2 (a confirmar por Joan)

Por ranura visible (`equipment.gd`):

| Ranura | Pieza | Ref principal |
|---|---|---|
| `head` | **nada**: pelo descubierto, sin casco ni cintillo (Joan, 2026-11-24: "dejémoslo más neutro") | — |
| `chest` | túnica de tela en rojo tierra + peto oscuro de una pieza + hombreras chicas | 25, 01 |
| `hands` | brazales de cuero + vendas | 13, 25 |
| `legs` | pantalón de tela **por fuera de la bota** + rodilleras sueltas | 25, 06 |
| `feet` | **botas** de cuero (Joan, 2026-11-24: "botas primero") | 05, 13 |
| `belt` | cinturón ancho con bolsos | 05, 13 |
| `cape` | capa corta | 01, 02 |
| `main_hand` / `off_hand` | espada + escudo (pantalla de inicio: apoyados en el muro) | `titlescreen/` |

## Fuentes

Ver `_sources.txt` (una URL por imagen). Encontradas vía Google Imágenes el 2026-11-24. Varias
vienen de Pinterest, que no es la fuente original; sirven como referencia visual, no como
atribución.
