---
tags:
  - evidencia
---

# Evidencia de I14 · Economía, persistencia y piloto

[Volver a I14](ITERACION_14.md) · [Balance de la campaña](BALANCE_CAMPANA.md)

Worktree `codex/i14-sol`, base `a712018`. Pruebas en Windows con Godot 4.7.2.stable.official.ed1daf0bf y GUT 9.7.1, con APPDATA y LOCALAPPDATA aislados.

- **I14-04.** El primer recibo muestra el premio acreditado y el saldo que resultaría al cobrar. La carta enfocada permite revisar el reparto por palos. La carta elegida lleva un sello y requiere activar «Añadir a la baraja». Pulsarla dos veces no la añade. Volver desmarca o conserva la oferta. En los sellos sin cobro se puede pasar de forma explícita. El Gabinete previsualiza precio, saldo proyectado y bloqueos al enfocar o señalar una pieza.
- **I14-07.** Un recibo recuperado conserva el importe original. En un archivo anterior aparece «Premio ya acreditado». Un guardado en mesa devuelve `APLAZADO`. Un fallo de escritura presenta «Reintentar guardado». Se probó un directorio en la ruta temporal para forzar el fallo tras cobrar: quedaron 20 fichas y la oferta en el último archivo válido. El reintento guardó 23 fichas y consumió la oferta una sola vez. Una partida recuperada de la copia anterior se anuncia en pantalla.
- **I14-08.** `-- --piloto` habilita el CSV local tras obtener consentimiento. Incluye tiempo relativo, versión, modalidad y tipo de dispositivo. Se comprobó la victoria del Custodio con 10 puntos, 9 campanadas, saldo previo 10, premio 10 y saldo posterior 20. El esquema permite solo contextos y eventos conocidos.

## Conexión para práctica y LAN

Llamar al confirmar cada transición. Práctica expone `RegistroPiloto.practica("apertura")`, `"repeticion"`, `"finalizacion"` y `"salida"`. LAN expone `RegistroPiloto.lan("apertura")`, `"inicio"`, `"finalizacion"`, `"salida"`, `"desconexion"` y `"revancha"`. Ambas usan `RegistroPiloto.actual`. No pasar direcciones, identificadores ni cartas. Registrar una finalización al terminar el ejercicio y una salida al dejarlo, aunque haya terminado antes.

## Verificación

| Corrida | Resultado |
|---|---|
| Importación con `--headless --import` | Completada con el binario indicado |
| Suite completa previa a añadir el caso de ratón | 616/616, 5918 aserciones |
| Suite final `test_i14_sol.gd` | 9/9, 65 aserciones |
| Persistencia del primer commit | 14/14, 68 aserciones |

Las pruebas usan eventos de teclado, mando y ratón sintéticos. Quedan pendientes la revisión visual a ambas resoluciones, el mando físico, LAN en dos equipos y las sesiones humanas. Los registros locales de estas corridas están en `juego/.godot/i14-sol` en el worktree.

## Simulación aislada

500 semillas idénticas por estrategia, margen 6, precios 4/5/5, cobro en el primer sello y carta de menor valor efectivo en los dos siguientes. El simulador conserva datos por mesa de quiebras, eliminaciones y primera compra, y calcula saldo al salir. Una eliminación simulada corresponde a una derrota.

| Estrategia | Victorias +3 | Victorias +4 | Saldo medio +3 → +4 |
|---|---:|---:|---:|
| Sin compras | 170 | 170 | 46.95 → 47.83 |
| Solo Corona | 351 | 352 | 43.08 → 44.04 |
| Solo Sello | 215 | 215 | 39.51 → 40.42 |
| Corona y Sello | 365 | 376 | 32.70 → 34.30 |
| Servicios | 176 | 175 | 35.22 → 36.03 |
| Corona, Sello y servicios | 357 | 366 | 20.85 → 21.97 |
| Lente inicial, Corona y Sello | 375 | 385 | 33.18 → 34.65 |

La primera compra siguió antes del Recaudador en las estrategias que compran. Con Corona, Sello y servicios, las eliminaciones en el Recaudador bajaron de 35 a 24 y las del Dueño subieron de 50 a 52, con más intentos llegando al Dueño. Las medias de quiebras por mesa aparecen en `sim-3.log` y `sim-4.log`. El juego conserva +3 y los precios 4/5/5. El ensayo no mide la utilidad percibida por quienes juegan.

Comando base desde `2P/Desarrollo/juego`, con el perfil temporal ya configurado. Añadir `--cobro-custodio=4` después de `--` para la segunda corrida.

```powershell
& "$HOME/Downloads/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tests/sim_campana.gd -- --grupo=i10 --margen=6 --semillas=500 --recompensas --fichas-custodio --detalle --economia-i14
```
