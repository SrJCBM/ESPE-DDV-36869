---
tags:
  - iteración
---

# Iteración 10 · Gabinete, rutas y economía

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Cierre de I9](ITERACION_09.md) · [Guion maestro](Diseno/GUION_PROLOGO_Y_DIALOGOS.md)

**Estado de entrega.** Cierre de implementación del 16 de diciembre de 2026. I10 reúne el guion jugable v6.1, los modos Visual Novel y Casual, Vera y el Final D. La entrega integra el arte publicado en `f6f53a7`, la presentación del encargo en `2655f27` y la figura cenital del Gabinete. Las pruebas con jugadores y DualSense quedan en [I11](ITERACION_11.md).

## Entregas

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I10-01 | La Restauradora en el Gabinete | Integrado en Godot | `restauradora.tres`: presentación una vez por intento, saludos al azar sin repetir y tres preguntas, una por sello y nunca dos a la vez. La placa pasa a «Vera» tras la tercera. La vitrina habla con su voz por momento (`restauradora_tienda.tres`), y el taller rechaza retirar o ajustar la Máscara de Ignacio sin cobrar ni contar transacción. Seis retratos WebP con alfa integrados en conversación y Vitrina. Figura cenital con alfa integrada detrás del mostrador actual. La sala, la Vitrina y el inventario usan «Gabinete» como nombre. La carga de la figura y el punto de interacción se comprobaron en Godot con capturas a 1024 × 576 y 1280 × 720 (`juego/exportaciones/qa/i10_vera/`). GUT 581/581 tras integrar la figura y 38/38 en Vitrina, guion jugable y Final D tras ajustar el nombre. Pendientes el foco al reabrir la Vitrina con DualSense y la prueba manual. |
| I10-02 | Final D · Escape con La Restauradora | Integrado en Godot | `final_d.tres` contiene la charla de confianza, la elección, el rechazo con «todas», la cocina y el cierre. Las condiciones son las del guion v6.1: tres preguntas, `transacciones>=3`, sombra menor que 2 al reproducir la charla y tras M4, tres sellos y «propias» o «ninguna». La charla suena al entrar en el Gabinete, una vez por intento, y «Todavía no.» no cierra la opción. El cierre usa `final_id` `d`, con sello y resumen propios y el sonido «gaviotas». El portón sigue llevando a A. La cocina de servicio y la CG de la salida están vinculadas en la cinemática. Pendientes las pruebas manuales de A a D. La miniatura queda para una futura galería de finales. |
| I10-03 | Economía de fichas, servicios y reliquias | Simulada | Línea base de I9 y cuatro variantes con 1.000 semillas por política. Precios y premios de producción por ahora en los valores de I9. Pendiente una partida real para valorar las compras. |
| I10-04 | Glosario breve y palabras clave | Implementada | Siete términos accesibles desde El libro de la casa y Cómo jugar. Rótulos dorados en Vitrina y Recompensa. 14 capturas verificadas a 1024 × 576 con texto al 100 % y al 140 %. Pendiente repetir la navegación con DualSense físico. |
| I10-05 | Continuidad del guion | Integrado en Godot | M1 forzada al tomar asiento sin la pregunta: página de Ignacio, luego M1 y luego el reparto; no se repite y sobrevive al guardado. M3 con tres inicios. También: la explicación de M2 y la Coleccionista con doce campanadas, las décadas de «No toco nada», Corvera, Leonor (Recaudador y E3), el farolero ignorado en E4 y 13 reacciones nuevas. Pendiente la revisión en partida con mando. |
| I10-06 | Prólogo al iniciar Nueva partida | Corregido | Causa: pausar durante el prólogo (o cualquier escena) y elegir «Volver al inicio» dejaba la cinemática abierta bajo el menú; al firmar, `reproducir_cinematica` la encontraba activa y no empezaba el prólogo nuevo, y el jugador seguía en la línea abandonada (`p0a_4`). Ahora `volver_al_inicio()` e `iniciar_prologo()` la interrumpen sin ejecutar su continuación. `tests/test_inicio_i10.gd` cubre sin guardado, con guardado, tras «Saltar leído», tras «Saltar escena», Continuar, Nuevo intento y Revivir el camino. Pendiente repetirlo en la ventana con DualSense. |
| I10-07 | Firma personalizada incompleta | Corregido | Con un solo campo no se abre la confirmación: el rótulo pide «Escribe nombre y apellido, o deja ambos en blanco.» y el foco va al campo vacío. Ambos vacíos firman con la firma completa guardada o Klein Moretti. `tests/test_inicio_i10.gd` cubre nombre solo, apellido solo, ambos, ambos vacíos, restaurar y cancelar. Capturas `qa_i10_firma.gd` a 1024 × 576 al 100 % y al 140 %. |
| I10-08 | Experiencias Visual Novel y Casual | Implementada | Selector antes de la firma. Casual abrevia prólogo, primera recepción, presentación del Custodio e interludios E1–E5. El modo se conserva en el guardado y los reintentos. Pendiente repetir la prueba con un jugador nuevo. |
| I10-09 | Orientación y primera mesa | Implementada | Ambos modos muestran el siguiente paso y marcan su posición en la sala. El Custodio muestra la meta, el umbral y el coste de iniciar mano antes de jugar. La explicación cambia al decidir y al resolver. Pendiente repetir el recorrido con DualSense físico y observar comprensión en una partida real. **Ventana de reglas del Custodio:** la primera vez que el jugador se sienta ante el Custodio (marca del perfil, también tras perder y reintentar; «Repetir los consejos» la reinicia), antes de iniciar la mano, «Escucha antes de la primera mano, relojero.» resume Objetivo, Tu turno y Los cuatro palos con las cifras de la regla, recuerda que las reglas están en Cómo jugar y cierra con «Entendido» (u ○/Esc), que devuelve el foco a «Iniciar mano». Igual en Visual Novel y Casual; no reaparece en las manos siguientes, en otro asiento ni en otro intento, ni si la mano ya empezó. `tests/test_reglas_custodio_i10.gd` y capturas `qa_i10_reglas.gd` a 1024 × 576 al 100 % y al 140 %. |
| I10-10 | Respuesta del Gabinete | Cerrada | Cada operación completada muestra la línea de la Restauradora, el cambio, el coste y el saldo en dos renglones. En la primera pregunta (`restauradora.tres`), la línea `pregunta_1_encargo` presenta el encargo de tres tratos entre la vitrina y los arreglos de baraja antes de fijar `historia:restauradora.plan`, y el mostrador sigue mostrando «Encargo de la Restauradora» (y, tras la tercera pregunta, «de Vera») · `n/3 transacciones`, conservando las tres transacciones completadas (`transacciones>=3`) como condición del Final D. Cubiertos el saldo insuficiente y el rechazo de la Máscara de Ignacio, que ni cobran ni cuentan. Verificado con GUT (581/581) y capturas a 1024 × 576 al 100 % y al 140 % con los retratos de Vera (`f6f53a7`). Pendiente solo la pasada manual con DualSense. |

