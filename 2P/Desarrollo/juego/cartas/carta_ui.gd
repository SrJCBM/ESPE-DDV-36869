extends Button
## La carta solo recibe datos de presentación. Nunca consulta el dominio.

signal ampliacion_solicitada(carta: Dictionary)

const ARTE := {
	Palos.VELAS: preload("res://cartas/arte/carta-velas-grabado.png"),
	Palos.LLAVES: preload("res://cartas/arte/carta-llaves-grabado.png"),
	Palos.RELOJES: preload("res://cartas/arte/carta-relojes-grabado.png"),
	Palos.MASCARAS: preload("res://cartas/arte/carta-mascaras-grabado.png"),
}
const DURACION_SACUDIDA := 0.42
const ACENTOS := {
	Palos.VELAS: Color("f5a666"), Palos.RELOJES: Color("91d6db"),
	Palos.LLAVES: Color("e7c975"), Palos.MASCARAS: Color("d1a0bc"),
}
static var _tinta_arte: ShaderMaterial
static var _tinta_velas: ShaderMaterial
const NOMBRES := {Palos.VELAS: "VELAS", Palos.LLAVES: "LLAVES", Palos.RELOJES: "RELOJES", Palos.MASCARAS: "MÁSCARAS"}
var _vista: Dictionary = {}
var _valor: Label
var _palo: Label
var _efecto: Label
var _arte: TextureRect
var _visual: Control
var _animacion: Tween
var _animando_jugada := false
var _movimiento_reducido := false
var _devolucion_disponible := false
var _seleccionada := false
var _patron_resaltado := false
var _marco: Panel
var _fondo: StyleBoxFlat
var _filigrana: Control
var _segunda_esquina: Label
var _insignia: Label

func _ready() -> void:
	clip_contents = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_visual = Control.new()
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("172d23")
	fondo.set_border_width_all(1)
	fondo.border_color = Color("d5b578")
	fondo.set_corner_radius_all(7)
	fondo.shadow_color = Color(0, 0, 0, 0.46)
	fondo.shadow_size = 5
	fondo.shadow_offset = Vector2(0, 3)
	var marco := Panel.new()
	_marco = marco
	_fondo = fondo
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_theme_stylebox_override("panel", fondo)
	_visual.add_child(marco)
	_filigrana = Control.new()
	_filigrana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filigrana.draw.connect(_dibujar_filigrana)
	_visual.add_child(_filigrana)
	for estado in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	_arte = TextureRect.new()
	_arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_arte)
	_valor = _etiqueta(34, Color("f1e4c9"))
	_valor.theme_type_variation = &"DisplayLabel"
	_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_segunda_esquina = _etiqueta(21, Color("f1e4c9"))
	_segunda_esquina.theme_type_variation = &"BoldLabel"
	var placa_indice := StyleBoxFlat.new()
	placa_indice.bg_color = Color("0b1b15")
	placa_indice.set_corner_radius_all(4)
	_segunda_esquina.add_theme_stylebox_override("normal", placa_indice)
	_insignia = _etiqueta(16, Color("f6e8cd"))
	var placa := StyleBoxFlat.new()
	placa.bg_color = Color("11241d")
	placa.border_color = Color("a98b56")
	placa.set_border_width_all(1)
	placa.set_corner_radius_all(7)
	_insignia.add_theme_stylebox_override("normal", placa)
	_palo = _etiqueta(14, Color("d5b578"))
	_efecto = _etiqueta(13, Color("b9c4a8"))
	resized.connect(_colocar)
	pressed.connect(func() -> void: ampliacion_solicitada.emit(_vista.duplicate(true)))
	button_down.connect(func() -> void: _marco.self_modulate = Color(1.4, 1.3, 1.15))
	button_up.connect(func() -> void: _marco.self_modulate = Color.WHITE)
	mouse_entered.connect(_actualizar_enfasis)
	mouse_exited.connect(_actualizar_enfasis)
	focus_entered.connect(_actualizar_enfasis)
	focus_exited.connect(_actualizar_enfasis)
	_colocar()
	_actualizar()

