# Iteración 09 · Seguimiento de la auditoría general

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Cierre de I8](ITERACION_08.md) · [Arquitectura y patrones](ARQUITECTURA_Y_PATRONES.md)

**Base de revisión.** I8 en main, revisión 2381e10, Godot 4.7.2. Conservar las reglas y el balance de la campaña durante los cambios de presentación y arquitectura.

## Entregas

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I9-01 | Silencio del final C y sincronización del sello | Implementada | El cierre mantiene el silencio después del tic. El sello se reproduce al confirmar la firma, antes de que termine la animación. GUT verifica que el audio se restaura al salir de los créditos y que el sello ya suena durante la animación. |
| I9-02 | Reposo de cartas y espera del árbol | Implementada | El foco y el hover interpolan el retorno de la carta. Se eliminó el callback duplicado y se comprueba que la mano y el selector de Llave estén en el árbol antes de continuar tras una espera. |
| I9-03 | Resumen final y victoria sin recompensa | Implementada | Los cierres A, B y C muestran sellos diferenciados, resumen y créditos separados. Los finales con mesas muestran nombre, campanadas y sellos en placas. La victoria del Dueño separa premio y acción siguiente, incluida la oferta de M4. Capturas a 1024 × 576 al 100 % y al 140 %. |
| I9-04 | Baraja, tienda y selector | Implementada | La baraja tiene minibarras por valor e iconos para sus cuatro métricas. El detalle del producto muestra una pastilla de modo y la ficha de precio. El selector muestra el arte del palo y el cambio de valor o retiro. Capturas a 1024 × 576 al 100 % y al 140 %. |
| I9-05 | Guía, Opciones y tipografía | Pendiente | Representar atajos como teclas y patrones como opciones visibles. Dar una muestra de tamaño y opacidad en vivo. Revisar el foco inicial de Opciones, rótulos recortados con el mínimo de 16 px, paneles cuadrados y contraste de botones deshabilitados. Incorporar el acceso a «Saltar escena», el foco visible en Opciones, el mapa ilustrado y la reasignación de botones del DualSense. Ver [prueba con DualSense](#prueba-física-con-dualsense). |
| I9-06 | Audio de navegación y respuesta visual | Parcial | Sonidos de foco y selección en menú, Libro, barra y opciones de diálogo, Vitrina y baraja. El conteo usa voces separadas y se comprobó que dos tonos simultáneos se conservan. Las barras de recompensa se animan y el icono de saldo pulsa. Movimiento reducido se propaga a las pantallas abiertas. Queda revisar los efectos en curso de diálogo y firma, y probar la vibración de I9-06a. |
| I9-07 | Arquitectura y persistencia | Parcial | `MesaUI.controlador` está tipado como `ControladorMesa`. La firma reutiliza la expresión regular de sanitización y Casino delega la presentación del epílogo. Falta extraer más coordinación de Casino, separar efectos, lectura e historial de DialogoNovela y revisar la persistencia atómica de preferencias y progreso narrativo. Mantener señales Observer y las fronteras Command, State y Strategy. |

**Comprobación local.** Pasaron 61 pruebas GUT de cierre, guion, interfaz y respuesta de mesa, con 490 aserciones. Incluyen las regresiones de N-5 y las dos comprobaciones nuevas de audio.

## Reparto de I9

Reparto estimado 50/50 por esfuerzo. Cada bloque entrega su propia evidencia y ambos pasan una auditoría conjunta tras integrar las ramas.

| Responsable | IDs | Entrega y verificación |
| --- | --- | --- |
| Julio | I9-01 a I9-04, I9-06 sin vibración, parte Casino/Mesa de I9-07 | Cierres A–C y victoria del Dueño, baraja y Vitrina, audio e interpolaciones. Completar la reducción de coordinación de Casino y verificar reapertura, foco, rutas y guardado. |
| Kenned | I9-05a a I9-05e, resto de I9-05, I9-06a, parte DialogoNovela y persistencia de I9-07 | Guía y Opciones, mapa ilustrado y reasignación, glifos en menús, vibración, módulos de diálogo y migración de preferencias/progreso con guardado atómico. Entregar capturas a 1024 × 576 al 100 % y al 140 %, regresiones GUT y una repetición con DualSense físico. |

Kenned puede comenzar por Guía, Opciones y el mapa. La reasignación parte del `InputMap` y de `DispositivoEntrada`, ya disponibles en la base de integración. Registrar las evidencias de mando físico aparte de las simuladas. Mantener las tareas narrativas y de balance reservadas para I10.

**Última verificación local.** Godot 4.7.2, 473 de 473 pruebas GUT aprobadas en 47 scripts, con 4.604 aserciones. Se revisaron los tres cierres, la victoria del Dueño, la baraja y la Vitrina a 1024 × 576 con texto al 100 % y al 140 %. Se comprobó el tono independiente de dos voces del conteo y el comportamiento del saldo y las barras de recompensa al activar Movimiento reducido.

## Ajustes previos a I9-03–I9-07

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I9-02a | Avisos de puerta sin placa | Implementada | El texto de `aviso_puerta` aparece sin hablante. Verificado en GUT y en capturas a 1024 × 576 al 100 % y al 140 %. |
| I9-02b | Un indicador de salida en Entrada | Implementada | La marca de la acera cede su sitio al aviso interactivo al acercarse. GUT verifica que ambos indicadores no estén visibles juntos. Una prueba con eventos de ratón abrió y cerró el plano y activó el aviso de salida. |
| I9-02c | Confirmación antes de sellar | Implementada | Se muestra el nombre final antes del sello y el foco inicial queda en «Volver a editar». En el primer viaje, la firma en blanco anuncia «Klein Moretti». En viajes posteriores se confirma el nombre guardado si los campos siguen vacíos. GUT cubre el nombre, la cancelación y el momento del sonido. |
| I9-02d | Lente y accesos de mesa | Implementada | La Lente queda bajo las acciones de mano. «Objetos» y «Cómo jugar» usan iconos propios sin letras de atajo. Revisado en capturas a 1024 × 576 al 100 % y al 140 %. |
| I9-02e | Avisos según el dispositivo | Implementada | Exploración, plano, barra de lectura, firma y acciones de mano adaptan sus avisos a teclado, mando y ratón. GUT verifica el cambio de dispositivo con eventos simulados. Pendiente repetir con DualSense físico. |
| I9-02f | Opciones ADV centradas | Implementada | La lista y el texto de las opciones ADV se centran. Revisado en capturas a 1024 × 576 al 100 % y al 140 %. |

**Verificación de estos ajustes.** Godot 4.7.2, 473 de 473 pruebas GUT aprobadas en 47 scripts, con 4.601 aserciones. La comprobación de cambio de dispositivo usó eventos simulados.

## Prueba física con DualSense

Hallazgos reportados con un mando físico y seguimiento de su implementación. Repetir la comprobación con el mismo modelo.

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I9-05a | Acceso a «Saltar escena» en DialogoNovela | Pendiente | Con el DualSense, alcanzar y activar «Saltar escena» cuando esté disponible. Comprobar que el foco se vea y que al volver se recupere el control previsto. Verificar también que las escenas obligatorias conserven el bloqueo del salto. |
| I9-05b | Foco de sliders e interruptores en PanelOpciones | Pendiente | Al enfocar un HSlider, resaltar su fila y su pomo. En los interruptores, distinguir la fila enfocada y el indicador del estado activado o desactivado. Comprobar con cruceta, sin ratón, al 100 % y al 140 %. |
| I9-05c | Mapa ilustrado del mando | Pendiente | Usar una ilustración frontal propia del DualSense, con líneas guía y rótulos en el estilo de latón del juego. Reutilizar el mapa en «Cómo jugar», «A tu ritmo» y «Configurar mando». Mostrar las asignaciones activas por contexto (Exploración, Diálogo, Mesa y Menús) y destacar el botón de la acción enfocada. Verificar legibilidad a 1024 × 576 al 100 % y al 140 %. |
| I9-05d | Reasignación de botones del DualSense | Pendiente | Añadir «Configurar mando» en Opciones. Al elegir una acción, pedir que se pulse el nuevo botón y ofrecer cancelar o restaurar los valores de fábrica. Avisar si el botón ya se usa en el mismo contexto antes de aplicar el cambio. Garantizar una vía para confirmar, cancelar y volver incluso ante una asignación en conflicto. Guardar las asignaciones como preferencia y reflejarlas en el mapa y los avisos de mando del juego. Con un DualSense físico, comprobar reasignación, conflicto, cancelación, restauración y persistencia tras reiniciar y reconectar el mando. |
| I9-05e | Iconos según el dispositivo en uso | Parcial | Los primeros avisos reactivos están registrados en I9-02e. Los avisos vinculados al mapa de entrada leen la asignación vigente. Queda cubrir el resto de avisos de menús, integrar la reasignación de I9-05d y verificar el cambio de dispositivo con un DualSense físico antes y después de reasignar un botón. |
| I9-06a | Vibración nativa opcional | Pendiente | Añadir un ajuste de vibración y pulsos diferenciados para Quiebra y al ganar un Sello. Verificar con DualSense físico que ambos disparadores respondan cuando esté activada y que se respeten la opción desactivada y la ausencia de mando. |

En la repetición, registrar revisión del juego, tipo de conexión, acciones comprobadas y capturas del foco. En la vibración, registrar el resultado con la opción activada y desactivada.

## Hallazgo de I8 ya resuelto

**N-5.** Guardar comprueba la marca de viaje terminado antes de escribir. En main ya existen regresiones para cerrar durante los créditos, volver al menú después del final y seguir guardando un viaje en curso. [Cierre de I8](ITERACION_08.md#verificación-de-entrega).

## Pendientes reservados para Iteración 10 (I10)

Para no sobrecargar I9, estos tres puntos quedan anotados como seguimiento para I10:

1. **Glosario breve de términos:** Añadir una sección corta (6–8 términos clave: *Umbral*, *Campanada*, *Máscara*, *Garantía*, *Comisión*, *Pasiva / Consumible*) dentro de *El libro de la casa* / *Cómo jugar*, resaltando las palabras clave en oro en tienda y recompensas.
2. **Parches narrativos del guion:** Desacoplar el disparo de `M1` de la pregunta opcional del Recaudador para que no pueda saltarse; ajustar la línea inicial de `M3` si no se pidió ver la vitrina; aclarar en el diálogo el efecto mecánico de `M2` (+1 campanada en la Coleccionista) y el paso de décadas en `M4` («No toco nada»); introducir *Corvera* en el prólogo y revisar la línea del Farolero en `E4 alba` si fue ignorado.
3. **Economía de fichas por jefe ganado:** Evaluar el premio en fichas tras cada sello y los precios de la Vitrina (en prueba real se sienten pocas fichas para comprar objetos en tienda) y validar cualquier ajuste con `sim_campana.gd` para conservar el equilibrio de la campaña.
