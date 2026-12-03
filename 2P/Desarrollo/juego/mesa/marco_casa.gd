extends Control
## Filetes y esquinas del mobiliario del Custodio; no captura entrada.

var filetes := true
const ORO := Color("a78b58")

## Los cuatro esquineros grabados dentro de `rect`, sobre cualquier CanvasItem.
static func dibujar_esquinas(lienzo: CanvasItem, rect: Rect2, oro := ORO, inset := 10.0) -> void:
	var a := rect.position + Vector2(inset, inset)
	var b := rect.end - Vector2(inset, inset)
	var centro := rect.get_center()
	for esquina in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), b]:
		var direccion := Vector2(1 if esquina.x < centro.x else -1, 1 if esquina.y < centro.y else -1)
		lienzo.draw_line(esquina, esquina + Vector2(34 * direccion.x, 0), oro, 1.0, true)
		lienzo.draw_line(esquina, esquina + Vector2(0, 34 * direccion.y), oro, 1.0, true)
		lienzo.draw_line(esquina + Vector2(7 * direccion.x, 0), esquina + Vector2(0, 7 * direccion.y), oro, 1.0, true)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	dibujar_esquinas(self, Rect2(Vector2.ZERO, size))
	if filetes:
		draw_line(Vector2(32, 83), Vector2(size.x - 32, 83), Color("526043"), 1.0, true)
		draw_line(Vector2(32, size.y - 83), Vector2(size.x - 32, size.y - 83), Color("526043"), 1.0, true)
