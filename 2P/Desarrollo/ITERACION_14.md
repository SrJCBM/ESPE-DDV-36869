# Iteración 14 · La Última Mesa · Windows 0.4.0

[Anterior](ITERACION_13.md) · [Guía del piloto](PILOTO_I14.txt) · [Economía y persistencia](EVIDENCIA_I14_SOL.md) · [Duelo LAN](EVIDENCIA_DUELO_I14.md)

## Qué probar

- La práctica del Custodio permite ensayar la quiebra, deshacer y comparar decisiones. La segunda lección añade Relojes y Máscaras, devolución de Llave, elección entre carta y fichas, una compra simulada y una mano libre sin coste.
- B abre y cierra la baraja en exploración y durante la mano. I conserva el inventario. La consulta congela la mesa y mantiene ocultas las Máscaras. La asignación predeterminada de mando para baraja es el panel táctil.
- El recibo distingue la selección de la confirmación y muestra el saldo resultante del cobro. Volver conserva la oferta. El Gabinete tiene ilustraciones nuevas para los tres servicios. Los errores de escritura permiten reintentar sin repetir el pago.
- En el duelo se puede elegir partida rápida o tres rondas y solicitar revancha. La campaña y las partidas de red son independientes. En red las Llaves no se devuelven y los objetos de campaña no están disponibles.

## Desenlaces

Se conservan cuatro rutas y seis cuadros. Cada escena presenta un veredicto, una frase de Klein, un grabado y el título. El balance del viaje y los créditos quedan en la siguiente pantalla. Los veredictos son una interpretación narrativa de la decisión, independiente de la puntuación. La presentación toma como referencia la composición aportada por el usuario. Los grabados y las herramientas son ilustraciones nuevas generadas para el juego.

| Ruta | Decisión | Lectura |
|---|---|---|
| A | Recuperar los años propios | Buen final |
| A | Llevarse los años de todos | Mal final |
| A | Dejar las fichas | Final agridulce |
| B | Ocupar el lugar del Dueño | Mal final |
| C | No entregar la invitación | Final trágico |
| D | Salir con Vera | Buen final secreto |

## Auditoría y validación

Neon utilizó el MCP de Godot para capturar la portada y el final D. Revisó además capturas de la mesa, el tutorial, el recibo, los servicios y la baraja. Se reforzó el foco del balance, se separó el aviso de las cartas, se añadió un atajo para marcar la carta y se corrigió el símbolo de Levantarse. También se incorporaron los atajos de práctica, consulta por foco de cartas retiradas y estado de retirada en el tapete. El aviso de volver usa el dispositivo activo. Hay que confirmar sus glifos en hardware real.

- Godot 4.7.2 y GUT. Pasaron 632 pruebas de 60 scripts con 6161 aserciones. Registro local en juego/exportaciones/i14-final.log.
- El recorrido tests/qa_i14.tscn probó los seis cuadros al 100 y 140 % y su transición al balance. La segunda parte del recorrido mantiene 140 % para exigir la escala máxima en tutorial y baraja. Tras ajustar la sincronización de la entrada de prueba, pasaron tres ejecuciones completas a 1024 × 576, 1920 × 1080 y 1024 × 576 con registro de piloto. Capturas locales en juego/exportaciones/qa/i14.
- La campaña y los controles de práctica se verificaron con entradas simuladas. Dos procesos locales coincidieron en 334–229, revancha 179–91 y serie de tres rondas 0–3. El abandono del invitado concedió la victoria al anfitrión.
- Falta una sesión con mando físico, una conexión entre equipos diferentes y una prueba con cinco participantes. La valoración del audio y del ritmo por jugadores sigue pendiente.

## Experimento del recibo

En dos corridas emparejadas de 500 semillas por estrategia, el bot cobró tres fichas en la primera mesa. En la referencia tomó la carta de menor valor efectivo en los siguientes recibos. En la variante cobró tres fichas también en los sellos segundo y tercero. El resultado mide la política de cobrar siempre y no el efecto de ofrecer una elección adicional a jugadores humanos.

| Estrategia | Referencia, victorias | Variante, victorias |
|---|---:|---:|
| Sin compras | 170 | 102 |
| Corona | 351 | 303 |
| Sello | 215 | 151 |
| Corona y Sello | 365 | 319 |
| Servicios | 176 | 137 |
| Corona, Sello y servicios | 357 | 350 |
| Lente inicial, Corona y Sello | 375 | 331 |

Se conserva +3 solo en el primer sello y precios de 4/5/5. Para repetir, usar el comando de EVIDENCIA_I14_SOL.md y añadir --cobrar-tres-sellos para la variante.

