extends Button
## Ficha de la vitrina (I4-01): imagen, nombre y precio a la vista, para comparar sin abrirla.

const Libro := preload("res://casino/interfaz/libro.gd")
const FICHA := preload("res://recursos/hud/ficha_casino.png")

var id := ""
var _titulo_accesible := ""
var imagen := TextureRect.new()
var nombre: Label
var precio: Label
var marca_bloqueo: Label

func configurar(objeto: ObjetoTienda, arte: Texture2D) -> void:
	id = objeto.id
	name = "Ficha_%s" % id
	custom_minimum_size = Vector2(168, 196)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "%s · %s fichas" % [objeto.nombre, objeto.precio]
	_titulo_accesible = tooltip_text
	# UI-01: pieza física con esquinas de 6 px y bisel que se hunde al pulsarla.
	var normal := Libro.caja_boton(Color(0.96, 0.88, 0.7, 0.07), Color("6b5634"))
	normal.set_corner_radius_all(6)
	var foco := Libro.caja_boton(Color(0.96, 0.88, 0.7, 0.16), Color("e2c27e"))
	foco.set_corner_radius_all(6)
	foco.set_border_width_all(2)
	foco.border_width_bottom = 3
	var pulsada := foco.duplicate() as StyleBoxFlat
	pulsada.border_width_bottom = 1
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", foco)
	add_theme_stylebox_override("focus", foco)
	add_theme_stylebox_override("pressed", pulsada)
	# Hornacina oscura detrás del arte.
	var hornacina := Panel.new()
	hornacina.name = "Hornacina"
	hornacina.position = Vector2(14, 10)
	hornacina.size = Vector2(140, 112)
	hornacina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hueco := StyleBoxFlat.new()
	hueco.bg_color = Color(0.05, 0.03, 0.02, 0.55)
	hueco.set_corner_radius_all(4)
	hornacina.add_theme_stylebox_override("panel", hueco)
	add_child(hornacina)
	# El modo de expansión va antes del tamaño: si no, el control crece hasta la textura.
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture = arte
	imagen.position = Vector2(14, 10)
	imagen.size = Vector2(140, 112)
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(imagen)

	nombre = Libro.rotulo(objeto.nombre, 17, Libro.PAPEL, true)
	nombre.position = Vector2(8, 124)
	nombre.size = Vector2(152, 40)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(nombre)
	var fila := HBoxContainer.new()
	fila.position = Vector2(8, 164)
	fila.size = Vector2(152, 26)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fila)
	var icono := TextureRect.new()
	icono.texture = FICHA
	icono.custom_minimum_size = Vector2(22, 22)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(icono)
	precio = Libro.rotulo(str(objeto.precio), 19, Libro.ORO)
	precio.name = "Precio"
	fila.add_child(precio)
	# H-07: una franja propia al pie de la imagen, sin pisar el icono ni el nombre.
	marca_bloqueo = Libro.rotulo("", 13, Color("ecd3bd"))
	marca_bloqueo.position = Vector2(14, 98)
	marca_bloqueo.size = Vector2(140, 22)
	marca_bloqueo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marca_bloqueo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var franja := StyleBoxFlat.new()
	franja.bg_color = Color(0.08, 0.05, 0.04, 0.88)
	franja.set_corner_radius_all(3)
	marca_bloqueo.add_theme_stylebox_override("normal", franja)
	marca_bloqueo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marca_bloqueo)

## Un producto bloqueado sigue siendo consultable; solo se atenúa y lleva un aviso breve.
func presentar(bloqueado: bool, motivo := "") -> void:
	imagen.modulate.a = 0.45 if bloqueado else 1.0
	marca_bloqueo.text = "No disponible" if bloqueado else ""
	marca_bloqueo.visible = bloqueado
	tooltip_text = _titulo_accesible + (" · " + motivo if bloqueado else "")
	accessibility_name = tooltip_text
