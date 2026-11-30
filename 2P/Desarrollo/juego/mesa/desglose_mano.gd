extends RefCounted
## Sitúa la mano resuelta sobre el tapete y conecta los patrones con las cartas indicadas por el dominio.

const Piezas := preload("res://mesa/piezas_mesa.gd")
const Carta := preload("res://cartas/carta.tscn")
const COBRE := Color("f1bd9f")
const EstiloCarta := preload("res://cartas/carta_ui.gd")
const GUIA := "Enfoca un patrón para ver sus cartas."
const EXPLICACIONES := {
	"Punto exacto": "La suma de toda la mano igualó el umbral.",
	"Al filo": "La suma de toda la mano quedó a un punto del umbral.",
	"Ascenso": "Los valores efectivos subieron en cada robo.",
	"Mano larga": "Conservaste cinco cartas o más sin superar el umbral.",
	"Racha": "El tramo final suma tres del mismo palo. Una Vela ×2 cuenta doble.",
}

static func construir(contenido: Control, vista: VistaPublicaMesa, textura_tapete: Texture2D, reducido: bool) -> Array[Button]:
	var mano := vista.ultima_mano
	if mano == null:
		return []
	var total := int(mano.total)
	var umbral := int(vista.umbral)
	var quiebra := bool(mano.quiebra)
	var crupier: String = CampanaCasino.NOMBRES.get(vista.mesa, "El Custodio")
	var turno := Piezas.etiqueta(contenido, "%s · Mano %s" % [crupier, vista.numero_mano],
		Rect2(846, 22, 322, 54), 18, Piezas.MUTED)
	turno.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	turno.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_resumen(contenido, total, umbral, quiebra)
	var cartas := _tapete(contenido, textura_tapete, vista.cartas_para_ui(), reducido)
	_valores(contenido, mano)
	_cuenta(contenido, vista, mano, quiebra)
	return _patrones(contenido, mano, cartas, quiebra)

static func conectar_foco(patrones: Array[Button], cerrar: Button) -> void:
	if patrones.is_empty():
		return
	cerrar.focus_neighbor_top = cerrar.get_path_to(patrones.back())
	cerrar.focus_neighbor_right = cerrar.get_path_to(patrones.front())
	cerrar.focus_neighbor_bottom = cerrar.get_path_to(patrones.front())
	for indice in range(patrones.size()):
		var boton := patrones[indice]
		var anterior := cerrar if indice == 0 else patrones[indice - 1]
		var siguiente := cerrar if indice == patrones.size() - 1 else patrones[indice + 1]
		boton.focus_neighbor_top = boton.get_path_to(anterior)
		boton.focus_neighbor_bottom = boton.get_path_to(siguiente)
		boton.focus_neighbor_left = boton.get_path_to(cerrar)

static func _resumen(contenido: Control, total: int, umbral: int, quiebra: bool) -> void:
	var panel := Control.new()
	panel.name = "ResumenMano"
	panel.position = Vector2(32, 96)
	panel.size = Vector2(788, 76)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.add_child(panel)
	var resultado := "Mano válida"
	var causa := "%s queda por debajo del umbral de %s." % [total, umbral]
	if quiebra:
		resultado = "Quiebra"
		causa = "%s supera el umbral de %s por %s." % [total, umbral, total - umbral]
	elif total == umbral:
		resultado = "Punto exacto"
		causa = "Igualaste el umbral de %s." % umbral
	Piezas.etiqueta(panel, resultado, Rect2(0, 0, 788, 50), 42, COBRE if quiebra else Piezas.ORO, true).name = "ResultadoMano"
	Piezas.etiqueta(panel, causa, Rect2(1, 51, 787, 27), 21, Piezas.MARFIL).name = "CausaResultado"

