extends GutTest
## Contrato de presentación independiente de una partida o un reparto real.

const Mesa = preload("res://mesa/mesa.tscn")

func _mesa():
	var mesa = Mesa.instantiate()
	mesa.conectar_controlador = false
	mesa.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mesa.size = Vector2(1440, 810)
	add_child_autofree(mesa)
	return mesa

func _decision() -> Dictionary:
	return {"fase": "decision", "campanadas": 8, "presupuesto": 10,
		"puntos": 0, "meta": 200, "umbral": 17, "mazo": 21, "descarte": 0,
		"numero_mano": 1, "terminado": false, "victoria": false,
		"acciones": {"iniciar": false, "pedir": true, "plantarse": true,
			"devolver": false, "reiniciar": true},
		"cartas": [{"id": "opaco-1", "palo": "llaves", "valor": 4,
			"valor_efectivo": 4, "oculta": false},
			{"id": "opaco-2", "palo": "mascaras", "valor": null,
				"valor_efectivo": null, "oculta": true}],
		"intervalo": {"conocido": 4, "ocultas": 1, "minimo": 5, "maximo": 14},
		"llaves_disponibles": [], "ultima_mano": {}, "mensaje": "Decide sin prisa."}

func test_presenta_intervalo_y_habilita_solo_acciones_de_la_vista() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_decision())
	assert_eq(mesa.mano.fila.get_child_count(), 2)
	assert_eq(mesa._lectura.text, "5–14")
	assert_false(mesa.boton_iniciar_pedir.disabled)
	assert_false(mesa.boton_plantarse.disabled)
	assert_false(mesa.vista.acciones.devolver)
	assert_eq(mesa._contador.text, "8")

func test_mascara_elimina_datos_ocultos_de_ampliacion_y_tooltip() -> void:
	var mesa = _mesa()
	var datos := _decision()
	# Defensa adicional: incluso una vista defectuosa no revela el valor.
	datos.cartas[1].valor = 8
	datos.cartas[1].valor_efectivo = 8
	mesa.presentar_vista(datos)
	var carta = mesa.mano.fila.get_child(1)
	assert_null(carta._vista.valor)
	assert_null(carta._vista.valor_efectivo)
	assert_eq(carta._valor.text, "?")
	assert_false(carta.tooltip_text.contains("8"))
	mesa.mostrar_carta(carta._vista)
	var ampliada = mesa.modal.contenido.get_child(1)
	assert_eq(ampliada._valor.text, "?")
	assert_null(ampliada._vista.valor)
	mesa.cerrar_modal()

func test_cancelar_llave_no_modifica_vista_ni_cartas() -> void:
	var mesa = _mesa()
	var datos := _decision()
	datos.acciones.devolver = true
	datos.llaves_disponibles = ["opaco-1"]
	mesa.presentar_vista(datos)
	var carta: Control = mesa.mano.fila.get_child(0)
	carta.grab_focus()
	mesa.mostrar_devolucion()
	assert_false(mesa.modal.visible)
	assert_true(mesa.eleccion_llave.visible)
	mesa.eleccion_llave.cancelar()
	assert_eq(mesa.vista, datos)
	assert_eq(mesa.mano.fila.get_child_count(), 2)
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), carta)

func test_ayuda_suspende_foco_de_mesa_y_lo_devuelve() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_decision())
	mesa.boton_ayuda.grab_focus()
	mesa.mostrar_ayuda()
	assert_eq(mesa.boton_iniciar_pedir.focus_mode, Control.FOCUS_NONE)
	assert_eq(mesa.modal.contenido.get_node("Reglamento").pagina_actual, 0)
	mesa.cerrar_modal()
	assert_eq(mesa.boton_iniciar_pedir.focus_mode, Control.FOCUS_ALL)
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), mesa.boton_ayuda)

