extends Control
## Plano de la sala y posición real del visitante. M amplía la sala con sus puntos y salidas.

signal alternar_solicitado

const Libro := preload("res://casino/interfaz/libro.gd")
const AREA := Rect2(1136, 64, 208, 143)
const PLANO := Rect2(1148, 76, 184, 102)
const MUNDO := Vector2(1280, 720)
const NOMBRES := {
	"entrada": "Entrada",
	"vestibulo": "Vestíbulo",
	"pasillo_custodio": "Pasillo I",
	"pasillo_recaudador": "Pasillo II",
	"pasillo_coleccionista": "Pasillo III",
	"pasillo_dueno": "Pasillo IV",
	"custodio": "Custodio",
	"recaudador": "Recaudador",
	"coleccionista": "Coleccionista",
	"dueno": "Dueño",
	"tienda": "Gabinete",
	"salida": "Salida",
}
## Zona del panel ampliado donde se dibuja la sala, con su proporción.
const SALA_AMPLIADA := Rect2(170, 180, 1100, 440)
const CIERRE := Rect2(520, 665, 400, 44)
const CONEXION := Color("a78b59")
const PAPEL := Color("f4e5c8")

var ampliado := false:
	set(valor):
		ampliado = valor
		queue_redraw()
var _sala := ""
var _posicion := Vector2.ZERO
var _puntos: Array[Dictionary] = []
var _superadas := 0
var _recibida := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	accessibility_name = "Plano del casino"
	DispositivoEntrada.cambiado.connect(queue_redraw)

func _has_point(punto: Vector2) -> bool:
	return (CIERRE if ampliado else AREA).has_point(punto)

func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed:
		accept_event()
		alternar_solicitado.emit()

func presentar(sala: String, posicion: Vector2, puntos: Array[Dictionary], campana: CampanaCasino) -> void:
	if sala == _sala and posicion == _posicion and puntos == _puntos and campana.superadas == _superadas and campana.recibida == _recibida:
		return
	_sala = sala
	_posicion = posicion
	_puntos = puntos
	_superadas = campana.superadas
	_recibida = campana.recibida
	queue_redraw()

func _draw() -> void:
	if ampliado:
		_dibujar_plano()
	elif not _sala.is_empty():
		_dibujar_sala()

func _dibujar_sala() -> void:
	var pergamino := Color("dfcba4")
	var tinta := Color("493a2c")
	draw_rect(AREA.grow(3), Color(0.095, 0.06, 0.035, 0.72))
	draw_rect(AREA, pergamino)
	draw_rect(AREA.grow(-4), Color("87653c"), false, 1)
	var aguja := Vector2(AREA.end.x - 20, AREA.position.y + 20)
	draw_colored_polygon(PackedVector2Array([aguja + Vector2(0, -8), aguja + Vector2(-4, 5), aguja + Vector2(0, 3), aguja + Vector2(4, 5)]), tinta)
	var factor := PLANO.size / MUNDO
	var limites := PlanoSalas.limites(_sala)
	var suelo := Rect2(PLANO.position + limites.position * factor, limites.size * factor)
	draw_rect(suelo, Color("c4ad83"))
	draw_rect(suelo, Color("6f5637"), false, 1)
	for i in range(1, 5):
		var x := lerpf(suelo.position.x, suelo.end.x, i / 5.0)
		draw_line(Vector2(x, suelo.position.y), Vector2(x, suelo.end.y), Color(0.31, 0.24, 0.14, 0.14), 1)
	for mueble: Rect2 in PlanoSalas.MUEBLES.get(_sala, {}).values():
		draw_rect(Rect2(PLANO.position + mueble.position * factor, mueble.size * factor), Color("a48761"))
	for punto in _puntos:
		var pos := PLANO.position + Vector2(punto.pos) * factor
		if punto.tipo in ["puerta", "salida", "casa"]:
			draw_rect(Rect2(pos - Vector2.ONE * 2.5, Vector2.ONE * 5), Libro.ORO if punto.tipo == "casa" else tinta)
		else:
			draw_circle(pos, 2.2, Color("77502c"), true, -1, true)
	var jugador := PLANO.position + _posicion * factor
	draw_circle(jugador, 5, tinta)
	draw_circle(jugador, 3.3, Color("f7e6be"))
	var rotulo := Acciones.aviso("Plano", Acciones.MAPA)
	draw_string(Libro.SANS, Vector2(AREA.position.x, 195), rotulo, HORIZONTAL_ALIGNMENT_CENTER, AREA.size.x, 17, tinta)

