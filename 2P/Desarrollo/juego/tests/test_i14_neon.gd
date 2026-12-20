extends GutTest
## I14 (Neon): pruebas de mesa/HUD/consejos (I14-01), segunda lección opcional (I14-02),
## gamefeel con movimiento reducido (I14-03) y audio con debounce/master/tensión (I14-06).

const Mesa := preload("res://mesa/mesa.tscn")
const GuiaCustodio := preload("res://mesa/guia_custodio.gd")
const LeccionAvanzada := preload("res://duelo/leccion_avanzada.gd")
const PanelDuelo := preload("res://duelo/panel.gd")

var _ruta_ajustes := ""

class EspiaAudio:
	extends AudioCasino
	var reproducidos: Array[StringName] = []
	func reproducir(id: StringName, _tono := 0.0) -> void:
		reproducidos.append(id)

func before_each() -> void:
	_ruta_ajustes = AjustesJuego.ruta
	AjustesJuego.ruta = "user://test_i14_neon_ajustes.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_ajustes
	await get_tree().process_frame

func _mesa_con_cartas(ids: Array, en_campana := true, reducido := true):
	var mesa = Mesa.instantiate()
	mesa.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mesa.size = Vector2(1440, 810)
	if en_campana:
		var c := CampanaCasino.new()
		c.recibir_invitacion()
		c.iniciar("custodio")
		mesa.campana = c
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
	return mesa

func test_i14_01_globo_patron_se_coloca_abajo_sin_tapar_desglose() -> void:
	AjustesJuego.marcar_consejo("umbral")
	AjustesJuego.marcar_consejo("pedir")
	AjustesJuego.marcar_consejo("mascara")
	AjustesJuego.marcar_consejo("llave")
	var mesa = _mesa_con_cartas(["velas_08", "llaves_09"], true, true)
	mesa.consejos = true
	mesa.controlador.procesar_comando(IniciarMano.new())
	mesa.controlador.procesar_comando(Plantarse.new())
	assert_true(mesa.globo.visible)
	assert_eq(mesa.globo.id, "patron")
	assert_eq(mesa.globo.lado, "abajo")
	var caja_globo: Rect2 = mesa.globo._caja
	var rect_resultado: Rect2 = mesa._rect_en_lienzo(mesa._lectura)
	var rect_detalle: Rect2 = mesa._rect_en_lienzo(mesa._explicacion)
	assert_false(caja_globo.intersects(rect_resultado), "El globo de patrón no debe tapar el resultado")
	assert_false(caja_globo.intersects(rect_detalle), "El globo de patrón no debe tapar el desglose de bonos")

func test_i14_01_bocadillo_escala_duracion_y_no_solapa_retrato() -> void:
	var mesa = _mesa_con_cartas(["velas_05", "llaves_06"], true, true)
	assert_lt(mesa.bocadillo.position.y, 124.0, "El bocadillo se ubica por encima del retrato")
	mesa.bocadillo.mostrar("El Custodio", "Corta.")
	var dur_corta: float = mesa.bocadillo._duracion
	mesa.bocadillo.mostrar("El Custodio", "Esta es una línea considerablemente más extensa para verificar que el lector tenga tiempo suficiente.")
	var dur_larga: float = mesa.bocadillo._duracion
	assert_gt(dur_larga, dur_corta)
	assert_not_null(mesa.find_child("FondoSala", true, false), "La mesa de campaña incluye fondo ambiental atenuado")

func test_i14_01_guia_patron_no_recrea_pagina_y_mano_larga_es_legible() -> void:
	var guia := GuiaCustodio.new()
	add_child_autofree(guia)
	guia.ir_a_pagina(2)
	var boton_exacto: Button = guia.botones_patron["Punto exacto"]
	var id_antes := boton_exacto.get_instance_id()
	guia.mostrar_patron("Mano larga")
	assert_eq(guia.botones_patron["Punto exacto"].get_instance_id(), id_antes, "Cambiar de patrón no destruye la página")
	var cartas := 0
	for hijo in guia._contenedor_ejemplo.get_children():
		if hijo is Button:
			cartas += 1
			assert_gte(hijo.size.x, 70.0, "Cada carta de Mano larga conserva ancho legible")
	assert_eq(cartas, 5)

func test_i14_01_salto_conteo_acepta_mando_y_etiqueta_dinamica() -> void:
	var mesa = _mesa_con_cartas(["velas_08", "llaves_09"], true, false)
	mesa.controlador.procesar_comando(IniciarMano.new())
	mesa.controlador.procesar_comando(Plantarse.new())
	mesa.mostrar_desglose()
	var conteo = mesa.modal.contenido.find_child("ConteoDesglose", true, false)
	if conteo == null:
		for hijo in mesa.modal.contenido.get_children():
			if hijo.has_method("terminar") and hijo.has_method("iniciar"):
				conteo = hijo
				break
	assert_not_null(conteo)
	assert_not_null(conteo._secuencia)
	var evento := InputEventJoypadButton.new()
	evento.button_index = JOY_BUTTON_A
	evento.pressed = true
	conteo._input(evento)
	assert_null(conteo._secuencia, "JOY_BUTTON_A completa el conteo")
	mesa.cerrar_modal()

