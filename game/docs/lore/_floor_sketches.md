# Floor Sketches — Los 5 Pisos de la Torre

**Version**: 0.1-draft
**Fecha**: 2026-06-05
**Estado**: BOCETO ESPECULATIVO — NO es canon afirmativo. No implementar, no escribir como verdad
afirmativa, no construir sistemas a partir de esto hasta que el vertical slice del Piso 1 esté
grabado y el alfa (5 mapas publicables) esté encaminado. Vive aquí como fuente de inspiración y dirección.

> **Procedencia de los nombres (corrección de Joan, 2026-12-08):** los nombres propios de este doc
> —Erindar, Aokigahara, Jötunheim, Al-Samum, Umbral Fragmentado, El Vigilante, Jarl-Jötunn, Rey Djinn,
> Nurikabe— los puso el agente. **Joan no eligió ninguno y nunca definió el lore de los pisos.** Lo que
> es de Joan es el orden y la naturaleza de los cinco pisos (declarado 2026-12-08) y el contenido del
> P1. Cualquier nombre propio de este documento es una propuesta, no canon: se puede tirar sin más
> trámite que decidir otro.

> **Filtro vigente (scope reset 2026-05-18):** "¿esto sale en el video de 10 min del demo?"
> Piso 1 = sí. Pisos 2-5 = boceto estacionado, exactamente igual que `_world_seeds_postalpha.md`.
>
> **Fuentes respetadas**: `_world_canon.md` v2.0, `_art_canon.md` v2.0, `_world_seeds_postalpha.md`,
> conversación Joan-Claude 2026-06-05 (modelo descubrimiento→conquista→civilización, bestiario Axlin,
> gradiente de realidad, reglas de coherencia ecológica, Guardián-Cuervo como jefe de Rango P5).

---

## Marco — cómo leer estos bocetos

Cada piso tiene cuatro ejes:

| Eje | Pregunta |
|-----|----------|
| **Bioma + paleta** | ¿Dónde estás? ¿Qué ves? (toon + contraste Kimetsu) |
| **Bestiario Axlin** | ¿Quién vive acá? ¿Por qué pertenece a este lugar? |
| **Gradiente de realidad** | ¿Cuánto se aleja este piso de las leyes familiares? |
| **Costura al siguiente** | ¿Cómo el jugador siente que lo que viene es diferente? |

**Principio bestiario Axlin**: las criaturas son endémicas — pertenecen a su ambiente, su morfología es
legible desde el nicho que ocupan. Un slime que come bioluminiscencia tiene lógica. Un golem de piedra
volcánica en P1 (que es caverna con cristales) no la tiene. La lógica ecológica es el criterio de
curaduría, no un sistema adaptativo (eso sería post-alfa).

**Gradiente de realidad**: P1 es el ancla — proporciones reales, físicas reales, escala humana.
A mayor avance en la torre, más ajena se vuelve la realidad: P3 sigue siendo un lugar creíble, P4
empieza a doblar la lógica y P5 (hielo) altera las físicas — las cosas son demasiado grandes y el frío
es una mecánica. El pico del eje, la ruptura total, ya no está dentro de los cinco pisos: está **detrás
del Cuervo**, en el Umbral del post-intro.

**Reglas de coherencia ecológica** (acordadas con Joan 2026-06-05, aplican a todos los pisos):
- **Hidrología**: el agua fluye alto → bajo; los ríos necesitan caudal y fuente; los lagos están en
  depresiones; el agua no aparece en una cima sin razón.
- **Vegetación por humedad/luz**: hongos en húmedo/sombrío; vegetación densa cerca del agua;
  rala en zonas altas/secas/rocosas.
- **Proporciones reales**: player 1.8m; árboles 3-5x = 5.4-9m (birch 5.45m, common 7.26m,
  maple 6.64m en assets actuales).
- **Spawns por nicho**: criaturas donde ecológicamente tienen sentido.
- **Geología**: rocas en zonas altas y secas; acantilados donde hay diferencia de nivel.
- **Transiciones ecológicas**: deshilachar entre biomas, no cortar seco.

---

## Piso 1 — Pradera Interior "Erindar"

> **Estado**: IMPLEMENTADO. Lo que sigue es descripción del estado actual + intención canónica.
> El nombre "Erindar" es placeholder — ver conflicto en `_world_seeds_postalpha.md` §7.

### Bioma + paleta/mood

