---
tags:
  - evidencia
---

# Validación de I11 sobre `b79a623` (I11-02, I11-04 e I11-05)

Registro de validación técnica y preparación de casos de prueba para **I11-02** (Casual y primera mesa), **I11-04** (Finales A–D y guardado) e **I11-05** (Economía y respuesta del Gabinete), ejecutado sin modificar el código del juego (`2P/Desarrollo/juego/`). [Plan de I11](../ITERACION_11.md) · [Cierre de I10](../ITERACION_10.md)

- **Revisión validada:** `b79a623` (`Registra el cierre de I10 y el plan de validacion de I11`)
- **Motor:** Godot `4.7.2.stable.official.ed1daf0bf` · GUT `9.7.1`
- **Fecha:** 18 de diciembre de 2026
- **Alcance ejecutado:** verificación automatizada (GUT + escenarios headless + simulación económica en `sim_campana.gd`) y preparación de la batería de casos manuales con etiquetas explícitas de dependencia (`[JUGADOR NUEVO]` y `[DUALSENSE FÍSICO]`).

---

## Integración de I11

- **Revisión de juego `8722ec8`.** Incorpora las correcciones de mando de `8de40c1` y añade regresiones para H11-01 y H11-02. GUT pasó **584/584 pruebas en 55 scripts**, con **5606 aserciones**, tanto en la corrida de entrega como en la verificación previa a la integración.
- **H11-01 (F-D4).** `Continuar` vuelve a abrir la cinemática de Vera. La prueba automatizada llega al cierre D y comprueba que se borra el guardado. El ejecutable de Windows también reanudó la cinemática después de cerrar y volver a abrir la ventana con un perfil aislado.
- **H11-02 (G-02 y G-03).** Cancelar un detalle recupera el contador, y el texto refleja el resultado del servicio aplicado. Además de GUT, una comprobación en ventana verificó las dos líneas visibles a 1024 × 576 al 140 %.
- **Build Windows 0.2.0.** `LaUltimaMesa-I11.exe` quedó en `2P/Desarrollo/juego/exportaciones/` del worktree de Codex que contiene `8722ec8`. SHA-256 `9f78bce14563ca17a7022ba3483b8297e9a6c96c3672d57e60eaece2566fc561`. Evidencia local en `i11-smoke.log`, `i11-gut.log` e `i11-vitrina.log` de esa carpeta.
- **Pendiente.** H11-03 queda para la primera sesión observada de Casual. Falta repetir con DualSense físico, recorrer A–D en Windows y observar las decisiones de compra con un jugador nuevo. Las secciones siguientes conservan los resultados históricos de Antigravity sobre `b79a623` y `8de40c1`.

---

## Resumen de verificación automatizada (`b79a623`)

| Bloque | Scripts / comando | Resultado | Aserciones / detalle |
| --- | --- | --- | --- |
| Inicio, Custodio, Final D, guion, Vitrina y guardado | `test_inicio_i10.gd`, `test_reglas_custodio_i10.gd`, `test_final_d_i10.gd`, `test_guion_jugable_i10.gd`, `test_vitrina.gd`, `test_guardado.gd` | **73/73 pasan** | 536 aserciones · 10.3 s |
| Cierre I8, finales A–C, guion, campaña y orientación | `test_cierre_i8.gd`, `test_guion_i8.gd`, `test_guion_i8_b.gd`, `test_casino.gd`, `test_ayuda_objetivo.gd` | **68/68 pasan** | 1.158 aserciones · 13.6 s |
| Escenarios dirigidos headless (I11-02, I11-04, I11-05) | Verificación de flujo Casual + omitir prólogo, `Continuar` tras interrumpir Final D / Final B, Final C y Vitrina/encargo | **3 hallazgos detectados** | Ver sección de hallazgos (H11-01 a H11-03) |
| Simulación económica I11-05 | `sim_campana.gd --grupo=i10 --semillas=500 --margen=6 --detalle` (base I9/I10 vs servicios a 3/4/4) | **Completada** | Ver tabla en I11-05 |

---

## Hallazgos registrados

> Ningún archivo de código del proyecto fue editado; los hallazgos quedan documentados para su corrección en el frente de código correspondiente.

### H11-01 · `Continuar` tras elegir «Ir con ella.» en Final D no reanuda el cierre y deja abierto el portón hacia Final A

