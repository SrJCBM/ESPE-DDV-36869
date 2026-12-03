extends SceneTree
## Capturas de la segunda parte de I8: firma del nombre, panel de cierre con resumen, voz de la
## anfitriona en la vitrina, notas nuevas y victorias completas. Sin ventana visible:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i8_firma.gd
const DESTINO := "res://exportaciones/qa/i8_firma"

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _juego() -> Control:
	var j: Control = load("res://casino/casino.tscn").instantiate()
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(j)
	j.guardado_activo = false
	await process_frame
	j._configurar_lectura()
	return j

func _quitar(j: Control) -> void:
	j.queue_free()
	await process_frame

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_i8_firma.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		# 1. Firma con el nombre por defecto, con uno largo con tildes y con el foco en Firmar.
		var j := await _juego()
		j.firma.abrir({}, true)
		await _foto("01_firma_defecto_%s" % tamano)
		j.firma.nombre.text = "Maximiliano José"
		j.firma.apellido.text = "Villalobos-Ñúñez"
		j.firma._reescribir()
		await _foto("02_firma_larga_%s" % tamano)
		j.firma.boton_firmar.grab_focus()
		await _foto("03_firma_foco_boton_%s" % tamano)
		await _quitar(j)
		# 2. Cierres de los finales A y C con el resumen.
		j = await _juego()
		j._entregar()
		j.campana.superadas = 4
		j.campana.gastadas = 42
		j.campana.nombre = "Maximiliano José"
		j.campana.apellido = "Villalobos-Ñúñez"
		j.campana.historia.merge({"decision.m4": "todas", "ignacio.destino": "en_la_baraja", "moral.sombra": "3"}, true)
		j._mostrar_cierre("a")
		await _foto("04_cierre_a_%s" % tamano)
		j._mostrar_cierre("c")
		await _foto("05_cierre_c_%s" % tamano)
		await _quitar(j)
		# 3. Vitrina: la voz al abrir y el aviso sin saldo.
		j = await _juego()
		j._entregar()
		j.entrar("tienda")
		j.tienda()
		await _foto("06_vitrina_voz_%s" % tamano)
		j.campana.saldo = 0
		j.vitrina._actualizar()
		j.vitrina._elegir("corona")
		await _foto("07_vitrina_sin_saldo_%s" % tamano)
		await _quitar(j)
		# 4. Notas nuevas en el vestíbulo y en los pasillos.
		j = await _juego()
		j._entregar()
		j.entrar("vestibulo")
		await _foto("08_vestibulo_puntos_%s" % tamano)
		j.examinar("jugadores")
		await _foto("09_nota_jugadores_%s" % tamano)
		await _quitar(j)
		for pasillo in ["pasillo_custodio", "pasillo_recaudador"]:
			j = await _juego()
			j._entregar()
			j.campana.superadas = 1
			j.entrar(pasillo, "vestibulo")
			await _foto("10_%s_puntos_%s" % [pasillo, tamano])
			j.examinar(pasillo)
			await _foto("11_%s_nota_%s" % [pasillo, tamano])
			await _quitar(j)
		# 5. Victoria de la Coleccionista con la línea del maestro.
		j = await _juego()
		j._entregar()
		j.campana.superadas = 3
		j.campana.historia["motivo"] = "ignacio"
		j.entrar("coleccionista")
		j._aviso("Mesa superada", j._linea_crupier("victoria"))
		await _foto("12_victoria_coleccionista_%s" % tamano)
		await _quitar(j)
	AjustesJuego.borrar()
	quit()
