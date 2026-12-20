extends GutTest
## I9-05 e I9-06a: acceso a «Saltar escena» con mando, foco visible en Opciones, mapa ilustrado
## del mando, reasignación de botones con conflicto, cancelación, restauración y persistencia,
## avisos según el dispositivo y vibración opcional en Quiebra y al ganar un Sello.
## El mando se simula con eventos: no sustituye la prueba con un DualSense físico.

const Libro := preload("res://casino/interfaz/libro.gd")
const Guia := preload("res://mesa/guia_custodio.gd")

var _ruta := ""
var _tipo := 0

func before_all() -> void:
	_ruta = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta
	AjustesJuego.recargar()
	MapaEntrada.aplicar_guardadas()

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_controles_i9.cfg"
	AjustesJuego.borrar()
	MapaEntrada.restaurar()
	_tipo = DispositivoEntrada.tipo
	Vibracion.registro.clear()
	Vibracion.fuente_mandos = Callable()

func after_each() -> void:
	MapaEntrada.restaurar()
	AjustesJuego.borrar()
	Vibracion.fuente_mandos = Callable()
	_usar(_tipo)
	await get_tree().process_frame

func _usar(tipo: int) -> void:
	DispositivoEntrada.tipo = tipo
	DispositivoEntrada.cambiado.emit()

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego._entregar()
	juego._cerrar()
	return juego

func _boton(indice: JoyButton) -> InputEventJoypadButton:
	var boton := InputEventJoypadButton.new()
	boton.button_index = indice
	boton.pressed = true
	return boton

func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()

# --- I9-05d: mapa de entrada y reasignación ---

func test_los_botones_de_fabrica_coinciden_con_el_mapa_de_entrada() -> void:
	for accion: StringName in MapaEntrada.ACCIONES:
		var fabrica := -1
		for evento in ProjectSettings.get_setting("input/" + str(accion)).events:
			if evento is InputEventJoypadButton:
				fabrica = evento.button_index
		assert_eq(int(MapaEntrada.ACCIONES[accion].fabrica), fabrica, str(accion))
		assert_eq(MapaEntrada.boton(accion), fabrica)

func test_ninguna_accion_de_un_contexto_comparte_boton_de_fabrica() -> void:
	for contexto: String in MapaEntrada.CONTEXTOS:
		var usados := {}
		for accion in MapaEntrada.acciones_de(contexto):
			var boton := MapaEntrada.boton(accion)
			if boton < 0: continue
			assert_false(usados.has(boton), "%s: %s repite botón" % [contexto, accion])
			assert_false(MapaEntrada.es_reservado(boton), "%s usa un botón reservado" % accion)
			usados[boton] = accion

func test_asignar_un_boton_libre_lo_guarda_y_sobrevive_al_reinicio() -> void:
	assert_eq(MapaEntrada.asignar(&"lectura_historial", JOY_BUTTON_TOUCHPAD), &"saltar_escena", "Panel táctil era de «Saltar escena»: se intercambian")
	assert_eq(MapaEntrada.boton(&"lectura_historial"), JOY_BUTTON_TOUCHPAD)
	assert_eq(MapaEntrada.boton(&"saltar_escena"), JOY_BUTTON_Y)
	MapaEntrada.asignar(&"mapa", JOY_BUTTON_MISC1)
	# «Reiniciar el juego»: se olvida lo leído y el InputMap vuelve a fábrica antes de aplicar.
	AjustesJuego.recargar()
	for accion: StringName in MapaEntrada.ACCIONES:
		MapaEntrada._poner(accion, int(MapaEntrada.ACCIONES[accion].fabrica))
	MapaEntrada.aplicar_guardadas()
	assert_eq(MapaEntrada.boton(&"lectura_historial"), JOY_BUTTON_TOUCHPAD)
	assert_eq(MapaEntrada.boton(&"saltar_escena"), JOY_BUTTON_Y)
	assert_eq(MapaEntrada.boton(&"mapa"), JOY_BUTTON_MISC1)