## Plano ampliado (M): solo la sala en la que está el visitante, con sus muebles, lo que se puede
## examinar o hablar y adónde lleva cada puerta. El recorrido entero ya no se dibuja: se pidió ver
## la sala, no todo el casino.
func _dibujar_plano() -> void:
	draw_rect(Rect2(0, 0, 1440, 810), Color(0.02, 0.05, 0.04, 0.82))
	var panel := Rect2(113, 90, 1214, 629)
	draw_rect(panel, Color(0.04, 0.12, 0.09, 0.92))
	draw_rect(panel, CONEXION, false, 1.5)
	preload("res://mesa/marco_casa.gd").dibujar_esquinas(self, panel)
	if _sala.is_empty():
		return
	var escala := Tipografia.escala()
	draw_string(Libro.SERIF, Vector2(160, 155), str(CampanaCasino.NOMBRES.get(_sala, NOMBRES.get(_sala, _sala))), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(38 * minf(escala, 1.2)), PAPEL)
	draw_string(Libro.SANS, Vector2(680, 150), "◆ Objetivo: %s" % NOMBRES.get(_objetivo(), ""), HORIZONTAL_ALIGNMENT_RIGHT, 600, Tipografia.lectura(18, escala), Libro.ORO)
	var caja := SALA_AMPLIADA
	var limites := PlanoSalas.limites(_sala)
	var factor := minf(caja.size.x / limites.size.x, caja.size.y / limites.size.y)
	var origen := caja.position + (caja.size - limites.size * factor) / 2.0 - limites.position * factor
	var a_plano := func(pos: Vector2) -> Vector2: return origen + pos * factor
	var suelo := Rect2(a_plano.call(limites.position), limites.size * factor)
	draw_rect(suelo, Color("c4ad83"))
	# UI-05: pergamino arquitectónico: tarima tenue, doble filete al suelo y aguja de norte.
	var veta := Color(0.31, 0.24, 0.14, 0.12)
	var paso := 46.0
	var x_tabla := suelo.position.x + paso
	while x_tabla < suelo.end.x - 2:
		draw_line(Vector2(x_tabla, suelo.position.y), Vector2(x_tabla, suelo.end.y), veta, 1)
		x_tabla += paso
	var fila := 0
	var y_tabla := suelo.position.y + paso * 2
	while y_tabla < suelo.end.y - 2:
		var desfase := paso * (0.5 if fila % 2 == 0 else 0.0)
		var x_junta := suelo.position.x + desfase + paso
		while x_junta < suelo.end.x - 2:
			draw_line(Vector2(x_junta - paso, y_tabla), Vector2(x_junta, y_tabla), Color(veta, 0.08), 1)
			x_junta += paso * 2
		y_tabla += paso * 2
		fila += 1
	draw_rect(suelo, Color("6f5637"), false, 2)
	draw_rect(suelo.grow(-6), Color(0.43, 0.34, 0.22, 0.45), false, 1)
	for mueble: Rect2 in PlanoSalas.MUEBLES.get(_sala, {}).values():
		draw_rect(Rect2(a_plano.call(mueble.position), mueble.size * factor), Color("a48761"))
	var tinta := Color("2c2218")
	var aguja := Vector2(suelo.end.x - 28, suelo.position.y + 30)
	draw_circle(aguja, 15, Color(0.43, 0.34, 0.22, 0.6), false, 1, true)
	draw_colored_polygon(PackedVector2Array([aguja + Vector2(0, -13), aguja + Vector2(-6, 7), aguja + Vector2(0, 4), aguja + Vector2(6, 7)]), tinta)
	draw_string(Libro.SANS, aguja + Vector2(-4, -17), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tinta)
	for punto in _puntos:
		var pos: Vector2 = a_plano.call(Vector2(punto.pos))
		var rotulo := _rotulo_punto(punto)
		if punto.tipo in ["puerta", "salida", "casa"]:
			# H-08: «Volver a casa» es una salida (dorada), no un punto que examinar.
			draw_rect(Rect2(pos - Vector2.ONE * 7, Vector2.ONE * 14), Libro.ORO if punto.tipo == "casa" else tinta)
			draw_rect(Rect2(pos - Vector2.ONE * 7, Vector2.ONE * 14), tinta if punto.tipo == "casa" else Libro.ORO, false, 2)
		else:
			draw_circle(pos, 7, Color("77502c"), true, -1, true)
			draw_circle(pos, 7, PAPEL, false, 2, true)
		_rotular(rotulo, pos, suelo)
	var jugador: Vector2 = a_plano.call(_posicion)
	draw_circle(jugador, 11, tinta)
	draw_circle(jugador, 7, Color("f7e6be"))
	_centrar("•  Estás aquí      ■  Puerta o salida      ●  Se puede examinar o hablar", Vector2(720, 652), 1000, Tipografia.lectura(16, escala))
	_centrar(Acciones.aviso("Volver", Acciones.VOLVER), Vector2(720, 694), CIERRE.size.x, Tipografia.lectura(16, escala))

## Qué dice cada punto del plano ampliado: adónde lleva una puerta o qué se hace en él.
func _rotulo_punto(punto: Dictionary) -> String:
	var destino := str(punto.get("destino", ""))
	if punto.tipo in ["puerta", "salida"]:
		if punto.tipo == "salida":
			return "Portón"
		return "→ %s" % NOMBRES.get(destino, destino)
	match str(punto.tipo):
		"casa": return "↓ Salida · Volver a casa"
		"mesa": return "Mesa del crupier"
		"anfitriona": return "La anfitriona"
		"tienda": return "Vitrina"
	return str(punto.get("accion", ""))

## Rótulo junto al punto, con fondo oscuro para leerse sobre el suelo y sin salirse de la sala.
func _rotular(texto: String, pos: Vector2, suelo: Rect2) -> void:
	if texto.is_empty():
		return
	var puntos := Tipografia.lectura(16)
	var tamano := Libro.SANS.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, puntos) + Vector2(12, 6)
	var esquina := pos + Vector2(12, -tamano.y / 2.0)
	if esquina.x + tamano.x > suelo.end.x:
		esquina.x = pos.x - 12 - tamano.x
	esquina.y = clampf(esquina.y, suelo.position.y + 2, suelo.end.y - tamano.y - 2)
	draw_rect(Rect2(esquina, tamano), Color(0.07, 0.12, 0.09, 0.86))
	draw_string(Libro.SANS, esquina + Vector2(6, tamano.y - 8), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, puntos, PAPEL)

func _objetivo() -> String:
	if not _recibida:
		return "vestibulo"
	return CampanaCasino.MESAS[_superadas] if _superadas < CampanaCasino.MESAS.size() else "salida"

func _centrar(texto: String, centro: Vector2, ancho: float, tamano: int, color := PAPEL) -> void:
	draw_string(Libro.SANS, centro - Vector2(ancho / 2, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, tamano, color)
