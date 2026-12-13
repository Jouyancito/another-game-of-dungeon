# Diseño de capas del mundo — los cinco primeros pisos

**Estado**: borrador de trabajo, 2026-12-10. Nada de acá es canon hasta que Joan lo apruebe.
**Para qué sirve**: fijar el orden en que se lee el mundo y qué capa se tabula y cuál se simula,
antes de escribir una línea de generación. Es el marco que pide
`agent-stack/hermes/encargos/investigacion_juego_mundos_con_logica.md` §1.

**Decisión de fondo**: se tabula, no se simula. Simular clima, erosión y sucesión ecológica cuesta
meses y es frágil; una tabla por piso cuesta una tarde y se lee. Lo único que corre como sistema es
el **motor de reglas + estado de mundo**, que es barato y sostiene todo lo demás.

---

## 1. Las seis capas y en qué orden se leen

Cada capa alimenta a la siguiente. Sin el orden, cada capa inventa los datos de la de abajo.

| # | Capa | Qué decide | Cómo se resuelve | Dónde vive |
|---|---|---|---|---|
| 1 | **Geología** | qué material hay bajo los pies y qué se puede formar encima | tabla por piso | este doc, §2 |
| 2 | **Agua** | dónde nace, por dónde baja y dónde se estanca | tabla por piso + campo de altura | §3.2 |
| 3 | **Clima** | cuánta agua entra y cuánta se va (ya está elegido por piso; lo que falta es la variación dentro del piso) | tabla + un gradiente | §3.3 |
| 4 | **Suelo y vida** | qué crece, con qué porte y en qué estado | tabla + los campos existentes (`_humidity_at`, `_shade_at`, sustrato) | §3.4 |
| 5 | **Fauna** | quién come a quién y dónde duerme | tabla de nichos (la cadena trófica del P1 ya existe) | §3.5 |
| 6 | **Cultura** | qué hizo la gente con todo lo anterior | tres niveles de mundo, no cinco | §4 |

**Regla de oro para las seis**: un elemento que no consume un campo de la capa de abajo es un
defecto, no una excepción. El verificador de `_ley_naturaleza.md` §8 ya cuenta con eso.

---

## 2. Capa 1 — Geología (la única que se escribe hoy)

La geología es la que más rinde por lo que cuesta: explica el agua, el suelo, el color y hasta el
desgaste de los props sin agregar un solo asset. Por eso se hace primero y se tabula entera antes de
tocar la capa 2.

### 2.1 La escalera de los cinco pisos

| Piso | Roca y sustrato | Rasgo que manda | Ancla real | Qué explica del piso | Qué prohíbe |
|---|---|---|---|---|---|
| **P1** pradera | roca granítica bajo terraza aluvial: limo y arcilla arriba, grava en los cauces | agua superficial que corre y se va | granito costero + depósitos aluviales de Chile central | los ríos y cascadas del P1, el suelo profundo donde agarra el pasto, la piedra que asoma en los cortes | cuevas grandes, arenas sueltas, sal |
| **P2** bosque | ceniza volcánica compactada (trumao) sobre andesita | retención de agua y acidez | bosque templado lluvioso del sur de Chile (Valdivia, Chiloé) | el suelo que no drena, el musgo por todas partes, la escala exagerada de los troncos | roca desnuda extensa, aridez |
| **P3** caverna que se seca | caliza karstificada | disolución: el agua se fue y dejó el hueco | karst de Última Esperanza, Magallanes | las galerías, las estalactitas, el cauce seco en el fondo, la costra que queda al evaporarse | suelo agrícola, madera viva en cantidad |
| **P4** desierto → montaña | abajo sal y arena de abanico aluvial; arriba andesita y basalto de estratovolcán | evaporación abajo, pendiente y frío arriba | Atacama y el ascenso a los Andes | la costra de sal, la arena que no retiene nada, la subida que cambia el material a mitad del piso | agua estancada, vegetación continua |
| **P5** hielo y nieve | granito pulido por glaciar y till | hielo que arrastra y pule | granito glaciar de Patagonia (Torres del Paine) | las formas redondeadas, los bloques erráticos, la nieve que tapa los bordes, la escala que se agranda | suelo blando, barro, calor |

**Lo que la escalera garantiza sin decirlo**: el agua baja. El P1 la entrega a los cauces, el P2 la
retiene, el P3 la muestra seca y el P4 la evapora. Cada piso puede leer el anterior por el agua, que
es exactamente lo que el canon pide con el gradiente de realidad.

