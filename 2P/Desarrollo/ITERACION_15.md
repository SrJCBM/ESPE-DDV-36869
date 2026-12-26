---
tags:
  - iteración
---

# Iteración 15 · Correcciones, música y validación · Versión 0.4.1

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md) · [Anterior: I14](ITERACION_14.md) · [Resultados del piloto I14](RESULTADOS_PILOTO_I14.md)

## Punto de partida

Julio entregó I14 como piloto, en la versión 0.4.0 para Windows (`6130d47`). Esta iteración reúne las correcciones de la revisión de Kenned sobre esa entrega, del 23 de diciembre de 2026. El ejecutable, el ZIP y la guía de I14 se conservan sin cambios.

## Plan

I15 corrige, renueva la música y los sonidos y valida. No añade mecánicas. El piloto de I14 sigue con el ejecutable entregado, y los cambios que dependan de sus respuestas esperan a completar las cinco sesiones.

| ID | Trabajo | Se cierra cuando | Estado |
|---|---|---|---|
| I15-P1 | Correcciones de la revisión de I14 | I15-R1 a I15-R12 integradas y con pruebas | Hecho |
| I15-P2 | Música nueva | Las siete piezas suenan en su lugar, sin corte en el bucle y con volumen parecido. En las mesas, la capa de tensión entra y sale sin perder el compás | Cerrado el 25/12/2026 · 11 pistas verificadas en Godot |
| I15-P3 | Grabados y guion | Integrar los dos grabados y la frase aprobados y verificar los cierres A, B y D en Godot | [Cerrado el 25/12/2026](#grabados-y-guion-i15-p3) |
| I15-P4 | Ajustes del piloto | Cinco sesiones cotejadas con las [metas](RESULTADOS_PILOTO_I14.md#metas). Se resuelven los problemas que mencionen dos o más personas y los fallos reproducibles | 2 de 5 sesiones |
| I15-P5 | Validación | Duelo completo entre dos equipos, recorrido con mando físico, partida guardada de I14 abierta en I15, todos los finales alcanzados, a mano y con una prueba automática, y escucha final | En curso: finales y partidas de I14 probados de forma automática |
| I15-P6 | Entrega para Windows | `LaUltimaMesa-I15.exe` y su ZIP exportados y probados fuera del editor, con las once pistas, los cinco ambientes y los once efectos. Guía de piloto con las reglas del duelo y la vuelta ante el Custodio. Hashes registrados | Al final |
| I15-P7 | Estudio de la Corona del riesgo | Comparativa registrada con las mismas semillas y una recomendación. No cambia los valores del juego | Hecho |
| I15-P8 | Volver a la mesa tras perder | La derrota ofrece volver ante el Custodio sin repetir la entrada, con las mismas reglas de un intento nuevo | [Hecho](#volver-a-la-mesa-tras-perder-i15-p8) |
| I15-P9 | Renovación de ambientes y efectos | Los cinco ambientes y los once efectos aprobados suenan en su lugar, sin cortes ni saturación, y la música baja 14 dB en los pasillos | [Integrado y medido el 26/12/2026](#ambientes-y-efectos-i15-p9) · falta la escucha conjunta, en P5 |

El registro opcional marca las sesiones de esta versión como `0.4.1+I15`, para separarlas de las de I14.

### Música (I15-P2)

**Cerrado el 25 de diciembre de 2026.** La primera persona del piloto pidió renovar la música. En I14, la exploración repetía 12 segundos y las mesas tenían dos mitades muy parecidas. I15 incorpora siete composiciones originales aprobadas, incluida la segunda versión de la Coleccionista, en once archivos OGG Vorbis estéreo a 44,1 kHz.

Las [partituras MIDI y los scripts](Musica/) usan instrumentos muestreados de MuseScore_General. Cada mesa comparte partitura entre base y tensión. Se renderizaron dos vueltas y se recortó la segunda por muestras para conservar la reverberación. Los scripts generan también una mezcla de escucha por mesa, que Git ignora. Los créditos del juego citan el banco de sonidos y su licencia. [Archivos, instrumentos y licencias](juego/audio/README.md#música-en-ogg-y-capa-de-tensión-i15-p2).

#### Resultados de audio en Godot

Prueba en Windows con Godot 4.7.1, en una copia aislada de 0.4.1. Se capturó el audio digital de cada pista y de las cuatro sumas a plena tensión. Los niveles en dBFS se midieron antes de aplicar el volumen de usuario. El pico de la suma corresponde a la reproducción sincronizada dentro del motor.

| Pieza | Duración | RMS base | Pico base | RMS tensión | Pico tensión | Pico suma |
|---|---:|---:|---:|---:|---:|---:|
| Portada | 2:33,6 | −21,97 | −4,57 | — | — | — |
| Exploración | 2:33,6 | −21,98 | −4,71 | — | — | — |
| Gabinete | 2:24 | −21,96 | −6,20 | — | — | — |
| Custodio | 2:24 | −21,98 | −5,13 | −25,97 | −6,75 | −3,82 |
| Recaudador | 2:40 | −21,97 | −4,26 | −25,96 | −7,70 | −2,36 |
| Coleccionista II | 2:37,5 | −21,96 | −5,20 | −25,96 | −8,75 | −3,31 |
| Dueño | 2:40 | −21,98 | −7,37 | −25,98 | −7,09 | −4,56 |

- **Bucles.** Las 15 capturas cruzaron el fin de una vuelta completa y siguieron reproduciéndose. Al comparar el inicio con su repetición, el desfase fue de 0 muestras. No se perdieron fotogramas de audio. Todas las bases cumplieron −22 ± 1 dBFS RMS y picos inferiores a −3 dBFS. Las cuatro sumas quedaron por debajo de −1 dBFS.
- **Tensión.** En la escena del casino se simularon estados de mano mediante la vista de cada mesa. La capa pasó de −60 dB en reposo a −8 dB con riesgo alto, a 0 dB en la última campanada y de vuelta a −60 dB. Los fundidos fueron graduales, con 0,8 s configurados. La base mantuvo su nivel y tanto la música como el ambiente conservaron el tono.
- **Recorrido.** Se comprobaron portada, vestíbulo, Gabinete, los cuatro pasillos y las cuatro mesas. La pausa conservó la posición y levantarse en plena tensión devolvió la exploración sin la capa.
- **Regresión.** Pasaron las 13 pruebas y las 36 aserciones de [test_musica_i15.gd](juego/tests/test_musica_i15.gd) con tonos de ensayo. Las mediciones anteriores usaron los OGG reales. Los avisos al cerrar los capturadores temporales desaparecieron al liberarlos antes de salir y repetir la comprobación.
- **Suite completa.** Con las once pistas en su carpeta, pasaron 682 pruebas de 65 scripts con 6502 aserciones en Windows, con Godot 4.7.2. En esa versión, la segunda vuelta de cada pieza coincide con la primera, sin corte ni desfase entre base y tensión.

**Alcance.** El cierre cubre la música en el proyecto. En la validación de la entrega de Windows queda escuchar la mezcla con efectos y diálogos en altavoces o auriculares y comprobar que el ejecutable de I15 incluya los once OGG. El piloto de I14 conserva su audio original.

### Grabados y guion (I15-P3)

Se aprobaron dos cambios de imagen y uno de texto. En A (años propios), la quemadura de soldador está en el pulgar. En D, Klein y Vera salen de la mano por el callejón entre toneles al clarear el cielo. La estampa no revela la edad de Klein ni deja la perla en el suelo. En B se conserva el dibujo y la frase de Klein alude a los hilos. La [tabla del guion](Diseno/GUION_PROLOGO_Y_DIALOGOS.md#146-grabados-de-cierre-i14) recoge los textos, las referencias y los prompts originales de OpenAI ImageGen.

- **Imagen.** Se partió de [desenlaces.png](juego/historia/ilustraciones/desenlaces.png) de `8d4aacf`. El PNG conserva sus 1536 × 1024 píxeles, tres columnas y dos filas, en RGB de 8 bits por canal sin alfa. La comparación de los píxeles decodificados confirmó que las celdas superior izquierda e inferior derecha coinciden con las propuestas aprobadas y que las otras cuatro son idénticas a las originales.
- **Capturas.** En Windows, con Godot 4.7.2, se abrió cada cierre desde la escena del casino a 1024 × 576 y 1440 × 810. La frase de B cabe en una línea al 100 % y al 140 %. Al máximo ocupa 802 × 38 de las 1230 × 60 unidades de la etiqueta, sin recorte. Esta comprobación visual no sustituye el recorrido manual de I15-P5.
- **Suite completa.** Godot 4.7.2 y GUT 9.7.1 en Windows, 682 de 682 pruebas aprobadas en 65 scripts, 6502 aserciones y código de salida 0. Pasaron las siete pruebas de `test_finales_i15.gd`. GUT señaló nodos huérfanos en `test_i13.gd` y `test_musica_i15.gd`. Godot también avisó sobre el foco en `consultas_mesa.gd`. Las capturas de estos cierres terminaron sin avisos.

### Ajustes del piloto (I15-P4)

Los hallazgos se registran en [Resultados del piloto I14](RESULTADOS_PILOTO_I14.md). Queda en observación si los jugadores entienden que pasarse del umbral deja la mano en cero. Si más personas no lo explican, se refuerza ese aviso en la mesa. La siguiente medida sería mostrar en el desglose qué se sabía al decidir y qué se reveló después. Con las cinco sesiones se revisan también la comprensión de las recompensas, las decisiones y los desenlaces, y el uso de la Corona. El balance no cambia antes.

### Validación (I15-P5)

- **Partidas de I14.** `tests/test_partidas_i14.gd` abre en I15 seis partidas creadas con `LaUltimaMesa-I14.exe`, las vuelve a guardar y las termina. Queda repetirlo en el ejecutable de I15 con la partida de una persona, sobre una copia.
- **Finales.** `tests/test_finales_i15.gd` juega la campaña desde la pantalla de inicio hasta las tres variantes de A y los finales B, C y D, en Novela y en Casual. Queda jugarlos a mano en el ejecutable.
- **Duelo.** Entre dos equipos, ambos con I15: partida rápida, tres rondas, revancha con la apertura alternada, abandono, cierre de ventana, límite de 90 segundos, corte de red y aviso de versiones incompatibles.
- **Mando físico.** Menús, mesas, baraja, pausa, Gabinete, recompensas y «Volver ante el Custodio». Mirar si el foco se pierde al cerrar la baraja.
- **Escucha final.** Música, ambientes, efectos y diálogos juntos, en altavoces y con auriculares.

**Cómo funciona la prueba de los finales.** El recorrido (`tests/viajero_campana.gd`) usa las puertas y los personajes de cada sala, pulsa las respuestas, compra en el Gabinete y elige recompensas. Nunca escribe en la campaña. En cada cierre comprueba el sello, el título, el veredicto del grabado, las decisiones de M1 a M4 y que la partida terminada no quede para continuar. Un desenlace nuevo sin recorrido hace fallar la prueba.

| Cierre | M1 | M2 | M3 | M4 | Además |
|---|---|---|---|---|---|
| A · El amanecer devuelto | Rechazar | Que lo guarde | Liberar a Ignacio | Solo mis años | Cruzar el portón |
| A · El amanecer robado | Rechazar | Acompañar | Dejarlo en la vitrina | Todas | Cruzar el portón |
| A · El primer amanecer | Firmar | Que lo guarde | Liberar a Ignacio | Ninguna | Cruzar el portón |
| B · La medianoche eterna | Firmar | Aceptar | Liberar a Ignacio | Ocupar su lugar | |
| C · La invitación sin entregar | | | | | Ver el vestíbulo y volver a casa |
| D · La salida de servicio | Rechazar | Acompañar | Llevarlo en la baraja | Solo mis años | Tres preguntas a Vera, tres servicios e irse con ella |

**Evidencia.** Pasaron 671 pruebas de 63 scripts con 6433 aserciones en Windows, 7 de ellas las de los finales. La prueba también detectó nueve averías introducidas a propósito en copias del proyecto, entre ellas perder el final B, no ofrecer M3, encarecer el servicio más barato y quitar «Volver a casa».

**Lo que no cubre la prueba de los finales.** Las mesas se dan por ganadas con el premio mínimo de 10 fichas, así que no mide si se puede ganar una mano. El recorrido activa cada puerta sin caminar hasta ella, y pasa el menú y la firma sin pulsar sus botones. Tampoco revisa el aspecto de los cierres ni el ejecutable exportado.

**Partidas guardadas de I14.** Las partidas de `tests/partidas_i14/` salieron del contenido del ejecutable entregado, con el SHA-256 registrado en [I14](ITERACION_14.md), abierto con Godot 4.7.2 y jugado por el mismo recorrido automático en un perfil aparte.

| Partida | Qué conserva | Final al que llega en I15 |
|---|---|---|
| Recién entregada la invitación | Baraja inicial y Lente | A · El amanecer devuelto |
| Recompensa del Custodio sin elegir | Las tres cartas ofrecidas | A · El primer amanecer |
| Tres sellos, con Ignacio en la baraja | Carta de Ignacio, tres cartas retiradas y la confianza de Vera | D · La salida de servicio |
| Final D interrumpido | La salida con Vera a medias | D · La salida de servicio |
| Casual, ante el Dueño | Corona, Moneda, una carta ajustada y la ruta de sombra | B · La medianoche eterna |
| Tras decidir ante el Dueño | Sello y la decisión de llevarse todas las fichas | A · El amanecer robado |

En las seis, «Continuar» recupera la campaña completa y el nuevo guardado es igual al original, con su sala y su posición. También se conservan los ajustes del piloto: el nombre firmado, el movimiento reducido y el prólogo visto. El código que guarda y carga no ha cambiado desde I14. La prueba detectó tres averías introducidas en copias del proyecto: otra versión de guardado, un contador perdido y cartas sin su identidad. Pasaron 682 pruebas de 65 scripts con 6501 aserciones en Windows.

I14 e I15 comparten la misma ranura de guardado en cada equipo. Abrir I15 en un equipo del piloto continúa esa partida y la sobrescribe, así que conviene copiar antes `partida.json`.

### Estudio de la Corona (I15-P7)

**Recomendación.** Conservar el precio de 15 fichas y no cambiar nada durante el piloto. Si las sesiones confirman que la Corona decide la partida, limitarla a tres activaciones por mesa. Subir el precio a 17 o 19 no corrige la ventaja.

La [comparativa de I14](ITERACION_14.md#experimento-del-recibo) dio 170 victorias de 500 al bot sin compras y 351 al que solo compra la Corona. Este estudio repite esas cifras y compara variantes con las mismas 1000 semillas, margen 6, cobro de fichas en el primer sello y la carta de menor valor en los dos siguientes. Sin compras, el bot gana el 32 % de las campañas. Solo con el Sello gana el 43 %, y solo con servicios, el 34 %.

| Variante | Solo Corona | Corona y Sello | Corona, Sello y servicios |
|---|---:|---:|---:|
| **Actual: 15 fichas, sin límite** | **69 %** | **73 %** | **73 %** |
| 17 fichas | 69 % | 75 % | 76 % |
| 19 fichas | 68 % | 74 % | 75 % |
| 24 fichas | 64 % | 71 % | 71 % |
| Cuatro activaciones por mesa | 55 % | 60 % | 58 % |
| Tres activaciones por mesa | 51 % | 54 % | 53 % |
| Dos activaciones por mesa | 44 % | 49 % | 48 % |
| Una activación por mesa | 38 % | 42 % | 42 % |

Frente a la versión actual, el margen de error al 95 % es de hasta 2 puntos en los precios y 3 en los límites.

- **El precio no actúa.** Quien vence al Custodio y cobra las fichas llega al Gabinete con 23 o más, así que compra la Corona en la primera visita también a 19. Se añadió el precio de 24 para comprobarlo: solo con él algunas compras se retrasan, y la Corona sola sigue ganando el 64 %.
- **La ventaja viene de la repetición.** Sin límite, la Corona actúa de media 4,4 veces contra el Recaudador, 5,8 contra la Coleccionista y 7,4 contra el Dueño, en más de la mitad de las manos.
- **Tres activaciones la dejan como la mejor compra individual sin que decida la partida.** Con dos empata con el Sello, que cuesta tres fichas menos, y deja de compensar.

El resultado se mantiene con otros estilos de juego, en 500 semillas por margen:

| Margen del bot | Sin compras | Solo Sello | Corona actual | Corona a 19 | Corona con tres usos |
|---|---:|---:|---:|---:|---:|
| 4, arriesgado | 37 % | 47 % | 62 % | 58 % | 49 % |
| 6, referencia | 32 % | 43 % | 69 % | 68 % | 51 % |
| 8, prudente | 5 % | 10 % | 37 % | 37 % | 14 % |

**Límites.** El resultado describe a los bots. Juegan igual con Corona que sin ella, mientras que una persona puede plantarse a propósito con una Máscara oculta y sacarle más partido. El límite gasta las tres primeras ocasiones, porque la Corona actúa sola.

**Qué mirar en el piloto.** Si la persona compró la Corona, si ganó y si buscó plantarse con una Máscara oculta.

**Evidencia.** El límite solo existe en el simulador (`tests/sim_campana.gd`, opción `--usos-corona`). Aplicado dentro del juego en una copia del proyecto, dio las mismas campañas con límites de uno, dos y tres en 200 semillas. Pasaron 675 pruebas de 64 scripts con 6439 aserciones en Windows, 4 de ellas en `tests/test_sim_corona_i15.gd`. Los comandos están en [Balance de la campaña](BALANCE_CAMPANA.md#repetir-la-prueba).

### Volver a la mesa tras perder (I15-P8)

En Novela, cada derrota obligaba a pasar 47 textos y tres puertas antes de jugar otra mano, salvo que se saltaran escenas. Es una excepción a la espera del piloto: cambia el ritmo y no las reglas, y el piloto sigue con el ejecutable de I14.

- **Opción nueva.** La derrota ofrece primero «Volver ante el Custodio». La anfitriona repite su oferta, se elige una pieza y Klein se sienta. Son 9 textos y ninguna puerta. «Revivir el camino» y «Nuevo intento» siguen igual.
- **Mismas reglas.** Empieza sin sellos, con diez fichas, la baraja de 24 cartas y la pieza elegida. Las decisiones morales vuelven a cero y la derrota cuenta como un intento. Solo se conservan las elecciones del prólogo y el tono de la primera charla, del que depende una línea del final A.
- **«Saltar escena».** Al saltar la derrota se llega a esta elección. Antes se empezaba en la entrada sin verla.
- **Pruebas.** `tests/test_vuelta_mesa_i15.gd` añade ocho. La suite completa pasó en Windows con Godot 4.7.2: 690 pruebas de 66 scripts, 6572 aserciones. Se revisaron capturas al 100 % y al 140 %.

**Foco con mando.** Un recorrido automático con botones de mando simulados perdió mesas seguidas en las dos versiones. En `LaUltimaMesa-I14.exe`, la cruceta dejó de responder cinco veces, siempre al cerrar la baraja durante una mano. En I15 no ocurrió ninguna, tampoco con la opción nueva. Falta repetirlo con un mando físico.

### Ambientes y efectos (I15-P9)

Codex produjo cinco ambientes y once efectos con grabaciones CC0, y se aprobaron de oído. El 26 de diciembre se conectaron al juego. [Archivos, fuentes y licencias](juego/audio/README.md#ambiente-del-casino) · [Scripts de mezcla](Musica/ambientes/).

- **Ambientes.** Cada pasillo comparte el suyo con su sala y su mesa. Los demás espacios usan el del casino.
- **Pasillos.** La exploración baja 14 dB para que se distinga el ambiente. No se reinicia ni se acumula al cruzar puertas deprisa. Las salas, las mesas, el Gabinete y la portada suenan a su nivel.
- **Efectos.** Sustituyen a los anteriores en los 21 eventos, incluidos los que reutilizan un sonido con otro tono. Se conservan las ganancias.
- **Créditos.** La pantalla cita Freesound, Casino Audio de Kenney y VSCO 2 CE.
- **Archivos retirados.** `aire_del_casino.wav` y los cuatro `pasillo_*.wav` de I5, que ya no usaba nada.

Mediciones del 26 de diciembre en Windows con Godot 4.7.2, grabadas desde el mezclador del juego antes del volumen de usuario:

| Ambiente | Vuelta | RMS (dBFS) | Pico (dBFS) | Ambiente sobre la música, al 35 % y 40 % |
|---|---:|---:|---:|---:|
| Casino | 132 s | −30,55 | −15,86 | — |
| Pasillo del Custodio | 96 s | −30,10 | −14,18 | +3,4 dB |
| Pasillo del Recaudador | 96 s | −30,16 | −13,40 | +3,6 dB |
| Pasillo de la Coleccionista | 96 s | −30,12 | −13,70 | +3,6 dB |
| Pasillo del Dueño | 96 s | −30,08 | −16,74 | +3,6 dB |

- **Bucles.** Se grabaron dos vueltas de cada ambiente. La segunda coincide con el archivo, sin muestras añadidas ni perdidas y sin silencio en el empalme. La diferencia fue de −119 dB o menos.
- **Pasillos.** La misma sección de la exploración sonó 14,00 dB más baja en los cuatro.
- **Efectos.** Los picos coinciden con los aprobados, con 0,15 dB de margen. Con los cuatro canales al 100 %, el reparto, el conteo, los menús y las campanadas en ráfaga no pasaron de −5,4 dBFS. Catorce sonidos repetidos a la vez llegaron a −0,8 dBFS antes del limitador, sin saturar.
- **Partidas automáticas.** Dos campañas por puertas y diálogos hasta los finales B y D, y cuatro sesiones en la mesa del Custodio con mando simulado. No hubo niveles incorrectos, piezas duplicadas ni silencios. El pico fue de −13,5 dBFS con los volúmenes de fábrica.
- **Paquete exportado.** Uno de prueba, fuera de `exportaciones/`, incluye las once pistas, los cinco ambientes y los once efectos.
- **Suite completa.** 706 pruebas de 67 scripts con 6797 aserciones, 16 de ellas en `tests/test_ambientes_i15.gd`. Los avisos son los de siempre: fallos de guardado simulados, foco en `consultas_mesa.gd` y nodos huérfanos en las pruebas de I13 y de música.

Falta la escucha de una persona: que cada pasillo se reconozca al entrar y que los efectos repetidos no cansen.

### Se deja para I16

- El libro de las noches. Empezaría por una galería de desenlaces común a todas las partidas. El historial, las hazañas y las estadísticas quedan para después.
- Las pistas a través de Vera en el Gabinete.
- El límite de la Corona y los cambios de precios y recompensas, que necesitan los datos de las cinco sesiones.
- La variante del duelo con Lente y Corona, después de validar el duelo entre dos equipos.

## Correcciones

| ID | Problema | Corrección |
|---|---|---|
| I15-R1 | Con el guardado fallando (disco lleno o sin permisos) no se podía cerrar el juego, volver al inicio ni sentarse a una mesa. | El aviso añade «Salir sin guardar», «Volver al inicio sin guardar» o «Jugar sin guardar», según lo que se intentaba. Reintentar con éxito completa esa acción. |
| I15-R2 | El globo de consejo quedaba encima de la baraja abierta con B. | Se aparta mientras la mesa está congelada y vuelve al reanudarla. |
| I15-R3 | La práctica y el inventario vacío decían «Vera» antes de la tercera pregunta (guion, 7.5). | Dicen «la Restauradora» hasta entonces. |
| I15-R4 | La frase del final A sin fichas citaba siempre la tienda de sombreros, que en el guion solo aparece con el motivo `taller`. | Los demás motivos tienen una frase propia. |
| I15-R5 | Al salir de la mesa de red, el socket se cerraba antes de enviar la despedida y el rival leía «Conexión interrumpida». | La despedida llega y el rival lee que saliste de la sala. |
| I15-R6 | Cualquier conexión al puerto 37117 cerraba la mesa del anfitrión que esperaba. | La mesa sigue a la espera hasta que quien conecta se identifica como el juego. |
| I15-R7 | Un rival conectado que no jugaba detenía el duelo sin límite. | Regla nueva: tras 90 segundos sin jugar, la mano se cierra sola. Entre rondas se confirma sola. El valor es `LIMITE_TURNO` en `duelo/sesion.gd`. |
| I15-R8 | Cerrar la ventana evitaba la derrota. | Cuenta como abandono. Un corte de red sigue sin ganador. |
| I15-R9 | El anfitrión abría también todas las revanchas y el invitado siempre jugaba la última mano. | La apertura se alterna en cada revancha. |
| I15-R10 | Dos copias distintas del juego podían conectarse sin aviso y jugar con reglas diferentes. | Los equipos comparan la versión al conectar. Si no coincide, el duelo no empieza y la copia nueva explica por qué. |
| I15-R11 | Al cerrar la baraja en la mesa o la pausa en el Gabinete, la pantalla podía quedar sin foco y la cruceta dejaba de responder. Ocurría si el foco estaba en un botón desactivado. | El foco vuelve a ese botón cuando no hay otra alternativa. |
| I15-R12 | Al abandonar una mesa en plena tensión, la música conservaba el cambio de tono. | El tono vuelve al normal al retirar la mesa. |

## Reglas del duelo que cambian respecto al piloto

- El anfitrión abre el primer duelo y la apertura se alterna en cada revancha.
- Abandonar o cerrar la ventana concede la victoria al rival. Una desconexión termina sin ganador.
- Tras 90 segundos sin jugar, la mano se cierra sola.
- Si las versiones no coinciden, el juego avisa y el duelo no empieza. Una copia de I14 y otra de I15 no pueden jugar entre sí.

La guía del piloto de I15 debe recoger estas reglas. [PILOTO_I14.txt](PILOTO_I14.txt) describe solo las del ejecutable de I14.

## Validación

- Godot 4.7.2 en Linux y en Windows. Pasaron 651 pruebas de 61 scripts con 6272 aserciones. Las regresiones están en `tests/test_correcciones_i14.gd`, que conserva el nombre de la entrega revisada.
- En Linux, los tres recorridos de `qa_duelo_i14.gd` pasaron entre dos procesos locales y se revisaron capturas a 1024 × 576. Un recorrido con miles de pulsaciones aleatorias de teclado y mando simulado por mesas, recompensas y Gabinete terminó sin errores ni pantallas sin foco.
- El aviso de versión se comprobó contra la build original de `6130d47`.