Caverna enorme (escala ~600×600m) con techo de roca mineral de donde cuelgan cristales
bioluminiscentes que arman una especie de vía láctea subterránea. Un diamante emisivo gigante en el
techo central actúa como "sol de caverna" — la fuente de luz principal, cálida y dorada. El suelo
es pradera de verdad: pasto, agua, árboles, flores.

No es exterior. Es una burbuja de vida dentro de la roca.

**Paleta** (implementada, ver `_art_canon.md` §5.2):
- Dorado diamante `#F5D576` — el "sol" del techo
- Verde pradera pastel `#8FAE6B`
- Azul-lavanda cristales `#7A8FC4`
- Blanco cascadas `#F5F5F2`

**Contraste Kimetsu**: bioma cálido + colorido. Las skills de las 3 clases alpha (naranja Warrior,
cian/azul Mage, verde Archer) explotan sobre el fondo dorado-verde. Festivo, divertido — pisos 1-20
según el eje `_art_canon.md` §2.4.

**Cielo propio**: NO hay cielo exterior. El "cielo" es el techo de caverna con cristales y diamante.
God rays caen desde el diamante — firma visual del piso. Toda diferencia de hora del día es simulada
por el parpadeido suave del diamante.

**Toques celtas** (reconciliación elegante propuesta, no implementada): megalitos cubiertos de musgo,
círculos de piedra enterrados bajo el pasto, bruma verde en zonas bajas cerca del agua.
Si se agregan, refuerzan el nombre Erindar sin derribar el techo de caverna.

### Bestiario endémico (implementado + nicho)

| Criatura | Nicho ecológico | Por qué pertenece acá |
|----------|-----------------|----------------------|
| **Slime** | Zonas de cristales bioluminiscentes, agua estancada | Come la bioluminiscencia de los cristales. Su cuerpo semitransparente brilla con el color que acaba de absorber. Lógica: parásito de fuente de luz |
| **Mini Slime** | Mismo nicho que Slime, radios menores | Cría/estadio juvenil. Grupos de 3-5. Se forman por fisión del Slime adulto |
| **Wolf** | Zona del giant_tree, transición bosque-pradera | Predador territorial del bosque del árbol. Patrulla el perímetro de los árboles grandes |
| **Bird / Hawk** | Pilares de piedra, zonas elevadas | Anidan en lo alto. Los pájaros son presa; los halcones son cazadores de corriente de aire caliente del diamante |
| **Fox** | Lindero pradera-bosque | Carroñero oportunista. Aparece cerca de camps abandonados |
| **Bandit (melee/archer)** | Outpost, caminos | Humanos que llegaron antes que el jugador y se quedaron. No pertenecen al bioma — son evidencia de que otros estuvieron acá |

**Mimic** (piso 1): camuflado como cofre en zonas de loot. No es endémico — es un parásito de la
dinámica de exploración, no del ecosistema mineral.

**Jefe de zona**: **King Slime** — el que comió demasiada bioluminiscencia. Versión aberrante del
ciclo natural: absorció tanta luz del diamante que su cuerpo se volvió denso, iridiscente, casi
sólido. Culminación ecológica del piso: si los slimes son el ecosistema, el King Slime es su
exceso. Implementado como boss gate.

### Gradiente de realidad

**Nivel de familiaridad: MÁXIMO.** P1 es el ancla. Físicas de Godot sin modificar. Gravedad
estándar. Proporciones reales. La única "rareza" es que es una caverna con vida interior — pero
la vida tiene sentido (luz = cristales = slimes = predadores = ciclo).

El jugador llega sabiendo cómo se mueve el mundo. Todo funciona como espera. Eso es
intencional: el contraste con pisos posteriores solo funciona si P1 fue seguro.

### Costura al siguiente piso

El borde del piso es una pared de roca orgánica de 25m. Más allá: oscuridad. La frontera es
física, no narrativa todavía. La semilla post-alfa es que esa pared sea una frontera diegética
(la capa está sellada) y el gate al P2 esté al final de ese borde — custodiado por lo que sea
que vive al otro lado.

---

## Piso 2 — Bosque del Lindero (Aokigahara)

> **Estado**: BOCETO ESPECULATIVO. No implementar. Refs en `_art_canon.md` §5.3.

### Bioma + paleta/mood

Canopy tan denso que no se ve el techo de caverna. La luz es indirecta — filtrada por toneladas de
follaje, llegando al suelo como destellos verdes y ámbar. Hongos gigantes (2-3m) generan la única
fuente de luz confiable: bioluminiscencia cian. El suelo está cubierto de raíces expuestas, agua
negra en pozas, musgo grueso.