func test_cambiar_el_dialogo_abierto_conserva_el_foco_original() -> void:
	var mesa = _mesa()
	var vista := _decision()
	mesa.presentar_vista(vista)
	mesa.boton_ayuda.grab_focus()
	mesa.mostrar_ayuda()
	var reglamento: Control = mesa.modal.contenido.get_node("Reglamento")
	var audio := AudioCasino.new()
	add_child_autofree(audio)
	mesa.activar_audio(audio)
	assert_false(mesa.lienzo.has_node("boton_sonido"), "El volumen está en el menú de pausa")
	mesa.mostrar_carta(vista.cartas[1])
	assert_false(mesa.modal.contenido.has_node("Reglamento"))
	assert_eq(mesa.boton_ayuda.focus_mode, Control.FOCUS_NONE)
	mesa.cerrar_modal()
	assert_eq(mesa.boton_ayuda.focus_mode, Control.FOCUS_ALL)
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), mesa.boton_ayuda)
	# El contenido anterior sale del árbol de inmediato y queue_free() lo libera al final del fotograma.
	await get_tree().process_frame
	assert_freed(reglamento, "Reglamento sustituido")
	assert_no_new_orphans("Al sustituir un diálogo de la mesa")

func test_mano_larga_permanece_en_contenedor_desplazable() -> void:
	var mesa = _mesa()
	var datos := _decision()
	for indice in range(10):
		datos.cartas.append({"id": "c%s" % indice, "palo": "velas", "valor": 1,
			"valor_efectivo": 1, "oculta": false})
	mesa.presentar_vista(datos)
	assert_eq(mesa.mano.fila.get_child_count(), 12)
	assert_eq(mesa.mano.scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_AUTO)
	assert_eq(mesa.mano.scroll.vertical_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED)

func test_accion_que_se_deshabilita_transfiere_foco_a_siguiente_legal() -> void:
	var mesa = _mesa()
	var datos := _decision()
	mesa.presentar_vista(datos)
	mesa.boton_iniciar_pedir.grab_focus()
	datos.acciones.pedir = false
	mesa.presentar_vista(datos)
	await get_tree().process_frame
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), mesa.boton_plantarse)

func test_reglamento_cambia_paginas_sin_tocar_partida_y_conserva_opcion_de_movimiento() -> void:
	# La opción del libro se guarda: se redirige a un archivo de prueba.
	var ruta_original := AjustesJuego.ruta
	AjustesJuego.ruta = "user://ajustes_prueba_interfaz.cfg"
	var mesa = _mesa()
	mesa.presentar_vista(_decision())
	var antes: Dictionary = mesa.vista.duplicate(true)
	mesa.mostrar_ayuda()
	var guia = mesa.modal.contenido.get_node("Reglamento")
	for indice in range(4):
		guia.ir_a_pagina(indice)
		assert_eq(guia.pagina_actual, indice)
		assert_eq(guia.navegacion[indice].button_pressed, true)
	assert_eq(mesa.vista, antes)
	guia.movimiento.button_pressed = true
	assert_true(mesa.movimiento_reducido)
	mesa.cerrar_modal()
	mesa.mostrar_ayuda()
	assert_true(mesa.modal.contenido.get_node("Reglamento").movimiento.button_pressed)
	mesa.cerrar_modal()
	await get_tree().process_frame
	assert_true(AjustesJuego.movimiento_reducido(), "La elección queda guardada")
	AjustesJuego.borrar()
	AjustesJuego.ruta = ruta_original

func test_actualizar_misma_mano_conserva_cartas_y_foco() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_decision())
	var carta: Control = mesa.mano.fila.get_child(0)
	carta.grab_focus()
	mesa.presentar_vista(_decision())
	assert_same(mesa.mano.fila.get_child(0), carta)
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), carta)

func test_movimiento_reducido_y_reinicio_cancelan_transiciones_sin_datos_antiguos() -> void:
	var mesa = Mesa.instantiate()
	mesa.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mesa.size = Vector2(1440, 810)
	add_child_autofree(mesa)
	mesa.controlador.cargar_demostracion()
	mesa.controlador.procesar_comando(IniciarMano.new())
	mesa.controlador.procesar_comando(PedirCarta.new())
	mesa.establecer_movimiento_reducido(true)
	for carta in mesa.mano.fila.get_children():
		assert_eq(carta._visual.modulate.a, 1.0)
		assert_eq(carta._visual.scale, Vector2.ONE)
	mesa.controlador.procesar_comando(Plantarse.new())
	mesa._reiniciar()
	await get_tree().create_timer(0.45).timeout
	assert_eq(mesa.mano.fila.get_child_count(), 0)
	assert_eq(mesa._puntos.text, "0 / 200")
	assert_eq(mesa.vista.campanadas, 10)

