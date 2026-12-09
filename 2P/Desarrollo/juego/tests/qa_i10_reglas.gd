extends SceneTree
## I10-09: ventana de reglas del Custodio al primer asiento, en Visual Novel y Casual. Sin ventana:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i10_reglas.gd
const DESTINO := "res://exportaciones/qa/i10_reglas"

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_i10_reglas.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		for casual in [false, true]:
			var j: Control = load("res://casino/casino.tscn").instantiate()
			j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			root.add_child(j)
			j.guardado_activo = false
			await process_frame
			j._configurar_lectura()
			j.campana.experiencia_casual = casual
			AjustesJuego.reiniciar_consejos() # La marca vive en el perfil: cada captura, como la primera vez.
			j._entregar()
			j.entrar("custodio")
			j._jugar()
			var modo := "casual" if casual else "vn"
			await _foto("01_reglas_%s_%s" % [modo, tamano])
			if not casual:
				j.mesa.modal.contenido.find_child("boton_entendido", true, false).pressed.emit()
				await _foto("02_foco_iniciar_%s" % tamano)
			j.queue_free()
			await process_frame
	AjustesJuego.borrar()
	quit()
