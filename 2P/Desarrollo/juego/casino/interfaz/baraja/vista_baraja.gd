extends Control
## «Ver baraja» (I5). Consulta de solo lectura de la baraja del intento: el total, un resumen
## por palo y por valor, y las cartas en una fila por palo, ordenadas por valor. Señala las
## cartas ganadas, las ajustadas, la Vela de Racha ×2 y las retiradas en la tienda.
##
## Recibe datos ya filtrados por el casino: nunca ve el orden del mazo y, durante una mano,
## las Máscaras llegan boca abajo. Se abre desde el inventario en exploración o en la pausa;
## Esc, Enter o «Volver» la cierran y el casino devuelve el foco a donde estaba.

signal cerrada

const Libro := preload("res://casino/interfaz/libro.gd")
const Carta := preload("res://cartas/carta.tscn")
const ARTE := preload("res://cartas/carta_ui.gd").ARTE
const BASE := Vector2(1440, 810)
const MARCO := Rect2(60, 50, 1320, 710)
const FILAS := Rect2(520, 153, 810, 520) ## Zona de las cuatro filas de cartas.
const CARTA := Vector2(96, 102)
const ALTO_FILA := 130.0
const MARGEN_FOCO := 4
const MUTED := Color("b9ad91")
const VERDE := Color("9fc7a2")

var lienzo := Control.new()
var titulo: Label
var total: Label
var resumen: VBoxContainer
var valores: VBoxContainer
var detalle: Label
var _tiras: Array[ScrollContainer] = []
var filas: Array[HBoxContainer] = []
var boton_volver: Button
var cartas: Array[Button] = []
var audio: AudioCasino
var _ultimos: Dictionary = {}