func test_los_botones_reservados_no_se_asignan() -> void:
	for boton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_GUIDE]:
		assert_eq(MapaEntrada.asignar(&"pedir", boton), &"")
		assert_eq(MapaEntrada.boton(&"pedir"), JOY_BUTTON_X, "Pedir conserva □")
	assert_eq(MapaEntrada.boton(Acciones.ACEPTAR), JOY_BUTTON_A, "✕ sigue confirmando")
	assert_eq(MapaEntrada.boton(Acciones.VOLVER), JOY_BUTTON_B, "○ sigue volviendo")

func test_restaurar_vuelve_a_fabrica_y_borra_la_preferencia() -> void:
	MapaEntrada.asignar(&"plantarse", JOY_BUTTON_RIGHT_SHOULDER)
	assert_false(AjustesJuego.mando().is_empty())
	MapaEntrada.restaurar()
	assert_eq(MapaEntrada.boton(&"plantarse"), JOY_BUTTON_Y)
	assert_eq(MapaEntrada.boton(&"patrones"), JOY_BUTTON_RIGHT_SHOULDER)
	assert_true(AjustesJuego.mando().is_empty())

func test_un_archivo_con_botones_repetidos_se_sanea_al_cargar() -> void:
	AjustesJuego.guardar_mando({"pedir": JOY_BUTTON_Y, "patrones": JOY_BUTTON_A})
	MapaEntrada.aplicar_guardadas()
	assert_ne(MapaEntrada.boton(&"pedir"), MapaEntrada.boton(&"plantarse"), "Dos acciones de la mesa no comparten △")
	assert_eq(MapaEntrada.boton(&"patrones"), JOY_BUTTON_RIGHT_SHOULDER, "Un botón reservado guardado se ignora")

func test_la_barra_de_lectura_y_su_atajo_siguen_la_reasignacion() -> void:
	var juego = _casino()
	_usar(DispositivoEntrada.Tipo.MANDO)
	var d = juego.dialogo
	assert_string_contains(d.boton_historial.text, "△")
	MapaEntrada.asignar(&"lectura_historial", JOY_BUTTON_MISC1)
	assert_false(d.boton_historial.text.contains("△"), "El texto deja de nombrar △")
	assert_eq(d.atajo_de(_boton(JOY_BUTTON_MISC1)), "Historial")
	assert_eq(d.atajo_de(_boton(JOY_BUTTON_Y)), "", "△ ya no abre el historial")
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_Q
	tecla.pressed = true
	assert_eq(d.atajo_de(tecla), "Historial", "La tecla no cambia")

# --- I9-05d: «Configurar mando» ---

func _configurar(juego):
	_usar(DispositivoEntrada.Tipo.MANDO)
	juego.menu.abrir("pausa")
	juego.menu.abrir("opciones")
	juego.menu.panel_opciones.boton_mando.pressed.emit()
	assert_eq(juego.menu.pantalla, "configurar_mando")
	await get_tree().process_frame
	var panel = juego.menu.panel_mando
	panel.guia.elegir_contexto("Mesa")
	await get_tree().process_frame
	return panel

