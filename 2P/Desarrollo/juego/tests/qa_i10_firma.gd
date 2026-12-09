extends SceneTree
## I10-07: aviso de firma incompleta (nombre sin apellido y apellido sin nombre). Sin ventana:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i10_firma.gd
const DESTINO := "res://exportaciones/qa/i10_firma"

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_i10_firma.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var j: Control = load("res://casino/casino.tscn").instantiate()
		j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(j)
		j.guardado_activo = false
		await process_frame
		j._configurar_lectura()
		j.firma.abrir(true)
		j.firma.nombre.text = "Ana"
		j.firma._reescribir()
		j.firma.firmar()
		await _foto("01_solo_nombre_%s" % tamano)
		j.firma.nombre.text = ""
		j.firma.apellido.text = "Soto"
		j.firma._reescribir()
		j.firma.firmar()
		await _foto("02_solo_apellido_%s" % tamano)
		j.firma.nombre.text = "Ana"
		j.firma.nombre.text_changed.emit("Ana")
		j.firma.firmar()
		await _foto("03_ambos_confirmar_%s" % tamano)
		j.queue_free()
		await process_frame
	AjustesJuego.borrar()
	quit()
