# PREFLIGHT v5 — respuestas de Claude a la sección D del borrador

Responde los cuatro pendientes de `preflight_v5_borrador.md` §D. Fuente: lectura del generador
(`gen_warrior_head.py`, líneas citadas), del `.glb` de la v4 y de `measures.json`. No se corrió
Blender. Lo marcado "verificado por Claude" lo comprobé yo contra el archivo; el resto viene de un
sub-agente de solo lectura y no lo repetí.

## 1. Ancho del pelo: los dos rangos declarados se contradicen en este cráneo

El ancho lo fijan `strip_hw` y `shave_mm` de `HAIR_PRESETS` (:2609-2619) por `strip_margin`
(:2649-2657). El controlador `warrior_hair_ctl` no cambió entre v3 y v4; solo cambiaron los valores
del preset (verificado por Claude, :2613 y :2617).

| preset | `strip_hw` | `shave_mm` | ancho medido | línea de rapado medida |
|---|---|---|---|---|
| v4 `undercut_vikingo` | 0,071 | 30 | 94,1 % | 32,3 mm |
| v3 `undercut_vikingo_v3` | 0,038 | 12 | 49,0 % | 83,0 mm |

Perfil del cráneo a la profundidad de la oreja (tope de oreja z = 1640 mm, ancho 146 mm):

| \|x\| (mm) | altura sobre la oreja (mm) |
|---|---|
| 40 | 77-83 |
| 60 | 44-63 |
| 66 | ~40 |
| 70 | ~26 |

- Una línea de rapado a 20-40 mm exige pelo hasta |x| ≥ 63-71 mm: ancho 86-97 %.
- Un ancho de 45-55 % son 66-80 mm, o sea |x| ≤ 33-40 mm: la línea queda a 77-85 mm, que es el
  mohicano de la v3.
- La intersección es vacía. La v3 cumplió el ancho y falló la línea; la v4 cumplió la línea y falló
  el ancho. Ningún valor de `strip_hw` cumple los dos: no es un problema de ajuste.

Además el preflight v4 define el ancho "visto desde arriba" y el código mide la extensión completa
en x a cualquier altura. Con un filtro de altura sobre la geometría de la v4: z ≥ oreja + 80 mm da
~55 %, z ≥ oreja + 60 mm da ~82 %.

**Decisión de Joan (rampa nueva, va a §E del borrador), antes de construir:**
- (a) mantener la línea a 20-40 mm y declarar el ancho en 86-97 %; o
- (b) mantener 45-55 % y redefinir la línea de rapado como el borde superior de una banda de
  rastrojo pintado, no el borde del cap opaco; o
- (c) mantener los dos números y medir el ancho solo en la coronilla (z ≥ oreja + 80 mm), que es
  lo que dice el texto del preflight.

Ninguna opción sale de la pila cap + cards; `polygon_shells` no entra.
**El ancho NO puede bloquear en M11 mientras esta decisión no esté tomada.**

## 2. Cards, atlas y el número de M15

- Pelo: 90 cards de franja (`n_strip` = 90 × `density`, :2971) + 21 de cola + 5 sueltos = 116.
  Cejas 79. Barba 180.
- Atlas: pelo 768×1024, cejas 256×128, barba 384×160, cap 1024².
- Densidad: cards de pelo 6-8 px/mm a lo ancho y ~2 px/mm a lo largo; cap ~6 px/mm (0,17 mm por
  texel).
- Los mechones de las cards tienen antialias (~15 % de texeles con alfa parcial). **El alfa del cap
  es binario 0/255, sin un solo texel parcial** (:2774): esa es la escalera del borde del pelo.
- El material pide CLIP + DITHERED (:2223) pero el `.glb` exporta `alphaMode` BLEND en cap, cards,
  cejas y barba (verificado por Claude en el `.glb`). Es un desajuste no buscado y hay que decidir
  cuál de los dos manda en Godot.

**M15 propuesto:** en el borde del cap, rampa de alfa de ≥ 2 texeles con paso de texel en pantalla
≤ 1,0 px, o paso ≤ 0,5 px si el alfa sigue binario. A 0,70 m con render de 1920 px el píxel mide
0,26 mm y el texel del cap 0,65 px: la v4 falla. Se cumple con alfa antialias en el cap o con
`CAP_RES` 2048. Control: el cap de la v4 (0 % de alfa parcial) DEBE fallar.
Medible ya desde archivos: paso de texel y fracción de alfa parcial. Necesita sonda nueva: la
escalera real en un macro encuadrado en la cabeza a 0,70 m.

## 3. El instrumento de M10

- `m10_measure` (:2008-2046) usa `eye_visibility` (:1923-1964): rayos en +Y contra los polígonos del
  globo; ancho de ojo = extensión en x de los centroides visibles + 1,5 mm. No hay ningún landmark
  de canto: lo que se llama "intercantal" es el hueco entre las extensiones visibles de los globos.
