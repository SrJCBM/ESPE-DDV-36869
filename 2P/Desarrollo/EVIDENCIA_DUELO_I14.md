---
tags:
  - evidencia
---

# Evidencia I14-05 · Duelo LAN íntegro (Windows · Godot 4.7.2)

[Volver a I14](ITERACION_14.md) · [Diseño del duelo](Diseno/DISENO_2_6_Y_DUELO_LAN.md)

Validación ejecutada en `codex/i14-carbon` con `Godot_v4.7.2-stable_win64_console.exe` y perfiles `APPDATA` temporales aislados (sin tocar partidas ni configuración del usuario).

## 1. Alcance implementado en `duelo/`

- **Modalidades rápida y tres rondas (`17`, `21`, `25`)** ([ronda.gd](juego/duelo/ronda.gd), [panel.gd](juego/duelo/panel.gd), [escenario.gd](juego/duelo/escenario.gd)):
  - Se conserva por defecto la **partida rápida** a umbral `17` (10 manos por persona) para mantener compatibilidad total con los recorridos previos.
  - Nueva modalidad **Tres rondas (`17 / 21 / 25`)**: diez manos por jugador en cada ronda, reinicio completo de ambos mazos (24 cartas barajadas) al iniciar cada ronda, alternancia de apertura entre rondas, puntuación de **1 victoria por ronda ganada**, empate de ronda sin victoria (`0`) y empate general permitido, evitando que el umbral `25` pese más que los anteriores.
  - El reloj superior derecho marca el umbral vigente (`17`, `21` o `25`) y la sala aclara explícitamente que en el duelo de porcelana las Llaves suman su valor sin devolución.
  - No se incluyen objetos en red en este corte.
- **Revancha por acuerdo mutuo sin reescribir la IP** ([ronda.gd](juego/duelo/ronda.gd), [sesion.gd](juego/duelo/sesion.gd), [panel.gd](juego/duelo/panel.gd)):
  - Al finalizar una partida sin abandono con conexión activa, ambos jugadores disponen de **Revancha** / **Aceptar revancha** sobre la misma sesión TCP `37117`.
  - La revancha solo arranca cuando ambos confirman y reinicia mazos, puntos (`0`), manos (`0`) y marcador de rondas (`0-0`) sin arrastre. Si un jugador vuelve a la sala, el campo IPv4 conserva la última dirección utilizada.
- **Estabilidad TCP, validación de rangos y detección de desconexión silenciosa** ([sesion.gd](juego/duelo/sesion.gd)):
  - Procesamiento acotado a `MAX_MENSAJES_TICK = 8` mensajes por fotograma y publicación única por lote únicamente cuando `ronda.actuar(...)` acepta un cambio de estado (una ráfaga de 100 líneas repetidas produce `<= 1` publicación).
  - Guarda de socket `par != null` y estado `STATUS_CONNECTED` en `_enviar()`, lectura prioritaria de bytes entrantes antes de evaluar cierre y drenaje breve (`iniciar_drenaje`) al abandonar o salir del vestíbulo para evitar `WSAECONNRESET` en Windows.
  - Validación estricta en `_vista_valida()` de finitud (`is_finite`), tipos enteros, rangos (`turno`, `manos <= 10`, `umbral in {17, 21, 25}`, `minimo <= maximo`) y ausencia de identificadores privados o valores filtrados en Máscaras ocultas.
  - Latido bidireccional periódico (`{"latido": 1}`) y cierre controlado sin ganador ante desconexión silenciosa (`limite_silencio`).
- **Foco continuo, atajos y navegación hacia atrás** ([panel.gd](juego/duelo/panel.gd)):
  - Foco no nulo garantizado en todos los estados del duelo: sala, espera de conexión, vestíbulo antes y después de pulsar *Estoy listo*, turno propio, turno del rival, descanso entre rondas, confirmación de abandono y pantalla final (antes y después de solicitar revancha).
  - Atajos `Acciones.PEDIR` y `Acciones.PLANTARSE` conectados en `_unhandled_input` durante el turno propio con etiquetas dinámicas (`Pedir · P`, `Plantarse · S` o glifos de mando).
  - `Esc` / `B` (`atras()`) en espera o vestíbulo previo al inicio regresa a la sala del duelo en lugar de expulsar a la portada; una vez iniciado el duelo solicita confirmación de abandono.
  - Las funciones de práctica guiada en `panel.gd` permanecen intactas.

