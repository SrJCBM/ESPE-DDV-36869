extends Panel
## Diálogo, inventario y compras comparten la misma navegación por teclado.
## I6-08: el panel mide el título y el párrafo antes de colocar la lista de cartas y botones,
## y crece (centrado y sin salir del lienzo) cuando la lista no cabe; si aun así no cabe, la
## lista se desplaza.
const SERIF := preload("res://recursos/fuentes/CormorantGaramond.ttf")
const SANS := preload("res://recursos/fuentes/DMSans.ttf")
const ORO := Color("d5b578")
const PAPEL := Color("f1e4c9")
const TEMA := preload("res://temas/mesa.tres")
const MarcoCasa := preload("res://mesa/marco_casa.gd")
const TINTA_PRIMARIA := Color("1a120b")
var lista: VBoxContainer
var cuerpo: Label
var cierre: Callable
var primero: Button
var audio: AudioCasino
const ANCHO := 920.0
## UI-02: sin retrato el panel parte bajo y crece con la lista; con retrato, cabe la imagen.
const ALTO_MINIMO := 280.0
const ALTO_CON_RETRATO := 460.0
const ALTO_MAXIMO := 770.0 ## El lienzo mide 810: deja 20 de margen arriba y abajo.
const LIENZO_ALTO := 810.0
const MARGEN_INFERIOR := 35.0
var nombre: Label
var _desplazable: ScrollContainer
var _alto_minimo := ALTO_MINIMO
## Factor del tamaño de texto para el párrafo y las opciones; 1 salvo en el cierre de un final.
var escala_texto := 1.0

static func caja(color: Color, borde: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.border_color = borde
	estilo.set_border_width_all(1)
	for lado in [SIDE_LEFT,SIDE_RIGHT]: estilo.set_content_margin(lado,14)
	for lado in [SIDE_TOP,SIDE_BOTTOM]: estilo.set_content_margin(lado,6)
	return estilo

## A1: panel de mobiliario con esquinas suaves y sombra, para separar la figura del fondo.
static func panel_casa(fondo := Color("10251f"), borde := ORO, grosor := 1) -> StyleBoxFlat:
	var estilo := caja(fondo, borde)
	estilo.set_corner_radius_all(3)
	estilo.set_border_width_all(grosor)
	estilo.shadow_color = Color(0, 0, 0, 0.54)
	estilo.shadow_size = 18
	estilo.shadow_offset = Vector2(6, 6)
	return estilo

## A1: esquineros grabados de la casa sobre `panel`; no se duplican si ya están.
static func decorar_marco(panel: Control, con_filetes := false) -> Control:
	var previo := panel.get_node_or_null("MarcoCasa") as Control
	if previo != null:
		return previo
	var marco := MarcoCasa.new()
	marco.name = "MarcoCasa"
	marco.filetes = con_filetes
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(marco)
	return marco

## Filete dorado bajo un título. Mide 2 px en el lienzo de 1440: a 1024×576 queda en 1,4 px y
## no desaparece entre dos filas de píxeles.
static func filete(padre: Control, posicion: Vector2, ancho: float, alfa := 0.32) -> ColorRect:
	var linea := ColorRect.new()
	linea.name = "Filete"
	linea.color = Color(ORO, alfa)
	linea.position = posicion
	linea.size = Vector2(ancho, 2)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(linea)
	return linea

## A2: acción principal en latón, el mismo lenguaje que «Continuar» del menú de inicio.
static func estilizar_primario(boton: Button) -> void:
	estilizar_boton(boton)
	var normal := caja_boton(Color("dcc391"), ORO)
	var claro := caja_boton(Color("efe2c4"), Color("fff3d6"))
	claro.set_border_width_all(2)
	claro.border_width_bottom = 3
	var hundido := caja_boton(Color("c6a976"), ORO, 14, 1)
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", claro)
	boton.add_theme_stylebox_override("focus", claro)
	boton.add_theme_stylebox_override("pressed", hundido)
	for color in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		boton.add_theme_color_override(color, TINTA_PRIMARIA)

## A3: anillo de foco redondeado, sin picos sobre esquinas curvas.
static func foco_redondeado(radio := 8, grosor := 2) -> StyleBoxFlat:
	var foco := StyleBoxFlat.new()
	foco.bg_color = Color.TRANSPARENT
	foco.border_color = PAPEL
	foco.set_border_width_all(grosor)
	foco.set_corner_radius_all(radio)
	foco.set_expand_margin_all(2)
	return foco

static var _pomo: ImageTexture
static var _pomo_claro: ImageTexture

## Pomo circular de marfil con anillo de bronce para los deslizadores.
static func _textura_pomo(claro: bool) -> ImageTexture:
	var imagen := Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
	var centro := Vector2(8.5, 8.5)
	for y in range(18):
		for x in range(18):
			var distancia := Vector2(x, y).distance_to(centro)
			if distancia <= 8.6:
				imagen.set_pixel(x, y, (Color("fff7e4") if claro else Color("f4e3bc")) if distancia <= 5.6 else Color("8a6f3e"))
	return ImageTexture.create_from_image(imagen)

## A3: riel oscuro, relleno de latón y pomo de marfil en lugar del gris de Godot.
static func estilizar_deslizador(barra: HSlider) -> void:
	if _pomo == null:
		_pomo = _textura_pomo(false)
		_pomo_claro = _textura_pomo(true)
	var riel := StyleBoxFlat.new()
	riel.bg_color = Color("13261e")
	riel.border_color = Color("5c553e")
	riel.set_border_width_all(1)
	riel.set_corner_radius_all(4)
	riel.content_margin_top = 4
	riel.content_margin_bottom = 4
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = Color("c5a467")
	relleno.set_corner_radius_all(4)
	relleno.content_margin_top = 4
	relleno.content_margin_bottom = 4
	var relleno_claro := relleno.duplicate() as StyleBoxFlat
	relleno_claro.bg_color = Color("dfc082")
	barra.add_theme_stylebox_override("slider", riel)
	barra.add_theme_stylebox_override("grabber_area", relleno)
	barra.add_theme_stylebox_override("grabber_area_highlight", relleno_claro)
	barra.add_theme_icon_override("grabber", _pomo)
	barra.add_theme_icon_override("grabber_highlight", _pomo_claro)
	barra.add_theme_icon_override("grabber_disabled", _pomo)
	barra.add_theme_stylebox_override("focus", foco_redondeado(6))

## I9-05b: fondo de una fila con el foco: latón tenue y borde claro redondeado.
static func estilo_fila_enfocada() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.84, 0.71, 0.47, 0.16)
	estilo.border_color = PAPEL
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.set_expand_margin_all(4)
	return estilo