El silencio es antinatural. Los pájaros que en P1 gritaban, acá no cantan.

**Paleta** (propuesta, ver `_art_canon.md` §5.3):
- Marrón profundo `#3D2818` — troncos dominantes
- Verde oscuro canopy `#2E3D24`
- Cian hongos bioluminiscentes `#7ECFD8` — los únicos puntos de luz fría
- Dorado luciérnagas `#F5C76A` — acento emisivo cálido, muy esporádico

**Cielo propio**: no hay cielo — solo canopy. El "horizonte" es la pared de árboles. El único
arriba es la espesura. La ausencia del diamante dorado de P1 es el primer shock ambiental.

**Contraste Kimetsu**: bioma desaturado, oscuro, verde apagado. Los combates acá son la primera
vez que las skills se ven como la única fuente de color — el contraste sube respecto a P1.

**Raíz cultural**: Aokigahara japonés. No el aspecto turístico contemporáneo — el lore mitológico:
bosque donde los espíritus se quedan porque los árboles son tan densos que pierden el camino de
vuelta. Torii en ruinas aparecen entre los troncos. No son decoración — son evidencia de que
alguien intentó marcar el camino hace mucho tiempo.

**Coherencia hidrológica**: el agua de P1 (cascadas, ríos) tiene que ir a algún lado. P2 recibe
ese caudal: pozas negras de agua oscura acumulada en depresiones. Los hongos crecen donde el
suelo está más húmedo (cerca de las pozas). Las raíces más grandes rodean las zonas de agua.

### Bestiario endémico

| Criatura | Nicho ecológico | Por qué pertenece acá |
|----------|-----------------|----------------------|
| **Kitsune** (nuevo) | Zonas de torii ruinosos | Guardian yokai. Custodian los umbrales que quedan. No atacan salvo que el jugador cruce sin respeto (romper el torii = aggro) |
| **Yamabiko** (nuevo) | Cañadas entre árboles altos | Criatura del eco — imita sonidos. Atrae a los jugadores lejos del grupo repitiendo voces conocidas. Nicho: acústico |
| **Tengu** (nuevo) | Copas de los árboles más altos | Guardián aéreo que baja cuando el jugador se queda quieto demasiado tiempo. No le gusta la indecisión |
| **Planta carnívora** | Pozas de agua, suelo húmedo | Predador de oportunidad. Se abre cuando hay movimiento cercano. No es una criatura — es el terreno mismo que ataca |
| **Telaraña / araña** | Zonas entre troncos, horizontalmente | Criaturas que tejen redes entre árboles. La telaraña ralentiza. La araña patrulla su red |

**Jefe de zona** (boceto): **El Nurikabe** — pared-criatura de madera y musgo, inmenso. En la
mitología japonesa, el Nurikabe es un yokai que bloquea el camino de los caminantes nocturnos.
Acá es un boss que textualmente es una pared del bosque que cobra vida. Mecánica: destruir
partes específicas para abrir el paso. El mapa no tiene salida mientras el Nurikabe vive.

### Gradiente de realidad

**Nivel: MISTERIOSO.** Las físicas son reales pero el ambiente las distorsiona. El sonido no se
comporta bien (yamabiko). La luz es incoherente (hongos iluminan sin fuente de calor). Los árboles
son demasiado grandes para haber crecido en una caverna (en P1 los árboles tenían escala real;
en P2 los troncos son el doble de anchos, como si el tiempo pasara diferente).

No es surreal todavía. Es un bosque "como debería ser" pero llevado al límite — demasiado denso,
demasiado silencioso, demasiado húmedo.

### Costura al siguiente piso

Al fondo del bosque los árboles se vuelven más ralos y la tierra húmeda deja paso a la roca desnuda.
El agua negra de las pozas corre hacia abajo, entre dos paredes de piedra: es una **grieta que baja**.
La última criatura que el jugador ve antes de entrar es un Kitsune inmóvil mirando hacia adelante — no
lo ataca, pero tampoco se mueve. El gate está más allá de él, y del otro lado se escucha goteo.

---

## Piso 3 — La Caverna que se Seca

> **Estado**: DECLARADO por Joan el 2026-12-08 (escalera nueva). La ficha de Jotunheim que vivía acá
> se mudó al **P5**, que es donde vive el hielo. Lo que sigue es lo declarado más lo que se deriva del
> canon; todo lo marcado ⌛ está sin definir.

