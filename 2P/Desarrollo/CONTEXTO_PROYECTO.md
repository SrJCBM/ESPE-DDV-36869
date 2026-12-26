---
tags:
  - proyecto
---

# La Última Mesa

La Última Mesa es una campaña de cartas por turnos y novela visual, con exploración 2D en un casino sobrenatural. El juego está en [juego](juego/README.md) y usa Godot 4.7.2 con GDScript. La carpeta `2P/Desarrollo` se abre directamente como bóveda de Obsidian. Las notas de esta bóveda son los mismos Markdown que usa el equipo en Git.

En Obsidian, `Ctrl+P` y el comando **Rho Network: Open** abren el mapa orbital. La nota central del mapa abre este índice. Para localizar una iteración en el grafo, pulsa `/` y busca su nombre de archivo, por ejemplo `ITERACION_03`.

El mapa agrupa las notas por la etiqueta de su cabecera: `iteración`, `diseño`, `evidencia`, `técnica`, `balance`, `piloto`, `archivo` o `proyecto`. Una nota nueva lleva una de ellas. Git no guarda los ajustes de Obsidian, así que en otro equipo hay que elegir **Group by: Tags** en Rho Network y excluir las carpetas `juego/exportaciones` y `juego/addons`.

## Por dónde seguir

**I15, 26 de diciembre de 2026.** La versión 0.4.1 sigue en curso. Se completaron las doce correcciones de la revisión de Kenned (P1), la [música con once pistas verificadas en Godot](ITERACION_15.md#resultados-de-audio-en-godot) (P2), los [grabados de los finales A y D y la frase del B](ITERACION_15.md#grabados-y-guion-i15-p3) (P3), el estudio de la Corona (P7) y la [vuelta a la mesa tras perder](ITERACION_15.md#volver-a-la-mesa-tras-perder-i15-p8) (P8). Los [ambientes y efectos grabados](ITERACION_15.md#ambientes-y-efectos-i15-p9) (P9) están integrados y medidos, a falta de la escucha conjunta. Los seis desenlaces y seis partidas guardadas de I14 tienen cobertura automática. Quedan completar el piloto y resolver los hallazgos (P4), validar en equipos reales (P5) y entregar la versión de Windows (P6). Se recibieron dos de cinco cuestionarios de I14, que sigue en 0.4.0. [Plan de I15](ITERACION_15.md#plan) · [Resultados del piloto](RESULTADOS_PILOTO_I14.md) · [Entrega piloto I14](ITERACION_14.md) · [Estado del duelo](Diseno/DISENO_2_6_Y_DUELO_LAN.md).

**Cierre de I10, 16 de diciembre de 2026.** La entrega reúne el guion jugable de Vera y del Final D, la orientación de Visual Novel y Casual, la ventana del Custodio y la figura cenital de Vera en el Gabinete. El encargo se presenta antes de activar el contador. La [propuesta de I11](ITERACION_11.md) recoge las pruebas pendientes y las aplicaciones de los tres PDF de clase. [Cierre y evidencia](ITERACION_10.md) · [Validación de campaña](Contexto/Piloto%20y%20pr%C3%B3ximos%20cambios.md#validación-pendiente-de-i10).

**Cierre de I9, 4 de diciembre de 2026.** El auditor aprobó los once hallazgos. La entrega conserva la prueba con DualSense USB y añade el rediseño del mapa ilustrado. [Cierre y capturas](ITERACION_09.md#hallazgos-del-auditor-asignados-a-kenned).

**Decisión de arquitectura del duelo LAN.** El modelo es cliente-servidor autoritativo con un jugador como anfitrión. Su instancia ejecuta el servidor dentro del juego, valida las acciones de ambos jugadores y mantiene el estado oficial de la partida. [Arquitectura del duelo en I11](ITERACION_11.md#arquitectura-del-duelo-lan).

### Cortes anteriores

**Corte del 28 de noviembre de 2026.** Kenned publicó `121ee01` en `origin/main`. Se verificaron 370 de 370 pruebas GUT en dos corridas y nueve capturas de interfaz a 1024 × 576. Quedan la comprobación con mando real, la legibilidad de las cartas compactas y las tres sesiones de I6-07. La copia local estaba un commit atrás al actualizar estas notas. [Commit publicado](https://github.com/SrJCBM/ESPE-DDV-36869/commit/121ee015cff1c99bd76fe91daa969dbac1fe8bb9) · [Hallazgos y piloto](Contexto/Piloto%20y%20pr%C3%B3ximos%20cambios.md).

**Seguimiento del mismo día.** `main` local se sincronizó a `121ee01` y se conservó el trabajo de Obsidian. Se revisaron las cartas compactas de la baraja a 1024 × 576. La compilación y el protocolo con mando físico están listos. Quedan por ejecutar esa prueba y las tres sesiones. [Resultados y estado de I6-07](ITERACION_06.md#comprobaciones-previas-del-28-de-noviembre-de-2026).

**Revisión de interfaz de I7.** La copia de trabajo sobre `121ee01` incorpora el desglose animado de manos con varios patrones y la revisión visual de naipes, mesa, menús, exploración, diálogo, tienda y recompensa. Esa revisión reunió 21 capturas a 1024 × 576. [Cambios y evidencia de I7](ITERACION_07.md#revisión-visual-de-las-pantallas) · [Galería en Figma](https://www.figma.com/design/FtJBoUubQ3lC4jlsZ9RxNq?node-id=71-3968).

**Auditoría técnica del 29 de noviembre.** Se verificaron 380/380 pruebas GUT sobre la copia local con las correcciones de foco, animación, audio y guardado. [Registro y capturas de comprobación](ITERACION_07.md#auditoría-técnica-del-29-de-noviembre-de-2026).

**Separación de Casino y MesaUI.** Los coordinadores delegan la presentación, la navegación, el guardado y la construcción de consultas. La mesa recibe una proyección tipada con valores nulos para las Máscaras ocultas. La comparación antes y después coincidió en 22 capturas a 1024 × 576. [Proyección pública en I7](ITERACION_07.md#proyección-pública-tipada) · [Mapa de responsabilidades](ARQUITECTURA_Y_PATRONES.md#separación-de-coordinadores-en-i7).

**Novela visual de I7.** El modo NVL acumula texto en una página grande, E1–E5 se integran con la campaña y las cuatro decisiones morales tienen su propia puesta en escena. [Alcance y capturas de I7-10](ITERACION_07.md#i7-10--dirección-de-novela-visual-y-rutas-de-la-casa).

**Cierre del piloto I6-07.** El 30 de noviembre se registraron las tres sesiones. El Plano guio a las tres personas a la tienda y quedaron hallazgos de lectura del intervalo y los objetos. La prueba técnica con mando físico sigue pendiente. [Resultados del piloto](Diseno/PILOTO_I6_07.md#resumen-de-las-tres-sesiones).

- [Iteración 06](ITERACION_06.md) para revisar el estado de la entrega y los cambios recientes de interfaz.
- [Piloto I6-07](Diseno/PILOTO_I6_07.md) para consultar las tres sesiones y los hallazgos de usabilidad.
- [Iteración 05](ITERACION_05.md) y [balance de la campaña](BALANCE_CAMPANA.md) para consultar el recorrido, las recompensas y la evidencia sobre dificultad.

Antes de continuar, revisa `git status -sb` y `git log -5 --oneline` desde la raíz del repositorio. Comprueba qué rama y revisión estás usando. Para probar el piloto, usa la revisión elegida por el equipo y anótala junto con los resultados.

## Documentos según el trabajo

| Tema | Dónde mirar |
| --- | --- |
| Diseño y alcance | [Word 2.6](Diseno/Version_2_6/Documento_Diseno_La_Ultima_Mesa_v2_6.docx), [duelo LAN y vínculo con Graphify](Diseno/DISENO_2_6_Y_DUELO_LAN.md) y [plan de trabajo](PLAN_DE_TRABAJO.md) |
| Historia, diálogos y recuerdos | [Guion](Diseno/GUION_PROLOGO_Y_DIALOGOS.md) e [inventario de ilustraciones](Diseno/ILUSTRACIONES_PENDIENTES.md) |
| Arte, interfaz y pantallas | [Dirección artística](Diseno/DIRECCION_ARTISTICA.md), [Figma](Diseno/FIGMA.md) y [navegación](Diseno/NAVEGACION_PANTALLAS.md) |
| Godot, reglas y pruebas | [Arquitectura y patrones](ARQUITECTURA_Y_PATRONES.md), [catálogo](Diseno/CATALOGO_JUEGO.md) y [comandos del proyecto](juego/README.md) |

## Planes de iteración

- [Iteración 01](ITERACION_01.md)
- [Iteración 02](ITERACION_02.md)
- [Iteración 03](ITERACION_03.md)
- [Iteración 04](ITERACION_04.md)
- [Iteración 05](ITERACION_05.md)
- [Iteración 06](ITERACION_06.md)
- [Iteración 07](ITERACION_07.md)
- [Iteración 08](ITERACION_08.md)
- [Iteración 09](ITERACION_09.md)
- [Iteración 10](ITERACION_10.md)
- [Iteración 11: validación de campaña](ITERACION_11.md)
- [Iteración 12: decisiones con información suficiente](ITERACION_12.md)
- [Iteración 13: demo y cierre visual](ITERACION_13.md)
- [Iteración 14: desenlaces, práctica ampliada y duelo a tres rondas](ITERACION_14.md)
- [Iteración 15: correcciones, música y validación](ITERACION_15.md)

## Contexto del chat

- [Entregas y diseño](Contexto/Entregas%20y%20dise%C3%B1o.md)
- [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md)
- [Reglas y balance](Contexto/Reglas%20y%20balance.md)
- [Casino y novela visual](Contexto/Casino%20y%20novela%20visual.md)
- [Arte interfaz y audio](Contexto/Arte%20interfaz%20y%20audio.md)
- [Código equipo y pruebas](Contexto/C%C3%B3digo%20equipo%20y%20pruebas.md)
- [Piloto y próximos cambios](Contexto/Piloto%20y%20pr%C3%B3ximos%20cambios.md)

## Primer mensaje para un chat nuevo

Abre otro chat de Codex en la carpeta del repositorio y pega este mensaje para retomar I15.

```text
Estoy trabajando en La Última Mesa, en Godot 4.7.2. Lee
2P/Desarrollo/CONTEXTO_PROYECTO.md y 2P/Desarrollo/ITERACION_15.md.
Revisa Git y conserva mis cambios locales de Obsidian antes de sincronizar.

Quiero retomar I15 desde main. Comprueba si hay cambios posteriores del
equipo. Mantén pendientes la exportación, las pruebas con personas y la
prueba entre dos equipos hasta que lo indique. Registra cualquier avance por ID, estado y evidencia o pendiente.
```

Al terminar una tarea, registra la decisión, la evidencia de prueba y lo que queda por hacer en el plan de la iteración o en el documento correspondiente. Así el siguiente chat puede continuar desde el repositorio.
