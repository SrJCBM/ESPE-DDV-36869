extends GutTest
## I13: gamefeel audiovisual de mesa, animación de combinaciones, ambiente, reacciones
## contextualizadas, legibilidad semántica y respeto estricto a movimiento reducido.

const Mesa = preload("res://mesa/mesa.tscn")

func after_each() -> void:
	await get_tree().process_frame

func _mesa(ids: Array, reducido := false):
	var mesa = Mesa.instantiate()
	mesa.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mesa.size = Vector2(1440, 810)
	add_child_autofree(mesa)
	mesa.establecer_movimiento_reducido(reducido)
	var orden: Array[CartaEnPartida] = []
	for id in ids:
		for carta in mesa.controlador.partida.mazo:
			if carta.definicion.id == id:
				orden.append(carta)
	for carta in mesa.controlador.partida.mazo:
		if not orden.has(carta):
			orden.append(carta)
	mesa.controlador.partida.mazo = orden
	mesa.controlador.procesar_comando(IniciarMano.new())
	return mesa

func test_tonos_de_reacciones_y_bocadillo_contextualizado() -> void:
	assert_eq(ReaccionesCrupier.tono("punto_exacto"), "triunfo")
	assert_eq(ReaccionesCrupier.tono("quiebra"), "tension")
	assert_eq(ReaccionesCrupier.tono("mascara_revelada"), "misterio")
	assert_eq(ReaccionesCrupier.tono("sentarse"), "neutral")
	var mesa = _mesa(["velas_08", "llaves_09"], true)
	mesa.bocadillo.mostrar("El Custodio", "«Exacto.»", "triunfo")
	assert_eq(mesa.bocadillo._tono_actual, "triunfo")
	assert_eq(mesa.bocadillo.modulate.a, 1.0, "Movimiento reducido muestra al instante")
	assert_eq(mesa.bocadillo._fondo.position.y, 0.0, "Sin desplazamiento en movimiento reducido")
	mesa.bocadillo.mostrar("El Custodio", "«Quiebra.»", "tension")
	assert_eq(mesa.bocadillo._tono_actual, "tension")
	var estilo := mesa.bocadillo._fondo.get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(estilo.border_color, Color("cf7366"))

func test_patron_al_filo_anima_cartas_y_vuelve_al_reposo() -> void:
	# 6 + 10 = 16 -> Al filo (umbral 17), sin Punto exacto ni Máscaras.
	var mesa = _mesa(["velas_06", "velas_10"], false)
	mesa.controlador.procesar_comando(Plantarse.new())
	assert_true(mesa._feedback != null and mesa._feedback.is_valid())
	await get_tree().create_timer(1.0).timeout
	assert_eq(mesa._lectura.scale, Vector2.ONE)
	assert_eq(mesa._puntos.scale, Vector2.ONE)
	for carta in mesa.mano.fila.get_children():
		assert_eq(carta._visual.position, Vector2.ZERO)
		assert_eq(carta._visual.scale, Vector2.ONE)
		assert_eq(carta._visual.modulate, Color.WHITE)
	for boton in mesa.franja_patrones.get_children():
		assert_eq(boton.scale, Vector2.ONE)
		assert_eq(boton.modulate, Color.WHITE)

func test_movimiento_reducido_evita_transiciones_en_modal_y_respuesta() -> void:
	var mesa = _mesa(["velas_08", "llaves_08"], true)
	mesa.controlador.procesar_comando(Plantarse.new())
	assert_null(mesa._feedback)
	assert_eq(mesa._respuesta._flotantes.size(), 0)
	mesa.mostrar_ayuda()
	assert_true(mesa.modal.visible)
	assert_eq(mesa.modal.modulate.a, 1.0)
	assert_eq(mesa.modal.panel.scale, Vector2.ONE)
	mesa.cerrar_modal()

func test_ambiente_tapete_y_legibilidad_semantica_de_riesgo() -> void:
	# Umbral exacto: 8 + 9 = 17
	var mesa = _mesa(["velas_08", "llaves_09"], true)
	assert_eq(mesa._lectura.get_theme_color("font_color"), Color("f6d680"))
	assert_eq(mesa._explicacion.get_theme_color("font_color"), Color("f6d680"))
	# Quiebra segura: 10 + 9 = 19 > 17
	var mesa_quiebra = _mesa(["velas_10", "llaves_09"], true)
	assert_eq(mesa_quiebra._tablero._ambiente_actual, "tension")
	assert_eq(mesa_quiebra._lectura.get_theme_color("font_color"), Color("f49c90"))
	mesa_quiebra.controlador.procesar_comando(Plantarse.new())
	assert_eq(mesa_quiebra._tablero._ambiente_actual, "quiebra")

func test_audio_registra_sonidos_de_gamefeel_mesa() -> void:
	assert_true(AudioCasino.SONIDOS.has(&"patron"))
	assert_true(AudioCasino.SONIDOS.has(&"mascara"))
	assert_true(AudioCasino.SONIDOS.has(&"umbral"))
	var mesa = _mesa(["velas_05", "llaves_06"], true)
	var servicio := AudioCasino.new()
	add_child_autofree(servicio)
	mesa.activar_audio(servicio)
	assert_eq(mesa._respuesta.audio, servicio)