func test_configurar_mando_reasigna_cancela_y_avisa_de_conflictos() -> void:
	var juego = _casino()
	var panel = await _configurar(juego)
	panel.elegir(&"ayuda")
	assert_eq(panel.estado, panel.Estado.ESPERANDO)
	assert_true(panel.recibir(JOY_BUTTON_A))
	assert_eq(panel.estado, panel.Estado.ESPERANDO, "✕ está reservado: sigue esperando")
	assert_string_contains(panel.aviso.text, "reservado")
	panel._input(_boton(JOY_BUTTON_B))
	assert_eq(panel.estado, panel.Estado.LISTA, "○ cancela la espera")
	assert_eq(MapaEntrada.boton(&"ayuda"), JOY_BUTTON_RIGHT_STICK)
	panel.elegir(&"ayuda")
	panel.recibir(JOY_BUTTON_MISC1)
	assert_eq(MapaEntrada.boton(&"ayuda"), JOY_BUTTON_MISC1, "Botón libre: se aplica")
	assert_string_contains(panel.botones[&"ayuda"].text, Acciones.glifo_mando(JOY_BUTTON_MISC1))
	panel.elegir(&"pedir")
	panel.recibir(JOY_BUTTON_Y)
	assert_eq(panel.estado, panel.Estado.CONFLICTO, "△ ya es «Plantarse»: se pregunta antes de aplicar")
	assert_eq(MapaEntrada.boton(&"pedir"), JOY_BUTTON_X, "Nada cambia todavía")
	assert_eq(_foco(), panel.boton_cancelar, "El foco empieza en Cancelar")
	assert_string_contains(panel.aviso.text, "Plantarse")
	panel._input(_boton(JOY_BUTTON_B))
	assert_eq(panel.estado, panel.Estado.LISTA, "○ también cancela el conflicto")
	assert_eq(MapaEntrada.boton(&"pedir"), JOY_BUTTON_X)
	panel.elegir(&"pedir")
	panel.recibir(JOY_BUTTON_Y)
	panel.boton_intercambiar.pressed.emit()
	assert_eq(MapaEntrada.boton(&"pedir"), JOY_BUTTON_Y)
	assert_eq(MapaEntrada.boton(&"plantarse"), JOY_BUTTON_X, "Intercambio: Plantarse pasa a □")
	panel.boton_restaurar.pressed.emit()
	assert_eq(MapaEntrada.boton(&"pedir"), JOY_BUTTON_X)
	assert_eq(MapaEntrada.boton(&"ayuda"), JOY_BUTTON_RIGHT_STICK)

func test_volver_de_configurar_mando_devuelve_el_foco_a_su_boton() -> void:
	var juego = _casino()
	await _configurar(juego)
	juego.menu._unhandled_input(_boton(JOY_BUTTON_B))
	assert_eq(juego.menu.pantalla, "opciones", "○ vuelve a Opciones, no a la pausa")
	assert_eq(_foco(), juego.menu.panel_opciones.boton_mando)

func test_la_cruceta_baja_de_dialogo_a_historial_y_permite_reasignar() -> void:
	var juego = _casino()
	var panel = await _configurar(juego)
	var puerto: Viewport = get_viewport()
	panel.guia.botones_pestana[0].grab_focus()
	for indice in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_RIGHT_STICK]:
		var evento := _boton(indice)
		puerto.push_input(evento)
		var soltar := _boton(indice)
		soltar.pressed = false
		puerto.push_input(soltar)
	assert_eq(panel.guia.contexto, "Diálogo")
	assert_eq(_foco(), panel.botones[&"lectura_historial"])
	assert_eq(MapaEntrada.boton(&"lectura_historial"), JOY_BUTTON_RIGHT_STICK)
	puerto.push_input(_boton(JOY_BUTTON_DPAD_UP))
	assert_eq(_foco(), panel.guia.botones_pestana[1])

func test_el_mapa_resalta_la_accion_enfocada_y_muestra_la_asignacion_vigente() -> void:
	var juego = _casino()
	var panel = await _configurar(juego)
	panel.botones[&"plantarse"].grab_focus()
	await get_tree().process_frame
	var mapa: MapaMando = panel.guia.mapa
	assert_not_null(mapa, "Con mando se ve el mapa ilustrado")
	assert_eq(mapa.contexto, "Mesa")
	assert_eq(mapa.boton_resaltado(), JOY_BUTTON_Y)
	assert_eq(mapa.rotulo_de(JOY_BUTTON_Y), "Plantarse")
	MapaEntrada.asignar(&"plantarse", JOY_BUTTON_MISC1)
	assert_eq(mapa.rotulo_de(JOY_BUTTON_Y), "—", "△ queda libre en la mesa")
	for contexto: String in MapaEntrada.CONTEXTOS:
		mapa.contexto = contexto
		assert_ne(mapa.rotulo_de(JOY_BUTTON_A), "—", "✕ tiene función en %s" % contexto)

# --- I9-05a: «Saltar escena» con mando ---

