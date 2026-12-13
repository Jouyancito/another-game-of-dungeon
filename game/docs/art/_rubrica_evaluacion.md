# Rúbrica de evaluación de assets (v1)

Para qué: dar una **nota general** de un modelo sin volver al loop de «falta una versión más». La vara
la fijó Joan el 2026-12-08: **7**. El 8 se descartó por exigente: empuja a iterar sin fin.

Se puntúa con el ojo de Joan, mirando el render a la distancia de juego (no en zoom), y se anota el
número. Nada de "está bien" sin nota.

---

## 1. Las cinco dimensiones (1 a 7 cada una)

| # | Dimensión | Qué mide | 1 | 4 | 7 |
|---|---|---|---|---|---|
| D1 | Silueta | se reconoce qué es a 10 m, en negro puro | no se entiende | se entiende con esfuerzo | se entiende de un vistazo |
| D2 | Proporción | relación entre masas, contra el canon y la referencia | miente evidente | aceptable de frente | correcta en todas las vistas |
| D3 | Superficie | el material se lee como su material (piedra, tela, piel) | plástico o ruido | se lee de cerca | se lee de cerca y de lejos |
| D4 | Acabado | bordes, costuras, escalones de texel, piezas muertas | roto a la vista | se nota si se busca | limpio a la distancia de uso |
| D5 | Pertenencia | se ve que es de **ese** piso y **ese** clima, con su desgaste | podría ser de cualquier juego | encaja en el piso | encaja y cuenta algo del lugar |

D5 es la que se llena con el estudio de desgaste (`_estudio_desgaste_climas.md`): no se puntúa a ojo,
se compara contra los números del régimen.

---

## 2. Nota general

**Nota general = la dimensión más baja, no el promedio.** Un modelo con 7, 7, 7, 7 y 3 en silueta es un
3, porque la silueta es lo que el jugador ve primero. El promedio esconde justo lo que rompe.

Además: **no hay 7 con una dimensión en 3 o menos.** Es la regla que evita el «está casi».

## 3. Umbral y rondas

**Una sola vara: 7.** No hay una para el calentamiento y otra para el resto —Joan descartó el 8 por
exigente—. Lo que cambia entre tramos es cuántas rondas se permite antes de decidir:

| Tramo | Nota general mínima | Iteraciones máximas |
|---|---|---|
| Calentamiento (P1–P5, props y enemigos de paso) | **7** | 2 |
| Identidad: cripta del Cuervo, segunda ciudad, jefe, personaje jugable | **7** | 3 |

La columna de iteraciones es la parte que rompe el loop: **ronda 1, ronda 2, y a la tercera se decide
con lo que hay** — se aprueba, se aparca o se mata la pieza. No hay ronda 4 sin una decisión escrita
de Joan que diga por qué.

## 4. Cómo se usa en la práctica

1. Se renderiza la pieza con las vistas del preflight (frente, perfil, ¾, atrás, encuadre por bbox).
2. Se puntúan las cinco dimensiones con el número, no con adjetivos.
3. Se escribe la nota general y la ronda.
4. Si no alcanza: se anota **qué dimensión** lo hunde y **qué cambio concreto** la sube. Un cambio por
   ronda, no cinco.
5. A la ronda 3 se decide.

## 5. Lo que esta rúbrica NO hace

- No sustituye la mirada de Joan: la nota la pone él. El agente propone y justifica.
- No mide técnica por dentro (triángulos, UVs): eso son los gates M1–M16, que son otra cosa.
- No se aplica a la referencia ni a los escaneos: esos no se aprueban, se estudian.