### Bioma + paleta/mood

Caverna amplia y húmeda en la entrada, que **se va secando** a medida que el jugador se acerca al piso
4. No es un cambio de escenario: es un gradiente dentro del mismo piso — la roca pasa de chorrear agua
y estar cubierta de moho a tener costra y polvo. El jugador cruza el piso caminando por el secado.

⌛ **Paleta**: no definida por Joan. Lo que se deriva del canon: el verde-musgo de P1/P2 apagándose
hacia el ocre de P4, con la saturación bajando a medida que se seca. Los números exactos salen del
estudio de desgaste (`docs/art/_estudio_desgaste_climas.md`, costura A).

**Cielo propio**: ninguno. Techo de roca. La única luz es la que el jugador trae o la que entra por la
grieta del bosque.

### Bestiario endémico

⌛ **Sin definir.** Lo que el piso impone: fauna de humedad al principio (lo que ya vive en P1 y P2) y
fauna de sequedad al final. No se inventan criaturas nuevas hasta que Joan las defina.

### Gradiente de realidad

**Nivel: DESCENSO REAL.** Después del bosque, es el piso más «normal»: roca, agua, luz de antorcha.
La rareza no está en las físicas sino en la escala — la caverna es demasiado grande para ser una
caverna — y en que el secado avanza en la misma dirección en que el jugador camina.

### Costura al siguiente piso

El techo se abre. La última sala húmeda da a una boca de piedra, y del otro lado no hay sombra: arena.
El cambio no es de puerta, es de aire — se pasa de respirar humedad a respirar polvo.

### Lo que enseña (propuesta, no decidida)

⌛ Sin definir. Candidata: leer el entorno — de dónde viene el agua, por dónde se puede pasar antes de
que se seque —, que es el primer paso para que el jugador mire el mundo y no solo la barra de vida.

---

## Piso 4 — El Desierto (el nombre «Al-Samum» es del agente, sin confirmar)

> **Estado**: BOCETO ESPECULATIVO. Refs en `_world_canon.md` §13 P4, `_art_canon.md` §5.5.

### Bioma + paleta/mood

Tormenta de arena permanente. El horizonte nunca se ve limpio. La visión es un recurso escaso:
cuando el viento baja, hay quizás 30 segundos de visibilidad antes de que otra ráfaga entierre
todo. El suelo son dunas de arena ardiente — moverse lento es seguro; moverse rápido en la
dirección equivocada es perderse.

Bajo la arena: ruinas de palacios imposibles. Columnas que no deberían sostenerse solas. Oasis
que aparecen y desaparecen (la arena se mueve, los descubre y los cubre). Agua en el oasis —
pero el agua acá no es segura. Es el primer piso donde un recurso aparentemente seguro puede
matar.

**Paleta** (propuesta, ver `_art_canon.md` §5.5):
- Ocre arena `#C0A88C` — dominante total
- Rojo tormenta cuando la arena está alta
- Negro noche de oasis, único descanso visual
- Dorado atardecer en los breves momentos de calma

**Cielo propio**: cielo rojo-naranja por el polvo de arena. El sol es una mancha desdibujada.
A veces desaparece. En los oasis nocturnos, el cielo se limpia y aparecen estrellas — las primeras
estrellas reales del juego. Pero son demasiadas, y se mueven.

**Contraste Kimetsu**: piso de alta tensión. El bioma hostil — fondo rojo-arena oscuro — hace que
cada cast de skill sea visible desde lejos como una señal de supervivencia. El árabe al que
apunta la raíz cultural `_world_canon.md` §13 sugiere Djinn que son elementales de tormenta —
son fuego y viento encarnados, y visualmente chochan directo con las paletas de las skills.

**Coherencia**: el agua viene de las capas superiores (el hielo de P5 derretido, filtrado por
la roca). Llega a P4 caliente y bajo tierra. Los oasis son afloramientos de esa agua profunda.

**Raíz cultural**: árabe/persa — Las Mil y Una Noches, alquimia medieval, tormentas de simoom.
Los Djinn no son demonios — son elementales que preexisten a cualquier civilización que haya
pasado por este piso.

### Bestiario endémico