func test_i14_02_segunda_leccion_opcional_no_filtra_mascara_y_respeta_campana() -> void:
	var juego = load("res://casino/casino.tscn").instantiate()
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego.abrir_inicio()
	var saldo_inicial: int = juego.campana.saldo
	var baraja_inicial: int = juego.campana.baraja.size()
	juego.menu.find_child("practica", true, false).pressed.emit()
	var panel: PanelDuelo = juego.menu.especial
	# Flujo original intacto hasta paso 3
	panel._ensayar(3)
	assert_eq(panel.practica.partida.puntos, 128)
	# Entrar en segunda lección opcional
	panel._iniciar_leccion_avanzada()
	assert_true(panel.leccion_avanzada)
	var p0 := LeccionAvanzada.presentacion(panel.practica)
	assert_eq(p0.cuenta, "6 a 15")
	assert_false(str(p0.dialogo).contains("9"), "No anticipa el valor privado de la Máscara")
	assert_false(str(p0.pista).contains("9"), "La pista tampoco anticipa el valor privado")
	# Pedir Vela de 4 -> rango 10 a 19 (sin filtrar valor privado de la Máscara)
	panel._actuar_leccion_avanzada("pedir")
	var p1 := LeccionAvanzada.presentacion(panel.practica)
	assert_eq(p1.cuenta, "10 a 19")
	var valor_real: int = panel.practica.partida.mano[1].definicion.valor_impreso
	panel.practica.partida.mano[1].definicion.valor_impreso = 2
	assert_eq(LeccionAvanzada.presentacion(panel.practica).dialogo, p1.dialogo, "Cambiar valor privado no altera el texto")
	panel.practica.partida.mano[1].definicion.valor_impreso = valor_real
	# Plantarse -> quiebra (5 + 9 + 4 = 18 > 17)
	panel._actuar_leccion_avanzada("plantarse")
	var p2 := LeccionAvanzada.presentacion(panel.practica)
	assert_true(p2.quiebra)
	assert_string_contains(p2.cuenta, "0")
	assert_string_contains(p2.cuenta, "18")
	assert_string_contains(p2.pista, "Relojes 6→5")
	assert_string_contains(p2.pista, "Máscara=9")
	# Repetir misma situación y plantarse de inmediato -> 5 + 9 = 14 puntos válidos
	panel._actuar_leccion_avanzada("repetir")
	assert_eq(LeccionAvanzada.presentacion(panel.practica).cuenta, "6 a 15")
	panel._actuar_leccion_avanzada("plantarse")
	var p3 := LeccionAvanzada.presentacion(panel.practica)
	assert_false(p3.quiebra)
	assert_string_contains(p3.cuenta, "14")
	# Salir sin alterar campaña
	panel._actuar_leccion_avanzada("terminar")
	assert_eq(juego.menu.pantalla, "inicio")
	assert_eq(juego.campana.saldo, saldo_inicial)
	assert_eq(juego.campana.baraja.size(), baraja_inicial)

func test_i14_03_movimiento_reducido_mantiene_sfx_mascara_y_liquidar() -> void:
	var mesa = _mesa_con_cartas(["velas_05", "mascaras_07"], true, true)
	var espia := EspiaAudio.new()
	add_child_autofree(espia)
	mesa.activar_audio(espia)
	mesa.controlador.procesar_comando(IniciarMano.new())
	espia.reproducidos.clear()
	mesa.controlador.procesar_comando(Plantarse.new())
	assert_null(mesa._feedback, "Sin animación de conteo con movimiento reducido")
	assert_true(espia.reproducidos.has(&"mascara"), "Dispara SFX de máscara revelada en movimiento reducido")
	assert_true(espia.reproducidos.has(&"liquidar"), "Dispara SFX de liquidación en movimiento reducido")

func test_i14_06_audio_debounce_slider_master_y_silencio() -> void:
	var audio := AudioCasino.new()
	add_child_autofree(audio)
	var bus_master := AudioServer.get_bus_index(&"Master")
	var db_orig := AudioServer.get_bus_volume_db(bus_master)
	var mudo_orig := AudioServer.is_bus_mute(bus_master)
	# Debounce al arrastrar Interfaz rápidamente
	audio._reproducciones_slider = 0
	for nivel in [20, 25, 30, 35, 40]:
		audio.cambiar_volumen(&"Interfaz", nivel)
	assert_eq(audio._reproducciones_slider, 1, "Ráfagas de slider se agrupan con debounce")
	# Master y Silenciar todo
	audio.cambiar_master(50)
	assert_eq(AudioCasino.master(), 50)
	audio.establecer_silencio_total(true)
	assert_true(AudioCasino.silencio_total())
	assert_true(AudioServer.is_bus_mute(bus_master))
	audio.establecer_silencio_total(false)
	assert_false(AudioServer.is_bus_mute(bus_master))
	# ControlesSonido incluye General y Silenciar todo
	var controles := ControlesSonido.new()
	add_child_autofree(controles)
	controles.construir(audio, true)
	assert_not_null(controles.find_child("VolumenMaster", true, false))
	assert_not_null(controles.find_child("SilenciarTodo", true, false))
	# Tensión
	audio.ajustar_tension(true, true)
	assert_true(audio._tension_ultima)
	audio.ajustar_tension(false, false)
	assert_false(audio._tension_ultima)
	AudioServer.set_bus_volume_db(bus_master, db_orig)
	AudioServer.set_bus_mute(bus_master, mudo_orig)
