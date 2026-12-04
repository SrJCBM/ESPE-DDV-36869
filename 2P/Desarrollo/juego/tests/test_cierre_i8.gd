extends GutTest
## Cierre de I8 (hallazgos H-01 a H-10 de la auditoría I8-11): ruta de M4 a los finales A y B,
## claves de «Saltar leído», menú tras los créditos, prólogo abreviado tras la derrota, atajos
## y pausa en el diálogo, foco aislado, ritmo de interludios y guardado alrededor de M1–M4.

const Eventos := preload("res://casino/dialogos/eventos_novela.gd")

var _ruta_previa := ""

func before_all() -> void:
	_ruta_previa = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_previa

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_cierre_i8.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	return juego

## Lee la cinemática en curso eligiendo la opción cuyo texto contiene `eleccion`, o la primera.
func _leer(juego, eleccion := "", maximo := 60) -> void:
	var h = juego.historia
	for _paso in range(maximo):
		if not juego.cinematica.activa:
			return
		h.completar()
		if h.botones.is_empty():
			h.avanzar()
			continue
		var indice := 0
		for i in range(h.botones.size()):
			if not eleccion.is_empty() and h.botones[i].text.contains(eleccion):
				indice = i
		h.elegir(indice)
	fail_test("La cinemática no terminó")

func _ante_m4(juego, sombra := 2) -> void:
	juego._entregar()
	juego.campana.superadas = 4
	juego.campana.historia["moral.sombra"] = str(sombra)
	juego.entrar("dueno")

func _tecla(codigo: Key) -> InputEventKey:
	var tecla := InputEventKey.new()
	tecla.keycode = codigo
	tecla.physical_keycode = codigo
	tecla.pressed = true
	return tecla

func _boton(indice: JoyButton) -> InputEventJoypadButton:
	var boton := InputEventJoypadButton.new()
	boton.button_index = indice
	boton.pressed = true
	return boton

# --- H-01: M4 y los finales ---

func test_m4_tras_vencer_al_dueno_y_ocupar_su_lugar_va_directo_al_final_b() -> void:
	var juego = _casino()
	_ante_m4(juego)
	assert_true(juego.campana.atender("decision:m4:ocupar"), "Con la ruta de sombra se puede ocupar su lugar")
	juego._tras_m4()
	assert_true(juego.cinematica.activa, "Sin pasar por el portón")
	assert_eq(juego.historia.conversacion, GuionCasino.FINALES["b"])

func test_m4_con_otra_respuesta_devuelve_el_control_y_permite_hablar_con_el_dueno() -> void:
	var juego = _casino()
	_ante_m4(juego)
	juego._reproducir_evento("m4", juego._tras_m4)
	_leer(juego, "solo mis años")
	assert_eq(juego.campana.historia.get("decision.m4"), "propias")
	assert_false(juego.cinematica.activa)
	assert_false(juego.visitante.bloqueado, "El control vuelve en la sala del Dueño")
	assert_eq(juego.sala, "dueno")
	juego._presentar_jefe()
	assert_true(juego.dialogo.visible, "El Dueño se puede revisitar antes del portón")
	juego.dialogo.cerrar()
	juego.interactuar({"tipo": "salida"})
	assert_eq(juego.historia.conversacion, GuionCasino.FINALES["a"], "El portón lleva al final A sin repetir M4")

# --- H-03: claves de «Saltar leído» ---

func test_las_escenas_armadas_en_codigo_no_comparten_claves() -> void:
	var juego = _casino()
	var d = juego.dialogo
	var claves := {}
	for conversacion in [GuionCasino.aviso_puerta("Benavides", "Uno"), GuionCasino.aviso_puerta("Tobías", "Otro"),
			NotasCasino.conversacion_nota("nota_a", "Nota", "Uno"), NotasCasino.conversacion_nota("nota_b", "Nota", "Uno"),
			GuionCasino.derrota("custodio", juego.campana, null), GuionCasino.derrota("dueno", juego.campana, null)]:
		d.conversacion = conversacion
		var clave: String = d.clave_linea(conversacion.entradas[0].ir)
		assert_false(claves.has(clave), clave)
		claves[clave] = true

