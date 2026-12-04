extends GutTest
## Regresiones de la auditoría de I9 sobre 545484e (I9-A1 a I9-A7 e I9-V2). El mando se simula
## con eventos; la repetición con el DualSense por USB se registra aparte.

var _ruta := ""
var _tipo := 0

func before_all() -> void:
	_ruta = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta
	AjustesJuego.recargar()
	MapaEntrada.aplicar_guardadas()

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_auditoria_i9.cfg"
	AjustesJuego.borrar()
	MapaEntrada.restaurar()
	_tipo = DispositivoEntrada.tipo

func after_each() -> void:
	MapaEntrada.restaurar()
	AjustesJuego.borrar()
	DispositivoEntrada.fuente_mandos = Callable()
	DispositivoEntrada.mando_en_uso = -1
	DispositivoEntrada.tipo = _tipo
	DispositivoEntrada.cambiado.emit()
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

func _boton(indice: JoyButton) -> InputEventJoypadButton:
	var boton := InputEventJoypadButton.new()
	boton.button_index = indice
	boton.pressed = true
	return boton

func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()

func _esperar(fotogramas := 2) -> void:
	for i in fotogramas:
		await get_tree().process_frame

## Una cinemática saltable con dos respuestas, abierta en la historia del casino.
func _cinematica_con_respuestas(juego) -> Control:
	var guion := Conversacion.new()
	guion.resource_name = "prueba_auditoria_i9"
	guion.entradas = [{"ir": "pregunta"}]
	guion.intervenciones = {"pregunta": {"texto": "¿Qué hacemos?", "opciones": [
		{"texto": "Entrar", "ir": ""}, {"texto": "Esperar", "ir": ""}]}}
	juego.reproducir_cinematica(guion)
	var h = juego.historia
	h.completar()
	return h

# --- I9-A1 ---

func test_historial_desde_saltar_escena_devuelve_la_segunda_respuesta() -> void:
	var juego = _casino()
	var h := _cinematica_con_respuestas(juego)
	assert_eq(h.botones.size(), 2)
	var segunda: Button = h.botones[1]
	segunda.grab_focus()
	h._unhandled_input(_boton(JOY_BUTTON_TOUCHPAD))
	assert_eq(_foco(), h.boton_saltar)
	h._unhandled_input(_boton(JOY_BUTTON_Y))
	assert_true(h.panel_historial.visible, "△ abre el historial")
	await _esperar()
	h._unhandled_input(_boton(JOY_BUTTON_B))
	assert_false(h.panel_historial.visible, "○ cierra el historial")
	assert_eq(_foco(), h.boton_saltar, "El foco vuelve a «Saltar escena»")
	await _esperar()
	h._unhandled_input(_boton(JOY_BUTTON_B))
	assert_eq(_foco(), segunda, "○ vuelve a la segunda respuesta")
	assert_true(h.visible, "El diálogo sigue abierto")

func test_pausa_desde_saltar_escena_devuelve_la_segunda_respuesta() -> void:
	var juego = _casino()
	var h := _cinematica_con_respuestas(juego)
	var segunda: Button = h.botones[1]
	segunda.grab_focus()
	h.enfocar_saltar()
	juego.pausar()
	assert_true(juego.menu.visible)
	await _esperar()
	juego.menu.reanudar.emit()
	await _esperar()
	assert_eq(_foco(), h.boton_saltar, "Reanudar devuelve el foco a «Saltar escena»")
	h._unhandled_input(_boton(JOY_BUTTON_B))
	assert_eq(_foco(), segunda, "○ vuelve a la segunda respuesta")
	assert_true(h.visible)

# --- I9-A2 ---

