class_name MapaMando
extends Control
## Mapa ilustrado del mando (I9-05c): un mando de frente dibujado por código, con líneas guía
## y rótulos en el latón de la casa. Muestra lo que hace cada botón en un contexto
## (Exploración, Diálogo, Mesa o Menús) según las asignaciones vigentes de MapaEntrada, y
## destaca el botón de la acción enfocada. Se reutiliza en «Cómo jugar», en «A tu ritmo» del
## libro de la mesa y en «Configurar mando».

const Libro := preload("res://casino/interfaz/libro.gd")

## Diseño en unidades: el mando ocupa 400 × 270 alrededor del origen.
const DISENO := Vector2(400, 270)
## Puntos de anclaje de cada botón (unidades) y columna del rótulo.
const ANCLAS := {
	JOY_BUTTON_LEFT_SHOULDER: [Vector2(-122, -118), "izquierda"],
	JOY_BUTTON_BACK: [Vector2(-80, -86), "izquierda"],
	JOY_BUTTON_TOUCHPAD: [Vector2(-30, -70), "izquierda"],
	JOY_BUTTON_DPAD_UP: [Vector2(-112, -46), "izquierda"],
	JOY_BUTTON_LEFT_STICK: [Vector2(-58, 2), "izquierda"],
	JOY_BUTTON_RIGHT_SHOULDER: [Vector2(122, -118), "derecha"],
	JOY_BUTTON_START: [Vector2(80, -86), "derecha"],
	JOY_BUTTON_Y: [Vector2(112, -74), "derecha"],
	JOY_BUTTON_B: [Vector2(140, -46), "derecha"],
	JOY_BUTTON_X: [Vector2(84, -46), "derecha"],
	JOY_BUTTON_A: [Vector2(112, -18), "derecha"],
	JOY_BUTTON_RIGHT_STICK: [Vector2(58, 2), "derecha"],
}
## Orden de los rótulos de arriba abajo. Las guías salen en vertical y luego en horizontal; con
## este orden no se cruzan entre sí.
const ORDEN := {
	"izquierda": [JOY_BUTTON_BACK, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_UP, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_TOUCHPAD],
	"derecha": [JOY_BUTTON_START, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_RIGHT_STICK],
}
const NOMBRES := {
	JOY_BUTTON_DPAD_UP: "Cruceta", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}

## Contexto que se muestra: uno de MapaEntrada.CONTEXTOS.
var contexto := "Exploración":
	set(nuevo):
		contexto = nuevo
		_reconstruir()
## Acción cuyo botón se destaca (vacía: ninguno).
var accion_resaltada: StringName = &"":
	set(nueva):
		accion_resaltada = nueva
		_reconstruir()
## Tinta oscura para dibujarlo sobre el papel del libro de la mesa.
var sobre_papel := false:
	set(valor):
		sobre_papel = valor
		_reconstruir()
## Tamaño de letra base de los rótulos (se escala con «Tamaño del texto»).
var puntos := 16
## Parte del ancho que ocupa el dibujo; el resto es para los rótulos.
var proporcion := 0.42

var _filas := {} ## botón → PanelContainer del rótulo
var _listo := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	resized.connect(_reconstruir)
	var dispositivo := get_node_or_null(^"/root/DispositivoEntrada")
	if dispositivo != null:
		dispositivo.cambiado.connect(_reconstruir)
	_listo = true
	_reconstruir()

func boton_resaltado() -> int:
	return MapaEntrada.boton(accion_resaltada) if not accion_resaltada.is_empty() else -1

## Texto del rótulo de un botón en el contexto actual.
func rotulo_de(boton: int) -> String:
	var funcion := MapaEntrada.funcion(boton, contexto)
	if boton == JOY_BUTTON_DPAD_UP and contexto == "Exploración":
		funcion = "Caminar (o stick izquierdo)"
	return funcion if not funcion.is_empty() else "—"

func glifo(boton: int) -> String:
	return NOMBRES.get(boton, Acciones.glifo_mando(boton))

func _escala() -> float:
	return minf(size.x * proporcion / DISENO.x, size.y * 0.86 / DISENO.y)

func _centro() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.5 + DISENO.y * _escala() * 0.06)

func _punto(unidades: Vector2) -> Vector2:
	return _centro() + unidades * _escala()

func _tinta() -> Color:
	return Color("263a2b") if sobre_papel else Libro.PAPEL

func _laton() -> Color:
	return Color("8a6a35") if sobre_papel else Libro.ORO

