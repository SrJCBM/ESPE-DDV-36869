extends SceneTree
## godot --path . --resolution 1024x576 --script res://tests/qa_i10_inicio.gd

const DESTINO := "res://exportaciones/qa/i10_inicio"
var _errores := 0

func _init() -> void:
	call_deferred("_verificar")

func _verificar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	AjustesJuego.ruta = "user://ajustes_qa_i10_inicio.cfg"
	AjustesJuego.guardar_movimiento_reducido(true)
	for escala in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", escala)
		var juego: Control = load("res://casino/casino.tscn").instantiate()
		juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(juego)
		await process_frame
		juego.abrir_inicio()
		juego.menu.botones[0].pressed.emit()
		await _foto("experiencia_%s" % escala)
		juego.menu.botones[1].pressed.emit()
		juego.iniciar_prologo()
		juego.historia.completar()
		await _foto("prologo_casual_%s" % escala)
		juego.historia.saltar()
		await _foto("ruta_entrada_%s" % escala)
		juego.entrar("vestibulo", "entrada")
		await _foto("ruta_mostrador_%s" % escala)
		juego._entregar()
		juego.entrar("custodio", "pasillo_custodio")
		juego._presentar_jefe()
		juego.dialogo.completar()
		await _foto("custodio_casual_%s" % escala)
		juego.dialogo.botones[0].pressed.emit()
		await _foto("reglas_primera_mano_%s" % escala)
		juego.queue_free()
		await process_frame
	AjustesJuego.borrar()
	print("I10 inicio: %d errores" % _errores)
	quit(int(_errores > 0))

func _foto(nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var imagen := root.get_texture().get_image()
	if imagen.get_size() != Vector2i(1024, 576) or imagen.save_png("%s/%s.png" % [DESTINO, nombre]) != OK:
		printerr("Captura inválida: ", nombre)
		_errores += 1
