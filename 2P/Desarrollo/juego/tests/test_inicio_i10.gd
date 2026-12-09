extends GutTest
## I10-06: «Nueva partida» reproduce el prólogo completo después de firmar, también cuando el
## intento anterior se abandonó con una escena abierta o tras «Saltar leído» o «Saltar escena».
## I10-07: una firma personalizada exige nombre y apellido.

const RUTA_PARTIDA := "user://partida_prueba_inicio_i10.json"
var _ruta_partida := ""
var _ruta_ajustes := ""

func before_each() -> void:
	_ruta_partida = PartidaGuardada.ruta
	_ruta_ajustes = AjustesJuego.ruta
	PartidaGuardada.ruta = RUTA_PARTIDA
	AjustesJuego.ruta = "user://ajustes_prueba_inicio_i10.cfg"
	PartidaGuardada.borrar()
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)

func after_each() -> void:
	PartidaGuardada.borrar()
	PartidaGuardada.ruta = _ruta_partida
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_ajustes
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = true
	return juego

func _textos(juego) -> Array:
	return juego.menu.botones.map(func(b: Button) -> String: return b.text)

func _pulsar(juego, texto: String) -> void:
	for boton: Button in juego.menu.botones:
		if boton.text == texto:
			boton.pressed.emit()
			return
	fail_test("Falta «%s» en %s" % [texto, _textos(juego)])

## Desde el inicio hasta el primer cuadro del prólogo, en Visual Novel y con la firma en blanco.
func _empezar(juego, nombre := "", apellido := "") -> void:
	if _textos(juego).has("Nueva partida"):
		_pulsar(juego, "Nueva partida")
		_pulsar(juego, "Empezar de nuevo")
	else:
		_pulsar(juego, "Entrar al casino")
	_pulsar(juego, "Visual Novel")
	assert_true(juego.firma.visible, "La firma va antes del prólogo")
	juego.firma.nombre.text = nombre
	juego.firma.apellido.text = apellido
	juego.firma.boton_firmar.pressed.emit()
	juego.firma.boton_confirmar.pressed.emit()

func _assert_prologo_completo(juego, contexto: String) -> void:
	assert_true(juego.cinematica.activa, "%s: el prólogo está en pantalla" % contexto)
	assert_eq(juego.historia.conversacion, GuionCasino.PROLOGO, "%s: el prólogo completo, no el abreviado" % contexto)
	assert_eq(juego.historia.actual, "p0_1", "%s: empieza en la primera línea" % contexto)
	assert_false(juego.historia.saltando, "%s: «Saltar leído» empieza apagado" % contexto)
	assert_false(juego.campana.historia.has("farolero"), "%s: sin elecciones del prólogo anterior" % contexto)

func _leer(juego, lineas: int) -> void:
	for i in lineas:
		juego.historia.completar()
		juego.historia.avanzar()

## Pausar durante una escena y volver al inicio abandona el intento.
func _abandonar(juego) -> void:
	juego.pausar()
	assert_eq(juego.menu.pantalla, "pausa")
	juego.volver_al_inicio()
	assert_false(juego.cinematica.activa, "Volver al inicio no deja la escena abierta debajo")
	assert_false(juego.historia.visible)

func test_sin_guardado_el_prologo_abandonado_vuelve_a_empezar() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	_empezar(juego)
	_assert_prologo_completo(juego, "Primer viaje")
	_leer(juego, 6)
	assert_eq(juego.historia.actual, "p0a_4")
	_abandonar(juego)
	assert_eq(_textos(juego)[0], "Entrar al casino", "Sin invitación no hay partida guardada")
	_empezar(juego)
	_assert_prologo_completo(juego, "Tras abandonar sin guardado")

func test_con_guardado_nueva_partida_reproduce_el_prologo_completo() -> void:
	var juego = _casino()
	juego.campana.recibir_invitacion()
	juego.campana.historia["vio_vestibulo"] = "true"
	juego.guardar()
	assert_true(PartidaGuardada.existe())
	juego.abrir_inicio()
	_empezar(juego)
	assert_false(PartidaGuardada.existe(), "«Empezar de nuevo» borra la partida guardada")
	_assert_prologo_completo(juego, "Con guardado")
	assert_false(juego.campana.recibida, "El intento nuevo empieza sin invitación entregada")
	_leer(juego, 6)
	_abandonar(juego)
	_empezar(juego)
	_assert_prologo_completo(juego, "Con guardado, tras abandonar")

func test_tras_saltar_leido_el_prologo_nuevo_empieza_entero() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	_empezar(juego)
	_leer(juego, 6)
	juego.historia.alternar_salto()
	assert_true(juego.historia.saltando)
	_abandonar(juego)
	_empezar(juego)
	_assert_prologo_completo(juego, "Tras Saltar leído")
	for i in 3:
		await get_tree().process_frame
	assert_eq(juego.historia.actual, "p0_1", "Sin pedirlo, las líneas leídas no se saltan solas")

func test_tras_saltar_escena_el_prologo_nuevo_empieza_entero() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	_empezar(juego)
	_leer(juego, 3)
	juego.historia.saltado.emit() # «Saltar escena» confirmado.
	assert_false(juego.cinematica.activa)
	assert_eq(juego.campana.historia.get("motivo"), "taller", "Saltar completa los valores canónicos")
	juego.pausar()
	juego.volver_al_inicio()
	_empezar(juego)
	_assert_prologo_completo(juego, "Tras Saltar escena")

