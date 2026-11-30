# Iteración 07 · Balance de campaña, interfaz y arquitectura

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Iteración 06](ITERACION_06.md) · [Balance de campaña](BALANCE_CAMPANA.md)

**Estado.** Planificada el 28 de noviembre de 2026. Base de comparación propuesta: `121ee01`, con Godot 4.7.2 y dos corridas de 370/370 pruebas GUT registradas en [I6](ITERACION_06.md#comprobaciones-previas-del-28-de-noviembre-de-2026).

**Objetivo.** Dar un motivo para elegir cada objeto inicial, hacer que la Coleccionista exija más que el Recaudador y conservar una ruta viable al Dueño sin pasar por la tienda. Mejorar la lectura de la baraja y la claridad de las decisiones en la mesa. Separar las pantallas, la navegación y las reglas para que cada cambio pueda revisarse en el módulo que le corresponde.

## Traspaso de I7

**Responsable del cierre: Kenned.** Continuar desde los cambios de I7 sobre la base local 121ee01. Conservar los resultados ya documentados y repetir las comprobaciones sobre la revisión de entrega.

- Completar I7-02 e I7-03 con 1.000 semillas compartidas por variante, incluyendo una política de compras para la Moneda. Ajustar valores y límites de uno en uno. Conservar la referencia del Dueño sin compras de 30–40 % con margen 6 y reportar márgenes 4 y 8.
- Cerrar I7-04, I7-05 e I7-11 con sus criterios de lectura, foco, desglose y claridad tras el piloto. Revisar I7-09 si la extracción visual de diálogo cabe en el cierre.
- Verificar I7-06, I7-07, I7-08 e I7-10 en la revisión final y usar I7-01 como línea base. Si hay mando físico, registrar exploración, diálogo, pedir, plantarse y foco al reanudar con el protocolo existente. El piloto I6-07 ya tiene sus tres sesiones.
- Actualizar esta tabla y entregar la rama o el commit con los resultados de GUT, las capturas, las simulaciones y los pendientes que queden.

## Entregas

| ID | Entrega | Estado | Cómo comprobarla |
| --- | --- | --- | --- |
| I7-01 | Línea base reproducible | Completada · 1.000 semillas (márgenes 4, 6 y 8) | Registrar revisión, reglas, política de juego y resultados por mesa. Repetir con 1.000 semillas compartidas por variante. |
| I7-02 | Oferta inicial y utilidad de los objetos | Pendiente | Comparar sin objeto, Lente de humo, Sello del prudente y Moneda mellada. Añadir para la Moneda una política que gaste en la tienda y registrar qué compras adelanta y cómo afectan al recorrido. |
| I7-03 | Corona, Sello y curva de las mesas | Pendiente | Comparar Corona sola, Sello solo y ambos bajo la misma política de compras, además de la referencia sin compras. Revisar la progresión Recaudador → Coleccionista → Dueño y la ventaja de cada objeto por separado. |
| I7-04 | Rótulos de las cartas compactas | En curso · insignias implementadas | En «Ver baraja» a 1024 × 576, leer de un vistazo el efecto breve. Comprobar que «Cuenta como N» y «OCULTA · 1–10» se vean completos y que una nota combinada conserve su texto íntegro en el panel de detalle al enfocar la carta. |
| I7-05 | UI/UX y separación de responsabilidades | En curso · coordinadores separados y vista tipada | Revisar la decisión de mesa, el desglose, el inventario y el retorno de pausa. Verificar que la UI emite intenciones, que el controlador ejecuta los comandos y que las pantallas se actualizan con la proyección pública. Ver [alcance y criterios](#i7-05--uiux-y-arquitectura). |
| I7-06 | Accesibilidad a 1024 × 576 | Verificado en ventana | Capturar Opciones al 140 % con Movimiento reducido, DialogoNovela, Libro, Vitrina y Desglose. Comprobar el contenido y las acciones al final de cada panel. |
| I7-07 | Recorrido de campaña y persistencia | Verificado por MCP | Ejecutar por Godot MCP Inicio → Prólogo → Vestíbulo → Custodio → Tienda → Recaudador → Recompensa. Cerrar el proceso, volver a ejecutarlo y usar Continuar. Revisar el registro y contar nodos huérfanos tras cerrar escenas. |
| I7-08 | Datos de reglas y lectura de la esquina inferior | Implementado | Las consultas toman el texto del catálogo de palos. El índice inferior debe distinguirse de la filigrana para valores de uno y dos dígitos y para el signo oculto. |
| I7-09 | Separar puesta en escena de DialogoNovela | Opcional · pendiente | Extraer fondos, efectos y retratos. Verificar el avance rápido, Saltar y Movimiento reducido. |
| I7-10 | Dirección de novela visual y rutas de la Casa | Verificado en Godot | Comprobar NVL a página completa, decisiones M1–M4, ritmo y música, movimiento de retratos, los eventos E1–E5 y las pistas de derrota por mesa. |
| I7-11 | Claridad de Máscaras y objetos tras el piloto | Pendiente | Verificar que se entienda el intervalo antes de decidir y que la tienda indique cómo se activa cada objeto y qué modifica. Ver [alcance de I7-11](#i7-11--claridad-de-máscaras-y-objetos). |

## Decisiones de diseño

- **Ajustar valores y límites primero.** Comparar un parámetro a la vez. En objetos, probar precios, bonos o usos cuando la línea base apunte a ese objeto. En mesas, probar meta o campanadas. Cualquier cambio de regla requiere una decisión posterior.
- **Conservar el 30–40 % del Dueño sin compras** como referencia de simulación entre intentos que llegan a esa mesa, con la política de referencia de margen 6. Informar también cómo cambia el resultado con márgenes 4 y 8. [Objetivo de balance acordado](BALANCE_CAMPANA.md#cambio).
- **Incluir el ajuste visual en I7.** Probar una tipografía mayor y un efecto breve en la carta. El panel de detalle conserva la explicación completa. Revisar los cuatro palos, las Máscaras ocultas y las notas combinadas con capturas de ventana, y comprobar el acceso al detalle por foco. [Hallazgo de I6](ITERACION_06.md#comprobaciones-previas-del-28-de-noviembre-de-2026).

## I7-05 · UI/UX y arquitectura

**Interfaz y experiencia de juego.** Empezar por la mesa y sus pantallas de consulta. Dar prioridad a suma o intervalo, umbral, coste y acciones disponibles para que se puedan leer antes de decidir entre pedir y plantarse. Alinear los avisos de entrada y la navegación del inventario y la pausa. Dejar visible el foco inicial al abrir una pantalla y devolverlo al control anterior, o a una acción válida, al volver o reanudar.

**Separación del código.** Partir de la [arquitectura del juego](ARQUITECTURA_Y_PATRONES.md). Empezar por la frontera entre el controlador y la mesa, donde I6 dejó pendiente tipar la vista pública, y migrar sus consumidores de forma incremental.

| Responsabilidad | Patrón o componente que la resuelve |
| --- | --- |
| Los controles dibujan la vista pública y emiten la intención del jugador. El controlador recibe los cambios de entrada y publica las actualizaciones. | Observer mediante señales de Godot. La proyección de la mano expone el intervalo sin revelar los valores reservados de las Máscaras. |
| El controlador coordina las intenciones y la mesa determina qué acciones admite cada fase. | Command para iniciar, pedir y plantarse. State para fases y transiciones. Las guardas del dominio determinan qué acciones mostrar como disponibles. |
| Las comisiones, retenciones y otras reglas propias del crupier se aplican en el dominio. | Strategy y la fábrica de crupieres. Las pantallas reciben el coste, el estado o el resultado que necesitan mostrar. |
| La navegación coordina la pantalla visible y el retorno del foco. | Reutilizar `PilaPantallas` para identificar la pantalla que recibe entrada. Mantener las decisiones de navegación fuera de las reglas de la partida. |

**Criterios de aceptación.**

- A 1024 × 576 se leen la suma o el intervalo, el umbral y los costes en la mesa sin superposiciones. Guardar capturas durante una decisión y al mostrar el resultado.
- En «Ver desglose» a 1024 × 576, mostrar la cantidad de patrones aplicados, el nombre y el bono individual de cada uno, y distinguirlos de la base, las Velas y la Corona. Comprobar que una mano con cuatro patrones simultáneos muestre todos sin desplazar y que el multiplicador y el aporte coincidan con el resultado del dominio. En Quiebra se muestran cero puntos y ningún patrón aplicado. Al enfocar Racha y Ascenso, verificar que la marca cambie al grupo de cartas que activó cada patrón. En una mano de nueve cartas, comprobar que el valor efectivo sea la cifra principal, que los tres Relojes de Racha queden juntos y que el resaltado mantenga legibles los números de toda la mano. El conteo debe mostrar primero el acumulado previo y sumar el aporte al medidor. Saltar con Espacio o con el botón debe dejar la ventana abierta con el resultado final. Con movimiento reducido, el desglose debe abrir ya completo.
- Completar el recorrido de mesa → pausa → inventario → regreso → reanudar. Registrar el foco al abrir, volver y reanudar con teclado y mando físico, y comprobar que la navegación conserva la mano. Usar el [protocolo de mando](Diseno/PILOTO_I6_07.md#comprobación-técnica-con-mando-físico) como referencia.
- Comprobar con GUT las transiciones, la ejecución de comandos, las reglas de cada crupier y la proyección de Máscaras. Registrar la revisión y actualizar el mapa de responsabilidades en [Arquitectura y patrones](ARQUITECTURA_Y_PATRONES.md).

### Desglose de mano resuelta · Tapete anotado

**Dirección elegida.** El tapete y las cartas resueltas son el centro del desglose. El encabezado identifica al crupier y la mano. El lateral reúne el aporte, el multiplicador, los bonos y el avance hacia la meta. Cada carta muestra su valor efectivo como cifra principal. Si difiere del impreso, este se indica debajo. La suma usa el mismo orden de robo que el tapete y las manos largas se reparten en filas equilibradas.

**Interacción.** Al enfocar un patrón por teclado o mando, o al seleccionarlo con el ratón, una marca de latón identifica las cartas que participaron y una línea explica el patrón. Racha marca el tramo final mínimo que alcanza tres del mismo palo y respeta la Vela ×2. El resaltado atenúa solo la ilustración de las cartas ajenas al patrón. Quiebra conserva las cartas reveladas y explica los cero puntos sin listar bonos. «Volver a la mesa» devuelve el foco a «Ver desglose» cuando sigue disponible.

**Responsabilidades.** El evaluador publica los índices de las cartas que activaron cada patrón y la vista pública los entrega con la mano resuelta. El tapete usa esos datos para el resaltado. La escena de la mesa coordina la apertura y el retorno del foco.

**Evidencia visual.** Godot 4.7.2 sobre `121ee01` con cambios locales. La mano de prueba suma 17 y activa Punto exacto (+3), Ascenso (+2), Mano larga (+2) y Racha (+2). Con base 1 y una Vela aporta 187 puntos (×11). Al enfocar Racha se marcan los tres Relojes finales. [Cuatro patrones a 1024 × 576](juego/exportaciones/qa/i7_historial/tapete_cuatro_patrones_1024x576.png) · [Cuatro patrones a 1280 × 720](juego/exportaciones/qa/i7_historial/tapete_cuatro_patrones_1280x720.png) · [Quiebra](juego/exportaciones/qa/i7_historial/tapete_quiebra_1024x576.png).

**Auditoría de manos largas.** A 1024 × 576, la mano de nueve cartas quedó en filas de cinco y cuatro, con los tres Relojes juntos al final. El Reloj impreso como 4 muestra 3 como cifra principal. En la mano de cinco cartas, los píxeles del valor de una carta ajena a Racha permanecieron idénticos al cambiar el foco y su ilustración se atenuó. [Auditoría anterior](juego/exportaciones/qa/i7_historial/auditoria_anterior_racha_1024x576.png) · [Mano larga corregida](juego/exportaciones/qa/i7_historial/ajuste_mano_larga_racha_1024x576.png) · [Cuatro patrones con valores efectivos](juego/exportaciones/qa/i7_historial/ajuste_cuatro_patrones_1024x576.png).

**Bandeja y conteo animado.** La bandeja rectangular conserva el arte del crupier como fondo tenue y deja espacio para manos largas. Cada palo tiene un acento propio. Durante el conteo, las cartas saltan en orden de robo y sus valores viajan hacia la cuenta. Después se muestran las aportaciones al multiplicador y un breve pulso acompaña el resultado. El medidor distingue el acumulado previo en verde del aporte en dorado. Racha conecta sus cartas con un hilo de latón. [Secuencia grabada](juego/exportaciones/qa/i7_historial/conteo.gif) · [Cuatro patrones](juego/exportaciones/qa/i7_historial/conteo_cuatro_patrones_1024x576.png) · [Meta alcanzada con ambos tramos](juego/exportaciones/qa/i7_historial/conteo_meta_alcanzada_1024x576.png).

**GUT.** 373 de 373 pruebas. La regresión del conteo comprueba que Espacio restaure el aporte, complete el medidor y devuelva el foco a «Volver a la mesa» con el desglose abierto. Se añadió una regresión para la lectura, el orden y el contraste de la mano de nueve cartas. Se comprobó que Racha marque solo el tramo final, que Ascenso marque toda la mano, que la Vela doble pueda completar la Racha con otra carta y que el foco vuelva al cerrar. La prueba con mando físico sigue pendiente.

### Revisión visual de las pantallas

- **Naipes y baraja.** Marco con filigrana, textura de cartulina, valores en las esquinas y un acento por palo. En tamaño compacto, la insignia de diferencia facilita leer los Relojes y la de intervalo identifica una Máscara oculta. El panel de detalle conserva la explicación completa.
- **Mesa.** Sellos de patrones con estado y puntos de progreso, anillo que representa las campanadas restantes, barra dorada en el boleto y botones de acción con relieve.
- **Portada, pausa y opciones.** Sello de foco en las tarjetas del menú y un diseño común para los interruptores.
- **Exploración y diálogo.** Plano de pergamino, aviso junto a la interacción, puerta del este con cuarterones y caja de diálogo con esquinas de latón.
- **Tienda y recompensa.** Grabados distintos para los servicios, retrato de la Anfitriona en la vitrina, barras por palo y confirmación dorada tras elegir la carta. Antes de elegir, el botón indica qué falta para habilitarlo.

La revisión quedó documentada con 21 capturas a 1024 × 576. Hay 17 pantallas numeradas y cuatro vistas adicionales de campanadas y desglose. Las capturas vigentes se mantienen en `i7_auditor` y la evidencia anterior enlazada se consolidó en `i7_historial`. [Portada, exploración y mesa](juego/exportaciones/qa/i7_auditor/vista_general_1.png) · [Baraja, tienda y recompensa](juego/exportaciones/qa/i7_auditor/vista_general_2.png) · [ZIP de las 17 pantallas](juego/exportaciones/qa/i7_auditor/La_Ultima_Mesa_revision_UI_I7.zip) · [21 capturas en Figma](https://www.figma.com/design/FtJBoUubQ3lC4jlsZ9RxNq?node-id=71-3968).

**Retoques finales.** El texto al pie del naipe deja espacio para el número de la esquina. Se comprobó con el 9 de Relojes y el 10 de Velas con Racha ×2. La Vela funde el óvalo oscuro con la cartulina y la tienda usa el retrato transparente de La Anfitriona. Opciones, inventarios y baraja comparten el estilo redondeado y el indicador de foco de sus botones anchos.

**Estados comprobados.** En la recompensa, enfocar permite previsualizar y elegir habilita «Añadir a la baraja». Se verificaron ambos estados. Tras los retoques pasaron 373 de 373 pruebas GUT, en 39 scripts y con 3.360 aserciones, en Godot 4.7.2 sobre `121ee01` con los cambios locales de I7. El mando físico y las tres sesiones con jugadores continúan pendientes en I6-07. [Recompensa sin elección](juego/exportaciones/qa/i7_auditor/16_recompensa_sin_elegir.png) · [Recompensa tras elegir](juego/exportaciones/qa/i7_auditor/17_recompensa_carta_elegida.png).

### Auditoría técnica del 29 de noviembre de 2026

- En el desglose, los botones de patrón ajustan su altura al espacio anterior al acumulado. La interfaz admite cinco filas en la prueba sintética. En una partida, Punto exacto y Al filo son excluyentes, así que el máximo sigue siendo cuatro patrones simultáneos.
- Los naipes estrechos reservan el ancho real del «10» y desplazan la insignia a la zona superior de la ilustración cuando falta espacio. La recompensa dirige el foco a una acción disponible y la baraja conserva el foco en la carta al pulsar Interactuar. La vitrina oculta el retrato mientras se elige una carta y el inventario comprueba la lista real de objetos, incluida la Lente.
- El conteo conserva la preferencia de movimiento y elimina su botón al terminar. Las celebraciones tienen prioridad sobre el realce al enfocar. Los fundidos de diálogo se cancelan cuando se reemplazan y las tareas que esperan el siguiente frame comprueban que su control siga en el árbol.
- Audio incorpora pulsos de tono ascendente para el conteo, efectos de recompensa, compra y derrota, curva cuadrática de volumen, limitador de salida y atenuación suave de música y ambiente durante el diálogo. Los fundidos de puerta, pista y bocadillo respetan el movimiento reducido. El plano distingue objetivo, ubicación, salas superadas y cerradas, y representa muebles y puntos de interacción en la vista de sala.
- Casino hereda el tema compartido y los botones de modal usan su variante. El controlador inyecta operaciones a los estados de la mesa y tramita el uso de la Lente como comando. La comprobación de guardado reutiliza el resultado mientras coincidan la ruta, la fecha y el tamaño del archivo. En Windows se comprobó que un guardado reemplaza al anterior y que no deja el temporal tras el reemplazo.

La revisión en ventana se hizo a 1024 × 576 en Godot 4.7.2. La cruceta simulada bajó desde una carta sin elegir a «Seguir sin carta». Pasaron 380 de 380 pruebas GUT, con 3.397 aserciones en 39 scripts. El mando físico y las tres sesiones de I6-07 siguen pendientes. [Foco en recompensa](juego/exportaciones/qa/i7_auditor/validacion_foco_recompensa.png) · [Selector de tienda](juego/exportaciones/qa/i7_auditor/validacion_selector_tienda.png) · [Plano con progreso](juego/exportaciones/qa/i7_auditor/validacion_plano_con_progreso.png).

La galería de Figma enlazada arriba conserva las capturas de la revisión visual anterior.

### Separación de Casino y MesaUI

Casino coordina las transiciones entre exploración, narrativa y mesa. La traducción de datos guardados, las intenciones según la pantalla activa, la presentación de la exploración y la continuación de cinemáticas se resolvieron en componentes independientes. La pila de pantallas guarda y recupera el foco de pausa y baraja.

MesaUI conecta las señales, envía los comandos y coordina la revelación y la respuesta a cada jugada. El tablero construye y actualiza los controles con la vista pública. El módulo de consultas prepara el reglamento, la ampliación de carta y el desglose. Los puntos de entrada de ambas escenas se conservan. [Arquitectura de I7](ARQUITECTURA_Y_PATRONES.md#separación-de-coordinadores-en-i7).

La comprobación gráfica comparó 22 estados a 1024 × 576 antes y después de la separación. Las 22 capturas coincidieron píxel por píxel. El recorrido incluyó pausa, baraja, tienda, exploración, mesa y recompensa. En Godot 4.7.2 pasaron 380 de 380 pruebas GUT, con 3.397 aserciones en 39 scripts.

### Proyección pública tipada

`ControladorMesa` publica una instantánea `VistaPublicaMesa` con tipos para cartas, intervalo, acciones disponibles, patrones, resultado y resumen del intento. `MesaUI`, la revelación, el tablero y el desglose consumen esa instantánea. Los naipes compartidos con la tienda y los simuladores conservan el formato de diccionario mediante adaptadores.

La prueba de regresión comprueba que una Máscara todavía oculta conserva sus valores nulos en la instantánea anterior, incluso después de revelar la mano. Una copia de la vista se puede modificar sin alterar la instantánea. En Godot 4.7.2 pasaron 381 de 381 pruebas GUT, con 3.413 aserciones. Las 22 capturas volvieron a coincidir a 1024 × 576. El recorrido con nueve cartas comprobó los resaltados de Racha y el retorno del foco al cerrar el desglose.

### Accesibilidad, recorrido y naipes

**Accesibilidad.** En una ventana de 1024 × 576 se activó Movimiento reducido y se seleccionó el 140 % desde Opciones. El ajuste de tamaño se aplicó al cuerpo del diálogo. Libro, Vitrina y Desglose conservaron su tipografía propia con esas opciones activas. Se inspeccionaron las capturas y se comprobaron los límites del párrafo largo del Libro, el efecto y el botón de compra en la Vitrina, y las cuatro filas del Desglose con su avance hacia la meta. [Opciones](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/00_opciones.png) · [Diálogo](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/01_dialogo_novela.png) · [Libro](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/02_libro.png) · [Libro con texto largo](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/02b_libro_texto_largo.png) · [Vitrina](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/03_vitrina.png) · [Desglose](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/04_desglose.png).

**Recorrido.** Godot MCP ejecutó `res://tests/qa_i7_revision.tscn` con `run_scene` y leyó ambas fases con `get_debug_output`. Se avanzó desde Inicio y el Prólogo hasta el Vestíbulo, se venció al Custodio, se compró una Lente en la Vitrina, se venció al Recaudador y se añadió una carta. Tras cerrar y volver a ejecutar, «Continuar» recuperó la sala, dos sellos, una Lente y 25 cartas. Se usaron repartos fijos y meta 1 para reproducir el flujo. Las dos fases registraron cero advertencias, errores y nodos huérfanos adicionales. La prueba usa una ranura exclusiva de QA y la elimina al terminar la carga. [Escena de QA](juego/tests/qa_i7_revision.tscn) · [Consola del recorrido](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/mcp_recorrido.log) · [Consola de carga](juego/exportaciones/qa/i7_auditor/validacion_accesibilidad/mcp_carga.log).

**Naipes y reglas.** El índice inferior usa un recuadro oscuro y una cifra clara. La filigrana deja libre esa esquina en los tamaños que muestran el índice. Las consultas toman la explicación de cada palo y el texto de la Vela de Racha doble del catálogo. [Catálogo de palos](juego/datos/cartas/palos.gd).

La corrida final en Godot 4.7.2 pasó 382 de 382 pruebas GUT con 3.419 aserciones. Incluye una prueba que comprueba la separación entre el «10», el nombre del palo y el rótulo de efecto, además del signo «?» de una Máscara oculta.

## Orden de trabajo y evidencia

1. **Repetir la línea base** con el [simulador de campaña](juego/tests/sim_campana.gd). Mantener las semillas, las reglas y la política de recompensas comparables entre variantes. Registrar cuántos intentos llegan a cada mesa, cuántos la superan y cuántos terminan la campaña.
2. **Aislar las hipótesis de I5.** Medir si el Sello sigue destacando al inicio bajo la misma política. Para la Moneda, registrar fichas ganadas, gastadas y compras efectivas. Para Corona y Sello, registrar cuántos intentos consiguen comprarlos y medir su efecto individual antes de evaluar la combinación. [Simulaciones de I5](ITERACION_05.md#simulación-de-la-campaña).
3. **Comparar la curva de dificultad.** Además de las victorias por mesa, registrar Quiebras y campanadas restantes para distinguir dónde se concentra el salto. Si una variante mejora la progresión, comprobar el rango sin compras y revisar el efecto con los objetos antes de incorporarla. Registrar qué variantes se adoptan o descartan y por qué. Si se cambian parámetros, volver a simular y ejecutar GUT.
4. **Trabajar la interfaz y sus dependencias.** En I7-04, guardar capturas de los rótulos antes y después a 1024 × 576. En I7-05, revisar primero la jerarquía de la mesa y el flujo de pausa, y después verificar el mismo recorrido al migrar la vista pública y sus consumidores.
5. **Contrastar con partidas humanas.** Usar el [piloto I6-07](Diseno/PILOTO_I6_07.md) para observar elección inicial, comprensión de efectos y primera compra. Para evaluar la tensión de la Coleccionista y el Dueño hacen falta partidas que lleguen a esas mesas. Registrar revisión, mesa, objetos, compras y resultado de esas partidas.

I6-07 se cerró el 30 de noviembre con tres sesiones. Para I7 quedan los hallazgos sobre la primera lectura de la Máscara, el uso del Plano y la distinción entre efectos activos y automáticos. [Resultados del piloto](Diseno/PILOTO_I6_07.md#hallazgos-para-i7).

## I7-10 · Dirección de novela visual y rutas de la Casa

- **Lectura.** NVL ocupa casi toda la pantalla con un velo al 70 %. Añade párrafos hasta encontrar una marca de página nueva y permite desplazar la página si se llena. ADV conserva el retrato, la placa y el diálogo al pie. Un rombo dorado indica que se puede avanzar.
- **Ritmo.** La escritura hace pausas breves en la puntuación y se puede completar con una pulsación. El guion puede cortar o atenuar música y ambiente en cada intervención. Los paneos, el pulso de lectura y los movimientos cortos de retratos se suprimen con Movimiento reducido.
- **Decisiones.** M1–M4 y la bifurcación del Farolero tienen opciones centradas, velo oscuro y un sonido propio. Las preguntas normales mantienen su formato compacto. Las cuatro decisiones morales requieren elegir para continuar. El juego conserva en la partida las decisiones y sus consecuencias.
- **Campaña.** E1–E5 usan las ilustraciones existentes y alternan NVL con ADV para las conversaciones. E4 lee la ruta del alba o de sombra. E5 consulta el destino de Ignacio. M4 abre uno de cuatro cierres. La derrota intercala una pista de La Anfitriona según la mesa.
- **Balance pendiente.** El guion incorpora las cinco fichas de M1, una campanada en la Coleccionista para M2 y una Máscara de 10 al llevar a Ignacio en M3. Medir su efecto en la curva junto a I7-02 e I7-03. [Guion de eventos y decisiones](Diseno/GUION_PROLOGO_Y_DIALOGOS.md#12-eventos-de-novela-visual).

**Capturas a 1024 × 576 con texto al 140 %.** [NVL con cuatro párrafos](juego/exportaciones/qa/i7_auditor/novela/01_nvl_hospicio_140.png) · [M4 con cuatro decisiones](juego/exportaciones/qa/i7_auditor/novela/02_m4_cuatro_decisiones_140.png) · [Cierre de sombra](juego/exportaciones/qa/i7_auditor/novela/03_cierre_medianoche.png) · [Opciones normales en ADV](juego/exportaciones/qa/i7_auditor/novela/04_adv_opciones.png).

**Comprobación del 29 de noviembre de 2026.** Godot 4.7.2 sobre 121ee01 con los cambios locales. Pasaron 386/386 pruebas GUT con 3.493 aserciones en 39 scripts. El recorrido comprueba las cinco escenas, las decisiones con cambio de ruta, la persistencia de sus consecuencias y las cuatro pistas. En una ventana real se verificaron el avance por clic, el desplazamiento por rueda al llenarse la página y la lectura inmediata con Movimiento reducido. El recorrido visual liberó sus nodos al cerrar.

## I7-11 · Claridad de Máscaras y objetos

Los tres participantes de I6-07 consultaron Ayuda al resolver una Máscara y llegaron al Gabinete con el Plano. Una ficha confundió la Llave con la Lente de humo y dos identificaron la condición de la Corona con dudas sobre la unidad del bono. [Resultados del piloto](Diseno/PILOTO_I6_07.md#resumen-de-las-tres-sesiones).

1. **Primera Máscara.** Revisar el consejo existente y ajustar el texto junto a «Total posible». Explicar que cada Máscara oculta aporta de 1 a 10 al intervalo y que el valor exacto se revela al plantarse o al usar una Lente de humo. El aviso debe aparecer en la primera ocasión cuando los consejos estén habilitados, conservar el foco y dejar activas las acciones de mesa. Verificar una y dos Máscaras, el uso de la Lente y la revelación al plantarse. Entregar el commit, capturas a 1024 × 576 con texto normal y al 140 %, y resultados GUT.
2. **Activación de objetos.** En la tienda y el inventario, aclarar si el efecto es automático o manual y qué cifra modifica. La Corona añade +2 al multiplicador al plantarse con una Máscara oculta en una mano válida. La Lente requiere activación y se consume al revelar las Máscaras. Mantener los precios, bonos y reglas de mesa durante este ajuste.
3. **Orientación y confirmación.** Conservar el Plano como referencia y comprobar que el Gabinete se identifique al obtener el primer sello. Revisar la señal visual o sonora de activación de reliquias y la claridad del mensaje al agotar campanadas.

## Línea base de simulación (`I7-01`, 29 de noviembre de 2026)

Ejecución de `res://tests/sim_campana.gd` en Godot 4.7.2 (`--headless --semillas=1000`, recompensas omitidas, Vela de Racha ×2 activa) sobre las reglas vigentes de `datos/mesas/mesas_campana.tres`:

| Estrategia | Margen | Custodio | Recaudador | Coleccionista | Dueño | Campañas ganadas |
|---|---:|---:|---:|---:|---:|---:|
| Sin objeto ni compras | 4 | 875/1000 (88 %) | 692/875 (79 %) | 669/692 (97 %) | 291/669 (43 %) | 29 % |
| Inicial Lente | 4 | 891/1000 (89 %) | 703/891 (79 %) | 677/703 (96 %) | 295/677 (44 %) | 30 % |
| Inicial Sello del prudente | 4 | 917/1000 (92 %) | 789/917 (86 %) | 779/789 (99 %) | 404/779 (52 %) | 40 % |
| Inicial Moneda mellada | 4 | 875/1000 (88 %) | 692/875 (79 %) | 669/692 (97 %) | 291/669 (43 %) | 29 % |
| Inicial Lente, luego Corona y Sello | 4 | 891/1000 (89 %) | 829/891 (93 %) | 829/829 (100 %) | 790/829 (95 %) | 79 % |
| Sin objeto ni compras | 6 | 887/1000 (89 %) | 779/887 (88 %) | 735/779 (94 %) | 253/735 (34 %) | 25 % |
| Inicial Lente | 6 | 913/1000 (91 %) | 802/913 (88 %) | 757/802 (94 %) | 261/757 (34 %) | 26 % |
| Inicial Sello del prudente | 6 | 950/1000 (95 %) | 892/950 (94 %) | 878/892 (98 %) | 379/878 (43 %) | 38 % |
| Inicial Moneda mellada | 6 | 887/1000 (89 %) | 779/887 (88 %) | 735/779 (94 %) | 253/735 (34 %) | 25 % |
| Inicial Lente, luego Corona y Sello | 6 | 913/1000 (91 %) | 906/913 (99 %) | 906/906 (100 %) | 871/906 (96 %) | 87 % |
| Sin objeto ni compras | 8 | 811/1000 (81 %) | 658/811 (81 %) | 507/658 (77 %) | 49/507 (10 %) | 5 % |
| Inicial Lente | 8 | 824/1000 (82 %) | 666/824 (81 %) | 513/666 (77 %) | 47/513 (9 %) | 5 % |
| Inicial Sello del prudente | 8 | 912/1000 (91 %) | 812/912 (89 %) | 743/812 (92 %) | 97/743 (13 %) | 10 % |
| Inicial Moneda mellada | 8 | 811/1000 (81 %) | 658/811 (81 %) | 507/658 (77 %) | 49/507 (10 %) | 5 % |
| Inicial Lente, luego Corona y Sello | 8 | 824/1000 (82 %) | 821/824 (100 %) | 821/821 (100 %) | 738/821 (90 %) | 74 % |

**Lectura rápida para `I7-02` e `I7-03`:**
- **Dueño sin compras (margen 6):** `253/735 (34 %)`, dentro del objetivo `30–40 %`. Con margen 4 sube a `43 %` (a costa de caer en el Recaudador a `79 %`), y con margen 8 cae a `10 %`.
- **Inversión de dificultad Recaudador → Coleccionista:** Sin compras (márgenes 4 y 6), la Coleccionista supera al Recaudador en tasa de paso (`94 %` vs `88 %` en margen 6; `97 %` vs `79 %` en margen 4). Sigue haciendo falta endurecer ligeramente a la Coleccionista frente al Recaudador.
- **Objetos iniciales y combo de tienda:** El **Sello del prudente** sigue siendo el claro ganador inicial (`38 %` campañas ganadas en margen 6 frente a `26 %` de Lente y `25 %` sin objeto). La combinación **Lente + Corona + Sello** dispara las victorias al `87 %` (`96 %` en el Dueño). La **Moneda mellada** coincide con `Sin objeto` porque `sim_campana.gd` aún no simula compras con las fichas ganadas.
