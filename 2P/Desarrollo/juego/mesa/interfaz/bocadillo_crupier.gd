extends Control
## Bocadillo de reacción del crupier junto a su retrato (I6-10). No recibe clics ni foco: la
## mano sigue en manos del jugador. Desaparece a los 3 s o con la siguiente acción.

const Piezas := preload("res://mesa/piezas_mesa.gd")
const DURACION := 3.0
const ANCHO := 336.0
const FUNDIDO := 0.16
const ESTILOS_TONO := {
	"neutral": {"fondo": Color(0.95, 0.90, 0.79, 0.97), "borde": Color("d5b578"), "nombre": Color("6b5426")},
	"triunfo": {"fondo": Color(0.98, 0.94, 0.82, 0.98), "borde": Color("f0c96e"), "nombre": Color("7a5514")},
	"tension": {"fondo": Color(0.97, 0.89, 0.85, 0.98), "borde": Color("cf7366"), "nombre": Color("7d2e24")},
	"misterio": {"fondo": Color(0.93, 0.89, 0.95, 0.98), "borde": Color("b98ec4"), "nombre": Color("583666")},
}

var nombre: Label
var texto: Label
var _fondo: Panel
var _cola: Polygon2D
var _restante := 0.0
var _duracion := DURACION
var _tono_actual := "neutral"
var _desplazamiento_y := 0.0
var movimiento_reducido := false

func _ready() -> void:
	name = "BocadilloCrupier"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	_fondo = Panel.new()
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.95, 0.9, 0.79, 0.97)
	estilo.border_color = Piezas.ORO
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	_fondo.add_theme_stylebox_override("panel", estilo)
	add_child(_fondo)
	_cola = Polygon2D.new()
	_cola.color = estilo.bg_color
	add_child(_cola)
	nombre = Piezas.etiqueta(self, "", Rect2(14, 8, ANCHO - 28, 18), 12, Color("6b5426"))
	texto = Piezas.etiqueta(self, "", Rect2(14, 26, ANCHO - 28, 40), 16, Color("1d2a22"))
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide()

## Muestra la línea del crupier; la anterior se sustituye. `tono` contextualiza el borde y fondo.
func mostrar(quien: String, linea: String, tono := "neutral") -> void:
	_tono_actual = tono if ESTILOS_TONO.has(tono) else "neutral"
	var paleta: Dictionary = ESTILOS_TONO[_tono_actual]
	var estilo := _fondo.get_theme_stylebox("panel") as StyleBoxFlat
	if estilo != null:
		estilo.bg_color = paleta.fondo
		estilo.border_color = paleta.borde
	_cola.color = paleta.fondo
	nombre.add_theme_color_override("font_color", paleta.nombre)
	nombre.text = quien.to_upper()
	texto.size = Vector2(ANCHO - 28, 0)
	texto.text = linea
	# El interlineado del tema también ocupa alto: sin él, una línea de tres renglones perdía el último.
	var renglon := texto.get_line_height() + texto.get_theme_constant("line_spacing")
	var alto := float(texto.get_line_count() * renglon + 4)
	texto.size.y = alto
	size = Vector2(ANCHO, 26 + alto + 12)
	_fondo.size = size
	# La cola apunta hacia abajo, hacia el rostro del retrato.
	_cola.polygon = PackedVector2Array([Vector2(ANCHO * 0.38, size.y - 1), Vector2(ANCHO * 0.38 + 22, size.y - 1), Vector2(ANCHO * 0.38 + 6, size.y + 14)])
	_duracion = clampf(2.4 + linea.length() * 0.035, DURACION, 5.5)
	_restante = _duracion
	_desplazamiento_y = 0.0 if movimiento_reducido else 8.0
	_aplicar_desplazamiento(_desplazamiento_y)
	modulate.a = 1.0 if movimiento_reducido else 0.0
	show()

func ocultar() -> void:
	_restante = 0.0
	_desplazamiento_y = 0.0
	_aplicar_desplazamiento(0.0)
	hide()

func _aplicar_desplazamiento(dy: float) -> void:
	_fondo.position.y = dy
	_cola.position.y = dy
	nombre.position.y = 8.0 + dy
	texto.position.y = 26.0 + dy

func _process(delta: float) -> void:
	if not visible:
		return
	_restante -= delta
	if _restante <= 0.0:
		_aplicar_desplazamiento(0.0)
		hide()
	elif movimiento_reducido:
		modulate.a = 1.0
		_aplicar_desplazamiento(0.0)
	else:
		var progreso_entrada := clampf((_duracion - _restante) / FUNDIDO, 0.0, 1.0)
		modulate.a = clampf(minf(_duracion - _restante, _restante) / FUNDIDO, 0.0, 1.0)
		_aplicar_desplazamiento(lerpf(8.0, 0.0, progreso_entrada))