static func _tapete(contenido: Control, textura: Texture2D, datos_cartas: Array, reducido: bool) -> GridContainer:
	var tapete := Panel.new()
	tapete.name = "TapeteDesglose"
	tapete.position = Vector2(32, 184)
	tapete.size = Vector2(788, 328)
	tapete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fieltro := StyleBoxFlat.new()
	fieltro.bg_color = Color("091d19")
	fieltro.border_color = Color("7b704c")
	fieltro.set_border_width_all(1)
	fieltro.border_width_bottom = 3
	fieltro.set_corner_radius_all(15)
	fieltro.shadow_color = Color(0, 0, 0, 0.38)
	fieltro.shadow_size = 5
	fieltro.shadow_offset = Vector2(0, 3)
	tapete.add_theme_stylebox_override("panel", fieltro)
	contenido.add_child(tapete)

	var dibujo := TextureRect.new()
	dibujo.texture = textura
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.position = Vector2(20, 20)
	dibujo.size = Vector2(748, 288)
	dibujo.modulate.a = 0.11
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tapete.add_child(dibujo)
	var hilo := Line2D.new()
	hilo.name = "HiloRacha"
	hilo.default_color = Piezas.ORO
	hilo.width = 2.5
	hilo.antialiased = true
	hilo.z_index = 3
	tapete.add_child(hilo)

	var centro := CenterContainer.new()
	centro.name = "CentroCartas"
	centro.position = Vector2(24, 14)
	centro.size = Vector2(740, 300)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tapete.add_child(centro)
	var rejilla := GridContainer.new()
	rejilla.name = "CartasResueltas"
	var filas := maxi(1, ceili(datos_cartas.size() / 8.0))
	rejilla.columns = maxi(1, ceili(float(datos_cartas.size()) / filas))
	rejilla.add_theme_constant_override("h_separation", 10)
	rejilla.add_theme_constant_override("v_separation", 12)
	rejilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(rejilla)


	var maximo_x := floorf((centro.size.x - (rejilla.columns - 1) * 10) / rejilla.columns)
	var maximo_y := floorf((centro.size.y - (filas - 1) * 12) / filas)
	var alto := minf(230, minf(maximo_y, floorf(maximo_x / 0.7)))
	for datos in datos_cartas:
		var carta := Carta.instantiate() as Button
		carta.custom_minimum_size = Vector2(floorf(alto * 0.7), alto)
		carta.focus_mode = Control.FOCUS_NONE
		carta.mouse_filter = Control.MOUSE_FILTER_PASS
		carta.disabled = true
		rejilla.add_child(carta)
		carta.mouse_default_cursor_shape = Control.CURSOR_ARROW
		carta.establecer_movimiento_reducido(reducido)
		var ficha: Dictionary = datos.duplicate()
		var impreso: Variant = datos.get("valor")
		var efectivo: Variant = datos.get("valor_efectivo", impreso)
		var palo: String = Palos.NOMBRES.get(datos.get("palo", ""), "")
		var ayuda := "%s · Valor efectivo: %s" % [palo, efectivo]
		if efectivo != impreso:
			ficha["valor"] = efectivo
			ficha["nota"] = "Impreso %s" % impreso
			ayuda += " · Valor impreso: %s" % impreso
		elif datos.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE:
			ayuda += " · Cuenta doble para Racha"
		carta.set_meta("ayuda", ayuda)
		carta.presentar(ficha)
		var acento: Color = EstiloCarta.ACENTOS.get(datos.get("palo", ""), Piezas.ORO)
		carta.set_meta("acento_palo", acento)
		var marca := ColorRect.new()
		marca.name = "MarcaPatron"
		marca.color = Piezas.ORO
		marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marca.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		marca.offset_left = 8
		marca.offset_right = -8
		marca.offset_top = 2
		marca.offset_bottom = 6
		marca.hide()
		carta.add_child(marca)
	return rejilla

