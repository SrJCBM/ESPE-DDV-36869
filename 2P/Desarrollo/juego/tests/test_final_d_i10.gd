extends GutTest
## I10-02 (Final D · la salida de servicio) e I10-10 (respuesta y encargo del Gabinete), con las
## condiciones del guion v6.1, §14.5.

var _ruta_previa := ""
var _ruta_partida_previa := ""

func before_all() -> void:
	_ruta_previa = AjustesJuego.ruta
	_ruta_partida_previa = PartidaGuardada.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_previa
	PartidaGuardada.ruta = _ruta_partida_previa

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_final_d_i10.cfg"
	PartidaGuardada.ruta = "user://partida_test_final_d_i10.json"
	AjustesJuego.borrar()
	PartidaGuardada.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	PartidaGuardada.borrar()
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	return juego

func _recorrer(dialogo, maximo := 200, opcion := 0) -> int:
	var pasos := 0
	while dialogo.visible and pasos < maximo:
		dialogo.completar()
		if dialogo.botones.is_empty():
			dialogo.avanzar()
		else:
			dialogo.elegir(mini(opcion, dialogo.botones.size() - 1))
		pasos += 1
	return pasos

const FINAL_D: Conversacion = preload("res://datos/dialogos/final_d.tres")

static func _evaluar(campana: CampanaCasino) -> Callable:
	return func(c: String) -> bool: return GuionCasino.condicion(c, "tienda", campana)

## Campaña con los pasos 1 y 2 cumplidos (las tres preguntas y tres transacciones pagadas).
static func _preparada(superadas := 3, sombra := 0) -> CampanaCasino:
	var campana := CampanaCasino.new()
	campana.recibir_invitacion()
	campana.saldo = 40
	for id in ["lente", "corona", "prudente"]:
		assert(campana.comprar(id))
	campana.superadas = superadas
	campana.historia.merge({"restauradora_pregunta_1": "si", "restauradora_pregunta_2": "si",
		"restauradora_pregunta_3": "si", "moral.sombra": str(sombra)}, true)
	return campana

# --- Condiciones ---

func test_la_charla_exige_preguntas_transacciones_y_tres_sellos() -> void:
	var campana := _preparada(2)
	assert_eq(GuionCasino.paso_final_d(campana), "", "Con dos sellos aún no hay charla")
	campana.superadas = 3
	assert_eq(GuionCasino.paso_final_d(campana), "charla")
	campana.historia.erase("restauradora_pregunta_3")
	assert_eq(GuionCasino.paso_final_d(campana), "", "Sin la tercera pregunta no hay charla")
	var sin_compras := _preparada()
	sin_compras.transacciones_gabinete = 2
	assert_eq(GuionCasino.paso_final_d(sin_compras), "", "Dos transacciones no bastan")

func test_solo_cuentan_las_operaciones_completadas() -> void:
	var campana := CampanaCasino.new()
	campana.recibir_invitacion()
	campana.saldo = 0
	assert_false(campana.comprar("lente"))
	assert_eq(campana.transacciones_gabinete, 0, "Sin fichas no hay transacción")
	campana.saldo = 30
	assert_true(campana.comprar("lente"))
	assert_false(campana.comprar("corona", null) and campana.comprar("corona"), "Un amuleto repetido se rechaza")
	assert_eq(campana.transacciones_gabinete, 2)
	var copia := CampanaCasino.desde_datos(campana.a_datos())
	assert_eq(copia.transacciones_gabinete, 2, "El contador sobrevive al guardado")

func test_eleccion_tras_m4_segun_las_fichas_y_la_sombra() -> void:
	var campana := _preparada(4, 1)
	campana.historia["restauradora.confianza"] = "si"
	assert_eq(GuionCasino.paso_final_d(campana), "", "Sin M4, la elección espera")
	for fichas in ["propias", "ninguna"]:
		campana.historia["decision.m4"] = fichas
		campana.historia["final.fichas"] = fichas
		assert_eq(GuionCasino.paso_final_d(campana), "eleccion", fichas + " con sombra 1")
	campana.historia["moral.sombra"] = "2"
	assert_eq(GuionCasino.paso_final_d(campana), "", "Sombra 2 bloquea la salida")
	campana.historia["moral.sombra"] = "1"
	campana.historia["decision.m4"] = "ocupar"
	assert_eq(GuionCasino.paso_final_d(campana), "")
	assert_eq(GuionCasino.final_tras_m4(campana), "b")
	campana.historia["decision.m4"] = "propias"
	assert_eq(GuionCasino.final_tras_m4(campana), "a", "El portón sigue llevando al final A")