func test_ejemplo_del_libro_no_tapa_la_formula_ni_el_boton_de_salida() -> void:
	var mesa = _mesa()
	mesa.mostrar_ayuda()
	var guia = mesa.modal.contenido.get_node("Reglamento")
	guia.ir_a_pagina(2)
	await get_tree().process_frame
	for carta in guia.find_children("*", "Button", true, false):
		if carta.has_method("presentar"):
			assert_lte(carta.get_global_rect().end.y, guia.get_global_rect().end.y)
			assert_lte(carta.get_global_rect().end.x, guia.get_global_rect().position.x + 545 * mesa.lienzo.scale.x)
	mesa.cerrar_modal()

func test_actualizacion_con_modal_no_roba_foco_y_cartas_nuevas_no_lo_admiten() -> void:
	var mesa = _mesa()
	var datos := _decision()
	mesa.presentar_vista(datos)
	mesa.boton_ayuda.grab_focus()
	mesa.mostrar_ayuda()
	var foco = mesa.get_viewport().gui_get_focus_owner()
	datos.terminado = true
	datos.victoria = true
	datos.fase = "finalizada"
	mesa.presentar_vista(datos)
	await get_tree().process_frame
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), foco)
	assert_eq(mesa.mano.fila.get_child(0).focus_mode, Control.FOCUS_NONE)
	mesa.cerrar_modal()
	assert_eq(mesa.mano.fila.get_child(0).focus_mode, Control.FOCUS_ALL)
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), mesa.boton_ayuda)

func _controlador_r11():
	var controlador := ControladorMesa.new()
	add_child_autofree(controlador)
	controlador.cargar_demostracion()
	controlador.procesar_comando(IniciarMano.new())
	controlador.procesar_comando(PedirCarta.new())
	return controlador

func test_r11_muestra_conocido_nueve_mas_oculta_e_intervalo_y_no_desglose() -> void:
	var controlador = _controlador_r11()
	var mesa = _mesa()
	mesa.presentar_vista(controlador.obtener_vista())
	assert_eq(mesa._lectura.text, "10–19")
	assert_string_contains(mesa._explicacion.text, "9 + Máscara (1–10)")
	assert_string_contains(mesa._explicacion.text, "se revela al plantarte")
	assert_eq(mesa._umbral.text, "17", "El umbral sigue visible, sin repetirlo junto al intervalo")
	assert_false(mesa.boton_desglose.visible)
	mesa.mostrar_desglose()
	assert_false(mesa.modal.visible, "Un resultado no puede adelantarse mientras hay una Máscara oculta")

func test_desglose_102_usa_bonos_reales_y_devuelve_foco() -> void:
	var controlador = _controlador_r11()
	controlador.procesar_comando(Plantarse.new())
	var mesa = _mesa()
	mesa.establecer_movimiento_reducido(true)
	mesa.presentar_vista(controlador.obtener_vista())
	assert_true(mesa.boton_desglose.visible)
	mesa.boton_desglose.grab_focus()
	mesa.mostrar_desglose()
	var texto: String = mesa.modal.contenido.get_node("DesgloseResultado").text
	assert_string_contains(texto, "4 + 5 + 8 = 17")
	var cuenta: Control = mesa.modal.contenido.get_node("CuentaDesglose")
	assert_string_contains(cuenta.get_node("FuentesMultiplicador").text, "Base 1")
	assert_eq(cuenta.get_node("Patron_0").text, "Punto exacto")
	assert_eq(cuenta.get_node("Patron_0/Bono").text, "+3")
	assert_eq(cuenta.get_node("Patron_1").text, "Ascenso")
	assert_eq(cuenta.get_node("Patron_1/Bono").text, "+2")
	assert_eq(mesa.modal.contenido.get_node("ResumenMano/ResultadoMano").text, "Punto exacto")
	assert_eq(mesa.modal.contenido.get_node("ResumenMano/CausaResultado").text, "Igualaste el umbral de 17.")
	assert_eq(mesa.modal.contenido.get_node("CuentaDesglose/AporteMano").text, "+102")
	assert_eq(mesa.modal.contenido.get_node("CuentaDesglose/FormulaAporte").text, "17 × 6")
	assert_eq(mesa.modal.contenido.get_node("CuentaDesglose/EstadoMeta").text, "Faltan 98 puntos")
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), mesa.modal.contenido.get_node("boton_cerrar_modal"))
	mesa.cerrar_modal()
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), mesa.boton_desglose)

