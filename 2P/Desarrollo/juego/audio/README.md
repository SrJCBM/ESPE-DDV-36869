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

Las once pistas están en `recursos/musica/`. [I15-P2 se cerró el 25/12/2026](../../ITERACION_15.md#resultados-de-audio-en-godot) tras verificar los bucles, los niveles y las cuatro transiciones de tensión. La última columna indica qué reproduce el juego si falta un archivo.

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
| `exploracion.ogg` · El reloj sin esfera | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Composición original para casino victoriano, tranquila, elegante y algo inquietante. Piano, violonchelo solista, cuerdas y arpa en 3/4, con variaciones de tiempo y dinámica, forma A–B–A′–C y reverberación continua. Re menor, 3/4, negra a 75, 64 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_custodio.ogg` · La cadena bajo la mesa | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Base autónoma con campanas tubulares, contrabajo, piano y violonchelo. Llamadas espaciadas y respuestas de arco. Sol menor, 6/8, negra a 80, 64 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_custodio_tension.ogg` · La cadena bajo la mesa | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Capa aditiva de pizzicato, trémolo de cuerdas y timbales sincronizada con la base. Sol menor, 6/8, negra a 80, 64 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `portada.ogg` · La Casa recuerda | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Presentar el misterio de la Casa con celesta, piano, arpa y cuerdas. Re menor, 4/4, negra a 75, 48 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `gabinete.ogg` · Hilo de cobre | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Taller íntimo con guitarra de nailon, arpa, piano y violonchelo. Fa mayor, 3/4, negra a 80, 64 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_recaudador.ogg` · Saldo pendiente | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Piano seco de ataques cortos y silencios irregulares. La menor, 4/4, negra a 96, 64 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_recaudador_tension.ogg` · Saldo pendiente | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Añadir pizzicato, viola y contratiempos de piano. La menor, 4/4, negra a 96, 64 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_coleccionista.ogg` · La vitrina vacía II | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Melodía de celesta con piano suave, violonchelo sostenido y arpa ocasional. Mi menor, 3/4, negra a 64, 56 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_coleccionista_tension.ogg` · La vitrina vacía II | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Añadir cuerdas graves y pulsación regular en pizzicato. Mi menor, 3/4, negra a 64, 56 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_dueno.ogg` · El peso de los años | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Cuerdas graves y lentas con respuestas de piano. Do menor, 4/4, negra a 60, 40 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |
| `mesa_dueno_tension.ogg` · El peso de los años | Python 3.14.10, NumPy 2.5.4, FluidSynth 2.6.4 y FFmpeg 7.1.4-Jellyfin (libvorbis) | 2026-12-25 | Añadir arcos cortos, trémolo grave y timbales. Do menor, 4/4, negra a 60, 40 compases. | Banco MuseScore_General 0.2.0 SF2 · [MIT](https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General_License.md) |

Las pruebas están en `tests/test_musica_i15.gd` y usan tonos mínimos de `tests/musica/`, generados con ffmpeg.
