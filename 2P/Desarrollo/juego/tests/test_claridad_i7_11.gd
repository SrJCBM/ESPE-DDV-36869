extends GutTest
## I7-11 (1 dic 2026): claridad de Máscaras y objetos tras el piloto I6-07. La primera Máscara se
## explica al aparecer, el total posible dice de dónde sale, cada objeto dice si actúa solo o se usa
## y qué cifra cambia, sus activaciones se notan y la derrota por campanadas dice cuánto faltó.

const Tablero := preload("res://mesa/interfaz/tablero_mesa.gd")
const Lectura := preload("res://mesa/lectura_mesa.gd")
const Tarjeta := preload("res://casino/interfaz/objetos/tarjeta_objeto.gd")

var _ruta_original := ""

func before_each() -> void:
	_ruta_original = AjustesJuego.ruta
	AjustesJuego.ruta = "user://ajustes_prueba_i7_11.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_original
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego._entregar()
	juego._cerrar()
	return juego

func _sentar(juego, jefe := "custodio") -> void:
	juego.campana.superadas = CampanaCasino.MESAS.find(jefe)
	juego.entrar(jefe)
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	juego.mesa.establecer_movimiento_reducido(true)
	juego.mesa.comentarios = false

func _mazo(juego, cartas: Array) -> void:
	var m: ControladorMesa = juego.mesa.controlador
	m.partida.mazo.clear()
	for d in cartas:
		m.partida.mazo.append(FabricaCartas.crear_carta(d[0], d[1]))

# --- Primera Máscara ---

func test_el_total_posible_dice_de_donde_sale() -> void:
	assert_eq(Tablero.explicar_mascaras(9, 1, false), "9 + Máscara (1–10)\nse revela al plantarte")
	assert_eq(Tablero.explicar_mascaras(4, 2, false), "4 + 2 Máscaras (2–20)\nse revelan al plantarte")
	assert_eq(Tablero.explicar_mascaras(9, 1, true), "9 + Máscara (1–10)\nLente o plantarte la revela", "Con una Lente, la nombra")
	assert_eq(Tablero.explicar_mascaras(4, 2, true), "4 + 2 Máscaras (2–20)\nLente o plantarte las revela")

func test_la_primera_mascara_se_explica_al_aparecer_sin_quitar_el_foco() -> void:
	var juego = _casino()
	AjustesJuego.marcar_consejo("umbral")
	_sentar(juego)
	_mazo(juego, [["velas", 3], ["mascaras", 6], ["velas", 4]])
	juego.mesa.boton_iniciar_pedir.pressed.emit()
	var globo: GloboConsejo = juego.mesa.globo
	assert_eq(globo.id, "mascara", "Antes que los botones: la Máscara está en la mano")
	assert_eq(globo.texto.text, Consejos.texto("mascara"))
	assert_true(globo.anillo.get_rect().intersects(juego.mesa._rect_en_lienzo(juego.mesa._explicacion)), "Señala el total posible")
	assert_true(Rect2(Vector2.ZERO, GloboConsejo.LIENZO).encloses(globo._caja), "Cabe en la pantalla")
	var foco: Control = juego.get_viewport().gui_get_focus_owner()
	assert_true(foco == juego.mesa.boton_iniciar_pedir or foco == juego.mesa.boton_plantarse, "El foco sigue en una acción")
	assert_false(juego.mesa.boton_iniciar_pedir.disabled, "Pedir sigue activo")
	assert_false(juego.mesa.boton_plantarse.disabled, "Plantarse sigue activo")
	assert_string_contains(juego.mesa._explicacion.text, "+ Máscara (1–10)")
	assert_string_contains(juego.mesa._explicacion.text, "se revela al plantarte")
	juego.mesa.boton_plantarse.pressed.emit()
	assert_eq(int(juego.mesa.controlador.obtener_vista().intervalo.ocultas), 0, "Plantarse la revela")
	assert_ne(juego.mesa.globo.id, "mascara", "Solo una vez")

