extends HBoxContainer
## Presenta patrones públicos y resalta las cartas relacionadas.
## Cada indicador muestra el nombre y el bono del patrón y, debajo, su estado breve; al
## enfocarlo, el espacio de detalle explica cómo conseguirlo. Tras resolver, se destacan
## los patrones aplicados.

signal detalle_cambiado(texto: String)
signal patron_solicitado(indice: int)
signal boton_creado(boton: Button)

const Lectura := preload("res://mesa/lectura_mesa.gd")
const Piezas := preload("res://mesa/piezas_mesa.gd")
var _mano: HBoxContainer
var _puede_resaltar: Callable
var _vista := VistaPublicaMesa.new()
## Desde la revisión de pantallas la franja está siempre abierta mientras hay cartas en la mesa.
var abierta := false
var _raton := -1
var _foco := -1
var _animaciones: Array[Tween] = []

func configurar(mano: HBoxContainer, puede_resaltar: Callable) -> void:
	_mano = mano
	_puede_resaltar = puede_resaltar
	position = Vector2(431, 552)
	size = Vector2(680, 43)
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	hide()

func presentar(vista: VistaPublicaMesa) -> void:
	_vista = vista
	var patrones := vista.patrones_visibles
	ocultar_por_seleccion(false)
	for indice in range(patrones.size()):
		var boton: Button = get_child(indice) if indice < get_child_count() else _crear_boton(indice)
		_estilizar(boton, patrones[indice])
		boton.show()
		if boton.has_focus():
			_foco = indice
	for indice in range(patrones.size(), get_child_count()):
		get_child(indice).hide()
	_refrescar()

## Se mantiene visible al elegir una Llave para que la mesa no salte; solo deja de resaltar.
func ocultar_por_seleccion(_ocultar: bool) -> void:
	visible = abierta and not _vista.cartas.is_empty() and not _vista.patrones_visibles.is_empty()

## Si el foco está en uno de los patrones.
func tiene_foco() -> bool:
	return get_children().any(func(boton: Control) -> bool: return boton.has_focus())

func limpiar() -> void:
	_raton = -1
	_foco = -1
	detener_animaciones()
	for carta in _mano.get_children():
		carta.resaltar_patron(false)

