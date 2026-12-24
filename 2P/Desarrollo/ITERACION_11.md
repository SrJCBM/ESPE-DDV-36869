---
tags:
  - iteración
---

# Iteración 11 · Validación de campaña y preparación de build

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Cierre de I10](ITERACION_10.md) · [Diseño 2.6 y duelo LAN](Diseno/DISENO_2_6_Y_DUELO_LAN.md)

Propuesta del 16 de diciembre de 2026. Priorizar que un jugador nuevo pueda orientarse y aprender la mesa en una build que también permita comprobar las cuatro rutas con DualSense. Ajustar la interfaz según lo que ocurra en la prueba.

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I11-01 | Build Windows de prueba | Verificada | `LaUltimaMesa-I11.exe` (0.2.0, Godot 4.7.2), código de `8722ec8`. Arranque, escritura del respaldo y reapertura con **Continuar** en Windows, incluido el Final D con perfil aislado. [Evidencia y ubicación](Auditorias/VALIDACION_I11_b79a623.md#integración-de-i11). |
| I11-02 | Primera sesión de Casual y Visual Novel | Pendiente de piloto | Casos C-01 a C-05 preparados. En Casual se verificó el flujo hasta la primera mano. H11-03 sigue en observación: el Custodio muestra las 10 campanadas al sentarse. Medir tiempo, ayudas y uso de Cómo jugar, y pedir al jugador nuevo que explique umbral, quiebra y meta. |
| I11-03 | Acciones contextuales y foco con DualSense | Verificación física pendiente | `8de40c1` corrige foco, glifos y cancelación en firma, Custodio, Glosario, Vitrina y avisos. La matriz de esa revisión pasó 32 comprobaciones con entradas simuladas a 1024 × 576 al 100 % y al 140 %. Repetir en la build final con DualSense físico y alternar con teclado. |
| I11-04 | Finales A–D y guardado | En validación | H11-01 corregido en `8722ec8`. **Continuar** reanuda el Final D interrumpido y la regresión comprueba que completar el desenlace borra el guardado. Recorrer A–D en la misma build con DualSense físico, incluido D con tres transacciones y un caso de rechazo. |
| I11-05 | Economía y respuesta del Gabinete | Pendiente de piloto | H11-02 corregido en `8722ec8`. Cancelar restaura el avance y el resultado de compra cabe en dos líneas a 1024 × 576 al 140 %. La comparativa 4/5/5 frente a 3/4/4 se simuló en 500 semillas. Observar tres compras útiles antes del Dueño y decidir si probar la rebaja en partida. |

## Arquitectura del duelo LAN

El duelo LAN usará **cliente-servidor autoritativo con un jugador como anfitrión**. La instancia del anfitrión ejecuta el servidor dentro del juego y su jugador participa en el duelo. La otra instancia se conecta como cliente. El anfitrión valida el turno y las acciones de ambos jugadores, aplica las reglas y mantiene el estado oficial. Cada jugador recibe su propia vista de la mesa. El servidor conserva el orden del mazo y los valores de las Máscaras que deben permanecer ocultos.

La primera prueba del incremento LAN cubrirá una ronda a umbral 17 entre dos instancias. Ambos jugadores deben ver el mismo resultado. Una acción fuera de turno debe dejar intacta la partida y el cliente debe recibir solo los datos que le corresponden. [Plan y pruebas del duelo LAN](Diseno/DISENO_2_6_Y_DUELO_LAN.md#primera-ronda-de-verificación).

## Referencias de clase aplicadas

- **Videojuego a usuario**, `dvj-Videojuego-jugador-Interfaz.pdf`, pp. 13–15, 27–32 y 63–67. *State*, *Focus* y *Progress* orientan qué mostrar en cada momento de la primera mano y de la compra. *Shield* guía la confirmación de decisiones con consecuencias. La respuesta visual debe comunicar el resultado de la acción y conservar su significado con sonido y vibración desactivados. Aplicación en I11-02, I11-03 e I11-05.
- **Unidad 2 · Jugador a videojuego**, `Unidad 2 Jugador a Videojuego.pdf`, pp. 20–26 y 33–35. El mapeo, la interpretación contextual y la validación permiten seguir una misma entrada en exploración, diálogo y mesa. Registrar qué hace el juego ante una entrada válida, una acción no disponible y la cancelación de un modal. Aplicación en I11-02 e I11-03.
- **Unidad 2 · Juegos en red**, `Unidad 2 Juegos en red.pdf`, pp. 31–33, 47 y 61. Para el incremento LAN, partir de una ronda a umbral 17, con anfitrión que valida turno y acciones y una vista pública por jugador. La primera prueba coteja los resultados en dos instancias y comprueba que el cliente recibe únicamente sus datos permitidos. El duelo queda en el [plan LAN](Diseno/DISENO_2_6_Y_DUELO_LAN.md#primera-ronda-de-verificación), que recoge el [documento de diseño 2.6](Diseno/Version_2_6/Documento_Diseno_La_Ultima_Mesa_v2_6.docx).

Los PDF se identifican por su nombre en `2P/Referencias/Clase`. La galería de finales y el mostrador propio de Vera quedan como ampliaciones después de la validación de campaña.
