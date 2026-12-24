# Iteración 15 · Correcciones, música y validación · Versión 0.4.1

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md) · [Anterior: I14](ITERACION_14.md) · [Resultados del piloto I14](RESULTADOS_PILOTO_I14.md)

## Punto de partida

Julio entregó I14 como piloto, en la versión 0.4.0 para Windows (`6130d47`). Esta iteración reúne las correcciones de la revisión de Kenned sobre esa entrega, del 23 de diciembre de 2026. El ejecutable, el ZIP y la guía de I14 se conservan sin cambios.

## Plan

I15 corrige, renueva la música y valida. No añade mecánicas. El piloto de I14 sigue con el ejecutable entregado, y los cambios que dependan de sus respuestas esperan a completar las cinco sesiones.

| ID | Trabajo | Se cierra cuando | Estado |
|---|---|---|---|
| I15-P1 | Correcciones de la revisión de I14 | I15-R1 a I15-R12 integradas y con pruebas | Hecho |
| I15-P2 | Música nueva | Las siete piezas suenan en su lugar, sin corte en el bucle y con volumen parecido | En espera de las pistas |
| I15-P3 | Grabados y guion | El equipo decide si cambia el dibujo o el texto en los tres casos de [Decisiones para el equipo](#decisiones-para-el-equipo) | Por decidir |
| I15-P4 | Ajustes del piloto | Se resuelven los problemas que mencionen dos o más personas y los fallos reproducibles | 1 de 5 sesiones |
| I15-P5 | Validación en equipos reales | Duelo completo entre dos equipos, recorrido con mando físico y finales A, B, C y D jugados a mano | Pendiente |
| I15-P6 | Entrega para Windows | `LaUltimaMesa-I15.exe` exportado, guía de piloto escrita y hashes registrados | Al final |

El registro opcional marca las sesiones de esta versión como `0.4.1+I15`, para separarlas de las de I14.

### Música (I15-P2)

La primera sesión del piloto señaló la música como lo primero que cambiaría. La pieza de exploración dura 12 segundos y suena en bucle en todos los espacios fuera de las mesas. Los temas de mesa duran 96 segundos, pero su segunda mitad es casi igual a la primera. Todas las pistas son síntesis en mono a 22.050 Hz. La de exploración suena entre 3 y 6 dB más fuerte que las de mesa.

| Pieza | Dónde suena | Carácter |
|---|---|---|
| Exploración | Vestíbulo, galería y pasillos | Casino victoriano, tranquila. Es la prioridad |
| Portada | Pantalla de inicio | Presentación del misterio de la Casa |
| Gabinete | Tienda de la Restauradora | Íntima, de taller |
| Custodio | Su mesa | Campanas y contrabajo |
| Recaudador | Su mesa | Piano seco |
| Coleccionista | Su mesa | Timbre de cristal |
| Dueño | Su mesa | Cuerdas graves |

- Requisitos: instrumental, de 2 a 3 minutos, estéreo a 44,1 kHz, en OGG, con bucle sin corte y sin que una mitad repita la otra.
- Generar primero la de exploración. Si el equipo la aprueba, las demás siguen su estilo.
- Preferir instrumentos muestreados o un generador de música. La síntesis por código produjo el sonido actual.
- Registrar la herramienta, la fecha y la licencia de cada pista en [Audio](juego/audio/README.md).
- El juego solo carga música en WAV. Hay que adaptar `audio_casino.gd` a OGG, porque siete piezas en WAV ocuparían más de 150 MB.
- Se conservan los ambientes de los pasillos, los efectos y los silencios que marca el guion.

### Ajustes del piloto (I15-P4)

Los hallazgos se registran en [Resultados del piloto I14](RESULTADOS_PILOTO_I14.md). Queda en observación si los jugadores entienden que pasarse del umbral deja la mano en cero. Si más personas no lo explican, se refuerza ese aviso en la mesa.

### Se deja para I16

- El libro de las noches, con la memoria de desenlaces e historial.
- Las pistas a través de Vera en el Gabinete.
- Los cambios de precios y recompensas, que necesitan los datos de las cinco sesiones.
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
