---
tags:
  - iteración
---

# Iteración 13 · Versión 0.3.1 para demostración

[Guía del piloto](PILOTO_I13.txt) · [Auditoría inicial de Neon](AUDITORIA_I13.md) · [Diseño del duelo](Diseno/DISENO_2_6_Y_DUELO_LAN.md)

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md) · [Anterior: I12](ITERACION_12.md)

## Recorrido recomendado

Empezar en Práctica guiada. El Custodio reparte 5 y 7. Pedir lleva la suma a 16. Pedir otra vez la lleva a 19, con quiebra y cero puntos. Deshacer reconstruye la mano anterior. Plantarse da 16 × 8 = 128 puntos por el multiplicador base, tres Velas, Al filo y Racha. El ensayo usa el controlador real y no modifica la campaña. Se puede omitir o repetir desde Cómo jugar en el inicio.

En Casual, visitar al Custodio. La mesa señala riesgo, patrones, progreso hacia la meta y reacciones del crupier. Se añadieron sonidos de reparto, conteo y cierre, realce de las cartas participantes, transiciones de los paneles y cambios de contraste. Con movimiento reducido se omiten las animaciones. Tras la auditoría se agregaron consejos de Lente y Desglose cuando quedan disponibles y no hay un aviso prioritario.

Al conseguir el primer sello, comparar una carta con cobrar tres fichas adicionales o pasar. La oferta pendiente sobrevive al guardado y solo se resuelve una vez. Consultar la composición por palo, la media efectiva y las cartas altas en Inventario. En el Gabinete se puede revisar el cambio antes de gastar. El sello aparece con una animación y las fichas se desplazan al pagar.

## Economía

Sol comparó 500 semillas por escenario con margen 6. Cada celda indica campañas ganadas sobre 500.

| Estrategia | Elección | Precios 4/5/5 | Precios 3/4/4 |
|---|---|---:|---:|
| Servicios | Carta | 180 | 187 |
| Servicios | Fichas | 176 | 175 |
| Corona, Sello y servicios | Carta | 381 | 378 |
| Corona, Sello y servicios | Fichas | 357 | 357 |

Se conservan 4/5/5 para retirar, aumentar o disminuir una carta. La rebaja favoreció una combinación de estrategia y recompensa y no mejoró las otras tres. La opción de tres fichas evita introducir una nueva moneda o modificar las campanadas del encuentro. Los registros locales se encuentran en juego/exportaciones/i13-carta-*.log e i13-fichas-*.log. El piloto debe medir si el jugador predice el saldo y explica por qué elige la carta o las fichas.

## Duelo LAN

Una ronda independiente con umbral 17 y diez manos por persona. Gana el mayor puntaje, con posibilidad de empate. Se alternan manos completas. El anfitrión controla ambos mazos, valida acciones y turnos, y envía a cada jugador su mano pública y ambos marcadores. La vista omite el orden del mazo, identificadores y valores de Máscaras sin revelar. TCP 37117 en red local de confianza, sin autenticación ni cifrado. La salida voluntaria concede la victoria al rival. La pérdida de conexión cierra el duelo sin ganador.

El alcance es Pedir y Plantarse. Quedan para otro incremento las otras dos rondas, los objetos en red y la revancha sin reconectar.

## Evidencia técnica de la versión inicial 0.3.0

Código jugable en 0e05adb. Godot 4.7.2 y plantillas Windows correspondientes.

- GUT final aprobado con 605 pruebas de 57 scripts y 5814 aserciones. Los tres mensajes de configuración dañada proceden de las pruebas de recuperación de ajustes. Registro en juego/exportaciones/i13-final.log.
- Dos procesos con ventanas independientes en el mismo PC por 127.0.0.1. La ronda final terminó 182 a 135, diez manos por jugador, mismo ganador en las dos vistas. Se probó también abandono del anfitrión. GUT cubre interrupción de conexión, turno inválido y ocultación de datos.
- Práctica y portada a 1024 × 576, 1366 × 768 y 1920 × 1080. Las dos últimas resoluciones se fijaron en el recorrido de QA para evitar el recorte de la ventana por el escritorio. Texto al 100 y 140 % en el conjunto de recorridos. Hubo avisos intermitentes de cuatro instancias ObjectDB al cerrar la prueba automatizada a 1366. La repetición detallada y el EXE a ese tamaño cerraron sin avisos. Capturas en juego/exportaciones/qa/i13/.
- En campaña, una baraja preparada con Velas 2, 3, 4 y 8 alcanzó 204 puntos. Se comprobó el volteo de las tres cartas, la elección de fichas y una compra de Lente con saldo 28 → 22. El CSV opcional registró las acciones. El registro está desactivado por defecto.
- Navegación de mando simulada con cruceta, aceptar y volver. Windows enumeró un DualSense. Godot no informó un mando conectado en el recorrido. Faltan prueba física, conexión entre dos PC, recorrido manual de los cuatro finales y sesiones con jugadores nuevos.
- Ejecutable iniciado con perfil aislado, OpenGL, 150 fotogramas y salida 0. Se repitió con registro de piloto. El SHA-256 del ejecutable del ZIP coincide con el probado.