### 2.2 La ficha tabulada (los campos que se llenan por piso)

Estos son los números que la capa 2 va a consumir. Se llenan una vez por piso y no se vuelven a
tocar. Los valores de la columna «propuesta» son un punto de partida para discutir, no medidas.

| Campo | Unidad | P1 | P2 | P3 | P4 | P5 |
|---|---|---|---|---|---|---|
| porosidad del sustrato | fracción 0–1 | 0,45 | 0,70 | 0,10 | 0,30 (arena) / 0,05 (roca) | 0,02 |
| retención de agua | fracción 0–1 | 0,40 | 0,80 | 0,10 | 0,05 | 0,00 |
| dureza para cavar | escala 1–5 | 2 | 1 | 4 | 3 → 5 | 5 |
| pendiente típica | grados | 5 | 12 | 25 (galerías) | 8 → 35 | 20 |
| cobertura de roca visible | % del suelo | 15 | 5 | 60 | 40 | 70 |
| color base del material | familia | pardo-verde | pardo oscuro | gris cal | ocre-blanco | gris azul |
| anclaje de raíces | escala 1–5 | 4 | 2 | 1 | 2 | 1 |

**Cómo se usa**: la capa 2 lee `porosidad` y `retención` para decidir dónde se estanca el agua; la
capa 4 lee `anclaje` para decidir qué porte de árbol cabe; la capa 6 lee `dureza` para decidir qué
puede construir la gente. Ninguna capa vuelve a preguntar de qué está hecho el piso.

### 2.3 Cómo se lee cada valor (sin imaginarse el número)

Un número de la ficha no se juzga como número: se juzga por lo que se ve en pantalla. Esta es la
traducción de cada campo a algo visible, y es la que hay que discutir.

| Campo | Qué se ve cuando el valor es bajo | Qué se ve cuando el valor es alto |
|---|---|---|
| porosidad | suelo firme, pisada seca, polvo fino | se hunde la pisada, marcas de barro, charcos pequeños |
| retención de agua | el agua se va, no queda nada | lámina quieta en los bajos, borde oscuro de humedad |
| dureza para cavar | madrigueras, raíces profundas, tierra removida | solo grietas y roca partida; nada escarba |
| pendiente típica | el horizonte queda plano, la cámara camina | desniveles, la cámara sube, se ve el borde del piso |
| cobertura de roca | el suelo tapa todo | piedra asomando en cada corte, el verde va en bolsas |
| color base | pardo y verde | gris azul o blanco |
| anclaje de raíces | árboles altos y derechos | árboles bajos, retorcidos, o nada |

**Ejemplo de cómo se discute**: «el P2 tiene retención 0,80» no dice nada; «en el P2 el agua se queda
quieta en los bajos y el borde del suelo se ve oscuro y húmedo» sí se puede aprobar o rechazar.

### 2.4 Lo que el P1 tiene que mostrar (croquis de Joan, 2026-12-10)

Cuando se le mostraron bocetos del P1 eligió el que se veía **natural, sin nada tocado por gente**, y
pidió agregarle lo que le faltaba. Esa lista es criterio, no gusto:

| Qué | Por qué |
|---|---|
| arroyos de agua clara, con piedra suave y orilla pisada | es la capa 2 funcionando sobre la geología del P1 |
| flores chicas y **dos o tres clases de pasto** | el pasto de un solo tono es un monocultivo, y eso es defecto (§4 de la ley de la naturaleza) |
| **senderos de animales** marcados en el pasto, entre las rocas | son las rutas del acto 1: las abre la fauna, no la gente |
| un bosque de pradera denso | tiene función: es donde se esconde el golem |
| **varios tipos de árbol en el mismo claro** | una pradera no tiene una sola especie: copas redondas, cónicas y por capas, troncos distintos. Los árboles clonados se ven de juego barato |
| **troncos irregulares y retorcidos**, con base ancha y alguna horquilla | el tronco del P1 lo eligió Joan mirando los bocetos: formas orgánicas, nunca dos iguales ni geométricas |
| **horizonte abierto, la pradera se ve al fondo** | el bosquecillo es un punto de la pradera, no un bosque cerrado: si no se ve el cielo y el pasto detrás, deja de ser P1 |
| **lomos y desniveles suaves** | dan terrenos distintos dentro del mismo piso sin cambiar de bioma |
| piedras grandes medio enterradas | dan escala y peso: son la materia de la que está hecho el golem |