| Criatura | Nicho ecológico | Por qué pertenece acá |
|----------|-----------------|----------------------|
| **Djinn de arena** (nuevo) | Núcleo de tormentas, dunas altas | Es la tormenta personificada. No tiene cuerpo sólido — es arena que tiene forma de criatura mientras el viento lo sostiene. Mecánica: atacar durante la tormenta los refuerza; en calma son vulnerables |
| **Escorpión gigante** (ya existe como scene) | Zonas rocosas, ruinas enterradas | Predador de emboscada. Se entierra bajo la arena. El jugador pisa encima antes de verlo |
| **Serpiente (ya existe)** | Oasis, agua | Custodia el agua. No es maligna — pero el agua en P4 es territorio, y las serpientes lo defienden |
| **Esfinge (nuevo)** | Ruinas expuestas, columnas altas | No ataca directamente. Bloquea el paso. Mecánica de acertijo o habilidad especial requerida para pasar. Tonal: los enigmas en el desierto son parte de la cultura del piso |

**Jefe de zona** (boceto del agente, no de Joan): **El Rey Djinn** — cuando el viento de todo el desierto se une en un
punto. No tiene forma fija. Mecánica: el arena borra el suelo del jugador (el boss cambia el
terreno como mecánica principal). Derrotarlo limpia la tormenta del piso por el resto del run.

### Gradiente de realidad

**Nivel: LÓGICA DOBLADA.** Las estrellas se mueven cuando no deberían. El agua en los oasis
a veces refleja un cielo que no corresponde al de arriba. Las ruinas no tienen razón estructural
para estar de pie. Los Djinn son viento que tiene memoria.

El jugador ya no puede confiar en que "el agua es segura" o "las estrellas son estrellas". Cada
suposición que trajo de P1 tiene una excepción en este piso.

### Costura al siguiente piso

La arena no termina en una línea: **empieza a subir**. Las dunas se vuelven roca desnuda, la roca se
vuelve montaña, y la montaña termina en nieve. El jugador no cruza una puerta — camina cuesta arriba
hasta que el suelo deja de ser arena. Es la única subida del calentamiento y prepara el P5.

---

## Piso 5 — El Hielo: cripta nórdica y segunda ciudad (el nombre «Jötunheim» es del agente)

> **Estado**: DECLARADO por Joan el 2026-12-08 como **el piso 5**: hielo con nieve. El bioma y el
> bestiario vienen del boceto de Jotunheim, que estaba en el P3; acá se agregan la **cripta nórdica**,
> la **segunda ciudad** y el **Cuervo**, que es lo que cierra el calentamiento. Refs: `_art_canon.md`
> §5.4 (ruinas del peregrino mezcladas con la propuesta Jotunheim de `_world_canon.md` §13 —
> reconciliar al implementar).

### Bioma + paleta/mood

Glaciares y montañas de hielo a escala de gigante. Las proporciones empiezan a mentir: todo en
este piso es demasiado grande. Las "colinas" son más altas que los árboles más altos de P2. Las
"piedras" del suelo son bloques de hielo del tamaño de una casa. El jugador se siente pequeño
de una manera que en P1 y P2 no ocurrió.

Noche perpetua con aurora boreal. El único cielo visible acá (el primero que no es un techo de
caverna) es negro con luces que danzan. El frío es mecánica: slow acumulado por exposición,
zonas de refugio con fogatas temporales.

**Paleta** (propuesta, ver `_art_canon.md` §5.4 + world_canon §13, hoy en el P5):
- Blanco hielo dominante + azul profundo `#A8D4E8`
- Negro roca volcánica bajo el hielo
- Verde aurora boreal como firma del cielo
- Hueso y gris piedra para ruinas que asoman entre el hielo

**Cielo propio**: primer piso con cielo exterior real — pero es noche eterna. Aurora boreal verde
y violeta. El "sol" que el jugador busca inconscientemente no está. Solo el frío y la danza de luz.

**Contraste Kimetsu**: el piso más hostil visualmente hasta acá. Fondo blanco/azul desaturado,
frío. Las skills explotan con el contraste máximo contra ese fondo — especialmente el naranja del
Warrior y el cian del Mage que se confunden con el hielo hasta que están activadas.

**Coherencia hidrológica**: el hielo está arriba de todo, así que es el depósito del que baja el agua:
lo que se derrite acá alimenta la montaña de P4 y los oasis del desierto. La lógica vertical se mantiene
— el agua fluye de P5 hacia abajo — y el hielo se lee como lo que todavía no se fue.

**Raíz cultural** (propuesta del agente, no de Joan): Jotunheim nórdico y los Jötnar. Si Joan elige
otro norte para este piso, esto se cambia entero sin tocar lo demás.
Las ruinas de estructuras a escala titánica son evidencia de que una civilización de gigantes
existió acá — sus mesas son el piso, sus tazas son el lago helado.

