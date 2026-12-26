---
tags:
  - piloto
---

# Resultados del piloto I14 · Windows 0.4.0

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Entrega I14](ITERACION_14.md) · [Guía y preguntas](PILOTO_I14.txt) · [Plan de I15](ITERACION_15.md#plan)

Sesiones recibidas: 2 de 5. Los cambios del juego esperan a que termine el piloto.

## Metas

Son orientativas. Cinco personas sirven para detectar problemas de uso, no para sacar estadísticas. Los casos con ayuda se anotan aparte.

| Meta | Objetivo | Sesión 1 | Sesión 2 |
|---|---|---| --- |
| Completa una mano sin ayuda | 4 de 5 | Sin datos | Sí, según el cuestionario |
| Explica qué es el umbral | 4 de 5 | Sí | Sí |
| Explica por qué una mano vale cero | 4 de 5 | No respondió a eso | Sí, para el umbral 17 |
| Predice el saldo al elegir recompensa | 4 de 5 de quienes lleguen al recibo | Sin datos | Sin datos |
| Entiende el desenlace | 4 de 5 de quienes lo alcancen | Sin datos | No llegó a un final |
| Nombra una decisión que cambiaría | 3 de 5 | Sin datos | Sin datos |
| Bloqueos reproducibles | 0 | Ninguno indicado | Ninguno indicado |

## Sesión 1 · recibida el 24 de diciembre de 2026

Persona que no suele jugar Blackjack. Sin datos de dispositivo, avance en la campaña ni registro CSV.

| Pregunta | Respuesta | Lectura |
|---|---|---|
| 1. Umbral | «El limite de la mano» | Entendido |
| 1. Cuándo vale cero una mano | «0» | No responde a la pregunta |
| 2. Pedir o plantarse | «Pedir, porque me faltaba, y plantar cuando ya tenia» | Criterio claro. No menciona el riesgo de pasarse |
| 2. Cálculo de los puntos | «si» | Afirmativo, sin explicación |
| 3. Recompensa | «Elegi la de ver cuanto valia la carta de máscaras» | Describe la Lente de humo, que es la pieza inicial. Sin datos de la recompensa tras una mesa |
| 3. Fichas | «ahorrar» | Sin motivo |
| 4. Animación o sonido | «todas, me ayudaron como una guía para no ir desorientado». Ninguna distrajo | Favorable |
| 5. Atasco o pérdida de foco | «En ninguna» | Sin incidencias |
| 6. Red | Sin respuesta | Sin datos |
| 7. Ganas de volver a jugar | 5 de 5 | Favorable |
| 7. Qué cambiaría primero | «Tal vez, otra banda sonora, pero de allí todo esta muy bien» | Música |
| 8. Final | Sin respuesta | Sin datos |

Comentario posterior, transmitido por el equipo: el juego está bien en general y lo único malo es la música, que puede mejorar.

## Sesión 2 · cuestionario de I14

Juega a diario y usó mando. Marcó las ocho tareas como realizadas sin ayuda, incluida la de seguir jugando la campaña. No alcanzó un desenlace.

- **Reglas.** Identificó el umbral y explicó que pasarse de 17 deja la mano en cero. Su respuesta sobre los puntos no permite confirmar que entendiera el multiplicador.
- **Decisiones.** Pidió o se plantó por instinto. Eligió cartas sin explicar por qué ni anticipar el saldo.
- **Experiencia.** Los sonidos le ayudaron a interpretar lo que sucedía. Respondió que perdió el foco tras varias derrotas seguidas. Falta saber si se distrajo o si el mando dejó de moverse por los botones. Dio 5 de 5 a las ganas de volver a jugar y pidió diálogos más históricos y emocionantes.
- **Duelo.** Indicó que los marcadores coincidían y que sabía de quién era el turno. Esta respuesta corresponde a I14. La prueba entre dos equipos con I15 sigue pendiente.

## Hallazgos

| ID | Hallazgo | Menciones | Estado |
|---|---|---:|---|
| P14-01 | La música es el punto débil del juego | 1 de 2 | Música nueva verificada en [I15-P2](ITERACION_15.md#música-i15-p2) |
| P14-02 | La pregunta 3 de la guía se confunde con la pieza inicial | 1 de 2 | Preguntarlo de viva voz. No cambiar la guía durante el piloto |
| P14-03 | Pérdida de foco tras varias derrotas seguidas | 1 de 2 | Reproducido en el ejecutable de I14 con un mando simulado: la cruceta deja de responder al cerrar la baraja. En I15 [no ocurre](ITERACION_15.md#volver-a-la-mesa-tras-perder-i15-p8). Preguntar si fue eso o una distracción |
| P14-04 | Petición de diálogos con más emoción y contexto histórico | 1 de 2 | Contrastar con las sesiones restantes |

Ninguna de las dos sesiones describe con claridad las incidencias I15-R1 a I15-R12. La pérdida de foco de la sesión 2 podría ser I15-R11.
