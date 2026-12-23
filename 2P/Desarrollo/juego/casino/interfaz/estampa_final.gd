extends Control
## Un grabado por decisión. El balance queda detrás hasta que el lector avance.
const Libro := preload("res://casino/interfaz/libro.gd")
const GRABADOS := preload("res://historia/ilustraciones/desenlaces.png")
const TINTA := Color("090b0b")
const METAL := Color("ad9061")
const FINALES := {
	"propias": [0, "BUEN FINAL", "Recobré mis veintisiete años. Hasta la quemadura del pulgar volvió a su sitio.", Color("87dfbe")],
	"todas": [1, "MAL FINAL", "Me quedé con los años de todos. Cada ficha susurra un nombre.", Color("ef896c")],
	"ninguna": [2, "FINAL AGRIDULCE", "Salí libre, con las manos de un hombre mayor. Corvera vivió mis años sin mí.", Color("f1c174")],
	"b": [3, "MAL FINAL", "Creí que la silla era el premio. La cadena está debajo de la mesa.", Color("f47862")],
	"c": [4, "FINAL TRÁGICO", "No entregué el sobre. A mis ochenta y un años, la Casa llamó por última vez.", Color("c2cde5")],
	"d": [5, "BUEN FINAL  ·  SECRETO", "Vera me tomó la mano. Por la puerta de servicio salimos los dos.", Color("8be0c2")],
}
## La tienda de sombreros solo aparece en el guion (§14.1) si Klein aceptó por el taller.
const MEMORIA_TALLER := "Salí libre. Donde estaba mi taller venden sombreros desde hace treinta años."
var indice: int
var acento: Color
var _libro: Libro
var _salir: Callable

func presentar(libro: Libro, final_id: String, decision: String, motivo := "") -> void:
	_libro = libro
	_salir = libro.cierre
	var datos: Array = FINALES.get(decision, FINALES.ninguna) if final_id == "a" else FINALES[final_id]
	var memoria: String = MEMORIA_TALLER if datos == FINALES.ninguna and motivo == "taller" else datos[2]
	indice = datos[0]
	acento = datos[3]
	name = "Estampa"
	libro.lista.get_parent().hide()
	libro.add_child(self)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -720
	offset_right = 720
	offset_top = -405
	offset_bottom = 405
	libro.cierre = _balance
	var escala := libro.escala_texto
	_texto("Veredicto", datos[1], 16, 68, 48, acento, true)
	_texto("Memoria", "«%s»" % memoria, 84, 60, roundi(21 * escala), Libro.PAPEL, false)
	_texto("Titulo", libro.nombre.text, 615, 78, 55, acento, true)
	var abrir := Button.new()
	abrir.name = "Balance"
	abrir.text = "Ver balance y créditos   ›"
	abrir.position = Vector2(493, 703)
	abrir.size = Vector2(454, 58)
	abrir.add_theme_font_override("font", Libro.SANS)
	abrir.add_theme_font_size_override("font_size", roundi(21 * escala))
	for estado in ["normal", "pressed", "hover"]:
		var activo: bool = estado != "normal"
		abrir.add_theme_stylebox_override(estado, Libro.caja(Color("181916") if activo else TINTA, METAL if activo else Color.TRANSPARENT))
		abrir.add_theme_color_override("font_" + estado + "_color", Libro.PAPEL)
	var foco := Libro.caja(Color("27231d"), acento)
	foco.set_border_width_all(2)
	abrir.add_theme_stylebox_override("focus", foco)
	add_child(abrir)
	abrir.pressed.connect(_balance)
	abrir.grab_focus()

func _balance() -> void:
	_libro.cierre = _salir
	_libro.lista.get_parent().show()
	hide()
	_libro.primero.grab_focus()
	queue_free()

func _texto(id: String, texto: String, y: int, alto: int, puntos: int, color: Color, serif: bool) -> void:
	var l := Libro.rotulo(texto, puntos, color, serif)
	l.name = id
	l.position = Vector2(105, y)
	l.size = Vector2(1230, alto)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1440, 810), TINTA)
	for margen in [12, 17, 35, 39]:
		draw_rect(Rect2(margen, margen, 1440 - margen * 2, 810 - margen * 2), Color(METAL, 0.58), false, 1.0, true)
	# El escape del reloj rodea la estampa. Sus agujas se detienen en la última campanada.
	var centro := Vector2(720, 382)
	for lado in [-1, 1]:
		for radio in [290, 298, 316]:
			var inicio := 0.0 if lado == 1 else PI
			draw_arc(centro, radio, inicio - 0.77, inicio + 0.77, 88, Color(METAL, 0.54), 1, true)
		for i in range(-27, 28):
			var dir := Vector2(lado, 0).rotated(i * 0.028)
			draw_line(centro + dir * 299, centro + dir * (316 if i % 3 == 0 else 308), METAL, 1, true)
		for y in [1, -1]:
			var esquina := Vector2(720 + lado * 676, 405 + y * 361)
			var hacia := Vector2(-lado, -y)
			_adorno(esquina, hacia)
			_adorno(esquina, hacia, true)
		var punto := centro + Vector2(345 * lado, 0)
		draw_line(punto, centro + Vector2(589 * lado, 0), Color(METAL,0.6), 1, true)
		for n in [0, 26, 48, 244]:
			var p := punto + Vector2(n * lado, 0)
			var d := 10.0 if n == 0 else 4.0
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,d),p+Vector2(d,0),p-Vector2(0,d),p-Vector2(d,0)]), acento)
	draw_rect(Rect2(378, 12, 684, 72), TINTA)
	for m in [0, 5]:
		draw_rect(Rect2(378+m, 12+m, 684-2*m, 72-2*m), METAL, false, 1, true)
	var destino := Rect2(494, 156, 452, 452)
	for m in [5, 10]:
		draw_rect(destino.grow(m), METAL, false, 1, true)
	var origen := Vector2(indice % 3, floori(indice / 3.0)) * 512 + Vector2(5, 5)
	draw_texture_rect_region(GRABADOS, destino, Rect2(origen, Vector2(502, 502)))

func _adorno(p: Vector2, dir: Vector2, vertical := false) -> void:
	var eje := Vector2(0, dir.y) if vertical else Vector2(dir.x, 0)
	var normal := dir - eje
	var ultimo := p
	for i in range(1, 141):
		var t := i / 140.0
		var actual := p + eje * (t * 230) + normal * (4 + 31 * (1-t) * absf(sin(t * PI * 2.0)))
		draw_line(ultimo, actual, METAL, 1.5, true)
		if i % 12 == 0:
			var largo := (1.1 - t) * 22
			var punta := actual + (eje * 1.4 + normal) * largo
			var mitad := (actual + punta) / 2
			draw_colored_polygon(PackedVector2Array([actual, mitad + normal * largo * 0.35, punta, mitad - normal * largo * 0.35]), METAL)
		ultimo = actual
