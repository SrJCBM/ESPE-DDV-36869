extends Control
## Reproduce la cuenta resuelta. Los números de la simulación llegan por la vista pública.

const Piezas := preload("res://mesa/piezas_mesa.gd")

var _secuencia: Tween
var _cartas: GridContainer
var _formula: Label
var _aporte: Label
var _ganancia: ColorRect
var _acumulado: Label
var _estado_meta: Label
var _volver: Button
var _saltar: Button
var _formula_final: String
var _aporte_final: String
var _acumulado_final: String
var _estado_final: String
var _ancho_final: float
var _espacio_consumido := false
var _audio: AudioCasino
var _pasos := 0

func iniciar(cartas: GridContainer, panel: Control, volver: Button, mano: VistaPublicaMesa.Resultado, acumulado: int, reducido: bool, audio: AudioCasino) -> void:
	if reducido or cartas.get_child_count() == 0:
		return
	_cartas = cartas
	_audio = audio
	_formula = panel.get_node("FormulaAporte")
	_aporte = panel.get_node("AporteMano")
	_ganancia = panel.get_node("MedidorMeta/Aporte")
	_acumulado = panel.get_node("AcumuladoMeta")
	_estado_meta = panel.get_node("EstadoMeta")
	_volver = volver
	_formula_final = _formula.text
	_aporte_final = _aporte.text
	_acumulado_final = _acumulado.text
	_estado_final = _estado_meta.text
	_ancho_final = _ganancia.size.x
	_ganancia.size.x = 0.0
	_aporte.text = "…"
	_formula.text = "Suma 0"
	var puntos := int(mano.puntos)
	var meta := int(panel.get_node("MedidorMeta").get_meta("meta"))
	var anterior := maxi(0, acumulado - puntos)
	_acumulado.text = "%s / %s de la meta" % [anterior, meta]
	_estado_meta.text = "Faltan %s puntos" % maxi(0, meta - anterior)
	_volver.size.x = 708
	_saltar = Piezas.boton_texto(get_parent(), "SaltarConteo", Acciones.rotulo("SALTAR CONTEO", Acciones.PEDIR), Rect2(766, 618, 402, 42), terminar, 17)
	Piezas.estilo_modal(_saltar, true)
	_saltar.grab_focus()
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			terminar()
	)

	_secuencia = create_tween()
	_secuencia.tween_interval(0.08)
	var valores: Array = mano.valores
	var paso := minf(0.1, 1.2 / maxi(1, valores.size()))
	var suma := 0
	for i in range(valores.size()):
		suma += int(valores[i])
		var carta := cartas.get_child(i) as Control
		_secuencia.tween_callback(_contar.bind(carta, int(valores[i]), suma))
		_secuencia.tween_interval(paso)
	if not mano.quiebra:
		var multiplicador := 1
		_secuencia.tween_callback(_mostrar_multiplicador.bind(suma, multiplicador))
		var velas := int(mano.velas)
		if velas > 0:
			multiplicador += velas
			_agregar_bono(panel.get_node("FuentesMultiplicador"), "Velas +%s" % velas, suma, multiplicador)
		var corona := int(mano.corona)
		if corona > 0:
			multiplicador += corona
			_agregar_bono(panel.get_node("FuentesMultiplicador"), "Corona +%s" % corona, suma, multiplicador)
		var patrones: Array = mano.patrones
		var bonos: Dictionary = mano.bonos
		for i in range(patrones.size()):
			var patron: String = patrones[i]
			var bono := int(bonos.get(patron, 0))
			multiplicador += bono
			_agregar_bono(panel.get_node("Patron_%s" % i), "%s +%s" % [patron, bono], suma, multiplicador)
	_secuencia.tween_callback(_liquidar)
	_secuencia.tween_property(_ganancia, "size:x", _ancho_final, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_secuencia.parallel().tween_property(_aporte, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_secuencia.tween_callback(terminar)

func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var es_salto: bool = (evento is InputEventKey and evento.keycode == KEY_SPACE) or (evento is InputEventJoypadButton and evento.button_index == JOY_BUTTON_A) or evento.is_action(Acciones.PEDIR) or evento.is_action(Acciones.ACEPTAR)
	if not es_salto:
		return
	if _espacio_consumido:
		_espacio_consumido = evento.is_pressed()
		get_viewport().set_input_as_handled()
	elif _secuencia != null and evento.is_pressed() and not evento.is_echo():
		_espacio_consumido = true
		get_viewport().set_input_as_handled()
		terminar()

func _contar(carta: Control, valor: int, subtotal: int) -> void:
	carta.celebrar(0.0, 9.0, 1.03)
	_formula.text = "Suma %s" % subtotal
	_trayectoria(carta, "+%s" % valor, carta.get_meta("acento_palo", Piezas.ORO))

func _agregar_bono(origen: Control, texto: String, suma: int, multiplicador: int) -> void:
	_secuencia.tween_callback(_mostrar_multiplicador.bind(suma, multiplicador))
	_secuencia.tween_callback(_trayectoria.bind(origen, texto, Piezas.ORO))
	_secuencia.tween_interval(0.13)

func _mostrar_multiplicador(suma: int, multiplicador: int) -> void:
	_formula.text = "%s × %s" % [suma, multiplicador]

func _trayectoria(origen: Control, texto: String, color: Color) -> void:
	if is_instance_valid(_audio):
		_audio.reproducir(&"conteo", 0.88 + minf(_pasos * 0.055, 0.62))
	_pasos += 1
	var a_local := get_global_transform().affine_inverse()
	var inicio := a_local * origen.get_global_rect().get_center() - Vector2(10, 19)
	var destino := a_local * _formula.get_global_rect().get_center() - Vector2(58, 30)
	var numero := Piezas.etiqueta(self, texto, Rect2(inicio, Vector2(196, 30)), 23, color)
	numero.z_index = 30
	numero.theme_type_variation = &"BoldLabel"
	numero.add_theme_color_override("font_shadow_color", Color("081810"))
	numero.add_theme_constant_override("shadow_offset_x", 1)
	numero.add_theme_constant_override("shadow_offset_y", 2)
	var vuelo := numero.create_tween().set_parallel()
	vuelo.tween_property(numero, "position", destino, 0.27).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	vuelo.tween_property(numero, "modulate:a", 0.0, 0.12).set_delay(0.15)
	vuelo.chain().tween_callback(numero.queue_free)

func _mostrar_cuenta_final() -> void:
	_formula.text = _formula_final
	_aporte.text = _aporte_final
	_acumulado.text = _acumulado_final
	_estado_meta.text = _estado_final

func _liquidar() -> void:
	_mostrar_cuenta_final()
	if _ancho_final > 0.0:
		if is_instance_valid(_audio):
			_audio.reproducir(&"liquidar")
		_aporte.pivot_offset = Vector2(0, _aporte.size.y * 0.5)
		_aporte.scale = Vector2(1.10, 1.10)

func terminar() -> void:
	if _secuencia == null:
		return
	_secuencia.kill()
	_secuencia = null
	_mostrar_cuenta_final()
	_aporte.scale = Vector2.ONE
	_ganancia.size.x = _ancho_final
	for carta in _cartas.get_children():
		carta.terminar_celebracion()
	for numero in get_children():
		numero.hide()
		numero.queue_free()
	var recuperar := _saltar.has_focus()
	_saltar.hide()
	_saltar.queue_free()
	_volver.size.x = 1136
	if recuperar and _volver.is_visible_in_tree():
		_volver.grab_focus()