func test_una_linea_cambiada_vuelve_a_contar_como_nueva() -> void:
	var juego = _casino()
	var d = juego.dialogo
	var original: Conversacion = GuionCasino.ANFITRIONA
	d.conversacion = original
	var antes: String = d.clave_linea("pensar")
	var cambiada: Conversacion = original.duplicate(true)
	cambiada.intervenciones.pensar.texto = "Otra frase."
	d.conversacion = cambiada
	assert_ne(d.clave_linea("pensar"), antes)

func test_saltar_leido_se_detiene_en_las_decisiones() -> void:
	var juego = _casino()
	var h = juego.historia
	h.lectura = func(_clave: String) -> bool: return true
	_ante_m4(juego)
	juego._reproducir_evento("m4", juego._tras_m4)
	h.alternar_salto()
	for _i in range(60):
		await get_tree().create_timer(0.05).timeout
		if not h.saltando: break
	assert_false(h.saltando, "El salto se detiene")
	assert_false(h.botones.is_empty(), "en la elección de M4, sin elegir por el jugador")
	assert_false(juego.campana.historia.has("decision.m4"))

# --- H-04: créditos, derrota y prólogo ---

func test_tras_los_creditos_vuelve_al_menu_y_cuenta_el_viaje_una_vez() -> void:
	var juego = _casino()
	juego.guardado_activo = true
	_ante_m4(juego)
	juego.campana.historia["decision.m4"] = "propias"
	juego._mostrar_cierre("a")
	assert_eq(juego.velo.color.a, 1.0, "El resumen va sobre un fondo oscuro limpio")
	assert_eq(AjustesJuego.intentos(), 1)
	juego._mostrar_cierre("a")
	assert_eq(AjustesJuego.intentos(), 1, "El mismo viaje no se cuenta dos veces")
	assert_eq(juego.libro.primero.text, "Volver al menú")
	juego.libro.primero.pressed.emit()
	assert_true(juego.menu.visible, "Tras los créditos, el menú de inicio")
	assert_eq(juego.campana.superadas, 0)
	assert_lt(juego.velo.color.a, 1.0)
	PartidaGuardada.borrar()

func test_tras_la_derrota_revivir_el_camino_abre_el_prologo_abreviado() -> void:
	var juego = _casino()
	juego._entregar()
	juego.entrar("custodio")
	assert_true(juego.campana.iniciar("custodio"))
	juego._levantarse(false, 0)
	var h = juego.historia
	for _paso in range(30):
		if not h.botones.is_empty(): break
		h.completar()
		h.avanzar()
	assert_eq(h.botones[0].text, "Revivir el camino")
	h.elegir(0)
	assert_true(juego.cinematica.activa)
	assert_eq(juego.historia.conversacion.resource_name, GuionCasino.PROLOGO.resource_path)
	assert_eq(juego.historia.actual, "p2c_1", "Empieza en los golpes de la puerta, donde están los ecos")
	juego.historia.saltar()
	await get_tree().process_frame
	assert_eq(juego.sala, "entrada")
	assert_eq(juego.campana.historia.get("motivo"), "taller")

func test_saltar_el_prologo_conserva_las_elecciones_hechas() -> void:
	var juego = _casino()
	juego.iniciar_prologo()
	juego.campana.historia["motivo"] = "ignacio"
	juego.historia.saltar()
	assert_eq(juego.campana.historia.get("motivo"), "ignacio")

# --- H-05: atajos, pausa y foco ---

func test_atajos_de_la_barra_con_teclado_y_mando() -> void:
	var juego = _casino()
	var h = juego.historia
	juego.iniciar_prologo()
	h.completar()
	var previo: bool = h.saltando
	h._unhandled_input(_tecla(KEY_TAB))
	assert_ne(h.saltando, previo, "Tab alterna «Saltar leído»")
	h._unhandled_input(_boton(JOY_BUTTON_LEFT_SHOULDER))
	assert_eq(h.saltando, previo, "LB también")
	h._unhandled_input(_tecla(KEY_F))
	assert_true(h.auto, "F activa Auto")
	h._unhandled_input(_boton(JOY_BUTTON_RIGHT_SHOULDER))
	assert_false(h.auto, "RB lo apaga")
	h._unhandled_input(_boton(JOY_BUTTON_X))
	assert_true(h.cuadro_oculto, "X oculta el cuadro")
	h._unhandled_input(_tecla(KEY_O))
	assert_false(h.cuadro_oculto, "y cualquier pulsación lo devuelve")
	assert_string_contains(h.boton_adelantar.text, "Tab")

