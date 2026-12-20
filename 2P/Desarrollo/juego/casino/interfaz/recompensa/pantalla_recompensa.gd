extends Control
## Recompensa tras vencer a un crupier (revisión de pantallas, 26 nov 2026).
## El crupier despide la mesa con su frase junto a su retrato; las tres cartas llegan boca abajo y
## se voltean una tras otra. Al enfocar o señalar una carta, el panel inferior dice qué cambia en
## la baraja (cantidad total y reparto por palos) antes de decidir. La primera pulsación elige la
## carta; «Añadir a la baraja» la confirma. Volver desmarca y conserva la oferta.

const Carta := preload("res://cartas/carta.tscn")
const Libro := preload("res://casino/interfaz/libro.gd")
const RotuloGlosario := preload("res://casino/interfaz/rotulo_glosario.gd")
const RETRATOS := {"custodio": "res://recursos/arte/custodio-grabado.png"}
const EFECTOS := {
	Palos.VELAS: "Cada Vela conservada en una mano válida suma +1 al multiplicador.",
	Palos.LLAVES: "Una vez por mano puedes devolverla al fondo del mazo y recibir otra carta.",
	Palos.RELOJES: "Vale uno menos que lo impreso: pides con menos riesgo, pero suma menos.",
	Palos.MASCARAS: "El valor de la Máscara se oculta hasta plantarte. Mientras tanto ves un intervalo.",
}
const ANCHO_CARTA := 196.0
const ALTO_CARTA := 278.0
const SEPARACION := 44.0
## Columna de contenido a la derecha del retrato.
const CONTENIDO := Rect2(500, 92, 820, 640)
const MARFIL := Color("f6e9cf")
const TINTA := Color("552736")
const TINTA_OSCURA := Color("37252a")
const FILETE := Color("ab816d")
const BANDEJA := Color("271a21")

signal resuelta(indice: int)
signal naipe_volteado
signal cancelada(contexto: String)

var cartas: Array[Button] = []
var boton_confirmar: Button
var boton_omitir: Button
var boton_fichas: Button
var dicho: Label
var titulo_detalle: Label
var texto_detalle: RotuloGlosario
var movimiento_reducido := false
var elegida := -1
var _opciones: Array[Dictionary] = []
var _baraja: Dictionary = {}
var _total := 0
var _saldo := 0
var _respondida := false
var _barras: Dictionary = {}
var _cifras: Dictionary = {}
var _cifra_total: Label
var _retrato: TextureRect
var _sello := TextureRect.new()
var _estampado: Tween
var _cabecera: Label
var _titulo: Label
var _premio: Label
var _nombre_jefe: Label
var _marca_elegida: Label
var aviso_volver: Label
var _tween: Tween
var _tween_barras: Tween
var _carta_en_vista := -1

func _init() -> void:
	name = "PantallaRecompensa"
	size = Vector2(1440, 810)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# El tema de la mesa da a las cartas su cifra con remate.
	theme = preload("res://temas/mesa.tres")
	hide()

func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.06, 0.035, 0.045, 0.94)
	fondo.size = size
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var marco := Panel.new()
	marco.position = Vector2(80, 48)
	marco.size = Vector2(1280, 714)
	marco.add_theme_stylebox_override("panel", Libro.panel_casa(MARFIL, FILETE))
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marco)
	marco.draw.connect(_dibujar_recibo.bind(marco))
	_construir_crupier()
	_construir_cabecera()
	_construir_detalle()
	_construir_botones()
	DispositivoEntrada.cambiado.connect(_actualizar_seleccion)

func _dibujar_recibo(papel: Control) -> void:
	papel.draw_rect(Rect2(1, 1, 392, 712), Color("ead8b8"))
	papel.draw_rect(Rect2(15, 15, 1250, 684), Color(TINTA, 0.38), false, 1)
	for x in range(12, 1270, 14):
		papel.draw_circle(Vector2(x, 1), 3, BANDEJA, true, -1, true)
		papel.draw_circle(Vector2(x, 713), 3, BANDEJA, true, -1, true)
	for y in range(22, 696, 10):
		papel.draw_circle(Vector2(393, y), 2.2, Color("a47b67"), true, -1, true)
	for y in [150, 472, 617]:
		papel.draw_line(Vector2(420, y), Vector2(1240, y), FILETE, 1.5)
	papel.draw_line(Vector2(52, 418), Vector2(352, 418), FILETE, 1.5)
	# Rayado de imprenta en los márgenes de la lámina y el talón.
	for y in range(32, 676, 7):
		for x in [21, 1260]:
			papel.draw_line(Vector2(x - 3, y + 3), Vector2(x + 3, y), Color(TINTA, 0.28), 1.0, true)

