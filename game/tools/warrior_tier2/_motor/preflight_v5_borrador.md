# PREFLIGHT v5 — borrador conjunto (Hermes + Claude)

Estado: **borrador, no aprobado**. No sustituye a `preflight.md` (v4) hasta que estén llenas las dos
partes (§D, que es de Claude) y Joan apruebe con `motor-preflight-ok`. Todo lo que no aparece aquí
se hereda tal cual del preflight de la v4 y no se reescribe.

Motivo de la v5: la v4 llegó a la nota con cuatro proporciones que el motor ya había medido en rojo,
y con una evidencia que no permitía juzgar la cabeza. No es otro pase de retoque: es declarar el
criterio antes de construir, que es lo que la v4 no hizo.

---

## A. Lo que la v4 dejó medido y sin cerrar

| Métrica | v4 | Objetivo | Estado en v4 |
|---|---|---|---|
| separación ojos / ancho de ojo | 2,1327 | 1,0 (±0,1) | falla, reportada sin bloquear |
| base de nariz (ojos→mentón) | 0,5988 | 0,5 (±0,1) | falla, reportada sin bloquear |
| boca (1/3 nariz→mentón) | 0,3918 | 0,3333 (±0,1) | falla, reportada sin bloquear |
| silueta contra la densa | 2,475 mm frente / 5,056 mm perfil | ≤ 2 mm | falla |
| ancho del pelo | 94,1 % del cráneo | 45–55 % | falla (el control v3 dio 49 y no disparó) |
| tris renderizados / tris del archivo | 26.307 / 64.419 = 41 % | ≥ 90 % | no se medía |
| encuadre de la evidencia | 8 vistas sobre el cuerpo; `macro_placa` no contiene ninguna placa | la vista nombra lo que muestra | no se medía |

Dos instrumentos además están rotos, y esto bloquea el uso de la métrica antes que el asset:
el control del párpado superior **no dispara** (`fires: false` en `upper_lid_over_iris`), y la
proporción de ojos **no tiene control positivo**. LECCIONES 12 y 15: un umbral sale de los
controles, no del asset; un gate que nunca vio fallar un control positivo es decoración.

---

## B. Puntos del preflight que cambian (Hermes)

### 4. MÉTRICA DE ÉXITO

Lo que **no** cambia: M1–M9, M11 (rangos), M12 se heredan.

**M10 pasa a no bloquear, y no por comodidad.** La cara es el humano que Joan eligió del lote de
MPFB y el preflight dice que no se le mueven los rasgos. Por lo tanto las tres desviaciones de
proporción no son un defecto del build: son una propiedad de la cara elegida, y corregirlas es
cambiar algo ya validado. Eso lo decide Joan sobre una rampa, no el agente.

Lo que sí bloquea: **la v5 no se presenta sin la rampa R12** (cara tal cual + correcciones de ojos,
nariz y boca), y sin el instrumento de M10 arreglado — control positivo que DEBE fallar en la
proporción de ojos y en el párpado.

**M11 bloquea de verdad en la v5.** El ancho del pelo es rango de técnica (45–55 % del cráneo), no
decisión de Joan: v4 con 94,1 % se rechaza y no llega a la nota.

**M13 — encuadre de la evidencia (nueva).** Toda vista de juicio de la cabeza se encuadra por el
bbox de la cabeza sola, no del cuerpo; y toda vista cuyo nombre lleva `macro_` tiene que contener el
objeto que nombra. Control: las ocho vistas de `_runs/e1_v4/evidence/` DEBEN fallar esta prueba
(la de perfil es un cuerpo junto a una columna; `macro_placa` muestra piernas y torso).

**M14 — limpieza del archivo (nueva).** Cero geometrías duplicadas por hash de coordenadas, cero
objetos sin material, y tris renderizados ≥ 90 % de los del archivo. Control: el `.blend` de la v4
DEBE fallar (41 %: `warrior_body` repite la geometría de `warrior_bare_body`, `warrior_face_dense_ref`
son 11.244 tris sin material y `warrior_bare_head` 8.724, ninguno de los dos se renderiza).