func test_todas_las_fichas_bloquean_d_y_vera_lo_dice_una_vez() -> void:
	var campana := _preparada(4, 1)
	campana.historia.merge({"restauradora.confianza": "si", "decision.m4": "todas", "final.fichas": "todas"}, true)
	assert_eq(GuionCasino.paso_final_d(campana), "rechazo")
	assert_eq(FINAL_D.inicio(_evaluar(campana)), "rechazo")
	assert_eq(FINAL_D.intervencion("rechazo").solicitud, "historia:restauradora.rechazo")
	campana.atender("historia:restauradora.rechazo")
	assert_eq(GuionCasino.paso_final_d(campana), "")
	var sin_charla := _preparada(4, 1)
	sin_charla.historia.merge({"decision.m4": "todas", "final.fichas": "todas"}, true)
	assert_eq(GuionCasino.paso_final_d(sin_charla), "rechazo", "Si la charla no se había dado, ya no se da")

# --- Conversación ---

func test_charla_segun_el_momento_y_eleccion_encadenada() -> void:
	var campana := _preparada(3)
	assert_eq(FINAL_D.inicio(_evaluar(campana)), "charla")
	assert_eq(FINAL_D.siguiente("charla_cerrado", _evaluar(campana)), "charla_coleccionista")
	assert_eq(FINAL_D.siguiente("charla_fin", _evaluar(campana)), "", "Antes del Dueño, la charla termina")
	for opcion: Dictionary in FINAL_D.intervencion("charla_pide").opciones:
		assert_eq(opcion.solicitud, "historia:restauradora.confianza", opcion.texto)
	campana.superadas = 4
	campana.historia.merge({"decision.m4": "ninguna", "final.fichas": "ninguna"}, true)
	assert_eq(FINAL_D.siguiente("charla_cerrado", _evaluar(campana)), "charla_dueno")
	assert_eq(FINAL_D.siguiente("charla_fin", _evaluar(campana)), "eleccion", "Tras M4, la charla sigue con la elección")
	campana.historia["restauradora.confianza"] = "si"
	assert_eq(FINAL_D.inicio(_evaluar(campana)), "eleccion")
	var opciones: Array = FINAL_D.intervencion("eleccion_porton").opciones
	assert_eq(opciones[0].texto, "Ir con ella.")
	assert_eq(opciones[0].solicitud, "historia:final.d")
	assert_eq(opciones[1].ir, "todavia")
	assert_false(FINAL_D.intervencion("todavia").has("solicitud"), "«Todavía no.» no consume la oferta")
	campana.historia["final.d"] = "si"
	assert_eq(FINAL_D.inicio(_evaluar(campana)), "cocina")

func test_cierre_segun_fichas_e_ignacio() -> void:
	assert_eq(FINAL_D.errores(), PackedStringArray())
	var campana := _preparada(4)
	campana.historia.merge({"final.d": "si", "final.fichas": "propias", "ignacio.destino": "en_la_baraja"}, true)
	assert_eq(FINAL_D.siguiente("callejon_tose", _evaluar(campana)), "propias")
	assert_eq(FINAL_D.siguiente("propias_vera", _evaluar(campana)), "ignacio_baraja")
	campana.historia.merge({"final.fichas": "ninguna", "ignacio.destino": "liberado"}, true)
	assert_eq(FINAL_D.siguiente("callejon_tose", _evaluar(campana)), "ninguna")
	assert_eq(FINAL_D.siguiente("ninguna_vera", _evaluar(campana)), "ignacio_liberado")
	campana.historia["ignacio.destino"] = "vitrina"
	assert_eq(FINAL_D.siguiente("ninguna_vera", _evaluar(campana)), "ignacio_vitrina")
	assert_eq(FINAL_D.intervencion("callejon").sonido, "gaviotas")
	assert_eq(FINAL_D.intervencion("cerradura_abre").sonido, "tic")
	assert_true(AudioCasino.SONIDOS.has(&"gaviotas"))

# --- En el juego ---

func _en_el_gabinete(campana_preparada: CampanaCasino):
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	var campana: CampanaCasino = juego.campana
	campana.saldo = campana_preparada.saldo
	campana.transacciones_gabinete = campana_preparada.transacciones_gabinete
	campana.superadas = campana_preparada.superadas
	campana.historia.merge(campana_preparada.historia, true)
	juego.entrar("pasillo_recaudador")
	juego.interactuar({"tipo": "puerta", "destino": "tienda"})
	await get_tree().process_frame
	return juego