func test_el_mando_alcanza_saltar_escena_y_vuelve_al_control_previsto() -> void:
	var juego = _casino()
	juego.iniciar_prologo()
	var h = juego.historia
	_usar(DispositivoEntrada.Tipo.MANDO)
	assert_not_null(h.boton_saltar.icon)
	assert_eq(h.boton_saltar.text, "Saltar escena")
	assert_true(h.boton_saltar.visible)
	assert_eq(h.boton_saltar.focus_mode, Control.FOCUS_ALL)
	h._unhandled_input(_boton(JOY_BUTTON_TOUCHPAD))
	assert_eq(_foco(), h.boton_saltar, "El panel táctil lleva el foco a «Saltar escena»")
	assert_true(h.visible, "Todavía no salta")
	assert_true(h.boton_saltar.get_theme_stylebox("focus") is StyleBoxFlat, "Foco visible")
	h._unhandled_input(_boton(JOY_BUTTON_B))
	assert_ne(_foco(), h.boton_saltar, "○ devuelve el foco")
	assert_true(h.visible)
	h._unhandled_input(_boton(JOY_BUTTON_TOUCHPAD))
	var saltos := [0]
	h.saltado.connect(func() -> void: saltos[0] += 1)
	h.boton_saltar.pressed.emit()
	assert_eq(saltos[0], 1, "✕ sobre el botón salta la escena")

func test_desde_una_respuesta_subir_llega_a_saltar_escena_y_vuelve_a_ella() -> void:
	var juego = _casino()
	juego.iniciar_prologo()
	var h = juego.historia
	for _i in range(40):
		if not h.botones.is_empty(): break
		h.completar()
		h.avanzar()
	if h.botones.is_empty():
		pass_test("El prólogo no llegó a una elección en este recorrido")
		return
	var primera: Button = h.botones[0]
	assert_eq(primera.get_node(primera.focus_neighbor_top), h.boton_saltar)
	primera.grab_focus()
	h.enfocar_saltar()
	h._unhandled_input(_boton(JOY_BUTTON_B))
	assert_eq(_foco(), primera, "Vuelve a la respuesta que tenía el foco")

func test_una_escena_obligatoria_no_ofrece_el_salto() -> void:
	var juego = _casino()
	juego.entrar("vestibulo")
	juego._recepcion()
	var d = juego.dialogo
	assert_false(d.puede_saltar())
	assert_false(d.boton_saltar.visible)
	d._unhandled_input(_boton(JOY_BUTTON_TOUCHPAD))
	assert_ne(_foco(), d.boton_saltar)
	assert_true(d.visible)

# --- I9-05 y I9-05b: Opciones ---

