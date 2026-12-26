---
tags:
  - técnica
---

# Código equipo y pruebas

[Volver al contexto](../CONTEXTO_PROYECTO.md)

El reparto inicial fue Kenned en base, acciones, estados e integración, Ariel en cartas y puntuación, y Julio en interfaz, dirección visual y experiencia. Después Kenned asumió trabajo de guion, navegación y pulido de pantallas. El traspaso privado para sus herramientas se preparó fuera del repositorio. En las entregas se pidió usar commits normales sin coautoría y verificar las ramas antes de integrar. [Plan de trabajo](../PLAN_DE_TRABAJO.md).

El juego emplea objetos de comando, estados de mesa y recursos de datos para baraja, reglas y tienda. La UI consume una vista pública que oculta los valores reservados. Se ordenó la estructura por dominio y presentación, se usó Godot MCP como apoyo y Graphify para revisar dependencias. Antes de delegar una tarea, consulta los documentos y la versión que realmente está activa. [Arquitectura y patrones](../ARQUITECTURA_Y_PATRONES.md) · [Herramientas](../ENTORNO_Y_HERRAMIENTAS.md).

Las pruebas han cubierto cálculo, navegación, diálogos, foco, fallos de colisión, inventario y campaña. Se diagnosticaron nodos huérfanos de la vitrina y de la mesa, el retorno del foco de pausa y el cierre al levantarse con P después del final. La revisión de 329 pruebas correspondía a `c3c49de`. Las revisiones posteriores incluyeron la campaña con cada objeto inicial y el tutorial contextual. Para informar una cifra, ejecuta GUT en la revisión exacta y registra qué comprobó. [Pruebas y exportación](../juego/README.md).

Kenned publicó la revisión técnica de I6 en `121ee01`. `PilaPantallas` identifica qué control recibe la entrada. El casino actualiza el objetivo, el minimapa y las pistas por eventos. El guion, las notas y el inventario de mesa se separaron en sus propios archivos. El catálogo centraliza los límites de objetos, `ingresar()` y `gastar()` gestionan el saldo y los ajustes se mantienen en memoria y se guardan al cambiar. La migración de la vista pública a tipos explícitos se sigue en I7-05. [Commit en GitHub](https://github.com/SrJCBM/ESPE-DDV-36869/commit/121ee015cff1c99bd76fe91daa969dbac1fe8bb9).

## Evidencia de I15

El 26 de diciembre pasaron 706 pruebas de 67 scripts con 6797 aserciones en Windows. Son nuevas la compatibilidad con OGG y las capas de música, el recorrido automático hasta los seis finales, las partidas guardadas con el ejecutable de I14, las opciones del simulador, la vuelta a la mesa tras perder y los ambientes y efectos grabados. Faltan el duelo entre dos equipos, el mando físico y los finales a mano en el ejecutable. [Validación de I15](../ITERACION_15.md#validación-i15-p5) · [Comandos del simulador](../BALANCE_CAMPANA.md#repetir-la-prueba) · [Evidencia del duelo](../EVIDENCIA_DUELO_I14.md).

## Evidencia de I10

El guion jugable en `3272d8c` registró 581/581 pruebas GUT en 55 scripts. Tras integrar el arte en `f6f53a7`, se verificaron la importación de los ocho recursos y 38/38 pruebas específicas de Final D, guion y Vitrina. La ventana del Custodio se guarda por perfil y «Repetir los consejos» la restablece. La pasada con DualSense queda en el [plan de I11](../ITERACION_11.md). [Evidencia por ID](../ITERACION_10.md#verificación-de-entrega) · [Validación pendiente](Piloto%20y%20pr%C3%B3ximos%20cambios.md#validación-pendiente-de-i10).

## Pruebas de I6 e I7

El 28 de noviembre se repitió GUT en una copia limpia de `121ee01` con Godot 4.7.2. Ambas corridas pasaron 370 de 370 pruebas, con 3.273 aserciones por corrida. Se revisaron nueve capturas a 1024 × 576. Las tres sesiones de I6-07 se registraron después y cerraron el piloto. [Piloto y próximos cambios](Piloto%20y%20pr%C3%B3ximos%20cambios.md).

Para el desglose de I7, el evaluador entrega los índices participantes de cada patrón y la proyección pública los lleva a la mano resuelta. El desglose dibuja las relaciones entre cartas y patrones. El conteo anima los datos del resultado y la mesa coordina el foco al abrir y cerrar. La corrida de I7 sobre `121ee01` con cambios locales registró 373/373 pruebas GUT en 39 scripts, con 3.360 aserciones. Las 17 capturas de ventana documentan la revisión visual. El informe local de Graphify está en `graphify-out/la-ultima-mesa` desde la raíz de Git y cruza archivos de Godot con las notas enlazadas. [Criterios y comprobaciones de I7](../ITERACION_07.md#i7-05--uiux-y-arquitectura).