func test_desglose_espacio_salta_el_conteo_y_completa_el_medidor_sin_cerrar() -> void:
	var controlador = _controlador_r11()
	controlador.procesar_comando(Plantarse.new())
	var mesa = _mesa()
	mesa.establecer_movimiento_reducido(false)
	mesa.presentar_vista(controlador.obtener_vista())
	mesa.boton_desglose.grab_focus()
	mesa.mostrar_desglose()
	var contenido: Control = mesa.modal.contenido
	var panel: Control = contenido.get_node("CuentaDesglose")
	var aporte: Label = panel.get_node("AporteMano")
	var medidor: Control = panel.get_node("MedidorMeta")
	var ganancia: Control = medidor.get_node("Aporte")
	assert_eq(aporte.text, "…")
	assert_eq(ganancia.size.x, 0.0)
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), contenido.get_node("SaltarConteo"))

	var espacio := InputEventKey.new()
	espacio.keycode = KEY_SPACE
	espacio.pressed = true
	get_viewport().push_input(espacio)
	await get_tree().process_frame
	espacio.pressed = false
	get_viewport().push_input(espacio)
	await get_tree().process_frame

	assert_true(mesa.modal.visible, "Espacio completa el conteo sin cerrar la ventana")
	assert_eq(aporte.text, "+102")
	assert_almost_eq(ganancia.size.x, medidor.size.x * 102 / 200.0, 0.01)
	assert_eq(aporte.scale, Vector2.ONE)
	assert_false(contenido.has_node("SaltarConteo"))
	assert_eq(mesa.get_viewport().gui_get_focus_owner(), contenido.get_node("boton_cerrar_modal"))
	assert_eq(controlador.obtener_vista().puntos, 102)
	mesa.cerrar_modal()

func test_el_desglose_reserva_espacio_para_cinco_filas() -> void:
	var contenido := Control.new()
	add_child_autofree(contenido)
	var vista := {"puntos": 100, "meta": 200, "ultima_mano": {
		"patrones": EvaluadorMano.BONOS.keys(), "bonos": EvaluadorMano.BONOS}}
	var patrones := preload("res://mesa/desglose_mano.gd").construir(contenido, VistaPublicaMesa.new(vista), null, true)
	var acumulado: Label = contenido.get_node("CuentaDesglose/AcumuladoMeta")
	var medidor: Control = contenido.get_node("CuentaDesglose/MedidorMeta")
	assert_eq(patrones.size(), 5)
	for boton in patrones:
		assert_lt(boton.get_rect().end.y, acumulado.get_rect().position.y)
		assert_false(boton.get_rect().intersects(medidor.get_rect()))

