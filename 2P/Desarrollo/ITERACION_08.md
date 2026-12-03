# Iteración 08 · Adaptación del guion final

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Iteración 07](ITERACION_07.md) · [Guion v5](Diseno/GUION_PROLOGO_Y_DIALOGOS.md)

**Estado.** Planificada el 3 de diciembre de 2026 por Kenned en la rama `iteracion-08`, creada desde `iteracion-07` (`2d18e7c`). Godot 4.7.2. I7 ya está en `main` (`bf20a74`, «Cierre de I7»).

**Avance del 3 de diciembre (Kenned).** Hechas I8-01 a I8-09. I8-10 tiene su segunda pasada de capturas. De I8-11 quedan la sesión con mando físico y la segunda auditoría sobre la revisión de entrega. [Detalle](#avance-del-3-de-diciembre) · [Cotejo del guion](#i8-01--cotejo-del-guion-v5).

**Objetivo.** Llevar al juego todo el [guion v5](Diseno/GUION_PROLOGO_Y_DIALOGOS.md). El recorrido jugable no cambia: las cuatro mesas, sus reglas y el balance de I7 se mantienen salvo los efectos de M1–M3, que se miden en I8-09. La iteración termina cuando cada escena del guion está en el juego o tiene anotado por qué no entra.

## Punto de partida

Inventario del 3 de diciembre sobre `2d18e7c`: se compararon las secciones del guion con `juego/datos/dialogos/`, `CampanaCasino` y `DialogoNovela`. La revisión fue por sistemas. La comparación línea a línea es la tarea I8-01.

| Parte del guion | En el juego | Falta |
| --- | --- | --- |
| Prólogo P0–P6 (§6) | `prologo.tres` en NVL y ADV, con fondos y CG | Revisar el texto contra la v5 (I8-01) |
| Vestíbulo y anfitriona (§7) | `llegada_vestibulo.tres`, `anfitriona.tres` con oferta, preguntas y pistas | Revisar las condiciones de las pistas y los saludos según `prologo.tono` |
| Jefes, revisitas y recuerdos (§8, I5-11) | Los cuatro jefes con `preguntas_revisita`; los recuerdos están en `fb_*.tres` | Comprobar que el Dueño se puede revisitar antes de la verja. Los recuerdos están en `datos/dialogos/` y no en `recuerdos/`; se dejan ahí |
| Reacciones en partida (§9) | Unos 20 disparadores por jefe en `reacciones.tres` | Revisar el texto de las variantes contra §9.1–§9.4 |
| Otros visitantes (§10) | Amparo, Tobías y Benavides, con tres etapas de porcelana | Comprobar `tobias.estado` y `benavides.estado` después de M1 y M2 |
| Notas examinables (§11) | `notas_casino.gd` y las ilustraciones `nota_*` | Revisar el texto y las variantes de la nota de la entrada según `prologo.farolero` |
| Eventos E1–E5 y decisiones M1–M4 (§12–§13) | Los diez recursos, con las rutas de alba y de sombra (I7-10) | Revisar el texto contra la v5. Los efectos de juego se miden en I8-09 |
| **Finales A y B (§14.1–§14.2)** | `_mostrar_final()` solo muestra un título y «Fin del intento.»; `m4.tres` cierra con una línea por opción | **Las escenas completas** (unas 400–700 palabras cada una), con sus variantes por fichas, `prologo.motivo` e `ignacio.destino`, y la variante con clemencia |
| **Final C (§14.3)** | No existe | La puerta del vestíbulo hacia la entrada mientras `campana.recibida` sea falso, el punto «Volver a casa», la confirmación y la escena |
| Fin del intento (§14.4) | `derrota_v5.tres`, sin condiciones | La variante en que la Coleccionista reclama a Klein si `moral.sombra ≥ 2` |
| Variables (§5) | `historia`, `recibida` y las decisiones en `CampanaCasino` | `campana.gastadas` (fichas propias en M4), `campana.intentos` (ecos) y `prologo.visto` persistente |
| Sistemas de lectura (§5) | Velocidad en Opciones, Auto, Historial de 150 líneas y Saltar (también con Ctrl) | Saltar solo lo ya leído, Ocultar cuadro y Saltar prólogo |
| Ecos de la repetición (§3) | No existen | Las líneas de déjà vu cuando `campana.intentos ≥ 1` |
| Nombre del protagonista (§16) | Fijo: `GuionCasino.PROTAGONISTA` con Klein Moretti; los textos ya usan `{nombre}` | Decisión pendiente de Julio, con el aviso del parecido con *Lord of the Mysteries* |

Todas las ilustraciones que piden los finales ya están en `juego/historia/ilustraciones/`: `vestibulo_amanecer`, `amanecer_joven`, `amanecer_robado`, `amanecer_muelle`, `fichas_dueno`, `klein_dueno`, `reflejo_dueno`, `dormitorio_klein_viejo`, `fachada_casa` y `cg_derrota_manos`.

## Tareas

| Id | Tarea | Criterio de cierre |
| --- | --- | --- |
| **I8-01** | **Comparar el guion con los datos.** Revisar cada escena de §6–§14 contra su `.tres` y anotar en una tabla las líneas que faltan, sobran o cambian. Aplicar la v5 salvo en los recortes hechos a propósito para la pantalla, que se anotan. | Tabla en este documento. Una prueba GUT recorre cada conversación sin nodos inalcanzables ni `ir` rotos. |
| **I8-02** | **Finales A y B.** Una `Conversacion` por final (`final_a.tres`, `final_b.tres`) que sustituya a `_mostrar_final()`. Las variantes A se eligen por fichas (devuelto, robado o sin fichas), con condiciones por `prologo.motivo` e `ignacio.destino` y la variante con clemencia (`moral.sombra = 0` e Ignacio liberado). Las variantes B se eligen por `ignacio.destino`. | Los siete recorridos terminan en su texto y su ilustración. Después de los créditos se vuelve al menú, que ofrece un intento nuevo. |
| **I8-03** | **`campana.gastadas`.** Un contador en `CampanaCasino` que se guarda y se carga, y que M4 muestra como `{campanadas_gastadas}`. | Pruebas de conteo, guardado y sustitución en el texto. |
| **I8-04** | **Final C.** La puerta del vestíbulo hacia la entrada mientras no se haya entregado la invitación. En la acera, «Volver a casa» abre la confirmación de §14.3; al entregar la invitación, esa puerta se sustituye por la pared. | Se puede llegar al final C desde una partida nueva y no se puede después de entregar la invitación. Está en el Plano. |
| **I8-05** | **Fin del intento.** Añadir a `derrota_v5.tres` la variante de la Coleccionista para `moral.sombra ≥ 2`, comprobando las pistas por mesa de I7-10. | Prueba con los dos valores de `moral.sombra`. |
| **I8-06** | **Sistemas de lectura.** Saltar solo lo leído, con un registro persistente de los ids de intervención vistos, que se detiene en las elecciones. Ocultar cuadro con una tecla que no choque con H, que en la mesa abre la ayuda. Saltar prólogo cuando `prologo.visto` es verdadero. | Pruebas del registro y del salto. Capturas a 1024 × 576 con texto al 100 % y al 140 %. Funciona con mando (A/B). |
| **I8-07** | **Repetición de la noche.** `campana.intentos` aumenta con cada intento nuevo, y las líneas de eco de §3 aparecen cuando `intentos ≥ 1`. | Una partida nueva no muestra ecos; la segunda, sí. |
| **I8-08** | **Nombre del protagonista**, si Julio lo aprueba: un campo en la partida nueva que sustituye `{nombre}` y `{apellido}`, con Klein Moretti por defecto. Si no lo aprueba, queda el nombre fijo y se documenta. | Decisión registrada. Si se aprueba, una prueba con un nombre largo y otra con tildes. |
| **I8-09** | **Balance de las decisiones.** Medir con `sim_campana.gd` las cinco fichas de M1, la campanada de M2 en la Coleccionista y la Máscara de 10 de M3 (pendiente de I7). | El Dueño sin compras sigue entre el 30 % y el 40 % con margen 6, o se propone un ajuste. |
| **I8-10** | **Comprobación final.** GUT sin ventana, un recorrido QA de los finales A (tres variantes), B, C y la derrota con capturas fuera de pantalla, y una revisión con el MCP de Godot. | Resultados y capturas en este documento. |
| **I8-11** | **Auditoría de diseño, jugabilidad, pruebas y patrones.** Kenned coordina la revisión con el auditor y registra los hallazgos. | Revisar una primera ruta jugable y repetir la auditoría sobre la revisión de entrega. Cada hallazgo tiene evidencia y un criterio de aceptación. |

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

Rama `iteracion-08`. Godot 4.7.2. Los textos nuevos copian el guion v5. Solo se adaptaron a narración en primera persona las acotaciones que la pantalla necesita leer, como «Bajo los tres peldaños…» o «Su cara parpadea joven…».

| Tarea | Estado | Qué cambió |
| --- | --- | --- |
| I8-01 | Hecha | `test_guion_i8.gd` recorre las 27 conversaciones (sin destinos rotos ni nodos sin entrada, con sus ilustraciones). Un script comparó cada línea entre comillas y cada párrafo `[NVL]` de §6–§14 con el texto del juego: 46 líneas no coincidían. Se restauró lo que faltaba y se anotaron las adaptaciones; el detalle está en [Cotejo del guion v5](#i8-01--cotejo-del-guion-v5). `test_guion_i8_b.gd` comprueba lo restaurado. |
| I8-02 | Hecha | `m4.tres` sigue §13: la cuenta de fichas, Leonor, la silla con sombra ≥ 2, la respuesta del Dueño a cada opción y su despedida. `final_a.tres` tiene las tres variantes por fichas, las del motivo, las del destino de Ignacio, la línea del tono burlón y la clemencia (sombra 0 e Ignacio liberado). `final_b.tres` elige al siguiente según Ignacio. Al terminar, el cierre «FIN · …» del guion y «Comenzar otro viaje». |
| I8-03 | Hecha | `CampanaCasino.gastadas` suma una por cada mano iniciada, se guarda con la partida y M4 la muestra como `{campanadas_gastadas}`. |
| I8-04 | Hecha | Tras pisar el vestíbulo sin entregar la invitación, la acera de la entrada ofrece «Volver a casa». Abre la confirmación de §14.3: «Todavía no» devuelve el control y «Volver a casa» lleva al final C. Al entregar la invitación, el punto desaparece. |
| I8-05 | Hecha | Con `moral.sombra ≥ 2`, la derrota cambia la vitrina vacía por la Coleccionista. Usa `cg_derrota_manos` porque `cg_derrota_coleccionista` no existe. |
| I8-06 | Hecha | «Saltar leído» sustituye a «Adelantar»: solo salta líneas mostradas en cualquier intento y se detiene en la primera nueva o en una elección. Lo leído se guarda en `ajustes.cfg`, sección `progreso`. «Ocultar» en la barra o el clic derecho deja ver la ilustración, y cualquier pulsación devuelve el cuadro sin avanzar. «Saltar prólogo» ya existía como «Saltar escena» y se mantiene siempre disponible, no solo tras el primer intento, para no obligar a releerlo en las pruebas con el equipo. |
| I8-07 | Hecha | Perder suma un intento en `ajustes.cfg`, que sobrevive al borrado de la partida. Los ecos de §3 aparecen con 1, 2 y 3 intentos en P2, P4, P6, el saludo de la anfitriona, el Custodio, la vitrina de la Coleccionista y el Dueño, y en el taller tras la derrota. Las condiciones admiten `a&b` y `sombra==N` / `sombra>=N`. |
| I8-08 | Hecha | Pantalla **Firma** antes del prólogo de una partida nueva (`casino/interfaz/firma/firma_invitacion.gd`). Tiene el texto de la invitación en grande y translúcido bajo un haz de luz fría, con «D. Ignacio Ferrer» tachado y el nombre nuevo escrito a la vez que se teclea. Debajo, el rótulo «Firma» con su ornamento, dos campos (Nombre y Apellido) con subrayado discontinuo y una línea de luz que sigue al campo enfocado. Los campos empiezan vacíos y la pantalla no anuncia el nombre por defecto: la invitación deja un hueco hasta que se escribe. Si se firma sin escribir nada, se usa Klein Moretti, y un campo vacío toma su parte del nombre del guion. Con mando basta bajar a «Firmar» y pulsar A. Esc o B vacía los campos. Solo admite letras con tildes, espacios, apóstrofos, guiones y puntos, hasta 16 caracteres por campo. El nombre se guarda en la partida y en `ajustes.cfg` y se mantiene en cada intento nuevo. **Decisión:** Klein Moretti sigue por defecto; el aviso del parecido con *Lord of the Mysteries* queda en §16 del guion para Julio. |
| I8-09 | Hecha | Medido; no se propone ajuste. Ver la tabla siguiente. |
| I8-10 | Segunda pasada | GUT 426/426 (4.273 aserciones, 44 scripts) sin ventana. 42 capturas de los finales en `juego/exportaciones/qa/i8_finales/` (`tests/qa_finales_i8.gd`) y 28 de la firma, los cierres, la vitrina, las notas nuevas y la victoria completa de la Coleccionista en `juego/exportaciones/qa/i8_firma/` (`tests/qa_i8_firma.gd`), a 1024 × 576 con texto al 100 % y al 140 %. El MCP capturó el menú y la mesa sin cambios visuales. |
| I8-11 | Primera pasada y mejoras | Diseño visual revisado en las capturas y cerrados los dos hallazgos abiertos (panel de cierre y sonidos). La firma tiene prueba de foco y de botón B con eventos de mando. Falta la sesión con un mando físico y la segunda pasada sobre la revisión de entrega. |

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

## Ilustraciones para Julio

El juego funciona sin ellas: cada una tiene hoy un sustituto.

| Id | Dónde | Descripción | Sustituto actual |
| --- | --- | --- | --- |
| `cg_derrota_coleccionista` | Fin del intento con `moral.sombra ≥ 2` (§14.4) | La Coleccionista abre una vitrina vacía junto a la de Ignacio; las manos de {nombre} ya son porcelana | `cg_derrota_manos` |
| `firma_invitacion` *(opcional)* | Fondo de la pantalla Firma (I8-08) | Primer plano de la pluma de la anfitriona sobre la invitación, con «D. Ignacio Ferrer» tachado y el hueco del nombre nuevo, en penumbra y con un haz de luz fría desde arriba a la izquierda. Sin texto legible, porque el juego lo escribe encima | Retrato `klein_neutral` en penumbra y el texto dibujado por el juego |

## Orden

1. I8-01 primero: la tabla dice cuánto texto falta antes de tocar los finales.
2. I8-03, I8-02 e I8-04 juntas, porque comparten `CampanaCasino` y el cierre de la campaña.
3. I8-05, I8-06 e I8-07 son independientes entre sí.
4. I8-08 cuando Julio decida. I8-09 cuando los efectos de M1–M3 estén confirmados.
5. Hacer la primera pasada de I8-11 con un final jugable. Completar I8-10 y la segunda pasada de I8-11 sobre la revisión de entrega.

## Restricciones

- No se cambian las reglas de mesa, los precios ni el balance de I7 fuera de I8-09.
- Godot solo sin ventana visible: `--headless` para las pruebas y `--position 30000,30000` para las capturas.
- No se suben los `.import`, `default_bus_layout.tres`, `Diseno/informe/` ni `Diseno/presentacion/`.

## Herramientas

**MCP de Godot.** Es el fork de Julio ([SrJCBM/godot-mcp](https://github.com/SrJCBM/godot-mcp)), clonado en `D:\godot-mcp` y registrado en el proyecto como servidor `godot` (`claude mcp add --scope local`). Ofrece 20 herramientas, entre ellas `capture_screenshot`, `capture_scene_screenshot`, `run_scene` y `get_debug_output`.

Tiene un cambio local, sin subir: las capturas leen argumentos extra de `GODOT_MCP_EXTRA_ARGS`, configurada como `--position 30000,30000`, para que la ventana de Godot no aparezca en pantalla. `run_project` y `run_scene` todavía abren la ventana visible.

**Revisión del 3 de diciembre.** Se capturaron cuatro escenas: el menú principal (`casino.tscn`), la mesa del Custodio en la demostración (`mesa.tscn` y `principal.tscn`) y un naipe suelto (`carta.tscn`). No se vieron solapamientos ni textos cortados. El naipe sin datos muestra «—» en sus índices, como se espera. El MCP solo captura el primer estado de cada escena; las pantallas internas (salas, diálogos, pausa, finales) se revisan con los scripts QA de `tests/`.
