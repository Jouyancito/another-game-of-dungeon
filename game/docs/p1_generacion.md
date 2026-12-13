# P1 — Reglas de generación del mapa (v0.1, 2026-11-27)

**Fuente**: Joan, 2026-11-27, sobre el plano `art/_references/p1_plano/p1_plano_v1.png`.
**Estado**: reglas aprobadas (hoja v2, Joan 2026-11-27) e **implementadas en Godot 2026-11-27** (ver §6). Se diseña el generador, no un mapa fijo.
**Se apoya en** (no lo reemplaza): `map_metrics.md` §5 (semilla, distancias) y `scripts/poi_system.gd`
(`entrance_position`, `BOSS_MIN_DISTANCE` 350 m, `MIN_POI_GAP` 80 m).

## 1. Lo que la persona siente

Una pradera que parece ilimitada y que ondula; la muralla de la torre se descubre recién al
acercarse (neblina, sin anillo que suba). Terreno real: claros, bosques en manchas, lomas, ríos que
van a alguna parte. NO un platillo que converge al centro.

## 2. Los 5 hitos (vitales en cada semilla)

| Hito | Regla de ubicación | Por qué |
|---|---|---|
| **Rey Slime** (jefe) | Cerca de la muralla, en un trono dentro de una construcción chica (mini castillo / plazoleta ⌛) | Detrás del trono aparece la escalera al P2 (`lore/_alpha_5_maps.md`) |
| **Entrada** (spawn) | Dentro de la ZONA OPUESTA al rey: sector de ±45° centrado en la dirección contraria al rey, entre el 35 % y el 85 % del radio. La semilla elige el punto dentro de la zona | Joan: "se genera en contrario al slime"; llegar al rey es cruzar el mapa |
| **Oasis** (pozón) | El punto más bajo del terreno, en el tercio central; NO sobre la línea recta entrada → rey (≥ 60 m de ella) | Todos los ríos terminan ahí; cuenca cerrada, borde húmedo y verde |
| **Golem** (dormido) | En un claro: sin árboles en 30 m de radio | Pasivo; despierta solo si lo atacas |
| **Oso** (subjefe) | Dentro de un bosque, a ≥ 200 m de la entrada | Territorial: ataca al verte |
| **Bandidos** (campamento) | En pradera abierta, a ≤ 40 m de un río; visible de lejos | Necesitan agua; son intrusos |

Entre los 5: separación mínima de `MIN_POI_GAP` (80 m) y al menos 2 hitos a ≥ 100 m de la línea
recta entrada → rey, para que ir derecho no sea lo único que hay.

**Reparto equilibrado** (Joan, 2026-11-27, tras ver la semilla 64 con golem, oso y bandidos todos
al este): golem, oso y bandidos NO quedan todos del mismo lado del eje entrada → rey (al menos uno a
cada lado), y alrededor del centro no queda ningún arco vacío mayor a 120° contando entrada, rey y
los 3. Si una semilla no cumple, se vuelven a ubicar esos 3. La entrada además se re-sortea dentro
de su zona hasta quedar a ≥ 350 m del rey.

**Verificación** (`game/tools/p1_plano/p1_semillas.py`): 200 semillas, 0 fallan alguna regla.
Control: con un solo intento (sin la regla de reparto) 3 de 6 semillas salían desbalanceadas.

## 3. Terreno y agua (orden de generación)

1. Muralla: contorno irregular (ya existe ruido de borde, `BORDER_NOISE_*`). Sin subida radial.
2. Ubicar rey → zona de entrada → oasis (punto bajo).
3. Relieve: ondulación suave (ruido) + una pendiente general que baja hacia el oasis, para que el
   agua tenga a dónde ir. El rey y la entrada quedan más altos que el oasis.
4. Ríos: 2 a 4 nacientes en cascadas de la muralla; cada uno baja siguiendo la pendiente hasta el
   oasis, pueden juntarse antes. Los ríos cavan su cauce.
5. Bosques en manchas (no anillo); el oso exige uno. Claro garantizado para el golem.
6. Vegetación según humedad: más verde y variada cerca de ríos y oasis (juncos, barro, pasto alto),
   pradera seca lejos.

## 4. Qué cambia en el código actual

- `floor1_prairie.gd:1042` `_compute_height_at`: hoy es un platillo radial a propósito
  (`BOWL_RISE_BASE` 12 m + `BOWL_LIP_RISE_BASE` 4 m + montañas de borde). Se reemplaza por §3.
- `floor1_prairie.gd:601`: hoy fuerza `entrance_pos = MAP_CENTER`. Pasa a la zona opuesta al rey.
- `poi_system.gd`: ya separa entrada y jefe 350 m; falta la regla de sector opuesto, el oasis y los
  requisitos de bioma por hito.

## 5. Abierto ⌛

- Qué construcción es la del rey (mini castillo, plazoleta, pabellón, patíbulo).
- Si el núcleo de cristal (desbloqueo world-state) se mantiene.
- Cuántas semillas de prueba se miran antes de aprobar (propuesta: 6 planos en una hoja).

## 6. Implementado (2026-11-27, verificado contra el código)

- `scripts/poi_system.gd`: `landmarks()` (rey, entrada en sector opuesto >=350 m, oasis), `off_axis_count()`, `balanced()`, `check()`; `entrance_position()` y `generate_pois()` leen de ahí. El estanque garantizado ES el oasis (`POI.is_oasis`).
- `scenes/levels/floor1_prairie.gd`: `_compute_height_at` = oleaje + caída hacia el oasis (`P1_*`), sin platillo ni montaña de borde; `_build_stream_polylines` = ríos desde la muralla con "llenar y derramar"; `_place_biome_landmarks` (golem/oso/bandidos); `_forest_at` + `_scatter_forest_patches` (bosques en manchas); `_build_waterfalls` (placeholder); la arena del rey se orienta con la puerta hacia el centro y se nivela una meseta; trono = placeholder.
- Oso: NO existe escena de oso; el jabalí (territorial, agresivo) hace de oso (`BearPlaceholder`).
- Verificación: `scenes/dev/p1_layout_sweep.tscn` (reglas sobre el layout real de Godot, N semillas en un proceso), `scenes/dev/_topdown_capture.tscn` (hoja multi-semilla), `tests/unit/test_p1_layout.gd`. Hoja: `art/_references/p1_plano/p1_godot_semillas_v1.png`.
- Abierto: arte del trono/construcción; escena de oso; cascada real; borde del terreno visible como franja azul al horizonte.
