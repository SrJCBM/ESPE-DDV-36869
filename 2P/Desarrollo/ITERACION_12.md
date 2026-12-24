---
tags:
  - iteración
---

# Iteración 12 · Decidir con información suficiente

[Iteración anterior](ITERACION_11.md) · [Ficha para jugadores](PILOTO_I12.txt)

[Núcleo del proyecto](CONTEXTO_PROYECTO.md) · [Recorrido por iteraciones](Contexto/Recorrido%20por%20iteraciones.md) · [Siguiente: I13](ITERACION_13.md)

La versión 0.2.1 busca que el jugador pueda explicar qué arriesga al pedir, cuánto necesita para ganar y a qué renuncia al gastar fichas. Mantiene las reglas, la economía 4/5/5 de los servicios y el formato de guardado de I11.

## Cambios para el piloto

- **Primera mesa.** En Casual, el Custodio anuncia las campanadas disponibles antes de tomar asiento. El diálogo usa la misma configuración del encuentro que la mesa.
- **Decisión.** Una mano visible que suma 13 con umbral 17 muestra un margen de 4 junto al resultado de plantarse. Si hay una Máscara sin revelar se conserva el intervalo. En el Recaudador se anticipa el saldo tras la comisión.
- **Entre manos.** Con 39 de 200 puntos y nueve campanadas, faltan 161. La referencia de 18 puntos por mano redondea hacia arriba 161/9. Es una orientación que se recalcula tras cada mano. En la última oportunidad se muestra el total pendiente.
- **Gabinete.** Con diez fichas, comprar la Lente por seis deja cuatro. El aviso identifica que faltarían seis para la Moneda mellada. Se elige la alternativa más cara que se podía comprar antes y quedaría fuera de presupuesto. La compra sigue requiriendo confirmación. Si se elige de inmediato, el consejo inicial ya no tapa el precio.

## Fundamento y observación

En *Unidad 2 Juegos en red*, p. 45, la economía se trata dentro del diseño persistente. Aquí se aplica el criterio de gestionar recursos y recompensas al saldo de una campaña individual. *Unidad 2 Jugador a Videojuego*, p. 32, y *Videojuego-jugador-Interfaz*, pp. 64–68, motivan la respuesta visible a las acciones. Los PDF se encuentran en la carpeta local de clase.

Probar con cinco jugadores nuevos, uno por sesión. Entregar el ZIP, evitar explicar las reglas y anotar tiempo hasta la primera mano, ayudas, motivo para plantarse y saldo que anticipa antes de confirmar. Pedir que identifique una alternativa que pierde y observar si logra tres compras útiles antes del Dueño. Registrar por separado si no llegó al Gabinete. Las preguntas posteriores están en el TXT. No se recopilan datos automáticamente.

## Propuesta para I13 y tercer parcial

1. Si menos de cuatro de cinco explican umbral y quiebra, prototipar una mano opcional de práctica que permita deshacer la última decisión.
2. Si se entiende el coste pero faltan fichas para tres compras útiles, comparar 4/5/5 y 3/4/4 con las mismas semillas. Medir saldo final, compras, victorias y acceso al final D antes de cambiar precios.
3. Repetir selección, compra y cancelación con DualSense físico y texto al 140 %. Registrar problemas de foco y de lectura con capturas.
4. Para el tercer parcial, aislar el prototipo de [duelo LAN](Diseno/DISENO_2_6_Y_DUELO_LAN.md) en dos equipos. Verificar turnos, ocultación de Máscaras y desconexión antes de añadir recompensas.

## Cartas y respuesta visual

Los grabados de Velas, Llaves, Relojes y Máscaras usan mipmaps y filtrado lineal al reducirse. La insignia reserva su espacio antes de dibujar el grabado. La pulsación ilumina el marco incluso con movimiento reducido. La prueba de cartas estrechas elimina primero el mínimo de la escena y comprueba los anchos de 65, 88, 102 y 126 píxeles.

## Validación y entrega

Código de juego en `46704c5`. Godot 4.7.2 estable y plantillas Windows de la misma versión. Desde la carpeta juego, con el ejecutable de Godot en PATH, se puede reproducir la verificación con estos comandos.

~~~powershell
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot --resolution 1024x576 --script res://tests/qa_i10_inicio.gd
godot --resolution 1024x576 --script res://tests/qa_i12.gd
godot --headless --export-release "Windows Desktop" exportaciones/LaUltimaMesa-I12.exe
~~~

- En ventana, el recorrido de inicio al 100 y 140 % terminó con cero errores. La primera ejecución avisó de recursos pendientes al salir. Las dos repeticiones, incluida la final con perfil nuevo, cerraron limpiamente.
- Las capturas de compra, decisión, ritmo y cartas están en `juego/exportaciones/qa/i12/`. La mano preparada suma 13 con dos Velas y permite verificar 39 puntos y margen 4.
- El ejecutable con datos integrados arrancó con OpenGL y cerró con código 0 tras 150 fotogramas. El ZIP incluye el EXE y el cuestionario. Se comprobó el SHA-256 del EXE dentro del ZIP contra el probado en Windows.
- EXE SHA-256 `F49C5C6E7B404A3E8A1E6F7058E68506F60B132201C559A6056DC6A9B0F2EE2D`
- ZIP SHA-256 `1185FC18BF1A1DCB2C034718954B78FEC6DC22F83BCCD8F2E66642CC3B5D125F`
- Pendientes de campo. Piloto con usuarios nuevos, DualSense físico y recorrido manual completo de los cuatro finales en el ejecutable.
- GUT final aprobó 592 de 592 pruebas en 55 scripts con 5657 aserciones. Los errores de lectura de configuración corresponden a los casos de archivos dañados de test_persistencia_i9.gd. Registro local en `juego/exportaciones/i12-final.log`.
