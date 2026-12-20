extends RefCounted
## Presentación de las placas del epílogo y del premio de mesa.

const Libro := preload("res://casino/interfaz/libro.gd")
const FICHA := preload("res://recursos/hud/ficha_casino.png")
const ACENTOS := {"a": Color("dfbd75"), "b": Color("dc9989"), "c": Color("9cc6cc"), "d": Color("a9cfb4")}

static func presentar(libro: Libro, final_id: String, campana: CampanaCasino, notas: PackedStringArray) -> void:
	libro.lista.add_theme_constant_override("separation", 15)
	var sello := _placa(libro, "SelloFinal", "FIN  ·  DESENLACE %s" % final_id.to_upper(), ACENTOS[final_id])
	sello.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if final_id != "c":
		var metricas := HBoxContainer.new()
		metricas.name = "MetricasViaje"
		metricas.add_theme_constant_override("separation", 8)
		libro.lista.add_child(metricas)
		var protagonista := GuionCasino.formatear("{nombre} {apellido}", "", campana)
		for texto in [protagonista, "%s campanadas gastadas" % campana.gastadas, "%s de 4 sellos" % campana.superadas]:
			var dato := _placa(libro, "Metrica", texto, Libro.ORO, metricas)
			dato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var rotulo := dato.get_child(0) as Label
			rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rotulo.custom_minimum_size.x = 180 if texto == protagonista else 150
	var cronica := notas.duplicate()
	if final_id == "a" and campana.historia.get("decision.m4") == "propias":
		var motivos := {"taller": "Mañana a las nueve vendrá el juzgado. Aún sabes reparar relojes.",
			"ignacio": "Esta noche dejarás sin cuerda los relojes de Ignacio.",
			"curiosidad": "Ya conoces el sonido de una Casa que pierde."}
		var motivo := str(campana.historia.get("motivo", ""))
		if motivos.has(motivo):
			cronica.insert(0, motivos[motivo])
	var resumen := Libro.rotulo("\n".join(cronica), Tipografia.lectura(19, libro.escala_texto), Libro.PAPEL)
	resumen.name = "ResumenViaje"
	resumen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	libro.lista.add_child(resumen)
	_placa(libro, "CreditosViaje", "La Última Mesa · Kenned, Julio y Ariel", Libro.ORO)

static func premio(libro: Libro, cantidad: int) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	libro.lista.add_child(fila)
	var ficha := TextureRect.new()
	ficha.texture = FICHA
	ficha.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ficha.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ficha.custom_minimum_size = Vector2(28, 28)
	fila.add_child(ficha)
	_placa(libro, "PremioMesa", "+%s fichas" % cantidad, Libro.ORO, fila)

static func _placa(libro: Libro, id: String, texto: String, color: Color, padre: Container = null) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = id
	var borde := Libro.caja(Color("142721"), Color(color, 0.65))
	if id in ["CreditosViaje", "Metrica"]:
		borde.set_border_width_all(0)
		borde.bg_color = Color.TRANSPARENT
	borde.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", borde)
	var rotulo := Libro.rotulo(texto, Tipografia.lectura(16, libro.escala_texto), color)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(rotulo)
	(padre if padre != null else libro.lista).add_child(panel)
	return panel
