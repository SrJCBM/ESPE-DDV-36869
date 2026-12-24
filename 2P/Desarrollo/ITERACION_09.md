---
tags:
  - iteración
---

# Iteración 09 · Seguimiento de la auditoría general

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Cierre de I8](ITERACION_08.md) · [Arquitectura y patrones](ARQUITECTURA_Y_PATRONES.md)

**Base de revisión.** I8 en main, revisión 2381e10, Godot 4.7.2. Conservar las reglas y el balance de la campaña durante los cambios de presentación y arquitectura.

**Estado de entrega.** Cerrada el 4 de diciembre de 2026. El auditor confirmó los once hallazgos y se incorporó su rediseño del mapa DualSense.

## Entregas

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I9-01 | Silencio del final C y sincronización del sello | Implementada | El cierre mantiene el silencio después del tic. El sello se reproduce al confirmar la firma, antes de que termine la animación. GUT verifica que el audio se restaura al salir de los créditos y que el sello ya suena durante la animación. |
| I9-02 | Reposo de cartas y espera del árbol | Implementada | El foco y el hover interpolan el retorno de la carta. Se eliminó el callback duplicado y se comprueba que la mano y el selector de Llave estén en el árbol antes de continuar tras una espera. |
| I9-03 | Resumen final y victoria sin recompensa | Implementada | Los cierres A, B y C muestran sellos diferenciados, resumen y créditos separados. Los finales con mesas muestran nombre, campanadas y sellos en placas. La victoria del Dueño separa premio y acción siguiente, incluida la oferta de M4. Capturas a 1024 × 576 al 100 % y al 140 %. |
| I9-04 | Baraja, tienda y selector | Implementada | La baraja tiene minibarras por valor e iconos para sus cuatro métricas. El detalle del producto muestra una pastilla de modo y la ficha de precio. El selector muestra el arte del palo y el cambio de valor o retiro. Capturas a 1024 × 576 al 100 % y al 140 %. |
| I9-05 | Guía, Opciones y tipografía | Verificada | Los atajos se dibujan como teclas (`GuiaControles.tecla`, `FilaAtajos`) y los patrones del libro son opciones visibles que muestran su ejemplo al enfocarlas. Opciones da una muestra en vivo del tamaño y la opacidad sobre una ilustración, abre con el foco en el primer volumen y reserva «Mando» para la vibración y «Configurar mando». Los rótulos usan 16 px como mínimo, los paneles tienen esquinas redondeadas y los botones deshabilitados de la mesa (6,3:1) y de la recompensa ganan contraste. GUT `test_controles_i9.gd` (23 pruebas). Capturas `01`–`03`, `07`, `08` y `11` en `juego/exportaciones/qa/i9_controles/` a 1024 × 576 al 100 % y al 140 %. Ver [prueba con DualSense](#prueba-física-con-dualsense). |
| I9-06 | Audio de navegación y respuesta visual | Verificada | Sonidos de foco y selección en menú, Libro, barra y opciones de diálogo, Vitrina y baraja. El conteo usa voces independientes. Las barras de recompensa se animan y el icono de saldo pulsa. Activar Movimiento reducido durante un diálogo o cinemática estabiliza la escena actual, y durante el sello de la firma completa la firma una sola vez. La vibración de I9-06a se verificó con DualSense USB. |
| I9-07 | Arquitectura y persistencia | Verificada | `MesaUI.controlador` está tipado como `ControladorMesa`. `EncuentroCasino` monta y retira la mesa y restaura el foco al reanudar. Casino conserva la secuencia de campaña y delega la presentación del epílogo. DialogoNovela conserva el flujo y delega los efectos en `EfectosNovela`, la lectura en `LecturaNovela` (Strategy por fotograma, Observer para la barra) y el historial en `HistorialNovela`. `AjustesJuego` guarda mediante un temporal, recupera la versión anterior de `.bak` y migra los ajustes de I8. `PartidaGuardada` recupera la última partida válida y limpia ambas copias al terminar (N-5). |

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
| I9-05a | Acceso a «Saltar escena» en DialogoNovela | Implementada · acceso e icono verificados por USB | El panel táctil (o Retroceso) lleva el foco a «Saltar escena». ✕ salta y ○ o una segunda pulsación devuelven el foco anterior. GUT comprueba también el bloqueo en escenas obligatorias. Captura `14_saltar_escena_foco_*`. |
| I9-05b | Foco de sliders e interruptores en PanelOpciones | Verificada por auditoría visual y GUT | Al enfocar un deslizador, su fila se resalta y el pomo cambia a la variante clara. Los interruptores muestran la fila enfocada y un riel de latón con marca cuando están activados, oscuro y con el pomo hueco cuando no. El mismo interruptor se usa en «A tu ritmo». GUT `test_controles_i9.gd`. Capturas `01_opciones_foco_deslizador_*` y `02_opciones_foco_interruptor_*`, con el foco puesto por código como lo haría la cruceta. |
| I9-05c | Mapa ilustrado del mando | Verificada por auditoría visual | `MapaMando` dibuja el DualSense frontal con silueta simétrica y controles grabados en latón, con líneas guía sin cruces y rótulos con glifo y función. `GuiaControles` lo reutiliza en «Controles» (desde «Cómo jugar»), «A tu ritmo» y «Configurar mando», con pestañas Exploración, Diálogo, Mesa y Menús. Lee las asignaciones vigentes y destaca el botón de la acción enfocada. Con teclado muestra teclas por contexto. Capturas `09`, `10`, `12` y `13`. |
| I9-05d | Reasignación de botones del DualSense | Implementada · reasignación directa verificada por USB | Confirmado el recorrido de Diálogo a Historial y el cambio de botón. GUT cubre cancelación, conflicto, restauración, botones reservados y persistencia. La reconexión se verificó en I9-A7. Capturas `04`–`06`. |
| I9-05e | Iconos según el dispositivo en uso | Verificada en GUT y prueba USB de I9-A7 | Además de I9-02e, siguen al dispositivo y a la asignación vigente: «Cómo jugar» (se rehace al cambiar), cierre de los modales de mesa, «Omitir» de la recompensa, salida de la Vitrina, patrones y reinicio del tablero, barra de lectura y «Saltar escena». GUT verifica el cambio de dispositivo y un botón reasignado con eventos simulados. |
| I9-06a | Vibración nativa opcional | Verificada con DualSense USB | Julio confirmó vibración en Quiebra y al ganar un Sello, y ausencia de vibración con la opción desactivada. GUT comprueba los patrones diferenciados y el caso sin mando conectado. |

En la repetición, registrar revisión del juego, tipo de conexión, acciones comprobadas y capturas del foco. En la vibración, registrar el resultado con la opción activada y desactivada.

**Verificación simulada de Kenned.** Godot 4.7.2, 512 de 512 pruebas GUT aprobadas en 50 scripts, con 4.848 aserciones y sin huérfanos. `tests/qa_i9_controles.gd` genera 14 capturas por tamaño en `juego/exportaciones/qa/i9_controles/`, a 1024 × 576 con texto al 100 % y al 140 %. El mando se simula con `DispositivoEntrada`; estas evidencias no sustituyen la prueba física.

**Verificación de integración.** Base `319e253` con los cambios de Casino/Mesa y Movimiento reducido. Pasaron 514 de 514 pruebas GUT en 50 scripts, con 4.862 aserciones. La suite incluye detener un diálogo activo y completar el sello de una firma una sola vez. Se corrigió un error de la guía al recibir el cambio de dispositivo después de salir del árbol. Los mensajes de recuperación durante la suite corresponden a las pruebas que dañan archivos de persistencia a propósito.

**Primera sesión física.** DualSense por USB, Godot 4.7.2, a 1024 × 576 con preferencias separadas. Julio confirmó que el panel táctil activa «Saltar escena» y que Quiebra y Sello vibran con la opción activada y dejan de hacerlo al desactivarla. En «Configurar mando» la cruceta solo alcanzaba las pestañas y «Volver». Se enlazaron las pestañas con las acciones, restauración y salida, y se añadió un icono al aviso de «Saltar escena» cuando usa el panel táctil. La regresión GUT recorre Diálogo → Historial con la cruceta y completa la reasignación con R3 mediante eventos simulados. Queda repetir la reasignación y verificar el icono con el mando físico.

**Verificación de la corrección.** 515 de 515 pruebas GUT aprobadas en 50 scripts, con 4.869 aserciones.

**Segunda sesión física, USB.** Julio confirmó que ya funcionan la navegación hacia Historial, su reasignación y el icono del panel táctil. Detectó que ○ podía cerrar una conversación de sala a mitad de lectura. Se corrigió para que ○ conserve la línea y el foco, cierre solo el historial o devuelva el foco desde «Saltar escena». Julio confirmó la mejora al repetir la prueba. Esc mantiene su función de pausa cuando el historial, el cuadro oculto y «Saltar escena» no requieren atenderlo primero. La regresión reproduce ○ durante la lectura y con una respuesta enfocada, y verifica el regreso desde Historial.

**Verificación tras corregir Cancelar.** 516 de 516 pruebas GUT aprobadas en 50 scripts, con 4.879 aserciones. Se verificó que Esc pausa y permite retomar la oferta de la Anfitriona conservando la elección pendiente.

**Protocolo con DualSense físico.** Registrar revisión, conexión y resultado de cada caso que se repita. La evidencia USB de cierre se recoge debajo de la tabla de hallazgos.

1. Opciones: recorrer volúmenes, lectura e interruptores solo con la cruceta; el foco se ve en cada fila.
2. «Configurar mando»: reasignar «Historial» a un botón libre y comprobarlo en un diálogo.
3. Conflicto: elegir un botón ya usado; probar «Intercambiar» y «Cancelar», y salir con ○.
4. Restaurar valores de fábrica y comprobar el mapa.
5. Persistencia: reasignar, cerrar el juego, reconectar el mando y comprobar que se conserva.
6. Avisos: cambiar entre teclado y mando antes y después de reasignar; el texto sigue al dispositivo.
7. «Saltar escena» con el panel táctil: foco visible, salto con ✕ y regreso con ○; bloqueado en escenas obligatorias.
8. Vibración: Quiebra y Sello con la opción activada; nada con la opción desactivada ni sin mando.

## Hallazgos del auditor asignados a Kenned

Revisión del commit `545484e`. Kenned corrigió los once hallazgos en `4a140c6`. El auditor confirmó su cierre en la revisión final. [Informe completo con pasos y evidencias](Auditorias/AUDITORIA_I9_545484e.md)

| ID | Estado | Gravedad | Evidencia o pendiente |
| --- | --- | --- | --- |
| I9-V1 | Aprobado · `4a140c6` | Media | `MapaMando` mide cada rótulo con la fuente y reparte las filas de cada columna sin solaparse; si no caben, baja un punto la letra sin pasar de 16 px. ○ «Volver del historial o del salto» y ✕ «Avanzar / elegir» quedan separados. GUT `test_auditoria_i9.gd` (espera y conflicto al 100 % y al 140 %). Capturas `05_configurar_mando_espera_*` y `06_configurar_mando_conflicto_*` en `juego/exportaciones/qa/i9_controles/`. |
| I9-V2 | Aprobado · `4a140c6` | Baja | Al elegir un contexto con el foco en otra pestaña, el foco pasa a la pestaña que muestra su contenido. GUT `test_auditoria_i9.gd` con teclado y con mando. Capturas `09_controles_mando_dialogo_*`, `10_controles_teclado_mesa_*` y `15_configurar_mando_cambio_pestana_*`. |
| I9-A1 | Aprobado · `4a140c6` | Media | «Saltar escena» solo olvida la respuesta de origen si el foco pasa a otra respuesta; Historial o Pausa encima la conservan. GUT `test_auditoria_i9.gd`: segunda respuesta → panel táctil → △ → ○ → ○, y lo mismo con Pausa y reanudar; el diálogo sigue abierto. |
| I9-A2 | Aprobado · `4a140c6` | Baja | «Saltar escena» recibe la primera respuesta como vecino inferior y lo pierde al quitar las respuestas. GUT `test_auditoria_i9.gd` al 140 %. |
| I9-A3 | Aprobado · `4a140c6` | Media | Con un modal de mesa abierto, Opciones (`PAUSA`) lo cierra como ○ y no llega al casino. GUT `test_auditoria_i9.gd` envía `JOY_BUTTON_START` al viewport con Ayuda, Inventario, Sonido y Desglose: el modal se cierra, la pausa no se abre y el foco vuelve a la mesa. |
| I9-A4 | Aprobado · `4a140c6` | Media | «Ver baraja» atiende Opciones y se cierra; el menú sigue en `inventario` y el foco vuelve a «Ver baraja». GUT `test_auditoria_i9.gd`. |
| I9-A5 | Aprobado · `4a140c6` | Media | Cambiar de pestaña durante la espera o el conflicto cancela la reasignación sin aplicar nada, oculta Intercambiar y Cancelar y deja el foco en la pestaña. GUT `test_auditoria_i9.gd` con ratón y con flechas; la lista nueva acepta otra reasignación. Captura `15_configurar_mando_cambio_pestana_*`. |
| I9-A6 | Aprobado · `4a140c6` | Media | Durante un conflicto, Opciones cancela como ○: se conservan las asignaciones, la pantalla sigue en «Configurar mando» y el foco vuelve a la acción. GUT `test_auditoria_i9.gd`. |
| I9-A7 | Aprobado · `4a140c6` · verificado por USB | Media | Julio confirmó en `e45c147` que el aviso de «Configurar mando» cambia al conectar o desconectar sin pulsar botones, que los avisos del diálogo vuelven a teclado al desconectar el mando en uso y que la reasignación se conserva al reconectar. GUT cubre el cambio con una fuente simulada en `test_auditoria_i9.gd`. |
| I9-A8 | Aprobado · `4a140c6` | Media | Sin principal legible (ausente o dañado), se recupera `.tmp` o `.bak` y se reescribe como principal. GUT `test_persistencia_i9.gd` comprueba preferencias, reasignación y líneas leídas desde cada copia y en el siguiente arranque, con archivos aislados. |
| I9-A9 | Aprobado · `4a140c6` | Baja | El `.bak` solo se renueva con un principal que se pueda leer. GUT `test_persistencia_i9.gd`: tras corromper el principal en disco y guardar, el respaldo conserva su contenido y el principal vuelve a ser válido. |

El auditor confirmó los once casos. El resultado físico por USB se registra por separado.

**Verificación de las correcciones (`e45c147`, código de `4a140c6`).** La corrida de integración en Godot 4.7.2 confirmó 531 de 531 pruebas GUT aprobadas en 51 scripts, con 5.062 aserciones. Las nuevas regresiones están en `test_auditoria_i9.gd` (12 pruebas) y `test_persistencia_i9.gd` (3 pruebas). Se conserva la corrección de ○ de `545484e`: vuelve del historial o de «Saltar escena» sin abandonar el diálogo. `tests/qa_i9_controles.gd` genera 15 capturas por tamaño a 1024 × 576 con texto al 100 % y al 140 %. Se añadió `15_configurar_mando_cambio_pestana`. La captura automatizada usa mando simulado.

**Repetición con DualSense USB, 4 de diciembre de 2026.** Julio informó que los tres pasos de I9-A7 funcionaron en `e45c147`. El registro de Godot confirmó ciclos de conexión y desconexión y el retorno interno al tipo de entrada teclado al desconectar el mando en uso.

**Segunda auditoría, 4 de diciembre de 2026.** Se aprobaron los once hallazgos. El auditor reportó 12/12 pruebas en `test_auditoria_i9.gd` y confirmó que I9-V1 e I9-V2 quedaron sin solapes ni desfase de foco. La entrega incorpora su rediseño del DualSense en `mapa_mando.gd`. Se regeneraron a 1024 × 576 y se revisaron las capturas de [lista al 100 %](Auditorias/I9_Cierre/04_configurar_mando_lista_100.png), [espera al 140 %](Auditorias/I9_Cierre/05_configurar_mando_espera_140.png), [conflicto al 140 %](Auditorias/I9_Cierre/06_configurar_mando_conflicto_140.png), [Diálogo al 140 %](Auditorias/I9_Cierre/09_controles_mando_dialogo_140.png), [Mesa al 140 %](Auditorias/I9_Cierre/10_controles_teclado_mesa_140.png) y [A tu ritmo al 140 %](Auditorias/I9_Cierre/13_libro_a_tu_ritmo_mando_140.png).

**Verificación de cierre sobre el rediseño.** 531/531 pruebas GUT aprobadas en 51 scripts, con 5.062 aserciones en Godot 4.7.2.

## Hallazgo de I8 ya resuelto

**N-5.** Guardar comprueba la marca de viaje terminado antes de escribir. En main ya existen regresiones para cerrar durante los créditos, volver al menú después del final y seguir guardando un viaje en curso. [Cierre de I8](ITERACION_08.md#verificación-de-entrega).

## Pendientes reservados para Iteración 10 (I10)

Para no sobrecargar I9, estos tres puntos quedan anotados como seguimiento para I10:

1. **Glosario breve de términos:** Añadir una sección corta (6–8 términos clave: *Umbral*, *Campanada*, *Máscara*, *Garantía*, *Comisión*, *Pasiva / Consumible*) dentro de *El libro de la casa* / *Cómo jugar*, resaltando las palabras clave en oro en tienda y recompensas.
2. **Parches narrativos del guion:** Desacoplar el disparo de `M1` de la pregunta opcional del Recaudador para que no pueda saltarse; ajustar la línea inicial de `M3` si no se pidió ver la vitrina; aclarar en el diálogo el efecto mecánico de `M2` (+1 campanada en la Coleccionista) y el paso de décadas en `M4` («No toco nada»); introducir *Corvera* en el prólogo y revisar la línea del Farolero en `E4 alba` si fue ignorado.
3. **Economía de fichas por jefe ganado:** Evaluar el premio en fichas tras cada sello y los precios de la Vitrina (en prueba real se sienten pocas fichas para comprar objetos en tienda) y validar cualquier ajuste con `sim_campana.gd` para conservar el equilibrio de la campaña.
