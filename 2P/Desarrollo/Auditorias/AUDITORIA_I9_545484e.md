---
tags:
  - evidencia
---

# Auditoría de I9 sobre `545484e`

Informe compartido en el chat y trasladado al repositorio para que Kenned pueda reproducir los once hallazgos. La revisión visual se hizo a 1024 × 576, con tamaño de texto al 100 % y al 140 %. Se adjuntan cuatro reproducciones a 1024 × 576 con texto al 140 %, generadas con `tests/qa_i9_controles.gd` sobre el código de `545484e`. Las exportaciones locales con esos nombres estaban a 1280 × 720. [Plan de I9 y criterios de cierre](../ITERACION_09.md#hallazgos-del-auditor-asignados-a-kenned)

**Resultado de la segunda revisión.** El auditor aprobó los once hallazgos el 4 de diciembre de 2026. [Capturas de cierre con el rediseño del DualSense](I9_Cierre/).

## Hallazgos visuales

### I9-V1 · Solapamiento de rótulos en el mapa del DualSense al 140 %

**Gravedad media.** Abrir «Configurar mando», elegir Diálogo y ajustar el tamaño del texto al 140 %. Revisar la espera de un botón y la confirmación de conflicto.

**Observado.** El rótulo de ○, «Volver del historial o del salto», ocupa tres líneas y se monta sobre «✕ Avanzar / elegir».

**Cierre.** Los dos rótulos permanecen separados y legibles en ambos estados. Repetir a 1024 × 576 al 100 % y al 140 %.

**Capturas.** [Espera de botón](I9_545484e/05_configurar_mando_espera_140.png) y [conflicto](I9_545484e/06_configurar_mando_conflicto_140.png).

### I9-V2 · Anillo de foco desalineado de la pestaña activa en «Controles»

**Gravedad baja.** Desde «Cómo jugar», abrir «Ver los controles» y seleccionar Diálogo o Mesa sin mover previamente el foco a esa pestaña.

**Observado.** El anillo blanco queda en Exploración mientras la pantalla presenta los controles de Diálogo o Mesa.

**Cierre.** Al seleccionar Diálogo o Mesa, el anillo acompaña a la pestaña que muestra su contenido. Verificar con teclado y mando.

**Capturas.** [Diálogo con mando](I9_545484e/09_controles_mando_dialogo_140.png) y [Mesa con teclado](I9_545484e/10_controles_teclado_mesa_140.png).

El auditor vio limpias las otras pantallas nuevas, incluidas Opciones con su muestra en vivo, «Decide a tu ritmo», «Patrones y puntos» y «Saltar escena» enfocado.

## Foco, pausa, reasignación y guardado

### I9-A1 · Se pierde el foco de respuesta al abrir Historial o Pausa desde «Saltar escena»

**Gravedad media.** En una cinemática con `permitir_saltar = true` y al menos dos opciones, enfocar la segunda respuesta (`botones[1]`). Pulsar el panel táctil para enfocar «Saltar escena». Abrir Historial con △ o Q, cerrarlo con ○ o Esc, y volver de «Saltar escena» con ○. Repetir abriendo y cerrando Pausa con el botón Opciones.

**Observado.** Cuando «Saltar escena» cede el foco a Historial o Pausa, `focus_exited` borra `_foco_antes_de_saltar`. Al pulsar ○, el foco vuelve a la primera respuesta.

**Cierre.** Los dos recorridos devuelven el foco a la segunda respuesta original y el diálogo sigue abierto. [Código señalado](../juego/casino/dialogos/dialogo_novela.gd)

### I9-A2 · Falta el vecino inferior de «Saltar escena»

**Gravedad baja.** En una cinemática con opciones centradas y texto al 140 %, enfocar `botones[0]`, pulsar ↑ para llegar a `boton_saltar` y luego ↓.

**Observado.** La primera respuesta tiene a «Saltar escena» como vecino superior, pero el botón carece del vecino inferior correspondiente.

**Cierre.** ↑ enfoca «Saltar escena» y ↓ devuelve el foco a la primera respuesta, con las opciones altas. [Código señalado](../juego/casino/dialogos/dialogo_novela.gd)

### I9-A3 · Opciones abre Pausa encima de un modal de mesa

**Gravedad media.** En mesa, abrir Ayuda, Inventario, Sonido o Desglose. Pulsar el botón Opciones del DualSense (`JOY_BUTTON_START`). Repetir con cada modal.

**Observado.** Con el modal visible, `MesaUI` atiende `Acciones.VOLVER`, pero deja que `Acciones.PAUSA` llegue a Casino. El menú de Pausa se abre encima del modal. Esc no reproduce el fallo porque también dispara `VOLVER`.

**Cierre.** El modal superior atiende esa pulsación y Pausa no se superpone. Comprobar el retorno del foco a la mesa al cerrarlo. [Código señalado](../juego/mesa/mesa_ui.gd)

### I9-A4 · Opciones cambia el menú detrás de «Ver baraja»

**Gravedad media.** Abrir «Pausa → Inventario → Ver baraja» y pulsar Opciones en el DualSense.

**Observado.** «Ver baraja» no consume `Acciones.PAUSA`. `MenuCasino` cambia de `inventario` a `pausa` detrás de la baraja, que sigue abierta.

**Cierre.** El inventario permanece como pantalla de fondo y, al cerrar la baraja, el foco vuelve al control «Ver baraja» que la abrió. [Vista de baraja](../juego/casino/interfaz/baraja/vista_baraja.gd) · [Menú](../juego/casino/interfaz/menus/menu_casino.gd)

### I9-A5 · Cambiar de pestaña deja una reasignación en el contexto anterior

**Gravedad media.** En «Configurar mando», elegir una acción de Mesa para entrar en `ESPERANDO` o provocar `CONFLICTO`. Cambiar a Exploración con el ratón o las flechas. Probar ambos estados.

**Observado.** `_llenar_lista()` reconstruye los botones y deja `accion_elegida` apuntando a la acción del otro contexto, o mantiene visibles los botones de conflicto.

**Cierre.** El cambio de pestaña cancela la reasignación en curso. La nueva lista queda operable y ninguna asignación cambia. [Código señalado](../juego/casino/interfaz/menus/panel_mando.gd)

### I9-A6 · Opciones sale de «Configurar mando» durante un conflicto

**Gravedad media.** Elegir un botón ya asignado en el mismo contexto para llegar a `CONFLICTO`. Pulsar Opciones en el DualSense.

**Observado.** `PanelMando._input()` intercepta `ui_cancel` en ese estado, pero deja pasar `Acciones.PAUSA`. El menú vuelve a Opciones mientras la reasignación sigue en conflicto.

**Cierre.** Esa pulsación cancela el conflicto, conserva las asignaciones previas y devuelve el foco a la acción dentro de «Configurar mando». [Código señalado](../juego/casino/interfaz/menus/panel_mando.gd)

### I9-A7 · La conexión en caliente no actualiza la interfaz

**Gravedad media.** Abrir «Configurar mando» con el DualSense desconectado y conectarlo sin pulsar botones. En otra prueba, usar el DualSense en partida y desconectarlo sin tocar el teclado ni el ratón.

**Observado.** El aviso «No hay ningún mando conectado» permanece al enchufarlo y la partida conserva los glifos de mando después de desconectarlo. La revisión atribuye el fallo a que no se escucha `Input.joy_connection_changed`. Al reiniciar el juego se reaplican las asignaciones guardadas.

**Cierre.** El aviso cambia al conectar el mando. Si se desconecta el mando en uso, los avisos vuelven a teclado sin requerir otra pulsación. Comprobar la reconexión y que se conservan las asignaciones. [Configuración de mando](../juego/casino/interfaz/menus/panel_mando.gd) · [Dispositivo de entrada](../juego/entrada/dispositivo_entrada.gd)

### I9-A8 · Ajustes no se recupera si falta el archivo principal

**Gravedad media.** Conservar `user://ajustes.cfg.bak` válido y dejar ausente `user://ajustes.cfg`. Arrancar el juego o volver a leer los ajustes. Repetir con un `.tmp` válido como única copia disponible.

**Observado.** La comprobación `FileAccess.file_exists(ruta) and _archivo.load(ruta) != OK` solo entra a la recuperación si existe el archivo principal. Si falta, devuelve un `ConfigFile` vacío y se pierden preferencias, reasignaciones y líneas leídas.

**Cierre.** Recuperar esas secciones desde una copia válida en los dos escenarios y verificar que se conservan al volver a abrir el juego. Usar archivos de prueba aislados. [Código señalado](../juego/ajustes/ajustes_juego.gd)

### I9-A9 · Un archivo principal dañado puede sustituir el respaldo válido

**Gravedad baja.** Cargar `ajustes.cfg` en memoria y conservar un `.bak` válido. Corromper el principal en disco y guardar una preferencia desde el juego.

**Observado.** `_guardar_archivo()` copia el principal a `.bak` si el archivo existe, sin comprobar si puede leerse.

**Cierre.** Guardar la preferencia sin sustituir el último `.bak` válido por el principal corrupto. Verificar la lectura del respaldo con archivos de prueba aislados. [Código señalado](../juego/ajustes/ajustes_juego.gd)

## Entrega para la segunda revisión

Actualizar cada ID en el plan con estado, commit y evidencia. Adjuntar GUT completo, capturas al 100 % y al 140 % para V1–V2 y resultados separados para la prueba real con DualSense por USB. Durante las correcciones, conservar el comportamiento de `545484e` que impide abandonar una conversación a medias con ○.