**M15 — borde alfa sin escalera (nueva).** En el macro a 0,70 m el borde del pelo, la barba y las
cejas no puede mostrar escalones de texel; el instrumento es el borde del alfa medido en píxeles de
pantalla a esa distancia. Control: el borde del cap de la v4 DEBE fallar. **El número exacto lo fija
Claude** (§D.2), porque depende de la densidad de cards y del atlas.

**M16 — atlas de piel (nueva).** La albedo de la cara no puede llevar la misma zona de piel
proyectada más de una vez en islas distintas, ni manchas oscuras que no correspondan a una marca
declarada en el punto 16 (polvo, cicatriz, barba). Control: la albedo de la v4 DEBE fallar: tiene la
cara proyectada en frente y en los dos laterales, islas cortadas con borde negro en escalera y
manchas horneadas en mejilla y frente.

### 6. VISTAS DE JUICIO

Se agrega, para la cabeza sola y obligatorio para puntuar:
- frente, perfil, 3/4 alto y atrás **encuadrados por el bbox de la cabeza** (M13), a 0,70 m.
- macro de la línea de nacimiento del pelo, macro de la ceja y macro del ojo (M15).
- 8 azimuts de la cabeza (`feedback_orbitar_siempre`), porque la v4 se juzgó con una lámina frontal.
- la lámina de variantes (R9 × R11) se mantiene, pero **no sustituye** las vistas de arriba: es hoja
  de color, no de forma.

### 4c. PRESUPUESTO / 4e. EFICIENCIA

Se declara antes de construir, y no se toca el tope de la ranura (≤ 8.800 con la cara de 5.000):
- cara 4.250–5.000 · pelo (cap + cards + cola) ≤ 3.000 · cejas ≤ 200 · cards de barba ≤ 600.
- **no entra al archivo nada que no se renderice** (M14).

### 12. RELIEVE Y SUPERFICIE DE CERCA

Se agrega que la piel se juzga **en espacio UV, no en el render** (`feedback_mirar_la_textura_no_el_render`),
y que las manchas del albedo son geometría de textura declarada, no relleno: si no corresponden a una
marca del punto 16, se borran.

### 2. LECCIONES APLICABLES — se agregan dos

- Pelo 2026-08-15 (LECCIONES 6): modelar la línea de nacimiento en el cap es un gorro. Se mantiene
  la pila cap + cards + mechones; lo que cambia es su densidad y su ancho, no su estructura.
- Evidencia que no contiene su sujeto (LECCIONES 3, 12): una vista llamada `macro_` que no muestra el
  objeto es una sonda ciega; por eso M13.

---

## C. Lo que NO cambia

Puntos 0 (qué es), 0b (con qué truco), 9 (técnicas candidatas), 13, 16, 1, 1b, 10, 3, 4d, 11, 4b,
4f, 4e-salvo lo de arriba, 14, 5, 7, 8 y 15 se heredan de la v4 sin editar. La cara sigue siendo la
que eligió Joan y no se le mueven los rasgos fuera de la rampa R12.

---

## D. Pendiente de Claude (bloquea la aprobación)

1. **Ancho del pelo 94,1 % → 45–55 %**: qué parámetro del generador lo baja, sin caer en
   `polygon_shells`/`offset_shell` (descartadas) y sin que el cap despegue más de 15 mm del cráneo.
2. **Densidad de cards y resolución de atlas**: cuántas cards y con qué solape, y qué atlas (hoy
   768×1024 el de cards, 1024 el cap) para que el borde no se vea en escalera a 0,70 m. De aquí sale
   el número de M15.
3. **Instrumento de M10**: por qué el control del párpado no dispara y qué control positivo se le
   pone a la proporción de ojos antes de volver a usarla como criterio.
4. **Generador**: si se pueden quitar los duplicados (`warrior_body` / `warrior_bare_body`) y la densa
   `warrior_face_dense_ref` sin tocar la huella del humano elegido, o si hay que reconstruir.

## E. Rampas que son de Joan (no se eligen acá)

- **R12 cara**: tal cual salió del lote / ojos más anchos y menos separados / nariz y boca corregidas
  / las tres juntas. Control: la cara tal cual.
- **R13 ancho del pelo**: 45 / 50 / 55 % del cráneo.
- **R14 densidad de cards**: tres niveles, con su atlas cada uno.
