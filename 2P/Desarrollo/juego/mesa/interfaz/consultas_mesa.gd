extends RefCounted
## Construye el contenido de ayuda, ampliación de carta y desglose en el modal.

const Piezas = preload("res://mesa/piezas_mesa.gd")
const Guia = preload("res://mesa/guia_custodio.gd")
const Carta = preload("res://cartas/carta.tscn")
const ModalMesa := preload("res://mesa/interfaz/modal_mesa.gd")
const Desglose = preload("res://mesa/desglose_mano.gd")
const ConteoDesglose := preload("res://mesa/interfaz/conteo_desglose.gd")
const MUTED := Piezas.MUTED
const ORO := Piezas.ORO
const MARFIL := Piezas.MARFIL

static func ayuda(modal: ModalMesa, en_campana: bool, reglas: Dictionary, movimiento_reducido: bool, al_cambiar_movimiento: Callable) -> void:
	var guia := Guia.new()
	guia.name = "Reglamento"
	guia.en_campana = en_campana
	guia.reglas = reglas
	guia.position = Vector2(32, 100)
	modal.contenido.add_child(guia)
	guia.movimiento.set_pressed_no_signal(movimiento_reducido)
	guia.movimiento_cambiado.connect(al_cambiar_movimiento)
	var cerrar := modal.boton_cerrar()
	cerrar.position = Vector2(278, 649)
	cerrar.size = Vector2(810, 42)
	Piezas.etiqueta(modal.contenido, "REGLAMENTO DE LA CASA", Rect2(32, 650, 220, 39), 12, MUTED)
	guia.navegacion[0].grab_focus()

## I10-09: reglas de la primera mano del Custodio, legibles de un vistazo. Marco de la mesa,
## hoja de El libro de la casa, cifras de la regla vigente y «Entendido» como única salida.
const TITULO_REGLAS := "«Escucha antes de la primera mano, relojero.»"
const RECORDATORIO_REGLAS := "Puedes consultar las reglas en Cómo jugar desde la mesa."
const PAPEL := Color("eee0c2")
const TINTA_LIBRO := Color("263a2b")
const ANCHO_REGLAS := 900.0

static func reglas_iniciales(modal: ModalMesa, reglas: Dictionary, al_entender: Callable) -> Button:
	var meta := int(reglas.get("meta", Guia.CUSTODIO.meta))
	var umbral := int(reglas.get("umbral", Guia.CUSTODIO.umbral))
	var interior := ANCHO_REGLAS - 64.0
	var columna := VBoxContainer.new()
	columna.name = "ReglasIniciales"
	columna.position = Vector2(32, 92)
	columna.add_theme_constant_override("separation", 14)
	modal.contenido.add_child(columna)
	var hoja := PanelContainer.new()
	hoja.name = "HojaReglas"
	var papel := StyleBoxFlat.new()
	papel.bg_color = PAPEL
	papel.border_color = ORO
	papel.set_border_width_all(1)
	papel.set_content_margin_all(24)
	papel.content_margin_top = 18
	hoja.add_theme_stylebox_override("panel", papel)
	columna.add_child(hoja)
	var secciones := VBoxContainer.new()
	secciones.add_theme_constant_override("separation", 10)
	hoja.add_child(secciones)
	var ancho_texto := interior - 48.0
	_seccion(secciones, "Objetivo", "Acumula %s puntos antes de agotar las campanadas. Iniciar una mano cuesta una campanada." % meta, ancho_texto)
	_filete(secciones, ancho_texto)
	_seccion(secciones, "Tu turno", "Pide otra carta o plántate para cerrar la mano y cobrar puntos. Si superas %s, esa mano vale cero." % umbral, ancho_texto)
	_filete(secciones, ancho_texto)
	_rotulo(secciones, "Los cuatro palos", Tipografia.lectura(24), TINTA_LIBRO, ancho_texto, true)
	var palos := GridContainer.new()
	palos.name = "PalosReglas"
	palos.columns = 2
	palos.add_theme_constant_override("h_separation", 22)
	palos.add_theme_constant_override("v_separation", 8)
	secciones.add_child(palos)
	var CartaVisual := load("res://cartas/carta_ui.gd")
	for fila in [[Palos.VELAS, "Velas", "suben el multiplicador."], [Palos.LLAVES, "Llaves", "te permiten cambiar una carta."],
			[Palos.RELOJES, "Relojes", "suman uno menos."], [Palos.MASCARAS, "Máscaras", "revelan su valor al plantarte."]]:
		var celda := HBoxContainer.new()
		celda.add_theme_constant_override("separation", 10)
		var arte := TextureRect.new()
		arte.texture = CartaVisual.ARTE[fila[0]]
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arte.custom_minimum_size = Vector2(46, 46)
		arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		celda.add_child(arte)
		var texto := _rotulo(celda, "%s %s" % [fila[1], fila[2]], Tipografia.lectura(18), TINTA_LIBRO, (ancho_texto - 22.0) * 0.5 - 56.0)
		texto.name = "Palo%s" % fila[1]
		texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		palos.add_child(celda)
	var recordatorio := _rotulo(columna, RECORDATORIO_REGLAS, Tipografia.lectura(17), MUTED, interior)
	recordatorio.name = "RecordatorioReglas"
	recordatorio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var entendido := Button.new()
	entendido.name = "boton_entendido"
	entendido.text = "ENTENDIDO"
	entendido.custom_minimum_size = Vector2(interior, 48)
	entendido.add_theme_font_size_override("font_size", Tipografia.lectura(17))
	entendido.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Piezas.estilo_modal(entendido, true)
	Piezas.relieve(entendido)
	entendido.pressed.connect(al_entender)
	columna.add_child(entendido)
	var rotular := func() -> void: entendido.text = Acciones.rotulo("ENTENDIDO", Acciones.ACEPTAR)
	rotular.call()
	DispositivoEntrada.cambiado.connect(rotular)
	entendido.tree_exiting.connect(func() -> void: DispositivoEntrada.cambiado.disconnect(rotular))
	# El panel se ajusta al contenido para que el texto al 140 % no se salga ni quede hueco.
	var alto := 92.0 + columna.get_combined_minimum_size().y + 28.0
	var caja := Rect2((1440.0 - ANCHO_REGLAS) * 0.5, maxf(20.0, (810.0 - alto) * 0.5), ANCHO_REGLAS, alto)
	modal.panel.position = caja.position
	modal.panel.size = caja.size
	modal.contenido.size = caja.size
	entendido.grab_focus()
	return entendido