func test_saltar_escena_tiene_de_vecino_inferior_la_primera_respuesta() -> void:
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	var juego = _casino()
	var h := _cinematica_con_respuestas(juego)
	var primera: Button = h.botones[0]
	assert_eq(primera.get_node(primera.focus_neighbor_top), h.boton_saltar, "↑ desde la primera respuesta")
	assert_eq(h.boton_saltar.get_node(h.boton_saltar.focus_neighbor_bottom), primera, "↓ desde «Saltar escena»")
	primera.grab_focus()
	h.enfocar_saltar()
	h.boton_saltar.find_valid_focus_neighbor(SIDE_BOTTOM).grab_focus()
	await _esperar()
	assert_eq(_foco(), primera)
	h._quitar_respuestas()
	assert_true(h.boton_saltar.focus_neighbor_bottom.is_empty(), "Sin respuestas no queda un vecino colgante")

func _pulsar(evento: InputEvent) -> void:
	get_viewport().push_input(evento)

# --- I9-A3 ---

func _mesa(juego):
	juego.campana.superadas = 0
	juego.entrar("custodio")
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	return juego.mesa

func test_opciones_atiende_el_modal_de_mesa_sin_abrir_pausa() -> void:
	var juego = _casino()
	var mesa = _mesa(juego)
	await _esperar()
	for abrir: String in ["mostrar_ayuda", "_ver_objetos", "_sonido", "mostrar_desglose"]:
		if abrir == "mostrar_desglose":
			# El desglose necesita una mano resuelta: se presenta la de demostración.
			var demo := ControladorMesa.new()
			add_child_autofree(demo)
			demo.cargar_demostracion()
			demo.procesar_comando(IniciarMano.new())
			demo.procesar_comando(PedirCarta.new())
			demo.procesar_comando(Plantarse.new())
			mesa.establecer_movimiento_reducido(true)
			mesa.presentar_vista(demo.obtener_vista())
			mesa.boton_desglose.grab_focus()
		mesa.call(abrir)
		assert_true(mesa.modal.visible, "%s abre un modal" % abrir)
		_pulsar(_boton(JOY_BUTTON_START))
		await _esperar()
		assert_false(mesa.modal.visible, "Opciones cierra el modal de %s" % abrir)
		assert_false(juego.menu.visible, "y no abre la pausa encima (%s)" % abrir)
		var foco := _foco()
		assert_true(foco != null and mesa.is_ancestor_of(foco), "El foco vuelve a la mesa (%s)" % abrir)

# --- I9-A4 ---

func test_opciones_cierra_la_baraja_y_conserva_el_inventario() -> void:
	var juego = _casino()
	juego.entrar("vestibulo")
	juego.pausar()
	juego.menu.abrir("inventario")
	var origen: Button = null
	for boton: Button in juego.menu.botones:
		if boton.text.begins_with("Ver baraja"):
			origen = boton
	assert_not_null(origen, "El inventario ofrece «Ver baraja»")
	origen.grab_focus()
	origen.pressed.emit()
	assert_true(juego.vista_baraja.visible)
	_pulsar(_boton(JOY_BUTTON_START))
	await _esperar()
	assert_false(juego.vista_baraja.visible, "Opciones cierra la baraja")
	assert_eq(juego.menu.pantalla, "inventario", "El inventario sigue de fondo")
	assert_eq(_foco(), origen, "El foco vuelve a «Ver baraja»")

# --- I9-A5 y I9-A6 ---

func _configurar_mando(juego):
	juego.entrar("vestibulo")
	juego.pausar()
	juego.menu.abrir("opciones")
	juego.menu.abrir("configurar_mando")
	await _esperar()
	return juego.menu.panel_mando