### Bestiario endémico

| Criatura | Nicho ecológico | Por qué pertenece acá |
|----------|-----------------|----------------------|
| **Jötunn menor** (nuevo) | Llanuras heladas, a campo abierto | Gigante de hielo a escala 3x player. Territorial, lento, golpea fuerte. Su piel es roca volcánica; el hielo creció encima |
| **Lobo ártico** | Cañadas entre glaciares, caza en manada | El wolf de P1 adaptado al hielo — pelaje blanco, más rápido en superficies heladas, ataque de empuje que hace slide al jugador |
| **Cuervo explorador** (boceto del agente) | Zonas elevadas, ruinas de gigantes | Cuervo de tamaño anormal. Carroñero que sigue al jugador. No ataca solo — pero el boss de Rango del P5 "El Que Recuerda" es de esta especie, y estos cuervos son su red de observación |
| **Araña de hielo** (nuevo) | Interior de ruinas congeladas, cuevas | Teje redes de hielo que inmovilizan. Aguarda en las sombras de los gigante-artefactos. Nicho: predador de emboscada en zonas cerradas |

**Jefe de zona** (boceto del agente, no de Joan): **El Jarl-Jötunn** — el último gigante consciente de Jotunheim. No
es el más grande — es el que todavía recuerda para qué sirven las ruinas. Mecánica: combate en
dos fases — erguido (golpes de área) y caído de rodillas (ataque de helada que cubre el suelo).
Al morir, el hielo de una sección del piso se funde, revelando un pasaje hacia abajo.

### Gradiente de realidad

**Nivel: FÍSICAS ALTERADAS.** Las proporciones ya mienten — las cosas son demasiado grandes. El
frío es mecánica directa en el jugador (no solo visual). La aurora boreal pulsa de formas que no
corresponden al movimiento natural de plasma solar. Los cuervos tienen ojos que reflejan luz
donde no debería haberla.

Todavía hay lógica interna coherente. Es un mundo de gigantes donde el jugador es el pequeño.
Raro, pero comprehensible.

### La cripta y la segunda ciudad

**La segunda ciudad** está acá arriba, en el hielo, y no abajo: es el punto al que la gente puede
llegar. Nace como un refugio alrededor de la cripta y crece con el desarrollo del post-intro — al
principio son refugios de cazadores, después calles, después gremios. Es el segundo hub del juego,
hermano de la ciudad de entrada (Valparaíso, `_world_canon.md:35`), y comparte con ella la lógica:
nace de una identidad concreta y se vuelve multicultural con el tiempo.

**La cripta** es la construcción que ya existía antes de que llegara nadie: piedra labrada, puertas de
hierro, escaleras que bajan más de lo que la montaña permite. Es el único lugar del calentamiento con
arquitectura de verdad, y por eso el único donde el kit modular se paga solo.

**El Cuervo** cierra el tramo. No es el jefe de zona del piso: es el **guardián del umbral** entre el
calentamiento y el post-intro, con memoria persistente por jugador (ver más abajo). Después de él no
hay un piso 6: hay lo que el juego se vuelve.

### Lo que enseña (propuesta, no decidida)

⌛ Sin definir. Candidata: la ciudad como hub — tienda, gremio, dormir —, que es la mecánica que el
jugador va a usar durante todo el post-intro.

### Salida — el Cuervo y la puerta al post-intro

No hay costura a un piso siguiente. El hielo termina en la cripta, la cripta termina en el Cuervo, y
detrás del Cuervo está el Umbral, que ya no es un piso numerado (ver la sección siguiente).

---

## Después del Cuervo — el Umbral (post-intro, ya no es un piso)

> **Estado**: este material era el antiguo P5 y el 2026-12-08 Joan puso el hielo en el P5. El vacío
> y los fragmentos no se pierden: pasan a ser **lo que hay detrás del Cuervo**, o sea el comienzo del
> post-intro. Refs en `_world_canon.md` §13, `_art_canon.md` §5.6 + §4.5 y
> `_world_seeds_postalpha.md` §1. El Guardián-Cuervo "El Que Recuerda" ya no es un jefe de piso:
> es la puerta entre el calentamiento y el post-intro, y vive en la sección del P5.

### Bioma + paleta/mood

Fragmentos de todos los pisos anteriores flotan en vacío geométrico. Un pedazo de pradera con
pasto que cuelga boca abajo. Una columna de hielo suspendida sin apoyo. Una duna de arena que
gira lentamente en el aire. La gravedad aquí no es una ley — es una sugerencia.

