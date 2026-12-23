extends VBoxContainer
## Presenta las pertenencias del intento en la exploración y en la pausa.

const Libro := preload("res://casino/interfaz/libro.gd")
const Sellos := preload("res://casino/interfaz/hud/sellos_campana.gd")
const Saldo := preload("res://casino/interfaz/hud/saldo_fichas.gd")
const TarjetaObjeto := preload("res://casino/interfaz/objetos/tarjeta_objeto.gd")
const ArteCartas := preload("res://cartas/carta_ui.gd")
const PAGINA := Color("f1e4c9")
const TINTA := Color("542b35")
const TEXTO := Color("3b2b29")
const REGLA := Color("b7947e")

var _abierto := false

func presentar(campana: CampanaCasino) -> void:
	add_theme_constant_override("separation", 8)
	if not campana.recibida:
		var invitacion := Libro.rotulo("Una invitación lacrada y una ficha antigua.", 19, Libro.PAPEL)
		invitacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		invitacion.custom_minimum_size.x = 320
		add_child(invitacion)
		return

	_abierto = true
	resized.connect(queue_redraw)
	queue_redraw()
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 10)
	var titulo := Libro.rotulo("Libro de\ncuentas", 33, TINTA, true)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(titulo)
	var total := Libro.rotulo("%s cartas" % campana.baraja.size(), 28, TEXTO, true)
	total.name = "TotalCartas"
	cabecera.add_child(_asiento("BARAJA", total))
	var fichas := Saldo.new(34, 23)
	fichas.presentar(campana.saldo)
	fichas.cifra.add_theme_color_override("font_color", TEXTO)
	cabecera.add_child(_asiento("FICHAS", fichas))
	var sellos := Sellos.new()
	sellos.presentar(campana.superadas, true)
	cabecera.add_child(_asiento("SELLOS", sellos))
	_insertar_en_pagina(cabecera, 8)

	var datos_baraja := campana.estadisticas_baraja()
	var palos := PackedStringArray()
	var reparto := HBoxContainer.new()
	reparto.add_theme_constant_override("separation", 0)
	for palo in Palos.TODOS:
		var cantidad: int = datos_baraja.por_palo[palo]
		palos.append("%s %d" % [Palos.NOMBRES[palo], cantidad])
		reparto.add_child(_columna_palo(palo, cantidad))
	_insertar_en_pagina(reparto)
	# El resumen conserva el contrato de lectura de PalosBaraja.
	var resumen := Libro.rotulo(" · ".join(palos), 17, TEXTO)
	resumen.name = "PalosBaraja"
	resumen.hide()
	add_child(resumen)
	if campana.activa.is_empty() and datos_baraja.total > 0:
		_estadistica("ValoresBaraja", "Valor efectivo medio %.2f · 8 o más · %d/%d (%.0f%%)" % [
			datos_baraja.media, datos_baraja.altas, datos_baraja.total, datos_baraja.porcentaje_altas])

	var objetos := VBoxContainer.new()
	objetos.add_theme_constant_override("separation", 4)
	_insertar_en_pagina(objetos, 0, 12)
	objetos.add_child(Libro.rotulo("OBJETOS", 16, TINTA))
	var datos := TarjetaObjeto.inventario(campana)
	if datos.is_empty():
		var vacio := Libro.rotulo("Todavía no tienes objetos. %s los vende en el Gabinete." % ("Vera" if GuionCasino.nombre_restauradora(campana) == "Vera" else "La Restauradora"), Tipografia.lectura(17), TEXTO)
		vacio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vacio.custom_minimum_size = Vector2(320, 0)
		objetos.add_child(vacio)
		return
	var rejilla := GridContainer.new()
	rejilla.name = "Objetos"
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 12)
	rejilla.add_theme_constant_override("v_separation", 12)
	objetos.add_child(rejilla)
	for objeto in datos:
		var tarjeta := TarjetaObjeto.new()
		tarjeta.configurar(objeto, 394.0)
		tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tarjeta.efecto.add_theme_font_size_override("font_size", Tipografia.lectura(14))
		_estilizar_objeto(tarjeta)
		rejilla.add_child(tarjeta)