func presentar(carta: Dictionary) -> void:
	# Whitelist: los datos de una Máscara se eliminan antes de almacenarlos.
	var oculta: bool = bool(carta.get("oculta", false))
	var revelar: bool = bool(_vista.get("oculta", false)) and not oculta
	_vista = {"palo": str(carta.get("palo", Palos.MASCARAS)), "oculta": oculta,
		"valor": null if oculta else carta.get("valor"),
		"valor_efectivo": null if oculta else carta.get("valor_efectivo"),
		"rasgo": "" if oculta else str(carta.get("rasgo", "")), "nota": str(carta.get("nota", ""))}
	if is_node_ready():
		_actualizar()
		if revelar and not _movimiento_reducido:
			# Volteo: la carta se cierra de canto y se abre con un leve rebote y pulso de luz al mostrar su valor.
			_cancelar_animacion()
			_visual.scale = Vector2(0.08, 1.06)
			_visual.modulate = Color(1.24, 1.18, 0.96)
			_animacion = create_tween().set_parallel(true)
			_animacion.tween_property(_visual, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_animacion.tween_property(_visual, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _etiqueta(tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.clip_text = true
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(etiqueta)
	return etiqueta

func _colocar() -> void:
	if not is_instance_valid(_arte):
		return
	_visual.size = size
	_visual.pivot_offset = size * 0.5
	var compacta := size.x < 100
	var margen := 7.0 if compacta else 11.0
	var cabecera := 27.0 if compacta else 40.0
	var hueco := 0.0 if compacta else 41.0
	var tamano_valor := 24 if compacta else 34
	_valor.add_theme_font_size_override("font_size", tamano_valor)
	_palo.add_theme_font_size_override("font_size", 12 if compacta else 15)
	var alto_palo := maxf(17.0 if compacta else 20.0, _palo.get_minimum_size().y)
	var pie := 29.0 if compacta else 34.0 + alto_palo
	_efecto.add_theme_font_size_override("font_size", 10 if compacta else 14)
	_arte.position = Vector2(margen, cabecera)
	_arte.size = Vector2(size.x - margen * 2, maxf(1, size.y - cabecera - pie))
	_valor.position = Vector2(margen, 3)
	var ancho_valor := ceilf(_valor.get_theme_font("font").get_string_size("10", HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_valor).x) + 2.0
	_valor.size = Vector2(minf(ancho_valor, size.x - 2.0 * margen), cabecera)
	_segunda_esquina.position = Vector2(size.x - 39, size.y - 32)
	_segunda_esquina.size = Vector2(32, 25)
	_segunda_esquina.visible = not compacta
	_palo.position = Vector2(4, size.y - pie)
	_palo.size = Vector2(size.x - 8, alto_palo)
	_efecto.position = Vector2(4, size.y - 16 if compacta else size.y - 27)
	_efecto.size = Vector2(size.x - 8 - hueco, 14 if compacta else 18)
	_filigrana.size = size
	_filigrana.queue_redraw()
	_actualizar_insignia()

func _dibujar_filigrana() -> void:
	var borde := _fondo.border_color
	var interior := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	_filigrana.draw_rect(interior, Color(borde, 0.32), false)
	# Muescas del reloj de la Casa. Solo cuentan el valor impreso ya revelado.
	if size.x >= 145 and size.y >= 205 and _vista.get("valor") != null and not _vista.get("oculta", false):
		var n := clampi(int(_vista.valor), 1, 10)
		var centro := Vector2(size.x * 0.5, size.y * 0.47)
		var radio := size.x * 0.411
		for lado in [-1, 1]:
			var base := PI if lado < 0 else 0.0
			_filigrana.draw_arc(centro,radio,base-0.71,base+0.71,40,Color(borde,0.38),1.0,true)
			for j in n:
				var eje := Vector2.from_angle(base + (float(j) - (n - 1) * 0.5) * 0.135)
				var tangente := eje.orthogonal()
				var punta := centro + eje * radio
				_filigrana.draw_colored_polygon(PackedVector2Array([punta + eje*5, punta+tangente*2.5, punta-eje*5, punta-tangente*2.5]),Color(borde,0.86))
	for i in range(1, 32):
		var x := 7.0 + fposmod(i * 17.9, maxf(size.x - 15, 1))
		var y := 9.0 + fposmod(i * 23.3, maxf(size.y - 19, 1))
		_filigrana.draw_line(Vector2(x, y), Vector2(x + 4, y + 0.6), Color(borde, 0.14), 1)
	for esquina in [Vector2(6, 6), Vector2(size.x - 6, 6), Vector2(6, size.y - 6), size - Vector2(6, 6)]:
		if _segunda_esquina.visible and esquina == size - Vector2(6, 6):
			continue
		var direccion := Vector2(1 if esquina.x < size.x * 0.5 else -1, 1 if esquina.y < size.y * 0.5 else -1)
		_filigrana.draw_arc(esquina + direccion * 3, 3, 0, TAU, 12, Color(borde, 0.72), 1, true)

static func _material_arte(es_vela: bool) -> ShaderMaterial:
	if _tinta_arte == null:
		var shader := Shader.new()
		shader.code = """shader_type canvas_item;
uniform bool fundir_vela = false;

void fragment() {
	vec4 tinta = texture(TEXTURE, UV);
	float luz = max(max(tinta.r, tinta.g), tinta.b);
	float opacidad = mix(0.12, 1.0, smoothstep(0.035, 0.25, luz));
	if (fundir_vela) {
		float borde = smoothstep(0.63, 1.0, length((UV - vec2(0.5)) * 2.0));
		float brillo = smoothstep(0.28, 0.65, luz);
		opacidad = smoothstep(0.08, 0.38, luz) * mix(1.0 - borde, 1.0, brillo);
	}
	COLOR.a *= opacidad;
}"""
		_tinta_arte = ShaderMaterial.new()
		_tinta_arte.shader = shader
		_tinta_velas = ShaderMaterial.new()
		_tinta_velas.shader = shader
		_tinta_velas.set_shader_parameter("fundir_vela", true)
	return _tinta_velas if es_vela else _tinta_arte

func _actualizar_insignia() -> void:
	var delta := 0
	if _vista.get("valor_efectivo") != null and _vista.get("valor") != null:
		delta = int(_vista.valor_efectivo) - int(_vista.valor)
	var insignia := ""
	if _vista.get("oculta", false):
		insignia = "1–10"
	elif delta != 0 and str(_vista.get("nota", "")).is_empty():
		insignia = "%+d" % delta
	_insignia.text = insignia
	_insignia.visible = not insignia.is_empty() and not _devolucion_disponible
	var placa := _insignia.get_theme_stylebox("normal") as StyleBoxFlat
	if placa != null:
		var palo_actual := str(_vista.get("palo", Palos.MASCARAS))
		placa.border_color = Color("e7c975") if _vista.get("oculta", false) else ACENTOS.get(palo_actual, Color("a98b56"))
		placa.bg_color = Color("0d1f18")
	_insignia.add_theme_color_override("font_color", Color("fff4dc"))
	var margen := 7.0 if size.x < 100 else 11.0
	_insignia.add_theme_font_size_override("font_size", 12 if size.x < 100 else 16)
	var ancho := ceilf(_insignia.get_theme_font("font").get_string_size(insignia,
		HORIZONTAL_ALIGNMENT_LEFT, -1, _insignia.get_theme_font_size("font_size")).x) + 10.0
	var junto_al_valor := size.x - margen - ancho >= _valor.position.x + _valor.size.x + 4.0
	if junto_al_valor:
		_insignia.position = Vector2(size.x - margen - ancho, 6)
	else:
		_insignia.position = Vector2(size.x - margen - ancho, _valor.position.y + _valor.size.y + 4.0)
	_insignia.size = Vector2(ancho, 20 if size.x < 100 else 23)
	# Reservar el alto real de la placa cuando pasa a la segunda línea.
	var inicio := 27.0 if size.x < 100 else 40.0
	if _insignia.visible:
		inicio = maxf(inicio, _insignia.get_rect().end.y + 1.0)
	_arte.position.y = inicio
	_arte.size.y = maxf(1.0, _palo.position.y - inicio)
	_efecto.visible = not (_insignia.visible and (size.x < 130 or not junto_al_valor))

func _actualizar() -> void:
	var palo: String = _vista.get("palo", Palos.MASCARAS)
	var oculta: bool = _vista.get("oculta", false)
	_arte.texture = ARTE.get(palo, ARTE[Palos.MASCARAS])
	_arte.material = _material_arte(palo == Palos.VELAS)
	_valor.text = "?" if oculta else str(_vista.get("valor", "—"))
	_palo.text = NOMBRES.get(palo, palo.to_upper())
	_segunda_esquina.text = _valor.text
	establecer_acento(ACENTOS.get(palo, ACENTOS[Palos.MASCARAS]))
	if oculta:
		_efecto.text = "OCULTA · 1–10"
	else:
		var efectivo: Variant = _vista.get("valor_efectivo")
		_efecto.text = "Cuenta como %s" % str(efectivo) if efectivo != null and efectivo != _vista.get("valor") else ""
		if _vista.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE:
			_efecto.text = "RACHA ×2"
	if not str(_vista.get("nota", "")).is_empty():
		_efecto.text = str(_vista.nota)
	if _devolucion_disponible:
		_efecto.text = "LLAVE ELEGIDA" if _seleccionada else Acciones.rotulo("Cambiar", Acciones.DEVOLVER_LLAVE)
	var color_efecto := Color("f6e8cd") if (_devolucion_disponible or _vista.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE) else (Color("e8dfc8") if not _efecto.text.is_empty() else Color("c4d0b6"))
	_efecto.add_theme_color_override("font_color", color_efecto)
	_actualizar_insignia()
	tooltip_text = "%s. %s. %s. Activar para ampliar." % [NOMBRES.get(palo, palo), "Valor oculto" if oculta else "Valor %s" % _valor.text, _efecto.text]
	if oculta:
		tooltip_text = "%s. Valor oculto entre 1 y 10; se revela al plantarse. Activar para ampliar." % NOMBRES.get(palo, palo)
	elif _devolucion_disponible:
		tooltip_text = "Llave %s elegible. Activar para elegir; confirmar o cancelar en la mesa. No se devuelve hasta confirmar." % _valor.text
	# Quien muestra la carta fuera de la mesa (p. ej. la recompensa) puede dar su propia ayuda.
	if has_meta("ayuda") and not oculta:
		tooltip_text = str(get_meta("ayuda"))
	for propiedad in get_property_list():
		if propiedad.name == "accessibility_name":
			set("accessibility_name", tooltip_text)

func establecer_devolucion_disponible(disponible: bool) -> void:
	_devolucion_disponible = disponible
	if is_node_ready(): _actualizar()

func establecer_seleccionada(seleccionada: bool) -> void:
	_seleccionada = seleccionada
	_actualizar_borde()
	_actualizar()
	_actualizar_enfasis()

func establecer_acento(color: Color) -> void:
	_fondo.border_color = color
	_fondo.bg_color = Color("13241e").lerp(color, 0.13)
	_palo.add_theme_color_override("font_color", color)
	_filigrana.queue_redraw()
	_actualizar_borde()

func resaltar_patron(resaltar: bool, atenuar: bool = false) -> void:
	_patron_resaltado = resaltar
	set_meta("patron_resaltado", resaltar)
	# Solo baja el arte de las otras cartas: los valores siguen legibles.
	_arte.modulate.a = 0.45 if atenuar and not _seleccionada else 1.0
	_actualizar_borde()

func _actualizar_borde() -> void:
	var activo := has_focus() or is_hovered() or _seleccionada
	var borde := _fondo.duplicate() as StyleBoxFlat
	borde.border_color = Color("f1e4c9") if _seleccionada else _fondo.border_color
	borde.set_border_width_all(3 if _seleccionada else (2 if (_patron_resaltado or activo) else 1))
	borde.shadow_size = 9 if activo else 5
	borde.shadow_offset = Vector2(0, 6) if activo else Vector2(0, 3)
	_marco.add_theme_stylebox_override("panel", borde)

func establecer_movimiento_reducido(reducido: bool) -> void:
	_movimiento_reducido = reducido
	if reducido and is_instance_valid(_visual):
		_cancelar_animacion()

func _cancelar_animacion(restablecer := true) -> void:
	if _animacion != null and _animacion.is_valid():
		_animacion.kill()
	_animando_jugada = false
	if restablecer:
		_visual.position = Vector2.ZERO
		_visual.scale = Vector2.ONE
		_visual.rotation = 0.0
		_visual.modulate = Color.WHITE

func animar_entrada(retraso: float = 0.0) -> void:
	if _movimiento_reducido:
		return
	_cancelar_animacion()
	_visual.position.y = 18.0
	_visual.scale = Vector2(0.94, 0.94)
	_visual.rotation = deg_to_rad(-2.0)
	_visual.modulate.a = 0.4
	_animacion = create_tween().set_parallel(true)
	_animacion.tween_property(_visual, "position:y", 0.0, 0.24).set_delay(retraso).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animacion.tween_property(_visual, "scale", Vector2.ONE, 0.24).set_delay(retraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_animacion.tween_property(_visual, "rotation", 0.0, 0.22).set_delay(retraso).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animacion.tween_property(_visual, "modulate:a", 1.0, 0.20).set_delay(retraso)

func _actualizar_enfasis() -> void:
	var activo := has_focus() or is_hovered() or _seleccionada
	z_index = 1 if activo else 0
	if is_instance_valid(_marco):
		_actualizar_borde()
	if _animando_jugada:
		return
	if _movimiento_reducido or not is_inside_tree():
		_cancelar_animacion()
		return
	_cancelar_animacion(false)
	if not activo and is_zero_approx(_visual.position.y) and _visual.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(_visual.modulate.a, 1.0):
		return
	_animacion = create_tween().set_parallel(true)
	_animacion.tween_property(_visual, "position:y", -5.0 if activo else 0.0, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animacion.tween_property(_visual, "scale", Vector2.ONE * (1.018 if activo else 1.0), 0.13)
	_animacion.tween_property(_visual, "modulate:a", 1.0, 0.13)

## Quiebra: sacudida breve que decae con trauma². Solo mueve el dibujo, nunca el botón ni su foco.
func sacudir(intensidad: float = 0.8) -> void:
	if _movimiento_reducido or not is_instance_valid(_visual):
		return
	_cancelar_animacion()
	_animando_jugada = true
	_animacion = create_tween()
	_animacion.tween_method(_aplicar_sacudida.bind(intensidad, randf() * TAU), 1.0, 0.0, DURACION_SACUDIDA)
	_animacion.tween_callback(_volver_a_reposo)

func _aplicar_sacudida(trauma: float, intensidad: float, fase: float) -> void:
	var fuerza := trauma * trauma * intensidad
	# Senos a ritmos distintos: un temblor suave en lugar de ruido aleatorio cada frame.
	var t := (1.0 - trauma) * DURACION_SACUDIDA * 30.0
	_visual.position = Vector2(10.0 * fuerza * sin(t * 1.7 + fase), 3.0 * fuerza * sin(t * 2.3))
	_visual.rotation = 0.035 * fuerza * sin(t * 1.1 + fase)
	# Un solo tinte cálido que se desvanece: sin destellos repetidos.
	_visual.modulate = Color(1.0, 1.0 - 0.28 * trauma, 1.0 - 0.32 * trauma)

## Punto exacto: la carta salta y se asienta con rebote.
func celebrar(retraso: float = 0.0, altura: float = 16.0, factor: float = 1.06) -> void:
	if _movimiento_reducido or not is_instance_valid(_visual):
		return
	_cancelar_animacion()
	_animando_jugada = true
	_animacion = create_tween()
	if retraso > 0.0:
		_animacion.tween_interval(retraso)
	_animacion.tween_property(_visual, "position:y", -altura, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_animacion.parallel().tween_property(_visual, "scale", Vector2.ONE * factor, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_animacion.parallel().tween_property(_visual, "modulate", Color(1.16, 1.12, 0.94), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_animacion.tween_property(_visual, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_animacion.parallel().tween_property(_visual, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_animacion.parallel().tween_property(_visual, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_animacion.tween_callback(_volver_a_reposo)

func terminar_celebracion() -> void:
	if _animando_jugada:
		_cancelar_animacion()
		_actualizar_enfasis()

func _volver_a_reposo() -> void:
	_visual.position = Vector2.ZERO
	_visual.scale = Vector2.ONE
	_visual.rotation = 0.0
	_visual.modulate = Color.WHITE
	_animando_jugada = false
	_animacion = null
	_actualizar_enfasis()
