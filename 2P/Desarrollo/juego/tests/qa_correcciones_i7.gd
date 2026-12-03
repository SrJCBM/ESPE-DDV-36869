extends SceneTree
## Capturas de las correcciones visuales del 3 dic 2026: preguntas del prólogo, plano de la sala y
## cifras de cada crupier. godot --path . --resolution 1280x720 --position 30000,30000 --script res://tests/qa_correcciones_i7.gd
const DESTINO := "res://exportaciones/qa/i7_correcciones"

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _juego() -> Control:
	var j: Control = load("res://casino/casino.tscn").instantiate()
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(j)
	j.guardado_activo = false
	await process_frame
	return j

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_correcciones.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	var j := await _juego()
	j.historia.reducido = true
	j.iniciar_prologo()
	var n := 0
	for _paso in range(200):
		j.historia.completar()
		if j.historia.botones.is_empty():
			j.historia.avanzar()
			continue
		n += 1
		await _foto("prologo_pregunta_%d" % n)
		j.historia.elegir(0)
		if n >= 3: break
	j.queue_free()
	await process_frame
	for sala in ["vestibulo", "pasillo_recaudador", "coleccionista"]:
		j = await _juego()
		j._entregar()
		j._cerrar()
		j.campana.superadas = 2
		j.entrar(sala)
		j.visitante.movido.emit()
		j.minimapa.ampliado = true
		await _foto("plano_%s" % sala)
		j.queue_free()
		await process_frame
	for jefe in CampanaCasino.MESAS:
		j = await _juego()
		j._entregar()
		j._cerrar()
		j.campana.superadas = CampanaCasino.MESAS.find(jefe)
		j.entrar(jefe)
		j._presentar_jefe()
		await _foto("cifras_%s" % jefe)
		j.queue_free()
		await process_frame
	AjustesJuego.borrar()
	quit()