func _draw() -> void:
	if not _abierto:
		return
	draw_rect(Rect2(Vector2.ZERO, size), TINTA)
	draw_rect(Rect2(8, 0, size.x - 8, size.y - 4), REGLA)
	draw_rect(Rect2(8, 0, size.x - 11, size.y - 8), PAGINA)
	draw_line(Vector2(16, 3), Vector2(16, size.y - 10), Color(TINTA, 0.42), 1)
	for y in range(14, int(size.y) - 10, 24):
		draw_line(Vector2(3, y), Vector2(12, y - 3), REGLA, 1.5, true)

func _insertar_en_pagina(contenido: Control, superior := 0, inferior := 0) -> void:
	var margen := MarginContainer.new()
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_theme_constant_override("margin_left", 25)
	margen.add_theme_constant_override("margin_right", 15)
	margen.add_theme_constant_override("margin_top", superior)
	margen.add_theme_constant_override("margin_bottom", inferior)
	margen.add_child(contenido)
	add_child(margen)

func _estadistica(id: String, texto: String) -> void:
	var rotulo := Libro.rotulo(texto, Tipografia.lectura(17), TEXTO)
	rotulo.name = id
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sangria := Libro.caja(Color.TRANSPARENT, Color.TRANSPARENT)
	sangria.content_margin_left = 25
	sangria.content_margin_right = 15
	sangria.content_margin_top = 0
	sangria.content_margin_bottom = 0
	rotulo.add_theme_stylebox_override("normal", sangria)
	add_child(rotulo)

func _asiento(titulo: String, valor: Control) -> PanelContainer:
	var placa := PanelContainer.new()
	placa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var estilo := Libro.caja(Color("e9d8b9"), REGLA)
	estilo.set_border_width_all(0)
	estilo.border_width_top = 1
	estilo.border_width_bottom = 1
	placa.add_theme_stylebox_override("panel", estilo)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 2)
	columna.add_child(Libro.rotulo(titulo, 16, TINTA))
	columna.add_child(valor)
	placa.add_child(columna)
	return placa

func _columna_palo(palo: String, cantidad: int) -> PanelContainer:
	var celda := PanelContainer.new()
	celda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pautado := Libro.caja(Color("ebdbbf"), REGLA)
	pautado.content_margin_left = 8
	pautado.content_margin_right = 8
	celda.add_theme_stylebox_override("panel", pautado)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	celda.add_child(fila)

	var marco := PanelContainer.new()
	var fondo := Libro.caja(Color("2d2526"), TINTA)
	fondo.set_content_margin_all(2)
	marco.add_theme_stylebox_override("panel", fondo)
	fila.add_child(marco)
	var grabado := TextureRect.new()
	grabado.texture = ArteCartas.ARTE[palo]
	grabado.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	grabado.custom_minimum_size = Vector2(38, 49)
	grabado.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grabado.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	grabado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(grabado)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	columna.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(columna)
	columna.add_child(Libro.rotulo(Palos.NOMBRES[palo], Tipografia.lectura(16), TINTA))
	columna.add_child(Libro.rotulo(str(cantidad), 32, TEXTO, true))
	return celda

func _estilizar_objeto(tarjeta: TarjetaObjeto) -> void:
	var hoja := tarjeta.get_theme_stylebox("panel") as StyleBoxFlat
	hoja.bg_color = Color("e9d8b9")
	hoja.border_color = REGLA
	hoja.content_margin_top = 8
	hoja.content_margin_bottom = 8
	var foco := hoja.duplicate() as StyleBoxFlat
	foco.border_color = TINTA
	foco.set_border_width_all(2)
	tarjeta.focus_entered.connect(func() -> void: tarjeta.add_theme_stylebox_override("panel", foco))
	tarjeta.focus_exited.connect(func() -> void: tarjeta.add_theme_stylebox_override("panel", hoja))
	tarjeta.nombre.add_theme_color_override("font_color", TINTA)
	tarjeta.efecto.add_theme_color_override("font_color", TEXTO)
	if tarjeta.cifra_usos != null:
		tarjeta.rotulo_usos.add_theme_color_override("font_color", TINTA)
		tarjeta.cifra_usos.add_theme_color_override("font_color", TEXTO)
		for marca in tarjeta.marcas:
			var estado := marca.get_theme_stylebox("panel") as StyleBoxFlat
			estado.border_color = REGLA
			estado.set_border_width_all(1)