func _construir_crupier() -> void:
	var ventana := Panel.new()
	ventana.position = Vector2(112, 80)
	ventana.size = Vector2(340, 337)
	ventana.add_theme_stylebox_override("panel", Libro.caja(BANDEJA, TINTA))
	ventana.clip_contents = true
	ventana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ventana)
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_retrato.size = ventana.size
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retrato.modulate = Color("f5d2ad")
	ventana.add_child(_retrato)
	_nombre_jefe = Libro.rotulo("", 16, TINTA)
	_nombre_jefe.position = Vector2(132, 435)
	_nombre_jefe.size = Vector2(300, 24)
	add_child(_nombre_jefe)
	dicho = Libro.rotulo("", 24, TINTA_OSCURA, true)
	dicho.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dicho.position = Vector2(132, 478)
	dicho.size = Vector2(300, 244)
	add_child(dicho)

func _construir_cabecera() -> void:
	var membrete := Libro.rotulo("RECIBO DE LA CASA", 18, TINTA)
	membrete.position = Vector2(CONTENIDO.position.x, 76)
	add_child(membrete)
	_sello.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sello.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sello.size = Vector2(104, 104)
	_sello.pivot_offset = _sello.size * 0.5
	_sello.position = Vector2(1198, 77)
	_sello.rotation = deg_to_rad(8)
	_sello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grabado := Shader.new()
	grabado.code = """shader_type canvas_item;
void fragment() {
	vec4 imagen = texture(TEXTURE, UV);
	float luz = dot(imagen.rgb, vec3(0.30, 0.59, 0.11));
	float grano = fract(sin(dot(floor(UV * 256.0), vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(vec3(0.37, 0.10, 0.16), imagen.a * smoothstep(0.10, 0.66, luz) * mix(0.64, 1.0, grano));
}"""
	var tinta := ShaderMaterial.new()
	tinta.shader = grabado
	_sello.material = tinta
	add_child(_sello)
	_cabecera = Libro.rotulo("", 14, TINTA)
	_cabecera.position = Vector2(936, 80)
	add_child(_cabecera)
	_titulo = Libro.rotulo("Una carta de la casa", 50, TINTA, true)
	_titulo.position = Vector2(CONTENIDO.position.x, 100)
	add_child(_titulo)
	_premio = Libro.rotulo("", 21, TINTA_OSCURA)
	_premio.position = Vector2(CONTENIDO.position.x, 161)
	_premio.size = Vector2(CONTENIDO.size.x, 26)
	add_child(_premio)
	_marca_elegida = Libro.rotulo("ELEGIDA", 12, MARFIL)
	_marca_elegida.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marca_elegida.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var placa := StyleBoxFlat.new()
	placa.bg_color = TINTA
	_marca_elegida.add_theme_stylebox_override("normal", placa)
	_marca_elegida.size = Vector2(84, 22)
	_marca_elegida.hide()
	add_child(_marca_elegida)

func _construir_detalle() -> void:
	var panel := Panel.new()
	panel.position = Vector2(CONTENIDO.position.x, 524)
	panel.size = Vector2(CONTENIDO.size.x, 132)
	panel.add_theme_stylebox_override("panel", Libro.caja(Color("eee0c5"), Color("c1a48b")))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	titulo_detalle = Libro.rotulo("", 27, TINTA, true)
	titulo_detalle.position = Vector2(CONTENIDO.position.x + 22, 534)
	titulo_detalle.size = Vector2(420, 30)
	add_child(titulo_detalle)
	texto_detalle = RotuloGlosario.new()
	texto_detalle.name = "TextoDetalle"
	texto_detalle.position = Vector2(CONTENIDO.position.x + 22, 566)
	texto_detalle.size.x = 416
	add_child(texto_detalle)
	# El reparto de la baraja se imprime como un asiento en el recibo.
	var x := CONTENIDO.position.x + 462
	var rotulo := Libro.rotulo("TU BARAJA", 12, TINTA)
	rotulo.position = Vector2(x, 536)
	add_child(rotulo)
	_cifra_total = Libro.rotulo("", 14, TINTA_OSCURA)
	_cifra_total.position = Vector2(x + 150, 534)
	_cifra_total.size = Vector2(186, 20)
	_cifra_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_cifra_total)
	var y := 562.0
	for palo in Palos.TODOS:
		var nombre := Libro.rotulo(Palos.NOMBRES[palo], 13, TINTA_OSCURA)
		nombre.position = Vector2(x, y - 2)
		nombre.size = Vector2(76, 18)
		add_child(nombre)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.position = Vector2(x + 84, y + 7)
		barra.size = Vector2(196, 4)
		barra.max_value = 1.0
		barra.step = 0.0
		var pista := StyleBoxFlat.new()
		pista.bg_color = Color("d3bca3")
		var relleno := StyleBoxFlat.new()
		relleno.bg_color = FILETE
		barra.add_theme_stylebox_override("background", pista)
		barra.add_theme_stylebox_override("fill", relleno)
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(barra)
		_barras[palo] = barra
		var cifra := Libro.rotulo("", 13, TINTA_OSCURA)
		cifra.position = Vector2(x + 288, y - 2)
		cifra.size = Vector2(48, 18)
		cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(cifra)
		_cifras[palo] = cifra
		y += 22.0

