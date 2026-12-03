# Iteración 08 · Adaptación del guion final

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Iteración 07](ITERACION_07.md) · [Guion v5](Diseno/GUION_PROLOGO_Y_DIALOGOS.md)

**Estado.** Planificada el 3 de diciembre de 2026 por Kenned en la rama `iteracion-08`, creada desde `iteracion-07` (`2d18e7c`). Godot 4.7.2. I7 sigue sin unirse a `main`, a la espera de la revisión de Julio.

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