## I9-05b: envuelve una fila en un panel que se resalta mientras `control` tiene el foco. En un
## deslizador también se aclara el pomo.
static func resaltar_fila(fila: Control, control: Control) -> PanelContainer:
	var marco := PanelContainer.new()
	marco.name = "Fila"
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vacio := StyleBoxFlat.new()
	vacio.bg_color = Color.TRANSPARENT
	vacio.set_corner_radius_all(8)
	vacio.set_expand_margin_all(4)
	marco.add_theme_stylebox_override("panel", vacio)
	marco.add_child(fila)
	control.focus_entered.connect(func() -> void:
		marco.add_theme_stylebox_override("panel", estilo_fila_enfocada())
		if control is HSlider:
			control.add_theme_icon_override("grabber", control.get_theme_icon("grabber_highlight")))
	control.focus_exited.connect(func() -> void:
		marco.add_theme_stylebox_override("panel", vacio)
		if control is HSlider:
			control.add_theme_icon_override("grabber", _pomo))
	if control is HSlider:
		# El anillo propio del deslizador sobraría: la fila entera ya lleva el resalte.
		control.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return marco

## A3: barra vertical fina en bronce sobre pista oscura.
static func estilizar_desplazamiento(desplazable: ScrollContainer) -> void:
	var barra := desplazable.get_v_scroll_bar()
	var pista := StyleBoxFlat.new()
	pista.bg_color = Color(0.05, 0.1, 0.08, 0.5)
	pista.set_corner_radius_all(3)
	pista.content_margin_left = 3
	pista.content_margin_right = 3
	var agarre := StyleBoxFlat.new()
	agarre.bg_color = Color("8a6f43")
	agarre.set_corner_radius_all(3)
	agarre.content_margin_left = 3
	agarre.content_margin_right = 3
	var agarre_claro := agarre.duplicate() as StyleBoxFlat
	agarre_claro.bg_color = ORO
	barra.add_theme_stylebox_override("scroll", pista)
	barra.add_theme_stylebox_override("scroll_focus", pista)
	barra.add_theme_stylebox_override("grabber", agarre)
	barra.add_theme_stylebox_override("grabber_highlight", agarre_claro)
	barra.add_theme_stylebox_override("grabber_pressed", agarre_claro)

