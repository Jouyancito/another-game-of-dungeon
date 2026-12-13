# Cadena trófica del piso 1 — quién come a quién, dónde vive y qué deja

Pedido de Joan (2026-12-08): una naturaleza completa, con cadena trófica y todo. No un catálogo de
bichos: las correlaciones. Cada criatura tiene qué come, quién la come, dónde duerme, cómo se mueve y
qué deja en el mundo — y **cada cosa que deja es un prop que el jugador ve**.

Se apoya en `_ley_naturaleza.md` (los motores: agua, sombra, sustrato, pendiente, viento, tiempo) y en
`ambient_fauna.md` (las tres criaturas decorativas que ya existen). Las especies son las que ya están
en `scenes/enemy/` y `scenes/fauna/`: no se inventan bichos nuevos para llenar la tabla.

---

## 1. Los cuatro niveles (y el que limpia)

| Nivel | Quién | Qué hace en el mundo |
|---|---|---|
| **Productores** | pasto, arbustos, hongos, árboles | convierten agua y luz en comida; su variedad sale de humedad y sombra |
| **Herbívoros** | conejo, cabra, jabalí, ratón, mariposa, abeja/avispa | comen plantas; dejan senderos, mordiscos, madrigueras |
| **Meso-depredadores** | zorro, halcón, serpiente, araña, búho/polilla | comen herbívoros e insectos; dejan nidos, telarañas, huesos |
| **Depredador tope** | lobo (manada), bandidos (humanos) | comen todo lo anterior; dejan osamentas, marcas, campamentos |
| **Descomponedores** | gusanos, escarabajos, hongos, **slime** | comen lo muerto; dejan madera podrida, tierra removida, rastro |

La regla que ordena todo: **cada nivel necesita al de abajo para existir y al de arriba para no
llenarlo todo.** Si un piso tiene lobos, tiene que tener algo que los alimente; si tiene conejos y
ningún depredador, el piso se lee como zoo.

---

## 2. La tabla

Estado: **impl** = ya existe el script · **doc** = está en el canon pero sin nicho escrito · **falta** =
no existe y el piso lo pide.

| Especie | Come | La come | Dónde vive / duerme | Cómo se mueve | Qué deja (prop) | Estado |
|---|---|---|---|---|---|---|
| **Pasto** | agua y luz | conejos, cabras, jabalíes | donde hay suelo y sol | — | variedad: alto y seco sin dosel, bajo y verde bajo dosel, juncos en la orilla | impl (`_scatter_clumps`) |
| **Arbustos / árboles** | agua y suelo | nada (refugio) | orillas y zonas con dosel | — | sombra: esa sombra es el motor de todo lo de abajo | impl |
| **Hongos** | madera muerta, materia en descomposición | nadie | bajo dosel, sobre tronco caído | — | setas, micelio, madera blanda | impl (`_scatter_understory_mushrooms`) |
| **Conejo** | pasto y brotes | lobo, zorro, halcón, serpiente | **madriguera** en suelo blando, cerca de pasto corto | saltos cortos con pausa de congelamiento; huye del jugador | **agujero de madriguera**, sendero de pasto aplastado, excremento | impl (ambient) |
| **Ratón** | semillas, granos, restos | halcón, zorro, serpiente, araña | grietas, huecos de raíz, bajo piedra | carreras cortas pegadas al borde | agujero chico, restos royidos | impl (`rat`) |
| **Cabra** | pasto duro y matorral | lobo, bandidos | repisas y roca; sube pendiente | trepa, se para en roca | sendero en pendiente, marcas de dientes en arbusto | impl (`goat`) |
| **Jabalí** | raíces, tubérculos, hongos | lobo (manada), bandidos | matorral denso; **hocica** el suelo | embiste en línea | **tierra removida** en parche, raíces al aire | impl (`jabali`) |
| **Mariposa** | néctar | pájaro, araña (tela alta) | aire bajo, entre flores | errático, 0.5–2.5 m | nada (es la señal de que hay flores) | impl (ambient) |
| **Abeja / avispa** | néctar, otros insectos | pájaro, araña | **panal / avispero** colgado o en hueco | vuelo directo, recto | **panal**, enjambre, miel si se rompe | impl (`wasp`) |
| **Pájaro** | insectos, semillas | halcón, gato montés | **nido** en rama alta | vuelo en arco, se posa | nido, plumas, canto | impl (ambient + `bird`) |
| **Colibrí** | néctar | halcón, araña | nido mínimo en rama fina | vuelo suspendido, vibra en el aire | nido de liquen, flores marcadas | **falta** |
| **Halcón** | ratones, conejos chicos, pájaros | nadie (tope aéreo) | **nido** en risco o árbol alto, mira desde arriba | planeo, picada vertical | nido grande, huesos y plumas bajo el posadero | impl (`hawk`) |
| **Serpiente** | ratones, huevos, crías | halcón, jabalí, bandidos | bajo piedra, en madriguera abandonada | repta pegado al suelo, emboscada | **muda de piel**, huella ondulada en polvo | impl (`snake`) |
| **Araña** | insectos | pájaro, avispa | **telaraña** entre dos anclas (rama, roca, poste) | quieta en el centro; se mueve por el hilo | **telaraña**, saco de huevos, presas envueltas | impl (`spider`) |
| **Zorro** | conejos, ratones, pájaros, huevos | lobo, bandidos | **madriguera** en pendiente, con más de una salida | trote bajo, se detiene y escucha | madriguera con dos bocas, plumas en la entrada | impl (`fox`) |
| **Lobo** | jabalí, cabra, conejo, zorro | nadie (tope) | **guarida** en roca o raíz grande; duerme en grupo | manada: uno abre, otros cortan; aúlla para reunir | **osamenta**, huellas en barro, aullido nocturno | impl (`wolf`) |
| **Búho / polilla gigante** | insectos, ratones (búho) | halcón | hueco de árbol, rama alta | vuelo silencioso | plumas, egagrópila (bola de huesos) | impl (`giant_moth`) |
| **Rana** | insectos | serpiente, pájaro, araña | **charco**, borde de cauce, lugar húmedo | salto corto | huevos en el agua, borde húmedo marcado | impl (`frog`) |
| **Gusano / escarabajo** | tierra, madera muerta | pájaro, rana, araña | bajo tierra, dentro del tronco | arrastre lento | **tierra removida**, madera con agujeros, cáscara | falta |
| **Slime** | **magia** (no come nada material) | nadie | donde hay presencia mágica: cristales, el diamante, jugadores | se desliza y se comprime; se orienta hacia la magia | nada: no ensucia ni transforma el entorno | impl (`slime`) |