- **Por qué el control del párpado no dispara:** el control escala la piel 1,2 alrededor del centro
  del ojo (:1938-1942), y eso mueve el párpado solo ~0,4 mm. Predicho 0,255, medido 0,2524, umbral
  0,25. La medición sí responde a la deformación; el control es demasiado chico. Arreglo: abrir el
  párpado una cantidad absoluta (≥ 1,5 mm) o escala ≥ 1,35, y exigir que la cobertura baje al menos
  8 puntos porcentuales.
- **El 2,13 es real en su mayor parte**, pero no es "la cara de Joan sin tocar": el lote MPFB no
  trae ojos, así que los globos son los de la v1 trasplantados y escalados 0,9524 sobre los huesos
  (`load_human`, :1788-1864). La piel es del elegido; los ojos no. Con un ojo normal de 30 mm la
  razón igual daría 1,45.
- **Control positivo propuesto:** dos esferas detrás de una placa con dos aberturas rectangulares de
  30 mm separadas 30 mm deben dar 1,00 ± 0,02; con abertura de 15 mm, 2,00. Las dos pasan por
  `eye_visibility` y `m10_measure` antes de usar la métrica como criterio.

Consecuencia para §E: la rampa de ojos de Joan tiene dos perillas distintas, el tamaño del globo
trasplantado (nuestro, no del elegido) y la abertura del párpado (del elegido).

## 4. Limpieza sin tocar al elegido, y el encuadre de la evidencia

- `warrior_bare_head` y `warrior_bare_body` son copias con material plano para la vista de control
  (:3662-3680), ocultas al render. `warrior_face_dense_ref` es la cabeza densa renombrada (:3748).
- **Ninguno va en el `.glb`**: exporta solo cuerpo, pelo, cara, cejas y barba (verificado por
  Claude: 5 mallas). M14 aplica al `.blend` y a los conteos del motor, no a lo que llega a Godot.
- Se pueden quitar del `.blend` sin alterar al elegido, pero antes hay que cambiar tres scripts que
  los leen del `.blend` guardado: `warrior_inspect.py:203`, `warrior_head_measure.py:65,87` y
  `warrior_ramp_sheet.py:160`.
- El elegido vive solo en `warrior_v4_elegido.blend` (objeto `Human.001`, 13.380 vértices). No hay
  ninguna huella guardada. Criterio para v5: registrar el sha256 del archivo y un hash de las
  coordenadas de la densa redondeadas a 1e-5, y exigir igualdad con la v4.
- **Encuadre (M13):** `motor_run.py:453-460` toma todas las mallas menos `ref_human*`, y
  `views.py:75-87` encuadra la esfera que las contiene más el maniquí. Por eso las vistas muestran
  el cuerpo entero y `macro_placa` muestra piernas. No existe ninguna clave en el sidecar ni en el
  manifiesto para declarar el sujeto del encuadre. **Encuadrar la cabeza con las vistas del motor
  exige un cambio en el motor**, que es una decisión aparte; la alternativa sin tocar el motor es
  que las vistas de juicio de la cabeza las haga `warrior_ramp_sheet.py`.

## Correcciones al borrador

- El ancho no puede ser bloqueante todavía (punto 1).
- "La cara es el elegido sin tocar" vale para la piel, no para los ojos (punto 3).
- M14 no mide lo que llega al juego (punto 4).
- El contrato de assets lista "cards/cáscaras" como capa (línea 84) y a la vez marca
  `polygon_shells` como descartada (línea 419): inconsistencia del documento, no del generador.

## Decisión de Joan sobre el pelo (2026-12-07)

Textual: *"degradado se llama la parte de los lados, con un leve englobado y arriba trenzas"*.

- **Costados: degradado**, no línea de rapado dura. Resuelve la contradicción del punto 1: deja de
  existir "la línea" como borde del cap opaco; el costado es rastrojo cuyo largo crece de abajo
  hacia arriba. El criterio de 20-40 mm ya no aplica tal como estaba escrito.
- **Arriba: trenzas.** El preset v4 tiene `braids=0` y una cola de 3 mechones: cambia el diseño de
  la parte de arriba, no solo un valor. Referencias a cargar: `_references/hair_braided/` (5
  imágenes) además de `hair_undercut_viking/`.
- **"Leve englobado"** (confirmado por Joan, 2026-12-07): la zona donde el degradado se junta con el
  pelo largo queda redondeada y con algo de volumen, no un corte recto. Falta el número: cuántos
  milímetros sobresale esa transición respecto del cráneo (rampa para Joan).

Pendiente de bajar a geometría (regla de traducción: cada frase termina en un número):
largo del rastrojo abajo y arriba del degradado, altura a la que termina, ancho de la zona de
trenzas, cantidad y grosor de trenzas. Van como rampas para Joan en §E.