static func _valores(contenido: Control, mano: VistaPublicaMesa.Resultado) -> void:
	var valores := PackedStringArray()
	for valor in mano.valores:
		valores.append(str(valor))
	var suma := " + ".join(valores)
	var texto := Label.new()
	texto.name = "DesgloseResultado"
	texto.position = Vector2(32, 521)
	texto.size = Vector2(788, 50)
	texto.clip_text = true
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.add_theme_font_size_override("font_size", 19)
	texto.add_theme_color_override("font_color", Piezas.MARFIL)
	texto.text = "Suma efectiva · %s = %s" % [suma, mano.total]
	contenido.add_child(texto)

static func _cuenta(contenido: Control, vista: VistaPublicaMesa, mano: VistaPublicaMesa.Resultado, quiebra: bool) -> void:
	var panel := Panel.new()
	panel.name = "CuentaDesglose"
	panel.position = Vector2(846, 100)
	panel.size = Vector2(322, 492)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("0c2119")
	fondo.border_color = Color("6c7951")
	fondo.set_border_width_all(1)
	fondo.border_width_top = 3
	fondo.set_corner_radius_all(8)
	fondo.shadow_color = Color(0, 0, 0, 0.38)
	fondo.shadow_size = 4
	fondo.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", fondo)
	contenido.add_child(panel)

	Piezas.etiqueta(panel, "APORTE DE ESTA MANO", Rect2(20, 17, 282, 26), 16, Piezas.ORO)
	var aporte := Piezas.etiqueta(panel, "+%s" % mano.puntos if not quiebra else "0", Rect2(18, 39, 282, 76), 67, COBRE if quiebra else Piezas.MARFIL, true)
	aporte.name = "AporteMano"
	var formula := "Sin multiplicador" if quiebra else "%s × %s" % [mano.total, mano.multiplicador]
	Piezas.etiqueta(panel, formula, Rect2(20, 113, 282, 27), 24, Piezas.ORO).name = "FormulaAporte"
	if not quiebra:
		var fuentes := "Base 1   ·   Velas +%s" % mano.velas
		var corona := int(mano.corona)
		if corona > 0:
			fuentes += "   ·   Corona +%s" % corona
		Piezas.etiqueta(panel, fuentes, Rect2(20, 151, 282, 28), 17, Piezas.MUTED).name = "FuentesMultiplicador"

	var acumulado := int(vista.puntos)
	var meta := int(vista.meta)
	var estado := "Faltan %s puntos" % (meta - acumulado)
	if vista.victoria:
		estado = "Meta alcanzada"
	elif vista.terminado:
		estado = "Sin campanadas"
	Piezas.etiqueta(panel, "%s / %s de la meta" % [acumulado, meta], Rect2(20, 407, 282, 26), 20, Piezas.MARFIL).name = "AcumuladoMeta"
	_medidor(panel, acumulado, int(mano.puntos), meta)
	Piezas.etiqueta(panel, estado, Rect2(20, 458, 282, 23), 17, Piezas.MUTED).name = "EstadoMeta"

static func _medidor(panel: Control, acumulado: int, puntos: int, meta: int) -> void:
	var pista := ColorRect.new()
	pista.name = "MedidorMeta"
	pista.position = Vector2(20, 440)
	pista.size = Vector2(282, 10)
	pista.color = Color("284237")
	pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pista.set_meta("meta", meta)
	panel.add_child(pista)
	var previo := pista.size.x * clampf(float(acumulado - puntos) / maxi(meta, 1), 0.0, 1.0)
	var final := pista.size.x * clampf(float(acumulado) / maxi(meta, 1), 0.0, 1.0)
	var base := ColorRect.new()
	base.size = Vector2(previo, pista.size.y)
	base.color = Color("77ac8f")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pista.add_child(base)
	var aporte := ColorRect.new()
	aporte.name = "Aporte"
	aporte.position.x = previo
	aporte.size = Vector2(final - previo, pista.size.y)
	aporte.color = Piezas.ORO
	aporte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pista.add_child(aporte)