func test_start_pausa_un_dialogo_y_al_reanudar_vuelve_el_foco_a_la_opcion() -> void:
	var juego = _casino()
	juego._entregar()
	juego.entrar("vestibulo")
	juego._recepcion()
	var d = juego.dialogo
	for _i in range(10):
		if not d.botones.is_empty(): break
		d.completar()
		d.avanzar()
	assert_false(d.botones.is_empty())
	d.botones[0].grab_focus()
	var opcion: Control = d.botones[0]
	juego.get_viewport().push_input(_boton(JOY_BUTTON_START))
	assert_true(juego.menu.visible, "Start llega a la pausa con un diálogo abierto")
	assert_true(d.visible)
	juego._reanudar()
	await get_tree().process_frame
	assert_eq(juego.get_viewport().gui_get_focus_owner(), opcion, "El foco vuelve a la opción pendiente")

func test_con_el_libro_abierto_el_foco_no_llega_a_la_pagina_de_debajo() -> void:
	var juego = _casino()
	juego._entregar()
	juego.entrar("vestibulo")
	juego._aviso("Prueba", "Texto")
	assert_eq(juego.minimapa.focus_behavior_recursive, Control.FOCUS_BEHAVIOR_DISABLED, "Lo que queda debajo del libro (en la misma página) no recibe foco")
	assert_ne(juego.libro.focus_behavior_recursive, Control.FOCUS_BEHAVIOR_DISABLED)
	juego._cerrar()
	assert_ne(juego.minimapa.focus_behavior_recursive, Control.FOCUS_BEHAVIOR_DISABLED)

# --- H-09: ritmo de los interludios ---

func test_un_interludio_por_cruce() -> void:
	var c := CampanaCasino.new()
	c.superadas = 3
	c.historia.merge({"decision.m3": "vitrina", "decision.m2": "irse", "i7.e1": "si", "i7.e2": "si"})
	assert_eq(Eventos.al_cruzar(c, "coleccionista", "pasillo_coleccionista"), "")
	assert_eq(Eventos.al_cruzar(c, "pasillo_coleccionista", "vestibulo"), "e3")
	c.historia["i7.e3"] = "si"
	assert_eq(Eventos.al_cruzar(c, "vestibulo", "pasillo_dueno"), "e4")
	c.historia["i7.e4"] = "si"
	assert_eq(Eventos.al_cruzar(c, "pasillo_dueno", "dueno"), "", "E5 ya no salta al cruzar")
	assert_eq(Eventos.al_presentar_mesa(c, "dueno"), "e5")
	assert_false(Eventos.encadena("e3"))
	assert_true(Eventos.encadena("e2"))

# --- H-10: guardar y cargar alrededor de M1–M4 ---

func test_guardar_y_cargar_alrededor_de_m1_a_m4_no_duplica_efectos() -> void:
	var c := CampanaCasino.new()
	c.recibir_invitacion()
	var decisiones := [["m1", "firmar"], ["m2", "aceptar"], ["m3", "en_la_baraja"], ["m4", "todas"]]
	for i in range(decisiones.size()):
		c.superadas = i + 1
		assert_true(c.atender("decision:%s:%s" % decisiones[i]))
		c.atender("historia:i7." + decisiones[i][0])
		var antes := c.a_datos()
		var cargada := CampanaCasino.desde_datos(JSON.parse_string(JSON.stringify(antes)))
		for intento in decisiones.slice(0, i + 1):
			assert_false(cargada.atender("decision:%s:%s" % intento), "%s no se aplica dos veces tras cargar" % intento[0])
		assert_eq(cargada.saldo, c.saldo, "Las fichas de M1 no se cobran otra vez")
		assert_eq(cargada.baraja.size(), c.baraja.size(), "La Máscara de M3 no se duplica")
		assert_eq(cargada.historia.get("moral.sombra"), c.historia.get("moral.sombra"))
		assert_true(Eventos.visto(cargada, decisiones[i][0]), "El interludio no se repite")
		c = cargada
	assert_eq(c.historia.get("moral.sombra"), "4")