func test_el_diez_y_la_insignia_caben_en_cartas_estrechas() -> void:
	var carta = load("res://cartas/carta.tscn").instantiate()
	add_child_autofree(carta)
	carta.theme = preload("res://temas/mesa.tres")
	carta.custom_minimum_size = Vector2.ZERO
	for ancho: int in [65, 88, 102, 126]:
		carta.size = Vector2(ancho, 130)
		carta.presentar({"palo": Palos.RELOJES, "valor": 10, "valor_efectivo": 9})
		var fuente: Font = carta._valor.get_theme_font("font")
		var tamano: int = carta._valor.get_theme_font_size("font_size")
		assert_gte(carta._valor.size.x, fuente.get_string_size("10", HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x)
		assert_false(carta._valor.get_rect().intersects(carta._insignia.get_rect()))
		assert_eq(carta.size.x, float(ancho))
		carta.presentar({"palo": Palos.MASCARAS, "oculta": true})
		assert_false(carta._insignia.get_rect().intersects(carta._arte.get_rect()))
		assert_false(carta._valor.get_rect().intersects(carta._insignia.get_rect()))

func test_el_indice_inferior_se_lee_aparte_del_palo_y_del_efecto() -> void:
	var carta = load("res://cartas/carta.tscn").instantiate()
	add_child_autofree(carta)
	carta.theme = preload("res://temas/mesa.tres")
	carta.size = Vector2(100, 144)
	carta.presentar({"palo": Palos.RELOJES, "valor": 10, "valor_efectivo": 9})
	var indice: Label = carta._segunda_esquina
	assert_true(indice.visible)
	assert_eq(indice.text, "10")
	assert_true(indice.get_theme_stylebox("normal") is StyleBoxFlat)
	assert_false(indice.get_rect().intersects(carta._palo.get_rect()))
	assert_false(indice.get_rect().intersects(carta._efecto.get_rect()))
	carta.presentar({"palo": Palos.MASCARAS, "valor": 10, "oculta": true})
	assert_eq(indice.text, "?")

func test_desglose_muestra_los_cuatro_patrones_simultaneos_sin_recortes() -> void:
	var controlador := ControladorMesa.new()
	add_child_autofree(controlador)
	controlador.partida.mazo.assign([
		FabricaCartas.crear_carta(Palos.MASCARAS, 1),
		FabricaCartas.crear_carta(Palos.VELAS, 2),
		FabricaCartas.crear_carta(Palos.RELOJES, 4),
		FabricaCartas.crear_carta(Palos.RELOJES, 6),
		FabricaCartas.crear_carta(Palos.RELOJES, 7),
	])
	assert_true(controlador.procesar_comando(IniciarMano.new()).aceptado)
	for i in range(3):
		assert_true(controlador.procesar_comando(PedirCarta.new()).aceptado)
	assert_true(controlador.procesar_comando(Plantarse.new()).aceptado)

	var mesa = _mesa()
	mesa.establecer_movimiento_reducido(true)
	mesa.presentar_vista(controlador.obtener_vista())
	mesa.mostrar_desglose()
	await get_tree().process_frame

	var cuenta: Control = mesa.modal.contenido.get_node("CuentaDesglose")
	assert_eq(cuenta.get_node("TotalPatrones").text, "Patrones aplicados · 4")
	var nombres := ["Punto exacto", "Ascenso", "Mano larga", "Racha"]
	for i in range(nombres.size()):
		var boton: Button = cuenta.get_node("Patron_%s" % i)
		assert_eq(boton.text, nombres[i])
		assert_eq(boton.get_node("Bono").text, "+3" if i == 0 else "+2")
		assert_true(cuenta.get_global_rect().encloses(boton.get_global_rect()))
	assert_eq(cuenta.get_node("AporteMano").text, "+187")
	assert_eq(cuenta.get_node("FormulaAporte").text, "17 × 11")

	var cartas: GridContainer = mesa.modal.contenido.get_node("TapeteDesglose/CentroCartas/CartasResueltas")
	cuenta.get_node("Patron_3").grab_focus()
	for i in range(cartas.get_child_count()):
		assert_eq(cartas.get_child(i).get_node("MarcaPatron").visible, i >= 2)
	cuenta.get_node("Patron_1").grab_focus()
	for carta in cartas.get_children():
		assert_true(carta.get_node("MarcaPatron").visible, "Ascenso usa toda la mano")
	mesa.cerrar_modal()

func test_desglose_mano_larga_prioriza_valores_efectivos_y_mantiene_racha_junta() -> void:
	var controlador := ControladorMesa.new()
	add_child_autofree(controlador)
	controlador.partida.mazo.assign([
		FabricaCartas.crear_carta(Palos.VELAS, 1),
		FabricaCartas.crear_carta(Palos.LLAVES, 1),
		FabricaCartas.crear_carta(Palos.MASCARAS, 1),
		FabricaCartas.crear_carta(Palos.VELAS, 2),
		FabricaCartas.crear_carta(Palos.LLAVES, 2),
		FabricaCartas.crear_carta(Palos.LLAVES, 3),
		FabricaCartas.crear_carta(Palos.RELOJES, 1),
		FabricaCartas.crear_carta(Palos.RELOJES, 2),
		FabricaCartas.crear_carta(Palos.RELOJES, 4),
	])
	assert_true(controlador.procesar_comando(IniciarMano.new()).aceptado)
	for _i in range(7):
		assert_true(controlador.procesar_comando(PedirCarta.new()).aceptado)
	assert_true(controlador.procesar_comando(Plantarse.new()).aceptado)

	var mesa = _mesa()
	mesa.establecer_movimiento_reducido(true)
	var vista: Dictionary = controlador.obtener_vista()
	mesa.presentar_vista(vista)
	mesa.mostrar_desglose()
	await get_tree().process_frame
	await get_tree().process_frame

	var cartas: GridContainer = mesa.modal.contenido.get_node("TapeteDesglose/CentroCartas/CartasResueltas")
	assert_eq(cartas.get_child_count(), 9)
	assert_eq(cartas.columns, 5)
	var ultimo = cartas.get_child(8)
	assert_eq(ultimo._valor.text, "3")
	assert_eq(ultimo._efecto.text, "Impreso 4")
	assert_eq(vista.cartas[8].valor, 4, "El desglose solo cambia la presentación")
	assert_eq(cartas.get_child(6).position.y, ultimo.position.y, "La Racha queda en una fila")
	assert_eq(cartas.get_child(7).position.y, ultimo.position.y, "La Racha queda en una fila")
	assert_lt(cartas.get_child(7).position.x, ultimo.position.x, "Se mantiene el orden de robo")

	mesa.modal.contenido.get_node("CuentaDesglose/Patron_1").grab_focus()
	var primera = cartas.get_child(0)
	assert_eq(primera.modulate.a, 1.0, "Los valores de las otras cartas conservan su contraste")
	assert_almost_eq(primera._arte.modulate.a, 0.45, 0.001)
	assert_eq(ultimo._arte.modulate.a, 1.0)
	assert_true(ultimo.get_node("MarcaPatron").visible)
	await get_tree().process_frame
	var hilo: Line2D = mesa.modal.contenido.get_node("TapeteDesglose/HiloRacha")
	assert_eq(hilo.get_point_count(), 3)
	assert_eq(hilo.get_point_position(0).y, hilo.get_point_position(2).y)
	mesa.cerrar_modal()

func test_desglose_quiebra_muestra_solo_resultado_revelado_y_cero_puntos() -> void:
	var controlador = _controlador_r11()
	controlador.procesar_comando(Plantarse.new())
	controlador.procesar_comando(IniciarMano.new())
	controlador.procesar_comando(PedirCarta.new())
	var mesa = _mesa()
	mesa.establecer_movimiento_reducido(true)
	mesa.presentar_vista(controlador.obtener_vista())
	assert_false(mesa.boton_desglose.visible)
	controlador.procesar_comando(Plantarse.new())
	mesa.presentar_vista(controlador.obtener_vista())
	await get_tree().process_frame
	assert_true(mesa.boton_desglose.visible)
	mesa.mostrar_desglose()
	var texto: String = mesa.modal.contenido.get_node("DesgloseResultado").text
	assert_string_contains(texto, "6 + 6 + 10 = 22")
	assert_eq(mesa.modal.contenido.get_node("ResumenMano/ResultadoMano").text, "Quiebra")
	assert_eq(mesa.modal.contenido.get_node("ResumenMano/CausaResultado").text, "22 supera el umbral de 17 por 5.")
	assert_eq(mesa.modal.contenido.get_node("CuentaDesglose/AporteMano").text, "0")
	assert_eq(mesa.modal.contenido.get_node("CuentaDesglose/FormulaAporte").text, "Sin multiplicador")
	assert_false(texto.contains("?"))
	assert_false(mesa.modal.contenido.has_node("CuentaDesglose/Patron_0"))
	for carta in mesa.vista.cartas:
		assert_false(carta.oculta)
	mesa.cerrar_modal()

func test_confirmacion_larga_envuelve_y_permanece_dentro_del_panel() -> void:
	var mesa = _mesa()
	mesa._confirmar("DEMOSTRACIÓN GUIADA", "Reinicia el intento y prepara tres manos: 102 puntos, una Quiebra y 119 puntos. Tú decides cuándo pedir y plantarte; la baraja está preparada para aprender.", func() -> void: pass)
	await get_tree().process_frame
	var descripcion: Label = mesa.modal.contenido.get_child(1)
	assert_eq(descripcion.autowrap_mode, TextServer.AUTOWRAP_WORD_SMART)
	assert_lte(descripcion.size.x, mesa.modal.panel.size.x - 96.0)
	assert_lte(descripcion.position.x + descripcion.size.x, mesa.modal.panel.size.x - 48.0)
	assert_gt(descripcion.get_line_count(), 1, "La descripción debe envolver varias líneas dentro del panel")
	mesa.cerrar_modal()

func test_mensajes_y_devolucion_conservan_anchos_del_diseno() -> void:
	var mesa = _mesa()
	var datos := _decision()
	datos.mensaje = "Decide sin prisa: antes de confirmar una petición revisa el intervalo, el umbral y las oportunidades disponibles para continuar tu mano."
	datos.acciones.devolver = true
	datos.llaves_disponibles = ["opaco-1"]
	mesa.presentar_vista(datos)
	mesa.mostrar_devolucion()
	await get_tree().process_frame
	assert_false(mesa.modal.visible)
	assert_true(mesa.eleccion_llave.visible)
	assert_lte(mesa.eleccion_llave.position.x + mesa.eleccion_llave.size.x, 1123.0)
	assert_lte(mesa._mensaje.size.x, 684.0)
	assert_lte(mesa._mensaje.get_line_count(), 2)
	assert_eq(mesa._mensaje.get_visible_line_count(), mesa._mensaje.get_line_count())
	# Las acciones están en la columna derecha: el mensaje no debe invadirla.
	assert_lte(mesa._mensaje.get_global_rect().end.x, mesa.boton_iniciar_pedir.get_global_rect().position.x)
	mesa.eleccion_llave.cancelar()

func test_resumen_de_varios_patrones_no_desborda_su_rectangulo() -> void:
	var controlador = _controlador_r11()
	controlador.procesar_comando(Plantarse.new())
	var datos: Dictionary = controlador.obtener_vista()
	# Prueba de longitud: el resumen debe aguantar un catálogo futuro más extenso.
	datos.ultima_mano.patrones = ["Punto exacto", "Al filo", "Ascenso", "Mano larga", "Racha"]
	datos.ultima_mano.bonos = {"Punto exacto": 3, "Al filo": 2, "Ascenso": 2, "Mano larga": 2, "Racha": 2}
	var mesa = _mesa()
	mesa.presentar_vista(datos)
	await get_tree().process_frame
	assert_lte(mesa._explicacion.size.x, 680.0)
	assert_lte(mesa._explicacion.position.x + mesa._explicacion.size.x, 1123.0)
	assert_eq(mesa._explicacion.get_visible_line_count(), mesa._explicacion.get_line_count())
	assert_string_contains(mesa._explicacion.text, "Exacto +3")

func _vista_con_cartas(cantidad: int) -> Dictionary:
	var datos := _decision()
	datos.cartas.clear()
	for indice in range(cantidad):
		datos.cartas.append({"id": "prueba-%s" % indice, "palo": "velas",
			"valor": 1, "valor_efectivo": 1, "oculta": false})
	return datos

func test_cuatro_cartas_completas_caben_sin_desplazamiento() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_vista_con_cartas(4))
	await get_tree().process_frame
	await get_tree().process_frame
	var ultima: Control = mesa.mano.fila.get_child(3)
	assert_lte(ultima.get_global_rect().end.x, mesa.mano.scroll.get_global_rect().end.x)
	assert_lte(mesa.mano.fila.size.x, mesa.mano.scroll.size.x)
	assert_eq(mesa.mano.scroll.scroll_horizontal, 0)