func _ready() -> void:
	name = "VistaBaraja"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sombra := ColorRect.new()
	sombra.color = Color(0.01, 0.03, 0.02, 0.78)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sombra)
	lienzo.size = BASE
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lienzo)
	var panel := Panel.new()
	panel.position = MARCO.position
	panel.size = MARCO.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Libro.panel_casa(Color(0.06, 0.145, 0.12, 0.98), Libro.ORO, 2))
	lienzo.add_child(panel)
	Libro.decorar_marco(panel)
	# Pestaña sobre el lomo del álbum.
	var pestana := Panel.new()
	pestana.position = Vector2(560, 28)
	pestana.size = Vector2(320, 56)
	pestana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lomo := Libro.panel_casa(Color("19392f"), Libro.ORO)
	lomo.shadow_size = 8
	lomo.shadow_offset = Vector2(0, 4)
	pestana.add_theme_stylebox_override("panel", lomo)
	lienzo.add_child(pestana)
	titulo = Libro.rotulo("Tu baraja", 32, Libro.PAPEL, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = pestana.position + Vector2(0, 6)
	titulo.size = Vector2(pestana.size.x, 44)
	lienzo.add_child(titulo)
	# Columna izquierda: total y resumen por palo, ganadas, ajustes y retiros.
	var caja := Panel.new()
	caja.position = Vector2(90, 110)
	caja.size = Vector2(310, 560)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hueco := Libro.caja(Color("0b1c17"), Color("645c44"))
	hueco.set_corner_radius_all(3)
	caja.add_theme_stylebox_override("panel", hueco)
	lienzo.add_child(caja)
	total = Libro.rotulo("", 30, Libro.PAPEL, true)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.position = caja.position + Vector2(10, 12)
	total.size = Vector2(caja.size.x - 20, 40)
	lienzo.add_child(total)
	resumen = VBoxContainer.new()
	resumen.position = caja.position + Vector2(22, 66)
	resumen.size = Vector2(caja.size.x - 44, caja.size.y - 80)
	resumen.add_theme_constant_override("separation", 6)
	lienzo.add_child(resumen)
	detalle = Libro.rotulo("", 16, Libro.PAPEL)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detalle.position = caja.position + Vector2(22, 427)
	detalle.size = Vector2(266, 112)
	detalle.add_theme_font_size_override("font_size", mini(Tipografia.lectura(16), 19))
	lienzo.add_child(detalle)
	# Columna de valores: cuántas cartas hay de cada valor impreso.
	valores = VBoxContainer.new()
	valores.position = Vector2(420, 112)
	valores.size = Vector2(80, 556)
	valores.add_theme_constant_override("separation", 1)
	lienzo.add_child(valores)
	var fondo_filas := Panel.new()
	fondo_filas.position = FILAS.position - Vector2(12, 43)
	fondo_filas.size = Vector2(FILAS.size.x + 30, 560)
	fondo_filas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo_filas.add_theme_stylebox_override("panel", hueco)
	lienzo.add_child(fondo_filas)
	for indice in Palos.TODOS.size():
		var posicion := FILAS.position + Vector2(0, indice * ALTO_FILA)
		var nombre_palo := Libro.rotulo(Palos.NOMBRES[Palos.TODOS[indice]].to_upper(), mini(19, Tipografia.lectura(15)), Libro.ORO)
		nombre_palo.position = posicion - Vector2(0, 23)
		lienzo.add_child(nombre_palo)
		# O-2: la tira deja 4 px alrededor de las cartas para que el anillo de foco (3 px fuera
		# de la carta) no se recorte en la primera de cada fila.
		var tira := ScrollContainer.new()
		tira.position = posicion - Vector2(MARGEN_FOCO, MARGEN_FOCO)
		tira.size = Vector2(FILAS.size.x + MARGEN_FOCO * 2, CARTA.y + 5 + MARGEN_FOCO * 2)
		tira.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		tira.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tira.follow_focus = true
		lienzo.add_child(tira)
		_tiras.append(tira)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		fila.theme = preload("res://temas/mesa.tres")
		var margen := MarginContainer.new()
		for lado in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			margen.add_theme_constant_override(lado, MARGEN_FOCO)
		tira.add_child(margen)
		margen.add_child(fila)
		filas.append(fila)
	boton_volver = Button.new()
	boton_volver.text = "Volver"
	# UI-06: cierre acotado y centrado, no una barra de todo el ancho.
	boton_volver.position = Vector2((BASE.x - 320) * 0.5, 688)
	boton_volver.size = Vector2(320, 50)
	boton_volver.add_theme_font_override("font", Libro.SANS)
	boton_volver.add_theme_font_size_override("font_size", 20)
	boton_volver.add_theme_color_override("font_color", Libro.PAPEL)
	Libro.estilizar_boton(boton_volver)
	boton_volver.pressed.connect(cerrar)
	if audio != null:
		audio.vincular_boton(boton_volver)
	lienzo.add_child(boton_volver)
	resized.connect(_adaptar)
	_adaptar()
	hide()

func _adaptar() -> void:
	var escala := minf(size.x / BASE.x, size.y / BASE.y)
	lienzo.scale = Vector2.ONE * escala
	lienzo.position = (size - BASE * escala) * 0.5

## datos: {"cartas": [{palo, valor, valor_efectivo, oculta, rasgo, nota, ganada, ajuste}],
## "retiradas": [{palo, valor}], "en_mano": bool}.
func presentar(datos: Dictionary) -> void:
	_ultimos = datos
	var lista: Array = datos.get("cartas", [])
	var retiradas: Array = datos.get("retiradas", [])
	total.text = "%s cartas" % lista.size()
	detalle.text = "Elige una carta para ver su detalle."
	_limpiar(resumen)
	_limpiar(valores)
	for carta in cartas:
		carta.get_parent().remove_child(carta)
		carta.queue_free()
	cartas.clear()
	var por_palo := {}
	var por_valor := {}
	var ganadas := 0
	var ajustadas := 0
	var ocultas := 0
	var dobles := 0
	for palo in Palos.TODOS: por_palo[palo] = []
	for datos_carta: Dictionary in lista:
		por_palo[datos_carta.palo].append(datos_carta)
		if datos_carta.get("oculta", false): ocultas += 1
		else: por_valor[int(datos_carta.valor)] = int(por_valor.get(int(datos_carta.valor), 0)) + 1
		if datos_carta.get("ganada", false): ganadas += 1
		if int(datos_carta.get("ajuste", 0)) != 0: ajustadas += 1
		if datos_carta.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE: dobles += 1
	for palo: String in Palos.TODOS:
		resumen.add_child(_fila_palo(palo, por_palo[palo].size()))
	resumen.add_child(_separador())
	resumen.add_child(_metrica("◆", "Ganadas como recompensa", ganadas, VERDE))
	resumen.add_child(_metrica("±", "Con el valor ajustado", ajustadas, Libro.ORO))
	resumen.add_child(_metrica("×2", "Velas de Racha doble", dobles, Libro.ORO))
	var rotulo_retiros := _metrica("−", "Retiradas en la tienda", retiradas.size(), MUTED)
	var nombres := PackedStringArray()
	for retirada: Dictionary in retiradas:
		nombres.append("%s de %s" % [retirada.valor, Palos.NOMBRES.get(retirada.palo, "")])
	rotulo_retiros.tooltip_text = ", ".join(nombres)
	rotulo_retiros.mouse_filter = Control.MOUSE_FILTER_PASS
	if not nombres.is_empty():
		rotulo_retiros.focus_mode = Control.FOCUS_ALL
		var retiradas_visibles := func() -> void:
			detalle.text = "Retiradas · " + ", ".join(nombres)
		rotulo_retiros.focus_entered.connect(retiradas_visibles)
		rotulo_retiros.mouse_entered.connect(retiradas_visibles)
	resumen.add_child(rotulo_retiros)
	if datos.get("en_mano", false):
		resumen.add_child(_separador())
		resumen.add_child(_linea("Las Máscaras quedan boca abajo durante la mano.", MUTED))
	var maximo := maxi(1, ocultas)
	for cantidad: int in por_valor.values():
		maximo = maxi(maximo, cantidad)
	for valor in range(10, 0, -1):
		valores.add_child(_cuenta(str(valor), int(por_valor.get(valor, 0)), maximo))
	if ocultas:
		valores.add_child(_cuenta("?", ocultas, maximo))
	for indice in Palos.TODOS.size():
		_tiras[indice].set_deferred("scroll_horizontal", 0)
		_llenar_fila(filas[indice], por_palo[Palos.TODOS[indice]])

func abrir(datos: Dictionary) -> void:
	presentar(datos)
	show()
	boton_volver.grab_focus()

func cerrar() -> void:
	if not visible:
		return
	hide()
	cerrada.emit()

## Se desplaza con el foco cuando la baraja gana más cartas de las que caben en la fila.
func _llenar_fila(fila: HBoxContainer, lista: Array) -> void:
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.get("oculta", false) != b.get("oculta", false): return b.get("oculta", false)
		if a.get("oculta", false): return false
		return int(a.valor) < int(b.valor))
	for datos_carta: Dictionary in lista:
		var carta := Carta.instantiate() as Button
		carta.custom_minimum_size = CARTA
		fila.add_child(carta)
		carta.establecer_movimiento_reducido(true)
		carta.presentar(datos_carta)
		carta.set_meta("datos", datos_carta)
		var descripcion := _detalle_carta(datos_carta)
		carta.tooltip_text = descripcion
		var consultar := func() -> void: detalle.text = descripcion
		carta.focus_entered.connect(consultar)
		carta.mouse_entered.connect(consultar)
		carta.pressed.connect(consultar)
		if audio != null:
			audio.vincular_boton(carta)
		cartas.append(carta)