El fondo es negro absoluto. No la oscuridad de una caverna — el negro que hay cuando no hay nada.
Los fragmentos emiten su propia luz (el diamante de P1 brilla en su pedazo de pradera; los hongos
de P2 siguen brillando en su sección de bosque). Sin fuente de luz unificada.

**Paleta** (propuesta — inestable por diseño, ver `_art_canon.md` §4.5 + §8):
- Negro vacío como base total
- Acentos hipersaturados de todos los pisos anteriores (verde P1, cian hongos P2, ocre arena P4,
  blanco hielo P5) — simultáneos, inestables
- Outline glow `+40%` (toon shader inverso, canon `_art_canon.md` §8)

**Cielo propio**: no hay cielo. Hay fragmentos de todos los "cielos" anteriores — pedazos del techo
de cristal de P1, fragmentos de aurora de P5, una sección de cielo de estrellas de P4 que gira.
El único elemento nuevo son los ojos. En el vacío negro entre fragmentos, de vez en cuando,
parpadean.

**Contraste Kimetsu**: el piso más extremo del eje. Fondo negro total + acentos hipersaturados
de los fragmentos = cada skill es un evento visual absoluto. Es el pico del contraste — "Kimetsu
puro" según `_art_canon.md` §2.4.

**Sin raíz cultural única**: por diseño. El Umbral Fragmentado es el lugar donde las categorías
se rompen, incluyendo las culturales. Es neutral cross-cultural — donde todo converge sin ser
ninguno.

### Bestiario endémico

En el Umbral no hay fauna local en el sentido clásico. Lo que vive acá son tres tipos:

| Tipo | Descripción | Nicho |
|------|-------------|-------|
| **Manifestaciones geométricas** | Formas imposibles (Möbius, tetraedros recursivos) que se mueven con intención. No son criaturas — son el Umbral siendo hostil | Zones de vacío negro, aparecen cuando el jugador se queda solo entre fragmentos |
| **Ecos de pisos anteriores** | Sombras de bosses ya derrotados (King Slime sin color, contorno del Nurikabe, silueta del Jarl-Jötunn). No idénticos — son la memoria del Umbral de lo que cruzó | Flotan en los fragmentos de su piso de origen. Más fuertes cuanto más tiempo lleva el jugador en el Umbral |
| **Los que no volvieron** | Figuras humanas silenciosas en los bordes de los fragmentos, mirando hacia el vacío. No atacan. Tampoco responden | Evidencia de lo que pasó con los aventureros que llegaron al Umbral y no encontraron el camino de vuelta |

### El Cuervo, en detalle (el jefe vive en la cripta del P5)

**Rol**: no es el jefe de un piso en el sentido de «mob más fuerte». Es el **guardián del umbral entre
el calentamiento y el post-intro** — el jefe de RANGO del primer bloque de cinco pisos, y el que se
pelea en la cripta del P5, no en el vacío.

**Concepto central** (de `_world_seeds_postalpha.md` §1): tiene **memoria persistente por jugador**.
- Primera vez que llega un jugador: el Guardián pelea. Es una batalla de rito de paso.
- Si el jugador ya lo venció antes (en otro run): el Guardián está inmóvil, mirando. No ataca.
  Lo reconoce. Lo deja pasar. El rito ya ocurrió — no necesita repetirse.

Esto refuerza el pilar GDD "tu dungeon, tu historia" y diferencia al jugador veterano del novato
de la forma más directa posible: el boss más imponente del bloque simplemente no existe como
amenaza para quienes lo superaron.

**Visual** (boceto): cuervo gigante — escala 5-6m de envergadura. Negro absoluto con reflejos que
cambian según el ángulo (azul, violeta, verde oscuro). Los ojos son los que se ven parpadear en
el vacío negro entre fragmentos. Cuando está en reposo y reconoce al jugador, cierra los ojos y
dobla las alas.

**Mecánica de la primera pelea** (boceto): el Guardián usa fragmentos del piso como proyectiles y
plataformas. Cambia la gravedad local. En la fase final, el vacío negro se expande — el jugador
tiene que mantenerse en los fragmentos que el Guardián no ha destruido todavía.

**Gaps abiertos** (NO decidir en este doc):
- En co-op: si un jugador ya lo venció y el otro no, ¿pelea o pasa?
- ¿"Inmortal" significa que no se puede matar en runs posteriores o que se restaura entre runs?
- ¿La persistencia es individual (por Steam ID) o por party/server?
→ Consultar al netcode-architect cuando sea el momento. Hasta entonces, el concepto vive acá.

