extends VBoxContainer
## Opciones del menú (I4-07, ampliadas en I5-10 e I9-05). Dos columnas: a la izquierda el
## volumen por canal y el mando (vibración y «Configurar mando»); a la derecha la lectura de
## las conversaciones con sus ajustes de accesibilidad y una muestra en vivo del tamaño del
## texto y la opacidad del cuadro. Todo se guarda en AjustesJuego y se conserva entre sesiones.
##
## I9-05b: al enfocar un deslizador se resaltan su fila y su pomo; los interruptores resaltan
## su fila y su indicador distingue activado y desactivado por forma y color, no solo por color.

signal movimiento_cambiado(reducido: bool)
signal lectura_cambiada
signal configurar_mando

const Libro := preload("res://casino/interfaz/libro.gd")
const Piezas := preload("res://mesa/piezas_mesa.gd")
const FILAS := [
	["velocidad", "Velocidad del texto"],
	["espera_auto", "Espera en modo Auto"],
	["tamano_texto", "Tamaño del texto"],
	["opacidad", "Opacidad del cuadro"],
]
## Frase de la muestra de lectura.
const MUESTRA := "«La casa escucha cada apuesta. Nadie sale sin pagar la cuenta.»"
const ILUSTRACION_MUESTRA := preload("res://historia/ilustraciones/calle_niebla.webp")

var movimiento: CheckButton
## Comentarios de los crupieres durante la mano (I6-10).
var comentarios: CheckButton
var consejos: CheckButton
var vibracion: CheckButton
var repetir_consejos: Button
var boton_mando: Button
## Deslizadores de lectura por clave de AjustesJuego.LECTURA.
var lectura := {}
## Muestra de lectura: el cuadro y su texto, con el tamaño y la opacidad elegidos.
var muestra: PanelContainer
var muestra_texto: Label
var _primero: Control

func construir(audio: AudioCasino) -> void:
	add_theme_constant_override("separation", 16)
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 48)
	add_child(columnas)
	var izquierda := _columna(columnas, "Sonido")
	if audio != null:
		var sonido := ControlesSonido.new()
		izquierda.add_child(sonido)
		sonido.construir(audio)
		for barra: HSlider in sonido.find_children("*", "HSlider", true, false):
			if _primero == null:
				_primero = barra
	izquierda.add_child(Libro.rotulo("Mando", 22, Libro.ORO, true))
	vibracion = _interruptor("Vibración del mando", AjustesJuego.vibracion(), izquierda)
	vibracion.tooltip_text = "Pulsos al hacer Quiebra y al ganar un Sello."
	vibracion.toggled.connect(func(activa: bool) -> void:
		AjustesJuego.guardar_vibracion(activa)
		if activa: Vibracion.probar())
	boton_mando = _boton_secundario("Configurar mando", izquierda)
	boton_mando.pressed.connect(configurar_mando.emit)
	repetir_consejos = _boton_secundario("Repetir los consejos", izquierda)
	repetir_consejos.pressed.connect(func() -> void:
		AjustesJuego.reiniciar_consejos()
		repetir_consejos.text = "Saldrán de nuevo")
	var derecha := _columna(columnas, "Lectura y accesibilidad")
	for fila: Array in FILAS:
		derecha.add_child(_fila_lectura(fila[0], fila[1]))
	derecha.add_child(_crear_muestra())
	movimiento = _interruptor("Movimiento reducido", AjustesJuego.movimiento_reducido(), derecha)
	movimiento.toggled.connect(_cambiar)
	comentarios = _interruptor("Comentarios de los crupieres", AjustesJuego.comentarios_crupieres(), derecha)
	comentarios.toggled.connect(func(activos: bool) -> void:
		AjustesJuego.guardar_comentarios_crupieres(activos)
		lectura_cambiada.emit())
	consejos = _interruptor("Consejos para aprender a jugar", AjustesJuego.consejos(), derecha)
	consejos.toggled.connect(func(activos: bool) -> void: AjustesJuego.guardar_consejos(activos))
	if _primero == null:
		_primero = lectura["velocidad"]
	_actualizar_muestra()

## I9-05: el foco inicial va al primer control de arriba a la izquierda (el primer volumen).
func primer_foco() -> Control:
	return _primero

func _interruptor(texto: String, activo: bool, padre: Container) -> CheckButton:
	var boton := CheckButton.new()
	boton.text = texto
	boton.button_pressed = activo
	boton.add_theme_font_override("font", Libro.SANS)
	boton.add_theme_font_size_override("font_size", 18)
	for color in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		boton.add_theme_color_override(color, Libro.PAPEL)
	boton.add_theme_stylebox_override("focus", Libro.estilo_fila_enfocada())
	var hover := Libro.estilo_fila_enfocada()
	hover.border_color = Color.TRANSPARENT
	boton.add_theme_stylebox_override("hover", hover)
	boton.add_theme_stylebox_override("hover_pressed", hover)
	var activa := icono_interruptor(true)
	var inactiva := icono_interruptor(false)
	for nombre in [&"checked", &"checked_mirrored"]:
		boton.add_theme_icon_override(nombre, activa)
	for nombre in [&"unchecked", &"unchecked_mirrored"]:
		boton.add_theme_icon_override(nombre, inactiva)
	padre.add_child(boton)
	return boton

func _boton_secundario(texto: String, padre: Container) -> Button:
	var boton := Button.new()
	boton.custom_minimum_size = Vector2(246, 38)
	Piezas.estilo_modal(boton)
	Piezas.relieve(boton)
	boton.text = texto
	boton.add_theme_font_override("font", Libro.SANS)
	boton.add_theme_font_size_override("font_size", 17)
	boton.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	padre.add_child(boton)
	return boton