func test_al_entrar_en_el_gabinete_suena_la_charla_una_vez() -> void:
	var juego = await _en_el_gabinete(_preparada(3))
	assert_eq(juego.sala, "tienda")
	assert_true(juego.dialogo.visible, "Entrar en el Gabinete reproduce la charla")
	assert_eq(juego.dialogo.conversacion, FINAL_D)
	_recorrer(juego.dialogo, 30)
	assert_true(juego.campana.historia.has("restauradora.confianza"))
	assert_eq(GuionCasino.paso_final_d(juego.campana), "", "Sin M4 no hay nada más que ofrecer")
	juego._taller()
	assert_eq(juego.dialogo.conversacion.resource_name, GuionCasino.RESTAURADORA.resource_path, "Después, el taller de siempre")

func test_con_sombra_dos_la_charla_no_aparece_ni_vuelve() -> void:
	var juego = await _en_el_gabinete(_preparada(3, 2))
	assert_false(juego.dialogo.visible and juego.dialogo.conversacion == FINAL_D)
	assert_true(juego.campana.historia.has("restauradora.sin_charla"))
	juego.campana.historia["moral.sombra"] = "1"
	assert_eq(GuionCasino.paso_final_d(juego.campana), "", "No se vuelve a ofrecer en este intento")

func test_todavia_no_y_luego_ir_con_ella_cierra_con_el_sello_d() -> void:
	var preparada := _preparada(4, 1)
	preparada.historia.merge({"restauradora.confianza": "si", "decision.m4": "propias", "final.fichas": "propias", "ignacio.destino": "vitrina"}, true)
	var juego = await _en_el_gabinete(preparada)
	assert_true(juego.dialogo.visible)
	_recorrer(juego.dialogo, 10, 1) # «Todavía no.»
	await get_tree().process_frame
	assert_false(juego.campana.historia.has("final.d"))
	assert_false(juego.cinematica.activa)
	assert_eq(GuionCasino.paso_final_d(juego.campana), "eleccion", "La opción sigue abierta")
	juego._taller()
	_recorrer(juego.dialogo, 10, 0) # «Ir con ella.»
	await get_tree().process_frame
	assert_true(juego.campana.historia.has("final.d"))
	assert_true(juego.cinematica.activa, "La cocina y el cierre son una cinemática")
	assert_eq(juego.historia.conversacion, FINAL_D)
	_recorrer(juego.historia, 60)
	await get_tree().process_frame
	assert_eq(juego.libro.cuerpo.text, "Saliste por la puerta de servicio.")
	assert_eq(juego.libro.lista.get_node("SelloFinal").get_child(0).text, "FIN  ·  DESENLACE D")
	var resumen: String = juego.libro.lista.get_node("ResumenViaje").text
	assert_string_contains(resumen, "Vera Ilundain salió contigo por la puerta de servicio.")
	assert_string_contains(resumen, "Ruta del alba.")

func test_la_eleccion_sobrevive_al_guardado() -> void:
	var preparada := _preparada(4, 0)
	preparada.historia.merge({"restauradora.confianza": "si", "decision.m4": "ninguna", "final.fichas": "ninguna", "final.d": "si"}, true)
	var copia := CampanaCasino.desde_datos(preparada.a_datos())
	assert_eq(GuionCasino.paso_final_d(copia), "cierre", "Si se cerró el juego tras elegir, el cierre sigue pendiente")
	var juego = await _en_el_gabinete(copia)
	assert_true(juego.cinematica.activa, "Al volver al Gabinete se reproduce la salida")

func test_continuar_reanuda_final_d_interrumpido_y_limpia_el_guardado() -> void:
	var preparada := _preparada(4)
	preparada.historia.merge({"restauradora.confianza": "si", "decision.m4": "propias",
		"final.fichas": "propias", "i7.m4": "si"}, true)
	var juego = await _en_el_gabinete(preparada)
	juego.guardado_activo = true
	_recorrer(juego.dialogo, 10) # «Ir con ella.»
	await get_tree().process_frame
	assert_true(juego.cinematica.activa)
	assert_eq(PartidaGuardada.cargar().get("sala"), "tienda")
	juego.volver_al_inicio()
	assert_false(juego.cinematica.activa)
	var continuar: Button = juego.menu.botones[0]
	assert_eq(continuar.text, "Continuar")
	continuar.pressed.emit()
	assert_true(juego.cinematica.activa, "Continuar abre la cinemática")
	assert_eq(juego.historia.actual, "cocina")
	assert_true(juego.visitante.bloqueado)
	assert_eq(GuionCasino.final_tras_m4(juego.campana), "d", "El portón respeta el compromiso con Vera")
	_recorrer(juego.historia, 60)
	await get_tree().process_frame
	assert_true(juego.libro.visible)
	if juego.libro.visible:
		assert_eq(juego.libro.cuerpo.text, "Saliste por la puerta de servicio.")
	assert_false(PartidaGuardada.existe())