## Entrega local

Distribuir LaUltimaMesa-I14-Windows.zip con el ejecutable y PILOTO_I14.txt. Se verificó que el ejecutable extraído coincide con el exportado. Arrancó en dos perfiles limpios y cerró con código 0 después de 180 fotogramas en cada resolución. Solo la segunda ejecución, con --piloto, generó un CSV.

- EXE SHA-256 9646AEFA2ADFC461A4387FC98060CA035A8D04695EF324CC6D744F94626E7385
- ZIP SHA-256 82E6BEE413346263987D62161EF6A3505D4E5AB041DEF39C8A5B7C8F77AFA728

## Correcciones posteriores a la entrega

Revisión de Kenned sobre `6130d47`, 23 de diciembre de 2026. El ejecutable y el ZIP de arriba son anteriores a estos cambios. Hay que exportar otra vez antes del piloto y usar la misma build en los dos equipos del duelo.

| ID | Problema | Corrección |
|---|---|---|
| I14-R1 | Con el guardado fallando (disco lleno o sin permisos) no se podía cerrar el juego, volver al inicio ni sentarse a una mesa. | El aviso añade «Salir sin guardar», «Volver al inicio sin guardar» o «Jugar sin guardar», según lo que se intentaba. Reintentar con éxito completa esa acción. |
| I14-R2 | El globo de consejo quedaba encima de la baraja abierta con B. | Se aparta mientras la mesa está congelada y vuelve al reanudarla. |
| I14-R3 | La práctica y el inventario vacío decían «Vera» antes de la tercera pregunta (guion, 7.5). | Dicen «la Restauradora» hasta entonces. |
| I14-R4 | La frase del final A sin fichas citaba siempre la tienda de sombreros, que en el guion solo aparece con el motivo `taller`. | Los demás motivos tienen una frase propia. |
| I14-R5 | Al salir de la mesa de red, el socket se cerraba antes de enviar la despedida y el rival leía «Conexión interrumpida». | La despedida llega y el rival lee que saliste de la sala. |
| I14-R6 | Cualquier conexión al puerto 37117 cerraba la mesa del anfitrión que esperaba. | La mesa sigue a la espera hasta que quien conecta se identifica como el juego. |
| I14-R7 | Un rival conectado que no jugaba detenía el duelo sin límite. | Regla nueva: tras 90 segundos sin jugar, la mano se cierra sola. Entre rondas se confirma sola. El valor es `LIMITE_TURNO` en `duelo/sesion.gd`. |
| I14-R8 | Cerrar la ventana evitaba la derrota. | Cuenta como abandono. Un corte de red sigue sin ganador. |
| I14-R9 | El anfitrión abría también todas las revanchas y el invitado siempre jugaba la última mano. | La apertura se alterna en cada revancha. |
| I14-R10 | Dos copias distintas del juego podían conectarse sin aviso y jugar con reglas diferentes. | Los equipos comparan la versión al conectar. Si no coincide, el duelo no empieza y la copia nueva explica por qué. |
| I14-R11 | Al cerrar la baraja en la mesa o la pausa en el Gabinete, la pantalla podía quedar sin foco y la cruceta dejaba de responder. Ocurría si el foco estaba en un botón desactivado. | El foco vuelve a ese botón cuando no hay otra alternativa. |
| I14-R12 | Al abandonar una mesa en plena tensión, la música conservaba el cambio de tono. | El tono vuelve al normal al retirar la mesa. |

**Validación.** Godot 4.7.2 en Linux: 651 pruebas de 61 scripts con 6272 aserciones, sin fallos. Las regresiones están en `tests/test_correcciones_i14.gd`. Los tres recorridos de `qa_duelo_i14.gd` pasaron entre dos procesos locales. Se revisaron capturas a 1024 × 576. Un recorrido con miles de pulsaciones aleatorias de teclado y mando simulado por mesas, recompensas y Gabinete terminó sin errores ni pantallas sin foco. El aviso de versión se comprobó contra la build original de `6130d47`. No se probó en Windows, con mando físico ni entre dos equipos.

**Pendiente de decidir en equipo.** Los grabados se apartan del guion en tres puntos. En el final D se ve un puerto soleado y lo que parece la perla en el suelo, pero el guion describe un callejón de noche y a Vera guardándola; además Klein aparece joven aunque no recupere sus años. En «El amanecer devuelto» la mano muestra una herida cerca de la muñeca y no la quemadura del pulgar. En el final B la cadena bajo la mesa coincide con un detalle del Custodio.
