---
tags:
  - diseño
---

# Audio de La Última Mesa

[Plan de la música en I15](../../ITERACION_15.md#música-i15-p2)

Los WAV incluidos se sintetizaron para el proyecto con ondas sinusoidales, envolventes y ruido filtrado por amplitud. El motivo instrumental dura 12 segundos y el ambiente 8. Las pistas se muestrearon a 22.050 Hz en mono. El ajuste de canal se abre con **V** y se conserva entre sesiones.

| Sonido | Canal | Evento |
| --- | --- | --- |
| Salón sin ventanas | Música | Motivo instrumental de exploración |
| Aire del casino | Ambiente | Bucle que representa el entorno sonoro de las salas |
| Pasillos de los jefes | Ambiente | Péndulo del Custodio, ábaco del Recaudador, cristal de la Coleccionista y aire de la verja del Dueño |
| Temas de mesa | Música | Campanas y contrabajo, piano seco, timbre de cristal y cuerdas graves, respectivamente |
| Paso, puerta, campana y naipe | Efectos | Desplazamiento efectivo, transición de sala, inicio de mano y movimiento o revelación de cartas |
| Sello y Quiebra | Efectos | Avisos no diegéticos de victoria, Punto exacto y Quiebra |
| Porcelana | Efectos | Chasquido seco y breve durante la transformación de Klein al perder |
| Interfaz | Interfaz | Confirmación y muestra del volumen |

El audio pertenece a la presentación. `AudioCasino` convierte eventos aceptados en sonidos y `ControlesSonido` comparte la vista de volumen entre exploración y mesa. Los pasos y naipes varían levemente de tono para evitar repeticiones idénticas. Cada evento de juego tiene una indicación visual.

Los ocho bucles originales de I5 se sintetizaron para el proyecto. Se guardan en `recursos/ambientes_i5/` como WAV PCM mono de 16 bits a 22.050 Hz. Los pasillos duran 24 s y las mesas 96 s. Al entrar en el sector se funde el ambiente en 0,7 s. Sentarse añade el tema de la mesa y levantarse devuelve el motivo de exploración. [Documento de diseño 2.5](../../Diseno/Version_2_5/Documento_Diseno_La_Ultima_Mesa_v2_5.docx).

**I8 (guion v5).** Dos efectos nuevos, sintetizados igual que el resto: **Tic** (golpe seco y resonancia metálica de 1,1 s) suena al colocar el primer y el tercer sello (E1 y E3) y al cerrar el final C; **Pájaros** (trinos de 3,2 s sobre aire suave) suena cuando cede la verja en el final A. Ambos en el canal de Efectos.

**I10-02 (guion v6.1).** **Gaviotas** (tres graznidos que caen de tono sobre un rumor de agua, 3,4 s) suena al salir al callejón en el final D, después del tic de la cerradura. Sintetizado igual que el resto, en el canal de Efectos.

## Música en OGG y capa de tensión (I15-P2)

Las pistas nuevas se guardan en `recursos/musica/` con estos nombres. Se pueden añadir de una en una: mientras falte una, suena la pieza anterior en WAV.

| Archivo | Suena en | Si falta |
| --- | --- | --- |
| `exploracion.ogg` | Vestíbulo, galería y pasillos | `salon_sin_ventanas.wav` |
| `portada.ogg` | Pantalla de inicio | La de exploración |
| `gabinete.ogg` | Gabinete | La de exploración |
| `mesa_custodio.ogg`, `mesa_recaudador.ogg`, `mesa_coleccionista.ogg`, `mesa_dueno.ogg` | Base de cada mesa | `mesa_*.wav` |
| `mesa_custodio_tension.ogg`, `mesa_recaudador_tension.ogg`, `mesa_coleccionista_tension.ogg`, `mesa_dueno_tension.ogg` | Capa de tensión de cada mesa | La mesa conserva el cambio de tono de I13 |

La base y la tensión arrancan a la vez y se repiten juntas. La capa está en silencio, sube a −8 dB con riesgo alto y a 0 dB en la última campanada, con un fundido de 0,8 s. Con capa, ni la música ni el ambiente cambian de tono. Las dos pistas deben durar lo mismo, con un margen de 0,01 s. Si no coinciden, el juego avisa en la consola y toca solo la base. El juego activa el bucle, así que no hace falta marcarlo al importar.

| Pista | Herramienta y versión | Fecha | Indicaciones usadas | Licencia |
| --- | --- | --- | --- | --- |
| Pendiente | | | | |

Las pruebas están en `tests/test_musica_i15.gd` y usan tonos mínimos de `tests/musica/`, generados con ffmpeg.