**Regla que sale de esto**: en el acto 1 las rutas las abre la fauna. Un camino de piedra labrada en el
P1 no es un detalle de arte: es un prop del acto 2 apareciendo antes de tiempo.

#### Lectura de los cuatro candidatos (Joan, 2026-12-10 16:15)

De los cuatro bocetos de la noche anterior (A árbol colosal con arroyo, B interior del bosquecillo,
C pradera abierta con peñasco, D pradera con bosquecillo retorcido y arroyo) la base del P1 es **D**:
es la que se ve como pradera jugable, sin volverse tediosa. Lo demás que dijo, en sus palabras:

| Lo que dijo | Lo que decide |
|---|---|
| «C es una verdadera pradera, pero tener a alguien caminando todo eso… será para otro piso» | la extensión abierta de C no es el acto 1: el P1 se recorre, no se atraviesa |
| «el bosque de atrás parece infinito; en cambio un mini bosque te permite ver que hay más pradera» | el bosque del P1 tiene **borde visible**: mata la sensación de infinito y deja el horizonte abierto que ya pedía §2.4 |
| «estaría genial que se viera eso como fondo falso, que se va eliminando cuando te acercas a la muralla» | el paisaje lejano es un **telón**: se dibuja barato sobre una cáscara lejana y se desvanece al acercarse al límite del piso, que hasta entonces queda escondido |
| «el arroyo y el árbol que queda» (de D) | el arroyo y el árbol grande se quedan en la base |
| «en tema de estructuras de árboles, B sería ideal de un juego, se siente muy vivo» | los árboles se copian de la estructura de B (retorcidos, con horquillas), no de C |
| «D también da esa sensación de estar dentro de un mundo… lo que no pasa con el juego actualmente» | el criterio de aceptación es sensación de mundo, no cobertura de pasto: se mide mirando, no contando props |

**Regla que sale de esto**: la base del P1 es D, con los árboles de B y el bosque cerrado con borde a la
vista; lo que quede más allá del borde se resuelve con telón desvanecible, no modelando pradera.

---

## 3. Las otras cinco capas: qué van a tabular

Todavía no se escriben. Queda dicho el molde para que la próxima sesión no invente criterio.

### 3.2 Agua
Tabla por piso: dónde nace, por dónde baja, dónde se estanca, qué arrastra. Más un campo continuo de
altura, que ya existe en el terreno. **No** se simula el ciclo del agua: se dibuja su recorrido.

### 3.3 Clima
El clima entre pisos ya está elegido y no se discute. Lo que se tabula es la **variación dentro del
piso**: dos o tres zonas con nombre (soleada, umbría, de borde) y su efecto sobre humedad y luz.

### 3.4 Suelo y vida
El porte, el estado y la densidad de la vegetación salen de `humedad` × `sombra` × `sustrato`. Los
dos primeros campos ya existen en el código; el tercero es lo único nuevo que hay que agregar, y
sale de la tabla de §2.2.

### 3.5 Fauna
Una tabla de nichos por piso: qué come, quién lo come, dónde duerme, qué deja. El P1 ya está escrito
con 26 especies en `_cadena_trofica.md`; los otros pisos se copian de ese molde.

### 3.6 Cultura
Es la capa 6 y tiene su propia sección, porque no se tabula por piso sino por **nivel de mundo**.

---

## 4. La capa de cultura: tres actos, no cinco

Decidido por Joan el 2026-12-10. El mundo tiene tres **actos** y sube con el piso más profundo que
descubriste, no con el reloj. Después del tercero viene el **post-actos**, que es el estado
reconstruido (la ciudad que se rehace pasado el nivel 5). Los tres actos se ven sobre la geología de
cada piso, así que cuestan una capa de caminos y una lista de props, no un set de arte nuevo.

| Acto | Nombre | Costo de trabajo | Dentro de la torre | Fuera (la aldea) | Qué se ve de nuevo |
|---|---|---|---|---|---|
| 1 | nadie ha venido | **rápido** | rutas del terreno y de los mobs | aldea a la que «le llegó una torre» | nada construido; los props son naturales |
| 2 | llega gente | **medio** | caminos humanos directos, cuerdas, marcas de paso | la gente se entera y se muda buscando aventura | caminos, escaleras, faroles, basura de campamento |
| 3 | asentado | **complejo** | rutas señalizadas, puestos, reparaciones | la aldea pasa a asentamiento | muros, puentes, puertas, cultivo, ganado |
| post | reconstruida | fuera de la escalera | lo que quedó de la destrucción, reocupado | la ciudad se rehace | lo nuevo sobre lo viejo, sin horror |

