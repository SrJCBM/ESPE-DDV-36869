extends RichTextLabel
## Resalta términos completos del Libro de la casa en los textos de detalle.

const Libro := preload("res://casino/interfaz/libro.gd")
const TERMINOS := {
	"Umbral": "Superar este tope al plantarte causa Quiebra.",
	"Campanada": "Cada una te permite iniciar una mano en la mesa.",
	"Máscara": "Su valor se oculta hasta plantarte o usar la Lente.",
	"Garantía": "Trato que ofrece el Recaudador antes de su mesa.",
	"Comisión": "Una ficha por pedir tras el reparto del Recaudador.",
	"Pasiva": "Reliquia que actúa sola al cumplir su condición.",
	"Consumible": "Objeto que se gasta al usarlo, como la Lente de humo.",
}

static var _palabras := RegEx.create_from_string(
	"(?i)\\b(?:umbrales|umbral|campanadas?|máscaras?|garantías?|comisión|comisiones|pasivas?|consumibles?)\\b")

func _init() -> void:
	fit_content = true
	scroll_active = false
	bbcode_enabled = true
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_override("normal_font", Libro.SANS)

func presentar(contenido: String, puntos: int, color: Color) -> void:
	add_theme_font_size_override("normal_font_size", Tipografia.lectura(puntos))
	add_theme_color_override("default_color", color)
	var formato := ""
	var inicio := 0
	for palabra in _palabras.search_all(contenido):
		formato += contenido.substr(inicio, palabra.get_start() - inicio).replace("[", "[lb]")
		formato += "[color=#%s]%s[/color]" % [Libro.ORO.to_html(false), palabra.get_string()]
		inicio = palabra.get_end()
	text = formato + contenido.substr(inicio).replace("[", "[lb]")