# --- I10-10 · Encargo ---

func test_el_encargo_aparece_con_la_primera_pregunta_y_sigue_en_dos_lineas() -> void:
	var conversacion := GuionCasino.restauradora(CampanaCasino.new())
	assert_false(conversacion.intervencion("pregunta_1_delantal").has("solicitud"), "El plan no se activa antes de presentar el encargo")
	assert_eq(conversacion.siguiente("pregunta_1_fin"), "pregunta_1_encargo")
	var encargo := conversacion.intervencion("pregunta_1_encargo")
	assert_string_contains(str(encargo.texto).to_lower(), "encargo", "Vera presenta el encargo en su propia voz")
	assert_eq(encargo.solicitud, "historia:restauradora.plan")
	assert_eq(conversacion.siguiente("pregunta_1_encargo"), "taller")
	var juego = _casino()
	juego._entregar()
	var campana: CampanaCasino = juego.campana
	campana.superadas = 1
	campana.saldo = 30
	campana.atender("historia:restauradora.presentada")
	juego.entrar("tienda")
	juego._taller()
	juego.dialogo.completar()
	juego.dialogo.elegir(1) # «Preguntar…»
	juego.dialogo.completar()
	juego.dialogo.elegir(0) # «¿Cómo acabó trabajando aquí?»
	# Antes de llegar a la línea del encargo, historia:restauradora.plan sigue inactiva.
	for esperado in ["pregunta_1", "pregunta_1_delantal", "pregunta_1_fin"]:
		assert_eq(juego.dialogo.actual, esperado)
		assert_false(campana.cumple("historia:restauradora.plan"), "Aún no activa en " + esperado)
		juego.dialogo.completar()
		juego.dialogo.avanzar()
	assert_eq(juego.dialogo.actual, "pregunta_1_encargo")
	assert_true(campana.cumple("historia:restauradora.plan"), "Se activa al presentar el encargo")
	juego.dialogo.completar()
	juego.dialogo.avanzar()
	assert_eq(juego.dialogo.actual, "taller")
	juego.dialogo.completar()
	juego.dialogo.elegir(0) # «Ver la vitrina»
	await get_tree().process_frame
	assert_true(juego.vitrina.visible)
	assert_string_contains(juego.vitrina.confirmacion.text, "Encargo de la Restauradora · 0/3 transacciones")
	juego.vitrina._elegir("lente")
	juego.vitrina._confirmar()
	var lineas: PackedStringArray = juego.vitrina.confirmacion.text.split("\n")
	assert_eq(lineas.size(), 2, juego.vitrina.confirmacion.text)
	assert_string_contains(lineas[1], "Saldo 24 · Encargo de la Restauradora · 1/3 transacciones")
	campana.atender("historia:restauradora_pregunta_3")
	juego.vitrina.abrir(campana)
	assert_string_contains(juego.vitrina.confirmacion.text, "Encargo de Vera · 1/3 transacciones")

func test_cancelar_detalle_restaura_encargo_y_el_servicio_cabe_al_140_por_ciento() -> void:
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	var juego = _casino()
	juego._entregar()
	juego.campana.saldo = 25
	juego.campana.atender("historia:restauradora.plan")
	juego.entrar("tienda")
	juego.tienda()
	var vitrina = juego.vitrina
	vitrina._elegir("lente")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	vitrina._unhandled_input(esc)
	assert_string_contains(vitrina.confirmacion.text, "Encargo de la Restauradora · 0/3 transacciones")
	assert_eq(juego.campana.saldo, 25)
	vitrina._elegir("bajar")
	for carta: CartaEnPartida in juego.campana.baraja:
		if carta.definicion.valor_impreso == 5 and carta.definicion.palo == Palos.LLAVES:
			vitrina._elegir_carta(carta)
			break
	assert_string_contains(vitrina.detalle.efecto.text, "Pasará a 4.")
	vitrina._confirmar()
	await get_tree().process_frame
	var etiqueta: Label = vitrina.confirmacion
	assert_string_contains(etiqueta.text, "5 de Llaves → 4 · −5 fichas · Saldo 20")
	assert_string_contains(etiqueta.text, "Encargo de la Restauradora · 1/3 transacciones")
	assert_eq(etiqueta.get_theme_font_size("font_size"), 25)
	assert_eq(etiqueta.get_line_count(), 2)
	assert_eq(etiqueta.get_visible_line_count(), 2)