## 2. Validación en dos procesos reales (puerto TCP `37117`)

Todos los pares anfitrión/invitado se ejecutaron con dos instancias independientes de Godot conectadas a `127.0.0.1:37117`, cada una con su propio `APPDATA` temporal, a `1024×576` (texto `140 %`) y `1920×1080` (texto `100 %`):

| Escenario | Script | Resolución / Texto | Resultado verificado | Salida |
|---|---|---|---|---|
| Partida rápida + Revancha mutua | `tests/qa_duelo_i14.gd` | `1024×576` · `140 %` | Partida 1 (`352-200`, 10/10 manos) y revancha en la misma conexión TCP sin arrastrar puntos ni manos (`426-216`, 10/10 manos) | Host `0` / Cliente `0` |
| Tres rondas (`17`, `21`, `25` — 60 manos) | `tests/qa_duelo_i14.gd` | `1024×576` · `140 %` | 60 manos completas con reinicio de mazos entre rondas; marcador coincidente `2-1` en rondas (`duracion_ms=6536`, `espera_ms=3851` host / `3085` cliente) | Host `0` / Cliente `0` |
| Tres rondas (`17`, `21`, `25` — 60 manos) | `tests/qa_duelo_i14.gd` | `1920×1080` · `100 %` | 60 manos completas sin recortes ni solapamientos, marcador coincidente en ambos procesos | Host `0` / Cliente `0` |
| Abandono del invitado tras iniciar | `tests/qa_duelo_i14.gd` | `1024×576` · `140 %` | Confirmación de abandono con foco válido, drenaje limpio y recepción de `abandono=true, ganador=0` en el anfitrión | Host `0` / Cliente `0` |
| Compatibilidad recorrido I13 completo | `tests/qa_i13.gd` | `1024×576` · `140 %` | 10 manos por jugador (`222-239`, `ganador=1` coincidente) sin editar `qa_i13.gd` | Host `0` / Cliente `0` |
| Compatibilidad abandono anfitrión I13 | `tests/qa_i13.gd` | `1024×576` · `140 %` | Abandono del anfitrión entrega `ganador=1` al cliente sin `WSAECONNRESET` | Host `0` / Cliente `0` |

Capturas generadas desde Godot en `2P/Desarrollo/juego/exportaciones/qa/i14/` (sala rápida, sala tres rondas, vestíbulo, turnos en umbrales 17/21/25, cortes entre rondas, propuesta de revancha, confirmación de abandono y pantallas finales a `1024×576` y `1920×1080`).

## 3. Batería automatizada GUT completa

- **Suite propia `res://tests/test_duelo_i14.gd`**: `8/8` pruebas aprobadas (ráfaga TCP de 100 líneas con `<= 1` publicación, rechazo de `manos=999` / `NaN` / `INF` / Máscaras filtradas / IDs privados, latido y timeout por desconexión silenciosa, serie de tres rondas `17/21/25` con reinicio de mazos y victoria por rondas, empate de ronda y empate general, revancha mutua sin arrastre, abandono del invitado con conservación de IP en vestíbulo, foco continuo en todos los estados al `140 %` y atajos `Acciones.PEDIR` / `Acciones.PLANTARSE`).
- **Suite completa `-gdir=res://tests`**: **`614/614` pruebas aprobadas** en `58` scripts con **`6014` aserciones** (`0` fallos).

## 4. Reproducción en perfil aislado

```powershell
$godot = "$HOME\Downloads\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = Join-Path $env:TEMP "lum14_appdata"
$env:LOCALAPPDATA = $env:APPDATA
Push-Location "2P\Desarrollo\juego"
& $godot --headless --import
& $godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_i13.gd,res://tests/test_duelo_i14.gd -gexit
# En dos terminales (puerto TCP 37117):
& $godot --resolution 1024x576 -s tests/qa_duelo_i14.gd -- host rapida_revancha
& $godot --resolution 1024x576 -s tests/qa_duelo_i14.gd -- cliente rapida_revancha
& $godot --resolution 1024x576 -s tests/qa_duelo_i14.gd -- host tres_rondas
& $godot --resolution 1024x576 -s tests/qa_duelo_i14.gd -- cliente tres_rondas
Pop-Location
```