func test_cinco_cartas_completas_caben_sin_desplazamiento() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_vista_con_cartas(5))
	await get_tree().process_frame
	await get_tree().process_frame
	var ultima: Control = mesa.mano.fila.get_child(4)
	assert_lte(ultima.get_global_rect().end.x, mesa.mano.scroll.get_global_rect().end.x)
	assert_lte(mesa.mano.fila.size.x, mesa.mano.scroll.size.x)
	assert_eq(mesa.mano.scroll.scroll_horizontal, 0)
	assert_almost_eq(ultima.size.x / ultima.size.y, 0.7, 0.01, "I6-04: las cartas reducidas conservan su proporción")

func test_doce_cartas_conservan_tamano_y_muestran_la_ultima_al_robar() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_vista_con_cartas(12))
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var primera: Control = mesa.mano.fila.get_child(0)
	var ultima: Control = mesa.mano.fila.get_child(11)
	assert_eq(ultima.size, mesa.mano.medida_carta(5), "Desde la sexta, conservan el tamaño de una mano de cinco")
	assert_gte(ultima.size.x, 120.0, "Legibles a 1024 × 576 (85 px de ancho)")
	assert_gt(mesa.mano.scroll.scroll_horizontal, 0)
	assert_lte(ultima.get_global_rect().end.x, mesa.mano.scroll.get_global_rect().end.x)
	assert_lt(primera.get_global_rect().position.x, mesa.mano.scroll.get_global_rect().position.x)