---

## 3. Lo que esto produce (y por qué es multiplicar)

La columna «qué deja» **es la lista de props del piso**, y sale sola de la fauna:

- madrigueras (conejo, zorro) → agujeros en pendiente y en suelo blando
- nidos (pájaro, halcón, colibrí) → rama alta, risco
- telarañas (araña) → pares de anclas: dos ramas, rama y roca, poste y muro
- panal (avispa) → colgado bajo rama o en hueco
- osamentas (lobo) → huesos limpios, no un cadáver completo
- tierra removida (jabalí) → parche de suelo volteado, raíces al aire
- muda de piel (serpiente) → piel entera y seca, enganchada en una piedra
- egagrópila (búho) → bola de huesos y pelo bajo el posadero

Ocho props nuevos, ninguno modelado a mano por capricho: cada uno existe porque un animal lo deja.
Y ninguno necesita código propio: son objetos de escena colocados donde el animal vive.

---

## 4. Las reglas que se pueden verificar

1. **Ningún depredador sin presa.** Si hay lobos en una zona, esa zona tiene jabalíes, cabras o conejos
   a distancia de caza.
2. **Ningún refugio sin dueño.** Un agujero en el suelo es de alguien: conejo, zorro o serpiente.
3. **Ningún prop de fauna sin distancia de uso.** Un nido a la altura del jugador está mal: los nidos
   están arriba, las madrigueras abajo, las telarañas entre dos anclas.
4. **Ningún monocultivo.** El pasto cambia con la humedad y el dosel (ya está: `_dryness_at` y
   `_humidity_at`); si una zona tiene una sola variante, es un error de dispersión, no una decisión.
5. **Ninguna especie sin señal.** Si algo vive ahí, deja algo. Bicho sin rastro es bicho pegado con
   cinta.

---


### El slime es la excepción, y la excepción tiene su propia regla

Decisión de Joan (2026-12-08): el slime **es una criatura mágica que existe por presencia mágica**. No
come, no descompone, no afecta al entorno: está porque hay magia. Se vuelve agresivo cuando lo atacan o
cuando ve jugadores, **porque los jugadores también tienen magia**. Y se siente atraído por la magia —le
gusta—, lo que lo vuelve un habitante que se puede usar como señal: donde hay slimes, hay algo mágico
cerca.

Consecuencias que se pueden usar sin inventar nada:

- **Es el único bicho que no necesita cadena trófica**, y por eso no rompe la regla: la regla dice que
  todo lo natural tiene causa; el slime no es natural.
- **Explica que aparezca en todos los pisos** sin justificar fauna nueva en cada uno: es el mismo
  habitante, más fuerte donde hay más magia.
- **Sirve de brújula**: si el jugador aprende que los slimes se juntan cerca de la magia, el slime pasa
  de enemigo a pista.
- **La atracción es bidireccional**: un mago o un hechizo lo llama. Eso ya es una mecánica, no una
  descripción.

## 5. Lo que falta decidir (es de Joan)

- **El slime ya está resuelto**: ver arriba. No es un hueco de la cadena, es la excepción mágica.
- **Colibrí, gusano y escarabajo no existen.** El colibrí es el que más aporta en un bosque húmedo:
  es la prueba visual de que hay flores y de que hay néctar, o sea que el piso tiene productores
  funcionando.
- **El sapo/rana** ya existe como `frog`: si hay ranas, hay charco permanente, y eso es un prop de agua
  que hoy no está en la lista.