func test_dos_mascaras_y_la_lente() -> void:
	var juego = _casino()
	AjustesJuego.marcar_consejo("umbral")
	juego.campana.lentes = 1
	_sentar(juego)
	_mazo(juego, [["mascaras", 2], ["mascaras", 3]])
	juego.mesa.boton_iniciar_pedir.pressed.emit()
	assert_eq(juego.mesa._lectura.text, "2–20")
	assert_string_contains(juego.mesa._explicacion.text, "0 + 2 Máscaras (2–20)")
	assert_string_contains(juego.mesa._explicacion.text, "Lente o plantarte las revela")
	assert_true(juego.mesa.controlador.usar_lente())
	juego.mesa.presentar_vista(juego.mesa.controlador.obtener_vista())
	assert_eq(juego.mesa._lectura.text, "5", "La Lente deja la suma exacta")
	assert_false(juego.mesa._explicacion.text.contains("Máscara"), "Sin Máscaras ocultas no las explica: %s" % juego.mesa._explicacion.text)
	assert_eq(juego.campana.lentes, 0, "La Lente se gasta")

# --- Activación de los objetos ---

func test_cada_objeto_dice_como_se_activa_y_que_cambia() -> void:
	var esperado := {"lente": "manual", "corona": "automatico", "prudente": "automatico", "moneda": "automatico"}
	for id: String in esperado:
		var producto := CampanaCasino.TIENDA.buscar(id)
		assert_eq(producto.activacion, esperado[id], id)
		assert_false(producto.modifica.is_empty(), "%s dice qué cifra cambia" % id)
		assert_false(producto.efecto().contains("{"), "%s sin marcas sin sustituir" % id)
	assert_string_contains(CampanaCasino.TIENDA.buscar("corona").efecto(), "+%s al multiplicador" % CampanaCasino.TIENDA.buscar("corona").bono_multiplicador)
	assert_string_contains(CampanaCasino.TIENDA.buscar("moneda").efecto(), "%s fichas" % CampanaCasino.TIENDA.buscar("moneda").fichas_por_uso)
	assert_eq(CampanaCasino.TIENDA.buscar("corona").modo(), "Automático · multiplicador")
	assert_eq(CampanaCasino.TIENDA.buscar("lente").modo(), "Se usa en la mesa · revela las Máscaras")
	assert_eq(CampanaCasino.TIENDA.buscar("eliminar").modo(), "", "Los servicios se aplican al comprarlos")

func test_la_vitrina_y_el_inventario_muestran_el_modo() -> void:
	var juego = _casino()
	juego.campana.superadas = 1
	juego.campana.saldo = 40
	juego.entrar("tienda")
	juego.tienda()
	await get_tree().process_frame
	juego.vitrina._elegir("corona")
	assert_eq(juego.vitrina.detalle.modo.text, "AUTOMÁTICO · MULTIPLICADOR")
	assert_true(juego.vitrina.detalle.modo.visible)
	var campana := CampanaCasino.new()
	campana.amuletos.assign(["corona"])
	campana.lentes = 1
	var datos := Tarjeta.inventario(campana)
	assert_eq(datos[0].nota, "Automático")
	assert_eq(datos[1].nota, "Usar", "La Lente hay que usarla")
	var tarjeta = Tarjeta.new()
	add_child_autofree(tarjeta)
	tarjeta.configurar(datos[1])
	assert_eq(tarjeta.efecto.text, CampanaCasino.TIENDA.buscar("lente").efecto(), "La placa dice el modo; el texto, el efecto")
	assert_string_contains(tarjeta.accessibility_name, "Se usa en la mesa · revela las Máscaras")

func _resolver(juego, cartas: Array) -> VistaPublicaMesa:
	_mazo(juego, cartas)
	juego.mesa.boton_iniciar_pedir.pressed.emit()
	juego.mesa.boton_plantarse.pressed.emit()
	return juego.mesa.controlador.proyectar_vista()

