---
tags:
  - iteración
---

# Iteración 08 · Adaptación del guion final

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Iteración 07](ITERACION_07.md) · [Guion v5](Diseno/GUION_PROLOGO_Y_DIALOGOS.md)

**Estado.** Cerrada el 3 de diciembre de 2026 en main. La revisión de juego validada para el cierre fue df76ee4, con Godot 4.7.2. La prueba con mando físico queda pendiente.

**Cierre.** Se reunieron la auditoría visual O-1 a O-3, las ilustraciones y los arreglos N-5, N-6 y N-9 de Kenned. Ver [entregas](#entregas) y [verificación de entrega](#verificación-de-entrega).

**Objetivo.** Llevar al juego todo el [guion v5](Diseno/GUION_PROLOGO_Y_DIALOGOS.md). El recorrido jugable no cambia: las cuatro mesas, sus reglas y el balance de I7 se mantienen salvo los efectos de M1–M3, que se miden en I8-09. La iteración termina cuando cada escena del guion está en el juego o tiene anotado por qué no entra.

## Punto de partida sobre 2d18e7c

Inventario del 3 de diciembre sobre `2d18e7c`: se compararon las secciones del guion con `juego/datos/dialogos/`, `CampanaCasino` y `DialogoNovela`. La revisión fue por sistemas. La comparación línea a línea es la tarea I8-01.

| Parte del guion | En el juego | Falta |
| --- | --- | --- |
| Prólogo P0–P6 (§6) | `prologo.tres` en NVL y ADV, con fondos y CG | Revisar el texto contra la v5 (I8-01) |
| Vestíbulo y anfitriona (§7) | `llegada_vestibulo.tres`, `anfitriona.tres` con oferta, preguntas y pistas | Revisar las condiciones de las pistas y los saludos según `prologo.tono` |
| Jefes, revisitas y recuerdos (§8, I5-11) | Los cuatro jefes con `preguntas_revisita`; los recuerdos están en `fb_*.tres` | Comprobar que el Dueño se puede revisitar antes de la verja. Los recuerdos están en `datos/dialogos/` y no en `recuerdos/`; se dejan ahí |
| Reacciones en partida (§9) | Unos 20 disparadores por jefe en `reacciones.tres` | Revisar el texto de las variantes contra §9.1–§9.4 |
| Otros visitantes (§10) | Amparo, Tobías y Benavides, con tres etapas de porcelana | Comprobar `tobias.estado` y `benavides.estado` después de M1 y M2 |
| Notas examinables (§11) | `notas_casino.gd` y las ilustraciones `nota_*` | Revisar el texto y las variantes de la nota de la entrada según `prologo.farolero` |
| Eventos E1–E5 y decisiones M1–M4 (§12–§13) | Nueve recursos, con las rutas de alba y de sombra (I7-10) | Revisar el texto contra la v5. Los efectos de juego se miden en I8-09 |
| **Finales A y B (§14.1–§14.2)** | `_mostrar_final()` solo muestra un título y «Fin del intento.»; `m4.tres` cierra con una línea por opción | **Las escenas completas** (unas 400–700 palabras cada una), con sus variantes por fichas, `prologo.motivo` e `ignacio.destino`, y la variante con clemencia |
| **Final C (§14.3)** | No existe | La puerta del vestíbulo hacia la entrada mientras `campana.recibida` sea falso, el punto «Volver a casa», la confirmación y la escena |
| Fin del intento (§14.4) | `derrota_v5.tres`, sin condiciones | La variante en que la Coleccionista reclama a Klein si `moral.sombra ≥ 2` |
| Variables (§5) | `historia`, `recibida` y las decisiones en `CampanaCasino` | `campana.gastadas` (fichas propias en M4), `campana.intentos` (ecos) y `prologo.visto` persistente |
| Sistemas de lectura (§5) | Velocidad en Opciones, Auto, Historial de 150 líneas y Saltar (también con Ctrl) | Saltar solo lo ya leído, Ocultar cuadro y Saltar prólogo |
| Ecos de la repetición (§3) | No existen | Las líneas de déjà vu cuando `campana.intentos ≥ 1` |
| Nombre del protagonista (§16) | Fijo: `GuionCasino.PROTAGONISTA` con Klein Moretti; los textos ya usan `{nombre}` | Decisión pendiente de Julio, con el aviso del parecido con *Lord of the Mysteries* |

Todas las ilustraciones que piden los finales ya están en `juego/historia/ilustraciones/`: `vestibulo_amanecer`, `amanecer_joven`, `amanecer_robado`, `amanecer_muelle`, `fichas_dueno`, `klein_dueno`, `reflejo_dueno`, `dormitorio_klein_viejo`, `fachada_casa` y `cg_derrota_manos`.

## Entregas

Usar un ID estable por tarea, un estado vigente y una evidencia verificable o un pendiente concreto. Conservar el historial de implementación en las secciones de detalle.

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I8-01 | Cotejo del guion v5 | Implementada · corregida | [Cotejo](#i8-01--cotejo-del-guion-v5). La revisita pos-M4 (H-01), la presentación de M3 (H-02) y el contraste de las notas (H-08) quedan corregidos. GUT `test_guion_i8.gd`, `test_guion_i8_b.gd` y `test_cierre_i8.gd`. |
| I8-02 | Finales A y B | Implementados · corregidos | Tras M4, «Tomaré su lugar» va al final B y el resto devuelve el control en la sala del Dueño; el portón lleva al final A. Los créditos vuelven al menú sobre fondo oscuro. Capturas `i8_cierre/12_cierre_a_*.png` y GUT `test_cierre_i8.gd` (H-01, H-04 y H-09). |
| I8-03 | Campanadas gastadas y oferta M4 | Verificada | Guardar y cargar tras cada decisión de M1 a M4 no repite fichas, Máscara, sombra ni interludio: `test_guardar_y_cargar_alrededor_de_m1_a_m4_no_duplica_efectos` (H-10). |
| I8-04 | Final C · Volver a casa | Implementado · señalizado | La acera muestra «↓ Volver a casa» en una placa propia y el Plano la marca como salida dorada con la leyenda «Puerta o salida». Capturas `i8_cierre/10_*` y `11_*` (H-08). |
| I8-05 | Derrota según la ruta | Implementada · verificada | La derrota de sombra muestra la CG de la Coleccionista junto a la vitrina de Ignacio. La derrota común conserva el plano de las manos. Captura de la ruta de sombra: i8_finales/13_derrota_coleccionista_140.png. |
| I8-06 | Sistemas de lectura | Implementados · corregidos | Claves por recurso, intervención y huella del texto; escenas armadas en código con nombre propio. Atajos Q/Y historial, F/RB auto, Tab/LB saltar leído y O/X ocultar; Start y Esc en cinemáticas llegan a la pausa. GUT `test_cierre_i8.gd` (H-03, H-05, H-07 y H-10). Mando físico pendiente. |
| I8-07 | Ecos de la repetición | Implementados · flujo corregido | Tras perder, «Revivir el camino» abre el prólogo desde los golpes de P2 con sus ecos; «Nuevo intento» va a la entrada. GUT `test_tras_la_derrota_revivir_el_camino_abre_el_prologo_abreviado` (H-04). |
| I8-08 | Firma de la invitación | Implementada · verificada | La firma vacía usa Klein Moretti la primera vez y el nombre guardado en los siguientes viajes. Permite restaurar el original. Se incluyó la ilustración opcional como recurso. |
| I8-09 | Balance de M1–M3 | Decidido | Julio acepta el 29 % del Dueño con la Máscara de Ignacio como coste de esa decisión. La referencia sin compras sigue en 35 %. No se cambian reglas ni precios. |
| I8-10 | Verificación final | Verificada en df76ee4 | Consultar los [resultados de la revisión combinada](#verificación-de-entrega). |
| I8-11 | Auditoría de diseño, jugabilidad, pruebas y patrones | Cerrada · mando físico pendiente | Auditoría H-01 a H-11 cerrada. N-5, N-6 y N-9 verificados en la revisión combinada. Mando validado con eventos simulados. |
| I8-12 | Auditoría visual de interfaces (Opción A) | Auditada · verificada en df76ee4 | O-1 a O-3 aprobados por el auditor. Se regeneraron las capturas de interfaces sobre la entrega combinada. [Revisión de interfaces](#i8-12--auditoría-visual-de-interfaces). |

## I8-11 · Auditoría de diseño, jugabilidad, pruebas y patrones

**Responsable: Kenned.** Hacer una primera revisión cuando haya un final jugable con su transición desde la exploración o la mesa. Repetirla sobre la misma revisión candidata que se usa en I8-10.

| Área | Qué revisa el auditor |
| --- | --- |
| Diseño visual | Comparar ADV, NVL, decisiones y finales. Revisar jerarquía, encuadre, contraste y foco visible a 1024 × 576 con texto al 100 % y al 140 %. Probar Movimiento reducido y comprobar que las opciones y acciones queden completas. |
| Jugabilidad | Jugar exploración → diálogo → mesa → recompensa → regreso. Anotar dónde se pierde el objetivo, qué interrupciones pesan demasiado y si el jugador recupera el control y el foco al cerrar un diálogo o reanudar. Probar con teclado y eventos de mando. Registrar por separado cualquier sesión con mando físico. |
| Pruebas | Revisar la cobertura existente antes de añadir regresiones. Priorizar guardar y cargar antes y después de una decisión sin duplicar efectos, impedir el final C tras entregar la invitación y detener «Saltar leído» en una elección. Usar capturas para las comprobaciones visuales y GUT para comportamiento y estado. |
| Patrones | Seguir una elección de diálogo y una acción de mesa desde la entrada hasta el guardado. Las escenas y condiciones se declaran en recursos Conversacion, DialogoNovela presenta y emite señales (Observer) y CampanaCasino valida los efectos. La entrada de mesa pasa por Command, State decide qué acción es válida y Strategy concentra las reglas de los crupieres. Referenciar los componentes del [mapa de arquitectura](ARQUITECTURA_Y_PATRONES.md). |

**Entrega.** Registrar por hallazgo la revisión del juego, la pantalla o el archivo y línea, los pasos, una captura o el resultado de la prueba cuando corresponda, el impacto y el criterio para verificar la corrección. Priorizar los fallos que bloquean una ruta, alteran el estado guardado o impiden completar una acción con el control previsto.

## Avance del 3 de diciembre

Registro de implementación previo al cierre de los hallazgos. Consultar [Entregas](#entregas) para el estado vigente.

Rama `iteracion-08`. Godot 4.7.2. Los textos nuevos copian el guion v5. Solo se adaptaron a narración en primera persona las acotaciones que la pantalla necesita leer, como «Bajo los tres peldaños…» o «Su cara parpadea joven…».

- **I8-01.** `test_guion_i8.gd` recorre las 27 conversaciones (sin destinos rotos ni nodos sin entrada, con sus ilustraciones). Un script comparó cada línea entre comillas y cada párrafo `[NVL]` de §6–§14 con el texto del juego: 46 líneas no coincidían. Se restauró lo que faltaba y se anotaron las adaptaciones; el detalle está en [Cotejo del guion v5](#i8-01--cotejo-del-guion-v5). `test_guion_i8_b.gd` comprueba lo restaurado.
- **I8-02.** `m4.tres` sigue §13: la cuenta de fichas, Leonor, la silla con sombra ≥ 2, la respuesta del Dueño a cada opción y su despedida. `final_a.tres` tiene las tres variantes por fichas, las del motivo, las del destino de Ignacio, la línea del tono burlón y la clemencia (sombra 0 e Ignacio liberado). `final_b.tres` elige al siguiente según Ignacio. Al terminar, el cierre «FIN · …» del guion y «Comenzar otro viaje».
- **I8-03.** `CampanaCasino.gastadas` suma una por cada mano iniciada, se guarda con la partida y M4 la muestra como `{campanadas_gastadas}`.
- **I8-04.** Tras pisar el vestíbulo sin entregar la invitación, la acera de la entrada ofrece «Volver a casa». Abre la confirmación de §14.3: «Todavía no» devuelve el control y «Volver a casa» lleva al final C. Al entregar la invitación, el punto desaparece.
- **I8-05.** Con `moral.sombra ≥ 2`, la derrota cambia la vitrina vacía por la Coleccionista. Usa `cg_derrota_manos` porque `cg_derrota_coleccionista` no existe.
- **I8-06.** «Saltar leído» sustituye a «Adelantar»: solo salta líneas mostradas en cualquier intento y se detiene en la primera nueva o en una elección. Lo leído se guarda en `ajustes.cfg`, sección `progreso`. «Ocultar» en la barra o el clic derecho deja ver la ilustración, y cualquier pulsación devuelve el cuadro sin avanzar. «Saltar prólogo» ya existía como «Saltar escena» y se mantiene siempre disponible, no solo tras el primer intento, para no obligar a releerlo en las pruebas con el equipo.
- **I8-07.** Perder suma un intento en `ajustes.cfg`, que sobrevive al borrado de la partida. Los ecos de §3 aparecen con 1, 2 y 3 intentos en P2, P4, P6, el saludo de la anfitriona, el Custodio, la vitrina de la Coleccionista y el Dueño, y en el taller tras la derrota. Las condiciones admiten `a&b` y `sombra==N` / `sombra>=N`.
- **I8-08.** Pantalla **Firma** antes del prólogo de una partida nueva (`casino/interfaz/firma/firma_invitacion.gd`). Tiene el texto de la invitación en grande y translúcido bajo un haz de luz fría, con «D. Ignacio Ferrer» tachado y el nombre nuevo escrito a la vez que se teclea. Debajo, el rótulo «Firma» con su ornamento, dos campos (Nombre y Apellido) con subrayado discontinuo y una línea de luz que sigue al campo enfocado. Los campos empiezan vacíos y la pantalla no anuncia el nombre por defecto: la invitación deja un hueco hasta que se escribe. Si se firma sin escribir nada, se usa Klein Moretti, y un campo vacío toma su parte del nombre del guion. Con mando basta bajar a «Firmar» y pulsar A. Esc o B vacía los campos. Solo admite letras con tildes, espacios, apóstrofos, guiones y puntos, hasta 16 caracteres por campo. El nombre se guarda en la partida y en `ajustes.cfg`. H-04 documenta la pérdida de la firma al volver a firmar en blanco. **Decisión:** Klein Moretti sigue por defecto; el aviso del parecido con *Lord of the Mysteries* queda en §16 del guion para Julio.
- **I8-09.** Medido y decidido: Julio acepta el 29 % de M3 como coste de llevarse a Ignacio; la referencia sin compras queda en 35 %. Ver la tabla siguiente.
- **I8-10.** GUT 426/426 (4.273 aserciones, 44 scripts) sin ventana. 42 capturas de los finales en `juego/exportaciones/qa/i8_finales/` (`tests/qa_finales_i8.gd`) y 28 de la firma, los cierres, la vitrina, las notas nuevas y la victoria completa de la Coleccionista en `juego/exportaciones/qa/i8_firma/` (`tests/qa_i8_firma.gd`), a 1024 × 576 con texto al 100 % y al 140 %. El MCP capturó el menú y la mesa sin cambios visuales.
- **I8-11.** La revisión previa añadió un resumen de cierre y dos sonidos. La auditoría posterior reabrió la presentación y el flujo del cierre en H-04. La firma tiene prueba de foco y de botón B con eventos de mando. Falta la sesión con un mando físico y la segunda pasada sobre la revisión de entrega.
**Simulación I8-09.** 1.000 semillas, margen 6, mismas reglas que I7 (`--grupo=i809 --detalle`).

| Estrategia | Coleccionista | Dueño | Campañas |
| --- | ---: | ---: | ---: |
| Sin compras | 83 % | 35 % | 23 % |
| Sin compras · M2 acepta | 94 % | 34 % | 25 % |
| Sin compras · M3 en la baraja | 83 % | 29 % | 19 % |
| Sin compras · M1, M2 y M3 de sombra | 94 % | 29 % | 21 % |
| Con compras | 99 % | 80 % | 66 % |
| Con compras · M1 firma | 100 % | 81 % | 66 % |
| Con compras · M1, M2 y M3 de sombra | 100 % | 69 % | 57 % |

La campanada de M2 facilita la Coleccionista (83 % → 94 %) sin mover al Dueño. La Máscara de 10 de M3 sube las Quiebras del Dueño de 3,0 a 4,1 por intento y lo deja en 29 %, un punto bajo el objetivo. Se mantiene: es el coste de llevarse a Ignacio, y la ruta sin compras que no lo lleva sigue en 35 %. Las cinco fichas de M1 apenas cambian algo.

**Hallazgos de la primera pasada (I8-11).**

| Hallazgo | Evidencia | Estado |
| --- | --- | --- |
| En el final C la anfitriona salía dos veces: la figura y la de la ilustración del lecho | `11_final_c_lecho_100.png` antes de corregir | Corregido: esas líneas van sin retrato |
| Tres pruebas daban por hecho el saludo sin ecos porque «no:» negaba la condición entera con «&» | GUT, `test_dialogos.gd` | Corregido: `CampanaCasino.cumple` resuelve «&» antes que «no:» |
| El panel de cierre de un final queda casi vacío bajo el rótulo «FIN» | `06_final_a_propias_cierre_140.png` | Corregido: el panel es más bajo (400 en lugar de 526) y añade un resumen del viaje (nombre, campanadas gastadas, sellos, destino de Ignacio, ruta y número de noche) y los créditos. Evidencia: `i8_firma/04_cierre_a_140.png` |
| No hay sonido de pájaros ni de tic | Guion §14.1 y §14.3 | Corregido: `tic.wav` y `pajaros.wav`, sintetizados como el resto del banco. «Tic» suena en E1, en E3 y al cerrar el final C; «Pájaros», al ceder la verja en el final A |

## I8-01 · Cotejo del guion v5

Un script extrajo las líneas entre comillas latinas, los párrafos `[NVL]` y las respuestas de las tablas de §6–§14. Las buscó, normalizadas, en los textos de `datos/dialogos/`, `datos/reacciones/` y los scripts del casino. De unas 900 líneas, 46 no aparecían tal cual. Al revisarlas a mano, las que faltaban de verdad se restauraron; el resto son adaptaciones para la pantalla o falsos positivos (la misma línea con `{meta}` en lugar de la cifra, o con otro formato).

**Restauradas.**

| Escena | Qué faltaba |
| --- | --- |
| §7.1 Oferta | «Tómate tu tiempo. Aquí sobra.» al elegir «Pensarlo un momento» |
| §7.4 Tienda | Las cinco líneas de la anfitriona al abrir la vitrina (al azar, sin repetir la anterior), las tres de compra y la de falta de fichas |
| §8.3 Coleccionista | La línea del maestro tras la victoria si `motivo = ignacio` o `lore.garantia`, y la pregunta posvictoria «¿Qué hará con el sitio de Ferrer?», con sus tres respuestas según `ignacio.destino` |
| §8.4 Dueño | «Pero antes de que salgas, relojero, escucha una última oferta.» al final de la victoria. La revisita «Sigues aquí…». La pregunta «¿Usted puede perder?», que aparece si se preguntó a la anfitriona si puede salir. «¿Por qué no se despide usted de ella?» después de M4 |
| §11 Notas | «Los jugadores» en el vestíbulo, «El péndulo grande» en el pasillo del Custodio y «La caja fuerte» en el del Recaudador, con sus ilustraciones ya existentes (`nota_jugadores`, `nota_pendulo_grande`, `nota_caja_fuerte`) |
| E1 | «Creo que le recuerdas al mayor.», la opción completa «Siga mirándolos. Yo voy a salir.» y el «Ve.» tras la tos |
| E2 | «La boca se mueve, pero quien habla es él…», con la voz en su propio párrafo, y «la caja fuerte de la pared» |
| E3 | «No lo sientas.» |
| E4 sombra | El reproche del Dueño según lo que se hizo: «Cobraste al cadete», «Aceptaste el año del notario», «Dejaste a tu maestro donde estaba». Cada frase aparece solo si se tomó esa decisión |
| E4 alba | «Muchacho. ¿Sigues ahí?», «No te guié por bondad», «Nadie sale», «Lo guardo para el día en que alguien salga» y «No. No me perdones.» |
| M2 | «Uno. No lo quiero.» y «Su palma está tibia; un segundo después ya no.» |
| M3 | «Sin vitrina, sin baraja, sin nada.» y la hija tras la máscara, cada una en su párrafo. La rotura completa y las tres respuestas de la Coleccionista: «Una pieza de diez. Hecha polvo. Vete de mi sala.», «Ahora sí te pareces a nosotros.» y «Qué cruel. Me gusta.» |

Para que las líneas encadenadas de la victoria se lean en el panel de victoria, `GuionCasino.linea_crupier` sigue ahora la cadena de `siguiente` con sus condiciones.

**Adaptaciones y falsos positivos.**

| Escena | Guion | Juego | Motivo |
| --- | --- | --- | --- |
| §8.1, §8.3 Derrota | «La décima campanada.» · «Duodécima campanada.» | «La última campanada.» | Las campanadas cambian con M2 y con la curva de I7; el ordinal fijo podría no coincidir |
| §8.3 Derrota | «Os pondré juntos.» | «Os pondré juntos, a ti y a tu maestro.» | La acción de abrir la vitrina no se muestra; la frase la explica |
| §8.x Victorias | «Doscientos», «Cuatrocientos»… | `{meta}` | La cifra sale de la regla de la mesa |
| E5 | «Cada una dice el suyo» | «Cada una de las Máscaras dice el suyo» | Sin la acotación de la baraja, «cada una» no tiene referente |
| P3 | La tarjeta con el nombre tachado | «tachado» en el texto | El cuadro no muestra tachado; la firma de I8-08 sí lo muestra |
| §9 Reacciones | Once líneas cortas | Iguales en `reacciones.tres` | Falsos positivos: el script solo leía cadenas largas fuera de los diálogos |

## Hallazgos de I8-11

La auditoría de diseño, jugabilidad, pruebas y patrones se hizo sobre 6d06007. Los IDs H-01 a H-11 corresponden al reporte. En este plan, I8-09 conserva el balance de decisiones e I8-10 la verificación final. Los sonidos puntuales son evidencia del avance narrativo. Las rutas de las capturas originales son locales al equipo del auditor.

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| H-01 | Revisita del Dueño después de M4 | Corregido · auditado en eb315b0 y 7dd982e | `casino.gd` `_tras_m4`, `_levantarse` y el portón. GUT `test_m4_*` y un recorrido real desde `_levantarse(true)`: «ocupar» lleva al final B; «solo mis años» permite revisitar al Dueño y el portón abre el final A sin repetir M4. |
| H-02 | Puesta en escena de M3 | Corregido · auditado en eb315b0 y 7dd982e | `m3.tres:13`: `decision: moral` en «hija», con las opciones. `e4.tres:20`: `decision: ruta` en «verdad_guardo». El velo y el estilo dramático se aplican en la elección. |
| H-03 | Aislamiento de «Saltar leído» | Corregido · auditado en eb315b0 y 7dd982e | `clave_linea` = recurso + id + huella del texto; nombres propios para prólogo abreviado, visitantes, avisos, revisitas, derrota por sala y notas. GUT `test_las_escenas_armadas_*` y `test_una_linea_cambiada_*`. Efecto aceptado: el formato nuevo invalida lo leído antes. |
| H-04 | Créditos, reintentos, nombre y contador de noches | Corregido · auditado en 7dd982e | Créditos → menú, viaje contado una vez, firma con nombre guardado y restaurar. «Nuevo intento» conserva el motivo o toma «taller» (N-1) y el prólogo revivido vuelve a elegir sin heredar marcas (N-7). Recorridos del auditor y GUT `test_cierre_i8.gd`. |
| H-05 | Teclado, mando, pausa y foco | Corregido · auditado en 7dd982e · mando físico pendiente | Pausa, foco aislado y restaurado. Atajos también mientras se escribe la línea (N-2) y Esc/B en la firma con una pulsación por `push_input` (N-3). Solo eventos simulados. |
| H-06 | Legibilidad de la firma | Corregido · auditado en f71c8b9 | Capturas `01`–`04` distintas al 100 % y al 140 %, sin solapes; nombre de 16 caracteres cabe en el campo (N-4). |
| H-07 | Anfitriona, Vitrina, barra de lectura y derrota | Corregido · auditado en eb315b0 y 7dd982e | Capturas `05`–`08`: preguntas bajo la franja del HUD, «No disponible» en franja propia, barra con teclas y derrota con retrato. La captura `08` usa una imagen de mesa de prueba (N-6). |
| H-08 | Notas ilustradas y señalización del final C | Corregido · auditado en eb315b0 y 7dd982e | Capturas `09`–`11`: nota legible con contorno y velo; placa «↓ Volver a casa»; salida dorada en el Plano con la leyenda «Puerta o salida». |
| H-09 | Ritmo de E3–E5 y valores del prólogo omitido | Corregido · auditado en 7dd982e | Un interludio por cruce y E5 ante el Dueño. Motivo «taller» si falta, también al reintentar; el final A pasa por `viejo_2 → viejo_taller`. |
| H-10 | Limpieza de GUT y regresiones de guardado | Corregido · auditado en eb315b0 y 7dd982e | GUT 441/441, 4.380 aserciones, 45 scripts, sin huérfanos ni avisos de fugas. Regresión de guardado M1–M4 en `test_cierre_i8.gd`. |
| H-11 | Patrones y metadatos de recursos | Corregido · auditado en eb315b0 y 7dd982e | `git ls-files` incluye los tres `.uid` y `tic.wav.import` / `pajaros.wav.import`. El commit no trae `.import` regenerados ni `default_bus_layout.tres`. |

### Cierre de los hallazgos H-01 a H-11

Revisión de cierre sobre `143f0f8`, con las decisiones de Julio: M3 se mantiene, el motivo canónico al saltar el prólogo es «taller», la firma conserva el nombre entre viajes y la CG de derrota de sombra puede esperar.

- **Ruta.** M4 se ofrece al vencer al Dueño y desde el portón si aún no se oyó. «Tomaré su lugar» lleva al final B; las otras respuestas devuelven el control para revisitar al Dueño y cruzar el portón al final A.
- **Cierre.** El resumen va sobre un velo opaco, sin HUD ni sala. «Volver al menú» empieza otro viaje desde el menú de inicio. El viaje completado se cuenta una sola vez.
- **Derrota.** «Revivir el camino» abre el prólogo desde los golpes de la puerta del taller (P2), donde están los ecos; «Nuevo intento» va a la entrada.
- **Firma.** En blanco firma el nombre guardado del viaje anterior o, en el primero, Klein Moretti. «Restaurar el nombre original» aparece solo si hay un nombre propio. Esc o B vuelve al menú.
- **Lectura y controles.** Claves de «Saltar leído» con huella del texto. El salto se detiene en las elecciones (comprobado en M4). Atajos Q/Y, F/RB, Tab/LB y O/X. Start y Esc en cinemáticas llegan a la pausa; al reanudar, el foco vuelve a la opción pendiente.
- **Ritmo.** Un interludio por cruce, salvo E2 → M2. E5 suena antes de presentar al Dueño.
- **Pruebas.** `tests/test_cierre_i8.gd` (13 pruebas) y ajustes en `test_casino.gd`, `test_novela_i5_10.gd`, `test_superposiciones_i6.gd` y `test_guion_i8_b.gd`. GUT 441/441, 4.380 aserciones, 45 scripts, cero huérfanos.
- **Capturas.** `tests/qa_i8_cierre.gd` genera 24 capturas en `juego/exportaciones/qa/i8_cierre/`: firma vacía, larga, con nombre guardado y con el foco en restaurar; anfitriona con sus diez preguntas; vitrina sin saldo; barra de lectura; derrota; nota; acera; Plano; y cierre A.
- **Pendiente.** Sesión con un mando físico: solo se probaron eventos simulados. La ilustración de la derrota de sombra se incorporó en la revisión de entrega.

### Segunda y tercera pasada (eb315b0, f71c8b9 y 7dd982e)

El auditor repitió H-01 a H-11 sobre `eb315b0`: GUT completo, 24 capturas y scripts propios de recorrido fuera del repositorio. Resultado: 7 corregidos y 4 parciales. Hallazgos nuevos:

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| N-1 | Motivo al reintentar | Corregido · f71c8b9 | `_intento_en_blanco` conserva `CLAVES_PROLOGO` y completa `PROLOGO_POR_DEFECTO`. |
| N-2 | Atajos mientras se escribe la línea | Corregido · f71c8b9 | Tab, F, LB, RB, X, O, Y y Q responden con la línea escribiéndose. |
| N-3 | Esc/B en la firma | Corregido · f71c8b9 | La firma atiende Esc/B en `_input`, antes que el campo en edición. |
| N-4 | Escala de texto en firma, cierre, acera y Plano | Corregido · f71c8b9 | `Tipografia.escala()` y `lectura()`; las 12 parejas de capturas 100/140 difieren. |
| N-5 | Cerrar la ventana en los créditos | Verificado en df76ee4 | `guardar()` no escribe un viaje con `viaje.contado`: cerrar en los créditos o tras «Volver al menú» deja «Entrar al casino» sin «Continuar». Cerrar a mitad del viaje sigue guardando saldo y sala. GUT `test_cerrar_desde_los_creditos_deja_continuar_deshabilitado`, `test_volver_al_menu_tras_los_creditos_tampoco_deja_partida` y `test_cerrar_antes_del_final_sigue_guardando`. |
| N-6 | Evidencia y velo NVL | Verificado en df76ee4 | Decisión de Julio: velo al 70 % con ilustración y al 80 % sobre fondo oscuro sin CG. `refuerzo_texto` mide el percentil 90 de la ilustración bajo la página y, si no llega a 7:1 con el texto, oscurece esa zona (`VeloTexto`). Las 40+ ilustraciones llegan a 7:1 sin refuerzo; la más clara es `verja_alba` (7,3:1), luego `nota_recaudador` (8,4) y `cg_libro_mayor` (9,0). GUT `test_velo_nvl_al_70_con_ilustracion_y_al_80_sin_ella`, `test_todas_las_ilustraciones_llegan_a_7_a_1_con_el_texto` y `test_una_ilustracion_clara_oscurece_la_zona_del_texto`. Capturas a 1024 × 576 al 100 % y 140 % en `juego/exportaciones/qa/i8_velo_nvl/` (`tests/qa_i8_velo_nvl.gd`): verja_alba, nota, fondo oscuro e ilustración blanca de prueba con la sombra activa. |
| N-7 | El prólogo repetido arrastraba elecciones anteriores | Corregido · 7dd982e | `_olvidar_prologo` antes del prólogo completo y del abreviado. Tras «Revivir el camino» y guardar la invitación, `quemo_invitacion` y `farolero_hablo` ya no quedan. |
| N-8 | Texto al 90 % bajo el mínimo | Corregido · 7dd982e | `Tipografia.lectura` aplica `MINIMA` después de escalar: `lectura(16, 0.9) = 16`. |
| N-9 | Saltar el prólogo revivido antes de elegir motivo | Verificado en df76ee4 | Decisión de Julio: si se salta sin elegir, se conserva el motivo anterior; si se elige uno, se usa ese; sin motivo previo, «taller». `_olvidar_prologo` guarda el motivo en `_motivo_previo` y `_completar_prologo` lo repone solo si falta. Las demás elecciones del prólogo siguen sin arrastrarse (N-7). GUT `test_saltar_el_prologo_revivido_conserva_el_motivo_anterior`, `test_elegir_un_motivo_nuevo_en_el_prologo_revivido_lo_usa`, `test_sin_motivo_previo_el_prologo_toma_taller`; `test_repetir_el_prologo_no_arrastra_elecciones_del_intento_anterior` ajustado. |

**Decisiones de Julio.** N-5 se corrige con regresión; N-6 pasa a velo del 70 % con CG y 80 % sin ella, con sombra detrás del texto si una ilustración clara no llega a 7:1; y al saltar el prólogo revivido se conserva el motivo anterior (N-9). GUT 468/468 (47 scripts, 4.569 aserciones, sin huérfanos).

**Verificación de entrega.** Se repitieron las comprobaciones de N-5, N-6 y N-9 en la revisión combinada. La aprobación externa de O-1 a O-3 queda registrada en [I8-12](#i8-12--auditoría-visual-de-interfaces).

### Reparto de pendientes

- **Kenned · primer paquete.** Resolver H-01 a H-05 y aplicar los valores por defecto de H-09 una vez validados por Julio. Entregar una revisión donde funcionen la revisita pos-M4, la decisión moral, el salto y el ciclo créditos → menú → nuevo viaje.
- **Julio · decisiones y diseño.** Validar el motivo canónico si se omite el prólogo, confirmar cómo se conserva o se limpia una firma entre viajes y decidir si el 29 % de M3 se acepta como coste de esa ruta. Revisar la dirección visual de firma, notas, señalización de salida y CG de derrota de sombra.
- **Kenned · segundo paquete.** Aplicar los ajustes H-06 a H-09 aprobados, completar H-10 y H-11, y pedir al auditor que repita los casos afectados sobre la misma revisión. Entregar capturas a 1024 × 576 al 100 % y 140 %, GUT y commit. El mando físico queda registrado como comprobación aparte hasta disponer de uno.

## I8-12 · Auditoría visual de interfaces

El auditor revisó las interfaces sobre `3abea61` («Auditoría Visual de Interfaces y Materialidad»). El menú de inicio y la mesa tienen dirección de arte; el resto se veía plano porque usaba `Libro.caja()` sin radio, sin sombra ni esquineros, botones de 844–1260 px y controles grises de Godot. Se aprobó la Opción A: cuatro primitivas compartidas y el rescate de la Vitrina.

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| UI-01 | Vitrina: globo sobre «Comprar», fichas, detalle y selector planos | Corregido · verificado en 88f6ca8 | `_consejo_tienda` une el rectángulo de todas las fichas; la señal `pieza_consultada` retira el consejo. Fichas con esquinas de 6 px, bisel y hornacina; «Comprar» en latón; celdas del selector con acento de palo. Capturas `01`–`03`; GUT `test_el_consejo_de_la_vitrina_abarca_todas_las_fichas` y `test_elegir_una_pieza_retira_el_consejo`. |
| UI-02 | Libro: cierre, pertenencias, Sonido y avisos | Corregido · verificado en 88f6ca8 | `Libro.panel_casa`, `decorar_marco` y `filete`. Alto mínimo 280 sin retrato y 460 con retrato. El cierre lleva «Volver al menú» en latón, centrado y de 320 px. Capturas `05`–`07`; GUT `test_el_cierre_del_final_tiene_marco_y_boton_principal` y `test_el_libro_ajusta_su_alto_al_contenido`. |
| UI-03 | Deslizadores y etiquetas de Opciones y Sonido | Corregido · verificado en 88f6ca8 | `Libro.estilizar_deslizador`: riel `#13261e`, relleno de latón y pomo de marfil. Etiquetas con DM Sans en papel y oro; foco redondeado en los interruptores. Capturas `04` y `05`; GUT `test_los_deslizadores_tienen_estilo_propio`. |
| UI-04 | Diálogo: historial, respuestas y barra | Corregido · verificado en 88f6ca8 | Velo detrás del historial, esquineros, hablante en versalitas doradas y filete entre entradas. Respuestas con esquinas de 6 px, estado pulsado y rombo en las decisiones morales. Barra separada por «·». Capturas `13` y `14`; GUT `test_el_historial_tiene_velo_y_hablante_propio`. |
| UI-05 | Plano ampliado | Corregido · verificado en 88f6ca8 | Esquineros sobre el panel, tarima tenue, doble filete y aguja de norte. `MarcoCasa.dibujar_esquinas` se comparte con el marco. Captura `15`. |
| UI-06 | Baraja, recompensa y foco cuadrado | Corregido · verificado en 88f6ca8 | Foco del tema con radio 8. Baraja con marco, lomo con sombra y «Volver» de 320 px centrado. Recompensa con esquineros, cita centrada y filete en la cola. Capturas `08` y `09`; GUT `test_el_foco_del_tema_es_redondeado` y `test_la_baraja_cierra_con_un_boton_acotado`. |
| UI-07 | Modal y Lente de la mesa, jerarquía de la firma | Corregido · verificado en 88f6ca8 | `Piezas.relieve` en el cierre y la confirmación del modal y en la Lente, que lleva su icono. «Firmar la invitación» en latón frente a «Restaurar» en verde. «Volver» de Opciones, Créditos, Cómo jugar y Pertenencias acotado a 280 px. Capturas `10`–`12`; GUT `test_la_firma_distingue_la_accion_principal` y `test_el_cierre_del_modal_de_la_mesa_tiene_relieve`. |

Invariantes respetados: el consejo de la tienda sigue visible hasta elegir (`test_consejos.gd`), el cierre mide menos de 526 (`test_guion_i8_b.gd`), el libro cabe en el lienzo (`test_superposiciones_i6.gd`) y los nombres de nodos de la Vitrina no cambian (`test_vitrina.gd`).

El auditor aprobó I8-12 sobre `88f6ca8`. Repitió GUT en limpio (46 scripts, 457/457, 4.471 aserciones, sin huérfanos ni avisos de fugas) y revisó las 30 capturas. Dejó tres observaciones cosméticas, no bloqueantes, que se corrigieron después (GUT 459/459, 4.478 aserciones, sin huérfanos):

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| O-1 | Foco detrás del historial | Auditado y aprobado | Al abrir, el foco pasa a «Cerrar»; las flechas y Re Pág/Av Pág desplazan el historial y no salen del panel; al cerrar vuelve la opción que tenía el foco. Velo a 0,88. GUT `test_el_historial_toma_y_devuelve_el_foco`; captura `14`. |
| O-2 | Anillo de foco recortado en la baraja | Auditado y aprobado | La tira de cada palo es 4 px mayor por cada lado y la fila va en un `MarginContainer` de 4 px. GUT `test_la_tira_de_la_baraja_no_recorta_el_foco`; captura `08`. |
| O-3 | Icono de la Lente y «Volver al casino» | Auditado y aprobado | La Lente usa un glifo de 24 px en latón dibujado por código (`TableroMesa.icono_lente`). «Volver al casino» mide 320 px y va centrado. Capturas `11` y `05`. |

**Segunda auditoría de `I8-12` (3 de diciembre de 2026).** Se generaron las 30 capturas de `tests/qa_i8_interfaces.gd` en Godot 4.7.2, se inspeccionaron `05_libro_sonido_100.png`, `08_vista_baraja_100.png`, `11_mesa_partida_100.png` y `14_dialogo_historial_100/140.png` (confirmando `O-1` a `O-3` sin bloqueantes ni recortes) y se repitió GUT completo en limpio: **459/459 pruebas aprobadas** (4.479 aserciones en 46 scripts). La [verificación de entrega](#verificación-de-entrega) reúne esa revisión y los cambios posteriores de Kenned.

Se apartan del documento: no se asignó `theme = Libro.TEMA` a Vitrina, Libro e historial; las barras se estilan con `Libro.estilizar_desplazamiento` en cada `ScrollContainer`, que no altera el tamaño de letra por defecto. El filete mide 2 px en el lienzo de 1440 porque a 1024 × 576 uno de 1 px desaparecía.

## Ilustraciones de I8

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| cg_derrota_coleccionista | Ilustración de la derrota de sombra | Integrada y verificada | Con sombra ≥ 2, cambia el plano al aparecer «Unos guantes me levantan». [CG de la Coleccionista](juego/historia/ilustraciones/cg_derrota_coleccionista.webp). |
| firma_invitacion | Fondo alternativo para la firma | Disponible como recurso opcional | Carta de la Casa, pluma y lacre en el lado izquierdo. La pantalla jugable conserva el retrato. [Fondo alternativo](juego/historia/ilustraciones/firma_invitacion.webp). |

## Verificación de entrega

La revisión df76ee4 integra los arreglos de Kenned (92a7a93), el cierre de O-1 a O-3 (623adb2) y el acabado de la firma (c5d672a).

- **GUT.** 468 de 468 pruebas aprobadas, 4.572 aserciones y 47 scripts, sin huérfanos ni avisos de fugas.
- **Regresiones de Kenned.** N-5 verifica que los créditos no recrean el guardado y que un viaje en curso se sigue guardando. N-6 verifica el velo de 70 % con CG, de 80 % sin CG y el refuerzo sobre fondos claros. N-9 verifica que saltar el prólogo revivido conserva el motivo previo hasta que se elija otro.
- **Evidencia visual.** 80 capturas de 1024 × 576 al 100 % y al 140 % en juego/exportaciones/qa/i8_entrega_df76ee4/. Incluyen 8 de velo NVL, 30 de interfaces y 42 de recorridos y finales. Se revisaron la verja del alba, el refuerzo en el fondo blanco de prueba, el foco del historial y la CG de la derrota de sombra.

**Pendiente fuera del cierre.** Ejecutar el recorrido con un mando físico y registrar modelo, conexión y recuperación de foco. La entrega cubre teclado y eventos simulados de mando.

## Orden

1. I8-01 primero: la tabla dice cuánto texto falta antes de tocar los finales.
2. I8-03, I8-02 e I8-04 juntas, porque comparten `CampanaCasino` y el cierre de la campaña.
3. I8-05, I8-06 e I8-07 son independientes entre sí.
4. I8-08 cuando Julio decida. I8-09 cuando los efectos de M1–M3 estén confirmados.
5. Resolver los hallazgos abiertos de I8-11. Repetir I8-10 y la auditoría sobre la misma revisión de entrega.

## Restricciones

- No se cambian las reglas de mesa, los precios ni el balance de I7 fuera de I8-09.
- Godot solo sin ventana visible: `--headless` para las pruebas y `--position 30000,30000` para las capturas.
- Versionar los metadatos de recursos nuevos. Mantener fuera los `.import` regenerados sin cambios funcionales, `default_bus_layout.tres`, `Diseno/informe/` ni `Diseno/presentacion/`.

## Herramientas

**MCP de Godot.** Es el fork de Julio ([SrJCBM/godot-mcp](https://github.com/SrJCBM/godot-mcp)), clonado en `D:\godot-mcp` y registrado en el proyecto como servidor `godot` (`claude mcp add --scope local`). Ofrece 20 herramientas, entre ellas `capture_screenshot`, `capture_scene_screenshot`, `run_scene` y `get_debug_output`.

Tiene un cambio local, sin subir: las capturas leen argumentos extra de `GODOT_MCP_EXTRA_ARGS`, configurada como `--position 30000,30000`, para que la ventana de Godot no aparezca en pantalla. `run_project` y `run_scene` todavía abren la ventana visible.

**Revisión del 3 de diciembre.** Se capturaron cuatro escenas: el menú principal (`casino.tscn`), la mesa del Custodio en la demostración (`mesa.tscn` y `principal.tscn`) y un naipe suelto (`carta.tscn`). No se vieron solapamientos ni textos cortados. El naipe sin datos muestra «—» en sus índices, como se espera. El MCP solo captura el primer estado de cada escena; las pantallas internas (salas, diálogos, pausa, finales) se revisan con los scripts QA de `tests/`.
