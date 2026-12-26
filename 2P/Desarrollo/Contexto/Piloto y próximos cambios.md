---
tags:
  - piloto
---

# Piloto y próximos cambios

[Volver al contexto](../CONTEXTO_PROYECTO.md)

I6-07 se cerró el 30 de noviembre con tres fichas respondidas. Los tres participantes encontraron la tienda con el Plano. Las respuestas registran dudas sobre el intervalo de la Máscara y la activación de objetos. [Guía del piloto](../Diseno/PILOTO_I6_07.md) · [Estado de I6](../ITERACION_06.md#piloto-de-i6-07).

## Piloto de I14 en curso

El piloto usa el ZIP de I14 (0.4.0) y lleva dos sesiones de cinco. La primera persona entendió el umbral, no se atascó y puso un 5 en volver a jugar. Solo pidió otra música, y no respondió cuándo vale cero una mano. La segunda jugó con mando, sí lo explicó, puso otro 5 y pidió diálogos más históricos y emocionantes. [Sesiones y metas](../RESULTADOS_PILOTO_I14.md) · [Ajustes que esperan al piloto](../ITERACION_15.md#ajustes-del-piloto-i15-p4).

- **Qué preguntar.** Cuándo vale cero una mano, si compró la Corona, si ganó y si buscó plantarse con una Máscara oculta.
- **Qué evitar.** Abrir I15 en un equipo del piloto. Las dos versiones comparten `partida.json` y la partida se sobrescribiría.

## Validación pendiente de I10

Estas comprobaciones pasan a la [propuesta de I11](../ITERACION_11.md), con criterios de observación y referencias de clase.

- **Jugador nuevo.** Ver si llega al Custodio tras omitir el prólogo y si entiende cómo empezar una mano, qué pasa al superar el umbral y cómo acumular puntos para el sello. Repetir con Casual para valorar si la lectura abreviada ayuda. [Protocolo de inicio](../ITERACION_10.md#i10-08-a-i10-10--prueba-con-un-jugador-nuevo).
- **DualSense y finales.** Repetir inicio, firma, modal del Custodio, glosario, retorno del foco en Vitrina y finales A–D. Registrar la revisión y el resultado de cada caso. [Plan y evidencia](../ITERACION_10.md).
- **Economía en partida.** Observar qué servicios elige el jugador y si puede completar tres transacciones útiles antes del Dueño. Los valores de I9 siguen vigentes. [Simulación de I10](../ITERACION_10.md#simulación-sobre-la-línea-base-de-i9).

## Comprobaciones previas de I6 e I7

- **Legibilidad.** En `121ee01`, la mesa, el inventario y la recompensa caben en las capturas revisadas a 1024 × 576. En la baraja, los rótulos compactos de palo y efecto se ven pequeños. Una nota combinada se corta en la carta y aparece completa en el panel al enfocarla. [Capturas y mediciones](../ITERACION_06.md#comprobaciones-previas-del-28-de-noviembre-de-2026).
- **Mando real.** Se probaron eventos simulados de X para iniciar o pedir y Start para pausar. En la comprobación de precondiciones del 28 de noviembre, Windows enumeró un DualSense por Bluetooth, pero Godot no detectó mandos. Los pasos físicos de exploración, diálogo, pedir, plantarse y recuperar el foco siguen pendientes. [Protocolo con mando](../Diseno/PILOTO_I6_07.md#comprobación-técnica-con-mando-físico).
- **Seguimiento en I7.** Revisar la explicación de la Máscara y distinguir los objetos de efecto automático de los que requieren una acción. [Hallazgos del piloto](../Diseno/PILOTO_I6_07.md#hallazgos-para-i7).
- **Trabajo posterior.** El balance de objetos y mesas queda para I7. Sigue abierta la hipótesis de que el Sello domina la oferta inicial. La ventaja de la Corona se midió en el [estudio de I15](../ITERACION_15.md#estudio-de-la-corona-i15-p7). Tipar la vista de mesa queda como cambio aparte. [Reglas y balance](Reglas%20y%20balance.md) · [Cambios técnicos](C%C3%B3digo%20equipo%20y%20pruebas.md).

Al abrir otro chat selecciona un objetivo, cita su documento y pide comprobar la rama. Para arte, añade la dirección artística, el inventario y referencias visuales de la pieza concreta. Para código, adjunta el fallo reproducible, el estado esperado y la revisión. Para el piloto, trae las observaciones de la guía. [Primer mensaje del chat](../CONTEXTO_PROYECTO.md#primer-mensaje-para-un-chat-nuevo).