func test_la_corona_el_sello_y_la_moneda_se_notan_al_actuar() -> void:
	var juego = _casino()
	AjustesJuego.guardar_consejos(false)
	juego.campana.amuletos.assign(["corona", "prudente", "moneda"])
	_sentar(juego)
	var corona := _resolver(juego, [["velas", 4], ["mascaras", 3]])
	assert_eq(corona.ultima_mano.corona, CampanaCasino.TIENDA.buscar("corona").bono_multiplicador)
	assert_string_contains(Lectura.resultado(corona).detalle, "Corona +%s mult." % corona.ultima_mano.corona)
	assert_true(Lectura.resultado(corona).detalle.contains("Sello +1 campanada") or corona.ultima_mano.prudente == 0)
	var exacto := _resolver(juego, [["velas", 9], ["relojes", 9]])
	assert_eq(exacto.ultima_mano.moneda, CampanaCasino.TIENDA.buscar("moneda").fichas_por_uso, "Punto exacto: la Moneda paga")
	assert_string_contains(Lectura.resultado(exacto).detalle, "Moneda +2 fichas")

func test_el_sello_devuelve_una_campanada_y_lo_dice() -> void:
	var juego = _casino()
	AjustesJuego.guardar_consejos(false)
	juego.campana.amuletos.assign(["prudente"])
	_sentar(juego)
	var vista := _resolver(juego, [["velas", 2], ["velas", 3]])
	assert_eq(vista.ultima_mano.prudente, 1)
	assert_string_contains(Lectura.resultado(vista).detalle, "Sello +1 campanada")

func test_la_derrota_por_campanadas_dice_cuanto_falto() -> void:
	var juego = _casino()
	AjustesJuego.guardar_consejos(false)
	_sentar(juego)
	var m: ControladorMesa = juego.mesa.controlador
	m.partida.campanadas = 1
	var vista := _resolver(juego, [["velas", 2], ["velas", 3]])
	assert_true(vista.terminado and not vista.victoria)
	assert_string_starts_with(Lectura.pista(vista), "Sin campanadas: faltaron %s puntos" % (vista.meta - vista.puntos))

func test_con_cuatro_objetos_el_inventario_de_la_pausa_cabe_en_su_marco() -> void:
	var juego = _casino()
	juego.campana.amuletos.assign(["corona", "prudente", "moneda"])
	juego.campana.lentes = 1
	juego.pausar()
	juego.menu.botones[1].pressed.emit()
	await get_tree().process_frame
	var marco: Rect2 = juego.menu._panel.get_global_rect()
	var tarjetas: Array = juego.menu.find_children("Objeto_*", "", true, false)
	assert_eq(tarjetas.size(), 4)
	for tarjeta: Control in tarjetas:
		assert_true(marco.encloses(tarjeta.get_global_rect()), "%s dentro del marco" % tarjeta.name)
	assert_true(Rect2(Vector2.ZERO, Vector2(1440, 810)).encloses(marco), "El marco cabe en la pantalla")

func test_la_oferta_inicial_cabe_con_el_texto_al_140() -> void:
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var juego = _casino_sin_entregar()
		juego._configurar_lectura()
		juego.campana.historia = {"vio_vestibulo": "si", "tono": "cortes"}
		juego._recepcion()
		for paso in [["elegir", 0], ["avanzar"], ["elegir", 2], ["avanzar"]]:
			juego.dialogo.completar()
			if paso[0] == "elegir": juego.dialogo.elegir(paso[1])
			else: juego.dialogo.avanzar()
		juego.dialogo.completar()
		assert_eq(juego.dialogo.actual, "oferta")
		for i in range(3): await get_tree().process_frame
		juego.dialogo._colocar_respuestas()
		var respuestas: Control = juego.dialogo.respuestas
		assert_gte(respuestas.position.y, 0.0, "Al %s %%, las opciones empiezan dentro de la pantalla" % tamano)
		assert_string_contains(juego.dialogo.botones[0].text, "Se usa en la mesa")
		juego.free()

func _casino_sin_entregar():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child(juego)
	juego.guardado_activo = false
	return juego