- **Tarea:** I11-04 (Finales A–D y guardado)
- **Gravedad:** Media
- **Revisión:** `b79a623`
- **Pasos para reproducir:**
  1. Cumplir los requisitos del Final D (`superadas == 4`, `restauradora_pregunta_1..3`, `transacciones_gabinete >= 3`, `restauradora.confianza = "si"`, `moral.sombra < 2`, `decision.m4 = "propias"` o `"ninguna"`).
  2. Entrar en el Gabinete (`tienda`), elegir **«Ir con ella.»** (`historia:final.d`). El juego guarda la partida en `tienda` con `final.d = "si"` y abre la cinemática `final_d.tres`.
  3. Interrumpir antes de concluir la cinemática (Pausa → «Volver al inicio» o cerrar la ventana).
  4. En el menú de inicio, pulsar **Continuar**.
  5. *(Desvío)* Sin volver a hablar con Vera, salir del Gabinete, ir a la sala del Dueño y cruzar el portón del norte.
- **Resultado esperado:** Al continuar una partida donde ya se confirmó `final.d = "si"` dentro del Gabinete, la salida de servicio debería reanudarse (o impedir cruzar el portón hacia Final A).
- **Resultado observado:**
  - `Continuar` deja al visitante parado en `tienda` sin cinemática ni diálogo (`cinematica.activa: false`, `dialogo.visible: false`), porque `continuar()` (`casino.gd:348-359`) llama a `entrar("tienda")`, mientras que `_ofrecer_final_d()` solo se invoca al cruzar la puerta en `interactuar("puerta")` (`casino.gd:470-471`) o al volver a hablar con Vera (`_taller()`).
  - Si tras `Continuar` el jugador sale del Gabinete y cruza el portón del norte, `GuionCasino.final_tras_m4(campana)` (`guion_casino.gd:159-160`) solo consulta `decision.m4` y reproduce **`final_a.tres`** aunque `historia["final.d"] == "si"`.
