extends Control
## Plano de la sala y posición real del visitante. M alterna la vista de todo el casino.

const Libro := preload("res://casino/interfaz/libro.gd")
const AREA := Rect2(1136, 64, 208, 143)
const PLANO := Rect2(1148, 76, 184, 102)
const MUNDO := Vector2(1280, 720)
const CENTROS := {
	"entrada": Vector2(215, 442),
	"vestibulo": Vector2(408, 442),
	"pasillo_custodio": Vector2(604, 442),
	"pasillo_recaudador": Vector2(800, 442),
	"pasillo_coleccionista": Vector2(996, 442),
	"pasillo_dueno": Vector2(1192, 442),
	"custodio": Vector2(604, 281),
	"recaudador": Vector2(800, 281),
	"coleccionista": Vector2(996, 281),
	"dueno": Vector2(1192, 281),
	"tienda": Vector2(800, 588),
	"salida": Vector2(1192, 182),
}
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
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = "Plano del casino"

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
		if punto.tipo in ["puerta", "salida"]:
			draw_rect(Rect2(pos - Vector2.ONE * 2.5, Vector2.ONE * 5), tinta)
		else:
			draw_circle(pos, 2.2, Color("77502c"), true, -1, true)
	var jugador := PLANO.position + _posicion * factor
	draw_circle(jugador, 5, tinta)
	draw_circle(jugador, 3.3, Color("f7e6be"))
	var rotulo := Acciones.rotulo_previo("Plano", Acciones.MAPA)
	draw_string(Libro.SANS, Vector2(AREA.position.x, 195), rotulo, HORIZONTAL_ALIGNMENT_CENTER, AREA.size.x, 17, tinta)

func _dibujar_plano() -> void:
	draw_rect(Rect2(0, 0, 1440, 810), Color(0.02, 0.05, 0.04, 0.82))
	var panel := Rect2(113, 90, 1214, 629)
	draw_rect(panel, Color(0.04, 0.12, 0.09, 0.92))
	draw_rect(panel, CONEXION, false, 1.5)
	draw_string(Libro.SERIF, Vector2(160, 155), "Plano del casino", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, PAPEL)
	_unir("entrada", "vestibulo")
	_unir("dueno", "salida")
	for sala: String in PlanoGaleria.PADRE:
		_unir(sala, PlanoGaleria.PADRE[sala])
	for i in range(1, PlanoGaleria.ORDEN.size()):
		_unir(PlanoGaleria.ORDEN[i - 1], PlanoGaleria.ORDEN[i])
	for sala: String in CENTROS:
		var centro: Vector2 = CENTROS[sala]
		var caja := Rect2(centro - Vector2(77, 22), Vector2(154, 44))
		var indice := CampanaCasino.MESAS.find(sala)
		var objetivo := sala == _objetivo()
		var superada := indice >= 0 and indice < _superadas
		var cerrada := (indice >= 0 and (not _recibida or indice > _superadas)) or int(CampanaCasino.ACCESO.get(sala, 0)) > _superadas
		cerrada = cerrada or (sala == "salida" and _superadas < 4) or (sala == "entrada" and _recibida)
		var borde := Libro.ORO if sala == _sala or objetivo else CONEXION
		var fondo_caja := Color("453721") if objetivo else (Color("203d31") if superada else Color("132b24"))
		draw_rect(caja, fondo_caja)
		draw_rect(caja, borde, false, 2 if sala == _sala or objetivo else 1)
		var marca := "◆ " if objetivo else ("✓ " if superada else ("× " if cerrada else ""))
		_centrar(marca + str(NOMBRES[sala]), centro + Vector2(0, 5), caja.size.x, 17, Color("adad97") if cerrada else PAPEL)
		if sala == _sala:
			draw_circle(caja.position + Vector2(8, 8), 3, PAPEL, true, -1, true)
	_centrar("◆ Objetivo     ✓ Superada     × Cerrada     • Estás aquí", Vector2(720, 631), 580, 16)
	_centrar("%s / %s · Volver" % [Acciones.tecla(Acciones.MAPA), Acciones.tecla(Acciones.VOLVER)], Vector2(720, 674), 250, 16)

func _unir(origen: String, destino: String) -> void:
	draw_line(CENTROS[origen], CENTROS[destino], CONEXION, 2, true)

func _objetivo() -> String:
	if not _recibida:
		return "vestibulo"
	return CampanaCasino.MESAS[_superadas] if _superadas < CampanaCasino.MESAS.size() else "salida"

func _centrar(texto: String, centro: Vector2, ancho: float, tamano: int, color := PAPEL) -> void:
	draw_string(Libro.SANS, centro - Vector2(ancho / 2, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, tamano, color)