# --- Segunda pasada (N-1 a N-4) ---

func test_nuevo_intento_conserva_el_motivo_o_toma_taller() -> void:
	var juego = _casino()
	juego._entregar()
	juego.campana.historia.merge({"motivo": "ignacio", "farolero": "escucho"})
	juego._nuevo_intento()
	assert_eq(juego.campana.historia.get("motivo"), "ignacio", "N-1: el reintento conserva el motivo elegido")
	assert_eq(juego.campana.historia.get("farolero"), "escucho")
	assert_false(juego.campana.recibida)
	var otro = _casino()
	otro._nuevo_intento()
	assert_eq(otro.campana.historia.get("motivo"), "taller", "Sin motivo previo, el canónico")

func test_atajos_responden_mientras_se_escribe_la_linea() -> void:
	var juego = _casino()
	var h = juego.historia
	juego.iniciar_prologo()
	h.reducido = false
	h.velocidad = 10.0
	h._mostrar(h.actual)
	assert_true(h.escribiendo(), "La línea aún se está escribiendo")
	h._unhandled_input(_tecla(KEY_F))
	assert_true(h.auto, "N-2: F activa Auto sin esperar al final de la línea")

func test_esc_en_la_firma_vuelve_al_menu_con_una_pulsacion() -> void:
	var juego = _casino()
	juego.abrir_firma()
	await get_tree().process_frame
	assert_true(juego.firma.nombre.has_focus())
	juego.firma.nombre.edit()
	juego.get_viewport().push_input(_tecla(KEY_ESCAPE))
	assert_false(juego.firma.visible, "N-3: una sola pulsación aunque el campo esté en edición")
	assert_true(juego.menu.visible)

func test_firma_y_cierre_siguen_el_tamano_de_texto() -> void:
	var juego = _casino()
	AjustesJuego.guardar_lectura("tamano_texto", 100)
	juego.firma.abrir(true)
	var a_100: int = juego.firma.nombre.get_theme_font_size("font_size")
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	juego.firma.abrir(true)
	assert_gt(juego.firma.nombre.get_theme_font_size("font_size"), a_100, "N-4: la firma crece al 140 %")
	juego.firma.hide()
	juego._entregar()
	juego.campana.historia["decision.m4"] = "propias"
	juego._mostrar_cierre("a")
	assert_eq(juego.libro.cuerpo.get_theme_font_size("font_size"), 28, "El resumen del cierre al 140 %")
	juego._cerrar()
	assert_eq(juego.libro.escala_texto, 1.0, "Los demás avisos conservan su tamaño")

# --- Tercera pasada (N-7, N-8) ---

func test_repetir_el_prologo_no_arrastra_elecciones_del_intento_anterior() -> void:
	var juego = _casino()
	juego.campana.historia.merge({"quemo_invitacion": "si", "farolero_hablo": "si", "farolero": "escucho", "motivo": "ignacio"})
	juego.iniciar_prologo()
	for clave in ["quemo_invitacion", "farolero_hablo", "farolero", "motivo"]:
		assert_false(juego.campana.historia.has(clave), "N-7: %s se vuelve a elegir" % clave)
	juego.historia.saltar()
	# Decisión de Julio tras la auditoría: saltar sin elegir conserva el motivo del viaje anterior;
	# las demás elecciones del prólogo no se arrastran.
	assert_eq(juego.campana.historia.get("motivo"), "ignacio")
	assert_false(juego.campana.historia.has("quemo_invitacion"))

func test_al_90_por_ciento_no_se_baja_del_minimo() -> void:
	assert_eq(Tipografia.lectura(16, 0.9), Tipografia.MINIMA, "N-8")
	assert_eq(Tipografia.lectura(17, 0.9), Tipografia.MINIMA)
	assert_eq(Tipografia.lectura(30, 1.4), 42)