static func _seccion(padre: Control, titulo: String, texto: String, ancho: float) -> void:
	_rotulo(padre, titulo, Tipografia.lectura(24), TINTA_LIBRO, ancho, true)
	_rotulo(padre, texto, Tipografia.lectura(19), TINTA_LIBRO, ancho)

static func _filete(padre: Control, ancho: float) -> void:
	var linea := ColorRect.new()
	linea.color = Color("b8aa89")
	linea.custom_minimum_size = Vector2(ancho, 1)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(linea)

static func _rotulo(padre: Control, texto: String, tamano: int, color: Color, ancho: float, display := false) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = ancho
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if display:
		etiqueta.theme_type_variation = &"DisplayLabel"
	padre.add_child(etiqueta)
	return etiqueta

static func carta(modal: ModalMesa, datos: Dictionary) -> void:
	var ampliada = Carta.instantiate()
	ampliada.position = Vector2(50, 110)
	ampliada.size = Vector2(260, 470)
	ampliada.focus_mode = Control.FOCUS_NONE
	ampliada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.contenido.add_child(ampliada)
	ampliada.establecer_movimiento_reducido(true)
	ampliada.presentar(datos)
	var palo := str(datos.get("palo", Palos.MASCARAS))
	var nombres := Palos.NOMBRES
	Piezas.etiqueta(modal.contenido, nombres.get(palo, "Carta"), Rect2(350, 144, 370, 58), 40, ORO, true)
	var efecto := Palos.efecto(palo, str(datos.get("rasgo", "")))
	var detalle := Piezas.etiqueta(modal.contenido, efecto, Rect2(350, 230, 362, 220), 21, MARFIL)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lectura := "VALOR OCULTO · 1–10" if datos.get("oculta", false) else "VALOR EFECTIVO: %s" % datos.get("valor_efectivo", datos.get("valor", "—"))
	Piezas.etiqueta(modal.contenido, lectura, Rect2(350, 489, 362, 65), 18, ORO)
	modal.boton_cerrar()

static func desglose(modal: ModalMesa, vista: VistaPublicaMesa, textura_tapete: Texture2D, movimiento_reducido: bool, audio: AudioCasino) -> void:
	var patrones := Desglose.construir(modal.contenido, vista, textura_tapete, movimiento_reducido)
	var cerrar := modal.boton_cerrar()
	cerrar.size.x = 1136
	Piezas.estilo_modal(cerrar, true)
	for estado in ["normal", "hover", "pressed"]:
		var estilo := cerrar.get_theme_stylebox(estado) as StyleBoxFlat
		estilo.set_corner_radius_all(5)
		estilo.border_width_bottom = 3
		estilo.border_color = Color("aa8852")
	var conteo := ConteoDesglose.new()
	conteo.name = "ConteoDesglose"
	conteo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.contenido.add_child(conteo)
	conteo.iniciar(modal.contenido.get_node("TapeteDesglose/CentroCartas/CartasResueltas"),
		modal.contenido.get_node("CuentaDesglose"), cerrar, vista.ultima_mano, vista.puntos, movimiento_reducido, audio)
	Desglose.conectar_foco(patrones, cerrar)