func _reconstruir() -> void:
	if not _listo or size.x <= 0.0:
		return
	for fila in _filas.values():
		fila.queue_free()
	_filas.clear()
	# Escala con «Tamaño del texto», pero dos líneas deben caber en la fila más apretada (siete
	# rótulos a la derecha); nunca baja del mínimo.
	var tamano := maxi(Tipografia.MINIMA, mini(Tipografia.lectura(puntos), floori(size.y / 7.0 / 2.7)))
	var ancho_columna := maxf(120.0, (size.x - DISENO.x * _escala()) * 0.5 - 18.0)
	var resaltado := boton_resaltado()
	# I9-V1: un rótulo largo puede envolverse en tres líneas. Las filas de cada columna se
	# reparten sin solaparse; si aun así no caben, la letra baja un punto hasta el mínimo.
	while true:
		var columnas := {}
		var cabe := true
		for lado in ["izquierda", "derecha"]:
			var filas: Array[PanelContainer] = []
			for boton: int in ORDEN[lado]:
				filas.append(_fila(boton, tamano, ancho_columna, boton == resaltado))
			columnas[lado] = filas
			cabe = _repartir(filas, ORDEN[lado], lado, ancho_columna, tamano) and cabe
		if cabe or tamano <= Tipografia.MINIMA:
			for lado in columnas:
				for i in columnas[lado].size():
					var fila: PanelContainer = columnas[lado][i]
					add_child(fila)
					_filas[ORDEN[lado][i]] = fila
			break
		for lado in columnas:
			for fila in columnas[lado]:
				fila.free()
		tamano -= 1
	queue_redraw()

## Coloca las filas de una columna: cada una centrada en su hueco y, si se solapan, empujadas
## hacia abajo y luego hacia arriba desde el borde. Devuelve si caben sin tocarse.
func _repartir(filas: Array[PanelContainer], botones: Array, lado: String, ancho_columna: float, tamano: int) -> bool:
	const SEPARACION := 4.0
	var paso := size.y / filas.size()
	var x := 0.0 if lado == "izquierda" else size.x - ancho_columna
	var alto := 0.0
	for i in filas.size():
		var fila := filas[i]
		fila.size = Vector2(ancho_columna, alto_fila(botones[i], tamano, ancho_columna))
		fila.position = Vector2(x, paso * i + (paso - fila.size.y) * 0.5)
		alto += fila.size.y + (SEPARACION if i > 0 else 0.0)
	for i in range(1, filas.size()):
		var tope := filas[i - 1].position.y + filas[i - 1].size.y + SEPARACION
		filas[i].position.y = maxf(filas[i].position.y, tope)
	var fondo := size.y
	for i in range(filas.size() - 1, -1, -1):
		filas[i].position.y = minf(filas[i].position.y, fondo - filas[i].size.y)
		fondo = filas[i].position.y - SEPARACION
	return alto <= size.y and filas[0].position.y >= 0.0

