extends GutTest
## I7-05 (1 dic 2026): recorrido mesa → pausa → inventario → regreso → reanudar con eventos de
## mando simulados. Comprueba el foco al abrir, al volver y al reanudar, y que la mano se conserva.
## No sustituye la prueba con mando físico, que sigue pendiente.

func before_each() -> void:
	AjustesJuego.borrar()
	AjustesJuego.guardar_consejos(false)

func after_each() -> void:
	AjustesJuego.borrar()
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego._entregar()
	juego._cerrar()
	return juego

## Pulsa y suelta un botón del mando y deja pasar un fotograma, como al jugar: el menú
## coloca sus botones antes de que la cruceta busque al vecino.
func _boton(indice: JoyButton) -> void:
	for pulsado in [true, false]:
		var evento := InputEventJoypadButton.new()
		evento.button_index = indice
		evento.pressed = pulsado
		get_viewport().push_input(evento)
	await get_tree().process_frame

func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()

func test_recorrido_con_mando_de_la_mesa_a_la_pausa_y_vuelta() -> void:
	var juego = _casino()
	juego.entrar("custodio")
	juego._jugar()
	juego.mesa.establecer_movimiento_reducido(true)
	var m: ControladorMesa = juego.mesa.controlador
	m.procesar_comando(IniciarMano.new())
	await get_tree().process_frame
	var plantarse: BaseButton = juego.mesa.boton_plantarse
	plantarse.grab_focus()
	var cartas: int = m.obtener_vista().cartas.size()
	await _boton(JOY_BUTTON_START)
	assert_eq(juego.menu.pantalla, "pausa", "Start pausa")
	assert_eq(_foco(), juego.menu.botones[0], "Al abrir, el foco está en Reanudar")
	await _boton(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_foco(), juego.menu.botones[1], "La cruceta baja a Inventario")
	await _boton(JOY_BUTTON_A)
	assert_eq(juego.menu.pantalla, "inventario", "A abre el inventario")
	assert_not_null(_foco(), "El inventario enfoca algo al abrirse")
	assert_true(juego.menu.is_ancestor_of(_foco()), "El foco queda dentro del inventario")
	await _boton(JOY_BUTTON_B)
	assert_eq(juego.menu.pantalla, "pausa", "B vuelve a la pausa")
	assert_eq(_foco().text, "Inventario", "El foco vuelve al botón que abrió el inventario")
	await _boton(JOY_BUTTON_B)
	assert_false(juego.menu.visible, "B en la pausa reanuda")
	assert_eq(_foco(), plantarse, "Reanudar devuelve el foco a Plantarse")
	assert_eq(m.obtener_vista().fase, "decision", "La mano sigue abierta")
	assert_eq(m.obtener_vista().cartas.size(), cartas, "Con las mismas cartas")

func test_volver_desde_opciones_y_confirmar_devuelve_el_foco_a_su_boton() -> void:
	var juego = _casino()
	juego.pausar()
	juego.menu.botones[3].grab_focus()
	juego.menu.botones[3].pressed.emit()
	assert_eq(juego.menu.pantalla, "opciones")
	juego.menu.botones[-1].pressed.emit()
	assert_eq(_foco().text, "Opciones")
	juego.menu.botones[4].grab_focus()
	juego.menu.botones[4].pressed.emit()
	assert_eq(juego.menu.pantalla, "confirmar")
	juego.menu.botones[0].pressed.emit()
	assert_eq(_foco().text, "Volver al inicio", "«Seguir jugando» vuelve a la opción que se eligió")
	juego.menu.abrir("pausa")
	assert_eq(_foco(), juego.menu.botones[0], "Abrir la pausa de nuevo empieza en Reanudar")
