# Iteración 11 · Validación de campaña y preparación de build

[Contexto del proyecto](CONTEXTO_PROYECTO.md) · [Cierre de I10](ITERACION_10.md) · [Diseño 2.6 y duelo LAN](Diseno/DISENO_2_6_Y_DUELO_LAN.md)

Propuesta del 16 de diciembre de 2026. Priorizar que un jugador nuevo pueda orientarse y aprender la mesa en una build que también permita comprobar las cuatro rutas con DualSense. Ajustar la interfaz según lo que ocurra en la prueba.

| ID | Tarea | Estado | Evidencia o pendiente |
| --- | --- | --- | --- |
| I11-01 | Build Windows de prueba | Pendiente | Exportar desde una revisión identificada de `main`, actualizar el nombre de salida del preset y comprobar arranque, guardado y Continuar en Windows. Adjuntar revisión, versión y ruta del ejecutable. |
| I11-02 | Primera sesión de Casual y Visual Novel | Pendiente | Observar si un jugador nuevo llega al Custodio tras omitir el prólogo, inicia una mano y explica umbral, quiebra y avance a la meta con sus palabras. Registrar tiempo hasta la primera mano, ayudas externas y dónde consulta Cómo jugar. Si se atasca, probar una sola pista breve junto al objetivo, la acción o el medidor que causó la duda. |
| I11-03 | Acciones contextuales y foco con DualSense | Pendiente | Comprobar confirmación y cancelación en firma, ventana del Custodio, glosario, Vitrina y avisos de sala. Registrar acción, estado, respuesta y destino del foco. Cambiar entre teclado y mando y comprobar que los glifos corresponden a la acción disponible. Repetir pantallas afectadas a 1024 × 576 con texto al 100 % y al 140 %. |
| I11-04 | Finales A–D y guardado | Pendiente | Recorrer los cuatro finales desde la misma build. Probar D con las tres transacciones completadas y un caso de rechazo. Verificar Continuar antes del desenlace y el regreso a menú tras los créditos. Registrar modo, mando, revisión y resultado de cada ruta. |
| I11-05 | Economía y respuesta del Gabinete | Pendiente | Observar si el jugador entiende coste, saldo, efecto y avance del encargo, y si elige tres compras útiles antes del Dueño. Si evita sistemáticamente los servicios, comparar con la rebaja a 3/4/4 en las mismas semillas y repetir una partida. Registrar el efecto sobre la política con Corona y Sello. |

## Referencias de clase aplicadas

- **Videojuego a usuario**, `dvj-Videojuego-jugador-Interfaz.pdf`, pp. 13–15, 27–32 y 63–67. *State*, *Focus* y *Progress* orientan qué mostrar en cada momento de la primera mano y de la compra. *Shield* guía la confirmación de decisiones con consecuencias. La respuesta visual debe comunicar el resultado de la acción y conservar su significado con sonido y vibración desactivados. Aplicación en I11-02, I11-03 e I11-05.
- **Unidad 2 · Jugador a videojuego**, `Unidad 2 Jugador a Videojuego.pdf`, pp. 20–26 y 33–35. El mapeo, la interpretación contextual y la validación permiten seguir una misma entrada en exploración, diálogo y mesa. Registrar qué hace el juego ante una entrada válida, una acción no disponible y la cancelación de un modal. Aplicación en I11-02 e I11-03.
- **Unidad 2 · Juegos en red**, `Unidad 2 Juegos en red.pdf`, pp. 31–33, 47 y 61. Para el incremento LAN, partir de una ronda a umbral 17, con anfitrión que valida turno y acciones y una vista pública por jugador. La primera prueba coteja los resultados en dos instancias y comprueba que el cliente recibe únicamente sus datos permitidos. El duelo queda en el [plan LAN](Diseno/DISENO_2_6_Y_DUELO_LAN.md#primera-ronda-de-verificación), que recoge el [documento de diseño 2.6](Diseno/Version_2_6/Documento_Diseno_La_Ultima_Mesa_v2_6.docx).

Los PDF se identifican por su nombre en `2P/Referencias/Clase`. La galería de finales y el mostrador propio de Vera quedan como ampliaciones después de la validación de campaña.
