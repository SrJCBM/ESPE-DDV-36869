---
tags:
  - piloto
---

# Piloto I6-07 · Recorrido y lectura

Guía para las tres sesiones de [I6-07](../ITERACION_06.md#piloto-de-i6-07). Cada sesión dura de 30 a 40 minutos con una persona que no haya jugado ni visto el juego. Quien facilita lee las consignas tal cual, observa y anota, y no explica nada del juego.

## Qué queremos saber

1. Si una persona nueva se orienta desde la portada hasta la primera mesa sin ayuda.
2. Si entiende la Máscara: que su valor está oculto, qué indica el intervalo y cuándo se revela.
3. Si encuentra la tienda tras el primer sello.
4. Si sabe explicar qué cambiaría una compra en su próxima mano, leyendo el coste y el efecto del objeto.

La auditoría de pantallas del 26 de noviembre dejó cuatro dudas que esta prueba puede confirmar o descartar. Prestar atención a ellas sin mencionarlas:

| Hipótesis | Qué observar |
| --- | --- |
| La suma y el umbral están lejos (D2) | ¿Mira el 17 de la esquina antes de pedir? ¿Pregunta cuánto le falta? |
| El aviso «E · …» está lejos de la puerta (D5) | ¿Tarda en descubrir que E abre puertas y habla con personajes? |
| Los rótulos son pequeños (D1) | ¿Se acerca a la pantalla, entrecierra los ojos o no lee «1 oculta» ni «MAZO»? |
| La recompensa y la compra no muestran su efecto en la baraja (D12) | ¿Explica el objeto por su efecto o solo por su precio? |

## Preparación

- **Versión.** `juego/exportaciones/piloto_i6_07/121ee01/LaUltimaMesa.exe`, exportada de `main` en `121ee01` con Godot 4.7.2. Copiar toda esa carpeta al equipo de prueba y anotar la revisión utilizada. La carpeta `exportaciones/` se mantiene local.
- **Partida nueva.** Con el juego cerrado, mover `partida.json` y `ajustes.cfg` de `%APPDATA%\Godot\app_userdata\La Última Mesa\` a un respaldo separado si ya existen. Antes de cada sesión, mover también los archivos generados durante la sesión anterior a su propia carpeta. Así el menú muestra «Entrar al casino» y las opciones vuelven a sus valores iniciales. Al finalizar el piloto, se pueden restaurar los archivos originales.
- **Partida de respaldo.** `partida_con_sello.json`, junto al ejecutable, deja a Klein en el pasillo del Custodio con el primer sello y 20 fichas, como tras una victoria sin carta. Solo se usa si la persona no consigue el sello a tiempo. Cerrar el juego, guardar aparte la partida de la sesión y copiar el respaldo como `%APPDATA%\Godot\app_userdata\La Última Mesa\partida.json`. Luego elegir «Continuar». Para regenerar el archivo, desde `juego` ejecutar `godot --headless --path . --script res://tests/qa_piloto_i6_07.gd` con la revisión indicada y copiar el resultado de `exportaciones/piloto_i6_07/` a la carpeta de la compilación.
- **Pantalla y sonido.** Ventana a 1280 × 720 o pantalla completa en un monitor de portátil, con auriculares o altavoces a volumen cómodo.
- **Registro.** Cronómetro y una copia de la hoja de registro. Con permiso, grabar la pantalla y la voz (OBS o la grabadora de Windows con Win + Alt + R). Si no hay permiso, solo notas.

## Comprobación técnica con mando físico

Hacerla antes de las sesiones con jugadores. Usar la compilación indicada arriba y una partida nueva. Desde la raíz del repositorio, abrir la ventana a 1024 × 576 con:

```powershell
& '.\2P\Desarrollo\juego\exportaciones\piloto_i6_07\121ee01\LaUltimaMesa.exe' --resolution 1024x576
```

Conectar el mando antes de iniciar y hacer el recorrido sin ratón ni teclado. Los nombres de la tabla siguen la disposición Xbox. En DualSense equivalen a **✕ / □ / △ / ○ / Options** para **A / X / Y / B / Start**, respectivamente.

| Paso | Acción | Resultado esperado |
| --- | --- | --- |
| M1 · Explorar | Desde «Entrar al casino», avanzar hasta el vestíbulo. Recorrer un tramo con la cruceta y otro con el stick izquierdo, probando los dos ejes. Soltar cada control. | Klein se mueve en las direcciones indicadas y se detiene al soltar. |
| M2 · Diálogo | Acercarse a un personaje hasta que aparezca el aviso. Abrir el diálogo con A, avanzar, navegar con la cruceta entre opciones cuando haya varias y confirmar con A. Continuar hasta «Tomar asiento» con el Custodio. | A abre el diálogo y confirma solo la opción enfocada. La selección se ve y la conversación avanza una vez por pulsación. |
| M3 · Pedir | Sentado en el Custodio, pulsar X para iniciar. Con la mano activa y «Pedir» disponible, pulsar X una vez más. | La primera pulsación reparte la mano inicial. La segunda añade una sola carta y actualiza la mano. Si hay Quiebra, iniciar otra mano para M4. |
| M4 · Pausar y recuperar el foco | Con la mano activa, enfocar «Plantarse» con la cruceta. Pulsar Start, identificar «Reanudar» y activarlo con A. Repetir saliendo de la pausa con B. | La pausa conserva cartas y campanadas. Al volver, reaparece el foco en «Plantarse» si sigue disponible, o en una acción válida de la mesa. La cruceta vuelve a mover el foco sin usar el ratón. |
| M5 · Plantarse | Pulsar Y con una mano activa. Si hay una Máscara y la mano sigue en curso, anotar antes el intervalo y después el valor revelado. | La mano se resuelve una sola vez. Si había una Máscara oculta, se revela al plantarse. |

**Registro técnico.** Fecha ___ · Revisión ___ · Tamaño de ventana ___ · Mando y conexión (USB/Bluetooth) ___ · Probador ___.

| Paso | Estado (pasa / falla / pendiente) | Resultado observado, foco antes y después o pasos para reproducir |
| --- | --- | --- |
| M1 | Pendiente | |
| M2 | Pendiente | |
| M3 | Pendiente | |
| M4 | Pendiente | |
| M5 | Pendiente | |

Si la aplicación no recibe entrada del mando, registrar el modelo y la conexión y dejar pendientes los pasos que requieren pulsaciones. Para cualquier fallo, anotar la pantalla, el último botón y, en M4, dónde quedó el foco.

## Guion de la sesión

**Antes de empezar (leer).** «Gracias por venir. Vamos a probar el juego, no a ti: si algo no se entiende, es un problema del juego. Te pediré algunas tareas. Por favor, piensa en voz alta: di qué miras, qué esperas que pase y qué te confunde. No podré explicarte cómo se juega, pero puedes usar todo lo que el juego te ofrezca.»

Si la persona se queda bloqueada más de dos minutos, decir solo «¿Qué estás buscando?». Si sigue bloqueada un minuto más, dar la pista mínima de la tabla y anotarla como **pista**.

| # | Consigna (leer tal cual) | Límite | Termina cuando | Pista mínima |
| --- | --- | :---: | --- | --- |
| 1 | «Empieza una partida nueva y llega a la primera mesa.» | 10 min | Se sienta con el Custodio («Tomar asiento») | «Las personas del casino pueden indicarte el camino.» |
| 2 | «Juega hasta resolver una mano en la que tengas una Máscara. Antes de plantarte, dime cuánto crees que vale tu mano.» | 10 min | Se planta o hace Quiebra con una Máscara en la mano | «El libro del Custodio está siempre disponible.» |
| 3 | «Intenta ganar esta mesa.» | 15 min | Gana el sello. Si se agota el tiempo o pierde el intento, usar la partida de respaldo | Ninguna |
| 4 | «Busca dónde se pueden comprar cosas.» | 5 min | Entra en el Gabinete de la anfitriona | «Mira el plano.» |
| 5 | «Elige un objeto que te interese. Sin comprarlo todavía, explícame qué cambiaría en tu próxima mano.» | 5 min | Da una explicación. Después puede comprarlo si quiere | Ninguna |

**Preguntas finales (leer).**

1. «Con tus palabras, ¿cómo se gana una mano?»
2. «¿Qué es una Máscara?»
3. «¿Qué pasa cuando se acaban las campanadas?»
4. «¿Hubo algo que buscaste y no encontraste?»
5. «Si pudieras cambiar una sola cosa, ¿cuál sería?»

## Qué anotar en cada tarea

- El **primer punto de duda**: el momento y lo que dijo o hizo.
- Si abrió el **plano** (M), la **ayuda** (H o «Cómo jugar») o el **inventario** (I), y en qué momento.
- Si necesitó **pista** y cuál.
- **Citas** literales que resuman cómo entiende algo.
- En la tarea 2, el valor que estimó frente al intervalo que mostraba el juego («5–14») y si sabía que la Máscara se revela al plantarse.
- En la tarea 5, si menciona el **efecto**, el **precio** o el **saldo**, y si su explicación es correcta.

## Hoja de registro

Copiar una por participante.

**Participante:** P_ · **Fecha:** ___ · **Facilita:** ___ · **Revisión:** ___ · **Dispositivo de entrada:** ___ · **¿Juega a juegos de cartas?** sí / no · **¿Grabación?** sí / no

| # | Tiempo | ¿Sin pista? | Primer punto de duda | Plano / ayuda / inventario | Notas y citas |
| --- | :---: | :---: | --- | --- | --- |
| 1 Llegar a la mesa | | | | | |
| 2 Resolver una Máscara | | | | | Estimó: ___ · El juego mostraba: ___ |
| 3 Ganar la mesa | | | | | Manos: ___ · Quiebras: ___ · ¿Respaldo?: ___ |
| 4 Encontrar la tienda | | | | | |
| 5 Explicar una compra | | | | | Objeto: ___ · ¿Efecto correcto?: ___ |

**Respuestas finales:** 1 ___ · 2 ___ · 3 ___ · 4 ___ · 5 ___

## Resumen de las tres sesiones

El piloto se cerró el 30 de noviembre de 2026 con tres fichas respondidas. P1 corresponde al 28 de noviembre y P2 y P3 al 30 de noviembre. La evidencia consiste en relatos y tiempos aproximados de los participantes. Las fichas no consignan el hash de la compilación, el dispositivo utilizado ni un registro de pistas de quien facilitó. La guía preparó la exportación de la revisión 121ee01. El uso de Plano, Ayuda e Inventario se contabiliza como uso de herramientas del juego.

| Tarea | P1 | P2 | P3 | Resultado |
| --- | --- | --- | --- | --- |
| 1 Llegar a la mesa | Sí · 20 min | Sí · 18 min | Sí · ~3 min | 3/3 llegaron al Custodio. P2 dudó en el patio y P3 probó clics para moverse antes de consultar controles y Plano. |
| 2 Entender la Máscara | Sí · 5 min · H | Sí · 4 min · H | Con dificultad · ~5 min · H | 3/3 explicaron al final que el valor está oculto y se revela al plantarse. P3 necesitó aclarar el intervalo. |
| 3 Ganar la mesa | Sí · 5 manos · 210 puntos | Sí · 6 manos · 205 puntos | Sí · 5 manos · 1 Quiebra | 3/3 reportaron conseguir el primer sello. |
| 4 Encontrar la tienda | Sí · 3 min · M | Sí · 3 min · M | Sí · ~4 min · M | 3/3 encontraron el Gabinete con el Plano. |
| 5 Explicar una compra | Corona · 15 fichas · 2 min | Corona · 15 fichas · 2 min | «Llave» · ~12–15 fichas · ~4 min | 2/3 identificaron la condición de la Corona. La unidad del bono quedó ambigua. P3 mezcló la Llave con el efecto de revelar una Máscara. |

### Hallazgos para I7

- Reforzar la primera aparición del intervalo y distinguir el valor posible de la mano de su valor revelado. Los tres consultaron Ayuda durante esta tarea.
- Mantener visible el umbral de la mesa y explicar por separado el puntaje de la mano y el avance acumulado. P3 describió un límite de 21 y una comparación contra el crupier. P1 mencionó «menos de 17» pese a haber reportado una mano exacta.
- Mostrar en el objeto si el efecto es automático o requiere una acción, y a qué cifra se aplica. El catálogo de I7 indica que la Corona suma **+2 al multiplicador** en una mano válida al plantarse con una Máscara oculta. La Lente de humo revela las Máscaras.
- Revisar cómo se comunica el agotamiento de campanadas. P1 y P2 refirieron una pérdida de diez años al perder la mesa. Entre las mejoras sugeridas estuvieron una señal al activarse una reliquia y más variedad sonora.

[Resumen de I6](../ITERACION_06.md#piloto-de-i6-07) · [Trabajo de I7](../ITERACION_07.md)

Las fichas originales quedan en la carpeta local ignorada por Git. [P1](../juego/exportaciones/piloto_i6_07/respuestas/P1.pdf) · [P2](../juego/exportaciones/piloto_i6_07/respuestas/P2.pdf) · [P3](../juego/exportaciones/piloto_i6_07/respuestas/P3.docx)
