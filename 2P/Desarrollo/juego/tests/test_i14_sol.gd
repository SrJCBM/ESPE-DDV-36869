extends GutTest

const Sesion := preload("res://casino/sesion_guardada_casino.gd")
const RUTA := "user://partida_i14_sol_test.json"
const CSV := "user://piloto_i14_sol_test.csv"

var _ruta_anterior: String

func before_each() -> void:
	_ruta_anterior = PartidaGuardada.ruta
	PartidaGuardada.ruta = RUTA
	PartidaGuardada.borrar()

func after_each() -> void:
	if DirAccess.dir_exists_absolute(RUTA + ".tmp"):
		DirAccess.remove_absolute(RUTA + ".tmp")
	PartidaGuardada.borrar()
	PartidaGuardada.ruta = _ruta_anterior
	if FileAccess.file_exists(CSV):
		DirAccess.remove_absolute(CSV)
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego._reanudar()
	juego.campana.recibir_invitacion()
	juego.entrar("custodio")
	return juego

func _victoria(juego) -> void:
	juego._jugar()
	juego.mesa.establecer_movimiento_reducido(true)
	var controlador: ControladorMesa = juego.mesa.controlador
	controlador.partida.meta = 1
	controlador.partida.mazo.assign([
		FabricaCartas.crear_carta(Palos.LLAVES, 2),
		FabricaCartas.crear_carta(Palos.VELAS, 3),
	])
	controlador.procesar_comando(IniciarMano.new())
	controlador.procesar_comando(Plantarse.new())
	juego.mesa.boton_iniciar_pedir.pressed.emit()

func _mando(indice: JoyButton) -> void:
	for pulsado in [true, false]:
		var evento := InputEventJoypadButton.new()
		evento.button_index = indice
		evento.pressed = pulsado
		get_viewport().push_input(evento)
	await get_tree().process_frame

func _tecla(indice: Key) -> void:
	for pulsado in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = indice
		evento.physical_keycode = indice
		evento.pressed = pulsado
		get_viewport().push_input(evento)
	await get_tree().process_frame

func test_recibo_con_mando_y_teclado_cancela_y_confirma_una_sola_vez() -> void:
	var juego = _casino()
	_victoria(juego)
	var recibo = juego.recompensa
	assert_eq(get_viewport().gui_get_focus_owner(), recibo.cartas[0])
	await _mando(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(get_viewport().gui_get_focus_owner(), recibo.cartas[1])
	await _mando(JOY_BUTTON_A)
	assert_eq(recibo.elegida, 1)
	await _tecla(KEY_ESCAPE)
	assert_eq(recibo.elegida, -1)
	assert_true(juego.campana.hay_recompensa())
	assert_eq(juego.campana.saldo, 20)
	await _mando(JOY_BUTTON_A)
	await _mando(JOY_BUTTON_A)
	assert_eq(juego.campana.baraja.size(), 24)
	await _mando(JOY_BUTTON_DPAD_DOWN)
	assert_eq(get_viewport().gui_get_focus_owner(), recibo.boton_confirmar)
	await _mando(JOY_BUTTON_A)
	assert_eq(juego.campana.baraja.size(), 25)
	assert_false(juego.campana.hay_recompensa())

func test_recibo_de_una_carta_pasa_solo_por_accion_explicita() -> void:
	var juego = _casino()
	juego.campana.superadas = 1
	assert_true(juego.campana.iniciar("recaudador"))
	juego.campana.cerrar(true, 0)
	var datos: Dictionary = juego.campana.a_datos()
	datos.erase("premio_pendiente")
	datos.recompensas.resize(1)
	juego.campana = CampanaCasino.desde_datos(datos)
	juego._mostrar_recompensa(juego.campana.premio_pendiente)
	watch_signals(juego.recompensa)
	await _tecla(KEY_ESCAPE)
	assert_signal_not_emitted(juego.recompensa, "resuelta")
	assert_string_contains(juego.recompensa._premio.text, "Premio ya acreditado")
	await _mando(JOY_BUTTON_DPAD_DOWN)
	assert_eq(get_viewport().gui_get_focus_owner(), juego.recompensa.boton_omitir)
	await _mando(JOY_BUTTON_A)
	assert_signal_emitted_with_parameters(juego.recompensa, "resuelta", [CampanaCasino.PASAR_RECOMPENSA])
	assert_false(juego.campana.hay_recompensa())

func test_guardar_falla_despues_de_cobrar_y_reintenta_sin_otro_pago() -> void:
	var juego = _casino()
	juego.guardado_activo = true
	_victoria(juego)
	assert_eq(int(PartidaGuardada.cargar().campana.premio_pendiente), 10)
	assert_eq(DirAccess.make_dir_absolute(RUTA + ".tmp"), OK)
	juego.recompensa.boton_fichas.pressed.emit()
	await get_tree().process_frame
	assert_eq(juego.campana.saldo, 23)
	assert_true(juego._aviso_guardado.visible)
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 20)
	assert_eq(PartidaGuardada.cargar().campana.recompensas.size(), 3)
	assert_eq(DirAccess.remove_absolute(RUTA + ".tmp"), OK)
	juego._reintentar_guardado()
	assert_false(juego._aviso_guardado.visible)
	assert_eq(juego.campana.saldo, 23)
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 23)
	assert_eq(PartidaGuardada.cargar().campana.recompensas, [])

func test_guardar_distingue_mesa_activa_de_error() -> void:
	var juego = _casino()
	juego.guardado_activo = true
	juego._jugar()
	assert_eq(juego.guardar(), Sesion.Guardado.APLAZADO)
	assert_false(juego._aviso_guardado.visible)