func _construir_botones() -> void:
	boton_confirmar = _boton(_con_atajo("AÑADIR A LA BARAJA", Acciones.ACEPTAR), Vector2(CONTENIDO.position.x, 676), Vector2(400, 52), true)
	boton_confirmar.pressed.connect(_confirmar)
	boton_omitir = _boton(_con_atajo("SEGUIR SIN CARTA", Acciones.VOLVER), Vector2(CONTENIDO.position.x + 420, 676), Vector2(400, 52), false)
	boton_omitir.pressed.connect(func() -> void: _resolver(CampanaCasino.PASAR_RECOMPENSA))
	boton_fichas = _boton("COBRAR +%d FICHAS" % CampanaCasino.FICHAS_CUSTODIO, Vector2(CONTENIDO.position.x + 420, 676), Vector2(400, 52), false)
	boton_fichas.pressed.connect(func() -> void:
		if visible and boton_fichas.visible:
			_resolver(CampanaCasino.COBRAR_RECOMPENSA)
	)
	boton_fichas.focus_entered.connect(_mostrar.bind(CampanaCasino.COBRAR_RECOMPENSA))
	boton_fichas.mouse_entered.connect(_mostrar.bind(CampanaCasino.COBRAR_RECOMPENSA))
	boton_fichas.mouse_exited.connect(func() -> void:
		if not boton_fichas.has_focus():
			_restaurar_vista()
	)
	boton_omitir.focus_entered.connect(_mostrar.bind(-1))
	boton_confirmar.focus_entered.connect(func() -> void: _mostrar(elegida))
	aviso_volver = Libro.rotulo("", 15, TINTA)
	aviso_volver.position = Vector2(132, 720)
	add_child(aviso_volver)

## I9-05e: «TEXTO · atajo» con la tecla o el glifo del mando en uso.
static func _con_atajo(texto: String, accion: StringName) -> String:
	var atajo := Acciones.atajo_texto(accion)
	return texto if atajo.is_empty() else "%s  ·  %s" % [texto, atajo]

func _boton(texto: String, posicion: Vector2, medida: Vector2, primario: bool) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.position = posicion
	boton.size = medida
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.add_theme_font_override("font", Libro.SANS)
	boton.add_theme_font_size_override("font_size", Tipografia.MINIMA)
	var color := TINTA if primario else MARFIL
	var texto_color := MARFIL if primario else TINTA
	var normal := Libro.caja(color, TINTA)
	var realce := Libro.caja(TINTA.lightened(0.08) if primario else Color("e8d4b2"), TINTA)
	var foco := Libro.foco_redondeado(0, 2)
	foco.border_color = TINTA
	var apagado := Libro.caja(Color("e3d1b4"), FILETE)
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", realce)
	boton.add_theme_stylebox_override("focus", foco)
	boton.add_theme_stylebox_override("pressed", realce)
	boton.add_theme_stylebox_override("disabled", apagado)
	for estado in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		boton.add_theme_color_override(estado, texto_color)
	boton.add_theme_color_override("font_disabled_color", Color("654d48"))
	add_child(boton)
	return boton