**La escalera de trabajo es rápido, medio y complejo** (Joan, 2026-12-10): el acto 1 no agrega
geometría nueva, solo rutas; el 2 agrega caminos y props de paso; el 3 agrega construcción de verdad.
Sirve para decidir hasta dónde llegar según el tiempo que haya: el acto 1 se puede tener siempre, el
3 es un objetivo de producción, no un requisito para que el mundo funcione.

**Regla**: cada prop cultural declara en qué acto aparece y en cuál desaparece. Un prop que aparece
sin acto es un defecto, igual que un elemento sin campo en la §1.

---

## 5. Cualitativo para juzgar, cuantitativo donde se aprende

De acuerdo con que la experiencia del usuario se califica con palabras y no con un puntaje: «esta
cueva se siente sofocante» es una medida válida y un 7,3 no lo es.

Pero hay números que **dan satisfacción justamente porque el jugador los conoce**. No son métricas
de calidad: son información que el jugador puede aprender, comparar y usar.

| Número que sí vale | Por qué da satisfacción | Dónde se muestra |
|---|---|---|
| vida y daño | el jugador calcula si aguanta un golpe más | barra, número flotante |
| tiempo de crecimiento de una planta | permite planear la visita siguiente | calendario del juego |
| resistencias por material | conocer el material cambia la estrategia | ficha del objeto |
| peso y capacidad | obliga a elegir qué llevar | inventario |
| umbrales que se notan al cruzarlos | el jugador siente el cambio de estado | sonido, animación |

**La regla que separa unos de otros**: un número entra al juego solo si el jugador puede
**aprenderlo dentro del juego** y **usarlo para decidir algo**. Si no se puede aprender ni decide
nada, no se muestra: se siente.

---

## 6. Lo que se implementa sin esperar a las capas 3 a 6

Dos cosas son baratas y sostienen todo lo demás, así que van primero:

1. **Estado de mundo**: un entero por partida (1, 2 o 3) que ya cambia qué props y qué caminos
   aparecen. No necesita guardar nada más. Hoy `world_state` no aparece en ningún `.gd`: es una
   variable nueva y una consulta.
2. **Motor de reglas**: las tablas de §2.2 y §4 leídas como datos, no como código. Una tabla por
   piso, una tabla por nivel; el generador las consulta y no decide nada por su cuenta.

Nada de esto toca la colocación de props del P1, así que **no dispara la regeneración** de la
pradera: es la razón por la que se puede hacer ahora y los troncos muertos no.

---

## 7. Pendientes

1. Aprobar o corregir la tabla de geología (§2.1 y §2.2). Es lo único que bloquea la capa 2.
2. Decidir si la ficha de §2.2 se llena para los cinco pisos o solo para el P1 y el P2, que son los
   que existen en el mapa.
3. Elegir nombre para los tres actos; hoy son números.

---

## 8. Cómo mirar la tabla cuando los números no alcanzan

Un número no se juzga como número. Hay dos formas de verlo, en este orden:

### 8.1 La carta de sustratos (exacta, sale de la tabla)

    carta-sustratos            # escribe ~/.hermes/cache/scratch/carta_sustratos.png

Dibuja los cinco pisos con los mismos tres objetos sobre cinco suelos, y cada rasgo visible es un
campo de §2.2: el grano del suelo es la porosidad, la franja azul al fondo es la retención, los arcos
oscuros son las madrigueras donde la dureza deja cavar, la inclinación es la pendiente, las piedras
grises son la cobertura de roca y la altura y rectitud de los árboles es el anclaje. **La lámina se
genera leyendo la tabla**: si un valor cambia, la lámina cambia sola.

Sirve para decidir los valores, no el arte. Lo que se aprueba o rechaza acá es la relación entre
pisos: «el P2 tiene que verse claramente más empapado que el P1», «el P5 no debe verse blando».

### 8.2 El boceto de ambiente (para el clima del piso, no para los valores)

Para juzgar cómo se siente un piso hace falta una imagen de ambiente, y ahí un generador de imágenes
sirve como primer borrador. No reemplaza la carta: sirve para decir sí o no a un clima visual.