## Indicador del interruptor: activado, riel de latón con pomo a la derecha y marca; desactivado,
## riel oscuro con pomo hueco a la izquierda. Se distinguen por forma, no solo por color.
static func icono_interruptor(activo: bool) -> ImageTexture:
	var imagen := Image.create_empty(48, 24, false, Image.FORMAT_RGBA8)
	var centro_pomo := Vector2(35.5 if activo else 11.5, 11.5)
	for y in range(24):
		for x in range(48):
			var p := Vector2(x, y)
			var riel := p.distance_to(Vector2(clampf(x, 11.5, 35.5), 11.5))
			if riel > 11.0:
				continue
			var color := Color("c5a467") if activo else Color("17291f")
			if riel > 9.6:
				color = Color("f1e4c9") if activo else Color("a68b52")
			var pomo := p.distance_to(centro_pomo)
			if pomo <= 7.5:
				color = Color("fff6e0") if activo else (Color("a68b52") if pomo > 5.6 else Color("17291f"))
			imagen.set_pixel(x, y, color)
	if activo:
		# Marca dentro del riel, a la izquierda del pomo.
		for punto in [Vector2(9, 12), Vector2(10, 13), Vector2(11, 14), Vector2(12, 13), Vector2(13, 12), Vector2(14, 11), Vector2(15, 10), Vector2(16, 9)]:
			for d in [Vector2.ZERO, Vector2(0, 1)]:
				imagen.set_pixelv(Vector2i(punto + d), Color("17211a"))
	return ImageTexture.create_from_image(imagen)

func _columna(padre: Container, titulo: String) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 9)
	columna.custom_minimum_size.x = 440
	columna.add_child(Libro.rotulo(titulo, 22, Libro.ORO, true))
	padre.add_child(columna)
	return columna

func _fila_lectura(clave: String, etiqueta: String) -> PanelContainer:
	var limites: Dictionary = AjustesJuego.LECTURA[clave]
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	var nombre := Libro.rotulo(etiqueta, 18, Libro.PAPEL)
	nombre.mouse_filter = Control.MOUSE_FILTER_PASS
	nombre.custom_minimum_size.x = 196
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fila.add_child(nombre)
	var barra := HSlider.new()
	barra.min_value = limites.minimo
	barra.max_value = limites.maximo
	barra.step = 5
	barra.value = AjustesJuego.lectura(clave)
	barra.accessibility_name = etiqueta
	barra.custom_minimum_size.y = 29
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Libro.estilizar_deslizador(barra)
	fila.add_child(barra)
	var valor := Libro.rotulo("", 18, Libro.ORO)
	valor.custom_minimum_size.x = 96
	valor.text = _leer(clave, barra.value)
	fila.add_child(valor)
	barra.value_changed.connect(_cambiar_lectura.bind(clave, valor))
	lectura[clave] = barra
	return Libro.resaltar_fila(fila, barra)

## Muestra de lectura: el cuadro del diálogo sobre un recorte de ilustración, para que se vea
## a la vez el tamaño del texto y cuánto tapa la opacidad elegida.
func _crear_muestra() -> MarginContainer:
	var contenedor := MarginContainer.new()
	contenedor.name = "Muestra"
	contenedor.custom_minimum_size = Vector2(440, 0)
	contenedor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenedor.clip_contents = true
	var fondo := TextureRect.new()
	fondo.name = "Ilustracion"
	fondo.texture = ILUSTRACION_MUESTRA
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenedor.add_child(fondo)
	var margen := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margen.add_theme_constant_override(lado, 10)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenedor.add_child(margen)
	muestra = PanelContainer.new()
	muestra.name = "MuestraLectura"
	muestra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_child(muestra)
	muestra_texto = Label.new()
	muestra_texto.name = "TextoMuestra"
	muestra_texto.text = MUESTRA
	muestra_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Con ancho fijo, el alto se calcula bien antes del primer ajuste del marco.
	muestra_texto.custom_minimum_size.x = 388
	muestra_texto.add_theme_font_override("font", Libro.SERIF)
	muestra_texto.add_theme_color_override("font_color", Libro.PAPEL)
	muestra.add_child(muestra_texto)
	return contenedor

## La muestra usa el tamaño del cuadro de diálogo (22 al 100 %) y su opacidad.
func _actualizar_muestra() -> void:
	if muestra == null:
		return
	var escala: float = lectura["tamano_texto"].value / 100.0
	muestra_texto.add_theme_font_size_override("font_size", roundi(22 * escala))
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0.04, 0.11, 0.09, lectura["opacidad"].value / 100.0)
	caja.border_color = Color(Libro.ORO, 0.55)
	caja.set_border_width_all(1)
	caja.set_corner_radius_all(8)
	caja.content_margin_left = 16
	caja.content_margin_right = 16
	caja.content_margin_top = 8
	caja.content_margin_bottom = 10
	muestra.add_theme_stylebox_override("panel", caja)

static func _leer(clave: String, valor: float) -> String:
	match clave:
		"velocidad":
			return "Instantáneo" if valor >= AjustesJuego.LECTURA.velocidad.maximo else "%d c/s" % valor
		"espera_auto":
			return "%.1f s" % (valor / 10.0)
	return "%d %%" % valor

func _cambiar_lectura(valor: float, clave: String, lectura_valor: Label) -> void:
	lectura_valor.text = _leer(clave, valor)
	AjustesJuego.guardar_lectura(clave, roundi(valor))
	_actualizar_muestra()
	lectura_cambiada.emit()

func _cambiar(reducido: bool) -> void:
	AjustesJuego.guardar_movimiento_reducido(reducido)
	movimiento_cambiado.emit(reducido)