## Reproducción del cierre desde juego con Godot en PATH

~~~powershell
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot --resolution 1024x576 -s tests/qa_i13.gd -- practica
godot -s tests/qa_i13.gd -- practica exacta 1080
godot -s tests/qa_i13.gd -- campana --piloto
godot -s tests/qa_i13.gd -- mando
# En dos terminales, primero host y luego cliente
godot -s tests/qa_i13.gd -- host
godot -s tests/qa_i13.gd -- cliente
godot --headless --export-release "Windows Desktop" exportaciones/LaUltimaMesa-I13-Cierre.exe
~~~


## Próxima sesión de feedback

Probar con cinco jugadores nuevos. Registrar por separado quién eligió la práctica, tiempo hasta la primera mano, comprensión de umbral y quiebra, primera compra y disposición a repetir. Reservar la guía de demostración para después del intento sin ayuda. El cuestionario y el procedimiento del CSV están en PILOTO_I13.txt. Las simulaciones y las pruebas automatizadas no cuentan como sesiones humanas.


## Cierre visual de I13 · Windows 0.3.1

- Portada, Duelo, Inventario y Recibo revisados en Godot a 1024 × 576. Inventario con cuatro objetos y texto al 140 %: el Libro puede desplazarse y Ver baraja / Volver quedan en el pie fijo, dentro del marco. El Duelo usa un campo de conexión en papel con borde de foco visible, en línea con el registro de Corvera.
- Recibo: comprobados ambos títulos, texto al 100 % y 140 %, movimiento reducido y foco por carta. El aviso ya no se cruza con título ni premio; se omite cuando hay menos de tres cartas. Verificado también un recibo recuperado con una sola carta.
- GUT en perfil aislado: 606/606 en la suite completa. Tras el ajuste final del aviso, 51/51 en las suites enfocadas y los cuatro casos del Recibo renderizados correctamente. Duelo completo entre dos procesos del mismo equipo (diez manos por jugador, 241–156, resultado coincidente) y entrada, avance y regreso en Práctica con mando simulado.
- Esta sesión no revalidó un DualSense físico, dos equipos por LAN ni sesiones con jugadores nuevos. Esas comprobaciones no deben confundirse con las simuladas.
- La lección del Custodio transcurre en el tapete. El reloj marca el umbral de 17 y las muescas de las cartas descubiertas representan su valor. El libro se ajusta al contenido cuando está vacío. Para repetir la prueba con cuatro objetos, añade la opción libro al recorrido de campaña.

## Paquete para el piloto

Tras ajustar la altura del libro vacío, se repitió la batería completa en un perfil aislado. Pasaron las 606 pruebas de 57 scripts con 5839 aserciones. Registro local en juego/exportaciones/i13-cierre-gut.log.

Distribuir LaUltimaMesa-I13-Cierre-Windows.zip. Contiene LaUltimaMesa-I13-Cierre.exe y PILOTO_I13.txt. La versión 0.3.0 queda como referencia anterior al rediseño.

El ejecutable abrió con perfiles aislados a 1024 × 576 y a 1366 × 768 con registro de piloto. Ambas ejecuciones terminaron con código 0 tras 150 fotogramas. Se verificó la creación del CSV y la coincidencia del ejecutable comprimido con el probado. En la repetición del duelo con dos procesos locales, ambos registraron 266–128 tras diez manos por persona.

- EXE SHA-256 2FB659D9E344B5021EBBA3BFEA57F6CC9D96D50D52DDFF12C03E4C6B2551ABBB
- ZIP SHA-256 EC017EE7565BE5BFEA43684ED416706F1519E5B8792D4F91E22FF3E4297F1000