## Alto de una fila medido con la fuente: el texto envuelto en el ancho que le deja el glifo.
func alto_fila(boton: int, tamano: int, ancho: float) -> float:
	var fuente: Font = Libro.SANS
	var glifo_texto := glifo(boton)
	var tamano_glifo := Tipografia.tamano(tamano - 2) if glifo_texto.length() > 2 else (tamano + 6 if boton == JOY_BUTTON_X else tamano)
	var ancho_glifo := maxf(tamano * 2.1, fuente.get_string_size(glifo_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_glifo).x + 12.0)
	var libre := maxf(20.0, ancho - 12.0 - 8.0 - ancho_glifo)
	var texto := fuente.get_multiline_string_size(rotulo_de(boton), HORIZONTAL_ALIGNMENT_LEFT, libre, tamano,
		-1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	# Como Label: líneas de la altura de la fuente separadas por el interlineado del tema (3).
	var linea := fuente.get_height(tamano)
	var lineas := maxi(1, roundi(texto.y / linea))
	return maxf(tamano * 1.6, lineas * linea + (lineas - 1) * 3.0) + 4.0

func _fila(boton: int, tamano: int, ancho: float, destacada: bool) -> PanelContainer:
	var fila := PanelContainer.new()
	fila.name = "Rotulo%d" % boton
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(_laton(), 0.22) if destacada else Color.TRANSPARENT
	fondo.border_color = _laton() if destacada else Color.TRANSPARENT
	fondo.set_border_width_all(2 if destacada else 0)
	fondo.set_corner_radius_all(8)
	fondo.content_margin_left = 6
	fondo.content_margin_right = 6
	fondo.content_margin_top = 2
	fondo.content_margin_bottom = 2
	fila.add_theme_stylebox_override("panel", fondo)
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	caja.alignment = BoxContainer.ALIGNMENT_BEGIN if ANCLAS[boton][1] == "derecha" else BoxContainer.ALIGNMENT_END
	fila.add_child(caja)
	var chip := Label.new()
	chip.name = "Glifo"
	chip.text = glifo(boton)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.custom_minimum_size = Vector2(tamano * 2.1, tamano * 1.6)
	chip.add_theme_font_override("font", Libro.SANS)
	var tamano_glifo := tamano + 6 if boton == JOY_BUTTON_X else tamano
	chip.add_theme_font_size_override("font_size", Tipografia.tamano(tamano - 2) if glifo(boton).length() > 2 else tamano_glifo)
	chip.add_theme_color_override("font_color", Color("17211a") if destacada else _tinta())
	var pastilla := StyleBoxFlat.new()
	pastilla.bg_color = _laton() if destacada else Color(_laton(), 0.18)
	pastilla.border_color = _laton()
	pastilla.set_border_width_all(1)
	pastilla.set_corner_radius_all(int(tamano * 0.8))
	pastilla.content_margin_left = 6
	pastilla.content_margin_right = 6
	chip.add_theme_stylebox_override("normal", pastilla)
	var texto := Label.new()
	texto.name = "Funcion"
	texto.text = rotulo_de(boton)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if ANCLAS[boton][1] == "derecha" else HORIZONTAL_ALIGNMENT_RIGHT
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.add_theme_font_override("font", Libro.SANS)
	texto.add_theme_font_size_override("font_size", tamano)
	var vacio := texto.text == "—"
	texto.add_theme_color_override("font_color", Color(_tinta(), 0.45) if vacio else (_laton() if destacada and not sobre_papel else _tinta()))
	if ANCLAS[boton][1] == "derecha":
		caja.add_child(chip)
		caja.add_child(texto)
	else:
		caja.add_child(texto)
		caja.add_child(chip)
	fila.custom_minimum_size.x = ancho
	fila.size = Vector2(ancho, 0)
	fila.reset_size()
	fila.size.x = ancho
	return fila

func _draw() -> void:
	var k := _escala()
	var tinta := _tinta()
	var laton := _laton()
	var cuerpo := Color("1b3027") if not sobre_papel else Color("e6d6b4")
	var detalle := Color(laton, 0.85)
	# Gatillos y botones superiores, detrás del cuerpo.
	for lado in [-1.0, 1.0]:
		_pieza_redonda(Rect2(-158 if lado < 0 else 94, -138, 64, 16), 7, Color(laton, 0.35), 0.0)
		_pieza_redonda(Rect2(-166 if lado < 0 else 86, -126, 80, 14), 6, detalle, 0.0)
	# Silueta: cuerpo y empuñaduras unidos en un solo contorno.
	var silueta := _silueta()
	draw_colored_polygon(silueta, cuerpo)
	var contorno := silueta.duplicate()
	contorno.append(silueta[0])
	draw_polyline(contorno, laton, 2.0, true)
	# Panel táctil, Crear y Opciones.
	_pieza_redonda(Rect2(-62, -96, 124, 62), 12, Color(cuerpo.lightened(0.08)), 0.0)
	_pieza_redonda(Rect2(-62, -96, 124, 62), 12, laton, 1.4, false)
	for x in [-80.0, 80.0]:
		_pieza_redonda(Rect2(x - 4, -96, 8, 18), 4, detalle, 0.0)
	# Líneas guía: en vertical desde el botón y en horizontal hasta su rótulo.
	var resaltado := boton_resaltado()
	for boton: int in _filas:
		var fila: Control = _filas[boton]
		var ancla := _punto(ANCLAS[boton][0])
		var izquierda: bool = ANCLAS[boton][1] == "izquierda"
		var destino := Vector2(fila.position.x + (fila.size.x if izquierda else 0.0), fila.position.y + fila.size.y * 0.5)
		var color := laton if boton == resaltado else Color(laton, 0.6)
		draw_polyline(PackedVector2Array([ancla, Vector2(ancla.x, destino.y), destino]), color, 2.0 if boton == resaltado else 1.0, true)
	# Cruceta.
	var cruz := Vector2(-112, -46)
	for direccion: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var c := cruz + direccion * 14
		_pieza_redonda(Rect2(c - Vector2(8, 8), Vector2(16, 16)), 3, detalle, 0.0)
	# Botones de cara con sus figuras.
	for boton in [JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_A]:
		var p := _punto(ANCLAS[boton][0])
		draw_circle(p, 12 * k, cuerpo.lightened(0.12))
		draw_arc(p, 12 * k, 0, TAU, 28, laton, 1.4, true)
		_figura(boton, p, 6 * k, tinta)
	# Sticks, botón central y micrófono.
	for x in [-58.0, 58.0]:
		var p := _punto(Vector2(x, 2))
		draw_circle(p, 23 * k, cuerpo.darkened(0.25))
		draw_arc(p, 23 * k, 0, TAU, 40, laton, 1.4, true)
		draw_arc(p, 15 * k, 0, TAU, 32, Color(laton, 0.55), 1.0, true)
	draw_circle(_punto(Vector2(0, 2)), 7 * k, Color(laton, 0.6))
	_pieza_redonda(Rect2(-9, 16, 18, 5), 2.5, Color(laton, 0.5), 0.0)
	# Puntos de las guías y aro en el botón destacado, encima de todo.
	for boton: int in _filas:
		if not boton in [JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_A]:
			draw_circle(_punto(ANCLAS[boton][0]), 2.6 if boton == resaltado else 2.0, laton)
	if resaltado >= 0 and ANCLAS.has(resaltado):
		draw_arc(_punto(ANCLAS[resaltado][0]), 18 * k, 0, TAU, 40, laton, 2.5, true)

## Contorno del mando en el lienzo: un rectángulo redondeado unido a dos empuñaduras.
func _silueta() -> PackedVector2Array:
	var cuerpo := PackedVector2Array()
	var rect := Rect2(-150, -100, 300, 122)
	var radio := 44.0
	var esquinas := [
		[Vector2(rect.end.x - radio, rect.position.y + radio), -PI / 2.0],
		[Vector2(rect.end.x - radio, rect.end.y - radio), 0.0],
		[Vector2(rect.position.x + radio, rect.end.y - radio), PI / 2.0],
		[Vector2(rect.position.x + radio, rect.position.y + radio), PI],
	]
	for esquina in esquinas:
		for i in range(9):
			var a: float = esquina[1] + PI / 2.0 * i / 8.0
			cuerpo.append(esquina[0] + Vector2(cos(a), sin(a)) * radio)
	var union := cuerpo
	for lado in [-1.0, 1.0]:
		var grip := PackedVector2Array()
		for i in range(36):
			var a := TAU * i / 36.0
			grip.append(Vector2(110 * lado, 44) + Vector2(cos(a) * 46, sin(a) * 74).rotated(0.32 * lado))
		var unidas := Geometry2D.merge_polygons(union, grip)
		if not unidas.is_empty():
			union = unidas[0]
	var lienzo := PackedVector2Array()
	for p in union:
		lienzo.append(_punto(p))
	return lienzo

func _pieza_redonda(rect: Rect2, radio: float, color: Color, grosor: float, relleno := true) -> void:
	var k := _escala()
	var r := Rect2(_punto(rect.position) - Vector2(grosor, grosor), rect.size * k + Vector2(grosor, grosor) * 2)
	var estilo := StyleBoxFlat.new()
	estilo.set_corner_radius_all(int((radio * k) + grosor))
	estilo.anti_aliasing = true
	if relleno:
		estilo.bg_color = color
	else:
		estilo.bg_color = Color.TRANSPARENT
		estilo.border_color = color
		estilo.set_border_width_all(maxi(1, roundi(grosor)))
	draw_style_box(estilo, r)

func _figura(boton: int, p: Vector2, r: float, color: Color) -> void:
	match boton:
		JOY_BUTTON_Y:
			draw_polyline(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.9, r * 0.6), p + Vector2(-r * 0.9, r * 0.6), p + Vector2(0, -r)]), color, 1.4, true)
		JOY_BUTTON_B:
			draw_arc(p, r * 0.8, 0, TAU, 20, color, 1.4, true)
		JOY_BUTTON_X:
			draw_rect(Rect2(p - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), color, false, 1.4)
		JOY_BUTTON_A:
			draw_line(p + Vector2(-r, -r) * 0.7, p + Vector2(r, r) * 0.7, color, 1.4, true)
			draw_line(p + Vector2(r, -r) * 0.7, p + Vector2(-r, r) * 0.7, color, 1.4, true)