static func _patrones(contenido: Control, mano: VistaPublicaMesa.Resultado, cartas: GridContainer, quiebra: bool) -> Array[Button]:
	var panel := contenido.get_node("CuentaDesglose")
	var patrones: Array = mano.patrones
	var botones: Array[Button] = []
	if quiebra:
		Piezas.etiqueta(panel, "Sin bonificaciones", Rect2(20, 190, 282, 28), 20, COBRE)
		return botones
	if patrones.is_empty():
		Piezas.etiqueta(panel, "Sin patrones activados", Rect2(20, 190, 282, 28), 20, Piezas.MUTED)
		return botones

	Piezas.etiqueta(panel, "Patrones aplicados · %s" % patrones.size(), Rect2(20, 190, 282, 28), 20, Piezas.ORO).name = "TotalPatrones"
	var guia := Piezas.etiqueta(contenido, GUIA, Rect2(32, 572, 788, 28), 18, Piezas.MUTED)
	guia.name = "PistaPatron"
	var bonos: Dictionary = mano.bonos
	var alto_disponible := float(panel.get_node("AcumuladoMeta").position.y) - 225.0 - 9.0
	var paso := minf(44.0, alto_disponible / patrones.size())
	var alto := minf(36.0, paso - 6.0)
	for indice in range(patrones.size()):
		var patron: String = patrones[indice]
		var indices: Array = mano.indices_del_patron(patron)
		var bono := "+%s" % bonos.get(patron, "—")
		var boton := Piezas.boton_texto(panel, "Patron_%s" % indice, patron,
			Rect2(20, 225 + indice * paso, 282, alto), _resaltar.bind(cartas, indices, guia, patron), 19)
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.accessibility_name = "%s: %s al multiplicador" % [patron, bono]
		Piezas.estilo_modal(boton)
		for estado in ["normal", "hover", "pressed"]:
			var estilo := boton.get_theme_stylebox(estado) as StyleBoxFlat
			estilo.content_margin_left = 34
			estilo.set_corner_radius_all(15)
		var foco := StyleBoxFlat.new()
		foco.bg_color = Color.TRANSPARENT
		foco.border_color = Piezas.MARFIL
		foco.set_border_width_all(2)
		foco.set_corner_radius_all(15)
		boton.add_theme_stylebox_override("focus", foco)
		var sello := Piezas.etiqueta(boton, "◆", Rect2(12, 0, 18, alto), 16, Piezas.ORO)
		sello.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var importe := Piezas.etiqueta(boton, bono, Rect2(232, 0, 37, alto), 20, Piezas.ORO)
		importe.name = "Bono"
		importe.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		importe.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		boton.focus_entered.connect(_resaltar.bind(cartas, indices, guia, patron))
		boton.focus_exited.connect(_resaltar.bind(cartas, [], guia, ""))
		botones.append(boton)
	return botones

static func _resaltar(cartas: GridContainer, indices: Array, guia: Label, patron: String) -> void:
	for indice in range(cartas.get_child_count()):
		var carta = cartas.get_child(indice)
		var destacada := indices.has(indice)
		carta.resaltar_patron(destacada, not indices.is_empty() and not destacada)
		carta.get_node("MarcaPatron").visible = destacada

	_trazar_hilo.call_deferred(cartas.get_instance_id(), indices if patron == "Racha" else [])
	guia.text = EXPLICACIONES.get(patron, GUIA)
	guia.add_theme_color_override("font_color", Piezas.MUTED if patron.is_empty() else Piezas.MARFIL)

static func _trazar_hilo(id_cartas: int, indices: Array) -> void:
	var cartas := instance_from_id(id_cartas) as GridContainer
	if not is_instance_valid(cartas) or not cartas.is_visible_in_tree():
		return
	var tapete := cartas.get_parent().get_parent() as Control
	var hilo: Line2D = tapete.get_node("HiloRacha")
	hilo.clear_points()
	var local := tapete.get_global_transform().affine_inverse()
	for indice in indices:
		var carta := cartas.get_child(indice) as Control
		var punto := local * carta.get_global_rect().position
		punto.x += carta.size.x * 0.5
		hilo.add_point(punto + Vector2(0, -5))