func test_continuar_no_reabre_una_escena_abandonada() -> void:
	var juego = _casino()
	juego.campana.recibir_invitacion()
	juego.campana.historia["vio_vestibulo"] = "true"
	juego.guardar()
	juego.examinar("entrada")
	assert_true(juego.cinematica.activa, "Una nota abre una escena")
	_abandonar(juego)
	_pulsar(juego, "Continuar")
	assert_false(juego.cinematica.activa, "Continuar vuelve a la sala sin la escena anterior")
	assert_true(juego.campana.recibida)

## Pierde ante el Custodio y elige una salida del fin del intento.
func _perder_y_elegir(juego, salida: String) -> void:
	juego._entregar()
	juego.entrar("custodio")
	assert_true(juego.campana.iniciar("custodio"))
	juego._levantarse(false, 0)
	var h = juego.historia
	for _paso in range(30):
		if not h.botones.is_empty(): break
		h.completar()
		h.avanzar()
	var textos: Array = h.botones.map(func(b: Button) -> String: return b.text)
	assert_has(textos, salida)
	h.elegir(textos.find(salida))

func test_revivir_el_camino_sigue_usando_el_prologo_abreviado() -> void:
	var juego = _casino()
	_perder_y_elegir(juego, "Revivir el camino")
	assert_true(juego.cinematica.activa)
	assert_eq(juego.historia.actual, "p2c_1", "Revivir empieza en los golpes de la puerta, con los ecos")
	assert_false(juego.firma.visible, "Revivir no vuelve a pedir la firma")

func test_nuevo_intento_vuelve_a_la_entrada_sin_prologo() -> void:
	var juego = _casino()
	_perder_y_elegir(juego, "Nuevo intento")
	await get_tree().process_frame
	assert_false(juego.cinematica.activa, "Nuevo intento no repite el prólogo")
	assert_false(juego.campana.recibida, "El intento empieza sin la invitación entregada")
	assert_false(juego.firma.visible)

# --- I10-07 · firma ---

func _firma(juego, guardado := {}) -> void:
	juego.firma.abrir(true, guardado)

func test_un_solo_campo_no_firma() -> void:
	var juego = _casino()
	var firma = juego.firma
	_firma(juego)
	watch_signals(firma)
	firma.nombre.text = "Ana"
	firma.firmar()
	assert_false(firma._velo_confirmacion.visible, "Solo el nombre no abre la confirmación")
	assert_true(firma.firma_incompleta())
	assert_eq(firma._pedido.text, firma.PEDIDO_INCOMPLETO)
	assert_true(firma.apellido.has_focus(), "El foco va al campo que falta")
	firma.apellido.text = ""
	firma.nombre.text = ""
	firma.apellido.text = "Soto"
	firma.firmar()
	assert_false(firma._velo_confirmacion.visible, "Solo el apellido tampoco")
	assert_true(firma.nombre.has_focus())
	firma.nombre.text = "Ana"
	firma.nombre.text_changed.emit("Ana")
	assert_false(firma.firma_incompleta(), "Al escribir desaparece el aviso")
	assert_signal_not_emitted(firma, "confirmada")
	# Enter en el apellido vacío tampoco firma.
	firma.apellido.text = ""
	firma.apellido.text_submitted.emit("")
	assert_false(firma._velo_confirmacion.visible)

func test_ambos_campos_firman_con_ese_nombre() -> void:
	var juego = _casino()
	_firma(juego)
	juego.firma.nombre.text = "Ana"
	juego.firma.apellido.text = "Soto"
	juego.firma.firmar()
	assert_string_contains(juego.firma._confirmacion.cuerpo.text, "Ana Soto")
	juego.firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Ana", "Soto"])
	assert_eq(AjustesJuego.protagonista(), {"nombre": "Ana", "apellido": "Soto"})

func test_ambos_vacios_usan_la_firma_guardada_o_klein_moretti() -> void:
	var juego = _casino()
	_firma(juego)
	juego.firma.firmar()
	assert_string_contains(juego.firma._confirmacion.cuerpo.text, "Firmarás como Klein Moretti")
	juego.firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Klein", "Moretti"])
	_firma(juego, {"nombre": "Ana", "apellido": "Soto"})
	juego.firma.firmar()
	assert_string_contains(juego.firma._confirmacion.cuerpo.text, "Firmarás como Ana Soto")
	juego.firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Ana", "Soto"])

func test_restaurar_y_cancelar() -> void:
	var juego = _casino()
	var firma = juego.firma
	_firma(juego, {"nombre": "Ana", "apellido": "Soto"})
	firma.nombre.text = "Eva"
	firma.firmar()
	assert_true(firma.firma_incompleta())
	firma.restaurar_original()
	assert_eq([firma.nombre.text, firma.apellido.text], ["Klein", "Moretti"])
	assert_false(firma.firma_incompleta(), "Restaurar llena ambos campos")
	firma.firmar()
	firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Klein", "Moretti"])
	# Cancelar desde el menú: la firma se cierra sin tocar el nombre guardado.
	assert_true(juego.cinematica.activa, "La firma abrió el prólogo")
	_abandonar(juego)
	_pulsar(juego, "Entrar al casino")
	_pulsar(juego, "Visual Novel")
	firma.nombre.text = "Eva"
	firma.firmar()
	var cancelar := InputEventJoypadButton.new()
	cancelar.button_index = JOY_BUTTON_B
	cancelar.pressed = true
	firma._unhandled_input(cancelar)
	assert_false(firma.visible)
	assert_true(juego.menu.visible)
	assert_false(juego.cinematica.activa)
	assert_eq(AjustesJuego.protagonista(), {"nombre": "Klein", "apellido": "Moretti"})