func test_cambiar_de_pestana_cancela_la_espera_y_el_conflicto() -> void:
	var juego = _casino()
	var panel = await _configurar_mando(juego)
	var antes := MapaEntrada.boton(&"plantarse")
	for provocar_conflicto in [false, true]:
		panel.guia.elegir_contexto("Mesa")
		panel.elegir(&"pedir")
		if provocar_conflicto:
			panel.recibir(MapaEntrada.boton(&"plantarse"))
			assert_eq(panel.estado, panel.Estado.CONFLICTO)
		else:
			assert_eq(panel.estado, panel.Estado.ESPERANDO)
		# Con el ratón: pulsar la pestaña.
		panel.guia.botones_pestana[0].button_pressed = true
		assert_eq(panel.guia.contexto, "Exploración")
		assert_eq(panel.estado, panel.Estado.LISTA, "La reasignación se cancela")
		assert_eq(panel.accion_elegida, &"")
		assert_false(panel.boton_intercambiar.visible)
		assert_false(panel.boton_cancelar.visible)
		assert_eq(MapaEntrada.boton(&"plantarse"), antes, "Ninguna asignación cambia")
		assert_true(panel.botones.has(&"mapa"), "La lista nueva es la de Exploración")
	# Con las flechas: la pestaña enfocada se muestra.
	panel.guia.elegir_contexto("Mesa")
	panel.elegir(&"pedir")
	panel.guia.botones_pestana[3].grab_focus()
	assert_eq(panel.estado, panel.Estado.LISTA)
	panel.guia.botones_pestana[0].grab_focus()
	panel.elegir(&"mapa")
	assert_eq(panel.estado, panel.Estado.ESPERANDO, "La lista nueva queda operable")
	panel.cancelar()

func test_opciones_cancela_el_conflicto_sin_salir_de_configurar_mando() -> void:
	var juego = _casino()
	var panel = await _configurar_mando(juego)
	panel.guia.elegir_contexto("Mesa")
	var antes := {&"pedir": MapaEntrada.boton(&"pedir"), &"plantarse": MapaEntrada.boton(&"plantarse")}
	panel.elegir(&"pedir")
	panel.recibir(antes[&"plantarse"])
	assert_eq(panel.estado, panel.Estado.CONFLICTO)
	_pulsar(_boton(JOY_BUTTON_START))
	await _esperar()
	assert_eq(panel.estado, panel.Estado.LISTA, "Opciones cancela el conflicto")
	assert_eq(juego.menu.pantalla, "configurar_mando", "Sin salir de la pantalla")
	assert_eq(_foco(), panel.botones[&"pedir"], "El foco vuelve a la acción")
	for accion in antes:
		assert_eq(MapaEntrada.boton(accion), antes[accion], "Asignación previa de %s" % accion)

# --- I9-A7 ---

func test_conectar_el_mando_actualiza_el_aviso() -> void:
	var conectados := []
	DispositivoEntrada.fuente_mandos = func() -> Array: return conectados
	var juego = _casino()
	var panel = await _configurar_mando(juego)
	assert_string_contains(panel.aviso.text, "No hay ningún mando")
	conectados.append(0)
	DispositivoEntrada.al_cambiar_conexion(0, true)
	assert_false(panel.aviso.text.contains("No hay ningún mando"), "El aviso cambia al conectar")
	conectados.clear()
	DispositivoEntrada.al_cambiar_conexion(0, false)
	assert_string_contains(panel.aviso.text, "No hay ningún mando", "y vuelve al desconectar")

func test_desconectar_el_mando_en_uso_vuelve_a_teclado_y_conserva_las_asignaciones() -> void:
	var conectados := [0]
	DispositivoEntrada.fuente_mandos = func() -> Array: return conectados
	MapaEntrada.asignar(&"lectura_historial", JOY_BUTTON_MISC1)
	var cambios := [0]
	var contar := func() -> void: cambios[0] += 1
	DispositivoEntrada.cambiado.connect(contar)
	_pulsar(_boton(JOY_BUTTON_X))
	assert_eq(DispositivoEntrada.tipo, DispositivoEntrada.Tipo.MANDO)
	assert_eq(Acciones.atajo_texto(&"lectura_historial"), Acciones.glifo_mando(JOY_BUTTON_MISC1))
	cambios[0] = 0
	conectados.clear()
	DispositivoEntrada.al_cambiar_conexion(0, false)
	assert_eq(DispositivoEntrada.tipo, DispositivoEntrada.Tipo.TECLADO, "Sin otra pulsación")
	assert_eq(cambios[0], 1, "Los avisos se actualizan")
	assert_eq(Acciones.atajo_texto(&"lectura_historial"), Acciones.tecla(&"lectura_historial"), "Vuelven las teclas")
	conectados.append(0)
	DispositivoEntrada.al_cambiar_conexion(0, true)
	assert_eq(MapaEntrada.boton(&"lectura_historial"), JOY_BUTTON_MISC1, "La reasignación se conserva al reconectar")
	DispositivoEntrada.cambiado.disconnect(contar)

