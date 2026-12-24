---
tags:
  - diseño
---

# Diseño 2.6 y duelo LAN

La revisión del 4 de diciembre de 2026 incorpora el apartado 10 del informe *Videojuego en red* y actualiza las capturas de la campaña. El duelo se implementó en I13 e I14 y se corrigió en I15. [Evidencia del duelo](../EVIDENCIA_DUELO_I14.md) · [Correcciones de I15](../ITERACION_15.md#correcciones) · [Documento de diseño 2.6](Version_2_6/Documento_Diseno_La_Ultima_Mesa_v2_6.docx) · [Versión 2.5](Version_2_5/Documento_Diseno_La_Ultima_Mesa_v2_5.docx)

La 2.5 es la plantilla para futuras revisiones. Al incorporar contenido, reutilizar sus estilos de títulos y párrafos, las tablas con cabecera gris y las figuras de 5,5 pulgadas con pie en cursiva. La 2.6 aplica esas convenciones también al apartado LAN y a su diagrama. El ajuste se verificó en Word con el índice y la paginación actualizados en las 27 páginas.

## Diseño y base existente

- Duelo 1 contra 1 en una red local. Tres rondas con umbrales 17, 21 y 25, diez campanadas por jugador y barajas que se restablecen entre rondas. El diseño 2.6 preveía la Corona del riesgo y la Lente de humo como recursos del duelo, pero la versión actual no las incluye.
- El duelo usa **cliente-servidor autoritativo con un jugador como anfitrión**. Su instancia ejecuta el servidor y también participa en el duelo. La otra instancia se conecta como cliente. El anfitrión mantiene el estado oficial y valida las acciones de ambos jugadores. La sesión publica una vista por jugador con turno, marcadores y datos autorizados. [Arquitectura del duelo en I11](../ITERACION_11.md#arquitectura-del-duelo-lan) · [Arquitectura y patrones](../ARQUITECTURA_Y_PATRONES.md)
- La campaña ya usa `VistaPublicaMesa` para excluir los valores ocultos. Esa proyección es la base para la vista del duelo. [Proyección pública](../juego/mesa/vista_publica_mesa.gd) · [Pruebas de visibilidad](../juego/tests/test_vista.gd)
- Una desconexión inesperada finaliza sin ganador. Abandonar voluntariamente concede la victoria al rival. El duelo vive en memoria. La campaña mantiene su propia persistencia. [Guardado de campaña](../juego/ajustes/partida_guardada.gd) · [Preferencias](../juego/ajustes/ajustes_juego.gd)

## Reglas vigentes que cambian esta especificación

- La mesa ofrece partida rápida, con umbral 17, o tres rondas con umbrales 17, 21 y 25.
- La Corona, la Lente y los demás objetos de la campaña no están disponibles en el duelo, y las Llaves no se devuelven.
- Tras 90 segundos sin jugar, la mano se cierra sola. Es una regla propuesta en I15.
- Cerrar la ventana a mitad del duelo cuenta como abandono. Un corte de red termina sin ganador.
- En cada revancha se alterna quién abre.
- Los dos equipos comparan `VERSION`, en `duelo/sesion.gd`, al conectar. Si no coincide, la partida no empieza. Hay que subir ese número cuando cambien las reglas o los mensajes.

## Tareas para el incremento LAN

| ID | Estado | Evidencia o pendiente |
| --- | --- | --- |
| LAN-01 | Hecho | Crear y unirse por IP, con dos instancias locales y aviso ante una dirección no válida. |
| LAN-02 | Hecho | La mesa muestra al rival y empieza cuando ambos están listos. |
| LAN-03 | Hecho | `test_servidor_filtra_mascaras_e_ignora_turno_invalido`, en `tests/test_i13.gd`. |
| LAN-04 | Hecho | La misma prueba y `test_vista_valida_rechaza_fuera_de_rango_nan_y_datos_privados`, en `tests/test_duelo_i14.gd`. |
| LAN-05 | Hecho | Marcador, revancha, abandono y desconexión en `tests/test_duelo_i14.gd` y `tests/test_correcciones_i14.gd`. |
| LAN-06 | Parcial | Las tres rondas coinciden entre dos procesos del mismo equipo. Falta repetirlas entre dos equipos. |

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
