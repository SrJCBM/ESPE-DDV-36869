extends Control
## Vitrina del Gabinete. Coordina fichas, detalle y selector de cartas.
## La campaña valida y aplica cada compra; la vitrina solo la solicita y presenta el resultado.
## Esc vuelve del detalle al catálogo y del catálogo al mostrador; el foco regresa al producto.
## I10-01: atiende la Restauradora; habla al abrir, al cobrar cada servicio y cuando faltan fichas.

const Libro := preload("res://casino/interfaz/libro.gd")
const FichaProducto := preload("res://casino/interfaz/vitrina/ficha_producto.gd")
const DetalleProducto := preload("res://casino/interfaz/vitrina/detalle_producto.gd")
const SelectorCartas := preload("res://casino/interfaz/vitrina/selector_cartas.gd")
const SaldoFichas := preload("res://casino/interfaz/hud/saldo_fichas.gd")
const SERVICIOS := ["eliminar", "subir", "bajar"]


signal cerrada
signal compra_realizada(id: String)
## UI-01: la persona abrió una pieza; el consejo del tutorial ya no hace falta.
signal pieza_consultada
signal producto_consultado(id: String)

var campana: CampanaCasino
var audio: AudioCasino
var fichas: Array[FichaProducto] = []
var detalle := DetalleProducto.new()
var selector := SelectorCartas.new()
var saldo := SaldoFichas.new(32, 24)
var confirmacion: Label
var comparacion: Label
var _producto := ""
var _previa := ""
var _carta: CartaEnPartida
## Última línea dicha por momento del taller, para no repetirla.
var _ultimas_lineas := {}

func _init() -> void:
	name = "VitrinaGabinete"
	size = Vector2(1440, 810)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

func _ready() -> void:
	var marco := Panel.new()
	marco.position = Vector2(120, 70)
	marco.size = Vector2(1200, 670)
	marco.add_theme_stylebox_override("panel", Libro.panel_casa(Color("1c120b"), Libro.ORO, 2))
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marco)
	Libro.decorar_marco(marco)
	var retrato := TextureRect.new()
	# El retrato de la Restauradora llegará con su arte; mientras, el detalle no lleva retrato.
	var ruta_retrato := "res://historia/retratos/restauradora_neutral.webp"
	retrato.texture = load(ruta_retrato) if ResourceLoader.exists(ruta_retrato) else null
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.position = Vector2(955, 442)
	retrato.size = Vector2(320, 225)
	retrato.modulate.a = 0.38
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(retrato)
	var titulo := Libro.rotulo(CampanaCasino.NOMBRES["tienda"], 36, Libro.PAPEL, true)
	titulo.position = Vector2(156, 86)
	add_child(titulo)
	Libro.filete(self, Vector2(156, 134), 1128, 0.35)
	saldo.position = Vector2(1140, 92)
	add_child(saldo)
	_seccion("OBJETOS", Vector2(156, 146))
	_seccion("TU BARAJA", Vector2(156, 432))
	var objetos := HBoxContainer.new()
	objetos.position = Vector2(156, 172)
	objetos.add_theme_constant_override("separation", 12)
	add_child(objetos)
	var baraja := HBoxContainer.new()
	baraja.position = Vector2(156, 458)
	baraja.add_theme_constant_override("separation", 12)
	add_child(baraja)
	for objeto: ObjetoTienda in CampanaCasino.TIENDA.objetos:
		var ficha := FichaProducto.new()
		var servicio := SERVICIOS.has(objeto.id)
		if servicio:
			var pieza := AtlasTexture.new()
			pieza.atlas = preload("res://casino/arte/herramientas.png")
			var lado := pieza.atlas.get_height()
			var columna := ["eliminar", "subir", "bajar"].find(objeto.id)
			pieza.region = Rect2(columna * lado, 0, lado, lado)
			ficha.configurar(objeto, pieza)
		else:
			ficha.configurar(objeto, load("res://casino/arte/objeto_%s.webp" % objeto.id))
		ficha.pressed.connect(_elegir.bind(objeto.id))
		ficha.focus_entered.connect(_previsualizar.bind(objeto.id))
		ficha.mouse_entered.connect(_previsualizar.bind(objeto.id))
		ficha.mouse_exited.connect(_restaurar_previa)
		if audio != null:
			audio.vincular_boton(ficha)
		(baraja if servicio else objetos).add_child(ficha)
		fichas.append(ficha)
	comparacion = Libro.rotulo("", 17, Libro.PAPEL)
	comparacion.name = "ComparacionBaraja"
	comparacion.position = Vector2(696, 458)
	comparacion.size = Vector2(180, 206)
	comparacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	comparacion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	comparacion.add_theme_stylebox_override("normal", Libro.caja(Color("281b12"), Color("645c44")))
	comparacion.hide()
	add_child(comparacion)
	detalle.position = Vector2(892, 146)
	detalle.size = Vector2(392, 300)
	detalle.custom_minimum_size = Vector2(392, 0)
	detalle.compra_confirmada.connect(_confirmar)
	if audio != null:
		audio.vincular_boton(detalle.boton_comprar, false)
	selector.audio = audio
	add_child(detalle)
	# El selector y la barra de desplazamiento caben dentro del marco.
	selector.position = Vector2(892, 458)
	selector.size = Vector2(392, 206)
	selector.carta_elegida.connect(_elegir_carta)
	selector.motivo_consultado.connect(func(texto: String) -> void:
		if _carta == null:
			detalle.aviso.text = texto
	)
	add_child(selector)
	selector.visibility_changed.connect(func() -> void: retrato.visible = not selector.visible)
	# La voz de la Restauradora y la confirmación de compra comparten la franja inferior.
	confirmacion = Libro.rotulo("", 18, Libro.ORO)
	confirmacion.name = "Confirmacion"
	confirmacion.position = Vector2(156, 668)
	confirmacion.size = Vector2(1128, 64)
	confirmacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirmacion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(confirmacion)
	var salir := Libro.rotulo("", 16, Color("b9a98a"))
	salir.name = "AvisoSalir"
	_aviso_salir = salir
	_rotular_salir()
	DispositivoEntrada.cambiado.connect(_rotular_salir)
	salir.position = Vector2(896, 102)
	add_child(salir)