## jefe: id de la mesa ("custodio"…); premio: fichas ganadas; baraja: la baraja actual del intento.
func presentar(jefe: String, frase: String, premio: int, superadas: int, opciones: Array[Dictionary], baraja: Array[CartaEnPartida], saldo := 0) -> void:
	_opciones = opciones
	_saldo = saldo
	_respondida = false
	elegida = -1
	_retrato.texture = load(RETRATOS.get(jefe, "res://casino/arte/personaje_%s.webp" % jefe))
	_nombre_jefe.text = str(CampanaCasino.NOMBRES.get(jefe, "")).to_upper()
	_ajustar_dicho(frase)
	if _estampado and _estampado.is_valid():
		_estampado.kill()
	_sello.visible = jefe in ["custodio", "recaudador", "coleccionista"]
	if _sello.visible:
		_sello.texture = load("res://recursos/hud/sello_%s.png" % jefe)
		_sello.scale = Vector2.ONE
		if not movimiento_reducido:
			_sello.scale = Vector2.ONE * 1.55
			_estampado = create_tween()
			_estampado.tween_property(_sello, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cabecera.text = "MESA SUPERADA  ·  SELLO %s DE 4" % ["I", "II", "III", "IV"][clampi(superadas - 1, 0, 3)]
	var ofrece_fichas := not opciones.is_empty() and CampanaCasino.ofrece_fichas(superadas)
	_titulo.text = "Una carta o fichas" if ofrece_fichas else "Una carta de la casa"
	boton_fichas.visible = ofrece_fichas
	boton_omitir.visible = not ofrece_fichas
	_premio.add_theme_font_size_override("font_size", Tipografia.lectura(18))
	titulo_detalle.add_theme_font_size_override("font_size", Tipografia.lectura(22))
	_premio.text = "Premio ya acreditado (+%s fichas)" % premio if premio > 0 else "Premio ya acreditado"
	if ofrece_fichas:
		boton_fichas.text = "COBRAR +%d FICHAS    ·    %d → %d" % [CampanaCasino.FICHAS_CUSTODIO, _saldo, _saldo + CampanaCasino.FICHAS_CUSTODIO]
	_baraja.clear()
	for palo in Palos.TODOS: _baraja[palo] = 0
	for carta in baraja:
		_baraja[carta.definicion.palo] = int(_baraja.get(carta.definicion.palo, 0)) + 1
	_total = baraja.size()
	for carta in cartas:
		remove_child(carta)
		carta.queue_free()
	cartas.clear()
	var ancho := opciones.size() * ANCHO_CARTA + maxi(opciones.size() - 1, 0) * SEPARACION
	var x0 := CONTENIDO.position.x + (CONTENIDO.size.x - ancho) * 0.5
	for i in range(opciones.size()):
		var datos := _datos_carta(opciones[i])
		var carta := Carta.instantiate() as Button
		carta.name = "Recompensa%d" % i
		carta.position = Vector2(x0 + i * (ANCHO_CARTA + SEPARACION), 210)
		carta.size = Vector2(ANCHO_CARTA, ALTO_CARTA)
		add_child(carta)
		carta.establecer_movimiento_reducido(movimiento_reducido)
		carta.presentar(datos if movimiento_reducido else {"palo": datos.palo, "oculta": true})
		_rotular(carta, i)
		carta.pressed.connect(_pulsar.bind(i))
		carta.focus_entered.connect(_mostrar.bind(i))
		carta.mouse_entered.connect(_mostrar.bind(i))
		carta.mouse_exited.connect(_restaurar_vista)
		cartas.append(carta)
	for i in range(cartas.size()):
		var vecino_izq := cartas[i - 1] if i > 0 else cartas[i]
		var vecino_der := cartas[i + 1] if i < cartas.size() - 1 else cartas[i]
		cartas[i].focus_neighbor_left = vecino_izq.get_path()
		cartas[i].focus_neighbor_right = vecino_der.get_path()
	boton_confirmar.focus_neighbor_top = cartas[0].get_path() if not cartas.is_empty() else NodePath()
	boton_omitir.focus_neighbor_top = cartas[-1].get_path() if not cartas.is_empty() else NodePath()
	boton_fichas.focus_neighbor_top = boton_omitir.focus_neighbor_top
	_actualizar_seleccion()
	_mostrar(-1, false)
	show()
	_revelar()
	if not cartas.is_empty():
		cartas[0].grab_focus()
	else:
		boton_omitir.grab_focus()

## La frase entera cabe en el talón: la letra baja de 24 a 15 puntos si hace falta.
func _ajustar_dicho(frase: String) -> void:
	dicho.text = frase
	for puntos in range(24, 14, -1):
		dicho.add_theme_font_size_override("font_size", puntos)
		if dicho.get_line_count() * (dicho.get_line_height() + dicho.get_theme_constant("line_spacing")) <= 242:
			break

func _datos_carta(opcion: Dictionary) -> Dictionary:
	var datos := opcion.duplicate()
	datos.valor_efectivo = maxi(1, int(datos.valor) - 1) if datos.palo == Palos.RELOJES else datos.valor
	return datos

## Las cartas entran boca abajo y se voltean de izquierda a derecha.
func _revelar() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if cartas.is_empty():
		return
	if movimiento_reducido:
		naipe_volteado.emit()
		return
	_tween = create_tween()
	for i in range(cartas.size()):
		cartas[i].animar_entrada(0.08 * i)
		_tween.tween_interval(0.32 if i == 0 else 0.16)
		_tween.tween_callback(_voltear.bind(i))

## Termina la animación de entrada en el acto (para pruebas y capturas).
func revelar_ya() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for i in range(cartas.size()):
		_voltear(i)

func establecer_movimiento_reducido(reducido: bool) -> void:
	movimiento_reducido = reducido
	for carta in cartas:
		carta.establecer_movimiento_reducido(reducido)
	if reducido and visible and not _opciones.is_empty():
		revelar_ya()
		_mostrar(_carta_en_vista, false)

func _voltear(indice: int) -> void:
	var estaba_oculta: bool = bool(cartas[indice]._vista.get("oculta", false))
	cartas[indice].presentar(_datos_carta(_opciones[indice]))
	_rotular(cartas[indice], indice)
	if estaba_oculta:
		naipe_volteado.emit()

## La carta escribe su propia ayuda al presentarse; aquí se sustituye por la de la recompensa.
func _rotular(carta: Button, indice: int) -> void:
	carta.set_meta("ayuda", _resumen(_opciones[indice]))
	carta.tooltip_text = _resumen(_opciones[indice])
	carta.accessibility_name = carta.tooltip_text

func _resumen(opcion: Dictionary) -> String:
	var texto := "Añadir %s de %s a la baraja" % [opcion.valor, Palos.NOMBRES[opcion.palo]]
	if opcion.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE:
		texto += ". Cuenta como dos cartas para Racha; para el umbral vale %s" % opcion.valor
	return texto

func _pulsar(indice: int) -> void:
	if _respondida or indice < 0 or indice >= cartas.size():
		return
	elegida = indice
	_actualizar_seleccion()
	_mostrar(indice)

func _confirmar() -> void:
	if elegida >= 0:
		_resolver(elegida)

func _resolver(indice: int) -> void:
	if _respondida or not visible:
		return
	if indice == CampanaCasino.PASAR_RECOMPENSA and not boton_omitir.visible:
		return
	_respondida = true
	resuelta.emit(indice)

func _restaurar_vista() -> void:
	var foco := get_viewport().gui_get_focus_owner()
	var indice := cartas.find(foco as Button)
	if foco == boton_fichas:
		indice = CampanaCasino.COBRAR_RECOMPENSA
	elif indice < 0:
		indice = elegida
	_mostrar(indice)

func _actualizar_seleccion() -> void:
	# El sello es la selección; el borde de la carta se reserva al foco y al puntero.
	boton_confirmar.disabled = elegida < 0
	var alternativa := boton_fichas if boton_fichas.visible else boton_omitir
	for carta in cartas:
		carta.focus_neighbor_bottom = carta.get_path_to(boton_confirmar if elegida >= 0 else alternativa)
	boton_confirmar.focus_neighbor_left = boton_confirmar.get_path_to(boton_confirmar)
	boton_confirmar.focus_neighbor_right = boton_confirmar.get_path_to(alternativa)
	alternativa.focus_neighbor_left = alternativa.get_path_to(boton_confirmar if elegida >= 0 else alternativa)
	alternativa.focus_neighbor_right = alternativa.get_path_to(alternativa)
	boton_confirmar.text = _con_atajo("MARCA UNA CARTA", Acciones.ACEPTAR) if elegida < 0 else _con_atajo("AÑADIR A LA BARAJA", Acciones.ACEPTAR)
	boton_omitir.text = "PASAR SIN CARTA"
	aviso_volver.text = Acciones.rotulo_previo("cancelar selección" if elegida >= 0 else "conserva el recibo", Acciones.VOLVER)
	if elegida >= 0:
		boton_confirmar.focus_neighbor_top = cartas[elegida].get_path()
	_marca_elegida.visible = elegida >= 0
	if elegida >= 0:
		var carta := cartas[elegida]
		_marca_elegida.position = carta.position + Vector2((ANCHO_CARTA - _marca_elegida.size.x) * 0.5, ALTO_CARTA + 10)

## Muestra el efecto de la carta y cómo cambiaría la baraja; con -1, el reparto actual.
func _mostrar(indice: int, animar := true) -> void:
	_carta_en_vista = indice
	if _tween_barras != null and _tween_barras.is_valid():
		_tween_barras.kill()
	_tween_barras = null
	if animar and not movimiento_reducido and is_visible_in_tree():
		_tween_barras = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var palo := ""
	if indice >= 0 and indice < _opciones.size():
		var opcion := _opciones[indice]
		palo = opcion.palo
		var nombre := "%s de %s" % [opcion.valor, Palos.NOMBRES[palo]]
		if opcion.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE:
			nombre += "  ·  Racha ×2"
		titulo_detalle.text = nombre
		var texto := str(EFECTOS[palo])
		if palo == Palos.RELOJES:
			texto += " Este suma %s." % maxi(1, int(opcion.valor) - 1)
		if opcion.get("rasgo", "") == CartaEnPartida.RASGO_RACHA_DOBLE:
			texto = "Cuenta como dos cartas para Racha. " + texto
		texto_detalle.presentar(texto, 16, TINTA_OSCURA)
	elif indice == CampanaCasino.COBRAR_RECOMPENSA and boton_fichas.visible:
		titulo_detalle.text = "Saldo del Gabinete: %d → %d" % [_saldo, _saldo + CampanaCasino.FICHAS_CUSTODIO]
		var tienda := CampanaCasino.TIENDA
		texto_detalle.presentar("Retirar cuesta %d, subir %d y bajar %d. El cobro sustituye la carta." % [
			tienda.buscar("eliminar").precio, tienda.buscar("subir").precio, tienda.buscar("bajar").precio], 16, TINTA_OSCURA)
	else:
		titulo_detalle.text = "Elige una carta"
		texto_detalle.presentar("Señala una carta para ver su efecto y cómo cambia tu baraja.", 16, TINTA_OSCURA)
	# Sobre papel, el resaltado del glosario se imprime en granate.
	var dorado := "[color=#%s]" % Libro.ORO.to_html(false)
	if texto_detalle.text.contains(dorado):
		texto_detalle.text = texto_detalle.text.replace(dorado, "[color=#8b3145]")
	var total := _total + (1 if not palo.is_empty() else 0)
	_cifra_total.text = "%s cartas" % _total if palo.is_empty() else "%s → %s cartas" % [_total, total]
	var mayor := 1
	for p in Palos.TODOS:
		mayor = maxi(mayor, int(_baraja[p]) + (1 if p == palo else 0))
	for p in Palos.TODOS:
		var actual := int(_baraja[p])
		var nuevo := actual + (1 if p == palo else 0)
		var barra: ProgressBar = _barras[p]
		var avance := float(nuevo) / mayor
		if _tween_barras == null:
			barra.value = avance
		else:
			_tween_barras.tween_property(barra, "value", avance, 0.22)
		var relleno: StyleBoxFlat = barra.get_theme_stylebox("fill")
		relleno.bg_color = TINTA if p == palo else FILETE
		var cifra: Label = _cifras[p]
		cifra.text = str(actual) if p != palo else "%s→%s" % [actual, nuevo]
		cifra.add_theme_color_override("font_color", TINTA if p == palo else TINTA_OSCURA)

func _unhandled_input(evento: InputEvent) -> void:
	if not visible or not Acciones.es_pulsacion(evento):
		return
	var puerto := get_viewport()
	if evento.is_action_pressed(Acciones.VOLVER):
		var tenia_seleccion := elegida >= 0
		var anterior := elegida
		elegida = -1
		_actualizar_seleccion()
		if tenia_seleccion:
			cartas[anterior].grab_focus()
			_mostrar(anterior)
		cancelada.emit("seleccion" if tenia_seleccion else "pendiente")
	elif evento is InputEventKey and evento.keycode in [KEY_1, KEY_2, KEY_3] and evento.keycode - KEY_1 < cartas.size():
		cartas[evento.keycode - KEY_1].grab_focus()
		_pulsar(evento.keycode - KEY_1)
	else:
		return
	puerto.set_input_as_handled()
