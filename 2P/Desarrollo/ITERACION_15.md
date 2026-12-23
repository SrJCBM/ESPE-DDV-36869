# Iteración 15 · Correcciones sobre el piloto I14 · Versión 0.4.1

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md) · [Anterior: I14](ITERACION_14.md)

## Punto de partida

Julio entregó I14 como piloto, en la versión 0.4.0 para Windows (`6130d47`). Esta iteración reúne las correcciones de la revisión de Kenned sobre esa entrega, del 23 de diciembre de 2026. El ejecutable, el ZIP y la guía de I14 se conservan sin cambios.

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

## Pendiente

- Exportar I15 para Windows como `LaUltimaMesa-I15.exe`. El registro opcional del piloto marca estas sesiones como `0.4.1+I15` para separarlas de las de I14.
- Preparar la guía del piloto de I15 y registrar los hashes del paquete.
- Probar el duelo entre dos equipos y el juego con mando físico.

## Decisiones para el equipo

Los grabados se apartan del guion en tres puntos. En el final D se ve un puerto soleado y lo que parece la perla en el suelo, pero el guion describe un callejón de noche y a Vera guardándola; además Klein aparece joven aunque no recupere sus años. En «El amanecer devuelto» la mano muestra una herida cerca de la muñeca y no la quemadura del pulgar. En el final B la cadena bajo la mesa coincide con un detalle del Custodio.