func test_actualizar_mano_larga_durante_modal_conserva_desplazamiento() -> void:
	var mesa = _mesa()
	mesa.presentar_vista(_vista_con_cartas(12))
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	mesa.mano.scroll.scroll_horizontal = 0
	mesa.mostrar_ayuda()
	mesa.presentar_vista(_vista_con_cartas(13))
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(mesa.mano.scroll.scroll_horizontal, 0)
	mesa.cerrar_modal()

func test_atajos_no_modifican_partida_detras_de_ayuda() -> void:
	var mesa = Mesa.instantiate()
	mesa.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mesa.size = Vector2(1440, 810)
	add_child_autofree(mesa)
	mesa.controlador.cargar_demostracion()
	mesa.controlador.procesar_comando(IniciarMano.new())
	mesa.mostrar_ayuda()
	var antes: Dictionary = mesa.controlador.obtener_vista().duplicate(true)
	for codigo in [KEY_P, KEY_S, KEY_L, KEY_R]:
		var evento := InputEventKey.new()
		evento.keycode = codigo
		evento.pressed = true
		mesa._unhandled_input(evento)
		assert_eq(mesa.controlador.obtener_vista(), antes)
		assert_true(mesa.modal.contenido.has_node("Reglamento"))
	mesa.cerrar_modal()

