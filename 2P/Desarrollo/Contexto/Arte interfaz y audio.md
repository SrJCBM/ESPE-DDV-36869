---
tags:
  - diseño
---

# Arte interfaz y audio

[Volver al contexto](../CONTEXTO_PROYECTO.md)

La dirección del juego usa grabado 2D, verde profundo, latón y marfil. Cada jefe tiene su propio motivo visual. Las cartas dejaron atrás las primeras propuestas genéricas. El retrato de Klein tomó como referencia una silueta de relojero joven de pelo oscuro y levita, con estilo ligado a las ilustraciones del casino. Sus expresiones y las del elenco usan fondos transparentes en la novela visual. Klein tiene ciclo de caminata por direcciones. Los demás aparecen como figuras de exploración con pies, proporciones y sombras ajustados al escenario. Ignacio se orientó al lenguaje gráfico de las Máscaras. [Dirección artística](../Diseno/DIRECCION_ARTISTICA.md) · [Inventario de arte](../Diseno/ILUSTRACIONES_PENDIENTES.md).

La interfaz fue afinándose con las capturas del chat. **Pedir** y **Plantarse** pasaron a la derecha para liberar la mano. Los patrones se consultan bajo demanda y se resalta el más útil. El inventario usa fichas, sellos y objetos ilustrados. La tienda es una vitrina y la baraja ofrece detalle al enfocar. La portada alterna ilustraciones y lleva movimiento reducido. El dial de campanadas y los costes comunican acciones con iconos. En `121ee01`, los atajos se leen del mapa de entrada, el lienzo escala con Godot y se redujeron los textos repetidos de la mesa y la recompensa. [Hallazgos de legibilidad](Piloto%20y%20pr%C3%B3ximos%20cambios.md#comprobaciones-previas-de-i6-e-i7).

## Revisión de interfaz de I7

El aspecto de naipe físico y los acentos de Velas, Relojes, Llaves y Máscaras se comparten entre la mesa, el desglose y la recompensa. Los rótulos compactos muestran el ajuste o el intervalo en una insignia y el texto completo sigue disponible al enfocar la carta. Los sellos anticipan el progreso de los patrones, el dial muestra las campanadas restantes y el conteo relaciona cada suma con sus cartas y con el avance hacia la meta. La vitrina diferencia los servicios por su grabado. En recompensa, el foco permite consultar la carta y la elección explícita habilita la confirmación dorada. [Desglose y animación](../ITERACION_07.md#desglose-de-mano-resuelta--tapete-anotado) · [Revisión de las pantallas](../ITERACION_07.md#revisión-visual-de-las-pantallas).

## Ilustraciones y audio

En I10 se publicaron seis retratos transparentes de Vera, incluido el entusiasta revisado, junto con el fondo de la cocina y la CG de la salida de servicio. El cierre D utiliza su propio sello y el efecto de gaviotas. La figura cenital de Vera está integrada detrás del mostrador y se verificó en el Gabinete a 1024 × 576 y 1280 × 720. Queda pendiente la revisión manual en partida. [Lote 6 de ilustraciones](../Diseno/ILUSTRACIONES_PENDIENTES.md#lote-6--guion-v6-i10) · [Final D](../ITERACION_10.md#i10-02--final-d).

La página **03 · Ilustraciones actuales** de Figma reúne 181 imágenes del proyecto Godot en ocho secciones con los nombres de archivo originales. Incluye arte usado en el juego y escenas preparadas para más adelante. Los retratos y sprites conservan el fondo transparente. [Catálogo en Figma](https://www.figma.com/design/FtJBoUubQ3lC4jlsZ9RxNq?node-id=68-3968).

Los cuatro tapetes, el icono de campanada, los cuatro recuerdos y la CG de derrota se integraron con I6. I5 añadió cuatro ambientes de pasillo y cuatro temas de mesa en WAV, con fundidos y controles independientes. Los efectos, como el chasquido de porcelana y la campana, acompañan señales visibles. [Figma](../Diseno/FIGMA.md) · [Audio](../juego/audio/README.md) · [Piloto](Piloto%20y%20pr%C3%B3ximos%20cambios.md).

## Música y grabados en I15

La primera persona del piloto pidió otra banda sonora. I15 incorpora siete piezas en once archivos OGG, con instrumentos muestreados: exploración, portada, Gabinete y cuatro mesas con una capa de tensión que entra con el riesgo. Falta oírlas en el ejecutable. [Música de I15](../ITERACION_15.md#música-i15-p2) · [Nombres y requisitos](../juego/audio/README.md) · [Resultados del piloto](../RESULTADOS_PILOTO_I14.md).

Los ambientes y los efectos salen ahora de grabaciones CC0. Cada pasillo tiene un ambiente propio, y en ellos la exploración baja 14 dB para que se distinga. [Ambientes y efectos de I15](../ITERACION_15.md#ambientes-y-efectos-i15-p9).

I15 ajustó al guion tres cierres. El final D muestra el callejón al clarear el cielo, el A con los años propios tiene la quemadura en el pulgar y la frase del B alude a los hilos del grabado. [Grabados de I15](../ITERACION_15.md#grabados-y-guion-i15-p3).