var _aviso_salir: Label

## I9-05e: «Esc · volver al mostrador» con teclado y «○ · …» con mando.
func _rotular_salir() -> void:
	var destino := "volver al mostrador" if _producto.is_empty() else "volver al catálogo"
	_aviso_salir.text = Acciones.rotulo_previo(destino, Acciones.VOLVER)

func _seccion(texto: String, posicion: Vector2) -> void:
	var rotulo := Libro.rotulo(texto, 14, Libro.ORO)
	rotulo.position = posicion
	add_child(rotulo)

func abrir(sesion: CampanaCasino) -> void:
	campana = sesion
	_producto = ""
	_previa = ""
	_carta = null
	_rotular_salir()
	confirmacion.add_theme_font_size_override("font_size", Tipografia.lectura(18))
	var encargo := _progreso_encargo()
	confirmacion.text = linea_apertura() + ("\n" + encargo if not encargo.is_empty() else "")
	show()
	_actualizar()
	detalle.vaciar()
	selector.hide()
	comparacion.hide()
	fichas[0].grab_focus()

## Una línea de la Restauradora al abrir, distinta de la de la última vez (guion §7.5).
func linea_apertura() -> String:
	return linea_taller("apertura")

## «Restauradora: «…»» (o «Vera: …» tras su tercera pregunta) para un momento del taller.
func linea_taller(ocasion: String) -> String:
	var linea := GuionCasino.TIENDA_TALLER.linea("restauradora", ocasion, str(_ultimas_lineas.get(ocasion, "")))
	_ultimas_lineas[ocasion] = linea
	return "%s: %s" % [GuionCasino.nombre_restauradora(campana), linea]

## Momento del taller que corresponde a un servicio cobrado sobre `carta`.
static func momento(id: String, carta: CartaEnPartida) -> String:
	match id:
		"eliminar": return "retirar_mascara" if carta.definicion.palo == Palos.MASCARAS else "retirar"
		"subir": return "subir"
		"bajar": return "bajar_reloj" if carta.definicion.palo == Palos.RELOJES else "bajar"
	return "compra"

func cerrar() -> void:
	hide()
	cerrada.emit()

func _actualizar() -> void:
	saldo.presentar(campana.saldo, AjustesJuego.movimiento_reducido())
	for ficha in fichas:
		var motivo := _motivo_general(ficha.id)
		ficha.presentar(not motivo.is_empty(), motivo)