func test_opciones_empieza_en_el_primer_volumen_y_resalta_la_fila_enfocada() -> void:
	var juego = _casino()
	juego.menu.abrir("pausa")
	juego.menu.abrir("opciones")
	var panel = juego.menu.panel_opciones
	var foco := _foco()
	assert_true(foco is HSlider, "El foco inicial está en un deslizador")
	assert_eq(foco, panel.find_children("*", "HSlider", true, false)[0], "Y es el primero (Música)")
	var fila: PanelContainer = foco.get_parent().get_parent()
	var resalte: StyleBoxFlat = fila.get_theme_stylebox("panel")
	assert_gt(resalte.bg_color.a, 0.0, "La fila enfocada se resalta")
	assert_eq(foco.get_theme_icon("grabber"), foco.get_theme_icon("grabber_highlight"), "El pomo se aclara")
	panel.movimiento.grab_focus()
	assert_eq((fila.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a, 0.0, "Al salir, la fila vuelve a su estado")
	var foco_interruptor: StyleBoxFlat = panel.movimiento.get_theme_stylebox("focus")
	assert_gt(foco_interruptor.bg_color.a, 0.0, "El interruptor enfocado resalta su fila")
	var activa: Image = panel.movimiento.get_theme_icon("checked").get_image()
	var inactiva: Image = panel.movimiento.get_theme_icon("unchecked").get_image()
	assert_ne(activa.get_pixel(35, 11), inactiva.get_pixel(35, 11), "El pomo cambia de lado")
	assert_ne(activa.get_pixel(20, 11), inactiva.get_pixel(20, 11), "El riel cambia de color")

func test_la_muestra_de_lectura_sigue_el_tamano_y_la_opacidad() -> void:
	var juego = _casino()
	juego.menu.abrir("opciones")
	var panel = juego.menu.panel_opciones
	panel.lectura["tamano_texto"].value = 100
	var a_100: int = panel.muestra_texto.get_theme_font_size("font_size")
	panel.lectura["tamano_texto"].value = 140
	assert_gt(panel.muestra_texto.get_theme_font_size("font_size"), a_100)
	panel.lectura["opacidad"].value = 40
	assert_almost_eq((panel.muestra.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a, 0.40, 0.001)

func test_los_botones_deshabilitados_se_leen_a_4_5_a_1() -> void:
	var tema: Theme = Libro.TEMA
	var texto: Color = tema.get_color(&"font_disabled_color", &"ModalButton")
	var fondo: Color = (tema.get_stylebox(&"disabled", &"ModalButton") as StyleBoxFlat).bg_color
	var normal: Color = tema.get_color(&"font_color", &"Button")
	var contraste: float = load("res://casino/dialogos/dialogo_novela.gd").contraste(texto, fondo)
	assert_gte(contraste, 4.5)
	assert_ne(texto, normal, "Sigue distinguiéndose de un botón activo")

# --- I9-05c: mapa en «Cómo jugar», «A tu ritmo» y «Configurar mando» ---

func test_como_jugar_cambia_sus_controles_con_el_dispositivo() -> void:
	var juego = _casino()
	_usar(DispositivoEntrada.Tipo.TECLADO)
	juego.menu.abrir("pausa")
	juego.menu.abrir("como_jugar")
	var textos := func() -> String:
		var todo := ""
		for etiqueta: Label in juego.menu._contenido.find_children("*", "Label", true, false):
			todo += etiqueta.text + "\n"
		return todo
	assert_string_contains(textos.call(), "WASD")
	_usar(DispositivoEntrada.Tipo.MANDO)
	await get_tree().process_frame
	assert_string_contains(textos.call(), "stick izquierdo")
	assert_false(textos.call().contains("WASD"))
	juego.menu.botones[0].pressed.emit()
	assert_eq(juego.menu.pantalla, "controles")
	await get_tree().process_frame
	var guia: GuiaControles = juego.menu._contenido.get_node("GuiaControles")
	assert_not_null(guia.mapa, "Con mando, «Controles» muestra el mapa")
	_usar(DispositivoEntrada.Tipo.TECLADO)
	assert_null(guia.mapa, "Con teclado, las teclas dibujadas")
	assert_not_null(guia.find_child("Teclas", true, false))
	juego.menu._unhandled_input(_boton(JOY_BUTTON_B))
	assert_eq(juego.menu.pantalla, "como_jugar", "○ vuelve a «Cómo jugar»")

func test_a_tu_ritmo_muestra_el_mapa_con_mando_y_teclas_con_teclado() -> void:
	var guia := Guia.new()
	add_child_autofree(guia)
	_usar(DispositivoEntrada.Tipo.TECLADO)
	guia.ir_a_pagina(3)
	await get_tree().process_frame
	var teclas := guia.guia_controles.find_children("Tecla", "Label", true, false)
	var nombres := teclas.map(func(t: Label) -> String: return t.text)
	for esperado in ["P", "S", "L", "H"]:
		assert_has(nombres, esperado)
	_usar(DispositivoEntrada.Tipo.MANDO)
	assert_not_null(guia.guia_controles.mapa)
	assert_eq(guia.guia_controles.mapa.contexto, "Mesa")
	assert_true(guia.guia_controles.mapa.sobre_papel, "Tinta oscura sobre el papel del libro")

func test_los_patrones_son_opciones_visibles_que_cambian_el_ejemplo() -> void:
	var guia := Guia.new()
	add_child_autofree(guia)
	guia.ir_a_pagina(2)
	assert_eq(guia.botones_patron.size(), 5)
	for boton: Button in guia.botones_patron.values():
		assert_ne(boton.focus_mode, Control.FOCUS_NONE)
	guia.botones_patron["Racha"].grab_focus()
	guia.botones_patron["Racha"].pressed.emit()
	assert_string_contains(guia._pagina.find_child("EjemploPuntos", true, false).text, "Racha")
	assert_true(guia.botones_patron["Racha"].button_pressed)
	assert_eq(_foco(), guia.botones_patron["Racha"], "El foco sigue en la opción tras redibujar")

# --- I9-05e: avisos según el dispositivo ---

func test_los_avisos_de_cierre_y_recompensa_siguen_al_dispositivo() -> void:
	var juego = _casino()
	_usar(DispositivoEntrada.Tipo.TECLADO)
	juego.entrar("custodio")
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	juego.mesa.mostrar_ayuda()
	var cierre: Button = juego.mesa.find_child("boton_cerrar_modal", true, false)
	assert_string_contains(cierre.text, "Esc")
	_usar(DispositivoEntrada.Tipo.MANDO)
	assert_string_contains(cierre.text, "○")
	assert_string_contains(juego.mesa.boton_patrones.text, "R1")
	MapaEntrada.asignar(&"patrones", JOY_BUTTON_MISC1)
	assert_false(juego.mesa.boton_patrones.text.contains("R1"), "Refleja la reasignación")
	var recompensa = load("res://casino/interfaz/recompensa/pantalla_recompensa.gd").new()
	recompensa.size = Vector2(1440, 810)
	add_child_autofree(recompensa)
	recompensa._actualizar_seleccion()
	assert_string_contains(recompensa.aviso_volver.text, "○")
	_usar(DispositivoEntrada.Tipo.TECLADO)
	assert_string_contains(recompensa.aviso_volver.text, "Esc")

# --- I9-06a: vibración ---

func test_la_vibracion_respeta_la_opcion_y_la_ausencia_de_mando() -> void:
	Vibracion.fuente_mandos = func() -> Array: return []
	assert_false(Vibracion.quiebra(), "Sin mando no vibra")
	Vibracion.fuente_mandos = func() -> Array: return [0]
	AjustesJuego.guardar_vibracion(false)
	assert_false(Vibracion.sello(), "Desactivada no vibra")
	assert_true(Vibracion.registro.is_empty())
	AjustesJuego.guardar_vibracion(true)
	assert_true(Vibracion.quiebra())
	assert_true(Vibracion.sello())
	assert_eq(Vibracion.registro.size(), 2)
	assert_ne(Vibracion.registro[0].patron, Vibracion.registro[1].patron, "Quiebra y Sello se distinguen")
	assert_eq(Vibracion.registro[0].patron.size(), 1, "Quiebra: un golpe largo")
	assert_gt(Vibracion.registro[1].patron.size(), 1, "Sello: pulsos encadenados")

func test_la_opcion_de_vibracion_se_guarda_desde_opciones() -> void:
	Vibracion.fuente_mandos = func() -> Array: return [0]
	var juego = _casino()
	juego.menu.abrir("opciones")
	var panel = juego.menu.panel_opciones
	assert_true(panel.vibracion.button_pressed, "Activada por defecto")
	panel.vibracion.button_pressed = false
	assert_false(AjustesJuego.vibracion())
	panel.vibracion.button_pressed = true
	assert_true(AjustesJuego.vibracion())
	assert_eq(Vibracion.registro.size(), 1, "Al activarla da un pulso de prueba")

func test_una_quiebra_en_la_mesa_hace_vibrar_el_mando() -> void:
	Vibracion.fuente_mandos = func() -> Array: return [0]
	var juego = _casino()
	juego.entrar("custodio")
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	juego.mesa.movimiento_reducido = true
	var m: ControladorMesa = juego.mesa.controlador
	m.partida.mazo.clear()
	for d in [["llaves", 10], ["velas", 9]]:
		m.partida.mazo.append(FabricaCartas.crear_carta(d[0], d[1]))
	juego.mesa.boton_iniciar_pedir.pressed.emit()
	juego.mesa.boton_plantarse.pressed.emit()
	await get_tree().process_frame
	assert_true(m.obtener_vista().ultima_mano.quiebra)
	assert_eq(Vibracion.registro.size(), 1)
	assert_eq(Vibracion.registro[0].patron, Vibracion.QUIEBRA)
