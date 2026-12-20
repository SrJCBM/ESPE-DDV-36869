extends ScrollContainer
## Selector visual de cartas para los servicios de baraja (I4-01). Muestra el cambio previsto
## en cada carta; las no elegibles siguen siendo enfocables y explican su motivo.

const Libro := preload("res://casino/interfaz/libro.gd")
const ACENTOS := preload("res://cartas/carta_ui.gd").ACENTOS
const ARTE := preload("res://cartas/carta_ui.gd").ARTE

signal carta_elegida(carta: CartaEnPartida)
signal motivo_consultado(texto: String)

var rejilla := GridContainer.new()
var botones: Array[Button] = []
var audio: AudioCasino

func _init() -> void:
	name = "SelectorCartas"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	clip_contents = true
	# Tres columnas: con la letra mínima de 16, cuatro no caben en el marco de la vitrina.
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 6)
	rejilla.add_theme_constant_override("v_separation", 6)
	add_child(rejilla)
	Libro.estilizar_desplazamiento(self)

## UI-01: celda con esquinas de 5 px, bisel inferior y el borde izquierdo del color del palo.
## StyleBoxFlat tiene un solo color de borde: el acento del palo es un filete propio encima
## del borde izquierdo (ver presentar).
static func _celda(fondo: Color, borde: Color, bisel := 2) -> StyleBoxFlat:
	var estilo := Libro.caja_boton(fondo, borde, 7, bisel)
	estilo.content_margin_right = 7
	estilo.set_corner_radius_all(5)
	estilo.border_width_left = 3
	return estilo

func presentar(servicio: String, campana: CampanaCasino) -> void:
	for boton in botones:
		rejilla.remove_child(boton)
		boton.queue_free()
	botones.clear()
	for carta in campana.baraja:
		var motivo := campana.impedimento(servicio, carta)
		# Sin saldo, el motivo de la carta sería el mismo para todas: se informa en el detalle.
		if motivo == "Fichas insuficientes.": motivo = ""
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(116, 58)
		var valor := carta.definicion.valor_impreso
		var vista := str(valor)
		if motivo.is_empty():
			match servicio:
				"subir": vista = "%s → %s" % [valor, valor + 1]
				"bajar": vista = "%s → %s" % [valor, valor - 1]
				"eliminar": vista = "%s → ∅" % valor
		boton.text = "%s\n%s" % [vista, Palos.NOMBRES.get(carta.definicion.palo, "")]
		boton.icon = ARTE.get(carta.definicion.palo)
		boton.expand_icon = true
		boton.add_theme_constant_override("icon_max_width", 20)
		boton.add_theme_constant_override("h_separation", 4)
		boton.add_theme_font_size_override("font_size", Tipografia.MINIMA)
		var acento: Color = ACENTOS.get(carta.definicion.palo, Libro.ORO)
		boton.add_theme_stylebox_override("normal", _celda(Color("2a1c12"), Color("6b5634")))
		var foco := _celda(Color("3a2818"), Color("e2c27e"))
		boton.add_theme_stylebox_override("focus", foco)
		boton.add_theme_stylebox_override("hover", foco)
		boton.add_theme_stylebox_override("pressed", _celda(Color("3a2818"), Color("e2c27e"), 1))
		boton.add_theme_stylebox_override("disabled", _celda(Color("1a120b"), Color("3d3122")))
		var filo := ColorRect.new()
		filo.name = "AcentoPalo"
		filo.color = acento if motivo.is_empty() else Color(acento, 0.4)
		filo.position = Vector2(0, 5)
		filo.size = Vector2(3, boton.custom_minimum_size.y - 10)
		filo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boton.add_child(filo)
		boton.add_theme_color_override("font_color", Libro.PAPEL)
		boton.disabled = not motivo.is_empty()
		var cambio := _cambio(servicio, carta)
		var lectura := "%s de %s. %s" % [_valor(carta), Palos.NOMBRES.get(carta.definicion.palo, ""), motivo if not motivo.is_empty() else cambio]
		boton.tooltip_text = lectura
		boton.set_meta("motivo", motivo)
		boton.focus_entered.connect(motivo_consultado.emit.bind(lectura))
		boton.mouse_entered.connect(motivo_consultado.emit.bind(lectura))
		boton.pressed.connect(carta_elegida.emit.bind(carta))
		if audio != null:
			audio.vincular_boton(boton)
		rejilla.add_child(boton)
		botones.append(boton)

func enfocar_primera() -> void:
	for boton in botones:
		if not boton.disabled:
			boton.grab_focus()
			return
	if not botones.is_empty(): botones[0].grab_focus()

static func _valor(carta: CartaEnPartida) -> String:
	return str(carta.definicion.valor_impreso)

## Texto del cambio que produciría el servicio en esa carta.
static func _cambio(servicio: String, carta: CartaEnPartida) -> String:
	var valor := carta.definicion.valor_impreso
	if servicio == "eliminar":
		return "Saldrá de tu baraja."
	var nuevo := valor + (1 if servicio == "subir" else -1)
	var cambio := "Pasará a %s." % nuevo
	if carta.definicion.palo == Palos.RELOJES:
		var efectivo := CartaEnPartida.calcular_valor_efectivo(Palos.RELOJES, nuevo)
		cambio += " Valor efectivo %d → %d." % [carta.valor_efectivo(), efectivo]
	return cambio