## I10-01 · La Restauradora

Atiende el Gabinete y su taller de empeños, donde repara Máscaras y naipes con tijeras y cera y presta servicios de baraja. Es joven, observadora y expresiva. Se entusiasma con su oficio y tiene un humor irreverente que contrasta con lo macabro de las reparaciones. Leonor conserva su papel en el vestíbulo y el clímax de E3–M4.

**Arte integrado.** Cabello largo y liso, rubio miel con puntas carmesí, ojos rubí, pecas, aros dorados y cinta negra con una perla de porcelana. Silueta femenina con blusa victoriana entallada y delantal ceñido. Las seis expresiones siguen el acabado semirrealista del retrato de Klein. [Lote de arte de I10](Diseno/ILUSTRACIONES_PENDIENTES.md#lote-6--guion-v6-i10).

**Verificación del arte (I10-01 e I10-02).** Godot 4.7.2 importó los seis retratos de 900 × 1200 con alfa y las dos ilustraciones de 1920 × 1080. Pasaron 38/38 pruebas de Final D, guion jugable y Vitrina, con 298 aserciones. Las pruebas manuales y la integración a `main` quedan pendientes.

### Borradores iniciales de arte para I10-01 e I10-02

- **Retrato neutral.** Retrato de medio cuerpo en tres cuartos de La Restauradora, joven adulta de ojos rubí, cabello largo rubio miel con puntas teñidas de carmesí, aros pequeños dorados, cinta negra con una sola perla de porcelana. Chaqueta victoriana de taller verde abisal, costuras y herrajes de bronce, puños con trazas de cera. Mirada atenta, sonrisa apenas insinuada, manos relajadas. Pintura digital de novela visual gótica, iluminación cálida de banco de trabajo desde la izquierda, modelado mate, silueta limpia, fondo transparente, formato vertical y espacio sobre el cabello. Sin texto.
- **Retrato entusiasta.** Usar el retrato neutral como referencia de identidad, encuadre, escala, ropa, peinado e iluminación. Levanta una ceja y sonríe abiertamente mientras muestra un naipe reparado entre dos dedos, como quien acaba de resolver algo difícil. Gesto vivo, manos bajo la línea del mentón, mismo fondo transparente. Sin texto.
- **Retrato serio.** Partir del mismo retrato neutral. Sonrisa ausente, mirada directa y mandíbula firme. Baja el naipe y vuelve apenas el torso como si hubiera oído pasos tras la puerta. Conservar proporciones, silueta, ropa, luz y transparencia. Sin texto.
- **CG del Final D.** Ilustración horizontal 16:9 para NVL. La Restauradora, con el mismo diseño de los retratos, empuja hacia afuera la puerta de servicio del Gabinete. Klein Moretti la sigue con la invitación doblada. Quedan atrás la cera, un naipe en reparación y el latón del taller. Al fondo entra luz fría de amanecer entre adoquines húmedos. Colocar a ambos hacia el tercio derecho y reservar la izquierda con valores oscuros y poco detalle para el texto NVL. Composición con margen para paneo suave, acabado pictórico gótico, sin texto ni interfaz.

## I10-02 · Final D

- **Confianza.** Completar las tres preguntas progresivas del taller y tres transacciones de reliquias o servicios de baraja. El guion puede consultar `transacciones>=3`. `CampanaCasino` contabiliza compras y servicios exitosos y restaura el dato con la partida. Las partidas anteriores a I10 parten de cero. Revisar el acceso a la conversación tras vencer a la Coleccionista o, si aún está pendiente, tras vencer al Dueño.
- **Sombra.** Evaluar `moral.sombra < 2` después de aplicar la decisión de M4. Verificar que 1 permite optar por la ruta y 2 la bloquea si se cumplen las demás condiciones.
- **Elección.** Tras vencer al Dueño y elegir «Recupero solo mis años» o «No toco nada» en M4, el jugador debe volver al Gabinete para recibir la oferta de la salida de servicio cuando cumpla los requisitos. «Me las llevo todas» bloquea D incluso si la sombra queda en 1. El portón lleva a A y «Tomaré su lugar» lleva a B. La salida de servicio abre la escena NVL y el cierre con el sello D.

## I10-03 · Economía

Primero medir la versión de I9. Comparar fichas base por sello, un bono por campanadas sobrantes o por Punto exacto y una rebaja de los servicios Retirar, +1 y −1. Probar cada cambio por separado antes de combinarlos. Medir Corona sola, Sello solo y ambos para decidir si ajustar su precio o efecto. Revisar a la Coleccionista y al Dueño después de medir estos cambios de tienda.

Usar `tests/sim_campana.gd` con semillas y políticas comparables. Si la política vigente omite los servicios, añadir un escenario que los use para medirlos. Usar el 35 % del Dueño sin compras como [referencia histórica de I8](ITERACION_08.md#avance-del-3-de-diciembre). El 87 % citado corresponde a [la combinación histórica de Lente inicial, Corona y Sello en I7](ITERACION_07.md#línea-base-de-simulación-i7-01-29-de-noviembre-de-2026), con margen 6. Medir de nuevo ambas referencias sobre la base de I10.

Comprobar si es viable realizar tres transacciones antes de la salida D con compras y servicios útiles, y comparar el efecto de poder adquirir tres o cuatro cosas. En partida, observar si el saldo permite elegir entre opciones que el jugador usaría por su valor en la campaña.

### Simulación sobre la línea base de I9

En Godot 4.7.2, 1.000 semillas por política, margen 6, sin cartas de recompensa ni decisiones morales. `--grupo=i10 --semillas=1000 --margen=6 --detalle` compara las mismas semillas. La política «Servicios» intenta Retirar, +1 y −1 una vez por intento. La política mixta prioriza Corona y Sello y luego aplica los mismos servicios. Las tasas del Dueño se calculan entre quienes llegan a su mesa. La tasa de campaña usa las 1.000 semillas.

| Variante | Tres transacciones antes del Dueño, solo servicios | Tres transacciones antes del Dueño, combo y servicios | Dueño sin compras | Dueño con combo solo | Dueño con combo y servicios | Campaña con combo y servicios |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Base I9 | 700/700 | 845/845 | 35 % | 79 % | 85 % | 72 % |
| `--extra-sello=2` | 730/730 | 810/810 | 35 % | 79 % | 85 % | 69 % |
| `--extra-campanada=1` | 730/730 | 815/815 | 35 % | 79 % | 86 % | 70 % |
| `--extra-exacto=2` | 701/701 | 807/807 | 35 % | 79 % | 85 % | 69 % |
| Servicios a 3/4/4, antes 4/5/5 | 737/737 | 839/839 | 35 % | 79 % | 85 % | 72 % |

Para reproducir el descuento, añadir `--cambio=objeto.eliminar.precio=3 --cambio=objeto.subir.precio=4 --cambio=objeto.bajar.precio=4` a la corrida base.

Con solo servicios, las 887 semillas que superaron al Custodio compraron los tres en la primera visita incluso con los precios de I9. Sin compras, los saldos medios al ganar las cuatro mesas fueron 23,1 / 34,7 / 47,6 / 66,3 fichas. Corona sola y Sello solo dejaron al Dueño en 73 % y 42 % respectivamente. Con Lente inicial más Corona y Sello, ganó el 79 % contra el Dueño y el 68 % de campañas, frente al 87 % de campañas de la muestra histórica de I7.

**Decisión de esta pasada.** Mantener los valores actuales en el juego. El requisito de D es viable en la simulación sin aumentar ingresos. Si una partida real confirma que las compras de baraja siguen poco atractivas, la rebaja a 3/4/4 es la primera candidata. En la simulación deja más saldo para el Recaudador y conserva el porcentaje redondeado de victorias con la política mixta. Esa política ya llega casi siempre más allá de la Coleccionista con la base de I9, así que cualquier ajuste del combo merece su propia comparación. La simulación no mide qué compras elegiría un jugador.

## I10-04 e I10-05 · Glosario y guion

- **I10-04.** Definir Umbral, Campanada, Máscara, Garantía, Comisión, Pasiva y Consumible. Destacar las palabras clave en oro en Vitrina y Recompensa.
- **I10-05.** Hacer obligatorio M1 sin depender de la pregunta sobre la Garantía del Recaudador y ajustar la entrada a M3 según la conversación previa sobre la Vitrina. Explicar la campanada adicional de M2 en la Coleccionista y el paso de décadas en «No toco nada» de M4. Mencionar Corvera en el prólogo, introducir a Leonor antes de E3, ajustar la línea del Farolero en `E4 alba` si fue ignorado y añadir reacciones de crupieres a las reliquias y a la Lente.

## Verificación de entrega

**Integración de I10 (`13f8a0d`).** Godot 4.7.2, GUT 581/581 en 55 scripts con 5.576 aserciones. La revisión incluye la presentación del encargo de Vera en `2655f27` y la figura cenital del Gabinete. Los resultados de las pruebas manuales se registrarán en [I11](ITERACION_11.md).

Ejecutar las pruebas GUT de cada frente durante el desarrollo y la suite completa antes de integrar. Ampliar la suite donde cambien las reglas de acceso, las rutas o el guardado. Registrar por ID la revisión probada, los resultados GUT y de simulación y la evidencia visual o de mando que corresponda.

**I10-06 e I10-07 (`fb95120`).** GUT 543/543 en 52 scripts, con 5.194 aserciones. `tests/test_inicio_i10.gd` cubre el arranque con y sin guardado, tras «Saltar leído» y «Saltar escena», Continuar, Nuevo intento, Revivir el camino y los casos de la firma. Capturas en `juego/exportaciones/qa/i10_firma/` (`qa_i10_firma.gd`): nombre solo, apellido solo y confirmación con ambos, a 1024 × 576 al 100 % y al 140 %. Pendiente la prueba de Julio con DualSense.

**I10-09 · Ventana de reglas del Custodio (`c0979ae`).** GUT 549/549 en 53 scripts, con 5.229 aserciones; `tests/test_reglas_custodio_i10.gd` aporta 6 pruebas. Capturas en `juego/exportaciones/qa/i10_reglas/` (`qa_i10_reglas.gd`): ventana en Visual Novel y Casual y foco en «Iniciar mano» tras «Entendido», a 1024 × 576 al 100 % y al 140 %. El recordatorio de Cómo jugar se queda dentro de la ventana, porque el botón ya está visible en la mesa.

**Acabado I10-09.** La marca pasó de la partida (`historia["reglas.custodio"]`) al progreso del perfil (`AjustesJuego.reglas_custodio_vistas()`): la ventana sale solo la primera vez que el jugador se sienta ante el Custodio, también tras perder y reintentar o al abrir el juego de nuevo. Opciones › «Repetir los consejos» la reinicia. GUT 550/550 en 53 scripts, con 5.235 aserciones; las 7 pruebas de `test_reglas_custodio_i10.gd` incluyen el reintento y «Repetir los consejos». Capturas de `qa_i10_reglas.gd` regeneradas. Pendiente la prueba manual con DualSense.

**I10-01 e I10-05 · Guion jugable.** GUT 570/570 en 54 scripts, con 5.430 aserciones; `tests/test_guion_jugable_i10.gd` aporta 20 pruebas. Cubren la presentación y los saludos, una pregunta por sello, la placa «Vera», el paso del taller a la vitrina y la voz por momento. También cubren la Máscara de Ignacio bloqueada (incluidas las partidas anteriores sin identidad anotada y el guardado), que sin fichas no hay transacción, M1 forzada de punta a punta, que M1 no se repite y los tres inicios de M3. Las siete pruebas antiguas que se sentaban ante el Recaudador sin M1 ahora la dan por decidida, y la campaña completa de `test_casino.gd` recorre la página y M1. Además, el bocadillo del crupier cuenta el interlineado: la nueva línea de la Coleccionista ocupa tres renglones y antes perdía el último. Los scripts de captura `qa_*` que se sientan ante el Recaudador no se han regenerado. Las pruebas manuales con DualSense pasan a [I11](ITERACION_11.md).

**I10-02 e I10-10 · Final D y encargo.** GUT 581/581 en 55 scripts, con 5.552 aserciones; `tests/test_final_d_i10.gd` aporta 11 pruebas. Cubren las condiciones de la charla, que solo cuentan las operaciones completadas y que el contador sobrevive al guardado. También cubren la elección según las fichas y la sombra (1 permite, 2 bloquea), el rechazo con «todas» (una vez, también sin charla previa), la charla al entrar en el Gabinete y el bloqueo definitivo con sombra 2. Por último, cubren «Todavía no.» seguido de «Ir con ella.» hasta el panel «FIN · DESENLACE D», el cierre según las fichas y Ignacio, la elección guardada antes de la cinemática y el encargo en dos renglones. Las pruebas manuales con DualSense pasan a [I11](ITERACION_11.md).

**Cierre I10-10 · Presentación del encargo.** Sobre el arte integrado en `f6f53a7`, se añadió `pregunta_1_encargo` en `juego/datos/dialogos/restauradora.tres` (sincronizado con `Diseno/GUION_PROLOGO_Y_DIALOGOS.md` §7.5) para que Vera presente los tres tratos del mostrador antes de activar `historia:restauradora.plan`, manteniendo `transacciones>=3` en `guion_casino.gd` para el Final D. `tests/test_final_d_i10.gd` verifica que `pregunta_1_delantal` y `pregunta_1_fin` todavía no fijan el encargo, que `pregunta_1_encargo` lo introduce y lo activa, y que la Vitrina refleja `0/3` y `1/3` en dos renglones. Suite completa en Godot 4.7.2: GUT 581/581 en 55 scripts, con 5.571 aserciones y cero huérfanos. Capturas off-screen a 1024 × 576 (texto al 100 % y al 140 %): la línea cabe en dos renglones sin recortes con `restauradora_seria.webp` y la Vitrina muestra `Encargo de la Restauradora · 0/3 transacciones` con `restauradora_neutral.webp` sin solapes.

**I10-04.** Protocolo `juego/tests/qa_i10_glosario.gd`. Capturas en `juego/exportaciones/qa/i10_glosario/`. Se verificaron Cómo jugar, el Glosario del menú, el libro de mesa, Vitrina con reliquia y servicio, y Recompensa con Máscara y Vela de Racha ×2.

**I10-02 e I10-04.** GUT 531/531 en 51 scripts, con 5.068 aserciones. Las pruebas de guardado verifican tres compras exitosas, el rechazo de un duplicado, la lectura de archivos anteriores y la restauración del contador al usar Continuar.

## I10-08 a I10-10 · Prueba con un jugador nuevo

El jugador encontró mucho texto, perdió el rumbo al omitirlo y tardó en comprender la mesa. Ambas experiencias conservan el mismo casino y las mismas reglas. Visual Novel conserva el guion completo. Casual resume el comienzo, mantiene la elección de motivo, el encuentro con el farolero y el objeto inicial, y abrevia interludios sin omitir las decisiones morales. Los finales y diálogos opcionales siguen disponibles con su texto completo.

En la siguiente sesión, observar si el jugador llega al Custodio sin ayuda externa después de omitir el prólogo y si puede explicar cómo iniciar una mano, qué pasa al superar el umbral y cómo alcanzar la meta. Después, pedirle que realice un servicio y comprobar si entiende qué cambió y qué fichas le quedan. El protocolo `juego/tests/qa_i10_inicio.gd` captura el selector, el prólogo Casual, las pistas y la primera mesa a 1024 × 576 al 100 % y al 140 %.

**Evidencia local.** Godot 4.7.2, GUT 532/532 en 51 scripts y 5.093 aserciones. Repetición de los cuatro scripts de inicio, guardado, orientación y Vitrina tras el ajuste de lectura y encuadre, 51/51. El protocolo visual generó 12 capturas en `juego/exportaciones/qa/i10_inicio/` y terminó con cero errores.

El [plan de I11](ITERACION_11.md#referencias-de-clase-aplicadas) vincula los patrones de interfaz y entrada con la validación. El duelo se conserva en el [incremento LAN 2.6](Diseno/DISENO_2_6_Y_DUELO_LAN.md).
