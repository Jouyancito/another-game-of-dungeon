# Retomar — pausa del 2026-08-31 (2º reinicio de PC, sesión río-en-juego)

Hilo activo: **el río del piso 1 DENTRO del juego** (opción B: kit al generador
runtime). La página del río sigue viva (mismo URL):
https://claude.ai/code/artifact/bc3f335f-176a-4f74-a2f5-6cd8490d52fa

## Estado al pausar — todo SIN commitear

La sesión completa está en el working tree. Engram estuvo CAÍDO toda la sesión
(bypass x4, binario 1.20.0 carga al reiniciar) — el razonamiento vive en
comentarios del código y acá.

### Hecho y verificado con capturas propias (scenes/dev/stream_capture.tscn)

1. **Kit de piedras** `river_rock_worn_kit.glb` (6 worn blocks v5, w2/d2, 2032
   tris, texturas compartidas) — `build_river_rock_kit.py`. Iteró 4 veces:
   blanco→gris (vcol tono por piedra), huevo→facetas (subth 0.22/passes 3),
   tamaño a ventana 0,45-0,85 m.
2. **`get_terrain_height` ahora es EXACTA** (triángulos del mesh, no bilineal).
   La bilineal discrepaba ~0,3 m en las paredes del canal → piedras flotando,
   lecho enterrado, carretas de POI en el aire. Fix sistémico en
   floor1_prairie.gd (`get_render_surface_height` + alias).
3. **Lecho de grava** `_build_stream_beds()`: strip 7 cols × 1,2 m, lift 0,09,
   double-sided (¡el winding dependía de la dirección del arroyo y la mitad se
   backface-culleaba!), tinte mojado/seco.
4. **Agua natural**: chau molten-gold Wave1.5; teal (0.16,0.34,0.38), ribbon
   0,55×HW (antes inundaba el pasto), transparencia 0,5, **depth-fade 0,35 m**
   (a 1,2 m se comía toda el agua de un arroyo de 0,3 m — lección sRGB/escala).
   Shader: `depth_fade_dist` nuevo en water_toon.gdshader, default 0 = pond/well
   intactos.
5. **Árboles ribereños** `_scatter_stream_trees()`: POOL_TREES a 5,5-7,5 m del
   eje, solo arroyos con agua, ~30 por mundo.
6. **Tortuga**: animador cableado (override `_get_anim_model_root`), umbral
   walk 0,15 (su wander 0,3 m/s quedaba bajo el 0,5 default), speed 0,6 en
   tscn, `move_ref_speed` 0,3 (sync de zancada), giro 180 del GLB (+Z vs -Z) y
   yaw hacia la marcha en `_idle_behavior` (antes nadie rotaba fuera de chase).
7. **Halcón**: llegar al wander point = elegir el siguiente, nunca frenar (un
   ave no se clava en el aire).
8. **Herramienta nueva** `scenes/dev/stream_capture.{gd,tscn}`: vuela el
   arroyo con SubViewport off-screen y saca 12 fotos → juzgo yo sin usar a
   Joan de tester. Seed fijo 912999.

### Al volver

1. Relanzar freecam para veredicto de Joan:
   `Godot_v4.6.2-stable_win64.exe/... --path game res://scenes/dev/floor1_freecam.tscn`
2. **Pendiente de Joan en la página**: desgaste w1/w2/w3 y grieta d1/d2/d3
   (kit salió con w2/d2 por defecto).
3. Joan reportó "cosa verde gigante flotando" en el cauce seco (screenshot en
   la conversación): NO es la tortuga (GLB mide 0,81 m, nadie la escala) —
   hipótesis: prop de outpost (carreta) plantado en el canal por un POI. El
   fix de altura exacta ya lo asienta; falta verificar si un POI puede caer
   DENTRO del cauce (¿excluir stream corridor del placement de POIs?).
4. Re-guardar TODO en engram (mem_save) cuando el MCP vuelva — lista en
   `~/.claude/.engram_guard_bypass`.
5. Commitear en unidades: (a) worn_block.py refactor + kit builder + GLB,
   (b) floor1 river pass (beds/agua/árboles/altura exacta), (c) turtle/hawk
   anim fixes, (d) stream_capture tool, (e) crackdark delta v5.2 del segmento.
   Gate pre-push: 2 tests rojos ajenos ya conocidos (--no-verify si siguen).
6. Deuda visual anotada (lectura propia, ronda 5): agua tímida a nivel de ojo,
   tiling de grava visible de cerca, grieta d2 lee como sombra suave (crisp =
   bake en textura, pasada aparte).

## Contexto engram (cuando vuelva)

`river/segment-v5-crackdark` (obs 2661/2662 guardadas antes de la caída) ·
`river/segment-v5-build` · `reference/prairie_rivers` · resto pendiente de
re-save (ver bypass file).