func test_enter_y_espacio_activan_botones_nativos_sin_duplicar_coste() -> void:
	var mesa = Mesa.instantiate()
	mesa.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mesa.size = Vector2(1440, 810)
	add_child_autofree(mesa)
	mesa.controlador.cargar_demostracion()
	mesa.boton_iniciar_pedir.grab_focus()
	for pulsada in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = KEY_ENTER
		evento.pressed = pulsada
		Input.parse_input_event(evento)
		await get_tree().process_frame
	assert_eq(mesa.controlador.partida.campanadas, 9)
	assert_eq(mesa.controlador.partida.mano.size(), 2)
	mesa.boton_plantarse.grab_focus()
	for pulsada in [true, false]:
		var evento := InputEventKey.new()
		evento.keycode = KEY_SPACE
		evento.pressed = pulsada
		Input.parse_input_event(evento)
		await get_tree().process_frame
	assert_eq(mesa.controlador.partida.campanadas, 9)
	assert_eq(mesa.controlador.partida.mano.size(), 0)
	assert_false(mesa.vista.ultima_mano.is_empty())
	await get_tree().process_frame

func test_presionar_ilumina_el_marco_sin_mover_la_carta() -> void:
	var carta = load("res://cartas/carta.tscn").instantiate()
	add_child_autofree(carta)
	carta.establecer_movimiento_reducido(true)
	carta.button_down.emit()
	assert_ne(carta._marco.self_modulate, Color.WHITE)
	assert_eq(carta._visual.scale, Vector2.ONE)
	carta.button_up.emit()
	assert_eq(carta._marco.self_modulate, Color.WHITE)
