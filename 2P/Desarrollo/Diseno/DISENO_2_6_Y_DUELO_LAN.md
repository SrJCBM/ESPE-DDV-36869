# Diseño 2.6 y duelo LAN

La revisión del 4 de diciembre de 2026 incorpora el apartado 10 del informe *Videojuego en red* y actualiza las capturas de la campaña. El duelo queda especificado para un incremento futuro. [Documento de diseño 2.6](Version_2_6/Documento_Diseno_La_Ultima_Mesa_v2_6.docx) · [Versión 2.5](Version_2_5/Documento_Diseno_La_Ultima_Mesa_v2_5.docx)

La 2.5 es la plantilla para futuras revisiones. Al incorporar contenido, reutilizar sus estilos de títulos y párrafos, las tablas con cabecera gris y las figuras de 5,5 pulgadas con pie en cursiva. La 2.6 aplica esas convenciones también al apartado LAN y a su diagrama. El ajuste se verificó en Word con el índice y la paginación actualizados en las 27 páginas.

## Diseño y base existente

- Duelo 1 contra 1 en una red local. Tres rondas con umbrales 17, 21 y 25, diez campanadas por jugador y barajas que se restablecen entre rondas. La Corona del riesgo y la Lente de humo forman parte de los recursos del duelo.
- El anfitrión mantiene el estado de la partida y valida las acciones. La sesión enviará una vista por jugador con turno, marcadores y datos autorizados. [Arquitectura y patrones](../ARQUITECTURA_Y_PATRONES.md)
- La campaña ya usa `VistaPublicaMesa` para excluir los valores ocultos. Esa proyección es la base para la vista del duelo. [Proyección pública](../juego/mesa/vista_publica_mesa.gd) · [Pruebas de visibilidad](../juego/tests/test_vista.gd)
- Una desconexión inesperada finaliza sin ganador. Abandonar voluntariamente concede la victoria al rival. El duelo vive en memoria. La campaña mantiene su propia persistencia. [Guardado de campaña](../juego/ajustes/partida_guardada.gd) · [Preferencias](../juego/ajustes/ajustes_juego.gd)

## Tareas para el incremento LAN

| ID | Estado | Evidencia o pendiente |
| --- | --- | --- |
| LAN-01 | Pendiente | Crear y unirse por IP. Probar dos instancias y mostrar un aviso ante una IP incorrecta. |
| LAN-02 | Pendiente | Mostrar quién está conectado y comenzar cuando ambos estén listos. |
| LAN-03 | Pendiente | Rechazar una acción fuera de turno sin cambiar el estado. |
| LAN-04 | Pendiente | Verificar que la vista recibida excluya el orden del mazo y los valores ocultos. |
| LAN-05 | Pendiente | Comprobar marcador, revancha, abandono y desconexión. |
| LAN-06 | Pendiente | Completar las tres rondas entre dos equipos y cotejar sus marcadores. |

### Primera ronda de verificación

El primer corte del duelo cubre una ronda de umbral 17 entre un anfitrión y un cliente, desde el vestíbulo de la sesión hasta el resultado. El anfitrión recibe la intención «Pedir» o «Plantarse», valida turno y estado y publica la vista de cada jugador después de aplicar un comando válido. Una acción fuera de turno debe dejar intactos el turno, el marcador y las manos. Cada cliente debe recibir únicamente los datos que le corresponden, con las Máscaras ocultas y el orden del mazo excluidos.

En dos instancias, conectar, marcar a ambos como listos, completar la ronda y cotejar el resultado. Repetir entre dos equipos de la misma red antes de cerrar LAN-06. La revisión de arquitectura se apoya en *Unidad 2 · Juegos en red*, pp. 21–22, 28–33 y 47, identificada en las [referencias de clase](../ITERACION_11.md#referencias-de-clase-aplicadas).

## Cómo se enlazan Obsidian y Graphify

Obsidian conserva las notas, las decisiones y sus vínculos con Word, código y pruebas. Graphify indexa esas notas junto con el proyecto y permite consultar las relaciones. Ambos trabajan sobre los Markdown de la bóveda Desarrollo. [Abrir el mapa interactivo local](../../../graphify-out/la-ultima-mesa/graph.html)

El HTML y el informe se generan en `graphify-out/la-ultima-mesa/` desde la raíz del repositorio. Desde cualquier clon con el grafo generado, esta consulta recorre el vínculo entre la especificación y el código público de mesa.

```powershell
graphify path "Diseño 2.6 y duelo LAN" "VistaPublicaMesa" --graph graphify-out/la-ultima-mesa/graph.json
```

En el siguiente corte, registrar aquí los cambios aprobados y actualizar el Word si cambia la especificación. Añadir los enlaces a los scripts, pruebas y notas de iteración antes de regenerar el grafo. [Reparto y seguimiento de I9](../ITERACION_09.md)