static func rotulo(texto: String, puntos: int, color: Color, titulo := false) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_font_override("font", SERIF if titulo else SANS)
	etiqueta.add_theme_font_size_override("font_size", Tipografia.tamano(puntos))
	etiqueta.add_theme_color_override("font_color",color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta

static func caja_boton(color: Color, borde: Color, margen_izquierdo := 14, grosor_inferior := 3) -> StyleBoxFlat:
	var estilo := caja(color, borde)
	estilo.set_corner_radius_all(8)
	estilo.border_width_bottom = grosor_inferior
	estilo.content_margin_left = margen_izquierdo
	return estilo

static func estilizar_boton(boton: Button, margen_izquierdo := 14) -> void:
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.theme = TEMA
	boton.theme_type_variation = &"ModalButton"
	if margen_izquierdo != 14:
		for estado in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
			var estilo := TEMA.get_stylebox(estado, &"ModalButton").duplicate() as StyleBoxFlat
			estilo.content_margin_left = margen_izquierdo
			boton.add_theme_stylebox_override(estado, estilo)

## `alto_minimo` negativo: el alto por defecto, más alto si hay retrato.
func presentar(titulo: String, texto: String, retrato: String, al_cerrar: Callable, alto_minimo := -1.0) -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	cierre = al_cerrar
	primero = null
	if alto_minimo < 0.0:
		alto_minimo = ALTO_CON_RETRATO if not retrato.is_empty() else ALTO_MINIMO
	_alto_minimo = alto_minimo
	size = Vector2(ANCHO, _alto_minimo)
	position = Vector2(260, (LIENZO_ALTO - _alto_minimo) * 0.5)
	add_theme_stylebox_override("panel", panel_casa())
	decorar_marco(self)
	var x := 38
	if not retrato.is_empty():
		var imagen := TextureRect.new()
		imagen.texture = load(retrato)
		imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagen.position = Vector2(24,62)
		imagen.size = Vector2(236,365)
		add_child(imagen)
		x = 282
	var ancho := 920 - x - 38
	# Con salto de línea, una etiqueta calcula su alto con el ancho que ya tiene: se fija el
	# ancho antes del texto para que no se estire una palabra por línea.
	nombre = rotulo("",roundi(43 * minf(escala_texto, 1.2)),PAPEL,true)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.position = Vector2(x,30)
	nombre.size = Vector2(ancho, 0)
	add_child(nombre)
	nombre.text = titulo
	cuerpo = rotulo("",roundi(20 * escala_texto),PAPEL)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.size = Vector2(ancho, 0)
	add_child(cuerpo)
	cuerpo.text = texto
	cuerpo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# El párrafo empieza bajo el título medido y ocupa exactamente las líneas que necesita.
	var bajo_titulo := nombre.position.y + _alto_texto(nombre, ancho)
	if not titulo.strip_edges().is_empty():
		filete(self, Vector2(x, bajo_titulo + 8), ancho)
	cuerpo.position = Vector2(x, bajo_titulo + 20)
	cuerpo.size = Vector2(ancho, _alto_texto(cuerpo, ancho))
	var scroll := ScrollContainer.new()
	var inicio := cuerpo.position.y + cuerpo.size.y + (18 if not texto.strip_edges().is_empty() else 0)
	scroll.position = Vector2(x, maxf(inicio, 250.0 if not retrato.is_empty() else 0.0))
	scroll.size = Vector2(ancho, _alto_minimo - scroll.position.y - MARGEN_INFERIOR)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	estilizar_desplazamiento(scroll)
	add_child(scroll)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation",6)
	scroll.add_child(lista)
	_desplazable = scroll
	lista.minimum_size_changed.connect(ajustar)
	show()

## Alto que ocupa una etiqueta con salto de línea en el ancho dado.
static func _alto_texto(etiqueta: Label, ancho: float) -> float:
	if etiqueta.text.strip_edges().is_empty():
		return 0.0
	var fuente := etiqueta.get_theme_font("font")
	var puntos := etiqueta.get_theme_font_size("font_size")
	var medida := fuente.get_multiline_string_size(etiqueta.text, HORIZONTAL_ALIGNMENT_LEFT, ancho, puntos, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	return ceilf(medida.y)

## El panel crece hasta que la lista cabe entera o llega al alto máximo.
func ajustar() -> void:
	if _desplazable == null or lista == null:
		return
	var necesario := _desplazable.position.y + lista.get_combined_minimum_size().y + MARGEN_INFERIOR
	size.y = clampf(necesario, _alto_minimo, ALTO_MAXIMO)
	position.y = (LIENZO_ALTO - size.y) * 0.5
	_desplazable.size.y = size.y - _desplazable.position.y - MARGEN_INFERIOR

func opcion(texto: String, accion: Callable, habilitada := true) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.custom_minimum_size.y = 38 * escala_texto
	boton.add_theme_font_override("font",SANS)
	boton.add_theme_font_size_override("font_size",roundi(17 * escala_texto))
	boton.add_theme_color_override("font_color",PAPEL)
	estilizar_boton(boton)
	boton.disabled = not habilitada
	boton.pressed.connect(accion)
	if audio != null:
		audio.vincular_boton(boton)
	lista.add_child(boton)
	if habilitada and primero == null:
		primero = boton
		boton.grab_focus()
	return boton