func _detalle_carta(datos: Dictionary) -> String:
	var palo: String = Palos.NOMBRES[datos.palo]
	if datos.get("oculta", false):
		return "%s\nValor oculto mientras juegas una mano." % palo
	var lineas := PackedStringArray(["%s · %s" % [palo, datos.valor]])
	if datos.valor != datos.valor_efectivo:
		lineas.append("Para el umbral cuenta como %s." % datos.valor_efectivo)
	if datos.get("rasgo") == CartaEnPartida.RASGO_RACHA_DOBLE:
		lineas.append("Cuenta como dos cartas para Racha.")
	if not str(datos.get("nota", "")).is_empty():
		lineas.append(datos.nota)
	return "\n".join(lineas)

func _fila_palo(palo: String, cantidad: int) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	var icono := TextureRect.new()
	icono.texture = ARTE[palo]
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.custom_minimum_size = Vector2(34, 34)
	fila.add_child(icono)
	var nombre := Libro.rotulo(Palos.NOMBRES[palo], 20, Libro.PAPEL)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(nombre)
	fila.add_child(Libro.rotulo(str(cantidad), 22, Libro.ORO, true))
	return fila

func _linea(texto: String, color: Color) -> Label:
	var etiqueta := Libro.rotulo(texto, 15, color)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = resumen.size.x
	return etiqueta

func _metrica(glifo: String, texto: String, cantidad: int, acento: Color) -> HBoxContainer:
	var fila := HBoxContainer.new()
	var icono := Libro.rotulo(glifo, 16, acento)
	icono.custom_minimum_size.x = 28
	fila.add_child(icono)
	var nombre := Libro.rotulo(texto, 16, Libro.PAPEL)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(nombre)
	fila.add_child(Libro.rotulo(str(cantidad), 17, acento if cantidad else MUTED))
	return fila

func _cuenta(valor: String, cantidad: int, maximo: int) -> HBoxContainer:
	var fila := HBoxContainer.new()
	var marca := Libro.rotulo(valor, 18, Libro.PAPEL, true)
	marca.custom_minimum_size.x = 20
	fila.add_child(marca)
	var barra := ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(30, 6)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("304238")
	fondo.set_corner_radius_all(3)
	var lleno := fondo.duplicate() as StyleBoxFlat
	lleno.bg_color = Libro.ORO
	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", lleno)
	barra.max_value = maximo
	barra.value = cantidad
	fila.add_child(barra)
	fila.add_child(Libro.rotulo(str(cantidad), 18, Libro.ORO if cantidad else MUTED))
	return fila

func _separador() -> Control:
	var espacio := Control.new()
	espacio.custom_minimum_size.y = 6
	return espacio

func _limpiar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()

func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		accept_event()

func _unhandled_input(evento: InputEvent) -> void:
	if not visible or not Acciones.es_pulsacion(evento):
		return
	# I9-A4: Opciones del mando (PAUSA) también cierra la baraja; antes llegaba al menú y lo
	# cambiaba a la pausa detrás de ella.
	if evento.is_action_pressed(Acciones.VOLVER) or evento.is_action_pressed(Acciones.PAUSA) or evento.is_action_pressed(Acciones.BARAJA):
		cerrar()
	elif boton_volver.has_focus() and (evento.is_action_pressed(Acciones.ACEPTAR) or evento.is_action_pressed(Acciones.INTERACTUAR)):
		boton_volver.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