## Motivo legible: el saldo insuficiente indica cuánto falta.
func _motivo(id: String, carta: CartaEnPartida) -> String:
	var motivo := campana.impedimento(id, carta)
	if motivo == "Fichas insuficientes.":
		var faltan := CampanaCasino.TIENDA.buscar(id).precio - campana.saldo
		return "Falta 1 ficha." if faltan == 1 else "Faltan %s fichas." % faltan
	return motivo

## Bloqueo que no depende de la carta elegida (saldo, límites de objetos o de baraja).
func _motivo_general(id: String) -> String:
	var motivo := _motivo(id, null)
	if not SERVICIOS.has(id) or motivo != "Selecciona una carta de tu baraja.":
		return motivo
	if id == "eliminar" and campana.baraja.size() <= 12:
		return "Deben quedar doce cartas."
	for carta in campana.baraja:
		if campana.impedimento(id, carta).is_empty():
			return ""
	return "Ninguna carta admite este servicio."

## Destaca la alternativa disponible de mayor precio que dejaría de alcanzar.
func _coste_oportunidad(objeto: ObjetoTienda) -> String:
	var restante := campana.saldo - objeto.precio
	var alternativa: ObjetoTienda
	for otra: ObjetoTienda in CampanaCasino.TIENDA.objetos:
		if otra == objeto or otra.precio <= restante or not _motivo_general(otra.id).is_empty():
			continue
		if alternativa == null or otra.precio > alternativa.precio:
			alternativa = otra
	if alternativa == null:
		return ""
	var faltan := alternativa.precio - restante
	var faltante := "te faltará 1 ficha" if faltan == 1 else "te faltarán %s fichas" % faltan
	return "Si compras, %s para %s." % [faltante, alternativa.nombre]

func _presentar_detalle(objeto: ObjetoTienda, texto: String, motivo: String, confirmable: bool) -> void:
	comparacion.hide()
	detalle.presentar(objeto, texto, motivo, campana.saldo, confirmable)
	if campana.impedimento(objeto.id, _carta) == "Fichas insuficientes.":
		confirmacion.text = linea_taller("sin_fichas")
	elif motivo.is_empty():
		confirmacion.text = _coste_oportunidad(objeto)
	else:
		confirmacion.text = ""

func hay_seleccion() -> bool:
	return not _producto.is_empty()

func _previsualizar(id: String) -> void:
	if not visible or not _producto.is_empty():
		return
	var objeto := CampanaCasino.TIENDA.buscar(id)
	detalle.presentar(objeto, objeto.efecto(), _motivo_general(id), campana.saldo, false)
	if id != _previa:
		_previa = id
		producto_consultado.emit(id)

func _restaurar_previa() -> void:
	if not visible or not _producto.is_empty():
		return
	var foco := get_viewport().gui_get_focus_owner()
	if foco is FichaProducto and foco in fichas:
		_previsualizar(foco.id)

func _elegir(id: String) -> void:
	pieza_consultada.emit()
	_previsualizar(id)
	_producto = id
	_carta = null
	_rotular_salir()
	var objeto := CampanaCasino.TIENDA.buscar(id)
	if SERVICIOS.has(id):
		var bloqueo := _motivo_general(id)
		_presentar_detalle(objeto, objeto.efecto(), bloqueo, false)
		selector.visible = bloqueo.is_empty()
		if bloqueo.is_empty():
			detalle.aviso.text = "Elige la carta en el selector."
			detalle.aviso.show()
			selector.presentar(id, campana)
			selector.enfocar_primera()
		return
	selector.hide()
	_presentar_detalle(objeto, objeto.efecto(), _motivo(id, null), true)
	if detalle.boton_comprar.visible:
		detalle.boton_comprar.grab_focus()

func _elegir_carta(carta: CartaEnPartida) -> void:
	_carta = carta
	var objeto := CampanaCasino.TIENDA.buscar(_producto)
	var motivo := _motivo(_producto, carta)
	var texto := "%s de %s." % [carta.definicion.valor_impreso, Palos.NOMBRES[carta.definicion.palo]]
	if motivo.is_empty():
		texto += " " + SelectorCartas._cambio(_producto, carta)
	_presentar_detalle(objeto, texto, motivo, true)
	if motivo.is_empty():
		_comparar_baraja(carta)
	if campana.es_ignacio(carta):
		confirmacion.text = linea_taller("ignacio")
	if detalle.boton_comprar.visible:
		detalle.boton_comprar.grab_focus()