func test_desconectar_otro_mando_no_cambia_el_dispositivo() -> void:
	var conectados := [0, 1]
	DispositivoEntrada.fuente_mandos = func() -> Array: return conectados
	var evento := _boton(JOY_BUTTON_X)
	evento.device = 0
	_pulsar(evento)
	conectados.erase(1)
	DispositivoEntrada.al_cambiar_conexion(1, false)
	assert_eq(DispositivoEntrada.tipo, DispositivoEntrada.Tipo.MANDO)

# --- I9-V1 ---

func _filas_sin_solape(mapa: MapaMando) -> void:
	for lado in MapaMando.ORDEN:
		var filas: Array = []
		for boton: int in MapaMando.ORDEN[lado]:
			filas.append(mapa._filas[boton])
		for i in range(1, filas.size()):
			var arriba: Control = filas[i - 1]
			var abajo: Control = filas[i]
			assert_lte(arriba.position.y + arriba.size.y, abajo.position.y + 0.5,
				"%s: «%s» no pisa «%s»" % [lado, arriba.name, abajo.name])
		assert_gte(filas[0].position.y, 0.0)
		assert_lte(filas[-1].position.y + filas[-1].size.y, mapa.size.y + 0.5)

func test_los_rotulos_del_mapa_no_se_solapan_al_140() -> void:
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var juego = _casino()
		var panel = await _configurar_mando(juego)
		panel.guia.elegir_contexto("Diálogo")
		panel.elegir(&"lectura_historial")
		await _esperar(3)
		_filas_sin_solape(panel.guia.mapa)
		panel.recibir(MapaEntrada.boton(&"lectura_ocultar"))
		assert_eq(panel.estado, panel.Estado.CONFLICTO)
		await _esperar(3)
		_filas_sin_solape(panel.guia.mapa)
		for fila: Control in panel.guia.mapa._filas.values():
			var funcion: Label = fila.find_child("Funcion", true, false)
			assert_gte(funcion.get_theme_font_size("font_size"), Tipografia.MINIMA, "Nunca por debajo de 16 px")
		panel.cancelar()
		juego.free()

# --- I9-V2 ---

func test_el_foco_acompana_a_la_pestana_elegida_en_controles() -> void:
	for tipo in [DispositivoEntrada.Tipo.TECLADO, DispositivoEntrada.Tipo.MANDO]:
		DispositivoEntrada.tipo = tipo
		DispositivoEntrada.cambiado.emit()
		var juego = _casino()
		juego.entrar("vestibulo")
		juego.pausar()
		juego.menu.abrir("como_jugar")
		juego.menu.abrir("controles")
		await _esperar()
		var guia: GuiaControles = juego.menu._contenido.get_node("GuiaControles")
		assert_eq(_foco(), guia.botones_pestana[0], "Abre con el foco en Exploración")
		for i in [1, 2]:
			guia.elegir_contexto(MapaEntrada.CONTEXTOS[i])
			assert_eq(_foco(), guia.botones_pestana[i], "El anillo acompaña a %s" % MapaEntrada.CONTEXTOS[i])
			assert_true(guia.botones_pestana[i].button_pressed)
		juego.free()