## Pulsa brevemente los patrones que acaban de puntuar (I13), respetando movimiento reducido.
func celebrar_aplicados(reducido: bool) -> void:
	detener_animaciones()
	if reducido or not is_inside_tree():
		return
	var orden := 0
	for hijo in get_children():
		if not (hijo is Button) or not hijo.visible or not hijo.get_meta("aplicado", false):
			continue
		var boton := hijo as Button
		boton.pivot_offset = boton.size * 0.5
		var t := create_tween()
		if orden > 0:
			t.tween_interval(orden * 0.06)
		t.tween_property(boton, "scale", Vector2.ONE * 1.08, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(boton, "modulate", Color(1.18, 1.12, 0.94), 0.11)
		t.tween_property(boton, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(boton, "modulate", Color.WHITE, 0.18)
		_animaciones.append(t)
		orden += 1

func detener_animaciones() -> void:
	for t in _animaciones:
		if t != null and t.is_valid():
			t.kill()
	_animaciones.clear()
	for hijo in get_children():
		if hijo is Control:
			hijo.scale = Vector2.ONE
			hijo.modulate = Color.WHITE

func _crear_boton(indice: int) -> Button:
	var boton := Button.new()
	# 5 × 131 + 4 × 6 = 679: los cinco caben en los 680 de la franja.
	boton.custom_minimum_size = Vector2(131, 50)
	boton.add_theme_font_size_override("font_size", Tipografia.MINIMA)
	boton.clip_text = true
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.pressed.connect(patron_solicitado.emit.bind(indice))
	boton.mouse_entered.connect(_senalar.bind(indice, true, true))
	boton.mouse_exited.connect(_senalar.bind(indice, false, true))
	boton.focus_entered.connect(_senalar.bind(indice, true, false))
	boton.focus_exited.connect(_senalar.bind(indice, false, false))
	var puntos := Control.new()
	puntos.name = "PuntosProgreso"
	puntos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boton.add_child(puntos)
	puntos.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	puntos.draw.connect(func() -> void:
		var total := int(puntos.get_meta("total", 0))
		var llenos := int(puntos.get_meta("llenos", 0))
		for i in range(total):
			var x := (puntos.size.x - (total - 1) * 7) * 0.5 + i * 7
			puntos.draw_circle(Vector2(x, -5.5), 1.8, Piezas.ORO if i < llenos else Color("5f7568"), true, -1, true)
	)
	add_child(boton)
	boton_creado.emit(boton)
	return boton

func _estilizar(boton: Button, datos: VistaPublicaMesa.Patron) -> void:
	boton.text = "%s +%s\n%s" % [datos.nombre, datos.bono, Lectura.progreso(datos)]
	boton.tooltip_text = "%s +%s: %s. %s" % [datos.nombre, datos.bono, datos.detalle, datos.explicacion]
	if datos.condicionado:
		boton.tooltip_text += " Bono condicionado a no quebrar."
	var aplicado := _aplicado(datos.nombre)
	var color := Piezas.MUTED
	if aplicado or (datos.estado == "activo" and not datos.condicionado and _vista.fase == "decision"):
		color = Piezas.ORO
	elif datos.estado == "pendiente" or datos.condicionado:
		color = Piezas.MARFIL
	boton.add_theme_color_override("font_color", color)
	boton.add_theme_color_override("font_focus_color", color)
	var pasos := Lectura.progreso(datos).get_slice(" ", 0)
	var progreso := pasos.split("/")
	var puntos: Control = boton.get_node("PuntosProgreso")
	puntos.set_meta("total", clampi(int(progreso[1]), 0, 5) if progreso.size() == 2 else 0)
	puntos.set_meta("llenos", int(progreso[0]) if progreso.size() == 2 else 0)
	puntos.queue_redraw()
	var cerca: bool = datos.estado == "progreso" and (
		datos.detalle == "Faltan 1" or (progreso.size() == 2 and int(progreso[1]) - int(progreso[0]) == 1))
	var logrado: bool = aplicado or (datos.estado == "activo" and _vista.fase == "decision")
	var estilo := StyleBoxFlat.new()
	estilo.set_corner_radius_all(18)
	estilo.content_margin_top = 1
	estilo.content_margin_bottom = 9 if int(puntos.get_meta("total", 0)) > 0 else 2
	estilo.bg_color = Color("50412b") if logrado else (Color("263b2e") if cerca else Color("152a22"))
	estilo.border_color = Piezas.ORO if logrado or cerca else Color("4b624f")
	estilo.set_border_width_all(1)
	estilo.border_width_bottom = 3 if logrado else 1
	var foco := estilo.duplicate() as StyleBoxFlat
	foco.bg_color = Color.TRANSPARENT
	foco.set_border_width_all(2)
	foco.border_color = Piezas.MARFIL
	boton.add_theme_stylebox_override("focus", foco)
	boton.set_meta("aplicado", aplicado)
	boton.add_theme_stylebox_override("normal", estilo)
	var hover := estilo.duplicate() as StyleBoxFlat
	hover.bg_color = Color("172d23")
	hover.border_color = Piezas.ORO
	hover.border_width_bottom = 2
	boton.add_theme_stylebox_override("hover", hover)
	boton.add_theme_stylebox_override("pressed", hover)

## Tras resolver una mano válida, los patrones que puntuaron quedan destacados.
func _aplicado(nombre: String) -> bool:
	if _vista.fase == "decision":
		return false
	var mano := _vista.ultima_mano
	return mano != null and not mano.quiebra and mano.patrones.has(nombre)

func _senalar(indice: int, entra: bool, raton: bool) -> void:
	if entra and not _puede_resaltar.call():
		return
	if raton:
		if entra: _raton = indice
		elif _raton == indice: _raton = -1
	else:
		if entra: _foco = indice
		elif _foco == indice: _foco = -1
	_refrescar()

func _refrescar() -> void:
	var indice := _raton if _raton >= 0 else _foco
	if not _puede_resaltar.call():
		indice = -1
	var detalle: Dictionary = Lectura.patron(_vista, indice)
	for i in range(_mano.get_child_count()):
		var resaltar: bool = detalle.indices.has(i)
		_mano.get_child(i).resaltar_patron(resaltar, indice >= 0 and not resaltar)
	var texto: String = detalle.texto
	var filas := _vista.patrones_visibles
	if indice >= 0 and indice < filas.size() and not texto.is_empty():
		# Nombre y bono en el único espacio de detalle; el indicador solo lleva símbolo y estado.
		texto = "+%s · %s · %s" % [filas[indice].bono, texto, Lectura.progreso(filas[indice])]
	detalle_cambiado.emit(texto)