func test_gabinete_con_mando_previsualiza_y_compra_un_servicio() -> void:
	var juego = _casino()
	juego.campana.superadas = 1
	juego.campana.saldo = 20
	juego.tienda()
	var gabinete = juego.vitrina
	var retirar: Button = gabinete.fichas.filter(func(b: Button) -> bool: return b.id == "eliminar")[0]
	retirar.grab_focus()
	assert_eq(gabinete.detalle.titulo.text, CampanaCasino.TIENDA.buscar("eliminar").nombre)
	assert_false(gabinete.hay_seleccion())
	assert_string_contains(gabinete.detalle.resto.text, "16")
	await _mando(JOY_BUTTON_A)
	assert_true(gabinete.selector.visible)
	await _mando(JOY_BUTTON_A)
	assert_eq(get_viewport().gui_get_focus_owner(), gabinete.detalle.boton_comprar)
	await _mando(JOY_BUTTON_A)
	assert_eq(juego.campana.saldo, 16)
	assert_eq(juego.campana.baraja.size(), 23)
	assert_eq(get_viewport().gui_get_focus_owner(), retirar)

func test_piloto_es_optativo_y_registra_el_saldo_postpremio() -> void:
	var inactivo := RegistroPiloto.new(false, CSV)
	inactivo.evento("inicio", "portada")
	assert_false(FileAccess.file_exists(CSV))
	var registro := RegistroPiloto.new(true, CSV)
	var juego = _casino()
	juego.piloto = registro
	juego.campana.nombre = "Nombre Privado"
	registro.evento("sala", "192.168.1.10")
	_victoria(juego)
	registro.cerrar()
	var contenido := FileAccess.get_file_as_string(CSV)
	assert_false(contenido.contains("Nombre Privado"))
	assert_false(contenido.contains("192.168.1.10"))
	var lineas := contenido.strip_edges().split("\n")
	assert_eq(lineas[0], "ms,evento,contexto,saldo,puntos,campanadas,saldo_previo,premio,version,modo,dispositivo")
	var victoria := PackedStringArray()
	var ultimo := -1
	for linea in lineas.slice(1):
		var columnas := linea.strip_edges().split(",")
		assert_gte(int(columnas[0]), ultimo)
		ultimo = int(columnas[0])
		if columnas[1] == "victoria":
			victoria = columnas
	assert_false(victoria.is_empty())
	if not victoria.is_empty():
		assert_eq(Array(victoria.slice(2, 8)), ["custodio", "20", "10", "9", "10", "10"])
	assert_string_contains(contenido, "primera_mano,custodio")
	assert_string_contains(contenido, "oferta,custodio")


func test_continuar_avisa_si_restaura_respaldo_y_mantiene_el_recibo() -> void:
	var juego = _casino()
	juego.guardado_activo = true
	_victoria(juego)
	var oferta: Array = juego.campana.opciones_recompensa()
	juego._resolver_recompensa(0)
	var archivo := FileAccess.open(RUTA, FileAccess.WRITE)
	archivo.store_string('{"version":1,"campana":{"baraja":null}}')
	archivo.close()
	assert_true(juego.continuar())
	await get_tree().process_frame
	assert_true(juego._aviso_guardado.visible)
	assert_eq(juego._aviso_guardado.nombre.text, "Partida recuperada")
	assert_eq(juego.campana.saldo, 20)
	assert_eq(juego.campana.opciones_recompensa(), oferta)
	assert_string_contains(juego.recompensa._premio.text, "+10 fichas")
	juego._cerrar_aviso_guardado()
	assert_true(juego.recompensa.visible)

func test_piloto_registra_quiebra_y_una_primera_compra() -> void:
	var registro := RegistroPiloto.new(true, CSV)
	registro.iniciar_mesa(0)
	registro.cambio(VistaPublicaMesa.new({"fase": "decision", "numero_mano": 1,
		"cartas": [{"palo": "velas", "valor": 10}]}), "custodio", 0)
	var liquidacion := VistaPublicaMesa.new({"fase": "resolucion", "numero_mano": 1,
		"ultima_mano": {"quiebra": true}})
	registro.cambio(liquidacion, "custodio", 0)
	registro.cambio(liquidacion, "custodio", 0)
	registro.compra("subir", 15, 20)
	registro.compra("bajar", 10, 15)
	registro.cerrar()
	var contenido := FileAccess.get_file_as_string(CSV)
	assert_eq(contenido.count(",quiebra,custodio,"), 1)
	assert_eq(contenido.count(",primera_compra,"), 1)
	assert_eq(contenido.count(",compra,"), 2)


func test_recibo_con_raton_previsualiza_y_cobra_una_vez() -> void:
	var puerto := SubViewport.new()
	puerto.size = Vector2i(1440, 810)
	add_child_autofree(puerto)
	var juego = _casino()
	juego.reparent(puerto, false)
	_victoria(juego)
	await get_tree().process_frame
	var boton: Button = juego.recompensa.boton_fichas
	var centro := boton.get_global_rect().get_center()
	var mover := InputEventMouseMotion.new()
	mover.position = centro
	mover.global_position = centro
	puerto.push_input(mover, true)
	assert_true(juego.recompensa.titulo_detalle.text.contains("20 → 23"),
		"Puntero sobre %s en %s, centro %s" % [puerto.gui_get_hovered_control(), puerto.get_mouse_position(), centro])
	for pulsado in [true, false, true, false]:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.position = centro
		clic.global_position = centro
		clic.pressed = pulsado
		puerto.push_input(clic, true)
	assert_eq(juego.campana.saldo, 23)
	assert_eq(juego.campana.baraja.size(), 24)
	assert_false(juego.recompensa.visible)
