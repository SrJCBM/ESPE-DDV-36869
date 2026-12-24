---
tags:
  - iteración
---

# Iteración 15 · Correcciones, música y validación · Versión 0.4.1

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md) · [Anterior: I14](ITERACION_14.md) · [Resultados del piloto I14](RESULTADOS_PILOTO_I14.md)

## Punto de partida

Julio entregó I14 como piloto, en la versión 0.4.0 para Windows (`6130d47`). Esta iteración reúne las correcciones de la revisión de Kenned sobre esa entrega, del 23 de diciembre de 2026. El ejecutable, el ZIP y la guía de I14 se conservan sin cambios.

## Plan

I15 corrige, renueva la música y valida. No añade mecánicas. El piloto de I14 sigue con el ejecutable entregado, y los cambios que dependan de sus respuestas esperan a completar las cinco sesiones.

| ID | Trabajo | Se cierra cuando | Estado |
|---|---|---|---|
| I15-P1 | Correcciones de la revisión de I14 | I15-R1 a I15-R12 integradas y con pruebas | Hecho |
| I15-P2 | Música nueva | Las siete piezas suenan en su lugar, sin corte en el bucle y con volumen parecido. En las mesas, la capa de tensión entra y sale sin perder el compás | Juego preparado. En espera de las pistas |
| I15-P3 | Grabados y guion | El equipo decide si cambia el dibujo o el texto en los tres casos de [Decisiones para el equipo](#decisiones-para-el-equipo) | Por decidir |
| I15-P4 | Ajustes del piloto | Cinco sesiones cotejadas con las [metas](RESULTADOS_PILOTO_I14.md#metas). Se resuelven los problemas que mencionen dos o más personas y los fallos reproducibles | 1 de 5 sesiones |
| I15-P5 | Validación | Duelo completo entre dos equipos, recorrido con mando físico, partida guardada de I14 abierta en I15 y todos los finales alcanzados, a mano y con una prueba automática | En curso: finales y partidas de I14 probados de forma automática |
| I15-P6 | Entrega para Windows | `LaUltimaMesa-I15.exe` exportado, guía de piloto escrita y hashes registrados | Al final |
| I15-P7 | Estudio de la Corona del riesgo | Comparativa registrada con las mismas semillas y una recomendación. No cambia los valores del juego | Hecho |

El registro opcional marca las sesiones de esta versión como `0.4.1+I15`, para separarlas de las de I14.

### Música (I15-P2)

La primera sesión del piloto señaló la música como lo primero que cambiaría. La pieza de exploración dura 12 segundos y suena en bucle en todos los espacios fuera de las mesas. Los temas de mesa duran 96 segundos, pero su segunda mitad es casi igual a la primera. Todas las pistas son síntesis en mono a 22.050 Hz. La de exploración suena entre 3 y 6 dB más fuerte que las de mesa.

| Pieza | Dónde suena | Carácter | Archivos |
|---|---|---|---:|
| Exploración | Vestíbulo, galería y pasillos | Casino victoriano, tranquila. Es la prioridad | 1 |
| Portada | Pantalla de inicio | Presentación del misterio de la Casa | 1 |
| Gabinete | Tienda de la Restauradora | Íntima, de taller | 1 |
| Custodio | Su mesa | Campanas y contrabajo | 2 |
| Recaudador | Su mesa | Piano seco | 2 |
| Coleccionista | Su mesa | Timbre de cristal | 2 |
| Dueño | Su mesa | Cuerdas graves | 2 |

**Capas de las mesas.** Cada mesa tiene una pista base y otra de tensión. La base se sostiene sola. La de tensión añade instrumentos o ritmo, y se oye en la última campanada y con riesgo alto. Las dos comparten tempo, compás, tonalidad y duración exacta, para que suenen a la vez. Sustituyen al recurso actual, que en la última campanada acelera la música un 3 % y ralentiza el ambiente un 4 %. Esa diferencia supera un semitono y puede sonar desafinada.

**Requisitos de las pistas**

- Instrumental, de 2 a 3 minutos, estéreo a 44,1 kHz, en OGG, con bucle sin corte y sin que una mitad repita la otra.
- Bucle cerrado en un compás completo. Anotar el tempo y el compás de cada pieza.
- Generar primero la de exploración. Si el equipo la aprueba, las demás siguen su estilo.
- Preferir instrumentos muestreados o un generador de música. La síntesis por código produjo el sonido actual.

**Entrega de las pistas.** Los nombres de archivo y la tabla para registrar herramienta, versión, fecha, indicaciones usadas y licencia están en [Audio](juego/audio/README.md#música-en-ogg-y-capa-de-tensión-i15-p2).

**Trabajo en el juego, hecho.** `audio_casino.gd` admite OGG y reproduce las dos capas sincronizadas. La portada y el Gabinete tienen su propia pieza. Las pistas pueden llegar de una en una, porque las que falten se sustituyen por las anteriores. Una mesa sin capa conserva el cambio de tono, que deja de usarse cuando recibe la suya. En OGG, las once pistas evitan los cerca de 290 MB que ocuparían en WAV. Se conservan los ambientes de los pasillos, los efectos y los silencios que marca el guion.

**Evidencia.** Pasaron 664 pruebas de 62 scripts con 6308 aserciones en Windows, 13 de ellas en `tests/test_musica_i15.gd`. En una grabación del mezclador con tonos de ensayo, la base mantuvo su nivel, la capa subió a −8 y 0 dB y volvió al silencio, y las repeticiones no produjeron cortes. Falta oírlo con las pistas reales y en el ejecutable exportado.

### Ajustes del piloto (I15-P4)

Los hallazgos se registran en [Resultados del piloto I14](RESULTADOS_PILOTO_I14.md). Queda en observación si los jugadores entienden que pasarse del umbral deja la mano en cero. Si más personas no lo explican, se refuerza ese aviso en la mesa. La siguiente medida sería mostrar en el desglose qué se sabía al decidir y qué se reveló después.

### Validación (I15-P5)

- **Partidas de I14.** `tests/test_partidas_i14.gd` abre en I15 seis partidas creadas con `LaUltimaMesa-I14.exe`, las vuelve a guardar y las termina. Queda repetirlo en el ejecutable de I15 con la partida de una persona, sobre una copia.
- **Finales.** `tests/test_finales_i15.gd` juega la campaña desde la pantalla de inicio hasta las tres variantes de A y los finales B, C y D, en Novela y en Casual. Queda jugarlos a mano en el ejecutable.
- **Duelo.** Partida rápida, tres rondas, revancha, abandono y corte de red entre dos equipos, ambos con I15.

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

## Decisiones para el equipo

Los grabados se apartan del guion en tres puntos. En el final D se ve un puerto soleado y lo que parece la perla en el suelo, pero el guion describe un callejón de noche y a Vera guardándola; además Klein aparece joven aunque no recupere sus años. En «El amanecer devuelto» la mano muestra una herida cerca de la muñeca y no la quemadura del pulgar. En el final B la cadena bajo la mesa coincide con un detalle del Custodio.