func _comparar_baraja(carta: CartaEnPartida) -> void:
	var antes := campana.estadisticas_baraja()
	var despues := campana.estadisticas_baraja(_producto, carta)
	comparacion.add_theme_font_size_override("font_size", Tipografia.lectura(17))
	comparacion.text = "Cartas\n%d → %d\nMedia efectiva\n%.2f → %.2f\nValor 8 o más\n%.1f → %.1f %%" % [
		antes.total, despues.total, antes.media, despues.media,
		antes.porcentaje_altas, despues.porcentaje_altas]
	comparacion.show()

## Cobra y aplica una sola vez: la campaña rechaza la compra si algo cambió.
func _confirmar() -> void:
	if _producto.is_empty() or not detalle.boton_comprar.visible:
		return
	var objeto := CampanaCasino.TIENDA.buscar(_producto)
	var valor_anterior := _carta.definicion.valor_impreso if _carta != null else 0
	if not campana.comprar(_producto, _carta):
		_actualizar()
		if _carta == null:
			_presentar_detalle(objeto, objeto.efecto(), _motivo(_producto, null), true)
		else:
			_elegir_carta(_carta)
			selector.visible = _motivo_general(_producto).is_empty()
			if selector.visible:
				selector.presentar(_producto, campana)
		if not detalle.boton_comprar.visible:
			_enfocar_producto(_producto)
		return
	var vendido := _producto
	var efecto := objeto.nombre
	if _carta != null:
		var carta := "%s de %s" % [valor_anterior, Palos.NOMBRES[_carta.definicion.palo]]
		efecto = "%s retirada" % carta if vendido == "eliminar" else "%s → %s" % [carta, _carta.definicion.valor_impreso]
	var resultado := "%s\n%s · −%s fichas · Saldo %s" % [linea_taller(momento(vendido, _carta)), efecto, objeto.precio, campana.saldo]
	var encargo := _progreso_encargo()
	if not encargo.is_empty():
		resultado += " · " + encargo
	confirmacion.text = resultado
	if not AjustesJuego.movimiento_reducido():
		for i in mini(3, objeto.precio):
			var ficha := TextureRect.new()
			ficha.texture = preload("res://recursos/hud/ficha_casino.png")
			ficha.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ficha.size = Vector2(30, 30)
			ficha.position = saldo.position
			add_child(ficha)
			var viaje := ficha.create_tween().set_parallel()
			viaje.tween_property(ficha, "position", Vector2(1340, 490), 0.36).set_delay(i * 0.06).set_trans(Tween.TRANS_QUAD)
			viaje.tween_property(ficha, "modulate:a", 0.0, 0.16).set_delay(0.20 + i * 0.06)
			viaje.chain().tween_callback(ficha.queue_free)
	compra_realizada.emit(vendido)
	_actualizar()
	_volver_al_catalogo()

func _progreso_encargo() -> String:
	if not campana.cumple("historia:restauradora.plan"):
		return ""
	var quien := GuionCasino.nombre_restauradora(campana)
	return "Encargo de %s · %s/3 transacciones" % ["Vera" if quien == "Vera" else "la Restauradora", mini(3, campana.transacciones_gabinete)]

func _volver_al_catalogo() -> void:
	var anterior := _producto
	_producto = ""
	_carta = null
	_rotular_salir()
	selector.hide()
	comparacion.hide()
	_enfocar_producto(anterior)
	_previsualizar(anterior)

func _enfocar_producto(id: String) -> void:
	for ficha in fichas:
		if ficha.id == id:
			ficha.grab_focus()
			return
	fichas[0].grab_focus()

func _unhandled_input(evento: InputEvent) -> void:
	if not visible or not Acciones.es_pulsacion(evento):
		return
	if evento.is_action_pressed(Acciones.VOLVER):
		if _producto.is_empty(): cerrar()
		else:
			confirmacion.text = _progreso_encargo()
			_volver_al_catalogo()
		get_viewport().set_input_as_handled()
