# Piloto y próximos cambios

[Volver al contexto](../CONTEXTO_PROYECTO.md)

I6-07 se cerró el 30 de noviembre con tres fichas respondidas. Los tres participantes encontraron la tienda con el Plano. Las respuestas registran dudas sobre el intervalo de la Máscara y la activación de objetos. [Guía del piloto](../Diseno/PILOTO_I6_07.md) · [Estado de I6](../ITERACION_06.md#piloto-de-i6-07).

## Qué queda por verificar

- **Legibilidad.** En `121ee01`, la mesa, el inventario y la recompensa caben en las capturas revisadas a 1024 × 576. En la baraja, los rótulos compactos de palo y efecto se ven pequeños. Una nota combinada se corta en la carta y aparece completa en el panel al enfocarla. [Capturas y mediciones](../ITERACION_06.md#comprobaciones-previas-del-28-de-noviembre-de-2026).
- **Mando real.** Se probaron eventos simulados de X para iniciar o pedir y Start para pausar. En la comprobación de precondiciones del 28 de noviembre, Windows enumeró un DualSense por Bluetooth, pero Godot no detectó mandos. Los pasos físicos de exploración, diálogo, pedir, plantarse y recuperar el foco siguen pendientes. [Protocolo con mando](../Diseno/PILOTO_I6_07.md#comprobación-técnica-con-mando-físico).
- **Seguimiento en I7.** Revisar la explicación de la Máscara y distinguir los objetos de efecto automático de los que requieren una acción. [Hallazgos del piloto](../Diseno/PILOTO_I6_07.md#hallazgos-para-i7).
- **Trabajo posterior.** El balance de objetos y mesas queda para I7. Sigue abierta la hipótesis de que el Sello domina la oferta inicial y que Corona más Sello facilitan demasiado al Dueño en la simulación. Tipar la vista de mesa queda como cambio aparte. [Reglas y balance](Reglas%20y%20balance.md) · [Cambios técnicos](C%C3%B3digo%20equipo%20y%20pruebas.md).

Al abrir otro chat selecciona un objetivo, cita su documento y pide comprobar la rama. Para arte, añade la dirección artística, el inventario y referencias visuales de la pieza concreta. Para código, adjunta el fallo reproducible, el estado esperado y la revisión. Para el piloto, trae las observaciones de la guía. [Primer mensaje del chat](../CONTEXTO_PROYECTO.md#primer-mensaje-para-un-chat-nuevo).