### Gradiente de realidad

**Nivel: RUPTURA TOTAL.** Las físicas de Godot no aplican sin modificación. Gravedad variable.
Tiempo no-lineal (el jugador puede ver su propia sombra moverse antes de que él se mueva). Los
fragmentos que debería ser sólidos son atravesables si el jugador tiene momentum suficiente.
La diferencia entre plataforma y abismo es subjetiva.

El jugador llegó al límite de lo que la realidad puede sostener. Más allá del Guardián-Cuervo,
nadie sabe qué hay — y los que llegaron no volvieron a contar nada coherente.

### Lo que hay del otro lado

El hielo del P5 es el final del primer bloque, y el Cuervo es su puerta. Lo que hay después no está en este doc —
ni en el canon actual. La torre tiene más pisos. Los que llegaron al 50+ cuentan cosas
contradictorias. Los que llegaron al 100, si existe, no volvieron (`_world_canon.md` §3).

---

## Tabla resumen — los 5 pisos de un vistazo

| Piso | Bioma | Cielo propio | Jefe | Nivel de realidad | Estado |
|------|-------|--------------|------|-------------------|--------|
| 1 | Pradera-caverna mineral (nombre «Erindar»: del agente, sin confirmar) | Techo de cristales + diamante | King Slime | Ancla familiar | Implementado |
| 2 | Bosque denso, mágico, con flora chilena y santuarios escondidos | Canopy sin techo visible | ⌛ (El Vigilante era boceto del agente) | Misterioso | Antesala construida |
| 3 | **Caverna amplia que se seca** | Techo de roca | ⌛ | Descenso real | Definido 2026-12-08 |
| 4 | El Desierto que **sube a montaña** («Al-Samum»: del agente) | Rojo de polvo / estrellas que se mueven | ⌛ (Rey Djinn era boceto del agente) | Lógica doblada | Biome de boceto, salida nueva |
| 5 | **Hielo, cripta nórdica, segunda ciudad** | Noche con aurora boreal | El Cuervo (jefe de rango) | Físicas alteradas | Definido 2026-12-08 |
| — | *Detrás del Cuervo (post-intro; «el Umbral» es nombre del agente)* | Negro absoluto + ojos | — | Ruptura total | Antiguo P5, ahora detrás del Cuervo |

**Forma del recorrido**: se baja tres pisos y se sube uno. El punto más bajo del juego es la arena de
P4; la cima es la nieve de P5. El Cuervo está arriba, no en el fondo.

---

## Notas de autoría

Este doc fue escrito en sesión Joan-Claude 2026-06-05 como captura de ideas desarrolladas en
conversación. Las descripciones de P2-P5 son especulativas — ninguna tiene geometría, código,
ni assets. Están acá para que cuando llegue el momento, haya un punto de partida coherente con
el tono, la ecología, y la progresión del gradiente de realidad ya acordados.

**Referencia de consistencia**: antes de implementar cualquier piso 2-5, releer:
- `_world_canon.md` §13 (nombres y conceptos base por piso)
- `_art_canon.md` §5 (params de lighting y paleta por piso)
- `_world_seeds_postalpha.md` (modelo macro de mundo + gaps abiertos)
- Este doc (bestiario + gradiente + costuras)

---

## Actualización 2026-12-08 (escalera nueva de Joan)

Joan redefinió la escalera de los cinco primeros pisos: P1 pradera, P2 bosque mágico con flora chilena,
P3 caverna que se seca, P4 desierto que sube a montaña, P5 hielo con cripta nórdica, segunda ciudad y el
Cuervo. Consecuencias en este doc:

- El boceto de **Jotunheim se mudó del P3 al P5** (es donde vive el hielo), y ahí se le agregaron la
  cripta y la segunda ciudad.
- El **P3 es nuevo**: la caverna que se seca. Bestiario y mecánica quedan ⌛.
- El **P4 conserva Al-Samum** pero su salida ya no es una línea de geometría: es la subida a la nieve.
- El **Umbral Fragmentado dejó de ser un piso**: es lo que hay detrás del Cuervo, el comienzo del
  post-intro.
- Los cinco pisos son el **calentamiento** (mecánicas y dinámicas); lo personalizado viene después.

Lo anterior sigue valiendo como material de autoría: no se borró nada, se redistribuyó.