- **Evidencia:**
  - Salida headless sobre `b79a623`:
    - `[D-Continuar] Tras elegir Ir con ella -> final.d:si cinematica.activa:true guardado existe:true`
    - `[D-Continuar] Tras Continuar -> sala:tienda cinematica.activa:false dialogo.visible:false`
    - `[D-Continuar] Si tras Continuar cruza porton del norte -> cinematica:res://datos/dialogos/final_a.tres`
  - Código señalado: [casino.gd](../juego/casino/casino.gd#L348-L359), [casino.gd](../juego/casino/casino.gd#L470-L471) y [guion_casino.gd](../juego/casino/guion_casino.gd#L159-L160).
  - Nota de cobertura: `test_final_d_i10.gd::test_la_eleccion_sobrevive_al_guardado` prueba reentrar por puerta desde `pasillo_recaudador`, no `Continuar` desde `tienda`.

### H11-02 · El progreso del encargo desaparece en la Vitrina al consultar una pieza y cancelar, y la confirmación de servicio usa futuro en una línea muy larga

- **Tarea:** I11-05 (Economía y respuesta del Gabinete)
- **Gravedad:** Baja (usabilidad / *Progress* y *State*)
- **Revisión:** `b79a623`
- **Pasos para reproducir:**
  1. Con `historia:restauradora.plan` activa (tras `pregunta_1_encargo`), abrir la Vitrina del Gabinete. Observar que la franja inferior muestra `Encargo de la Restauradora · 0/3 transacciones`.
  2. Seleccionar cualquier objeto o servicio (ej. Lente de humo) para ver su detalle.
  3. Cancelar y volver al catálogo con `Esc` o `○`.
  4. Seleccionar un servicio de baraja (ej. «Ajustar valor −1»), elegir una carta válida (ej. 5 de Llaves) y confirmar la compra.
- **Resultado esperado:**
  - Al volver al catálogo sin comprar, el avance del encargo (`n/3 transacciones`) sigue visible para orientar la decisión.
  - Al confirmar un servicio, el texto refleja la operación ya aplicada en pasado/resultado y cabe holgadamente en dos renglones incluso a 1024 × 576 al 140 %.
- **Resultado observado:**
  - Al abrir el detalle (`_elegir()`, `vitrina_gabinete.gd:188`), `confirmacion.text` se limpia (`""`) y `_volver_al_catalogo()` (`vitrina_gabinete.gd:244-254`) no restaura `_progreso_encargo()`. Tras cancelar con `Esc`/`○`, la franja inferior queda completamente vacía hasta completar otra compra o reabrir la Vitrina.
  - Tras confirmar el servicio «Ajustar valor −1» sobre 5 de Llaves, la segunda línea dice en futuro (`Pasará a 4.`) y alcanza 99 caracteres dentro de `confirmacion.size = Vector2(860, 56)`, con riesgo de salto a 3.ª línea o recorte al 140 %.
- **Evidencia:**
  - Salida headless sobre `b79a623`:
    - `[Vitrina] Al abrir -> confirmacion:"Restauradora: «...»\nEncargo de la Restauradora · 0/3 transacciones"`
    - `[Vitrina] Al elegir lente -> confirmacion:""`
    - `[Vitrina] Al cancelar detalle (Esc/O) -> confirmacion:""`
    - `Con carta 5 -> confirmacion:"Restauradora: «Tijeras. Quieto… quieto… Uno menos. Lo pequeño a veces llega más lejos.»\n5 de Llaves · Pasará a 4. · −5 fichas · Saldo 20 · Encargo de la Restauradora · 1/3 transacciones" lineas:2`
  - Código señalado: [vitrina_gabinete.gd](../juego/casino/interfaz/vitrina/vitrina_gabinete.gd#L184-L254).

### H11-03 · En modo Casual, la presentación del Custodio omite el anexo `CifrasMesa` y no indica el total de campanadas antes de sentarse

- **Tarea:** I11-02 (Primera sesión de Casual y Visual Novel)
- **Gravedad:** Baja (observación de usabilidad a contrastar con jugador nuevo)
- **Revisión:** `b79a623`
- **Pasos para reproducir:**
  1. Iniciar Nueva partida en modo **Casual**, firmar y omitir el prólogo («Saltar escena»).
  2. Entregar la invitación a la anfitriona y avanzar hasta la sala del Custodio.
  3. Hablar con el Custodio antes de tomar asiento.
- **Resultado esperado:** El jugador nuevo distingue con claridad umbral (17), meta (200) y presupuesto de campanadas (10) antes de sentarse, igual que en Visual Novel.
- **Resultado observado:**
  - En Casual, `_presentar_jefe()` (`casino.gd:738-745`) desactiva el anexo visual `CifrasMesa` (`tiene_anexo_cifras: false`) y usa `EntradaCasual.custodio()` (`entrada_casual.gd:51-56`), cuya línea menciona 17 y 200 pero **no indica cuántas campanadas (10)** tiene la mesa. Las 10 campanadas solo aparecen ya sentado en la mesa (tras cerrar el modal «Escucha antes de la primera mano, relojero.»).
  - Nota adicional: omitir el prólogo Casual con «Saltar escena» completa correctamente `motivo = "taller"` y la orientación en `entrada → vestibulo → pasillo_custodio → custodio` guía sin bloqueos; `AjustesJuego.prologo_visto()` permanece en `false` al saltarse antes de `llegada`.
- **Evidencia:**
  - Salida headless sobre `b79a623`:
    - `Prologo casual activo:true resource:prologo_casual permite_omitir:true`
    - `Tras saltar prologo -> sala:entrada motivo:taller prologo_visto: ajuste prologo_visto:false`
    - `Custodio Casual -> resource:custodio_casual tiene_anexo_cifras:false`
    - `Mesa abierta:true modal reglas visible:true · Tras Entendido -> foco en Iniciar mano:true · Primera mano iniciada -> campanadas:9 cartas:2`
  - Código señalado: [casino.gd](../juego/casino/casino.gd#L738-L745) y [entrada_casual.gd](../juego/casino/dialogos/entrada_casual.gd#L51-L56).

### Observación verificada sin fallo · `Continuar` tras interrumpir Final B (`decision.m4 = "ocupar"`)

- **Tarea:** I11-04
- **Revisión:** `b79a623`
- **Verificación:** Al elegir «Tomaré su lugar» en M4, se guarda `decision.m4 = "ocupar"` y arranca `final_b.tres`. Si se interrumpe con Pausa → «Volver al inicio» y se pulsa **Continuar**, el jugador reaparece en `dueno`, la orientación indica `"Cruza el portón del norte."`, y cruzar el portón reproduce `final_b.tres`, muestra `FIN · DESENLACE B`, borra el guardado y «Volver al menú» devuelve a `"Entrar al casino"`. (Comportamiento consistente, aunque distinto al disparo inmediato tras M4; conviene cubrirlo en la pasada manual.)

---

## Matriz de casos de prueba preparados

Etiquetas de bloqueo/requisito físico:
- **`[AUTO]`**: Validado en `b79a623` mediante GUT y/o ejecución headless.
- **`[JUGADOR NUEVO]`**: Requiere sesión observada con una persona sin experiencia previa en el juego (no sustituible por automatización).
- **`[DUALSENSE FÍSICO]`**: Requiere mando DualSense conectado por USB/Bluetooth en la build de Windows para validar entrada real, glifos y foco.

### 1. I11-02 · Casual, Visual Novel y primera mesa del Custodio

| Caso | Modo | Qué validar y pasos | Criterio de aceptación | Estado (`b79a623`) | Requisitos manuales |
| --- | --- | --- | --- | --- | --- |
| **C-01** | Casual | Nueva partida → elegir **Casual** → firmar (blanco o nombre+apellido) → **Saltar escena** en el prólogo → seguir pistas hasta sentarse con el Custodio. | Llega al Custodio sin ayuda externa; orientación coherente en `entrada → vestibulo → pasillo_custodio → custodio`; sin cinemática de llegada en vestíbulo. | Flujo verificado `[AUTO]`; observación de comprensión pendiente | `[JUGADOR NUEVO]` |
| **C-02** | Casual | Hablar con el Custodio → **Tomar asiento** → leer modal «Escucha antes de la primera mano, relojero.» → cerrar con «Entendido» (o `Esc`/`○`) → iniciar primera mano. | Foco inicial en «Entendido»; al cerrar, foco vuelve a «Iniciar mano»; primera mano cobra 1 campanada (9 restantes) y reparte 2 cartas. Evaluar impacto de **H11-03** (ausencia de `CifrasMesa`). | Verificado `[AUTO]` (ver H11-03) | `[JUGADOR NUEVO]` `[DUALSENSE FÍSICO]` |
| **C-03** | Casual | Jugar manos ante el Custodio hasta provocar o presenciar una Quiebra y una mano válida; consultar **Cómo jugar** si duda. | El jugador explica con sus palabras: **umbral (17)**, **quiebra (0 puntos)**, **coste de iniciar mano (1 campanada)** y **avance a la meta (200)**. Registrar tiempo hasta 1.ª mano, ayudas externas y momento en que abre Cómo jugar. | Pendiente de sesión real | `[JUGADOR NUEVO]` |
| **C-04** | Visual Novel | Nueva partida → **Visual Novel** → omitir prólogo → cinemática de llegada al vestíbulo → recepción completa → Custodio con anexo `CifrasMesa` → modal de reglas → primera mano. | Comparar tiempo hasta la primera mano y comprensión frente a Casual (C-01 a C-03). | Flujo base cubierto `[AUTO]` (`test_inicio_i10`, `test_reglas_custodio_i10`) | `[JUGADOR NUEVO]` `[DUALSENSE FÍSICO]` |
| **C-05** | Ambos | Desactivar sonido y vibración (o silenciar canales) y jugar una mano con Quiebra y un Punto exacto. | La respuesta visual (cuenta, quiebra, avance de meta y campanadas) comunica el resultado sin depender de audio ni háptica (*State/Progress*, `dvj-Videojuego-jugador-Interfaz.pdf`). | Pendiente de revisión visual en ventana | `[JUGADOR NUEVO]` `[DUALSENSE FÍSICO]` |

**Plantilla breve de registro para sesión I11-02 (`[JUGADOR NUEVO]`):**
- Participante · Modo (Casual / VN) · Revisión/Build · Dispositivo (Teclado / DualSense)
- Tiempo hasta primera mano: `___ min ___ s` · ¿Omitió prólogo?: sí/no · Ayudas externas: `0 / detalle` · ¿Cuándo abrió Cómo jugar?: `___`
- Explicación con sus palabras: Umbral (`___`) · Quiebra (`___`) · Meta (`___`)
- Si se atasca: proponer **una sola pista breve** junto al objetivo, acción o medidor que causó la duda.

### 2. I11-04 · Finales A–D, guardado, Continuar y créditos

| Caso | Ruta | Qué validar y pasos | Criterio de aceptación | Estado (`b79a623`) | Requisitos manuales |
| --- | --- | --- | --- | --- | --- |
| **F-A1** | Final A (`propias` / `ninguna` / `todas`) | Vencer al Dueño → M4 → elegir «Recupero solo mis años» (o «No toco nada» / «Me las llevo todas») → volver a la sala del Dueño → cerrar y **Continuar** → cruzar portón del norte → créditos → **Volver al menú**. | `Continuar` restaura la sala del Dueño sin repetir M4; portón abre `final_a.tres` con variantes de fichas/motivo/Ignacio; cierre `FIN · DESENLACE A`; guardado borrado y menú muestra «Entrar al casino». | Verificado `[AUTO]` (`test_cierre_i8`, `test_guion_i8`) | `[DUALSENSE FÍSICO]` (confirmar en build Windows) |
| **F-B1** | Final B (`ocupar`, sombra ≥ 2) | Llegar a M4 con `moral.sombra >= 2` → elegir «Tomaré su lugar» → dispara `final_b.tres` directo → créditos → **Volver al menú**. | Transición directa sin pasar por portón; cierre `FIN · DESENLACE B` («La Casa tiene un nuevo Dueño.»); guardado borrado; regreso a menú limpio. | Verificado `[AUTO]` | `[DUALSENSE FÍSICO]` |
| **F-B2** | Final B + Continuar interrumpido | En F-B1, pausar durante `final_b.tres` → «Volver al inicio» → **Continuar** → cruzar portón del norte → completar créditos. | `Continuar` vuelve a `dueno` con `decision.m4 = "ocupar"`, el portón dispara `final_b.tres` y el cierre limpia el guardado. | Verificado `[AUTO]` | `[DUALSENSE FÍSICO]` |
| **F-C1** | Final C (sin entregar invitación) | En `entrada`, antes de entregar la invitación, interactuar con la salida hacia casa → probar «Todavía no» (vuelve el control) y luego «Volver a casa» → cierre en silencio con `tic` → **Volver al menú**. | Solo disponible sin invitación; cierre `FIN · DESENLACE C` («No entraste. La Casa esperó.») con audio en silencio; regreso a menú limpio. | Verificado `[AUTO]` | `[DUALSENSE FÍSICO]` |
| **F-D1** | Final D completo (3 transacciones + 3 preguntas + sombra < 2) | Completar 3 preguntas a Vera + 3 transacciones pagadas en Gabinete → charla al entrar con 3 sellos (`restauradora.confianza`) → tras M4 (`propias` o `ninguna`, sombra ≤ 1) volver al Gabinete → probar «Todavía no.» (conserva oferta) → hablar de nuevo y elegir «Ir con ella.» → `final_d.tres` + sonido `gaviotas` → créditos → **Volver al menú**. | Charla suena una vez; «Todavía no.» no bloquea; «Ir con ella.» abre cocina + salida con Vera; `FIN · DESENLACE D` («Saliste por la puerta de servicio.»); guardado borrado y regreso a menú. | Verificado `[AUTO]` (`test_final_d_i10`) | `[DUALSENSE FÍSICO]` |
| **F-D2** | Final D · Caso de rechazo (`todas`) | Cumplir requisitos de D (o confianza previa) pero elegir «Me las llevo todas» en M4 → volver al Gabinete. | Vera rechaza una sola vez (`restauradora.rechazo`), no ofrece la salida de servicio; el portón sigue llevando a Final A. | Verificado `[AUTO]` (`test_final_d_i10`) | `[DUALSENSE FÍSICO]` |
| **F-D3** | Final D · Bloqueo por sombra = 2 | Cumplir preguntas y 3 transacciones con `moral.sombra = 2` → entrar al Gabinete tras 3.º sello. | No suena la charla y queda `restauradora.sin_charla` (no se reabre en el intento). | Verificado `[AUTO]` (`test_final_d_i10`) | `[DUALSENSE FÍSICO]` |
| **F-D4** | Final D + `Continuar` tras elegir «Ir con ella.» | En F-D1, elegir «Ir con ella.», interrumpir `final_d.tres` (Pausa → Volver al inicio o cerrar) y pulsar **Continuar**. | **FALLA en `b79a623` (H11-01):** `Continuar` queda en `tienda` sin reanudar `final_d.tres` y cruzar el portón lleva a Final A. | **Falla `[AUTO]` (H11-01)** | Revalidar tras fix + `[DUALSENSE FÍSICO]` |

### 3. I11-05 · Economía y respuesta del Gabinete

| Caso | Foco | Qué validar y pasos | Criterio de aceptación | Estado (`b79a623`) | Requisitos manuales |
| --- | --- | --- | --- | --- | --- |
| **G-01** | Encargo de Vera | Tras 1.º sello, hablar con Vera → «Preguntar…» → 1.ª pregunta hasta `pregunta_1_encargo` → abrir Vitrina. | `restauradora.plan` se activa justo en `pregunta_1_encargo`; la Vitrina muestra `Encargo de la Restauradora · 0/3 transacciones` (y `de Vera` tras 3.ª pregunta). | Verificado `[AUTO]` (`test_final_d_i10`) | `[JUGADOR NUEVO]` `[DUALSENSE FÍSICO]` |
| **G-02** | Coste, saldo, efecto y confirmación | Seleccionar una reliquia (ej. Lente de humo, 6 fichas) y un servicio (ej. Ajustar valor −1, 5 fichas sobre carta válida) → confirmar ambos. | Antes de confirmar muestra precio y saldo resultante; tras confirmar cobra una vez, actualiza saldo y avanza `n/3 transacciones`. Revisar **H11-02** (texto en futuro y longitud al 140 %). | Parcial `[AUTO]` (ver H11-02) | `[JUGADOR NUEVO]` `[DUALSENSE FÍSICO]` |
| **G-03** | Persistencia del avance al cancelar | Con encargo activo, abrir detalle de una pieza y cancelar con `Esc` / `○`. | **FALLA en `b79a623` (H11-02):** la franja inferior queda vacía y oculta el contador `n/3` hasta comprar o reabrir la Vitrina. | **Falla `[AUTO]` (H11-02)** | Revalidar tras fix + `[DUALSENSE FÍSICO]` |
| **G-04** | Rechazos sin cobro ni transacción | Intentar comprar sin saldo suficiente; intentar Retirar o Ajustar la Máscara de Ignacio; intentar Retirar con 12 cartas o Bajar carta de valor 1. | No descuenta fichas, no incrementa `transacciones_gabinete`, explica motivo y mantiene voz de la Restauradora (`sin_fichas` / `ignacio`). | Verificado `[AUTO]` (`test_vitrina`, `test_guion_jugable_i10`, `test_final_d_i10`) | `[DUALSENSE FÍSICO]` |
| **G-05** | Decisión económica real y servicios 3/4/4 | Observar en partida real si el jugador elige 3 compras útiles antes del Dueño o evita sistemáticamente los servicios (Retirar 4 / +1 5 / −1 5). Si los evita, comparar con rebaja a **3/4/4** y repetir una partida. | El jugador explica coste, saldo, efecto y avance del encargo; completa 3 tratos útiles antes del Dueño sin sentirse forzado a compras inútiles. | Simulación base vs 3/4/4 completada `[AUTO]` (tabla abajo); partida real pendiente | `[JUGADOR NUEVO]` |

---

## Evidencia económica I11-05 (simulación `sim_campana.gd`, revisión `b79a623`)

Corridas sobre las mismas 500 semillas (`--grupo=i10 --semillas=500 --margen=6 --detalle`) comparando precios vigentes (Retirar 4 / +1 5 / −1 5) frente a la rebaja candidata a **3/4/4** (`--cambio=objeto.eliminar.precio=3 --cambio=objeto.subir.precio=4 --cambio=objeto.bajar.precio=4`):

| Estrategia | Variante | Recaudador | Dueño | Campañas ganadas | ≥3 trans. antes del Dueño | Saldo medio (C / R / Co / D) | Gasto medio |
| --- | --- | ---: | ---: | ---: | ---: | --- | ---: |
| Sin compras | Base / 3-4-4 | 388/442 (88 %) | 102/320 (32 %) | 20 % | 0/320 | 23.0 / 34.6 / 47.5 / 66.8 | 0.0 |
| Corona y Sello | Base / 3-4-4 | 425/442 (96 %) | 330/423 (78 %) | 66 % | 0/423 | 23.0 / 20.1 / 22.1 / 37.4 | 23.5 |
| Solo servicios | Base (4/5/5) | 387/442 (88 %) | 133/349 (38 %) | 27 % | 349/349 | 23.0 / 19.8 / 32.4 / 52.3 | 12.4 |
| Solo servicios | Rebaja (3/4/4) | 406/442 (92 %) | 137/367 (37 %) | 27 % | 367/367 | 23.0 / 22.2 / 34.9 / 54.8 | 9.7 |
| Corona, Sello y servicios | Base (4/5/5) | 425/442 (96 %) | 363/424 (86 %) | 73 % | 424/424 | 23.0 / 20.1 / 15.1 / 24.7 | 34.7 |
| Corona, Sello y servicios | Rebaja (3/4/4) | 423/442 (96 %) | 361/422 (86 %) | 72 % | 422/422 | 23.0 / 19.9 / 15.4 / 27.0 | 32.6 |

**Lectura para I11-05:**
- La rebaja a **3/4/4** conserva exactamente la tasa contra el Dueño en la política mixta con Corona y Sello (**86 %** en ambas) y en Corona+Sello sin servicios (**78 %**), sin desbalancear el final.
- En la política de solo servicios, 3/4/4 mejora el paso por el Recaudador de **88 % a 92 %** (+19 intentos) al dejar más saldo disponible (+2.4 fichas de media tras el Recaudador) y en la política mixta amplía la adopción del tercer servicio (`bajar`: 362 → 401 intentos).
- Queda pendiente contrastar en sesión con **`[JUGADOR NUEVO]`** (caso **G-05**) si los jugadores evitan los servicios a 4/5/5 antes de decidir si aplicar la rebaja.

---

## Contraste contra `8de40c1` mediante copia aislada (18 dic 2026)

Se verificaron las ramas y commits locales en modo solo lectura: la revisión más reciente de Codex es **`8de40c1`** (`Corrige acciones contextuales y prepara la build de Windows I11`, en `deska/1--Trabaja-I11-01-e-I11-03--Prepara-la-build-de-Windows-y-c--93701a15`). Todavía **no** existe una revisión posterior con correcciones para H11-01, H11-02 o H11-03.

### Procedimiento en copia aislada
1. Extraer `2P/Desarrollo/juego` de `8de40c1` con `git archive --format=zip 8de40c1 2P/Desarrollo/juego` en una carpeta temporal fuera del repositorio (`scratch/rev_8de40c1`), sin tocar `main`, `ITERACION_11.md` ni el worktree de Codex.
2. Importar recursos en headless: `Godot_v4.7.2-stable_win64_console.exe --headless --editor --path <copia>/2P/Desarrollo/juego --import`.
3. Ejecutar los 11 scripts GUT de I11-02/I11-04/I11-05 y el script repetible de contraste (`contrastar_i11_casos.gd`) para `F-D4`, `G-03`, `G-02` y `C-01`/`C-02`/`C-04`.

### Resultados de GUT sobre `8de40c1`
- **11 scripts · 142/142 pruebas pasan · 1.705 aserciones · 26.8 s** (`test_inicio_i10`, `test_reglas_custodio_i10`, `test_final_d_i10`, `test_guion_jugable_i10`, `test_vitrina`, `test_guardado`, `test_cierre_i8`, `test_guion_i8`, `test_guion_i8_b`, `test_casino`, `test_ayuda_objetivo`).
- Respecto a `b79a623` (141/141, 1.694 aserciones), `8de40c1` añade la prueba `test_aviso_de_sala_cierra_con_circulo_o_escape` y dos aserciones de `_aviso_salir` en `test_vitrina.gd` (I11-03).

### Contraste de H11-01, H11-02 y H11-03 en `8de40c1`

| Hallazgo / Caso | Estado en `b79a623` | Estado en `8de40c1` | Evidencia obtenida en copia aislada de `8de40c1` | Requisitos manuales tras corrección |
| --- | --- | --- | --- | --- |
| **H11-01 · `F-D4`** (`Final D + Continuar`) | Falla | **Persiste (Falla)** | `tras_ir_con_ella_cin=true \| guardado=true` → `tras_continuar_sala=tienda \| reanuda_cin=false \| conv=ninguna` → `si_cruza_porton_conv=res://datos/dialogos/final_a.tres`. `8de40c1` no modifica `casino.gd` ni `guion_casino.gd`. | `[DUALSENSE FÍSICO]` (revalidar en build Windows tras fix) |
| **H11-02 · `G-03` y `G-02`** (`Vitrina: encargo al cancelar y texto de servicio`) | Falla (`G-03`) / Parcial (`G-02`) | **Persiste (Falla / Parcial)** | `8de40c1` sí actualiza `_aviso_salir` en `vitrina_gabinete.gd` (`Esc · volver al mostrador` → `Esc · volver al catálogo` → `Esc · volver al mostrador`), pero mantiene `confirmacion_elegir=""` y `confirmacion_tras_cancelar=""` (**G-03 falla**). En **G-02**, el servicio sobre 5 de Llaves sigue devolviendo `5 de Llaves · Pasará a 4. · −5 fichas · Saldo 20 · Encargo de la Restauradora · 1/3 transacciones` (`linea2_len=97`, `contiene_futuro_pasara=true`). | `[JUGADOR NUEVO]` (`G-02`) · `[DUALSENSE FÍSICO]` (`G-02`, `G-03` a 1024 × 576 al 100 % y 140 %) |
| **H11-03 · `C-01` / `C-02` vs `C-04`** (`Casual omite CifrasMesa y 10 campanadas`) | Parcial | **Persiste (Parcial)** | En **Casual**: `prologo=prologo_casual`, `ori_entrada="Entra por la puerta principal, al norte."`, `cin_vestibulo=false`, `custodio_res=custodio_casual`, `anexo_CifrasMesa=false`, `menciona_campanadas_10=false`, `modal_reglas=true`, `foco_iniciar=true`, `mano1_ok=true`. En **VN**: `anexo_CifrasMesa=true`, `modal_reglas=true`, `foco_iniciar=true`, `mano1_ok=true`. | `[JUGADOR NUEVO]` (`C-01` a `C-05`) · `[DUALSENSE FÍSICO]` (`C-02`, `C-04`, `C-05`) |

---

## Batería preparada para repetir en la revisión corregida de Codex (`F-D4`, `G-03` y `C-01` a `C-05`)

Para repetir el contraste, extraer una copia aislada de la revisión objetivo `<rev>`. Desde `8722ec8`, las regresiones de H11-01 y H11-02 forman parte de `test_final_d_i10.gd`. El script de contraste citado en el paso 3 fue auxiliar y queda fuera del repositorio.

```powershell
# 1. Extraer copia aislada de <rev> e importar en Godot 4.7.2
git archive --format=zip --output=<tmp>\juego.zip <rev> 2P/Desarrollo/juego
Expand-Archive -Path <tmp>\juego.zip -DestinationPath <tmp> -Force
& $GodotExe --headless --editor --path "<tmp>\2P\Desarrollo\juego" --import

# 2. Repetir los 11 scripts GUT
& $GodotExe --headless --path "<tmp>\2P\Desarrollo\juego" -s addons/gut/gut_cmdln.gd `
  -gtest=res://tests/test_inicio_i10.gd -gtest=res://tests/test_reglas_custodio_i10.gd `
  -gtest=res://tests/test_final_d_i10.gd -gtest=res://tests/test_guion_jugable_i10.gd `
  -gtest=res://tests/test_vitrina.gd -gtest=res://tests/test_guardado.gd `
  -gtest=res://tests/test_cierre_i8.gd -gtest=res://tests/test_guion_i8.gd `
  -gtest=res://tests/test_guion_i8_b.gd -gtest=res://tests/test_casino.gd `
  -gtest=res://tests/test_ayuda_objetivo.gd -gexit

# 3. Repetir contraste dirigido (F-D4, G-03, G-02, C-01, C-02, C-04)
& $GodotExe --headless --path "<tmp>\2P\Desarrollo\juego" --script "<ruta>\contrastar_i11_casos.gd"
```

### Checklist de repetición y división automatizable vs manual

| Caso | Qué debe pasar en la revisión corregida | Ejecución automatizada (`[AUTO]`) | Qué requiere **`[JUGADOR NUEVO]`** | Qué requiere **`[DUALSENSE FÍSICO]`** |
| --- | --- | --- | --- | --- |
| **F-D4** *(H11-01)* | Tras elegir «Ir con ella.», interrumpir `final_d.tres` y pulsar **Continuar**: reanuda `final_d.tres` (o bloquea el portón hacia Final A) y al completar créditos borra el guardado y vuelve a «Entrar al casino». | Repetible con `contrastar_i11_casos.gd` + `test_final_d_i10.gd`. | No requiere. | Confirmar pausa → «Volver al inicio» → **Continuar** y regreso a menú con mando en build Windows. |
| **G-03** *(H11-02)* | Con `restauradora.plan` activa, abrir detalle de una pieza y cancelar con `Esc`/`○`: el contador `Encargo de la Restauradora · n/3 transacciones` sigue visible y `_aviso_salir` vuelve a `volver al mostrador`. En `G-02`, confirmación de servicio en resultado/pasado y legible en 2 renglones. | Repetible con `contrastar_i11_casos.gd` + `test_vitrina.gd`. | En `G-02`/`G-05`, comprobar que entiende coste, saldo, efecto y avance del encargo. | Repetir apertura, cancelación con `○`, retorno de foco y legibilidad a 1024 × 576 (100 % y 140 %). |
| **C-01** | Casual → firmar → «Saltar escena» en prólogo → llegar al Custodio sin ayuda externa; orientación coherente en cada sala. | Flujo de salas y orientación repetible con `contrastar_i11_casos.gd`. | **Obligatorio:** observar si llega al Custodio sin ayuda externa y medir tiempo. | Opcional (validable también con teclado). |
| **C-02** *(H11-03)* | Custodio Casual muestra umbral (17), meta (200) y 10 campanadas antes de sentarse (o vía `CifrasMesa`), abre modal de reglas, «Entendido»/`○` devuelve foco a «Iniciar mano» y la 1.ª mano cobra 1 campanada. | Comprobación de `anexo_CifrasMesa`/texto, modal, foco y 1.ª mano con `contrastar_i11_casos.gd` + `test_reglas_custodio_i10.gd`. | **Obligatorio:** observar si comprende las cifras antes de jugar y registrar tiempo hasta 1.ª mano. | **Obligatorio:** confirmar «Entendido»/`○` y arranque de mano con mando real. |
| **C-03** | Jugar manos ante el Custodio en Casual hasta presenciar Quiebra y mano válida; abrir Cómo jugar si surge duda. | No sustituible por automatización (comprensión verbal). | **Obligatorio:** explicar con sus palabras umbral, quiebra y avance a meta; registrar ayudas externas y uso de Cómo jugar. | Opcional (registrar si se jugó con teclado o DualSense). |
| **C-04** | Visual Novel → omitir prólogo → llegada al vestíbulo → recepción → Custodio con `CifrasMesa` → modal de reglas → 1.ª mano. | Flujo repetible con `contrastar_i11_casos.gd` + `test_inicio_i10.gd`. | **Obligatorio:** comparar tiempo hasta 1.ª mano y comprensión frente a Casual. | **Obligatorio:** navegación de diálogo, modal y mesa con mando físico. |
| **C-05** | Jugar mano con Quiebra y Punto exacto con sonido y vibración desactivados/silenciados. | No sustituible (percepción visual en ventana real). | **Obligatorio:** confirmar que distingue resultado y progreso solo por respuesta visual (*State/Progress*). | **Obligatorio:** confirmar ausencia de dependencia de vibración/audio con mando físico. |
