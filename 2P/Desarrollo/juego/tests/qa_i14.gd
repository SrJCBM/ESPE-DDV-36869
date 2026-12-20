extends Node
## La escena sola deja el desenlace D abierto para inspección en MCP.
## -- serie recorre los seis cierres a 100 y 140 % y prueba la baraja.
const DESTINO := "res://exportaciones/qa/i14/"
@export var portada := false
var juego
var fallos := 0

func _ready() -> void:
	call_deferred("_probar")

func _comprobar(ok: bool, id: String) -> void:
	if not ok:
		fallos += 1
		push_error(id)

func _foto(id: String) -> void:
	for i in 5: await get_tree().process_frame
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_comprobar(img.save_png(DESTINO + id + "_%d.png" % img.get_width()) == OK, id)

func _nuevo() -> void:
	if is_instance_valid(juego):
		juego.queue_free()
		await get_tree().process_frame
	juego = load("res://casino/casino.tscn").instantiate()
	add_child(juego)
	juego.guardado_activo = false
	juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame

func _tecla(tecla: Key) -> void:
	# Salir del callback de dibujo antes de inyectar una pulsación en la ventana.
	await get_tree().process_frame
	for estado in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = tecla
		evento.pressed = estado
		get_viewport().push_input(evento, true)
		await get_tree().process_frame

func _probar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	AjustesJuego.ruta = "user://qa_i14.cfg"
	AjustesJuego.guardar_movimiento_reducido(true)
	if portada:
		await _nuevo()
		juego.abrir_inicio()
		return
	if OS.get_cmdline_user_args().has("1080"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_window().size = Vector2i(1920, 1080)
		await get_tree().process_frame
	var serie := OS.get_cmdline_user_args().has("serie")
	for escala in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", escala)
		for id in ["d", "b", "c", "todas", "propias", "ninguna"]:
			await _nuevo()
			if id != "c":
				juego._entregar()
				juego._cerrar()
				juego.campana.superadas = 4
				juego.campana.gastadas = 38
				juego.campana.historia.merge({"decision.m4": "ocupar" if id == "b" else id, "ignacio.destino":"vitrina"}, true)
			juego._mostrar_cierre(id if id.length() == 1 else "a")
			if not serie: return
			await _foto("final_%s_%d" % [id, escala])
			var hoja: Control = juego.libro.get_node("Estampa")
			_comprobar(hoja.get_node("Memoria").get_rect().end.y <= 149 and hoja.get_node("Balance").has_focus(), id)
			await _tecla(KEY_ENTER)
			await _foto("balance_%s_%d" % [id, escala])
			_comprobar(juego.libro.lista.is_visible_in_tree(), "Balance " + id)
			_comprobar(juego.libro.primero.get_global_rect().end.y <= juego.libro.get_global_rect().end.y, "Botón " + id)
	await _nuevo()
	juego.abrir_inicio()
	juego.menu.abrir("practica")
	var panel = juego.menu.especial
	panel._ensayar(3)
	panel._iniciar_leccion_avanzada()
	panel._actuar_leccion_avanzada("plantarse")
	for accion in ["llaves", "conservar", "llaves", "devolver", "oferta", "carta", "oferta", "cobrar", "retirar", "libre", "libre_plantarse"]:
		panel._actuar_leccion_avanzada(accion)
		await _foto("tutorial_" + accion)
		if accion == "devolver":
			_comprobar(panel.practica.partida.puntos > 0, "Cambio de Llave")
		if accion == "conservar":
			_comprobar(panel.practica.partida.quiebras == 1, "Quiebra por conservar")
	panel._actuar_leccion_avanzada("terminar")
	_comprobar(not juego.campana.recibida, "Progreso durante ensayo")
	await _nuevo()
	juego._entregar()
	juego._cerrar()
	juego.entrar("custodio")
	await _tecla(KEY_B)
	_comprobar(juego.vista_baraja.visible, "Abrir baraja")
	await _tecla(KEY_B)
	_comprobar(not juego.vista_baraja.visible, "Cerrar baraja")
	juego.campana.historia["decision.m1"] = "rechazar"
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	var mesa = juego.mesa
	await get_tree().process_frame
	if mesa.modal.visible:
		mesa.cerrar_modal()
	mesa.boton_iniciar_pedir.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	var antes: int = mesa.controlador.partida.mano.size()
	for intento in 3:
		await _tecla(KEY_B)
		_comprobar(juego.vista_baraja.visible and not mesa.can_process(), "Baraja en mesa %d" % intento)
		if intento < 2:
			await _tecla(KEY_B)
			_comprobar(not juego.vista_baraja.visible and mesa.can_process(), "Volver con B")
	await _foto("baraja")
	await _tecla(KEY_ESCAPE)
	_comprobar(not juego.vista_baraja.visible and mesa.can_process() and antes == mesa.controlador.partida.mano.size(), "Regresar a mano")
	print("I14 fallos: ", fallos)
	get_tree().quit(int(fallos > 0))
