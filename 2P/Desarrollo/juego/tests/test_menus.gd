extends GutTest
## I4-07: inicio, pausa con Esc y opciones que se conservan.

var _ruta_original := ""

func before_each() -> void:
	_ruta_original = AjustesJuego.ruta
	AjustesJuego.ruta = "user://ajustes_prueba_menus.cfg"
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
	return juego

func _esc(juego) -> void:
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ESCAPE
	tecla.physical_keycode = KEY_ESCAPE
	tecla.pressed = true
	juego.get_viewport().push_input(tecla)

func _textos(juego) -> Array:
	return juego.menu.botones.map(func(b: Button) -> String: return b.text)

func test_el_inicio_ofrece_sus_cuatro_opciones_y_entrar_devuelve_el_control() -> void:
	var juego = _casino()
	assert_false(juego.menu.visible, "Las pruebas montan el casino sin el inicio")
	juego.abrir_inicio()
	assert_eq(_textos(juego), ["Entrar al casino", "Cómo jugar", "Opciones", "Créditos", "Salir"])
	assert_eq(juego.pagina.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_false(juego.indicador_objetivo.visible)
	_esc(juego)
	assert_eq(juego.menu.pantalla, "inicio", "Esc no sale del inicio")
	juego.menu.botones[0].pressed.emit()
	assert_eq(_textos(juego), ["Visual Novel", "Casual", "Volver"])
	assert_true(juego.menu.botones[0].has_focus())
	juego.menu.botones[0].pressed.emit()
	assert_false(juego.menu.visible)
	assert_eq(juego.pagina.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_false(juego.campana.experiencia_casual)

func test_casual_conserva_las_elecciones_y_orienta_despues_del_prologo() -> void:
	var juego = _casino()
	AjustesJuego.guardar_movimiento_reducido(true)
	juego.abrir_inicio()
	juego.menu.botones[0].pressed.emit()
	juego.menu.botones[1].pressed.emit()
	assert_true(juego.campana.experiencia_casual)
	juego.iniciar_prologo()
	assert_eq(juego.historia.conversacion.resource_name, "prologo_casual")
	juego.historia.completar()
	juego.historia.botones[1].pressed.emit()
	assert_eq(juego.campana.historia.get("motivo"), "ignacio")
	juego.historia.completar()
	juego.historia.botones[2].pressed.emit()
	assert_eq(juego.campana.historia.get("farolero"), "ignoro")
	juego.historia.completar()
	juego.historia.avanzar()
	assert_string_contains(juego.indicador_objetivo.paso.text, "puerta principal")
	juego.entrar("vestibulo", "entrada")
	assert_string_contains(juego.indicador_objetivo.paso.text, "mostrador")
	juego._recepcion()
	juego.dialogo.completar()
	juego.dialogo.botones[0].pressed.emit()
	juego.dialogo.completar()
	juego.dialogo.botones[0].pressed.emit()
	assert_true(juego.campana.recibida)
	assert_eq(juego.campana.lentes, 1)

func test_la_portada_cambia_sin_robar_foco_y_respeta_movimiento_reducido() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	var menu = juego.menu
	var inicial: Texture2D = menu._fondo.texture
	var accion: Button = menu.botones[0]
	assert_false(menu._tempo_portada.is_stopped())
	menu._tempo_portada.timeout.emit()
	await menu._fundido_portada.finished
	assert_ne(menu._fondo.texture, inicial)
	assert_eq(juego.get_viewport().gui_get_focus_owner(), accion)
	menu.abrir("opciones")
	assert_true(menu._tempo_portada.is_stopped())
	AjustesJuego.guardar_movimiento_reducido(true)
	menu.abrir("inicio")
	assert_true(menu._tempo_portada.is_stopped())
	assert_false(menu._fondo_siguiente.visible)

func test_la_portada_se_desliza_hacia_la_izquierda_salvo_con_movimiento_reducido() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	var menu = juego.menu
	var capa: TextureRect = menu._fondo
	assert_true(menu._marco_portada.clip_contents, "Lo que sobra al deslizarse no se ve")
	assert_gte(capa.size.x, menu.BASE.x + menu.PANEO_PORTADA, "La imagen es más ancha que el lienzo")
	await get_tree().create_timer(0.3).timeout
	assert_lt(capa.position.x, 0.0, "Se mueve despacio hacia la izquierda")
	assert_gt(capa.position.x, -menu.PANEO_PORTADA)
	menu._tempo_portada.timeout.emit()
	await menu._fundido_portada.finished
	assert_ne(menu._fondo, capa, "La siguiente portada entra")
	assert_true(menu._paneos.has(menu._fondo), "y empieza su propio desplazamiento")
	assert_false(capa.visible, "La anterior se retira")
	AjustesJuego.guardar_movimiento_reducido(true)
	menu.abrir("inicio")
	assert_eq(menu._fondo.position.x, 0.0, "Con movimiento reducido, quieta")
	assert_true(menu._paneos.is_empty())

func test_esc_abre_la_pausa_y_otra_pulsacion_reanuda() -> void:
	var juego = _casino()
	_esc(juego)
	assert_eq(juego.menu.pantalla, "pausa")
	assert_eq(_textos(juego), ["Reanudar", "Inventario", "Cómo jugar", "Opciones", "Volver al inicio"])
	assert_eq(juego.pagina.process_mode, Node.PROCESS_MODE_DISABLED, "Sala congelada")
	assert_eq(juego.get_viewport().gui_get_focus_owner(), juego.menu.botones[0])
	_esc(juego)
	assert_false(juego.menu.visible)
	assert_eq(juego.pagina.process_mode, Node.PROCESS_MODE_INHERIT)

func test_esc_cierra_lo_abierto_antes_de_pausar() -> void:
	var juego = _casino()
	juego.inventario()
	_esc(juego)
	assert_false(juego.libro.visible)
	assert_false(juego.menu.visible, "Una pulsación, una acción")

func test_desde_una_subpantalla_esc_vuelve_a_la_pausa() -> void:
	var juego = _casino()
	juego._entregar()
	juego.pausar()
	juego.menu.botones[1].pressed.emit()
	assert_eq(juego.menu.pantalla, "inventario")
	var inventario: Control = juego.menu._contenido.get_child(1)
	var total: Label = inventario.find_child("TotalCartas", true, false)
	assert_true(total.is_visible_in_tree())
	assert_eq(total.text, "24 cartas")
	_esc(juego)
	assert_eq(juego.menu.pantalla, "pausa")
	juego.menu.botones[2].pressed.emit()
	assert_eq(juego.menu.pantalla, "como_jugar")
	_esc(juego)
	assert_eq(juego.menu.pantalla, "pausa")

func test_pausar_a_mitad_de_una_mano_conserva_el_estado() -> void:
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	juego.entrar("custodio")
	juego._jugar()
	var m: ControladorMesa = juego.mesa.controlador
	m.procesar_comando(IniciarMano.new())
	var antes := m.obtener_vista()
	_esc(juego)
	assert_eq(juego.menu.pantalla, "pausa")
	assert_eq(juego.mesa.process_mode, Node.PROCESS_MODE_DISABLED, "La mesa no recibe entradas")
	assert_eq(juego.menu.get_index(), juego.get_child_count() - 1, "El menú queda sobre la mesa")
	_esc(juego)
	assert_false(juego.menu.visible)
	assert_eq(juego.mesa.process_mode, Node.PROCESS_MODE_INHERIT)
	var despues := m.obtener_vista()
	assert_eq(despues.mazo, antes.mazo)
	assert_eq(despues.campanadas, antes.campanadas)
	assert_eq(despues.fase, antes.fase)

func test_volver_al_inicio_pide_confirmacion_con_un_intento_activo() -> void:
	var juego = _casino()
	juego._entregar()
	juego.pausar()
	juego.menu.botones[4].pressed.emit()
	assert_eq(juego.menu.pantalla, "confirmar")
	assert_true(juego.campana.recibida, "Aún no se pierde nada")
	_esc(juego)
	assert_eq(juego.menu.pantalla, "pausa")
	juego.menu.botones[4].pressed.emit()
	juego.menu.botones[1].pressed.emit()
	assert_eq(juego.menu.pantalla, "inicio")
	assert_false(juego.campana.recibida, "Intento nuevo")
	assert_eq(juego.sala, "entrada")

func test_sin_intento_vuelve_al_inicio_directamente() -> void:
	var juego = _casino()
	juego.pausar()
	juego.menu.botones[4].pressed.emit()
	assert_eq(juego.menu.pantalla, "inicio")

func test_volver_al_inicio_desde_una_mesa_la_retira() -> void:
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	juego.entrar("custodio")
	juego._jugar()
	juego.volver_al_inicio()
	assert_false(is_instance_valid(juego.mesa))
	assert_true(juego.pagina.visible)
	assert_eq(juego.menu.pantalla, "inicio")

func test_las_opciones_guardan_el_movimiento_reducido() -> void:
	var juego = _casino()
	juego.pausar()
	juego.menu.botones[3].pressed.emit()
	assert_eq(juego.menu.pantalla, "opciones")
	var opciones = juego.menu._contenido.get_child(1)
	assert_not_null(opciones.find_child("*", true, false), "Incluye el volumen por canal")
	assert_false(AjustesJuego.movimiento_reducido())
	opciones.movimiento.button_pressed = true
	assert_true(AjustesJuego.movimiento_reducido(), "Se conserva entre sesiones")

func test_el_encabezado_no_repite_el_boton_de_sonido() -> void:
	var juego = _casino()
	for hijo in juego.pagina.get_children():
		assert_false(hijo is Button and hijo.text.begins_with("Sonido"))

func _tecla(juego, codigo: Key) -> void:
	var tecla := InputEventKey.new()
	tecla.keycode = codigo
	tecla.physical_keycode = codigo
	tecla.pressed = true
	juego.get_viewport().push_input(tecla)
	var suelta := tecla.duplicate()
	suelta.pressed = false
	juego.get_viewport().push_input(suelta)

func _mesa_con_mano(juego) -> ControladorMesa:
	juego._entregar()
	juego._cerrar()
	juego.entrar("custodio")
	juego._jugar()
	var m: ControladorMesa = juego.mesa.controlador
	m.procesar_comando(IniciarMano.new())
	return m

func test_reanudar_con_esc_devuelve_el_foco_a_plantarse_y_enter_actua_una_vez() -> void:
	var juego = _casino()
	var m := _mesa_con_mano(juego)
	await get_tree().process_frame
	var plantarse: BaseButton = juego.mesa.boton_plantarse
	plantarse.grab_focus()
	var manos: int = m.obtener_vista().numero_mano
	_esc(juego)
	assert_ne(juego.get_viewport().gui_get_focus_owner(), plantarse, "La pausa toma el foco")
	_esc(juego)
	assert_false(juego.menu.visible)
	assert_eq(juego.get_viewport().gui_get_focus_owner(), plantarse, "Plantarse recupera el foco")
	assert_eq(m.obtener_vista().fase, "decision", "La mano se conserva")
	watch_signals(plantarse)
	_tecla(juego, KEY_ENTER)
	assert_signal_emit_count(plantarse, "pressed", 1)
	assert_eq(m.obtener_vista().numero_mano, manos)

func test_reanudar_con_el_boton_tambien_devuelve_el_foco() -> void:
	var juego = _casino()
	_mesa_con_mano(juego)
	await get_tree().process_frame
	var plantarse: BaseButton = juego.mesa.boton_plantarse
	plantarse.grab_focus()
	juego.pausar()
	juego.menu.botones[0].pressed.emit()
	assert_eq(juego.get_viewport().gui_get_focus_owner(), plantarse)

func test_si_el_control_ya_no_existe_enfoca_una_accion_de_la_mesa() -> void:
	var juego = _casino()
	_mesa_con_mano(juego)
	await get_tree().process_frame
	var efimero := Button.new()
	juego.mesa.add_child(efimero)
	efimero.grab_focus()
	juego.pausar()
	efimero.free()
	juego.menu.botones[0].pressed.emit()
	assert_eq(juego.get_viewport().gui_get_focus_owner(), juego.mesa.boton_iniciar_pedir)

func test_ninguna_pantalla_del_menu_desborda_su_marco() -> void:
	var juego = _casino()
	juego.menu.hay_partida = func() -> bool: return true
	for nombre in ["inicio", "pausa", "opciones", "como_jugar", "inventario", "confirmar", "confirmar_nueva", "creditos"]:
		juego.menu.abrir(nombre)
		await get_tree().process_frame
		var panel: Panel = juego.menu._panel
		var contenido: VBoxContainer = juego.menu._contenido
		assert_true(contenido.position.y + contenido.get_combined_minimum_size().y <= panel.size.y - 24, "%s: el contenido cabe en el marco" % nombre)
		assert_true(panel.position.y >= 0 and panel.position.y + panel.size.y <= juego.menu.BASE.y, "%s: el marco no sale de la pantalla" % nombre)
	juego.menu.abrir("inicio")
	assert_eq(_textos(juego), ["Continuar", "Nueva partida", "Cómo jugar", "Opciones", "Créditos", "Salir"])

func test_inventario_al_140_mantiene_las_acciones_visibles() -> void:
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	var juego = _casino()
	juego.size = Vector2(1024, 576)
	juego._entregar()
	juego._cerrar()
	juego.campana.amuletos.assign(["corona", "prudente", "moneda"])
	juego.campana.lentes = 1
	juego.pausar()
	juego.menu.abrir("inventario")
	for i in range(6):
		await get_tree().process_frame
	assert_eq(juego.menu.size, Vector2(1024, 576))
	var rejilla := juego.menu.find_child("Objetos", true, false) as GridContainer
	assert_not_null(rejilla)
	if rejilla == null:
		return
	assert_eq(rejilla.get_child_count(), 4)
	var acciones: Array[Button] = juego.menu.botones
	assert_eq(_textos(juego), ["Ver baraja", "Volver"])
	var pantalla := Rect2(juego.menu.global_position, juego.menu.size).grow(0.5)
	var marco: Rect2 = juego.menu._panel.get_global_rect().grow(0.5)
	for accion in acciones:
		assert_true(accion.is_visible_in_tree())
		assert_false(accion.disabled)
		assert_true(pantalla.encloses(accion.get_global_rect()), accion.text + " completa en pantalla")
		assert_true(marco.encloses(accion.get_global_rect()), accion.text + " completa en el marco")
		var ancestro := accion.get_parent_control()
		while ancestro != null:
			assert_false(ancestro is ScrollContainer, accion.text + " fuera del área desplazable")
			ancestro = ancestro.get_parent_control()

func test_los_creditos_nombran_al_equipo_y_vuelven_al_inicio() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	juego.menu.botones[3].pressed.emit()
	assert_eq(juego.menu.pantalla, "creditos")
	var textos := []
	for hijo in juego.menu._contenido.get_children():
		if hijo is Label: textos.append(hijo.text)
	for nombre in ["Julio", "Ariel", "Kenned"]:
		assert_has(textos, nombre)
	assert_true(textos.any(func(t: String) -> bool: return "MuseScore_General" in t and "MIT" in t), "El banco de sonidos de la música y su licencia")
	for fuente in ["CC0", "Freesound", "Kenney", "VSCO 2"]:
		assert_true(textos.any(func(t: String) -> bool: return fuente in t), "Ambientes y efectos: %s" % fuente)
	juego.menu.botones[0].pressed.emit()
	assert_eq(juego.menu.pantalla, "inicio")

func test_las_opciones_de_lectura_se_guardan_y_llegan_al_dialogo() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	juego.menu.abrir("opciones")
	var panel = juego.menu._contenido.get_child(1)
	panel.lectura["tamano_texto"].value = 130
	panel.lectura["velocidad"].value = 120
	panel.lectura["opacidad"].value = 60
	assert_eq(AjustesJuego.lectura("tamano_texto"), 130)
	assert_eq(juego.dialogo.escala_texto, 1.3)
	assert_eq(juego.dialogo.velocidad, 0.0, "El máximo es instantáneo")
	assert_almost_eq(juego.dialogo.opacidad, 0.6, 0.001)
	assert_eq(juego.dialogo.texto.get_theme_font_size("font_size"), 29)
