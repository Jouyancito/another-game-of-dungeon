# _structure_spec.md — rana chilena adulta (Calyptocephalella gayi), partes moviles

Referencias: `game/docs/art/_references/frog/_synthesis.md` (medidas), `game/tools/blender/frog_pack/_motor/preflight.md`
(aprobado por Joan 2026-12-19T13:03:59; puntos 4d, 0c, M12) y las fuentes citadas en cada celda.
Angulos articulares = angulo interior (180 deg = recto), medidos en el rig de `build_frog.py` (M12) o tomados de
Johnson 2019 (*L. pipiens*, otra especie, solo como referencia). Lo que no se ha medido se marca HUECO.

## STRUCTURE

| Parte | Plano | Angulo | Limite |
|---|---|---|---|
| cadera | plano del flanco (sagital, yaw en el plano horizontal del flanco); root orienta el cuerpo | cadera 68 deg en reposo, 107 deg al 50 % del despegue, 152 deg al final (Johnson 2019, otra especie); en el rig el muslo va a 17,9 deg (f7) y 10,2 deg (f12) del eje -Y en el aire (control pata_ang_eje_max_deg, tope 20) | femur siempre a <= 20 deg del eje del cuerpo en el aire; anillo de cadera a <= 5 mm de la superficie del cuerpo en todos los cuadros (medido 2,98 mm) |
| rodilla | sagital (eje del femur) | 16 deg en reposo, 47 deg al 50 % del despegue, 144 deg al final (M12 medido 17,1 / 46,2 / 141,5; tolerancia +-5 y +-8; Johnson 2019 misma tabla) | nunca pasa 180 deg; en el apice vuelve a ~100-130 deg (f12 usa 130); la malla del muslo nace dentro del cuerpo y no cruza la linea media |
| tobillo | sagital (eje de la tibia) | 46 deg en reposo, 55 deg al 50 % del despegue, 156 deg al final (Johnson 2019, otra especie; HUECO: no medido en el rig, solo se fijo foot_rz -12 deg en f7 y -8 deg en f12) | el pie no cruza la mandibula; tarso y dedos apoyados en el suelo o detras de la grupa en el salto; largo de cada dedo constante +-1 mm (medido 0,1 mm) |
| hombro | plano del flanco (brazo corto y grueso); apoyo y caida | HUECO de angulo articular con fuente: el rig usa brazo_rx 10 deg en f7, 15 deg en f12 y -22 deg al caer (preflight 4d: apoyo y caida, codo ~90 deg en el apice) | anillo de hombro a <= 5 mm de la superficie del cuerpo en todos los cuadros (medido 4,99 mm); las manos no se hunden en el vientre |
| codo | sagital (eje humero-antebrazo) | codo 63 deg minimo a 137 deg maximo (Johnson 2019, otra especie; HUECO: no medido en el rig; el rig usa antebrazo_rx -44 deg en f12) | la mano no pasa la linea del hocico; en vuelo las manos se recogen bajo el pecho |
| mandibula | plano transversal horizontal a la altura de la comisura (bisagra a la altura de la comisura) | 0-25 deg cerrada a abierta (preflight 4d), 0-35 deg en bostezo/come; el rig abre 35 deg en eat f2-f5 y 30 deg en f6 | piel de garganta estira <= 1,25x (shape key garganta; rig 1,28x en x, medido); solo giran los vertices bajo la linea de la boca desde la comisura hacia adelante; craneo fijo |
| lengua | plano del piso de la boca, base anclada al frente del piso | plegada 0,10 m en reposo, estirada 0,35 m desde los labios (decisión de Joan 2026-12-19; escala del hueso 4,94x en eat f3-f5; antes 0,25 m con 3,83x; preflight: 0,13 m extendida en 0,10 de reposo, alcance 0,25 m) | desvio de la base <= 5 mm en todos los cuadros de eat (medido 0,0 mm); el cuerpo NO avanza (desplazamiento de root <= 5 mm, medido 0,0 mm); no sale mas de 0,25 m de los labios |

## Notas
- Fuentes de la tabla: preflight 4d (linea 429-441) para mandibula, lengua, cadera, rodilla, tobillo, hombro, codo;
  Johnson 2019 (*Lithobates pipiens*, tabla citada en preflight M12) para los angulos articulares de referencia;
  controles medidos en `renders/stage2_patas_measures.json` (control_anclaje, pata_ang_eje_max_deg) y M12.
- HUECOS declarados: angulos articulares de tobillo, hombro y codo propios de Calyptocephalella (hoy solo referencia
  de otra especie o valores de pose del rig); no hay tabla de angulos de muñeca para esta especie.