Prompt base, con los cinco paneles:

> Design reference sheet, five panels side by side, identical camera and lighting: a low side-on
> cross-section of ground with three objects on top — one grey rock, one dead tree trunk, one small
> green sprout. Toon shaded, three flat cel bands, muted natural palette, no text, no characters,
> no logos. Panel 1 grassland floor: firm silt and gravel soil, sparse grass, a narrow stream on the
> right, granite boulders in the cut, tall straight trees behind. Panel 2 wet forest: dark volcanic
> ash soil, very high water table with standing water in the hollows, thick moss, huge fallen logs,
> low light. Panel 3 dry limestone cave: grey grooved limestone, dry water channel with pale crust,
> no soil, stalactites overhead. Panel 4 desert to mountain: white salt crust on sand at the bottom,
> then scree, then dark volcanic rock rising, bleached wood, dust haze. Panel 5 glacier: polished
> blue-grey granite, snow patches, rounded boulders, cold light, everything slightly oversized.
> Style: concept art for a stylized dungeon crawler, readable shapes, 16:9.

Reglas del prompt: misma cámara y misma luz en los cinco paneles (si cambia la cámara, no se pueden
comparar), tres objetos iguales, sin personajes y sin texto. Pedir un panel por piso es mejor que
pedir los cinco juntos si el generador pierde el estilo; en ese caso se corre el mismo prompt cinco
veces cambiando sólo la descripción del panel.

**Lo que el boceto no decide**: ni un valor de la tabla, ni el arte final. Decide el clima: si el P3
se siente seco y viejo, si el P5 se siente grande y frío.

---

## 9. Minibosses: muerte permanente, sala de recuerdos y pesadilla

Idea de Joan (2026-12-10), con el criterio de que el mundo no se vuelva un menú.

**El par que la hace funcionar**: el miniboss **muere de verdad** en el mundo —deja una marca, un
punto, algo que quedó— y para volver a pelear existe un lugar, la **sala de recuerdos**, donde la
pelea se revive. Sin la muerte permanente, la sala es un menú; sin la sala, el amigo que entra a tu
mundo no puede ver la pelea.

| Pieza | Qué es | Por qué |
|---|---|---|
| muerte permanente | el miniboss no reaparece solo; deja una marca en el mundo | el mundo recuerda lo que hiciste, que es el tono del juego |
| sala de recuerdos | un lugar del mundo (no un menú) donde se revive una pelea ya ganada | deja repetir la experiencia sin repetir la torre |
| tercera vez = pesadilla | al tercer triunfo la pelea cambia de versión | da razón para volver, sin contenido nuevo |

**Condiciones para que no se rompa**:

1. **La pesadilla tiene que cambiar una regla, no el color.** Cambiar la paleta es sumar arte; cambiar
   una regla del encuentro (el agua sube, el bosque arde, la luz se va) es una fila en la tabla y se
   siente distinto. Si solo cambia el estilo visual, no se justifica.
2. **Entrar cuesta algo.** Si la sala es gratis, el botín se farmea y la economía del juego se cae. El
   costo puede ser un recurso del piso, así el jugador elige qué recuerdo vale la pena.
3. **La pesadilla tiene algo único.** Un objeto o una marca que solo sale ahí, o nadie la juega tres
   veces por gusto.
4. **Es diegética.** Se descubre caminando, no aparece en un menú desde la aldea.

**Ejemplo acordado — el golem del P1** (Joan, 2026-12-10): el golem del bosquecillo **es** el miniboss
del piso. En su versión normal pelea solo y el claro es refugio. En la pesadilla **las piedras del
claro se levantan como golems chicos**: los mismos props de roca que ya están colocados pasan a ser
puntos de aparición.

Lo que eso cambia no es el color: es el estilo de juego. El escenario deja de ser refugio y se vuelve
la amenaza, el jugador tiene que pelear lejos de las rocas y el mismo claro se juega distinto. Cuesta
una fila en la tabla —qué props son puntos de aparición y en qué radio— y no un asset nuevo.

**Condición de legibilidad**: si las piedras despiertan, tienen que avisar antes (un temblor, un crujido,
medio segundo). Sin aviso no es difícil, es injusto.

**Lo que resuelve de paso**: el amigo que entra a un mundo en acto 2 puede pelear el miniboss del acto
1 en la sala, sin bajar la torre otra vez. Eso es lo que hace que el acto del mundo no sea una barrera
para jugar en grupo.
