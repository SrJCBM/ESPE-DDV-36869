---
tags:
  - diseño
---

# Audio de La Última Mesa

[Plan de la música en I15](../../ITERACION_15.md#música-i15-p2) · [Ambientes y efectos en I15](../../ITERACION_15.md#ambientes-y-efectos-i15-p9)

Desde I15, la música usa instrumentos muestreados y los ambientes y efectos salen de grabaciones CC0. Los sonidos anteriores se sintetizaron con ondas sinusoidales y ruido, en mono a 22.050 Hz. El ajuste de canal se abre con **V** y se conserva entre sesiones.

| Sonido | Canal | Evento |
| --- | --- | --- |
| Música | Música | Exploración, portada, Gabinete y mesas. Tabla en [Música en OGG](#música-en-ogg-y-capa-de-tensión-i15-p2) |
| Casino | Ambiente | `casino.ogg`: portada, entrada, vestíbulo, galería y Gabinete |
| Pasillos de los jefes | Ambiente | `pasillo_*.ogg`: el pasillo, su sala y su mesa |
| Paso, puerta, campana y naipe | Efectos | Desplazamiento efectivo, transición de sala, inicio de mano y movimiento o revelación de cartas |
| Sello y Quiebra | Efectos | Avisos no diegéticos de victoria, Punto exacto y Quiebra |
| Porcelana | Efectos | Chasquido seco y breve durante la transformación de Klein al perder |
| Interfaz | Interfaz | Confirmación y muestra del volumen |

El audio pertenece a la presentación. `AudioCasino` convierte eventos aceptados en sonidos y `ControlesSonido` comparte la vista de volumen entre exploración y mesa. Los pasos y naipes varían levemente de tono para evitar repeticiones idénticas. Cada evento de juego tiene una indicación visual.

Al cambiar de espacio, música y ambiente se funden en 0,7 s. Sentarse añade el tema de la mesa y levantarse devuelve la exploración. De los bucles sintetizados de I5 quedan los cuatro temas de mesa en `recursos/ambientes_i5/`, y `salon_sin_ventanas.wav`, como respaldo si falta una pista en OGG. Los once efectos antiguos siguen en `recursos/` porque el [script de mezcla](../../Musica/ambientes/efectos.py) los mide para fijar los niveles. El juego no los usa. [Documento de diseño 2.5](../../Diseno/Version_2_5/Documento_Diseno_La_Ultima_Mesa_v2_5.docx).

**I8 (guion v5).** Dos efectos nuevos: **Tic** (golpe seco y resonancia metálica de 1,1 s) suena al colocar el primer y el tercer sello (E1 y E3) y al cerrar el final C; **Pájaros** (trinos de 3,2 s sobre aire suave) suena cuando cede la verja en el final A. Ambos en el canal de Efectos.

**I10-02 (guion v6.1).** **Gaviotas** (tres graznidos que caen de tono sobre un rumor de agua, 3,4 s) suena al salir al callejón en el final D, después del tic de la cerradura. En el canal de Efectos.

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

## Ambiente del casino

`recursos/ambientes/casino.ogg` sustituye a `aire_del_casino.wav` desde el 26/12/2026. El [script de mezcla](../../Musica/ambientes/casino.py) usa cinco MP3 HQ de Freesound y tres WAV de piano vertical de VSCO 2 Community Edition desde `~/Music/Lum-I15/ambientes/`, fuera del repositorio. Verifica sus huellas SHA-256 antes de mezclar con NumPy y FFmpeg. El aire de la sala se solapa en el empalme. Siete crujidos espaciados de forma irregular producen reflejos mediante copias atenuadas y retardadas de las mismas tomas. Se filtra el aire por encima de 440 Hz y se añaden quince notas suaves de piano sin pulso fijo. La resonancia final continúa al comienzo.

| Archivo | Fuente | Autor | Enlace | Licencia | Fecha de consulta |
|---|---|---|---|---|---|
| `casino.ogg` | Biblioteca vacía · `635727_612689-hq.mp3` | kyles | [Freesound 635727](https://freesound.org/people/kyles/sounds/635727/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `casino.ogg` | Aire grave de interior · `215293_336074-hq.mp3` | pushkin | [Freesound 215293](https://freesound.org/people/pushkin/sounds/215293/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `casino.ogg` | Crujido de madera 1 · `618085_11204664-hq.mp3` | sit_walk | [Freesound 618085](https://freesound.org/people/sit_walk/sounds/618085/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `casino.ogg` | Crujido de madera 3 · `618083_11204664-hq.mp3` | sit_walk | [Freesound 618083](https://freesound.org/people/sit_walk/sounds/618083/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `casino.ogg` | Tarima de madera V9 · `506664_4921277-hq.mp3` | Rudmer_Rotteveel | [Freesound 506664](https://freesound.org/people/Rudmer_Rotteveel/sounds/506664/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `casino.ogg` | Piano vertical · La3 · `Player_dyn1_rr1_018.wav` | Versilian Studios | [VSCO 2 CE, 018](https://github.com/sgossner/VSCO-2-CE/blob/master/Keys/Upright%20Piano/Player_dyn1_rr1_018.wav) | [CC0 1.0](https://github.com/sgossner/VSCO-2-CE/blob/master/LICENSE) | 2026-12-25 |
| `casino.ogg` | Piano vertical · La4 · `Player_dyn1_rr1_024.wav` | Versilian Studios | [VSCO 2 CE, 024](https://github.com/sgossner/VSCO-2-CE/blob/master/Keys/Upright%20Piano/Player_dyn1_rr1_024.wav) | [CC0 1.0](https://github.com/sgossner/VSCO-2-CE/blob/master/LICENSE) | 2026-12-25 |
| `casino.ogg` | Piano vertical · La5 · `Player_dyn1_rr1_030.wav` | Versilian Studios | [VSCO 2 CE, 030](https://github.com/sgossner/VSCO-2-CE/blob/master/Keys/Upright%20Piano/Player_dyn1_rr1_030.wav) | [CC0 1.0](https://github.com/sgossner/VSCO-2-CE/blob/master/LICENSE) | 2026-12-25 |

**Verificación del OGG Vorbis.** Estéreo a 44,1 kHz, 132 s, 5.821.200 muestras por canal, −30,55 dBFS RMS y −15,86 dBFS de pico. FFmpeg decodificó dos vueltas idénticas sin muestras añadidas ni perdidas. El salto máximo entre la última muestra y la primera fue 0,00049 en escala lineal, inferior al percentil 99 de los cambios entre muestras en el medio segundo alrededor de la unión (0,00132).

## Ambientes de los cuatro pasillos · Versión 2

**Mezcla aprobada e integrada.** En los cuatro pasillos, la música de exploración baja 14 dB (multiplicador de amplitud `0,199526`) con un fundido de 0,7 s. El ambiente y los efectos conservan su nivel. La reducción se aplica al emisor de la música y no a su canal: no reinicia la pieza, no se acumula entre pasillos y no toca las preferencias, el silencio ni las atenuaciones de diálogo y guion. Las salas y las mesas suenan a su nivel normal. [Mediciones](../../ITERACION_15.md#ambientes-y-efectos-i15-p9).

**Fuentes de los pasillos.** El [script de mezcla](../../Musica/ambientes/pasillos.py) verifica las huellas de los MP3 HQ de Freesound guardados en `~/Music/Lum-I15/ambientes/`. Se eliminó la toma de biblioteca de los cuatro pasillos. Cada entrada se comprobó simulando el fundido de 0,7 s del juego.

- **Custodio.** El péndulo completa 32 oscilaciones. Las campanas lejanas entran en la primera y reaparecen a intervalos irregulares.
- **Recaudador.** Cuentas de madera aisladas y agrupadas para recrear un ábaco, seguidas de monedas, hojas de papel y crujidos del tablero.
- **Coleccionista.** Un golpe de cristal precede a la corredera de la vitrina. Las resonancias de copa quedan separadas por pausas.
- **Dueño.** La corriente de aire acompaña la verja de hierro y los pasos que resuenan en el mármol.

| Archivo | Fuente | Autor | Enlace | Licencia | Fecha de consulta |
|---|---|---|---|---|---|
| `pasillo_coleccionista.ogg` | Glass Ding.flac | qubodup | [Freesound 189318](https://freesound.org/people/qubodup/sounds/189318/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_coleccionista.ogg` | Wine Glass Resonance | timsc | [Freesound 170335](https://freesound.org/people/timsc/sounds/170335/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_coleccionista.ogg` | glass-door-slide01.flac | Aiyumi | [Freesound 191948](https://freesound.org/people/Aiyumi/sounds/191948/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_custodio.ogg` | TOLLING BELL | SamuelGremaud | [Freesound 454855](https://freesound.org/people/SamuelGremaud/sounds/454855/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_custodio.ogg` | Tick-Tock - Pendulum Family Clock | Vrymaa | [Freesound 797574](https://freesound.org/people/Vrymaa/sounds/797574/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_dueno.ogg` | Ambience Stereo_Interior Wind Through Window | JORDI77RS | [Freesound 840120](https://freesound.org/people/JORDI77RS/sounds/840120/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_dueno.ogg` | iron gate 2.mp3 | ibrizie | [Freesound 621168](https://freesound.org/people/ibrizie/sounds/621168/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_dueno.ogg` | walk_up_marble_steps | T.I.B | [Freesound 788712](https://freesound.org/people/T.I.B/sounds/788712/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_recaudador.ogg` | Crujido de madera 1 | sit_walk | [Freesound 618085](https://freesound.org/people/sit_walk/sounds/618085/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_recaudador.ogg` | Rattle.wav | purplereptar | [Freesound 449440](https://freesound.org/people/purplereptar/sounds/449440/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_recaudador.ogg` | Take-108 Coins 1.wav | BrodieSound | [Freesound 631599](https://freesound.org/people/BrodieSound/sounds/631599/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |
| `pasillo_recaudador.ogg` | Turning page (heavy paper) | xkeril | [Freesound 856497](https://freesound.org/people/xkeril/sounds/856497/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 2026-12-25 |

**Comprobación con FFmpeg.** OGG Vorbis estéreo a 44,1 kHz. Cada vuelta dura 96 s y contiene 4.233.600 muestras por canal. Se decodificaron dos vueltas consecutivas e idénticas de cada archivo. En los cuatro casos el salto entre la última muestra y la primera quedó por debajo del percentil 99 de las diferencias entre muestras en el medio segundo que rodea la unión.

| Archivo | RMS (dBFS) | Pico (dBFS) |
|---|---:|---:|
| `pasillo_coleccionista.ogg` | -30,12 | -13,70 |
| `pasillo_custodio.ogg` | -30,10 | -14,17 |
| `pasillo_dueno.ogg` | -30,08 | -16,74 |
| `pasillo_recaudador.ogg` | -30,16 | -13,32 |

## Efectos de I15 · Versión 3 con −6 dB aprobada

**Integrados.** El juego carga los once WAV de `recursos/efectos/`. Los archivos ya incluyen la reducción de 6 dB, así que las ganancias de reproducción y los cambios de tono no variaron. Se importan en PCM, sin normalizar, recortar ni comprimir. `tests/test_ambientes_i15.gd` comprueba que Godot conserva cada muestra.

Los once WAV coinciden muestra por muestra con sus fragmentos de la escucha aprobada `once_v3_menos6.wav`. Son PCM mono de 16 bits a 44,1 kHz, sin silencio inicial y con la duración exacta de los originales. La versión 3 ya estaba 1,92 dB por debajo de los originales. La aprobación sustituye el margen inicial de ±2 dB para estos efectos y deja el RMS y el pico 7,92 dB por debajo de las referencias.

El [script de mezcla](../../Musica/ambientes/efectos.py) usa grabaciones externas al repositorio. Con `--escucha` genera la secuencia aprobada y otra de campana, naipe, sello y porcelana en tono grave, normal y agudo. Todas las fuentes se distribuyen bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

| Archivo | Fuente | Autor | Enlace | Licencia | Fecha de consulta |
|---|---|---|---|---|---|
| `naipe.wav` | `card-shove-1.ogg`, `card-slide-6.ogg` | Kenney Vleugels | [Casino Audio 1.1](https://kenney.nl/assets/casino-audio) | CC0 | 2026-12-25 |
| `sello.wav` | `chips-stack-3.ogg`, `chips-stack-4.ogg` | Kenney Vleugels | [Casino Audio 1.1](https://kenney.nl/assets/casino-audio) | CC0 | 2026-12-25 |
| `quiebra.wav` | `chips-collide-4.ogg`, `chips-handle-5.ogg`, `chips-stack-4.ogg` | Kenney Vleugels | [Casino Audio 1.1](https://kenney.nl/assets/casino-audio) | CC0 | 2026-12-25 |
| `interfaz.wav` | `chip-lay-1.ogg`, `chips-collide-4.ogg` | Kenney Vleugels | [Casino Audio 1.1](https://kenney.nl/assets/casino-audio) | CC0 | 2026-12-25 |
| `campana.wav` | desk bell center.mp3 | tonmayster | [Freesound 685111](https://freesound.org/people/tonmayster/sounds/685111/) | CC0 | 2026-12-25 |
| `campana.wav`, `sello.wav`, `porcelana.wav`, `tic.wav` | Glass Ding.flac | qubodup | [Freesound 189318](https://freesound.org/people/qubodup/sounds/189318/) | CC0 | 2026-12-25 |
| `sello.wav`, `quiebra.wav`, `puerta.wav` | heavy door open and close.wav | lartti | [Freesound 513793](https://freesound.org/people/lartti/sounds/513793/) | CC0 | 2026-12-25 |
| `porcelana.wav` | Porcelain Shards | IENBA | [Freesound 763616](https://freesound.org/people/IENBA/sounds/763616/) | CC0 | 2026-12-25 |
| `paso.wav` | walk_up_marble_steps | T.I.B | [Freesound 788712](https://freesound.org/people/T.I.B/sounds/788712/) | CC0 | 2026-12-25 |
| `puerta.wav` | 2022-02-06 wood creak 1.wav | sit_walk | [Freesound 618085](https://freesound.org/people/sit_walk/sounds/618085/) | CC0 | 2026-12-25 |
| `tic.wav` | Tick-Tock - Pendulum Family Clock | Vrymaa | [Freesound 797574](https://freesound.org/people/Vrymaa/sounds/797574/) | CC0 | 2026-12-25 |
| `pajaros.wav` | bird song | F1tz | [Freesound 795995](https://freesound.org/people/F1tz/sounds/795995/) | CC0 | 2026-12-25 |
| `gaviotas.wav` | seagull call / squawk / cry | mycompasstv | [Freesound 738675](https://freesound.org/people/mycompasstv/sounds/738675/) | CC0 | 2026-12-25 |
| `gaviotas.wav` | Waves and seagulls | JosephSardin | [Freesound 500355](https://freesound.org/people/JosephSardin/sounds/500355/) | CC0 | 2026-12-25 |
