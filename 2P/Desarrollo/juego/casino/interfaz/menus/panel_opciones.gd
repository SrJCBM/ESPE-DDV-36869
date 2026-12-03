extends VBoxContainer
## Opciones del menú (I4-07, ampliadas en I5-10). Dos columnas: el volumen por canal y la
## lectura de las conversaciones con sus ajustes de accesibilidad (velocidad del texto, espera
## del modo automático, tamaño del texto, opacidad del cuadro y movimiento reducido). Todo se
## guarda en AjustesJuego y se conserva entre sesiones.

signal movimiento_cambiado(reducido: bool)
signal lectura_cambiada

const Libro := preload("res://casino/interfaz/libro.gd")
const FILAS := [
	["velocidad", "Velocidad del texto"],
	["espera_auto", "Espera en modo Auto"],
	["tamano_texto", "Tamaño del texto"],
	["opacidad", "Opacidad del cuadro"],
]

var movimiento: CheckButton
## Comentarios de los crupieres durante la mano (I6-10).
var comentarios: CheckButton
var consejos: CheckButton
var repetir_consejos: Button
## Deslizadores de lectura por clave de AjustesJuego.LECTURA.
var lectura := {}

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
	var derecha := _columna(columnas, "Lectura y accesibilidad")
	for fila: Array in FILAS:
		derecha.add_child(_fila_lectura(fila[0], fila[1]))
	movimiento = CheckButton.new()
	movimiento.text = "Movimiento reducido"
	movimiento.button_pressed = AjustesJuego.movimiento_reducido()
	movimiento.add_theme_font_override("font", Libro.SANS)
	movimiento.add_theme_font_size_override("font_size", 18)
	movimiento.add_theme_color_override("font_color", Libro.PAPEL)
	movimiento.toggled.connect(_cambiar)
	derecha.add_child(movimiento)
	comentarios = CheckButton.new()
	comentarios.text = "Comentarios de los crupieres"
	comentarios.button_pressed = AjustesJuego.comentarios_crupieres()
	comentarios.add_theme_font_override("font", Libro.SANS)
	comentarios.add_theme_font_size_override("font_size", 18)
	comentarios.add_theme_color_override("font_color", Libro.PAPEL)
	comentarios.toggled.connect(func(activos: bool) -> void:
		AjustesJuego.guardar_comentarios_crupieres(activos)
		lectura_cambiada.emit())
	derecha.add_child(comentarios)
	consejos = CheckButton.new()
	consejos.text = "Consejos para aprender a jugar"
	consejos.button_pressed = AjustesJuego.consejos()
	consejos.add_theme_font_override("font", Libro.SANS)
	consejos.add_theme_font_size_override("font_size", 18)
	consejos.add_theme_color_override("font_color", Libro.PAPEL)
	consejos.toggled.connect(func(activos: bool) -> void: AjustesJuego.guardar_consejos(activos))
	derecha.add_child(consejos)
	var activa := _icono_interruptor(true)
	var inactiva := _icono_interruptor(false)
	for boton in [movimiento, comentarios, consejos]:
		boton.add_theme_stylebox_override("focus", Libro.foco_redondeado(8))
		boton.add_theme_icon_override("checked", activa)
		boton.add_theme_icon_override("unchecked", inactiva)
		boton.add_theme_icon_override("checked_mirrored", activa)
		boton.add_theme_icon_override("unchecked_mirrored", inactiva)
	repetir_consejos = Button.new()
	repetir_consejos.custom_minimum_size = Vector2(246, 35)
	preload("res://mesa/piezas_mesa.gd").estilo_modal(repetir_consejos)
	preload("res://mesa/piezas_mesa.gd").relieve(repetir_consejos)
	repetir_consejos.text = "Repetir los consejos"
	repetir_consejos.add_theme_font_override("font", Libro.SANS)
	repetir_consejos.add_theme_font_size_override("font_size", 16)
	repetir_consejos.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	repetir_consejos.pressed.connect(func() -> void:
		AjustesJuego.reiniciar_consejos()
		repetir_consejos.text = "Saldrán de nuevo")
	derecha.add_child(repetir_consejos)

static func _icono_interruptor(activo: bool) -> ImageTexture:
	var imagen := Image.create_empty(42, 22, false, Image.FORMAT_RGBA8)
	var perilla := Vector2(31 if activo else 10, 10.5)
	for y in range(22):
		for x in range(42):
			var p := Vector2(x, y)
			var distancia := p.distance_to(Vector2(clampf(x, 10, 31), 10.5))
			var color := Color("a68b52") if distancia > 8.5 else (Color("668673") if activo else Color("21382d"))
			if distancia <= 10:
				imagen.set_pixel(x, y, Color("f4e3bc") if p.distance_to(perilla) <= 6 else color)
	return ImageTexture.create_from_image(imagen)

func _columna(padre: Container, titulo: String) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 9)
	columna.custom_minimum_size.x = 420
	columna.add_child(Libro.rotulo(titulo, 22, Libro.ORO, true))
	padre.add_child(columna)
	return columna

func _fila_lectura(clave: String, etiqueta: String) -> HBoxContainer:
	var limites: Dictionary = AjustesJuego.LECTURA[clave]
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	var nombre := Libro.rotulo(etiqueta, 18, Libro.PAPEL)
	nombre.mouse_filter = Control.MOUSE_FILTER_PASS
	nombre.custom_minimum_size.x = 170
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
	valor.custom_minimum_size.x = 92
	valor.text = _leer(clave, barra.value)
	fila.add_child(valor)
	barra.value_changed.connect(_cambiar_lectura.bind(clave, valor))
	lectura[clave] = barra
	return fila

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
	lectura_cambiada.emit()

func _cambiar(reducido: bool) -> void:
	AjustesJuego.guardar_movimiento_reducido(reducido)
	movimiento_cambiado.emit(reducido)
