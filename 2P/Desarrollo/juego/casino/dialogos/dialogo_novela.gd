extends Control
## Presentación compartida de las conversaciones (I4-06, ampliada en I5-10).
##
## - ADV: retrato, cuadro inferior con nombre e intervención y respuestas encima del cuadro.
## - NVL: narración sobre una ilustración velada. Los párrafos se acumulan en una página
##   desplazable hasta que el guion solicita una página nueva.
## - Tarjeta: un título centrado (capítulos del prólogo).
## Cada intervención puede cambiar el fondo; un fondo sin archivo se dibuja como ilustración
## pendiente con su id y su descripción, hasta que se guarde el archivo.
## Escenario: los personajes entran y salen en tres posiciones ("escena" en la intervención);
## el que habla queda iluminado, los demás atenuados, y su cara aparece en el cuadro.
## Efectos de cinemática: fundido cruzado entre fondos, movimiento lento sobre una CG
## ("movimiento": "acercar" o "desplazar" en el fondo), "efecto": "temblor", "temblor_fuerte"
## o "destello" en una intervención, y viñeta en los bordes. Con movimiento reducido, nada se
## mueve ni destella. Clic, Enter, Espacio o E avanzan; si la línea se está
## escribiendo, la primera pulsación la completa. Esc cierra sin aplicar nada, salvo en una
## historia (`permitir_saltar`), que solo se deja con «Saltar». Con movimiento reducido el
## texto aparece completo.
## La barra del cuadro ofrece Historial (también con la rueda hacia arriba), Auto y Saltar,
## que adelanta líneas hasta la próxima elección (también manteniendo Ctrl).
## Los ajustes de lectura (velocidad, espera del modo automático, tamaño del texto y opacidad
## del cuadro) llegan con `configurar`.
## No conoce el juego: las condiciones las evalúa `evaluar`, las solicitudes se emiten,
## `describir` (opcional) completa una opción con {"icono", "detalle"} y `formatear`
## (opcional) sustituye marcas como {nombre} en textos y opciones.
## I9-07: el flujo de la conversación queda aquí; los efectos (EfectosNovela), el ritmo de
## lectura con Auto, «Saltar leído» y el registro de líneas vistas (LecturaNovela) y el
## historial (HistorialNovela) viven en módulos propios. Los miembros de antes se conservan
## como fachada para quien los usa desde fuera.

signal solicitud(id: String)
signal sonido(id: String)
signal musica_cambiada(marca: String)
signal cerrado
## «Saltar» en una historia: quien la abrió decide qué valores toman sus elecciones.
signal saltado

const Libro := preload("res://casino/interfaz/libro.gd")
const BASE := Vector2(1440, 810)
const VELOCIDAD := 55.0 ## Caracteres por segundo, por defecto.
const HISTORIAL_MAXIMO := HistorialNovela.MAXIMO
const PASO_SALTO := LecturaNovela.PASO_SALTO
const CAJA := Rect2(140, 600, 1160, 180)
## Cara pequeña en el cuadro: termina 18 px por encima de la barra de Historial, Auto y Saltar.
const CARA := 88.0
const CARA_ARRIBA := 34.0
const RETRATO := Rect2(150, 112, 376, 488)
## Área de lectura NVL dentro del marco a pantalla completa.
const PAGINA := Rect2(200, 94, 1040, 608)
const PAUSAS := {",": 0.09, ";": 0.15, "—": 0.14, "…": 0.29, ".": 0.19}
const FUNDIDO_FONDO := 0.6
const LADOS := {"izquierda": 330.0, "centro": 720.0, "derecha": 1110.0}
const ALTO_FIGURA := 510.0
const ATENUADO := Color(0.48, 0.48, 0.48)
const MUTED := Color("b9ad91")

var conversacion: Conversacion
var evaluar: Callable
var describir: Callable
var formatear: Callable
var reducido := false
## Historia (prólogo): Esc no cierra y aparece «Saltar».
var permitir_saltar := false
var actual := ""
var modo := "adv"
## Ajustes de lectura (ver `configurar`).
var velocidad := VELOCIDAD
var espera_auto := 1.5
var escala_texto := 1.0
var opacidad := 0.96
## Modo automático: avanza solo al terminar cada línea sin respuestas.
var auto: bool:
	get: return _lectura.auto
	set(valor): _lectura.poner_auto(valor)
## Adelanta líneas hasta la próxima elección.
var saltando: bool:
	get: return _lectura.saltando
	set(valor): _lectura.poner_salto(valor)
## [{"nombre", "texto"}] de las líneas mostradas, la más reciente al final.
var historial: Array[Dictionary]:
	get: return panel_historial.lineas
var barra: HBoxContainer
var audio: AudioCasino
var boton_historial: Button
var boton_auto: Button
var boton_adelantar: Button
var panel_historial := HistorialNovela.new()
var _lista_historial: VBoxContainer:
	get: return panel_historial.lista
var _desplazamiento: ScrollContainer:
	get: return panel_historial.desplazamiento
## O-1: el historial toma el foco en «Cerrar» y lo devuelve a la opción de detrás al cerrarse.
var boton_cerrar_historial: Button:
	get: return panel_historial.boton_cerrar
const PASO_HISTORIAL := HistorialNovela.PASO
var _lectura := LecturaNovela.new()
var _efectos: EfectosNovela
var retrato: TextureRect
var nombre: Label
var texto: Label
var texto_nvl: Label
var indicacion: Label
var respuestas: VBoxContainer
var botones: Array[Button] = []
var fondo: TextureRect
var fondo_previo: TextureRect
var pendiente: Panel
## Capa que se sacude con los efectos: fondos, ilustración pendiente y viñeta.
var escena: Control
var vineta: TextureRect
var destello: ColorRect
## Personajes en escena: id → TextureRect.
var presentes := {}
var escenario: Control
var cara: TextureRect
var _fundido: Tween
var boton_saltar: Button
## Id del fondo visible, o vacío.
var fondo_actual := ""
var _sombra: ColorRect
## N-6: velo de la narración NVL: menor sobre una ilustración, mayor sobre fondo oscuro.
const VELO_NVL_CG := 0.70
const VELO_NVL_OSCURO := 0.80
## Contraste mínimo del texto NVL contra la parte más clara de la ilustración velada (7:1).
const CONTRASTE_NVL := 7.0
const COLOR_VELO := Color(0.01, 0.03, 0.02)
## Sombra extra detrás del texto cuando una ilustración clara no llega al contraste mínimo.
var velo_texto: Panel
static var _tonos_claros := {}
var _marco_nvl: Panel
var _caja: Panel
var _placa: Panel
var _anexo: Control
var _opciones: Array = []
var _escritos := 0
var _desde := 0
var _texto_pendiente: Label
var _pagina_desplazable: ScrollContainer
var _velo_decision: ColorRect
var _decision_dramatica := false
var _tiempo_escritura := 0.0
var _pausa_escritura := 0.0
var _pulso_indicacion: Tween
var _pulso_retrato: Tween
var _figura_animada: TextureRect
var _entrada_retrato: Tween
var salto_total_habilitado := true
## «Saltar leído» (I8, guion §5): `lectura` recibe la clave de una línea y dice si ya se leyó
## en cualquier intento; `registrar` recibe las claves mostradas al cerrar. Sin `lectura`, todo
## cuenta como leído y el salto llega hasta la próxima elección, como antes.
var lectura: Callable:
	get: return _lectura.consulta
	set(valor): _lectura.consulta = valor
var registrar: Callable:
	get: return _lectura.registrar
	set(valor): _lectura.registrar = valor
## «Ocultar cuadro»: deja ver la ilustración. Cualquier pulsación lo devuelve.
var cuadro_oculto := false
var boton_ocultar: Button
var _hablante := ""
var musica_dramatica := "normal"

func _init() -> void:
	_efectos = EfectosNovela.new(self)

## El historial se crea con el diálogo; si este se libera sin haber entrado en el árbol, el
## panel aún no tiene padre y se libera aquí.
func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(panel_historial) and panel_historial.get_parent() == null:
		panel_historial.free()

func _ready() -> void:
	name = "DialogoNovela"
	size = BASE
	mouse_filter = Control.MOUSE_FILTER_STOP
	escena = Control.new()
	escena.size = BASE
	escena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(escena)
	fondo_previo = _capa_fondo()
	fondo = _capa_fondo()
	pendiente = Panel.new()
	pendiente.size = BASE
	pendiente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pendiente.add_theme_stylebox_override("panel", _estilo_pendiente())
	pendiente.hide()
	escena.add_child(pendiente)
	_texto_pendiente = Libro.rotulo("", 16, MUTED)
	_texto_pendiente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_pendiente.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_pendiente.position = Vector2(220, 40)
	_texto_pendiente.size = Vector2(1000, 60)
	pendiente.add_child(_texto_pendiente)
	vineta = TextureRect.new()
	vineta.texture = _textura_vineta()
	vineta.size = BASE
	vineta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vineta.stretch_mode = TextureRect.STRETCH_SCALE
	vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vineta.hide()
	escena.add_child(vineta)
	destello = ColorRect.new()
	destello.color = Color(1, 0.97, 0.9, 0)
	destello.size = BASE
	destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(destello)
	_sombra = ColorRect.new()
	_sombra.color = Color(0.01, 0.03, 0.02, 0.45)
	_sombra.size = BASE
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sombra)
	velo_texto = Panel.new()
	velo_texto.name = "VeloTexto"
	velo_texto.position = PAGINA.position - Vector2(24, 18)
	velo_texto.size = PAGINA.size + Vector2(48, 36)
	velo_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mancha := StyleBoxFlat.new()
	mancha.bg_color = Color(COLOR_VELO, 1.0)
	mancha.set_corner_radius_all(18)
	mancha.shadow_color = Color(COLOR_VELO, 1.0)
	mancha.shadow_size = 36
	velo_texto.add_theme_stylebox_override("panel", mancha)
	velo_texto.hide()
	add_child(velo_texto)
	_marco_nvl = Panel.new()
	_marco_nvl.position = Vector2(20, 20)
	_marco_nvl.size = BASE - Vector2(40, 40)
	_marco_nvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var borde := StyleBoxFlat.new()
	borde.draw_center = false
	borde.border_color = Color(0.83, 0.71, 0.47, 0.45)
	borde.set_border_width_all(1)
	_marco_nvl.add_theme_stylebox_override("panel", borde)
	_marco_nvl.hide()
	add_child(_marco_nvl)
	escenario = Control.new()
	escenario.size = BASE
	escenario.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(escenario)
	retrato = TextureRect.new()
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.position = RETRATO.position
	retrato.size = RETRATO.size
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(retrato)
	_velo_decision = ColorRect.new()
	_velo_decision.size = BASE
	_velo_decision.color = Color(0.01, 0.025, 0.02, 0.62)
	_velo_decision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo_decision.hide()
	add_child(_velo_decision)
	_caja = Panel.new()
	_caja.position = CAJA.position
	_caja.size = CAJA.size
	_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_theme_stylebox_override("panel", Libro.caja(Color(0.043, 0.105, 0.082, opacidad), Color("a68a56")))
	add_child(_caja)
	var filigrana := preload("res://mesa/marco_casa.gd").new()
	filigrana.filetes = false
	filigrana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caja.add_child(filigrana)
	_placa = Panel.new()
	_placa.position = CAJA.position + Vector2(30, -24)
	_placa.size = Vector2(280, 46)
	_placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa.add_theme_stylebox_override("panel", Libro.caja(Color("13251e"), Color("a88b5d")))
	add_child(_placa)
	var campana := TextureRect.new()
	campana.texture = preload("res://casino/dialogos/arte/campana_adv.webp")
	campana.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	campana.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	campana.position = Vector2(13, 11)
	campana.size = Vector2(24, 24)
	campana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa.add_child(campana)
	var separador := ColorRect.new()
	separador.position = Vector2(16, 42)
	separador.size = Vector2(248, 1)
	separador.color = Color("aa8c58")
	separador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa.add_child(separador)
	nombre = Libro.rotulo("", 27, Libro.PAPEL, true)
	nombre.position = _placa.position + Vector2(48, 4)
	nombre.size = Vector2(219, 38)
	add_child(nombre)
	cara = TextureRect.new()
	cara.position = CAJA.position + Vector2(30, CARA_ARRIBA)
	cara.size = Vector2(CARA, CARA)
	cara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cara.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cara.hide()
	add_child(cara)
	texto = Libro.rotulo("", 22, Libro.PAPEL)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	texto.position = CAJA.position + Vector2(36, 38)
	texto.size = Vector2(CAJA.size.x - 72, 104)
	add_child(texto)
	texto_nvl = Libro.rotulo("", 24, Libro.PAPEL)
	texto_nvl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_nvl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	texto_nvl.add_theme_constant_override("line_spacing", 6)
	texto_nvl.hide()
	_pagina_desplazable = ScrollContainer.new()
	_pagina_desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pagina_desplazable.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_pagina_desplazable)
	texto_nvl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pagina_desplazable.add_child(texto_nvl)
	_pagina_desplazable.get_v_scroll_bar().changed.connect(_seguir_pagina_nvl)
	indicacion = Libro.rotulo("◆", 19, Libro.ORO)
	indicacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	indicacion.position = CAJA.end - Vector2(236, 34)
	indicacion.size = Vector2(210, 22)
	indicacion.accessibility_name = "Continuar"
	add_child(indicacion)
	respuestas = VBoxContainer.new()
	respuestas.add_theme_constant_override("separation", 8)
	respuestas.position = Vector2(CAJA.end.x - 520, CAJA.position.y - 20)
	respuestas.size = Vector2(520, 0)
	add_child(respuestas)
	respuestas.resized.connect(_colocar_respuestas)
	boton_saltar = Button.new()
	boton_saltar.name = "SaltarEscena"
	boton_saltar.text = "Saltar escena"
	# I9-05a: el mando lo alcanza con su botón (panel táctil) o subiendo desde la primera
	# respuesta; el foco se ve y ○ lo devuelve a donde estaba.
	boton_saltar.focus_mode = Control.FOCUS_ALL
	boton_saltar.position = Vector2(BASE.x - 170, 24)
	boton_saltar.size = Vector2(130, 40)
	boton_saltar.custom_minimum_size = Vector2(130, 40)
	boton_saltar.add_theme_stylebox_override("focus", Libro.foco_redondeado(8, 3))
	boton_saltar.add_theme_color_override("font_focus_color", Libro.PAPEL)
	boton_saltar.focus_exited.connect(_al_salir_de_saltar)
	boton_saltar.add_theme_font_override("font", Libro.SANS)
	boton_saltar.add_theme_font_size_override("font_size", 16)
	boton_saltar.add_theme_color_override("font_color", MUTED)
	boton_saltar.add_theme_stylebox_override("normal", _caja_respuesta(Color(0.04, 0.11, 0.09, 0.8), Color("645c44")))
	boton_saltar.add_theme_stylebox_override("hover", _caja_respuesta(Color("2c493b"), Libro.ORO))
	boton_saltar.add_theme_stylebox_override("pressed", _caja_respuesta(Color("10251f"), Libro.ORO, 1))
	boton_saltar.pressed.connect(saltar)
	boton_saltar.hide()
	add_child(boton_saltar)
	boton_saltar.resized.connect(_colocar_saltar)
	barra = HBoxContainer.new()
	# UI-04: cuatro acciones separadas por un punto medio, no una sola frase apretada.
	barra.add_theme_constant_override("separation", 14)
	add_child(barra)
	boton_historial = _boton_barra("Historial", abrir_historial)
	boton_auto = _boton_barra("Auto", alternar_auto)
	boton_auto.toggle_mode = true
	boton_adelantar = _boton_barra("Saltar leído", alternar_salto)
	boton_adelantar.toggle_mode = true
	boton_ocultar = _boton_barra("Ocultar", alternar_cuadro)
	_lectura.auto_cambiado.connect(boton_auto.set_pressed_no_signal)
	_lectura.salto_cambiado.connect(boton_adelantar.set_pressed_no_signal)
	for indice in range(barra.get_child_count() - 1, 0, -1):
		var punto := Libro.rotulo("·", Tipografia.MINIMA, Color(Libro.ORO, 0.55))
		punto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		barra.add_child(punto)
		barra.move_child(punto, indice)
	DispositivoEntrada.cambiado.connect(_actualizar_atajos_lectura)
	_actualizar_atajos_lectura()
	panel_historial.construir(BASE)
	add_child(panel_historial)
	_aplicar_modo()
	hide()
	visibility_changed.connect(func() -> void:
		if not visible: _limpiar_animaciones()
	)

func _capa_fondo() -> TextureRect:
	var capa := TextureRect.new()
	capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	capa.size = BASE
	capa.pivot_offset = BASE * 0.5
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.hide()
	escena.add_child(capa)
	return capa

## Bordes oscuros de las cinemáticas.
static func _textura_vineta() -> GradientTexture2D:
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(0, 0, 0, 0))
	gradiente.set_color(1, Color(0.0, 0.01, 0.005, 0.78))
	gradiente.add_point(0.55, Color(0, 0, 0, 0))
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.05, 1.05)
	textura.width = 256
	textura.height = 144
	return textura

func _boton_barra(texto_boton: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto_boton
	boton.focus_mode = Control.FOCUS_NONE
	boton.flat = true
	boton.add_theme_font_override("font", Libro.SANS)
	boton.add_theme_font_size_override("font_size", Tipografia.MINIMA)
	boton.add_theme_color_override("font_color", MUTED)
	boton.add_theme_color_override("font_hover_color", Libro.PAPEL)
	boton.add_theme_color_override("font_pressed_color", Libro.ORO)
	boton.add_theme_color_override("font_hover_pressed_color", Libro.ORO)
	boton.pressed.connect(accion)
	if audio != null:
		audio.vincular_boton(boton)
	barra.add_child(boton)
	return boton

## Botón de respuesta con esquinas de 6 px y bisel que se hunde al pulsarlo (UI-04).
static func _caja_respuesta(fondo: Color, borde: Color, bisel := 3) -> StyleBoxFlat:
	var estilo := Libro.caja_boton(fondo, borde, 14, bisel)
	estilo.set_corner_radius_all(6)
	return estilo

## Velocidad del texto (caracteres por segundo; 0 o menos, instantáneo), espera del modo
## automático en segundos, escala del texto (1.0 = normal) y opacidad del cuadro (0 a 1).
func configurar(ajustes: Dictionary) -> void:
	velocidad = float(ajustes.get("velocidad", VELOCIDAD))
	espera_auto = float(ajustes.get("espera_auto", 1.5))
	escala_texto = float(ajustes.get("escala_texto", 1.0))
	panel_historial.escala_texto = escala_texto
	opacidad = clampf(float(ajustes.get("opacidad", 0.96)), 0.2, 1.0)
	if texto == null:
		return
	texto.add_theme_font_size_override("font_size", roundi(22 * escala_texto))
	_caja.add_theme_stylebox_override("panel", Libro.caja(Color(0.043, 0.105, 0.082, opacidad), Color("a68a56")))
	_aplicar_modo()
	if visible:
		_ajustar_texto()
		if not botones.is_empty():
			_colocar_respuestas()

## Abre la conversación en la entrada que corresponda al progreso. false si no hay ninguna.
func abrir(datos: Conversacion, condicion: Callable, movimiento_reducido := false, descripcion := Callable(), barra_lectura := true) -> bool:
	conversacion = datos
	evaluar = condicion
	describir = descripcion
	reducido = movimiento_reducido
	var inicio := conversacion.inicio(evaluar)
	if inicio.is_empty():
		return false
	fondo_actual = ""
	fondo.hide()
	fondo_previo.hide()
	pendiente.hide()
	vineta.visible = permitir_saltar
	_vaciar_escenario()
	destello.color.a = 0.0
	escena.position = Vector2.ZERO
	texto_nvl.text = ""
	_hablante = ""
	boton_saltar.visible = salto_total_habilitado and permitir_saltar
	barra.visible = barra_lectura
	_lectura.reiniciar()
	panel_historial.hide()
	mostrar_cuadro()
	show()
	_mostrar(inicio)
	return true

## Un control propio de quien abre el diálogo (por ejemplo, las cifras de una mesa), encima
## del cuadro y a la derecha de la placa. null lo quita.
func poner_anexo(control: Control) -> void:
	if is_instance_valid(_anexo):
		remove_child(_anexo)
		_anexo.queue_free()
	_anexo = control
	if control == null:
		return
	add_child(control)
	move_child(control, _caja.get_index())
	# A la derecha, sobre el borde del cuadro: a la izquierda quedaba detrás del retrato del
	# crupier (las cifras de la Coleccionista no se leían).
	control.reset_size()
	var ancho := control.get_combined_minimum_size().x
	control.position = Vector2(_caja.position.x + _caja.size.x - ancho - 40, _caja.position.y - 78)
	control.visible = modo == "adv"

func escribiendo() -> bool:
	return visible and _activa().visible_characters >= 0

func _activa() -> Label:
	return texto if modo == "adv" else texto_nvl

func _formato(cadena: String) -> String:
	return str(formatear.call(cadena)) if formatear.is_valid() else cadena

func _mostrar(id: String) -> void:
	actual = id
	_lectura.marcar(clave_linea(id))
	var linea := conversacion.intervencion(id)
	var nuevo_modo := str(linea.get("modo", "adv"))
	var continuar_pagina: bool = modo == "nvl" and nuevo_modo == "nvl" and not linea.get("pagina_nueva", false)
	_decision_dramatica = linea.get("decision", "") in ["moral", "ruta"]
	musica_dramatica = str(linea.get("musica", "normal"))
	_poner_fondo(str(linea.get("fondo", fondo_actual)))
	for cambio: Dictionary in linea.get("escena", []):
		_cambiar_escenario(cambio)
	modo = nuevo_modo
	_aplicar_modo()
	var frase := _formato(str(linea.get("texto", "")))
	if modo == "adv":
		var ruta := conversacion.retrato(id)
		var quien := str(linea.get("personaje", ""))
		var retrato_anterior := retrato.texture
		if presentes.is_empty():
			retrato.texture = load(ruta) if not ruta.is_empty() and ResourceLoader.exists(ruta) else null
		else:
			# Con personajes en escena, el retrato grande cede su sitio a la cara en el cuadro.
			retrato.texture = null
		_encuadrar_retrato()
		if retrato.texture != null and (retrato_anterior != retrato.texture or _hablante != quien):
			_animar_retrato(retrato, retrato_anterior == null)
		# I6-08: si quien habla ya está de cuerpo entero en escena, su figura y la placa con su
		# nombre lo identifican; la cara pequeña solo aparece para quien habla fuera de escena.
		_mostrar_cara(ruta if not presentes.is_empty() and not presentes.has(quien) else "")
		if presentes.has(quien) and linea.has("expresion"):
			var nueva := conversacion.imagen(quien, str(linea.expresion))
			if ResourceLoader.exists(nueva):
				var figura: TextureRect = presentes[quien]
				var imagen: Texture2D = load(nueva)
				var cambio_expresion := figura.texture != imagen
				if cambio_expresion:
					figura.texture = imagen
				if cambio_expresion or _hablante != quien:
					_animar_retrato(figura)
		elif presentes.has(quien) and _hablante != quien:
			_animar_retrato(presentes[quien])
		_hablante = quien
		nombre.text = _formato(conversacion.nombre(id))
		_placa.visible = not nombre.text.is_empty()
		nombre.visible = _placa.visible
		texto.text = frase
		_desde = 0
	else:
		retrato.texture = null
		_mostrar_cara("")
		var anterior := texto_nvl.text + "\n\n" if continuar_pagina and not texto_nvl.text.is_empty() else ""
		texto_nvl.text = anterior + frase
		_desde = anterior.length()
		if not continuar_pagina:
			_pagina_desplazable.scroll_vertical = 0
	_ajustar_texto()
	_resaltar(str(linea.get("personaje", "")) if modo == "adv" else "")
	_opciones = conversacion.opciones(id, evaluar)
	_quitar_respuestas()
	indicacion.hide()
	_parar(_pulso_indicacion)
	_pulso_indicacion = null
	_tiempo_escritura = 0.0
	_pausa_escritura = 0.0
	_escritos = _desde
	_lectura.espera = 0.0
	_activa().visible_characters = _desde
	musica_cambiada.emit(musica_dramatica)
	panel_historial.anotar(nombre.text if modo == "adv" else "", frase)
	if not str(linea.get("sonido", "")).is_empty():
		sonido.emit(str(linea.sonido))
	var efectos = linea.get("efecto", [])
	for efecto in (efectos if efectos is Array else [efectos]):
		aplicar_efecto(str(efecto))
	if not str(linea.get("solicitud", "")).is_empty():
		solicitud.emit(str(linea.solicitud))
	if reducido or velocidad <= 0.0:
		completar()

## Muestra u oculta las piezas del cuadro según el modo de la intervención.
func _aplicar_modo() -> void:
	var adv := modo == "adv"
	_caja.visible = adv
	_placa.visible = adv
	nombre.visible = adv
	texto.visible = adv
	_pagina_desplazable.visible = not adv
	texto_nvl.visible = not adv
	if is_instance_valid(_anexo):
		_anexo.visible = adv
	_marco_nvl.visible = modo == "nvl"
	# La narración y las tarjetas dejan ver la ilustración entera.
	if escenario != null:
		escenario.visible = adv
	# H-08 y N-6: la narración NVL vela la ilustración al 70 % y un fondo oscuro sin CG al 80 %.
	# Si la parte clara de la ilustración no llega a 7:1 con el texto, se oscurece la página.
	var con_cg := modo == "nvl" and fondo.visible and fondo.texture != null
	var velo_nvl := VELO_NVL_CG if con_cg else VELO_NVL_OSCURO
	_sombra.color = Color(COLOR_VELO, 0.45 if adv else (velo_nvl if modo == "nvl" else 0.6))
	var refuerzo := refuerzo_texto(fondo.texture) if con_cg else 0.0
	velo_texto.visible = refuerzo > 0.0
	velo_texto.self_modulate.a = refuerzo
	if modo == "tarjeta":
		_pagina_desplazable.position = Vector2(220, 200)
		_pagina_desplazable.size = Vector2(1000, 400)
		texto_nvl.custom_minimum_size.y = 400
		texto_nvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texto_nvl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		texto_nvl.add_theme_font_override("font", Libro.SERIF)
		texto_nvl.add_theme_font_size_override("font_size", 44)
		texto_nvl.add_theme_color_override("font_color", Libro.ORO)
	else:
		_pagina_desplazable.position = PAGINA.position
		_pagina_desplazable.size = PAGINA.size
		texto_nvl.custom_minimum_size.y = 0
		texto_nvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		texto_nvl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		# La narración usa la letra de época; el cuadro ADV conserva la de lectura rápida.
		texto_nvl.add_theme_font_override("font", Libro.SERIF)
		texto_nvl.add_theme_font_size_override("font_size", 28)
		texto_nvl.add_theme_color_override("font_color", Libro.PAPEL)
		texto_nvl.add_theme_color_override("font_outline_color", Color(0.0, 0.02, 0.01, 0.85))
		texto_nvl.add_theme_constant_override("outline_size", 6)
	indicacion.position = CAJA.end - Vector2(236, 34)
	if modo != "tarjeta":
		texto_nvl.add_theme_font_size_override("font_size", roundi(28 * escala_texto))
	if barra != null:
		barra.reset_size()
		barra.position = Vector2(CAJA.position.x + 30, CAJA.end.y - 40)

## Reserva el pie para los controles y conserva el tamaño elegido en Opciones.
func _ajustar_texto() -> void:
	if modo != "adv":
		return
	var origen := CAJA.position.y + 38
	var limite := barra.position.y - 8
	var visibles := texto.visible_characters
	texto.visible_characters = -1
	var alto := float(texto.get_line_count() * texto.get_line_height())
	texto.visible_characters = visibles
	var extra := maxf(0.0, alto - (limite - origen))
	texto.position.y = origen - extra
	texto.size.y = limite - texto.position.y
	_caja.position.y = CAJA.position.y - extra
	_caja.size.y = CAJA.size.y + extra
	_placa.position.y = _caja.position.y - 24
	nombre.position.y = _placa.position.y + 4
	cara.position.y = _caja.position.y + CARA_ARRIBA
	retrato.position.y = _caja.position.y - retrato.size.y
	if is_instance_valid(_anexo):
		_anexo.position.y = _caja.position.y - 78

## Luminancia relativa de un color sRGB (WCAG).
static func luminancia(color: Color) -> float:
	var lineal := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * lineal.call(color.r) + 0.7152 * lineal.call(color.g) + 0.0722 * lineal.call(color.b)

static func contraste(a: Color, b: Color) -> float:
	var la := luminancia(a)
	var lb := luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

## Tono claro (percentil 90) de la ilustración en la zona de la página NVL, como lo cubre el
## fondo a pantalla completa. Se calcula una vez por textura.
static func tono_claro(textura: Texture2D) -> Color:
	if textura == null:
		return Color.BLACK
	var clave := textura.resource_path if not textura.resource_path.is_empty() else str(textura.get_instance_id())
	if _tonos_claros.has(clave):
		return _tonos_claros[clave]
	var imagen := textura.get_image()
	if imagen == null:
		return Color.BLACK
	imagen = imagen.duplicate()
	if imagen.is_compressed():
		imagen.decompress()
	# Cubre el lienzo de 1440 × 810 como STRETCH_KEEP_ASPECT_COVERED y mira la página.
	var escala := maxf(BASE.x / imagen.get_width(), BASE.y / imagen.get_height())
	var visible := BASE / escala
	var origen := (Vector2(imagen.get_size()) - visible) * 0.5
	var zona := Rect2(origen + PAGINA.position / escala, PAGINA.size / escala)
	var recorte := imagen.get_region(Rect2i(zona))
	recorte.resize(64, 40, Image.INTERPOLATE_BILINEAR)
	var tonos: Array[Color] = []
	for y in recorte.get_height():
		for x in recorte.get_width():
			tonos.append(recorte.get_pixel(x, y))
	tonos.sort_custom(func(a: Color, b: Color) -> bool: return luminancia(a) < luminancia(b))
	var claro := tonos[int(tonos.size() * 0.9)]
	_tonos_claros[clave] = claro
	return claro

## Opacidad extra detrás del texto NVL para que la parte clara de la ilustración, ya velada
## al 70 %, quede a 7:1 del texto. 0 si el velo basta.
static func refuerzo_texto(textura: Texture2D) -> float:
	if textura == null:
		return 0.0
	var visto := tono_claro(textura).lerp(COLOR_VELO, VELO_NVL_CG)
	if contraste(Libro.PAPEL, visto) >= CONTRASTE_NVL:
		return 0.0
	for paso in range(1, 18):
		var alfa := paso * 0.05
		if contraste(Libro.PAPEL, visto.lerp(COLOR_VELO, alfa)) >= CONTRASTE_NVL:
			return alfa
	return 0.85

## Cambia el fondo si la intervención trae otro. Sin archivo, dibuja la ilustración pendiente.
func _poner_fondo(id: String) -> void:
	if id == fondo_actual:
		return
	_parar(_fundido)
	fondo_actual = id
	var datos := conversacion.fondo(id) if not id.is_empty() else {}
	var ruta := str(datos.get("ruta", ""))
	var imagen: Texture2D = datos.get("textura")
	if imagen == null and not ruta.is_empty() and ResourceLoader.exists(ruta):
		imagen = load(ruta)
	var con_imagen := imagen != null
	# Fundido cruzado: la imagen anterior queda debajo mientras aparece la nueva.
	var fundir := permitir_saltar and not reducido and is_inside_tree() and (fondo.visible or pendiente.visible)
	fondo_previo.texture = fondo.texture
	fondo_previo.visible = fundir and fondo.visible
	fondo_previo.scale = fondo.scale
	fondo_previo.position = fondo.position
	_efectos.parar_fondo()
	fondo.scale = Vector2.ONE
	fondo.position = Vector2.ZERO
	fondo.texture = imagen
	fondo.visible = con_imagen
	pendiente.visible = not con_imagen and not id.is_empty()
	_texto_pendiente.text = "Ilustración pendiente · %s\n%s" % [id, str(datos.get("descripcion", ""))]
	if fundir:
		_fundido = create_tween().set_parallel()
		for capa: CanvasItem in [fondo, pendiente]:
			capa.modulate.a = 0.0
			_fundido.tween_property(capa, "modulate:a", 1.0, FUNDIDO_FONDO)
		_fundido.chain().tween_callback(fondo_previo.hide)
	else:
		fondo.modulate.a = 1.0
		pendiente.modulate.a = 1.0
	_mover_fondo(str(datos.get("movimiento", "")))

## Movimiento lento sobre una ilustración: "acercar" (zoom) o "desplazar" (paneo).
func _mover_fondo(tipo: String) -> void:
	_efectos.mover_fondo(tipo)

## Efecto de una intervención: "temblor", "temblor_fuerte" o "destello".
func aplicar_efecto(efecto: String) -> void:
	_efectos.aplicar(efecto)

## Un personaje entra en una posición o sale ("todos" vacía el escenario).
func _cambiar_escenario(cambio: Dictionary) -> void:
	if cambio.has("sale"):
		var saliente := str(cambio.sale)
		for id: String in (presentes.keys() if saliente == "todos" else [saliente]):
			_retirar(id)
		return
	var quien := str(cambio.get("entra", ""))
	var ruta := conversacion.imagen(quien, str(cambio.get("expresion", "")))
	if quien.is_empty() or not ResourceLoader.exists(ruta):
		return
	var figura: TextureRect = presentes.get(quien)
	var nueva := figura == null
	if nueva:
		figura = TextureRect.new()
		figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		escenario.add_child(figura)
		presentes[quien] = figura
	var nueva_textura: Texture2D = load(ruta)
	var cambio_expresion := not nueva and figura.texture != nueva_textura
	figura.texture = nueva_textura
	var medida := figura.texture.get_size() * (ALTO_FIGURA / figura.texture.get_height())
	figura.size = medida
	var destino := Vector2(float(LADOS.get(str(cambio.get("lado", "centro")), 720.0)) - medida.x * 0.5, CAJA.position.y + 10 - medida.y)
	figura.set_meta("destino", destino)
	if nueva and not reducido and is_inside_tree():
		figura.position = destino + Vector2(0, 24)
		figura.modulate.a = 0.0
		var entrada := figura.create_tween().set_parallel()
		figura.set_meta("transicion", entrada)
		entrada.tween_property(figura, "position", destino, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		entrada.tween_property(figura, "modulate:a", 1.0, 0.35)
	else:
		_parar(figura.get_meta("transicion") if figura.has_meta("transicion") else null)
		figura.position = destino
		figura.modulate.a = 1.0
	if cambio_expresion:
		_animar_retrato(figura)

func _retirar(id: String) -> void:
	var figura: TextureRect = presentes.get(id)
	if figura == null:
		return
	presentes.erase(id)
	_parar(figura.get_meta("transicion") if figura.has_meta("transicion") else null)
	if reducido or not is_inside_tree():
		figura.queue_free()
		return
	var salida := figura.create_tween()
	figura.set_meta("transicion", salida)
	salida.tween_property(figura, "modulate:a", 0.0, 0.3)
	salida.tween_callback(figura.queue_free)

func _vaciar_escenario() -> void:
	for figura in escenario.get_children():
		_parar(figura.get_meta("transicion") if figura.has_meta("transicion") else null)
		escenario.remove_child(figura)
		figura.queue_free()
	presentes.clear()

func _animar_retrato(figura: TextureRect, entrada := false) -> void:
	_parar(_pulso_retrato)
	if is_instance_valid(_figura_animada):
		_figura_animada.scale = Vector2.ONE
	if reducido:
		return
	_figura_animada = figura
	figura.pivot_offset = Vector2(figura.size.x * 0.5, figura.size.y)
	if entrada:
		_parar(_entrada_retrato)
		var destino := figura.position.x
		figura.position.x -= 14
		_entrada_retrato = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_entrada_retrato.tween_property(figura, "position:x", destino, 0.25)
	_pulso_retrato = create_tween().set_trans(Tween.TRANS_SINE)
	_pulso_retrato.tween_property(figura, "scale", Vector2(1.014, 1.02), 0.14)
	_pulso_retrato.tween_property(figura, "scale", Vector2.ONE, 0.24)

func _limpiar_animaciones() -> void:
	_parar(_pulso_indicacion)
	_parar(_entrada_retrato)
	_parar(_pulso_retrato)
	retrato.scale = Vector2.ONE
	_parar(_fundido)
	_efectos.detener()
	_vaciar_escenario()
	fondo_previo.hide()

func establecer_movimiento_reducido(activo: bool) -> void:
	if reducido == activo:
		return
	reducido = activo
	if not activo or not visible:
		return
	_parar(_fundido)
	fondo_previo.hide()
	fondo.modulate.a = 1.0
	fondo.position = Vector2.ZERO
	fondo.scale = Vector2.ONE
	pendiente.modulate.a = 1.0
	_efectos.detener()
	_parar(_pulso_indicacion)
	indicacion.modulate.a = 1.0
	_parar(_entrada_retrato)
	_parar(_pulso_retrato)
	retrato.scale = Vector2.ONE
	_encuadrar_retrato()
	for figura: TextureRect in escenario.get_children():
		_parar(figura.get_meta("transicion", null) if figura.has_meta("transicion") else null)
		if figura in presentes.values():
			figura.position = figura.get_meta("destino", figura.position)
			figura.scale = Vector2.ONE
			figura.modulate.a = 1.0
		else:
			escenario.remove_child(figura)
			figura.queue_free()
	if escribiendo():
		completar()

## Ilumina al que habla y atenúa al resto; con narración, todos quedan a media luz.
func _resaltar(quien: String) -> void:
	for id: String in presentes:
		var color := Color.WHITE if id == quien else (Color(0.75, 0.75, 0.75) if quien.is_empty() else ATENUADO)
		presentes[id].self_modulate = color

## Cara del que habla en el cuadro (la parte alta de su imagen), o nada.
func _mostrar_cara(ruta: String) -> void:
	var visible_cara := not ruta.is_empty() and ResourceLoader.exists(ruta)
	cara.visible = visible_cara and modo == "adv"
	texto.position.x = CAJA.position.x + (150 if cara.visible else 36)
	texto.size.x = CAJA.size.x - (186 if cara.visible else 72)
	if not visible_cara:
		return
	var imagen: Texture2D = load(ruta)
	var recorte := AtlasTexture.new()
	recorte.atlas = imagen
	var lado := imagen.get_width() * 0.5
	recorte.region = Rect2((imagen.get_width() - lado) * 0.5, imagen.get_height() * 0.06, lado, lado)
	cara.texture = recorte

static func _parar(animacion: Tween) -> void:
	if animacion != null and animacion.is_valid():
		animacion.kill()

static func _estilo_pendiente() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("06100d")
	estilo.border_color = Color(0.83, 0.71, 0.47, 0.35)
	estilo.set_border_width_all(2)
	estilo.set_expand_margin_all(-18)
	return estilo

## El retrato recortado conserva su proporción y se apoya sobre el cuadro de texto.
func _encuadrar_retrato() -> void:
	if retrato.texture == null:
		return
	var proporcion := retrato.texture.get_size()
	var escala := minf(RETRATO.size.x / proporcion.x, RETRATO.size.y / proporcion.y)
	var medida := proporcion * escala
	retrato.size = medida
	retrato.position = Vector2(RETRATO.get_center().x - medida.x * 0.5, RETRATO.end.y - medida.y)

## Muestra la línea entera y, después, sus respuestas o la indicación para seguir.
func completar() -> void:
	_activa().visible_characters = -1
	# Con movimiento reducido la línea ya se completó al mostrarse: no se repiten las respuestas.
	_quitar_respuestas()
	if modo == "nvl":
		_desplazar_pagina.call_deferred(actual)
	if _opciones.is_empty():
		indicacion.accessibility_name = "Continuar" if not conversacion.siguiente(actual, evaluar).is_empty() else "Cerrar"
		indicacion.modulate.a = 1.0
		indicacion.show()
		if not reducido and (_pulso_indicacion == null or not _pulso_indicacion.is_valid()):
			_pulso_indicacion = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			_pulso_indicacion.tween_property(indicacion, "modulate:a", 0.43, 0.55)
			_pulso_indicacion.tween_property(indicacion, "modulate:a", 1.0, 0.55)
		return
	var junto_a_personajes := not presentes.is_empty()
	var ancho := 760.0 if _decision_dramatica else (420.0 if junto_a_personajes else 520.0)
	# Cierre de I7: las opciones con efecto (la oferta inicial) se ensanchan con el texto grande
	# para no salirse por arriba de la pantalla al 140 %.
	var con_detalle := describir.is_valid() and _opciones.any(func(o: Dictionary) -> bool: return not describir.call(o).is_empty())
	if con_detalle and not _decision_dramatica:
		ancho = minf(ancho * maxf(1.0, escala_texto), BASE.x - 2 * 48.0)
	_velo_decision.visible = _decision_dramatica
	respuestas.add_theme_constant_override("separation", 14 if _decision_dramatica else 8)
	for indice in _opciones.size():
		var boton := Button.new()
		boton.text = _formato(str(_opciones[indice].get("texto", "")))
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT if modo == "nvl" and not _decision_dramatica else HORIZONTAL_ALIGNMENT_CENTER
		boton.custom_minimum_size = Vector2(ancho, 66 if _decision_dramatica else 44)
		boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var extra: Dictionary = describir.call(_opciones[indice]) if describir.is_valid() else {}
		var tiene_detalle := not str(extra.get("detalle", "")).is_empty()
		if tiene_detalle:
			# El efecto empieza en una línea propia y puede ocupar varias líneas.
			boton.text += "\n" + str(extra.detalle)
			boton.custom_minimum_size.y = 66
		if ResourceLoader.exists(str(extra.get("icono", ""))):
			boton.icon = load(str(extra.icono))
			boton.expand_icon = true
			boton.add_theme_constant_override("icon_max_width", 50)
			boton.add_theme_constant_override("h_separation", 12)
		boton.add_theme_font_override("font", Libro.SANS)
		boton.add_theme_font_size_override("font_size", roundi((23 if _decision_dramatica else 18) * escala_texto))
		boton.add_theme_color_override("font_color", Libro.PAPEL)
		if _decision_dramatica:
			boton.add_theme_stylebox_override("normal", _caja_respuesta(Color("211812"), Color("a17c48")))
			boton.add_theme_stylebox_override("hover", _caja_respuesta(Color("3d2b1a"), Libro.ORO))
			var foco_moral := _caja_respuesta(Color("3d2b1a"), Libro.ORO)
			foco_moral.set_border_width_all(2)
			foco_moral.border_width_bottom = 3
			boton.add_theme_stylebox_override("focus", foco_moral)
			boton.add_theme_stylebox_override("pressed", _caja_respuesta(Color("2a1d12"), Libro.ORO, 1))
			# El rombo dorado acompaña al foco en las decisiones que cambian la historia.
			var rombo := Libro.rotulo("◆", 17, Libro.ORO)
			rombo.name = "Rombo"
			rombo.position = Vector2(16, 0)
			rombo.size = Vector2(20, boton.custom_minimum_size.y)
			rombo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			rombo.hide()
			boton.add_child(rombo)
			boton.focus_entered.connect(rombo.show)
			boton.focus_exited.connect(rombo.hide)
		else:
			boton.add_theme_stylebox_override("normal", _caja_respuesta(Color("19392f"), Color("645c44")))
			boton.add_theme_stylebox_override("hover", _caja_respuesta(Color("2c493b"), Libro.ORO))
			boton.add_theme_stylebox_override("focus", _caja_respuesta(Color("2c493b"), Libro.PAPEL))
			boton.add_theme_stylebox_override("pressed", _caja_respuesta(Color("10251f"), Libro.ORO, 1))
		if tiene_detalle:
			for estado in [&"normal", &"hover", &"focus", &"pressed"]:
				var estilo := boton.get_theme_stylebox(estado)
				estilo.content_margin_top = 12
				estilo.content_margin_bottom = 12
		boton.pressed.connect(elegir.bind(indice))
		if audio != null:
			audio.vincular_boton(boton, not _decision_dramatica)
		respuestas.add_child(boton)
		botones.append(boton)
		if botones.size() == 1:
			boton.focus_neighbor_top = boton.get_path_to(boton_saltar) if boton_saltar.visible else NodePath()
			# I9-A2: y de vuelta, ↓ desde «Saltar escena» regresa a la primera respuesta.
			boton_saltar.focus_neighbor_bottom = boton_saltar.get_path_to(boton) if boton_saltar.visible else NodePath()
	respuestas.size = Vector2(ancho, 0)
	respuestas.position.x = (BASE.x - ancho) * 0.5
	_colocar_respuestas()
	botones[0].grab_focus()

func _colocar_respuestas() -> void:
	if botones.is_empty():
		return
	var alto := maxf(respuestas.size.y, respuestas.get_combined_minimum_size().y)
	var tope := _caja.position.y - 24
	if modo == "nvl" and not _decision_dramatica:
		# Las preguntas normales de la narración van al pie de la página, alineadas con el texto, y la
		# página se acorta para que ningún párrafo quede debajo de las opciones (antes se centraban
		# encima del texto y lo tapaban).
		respuestas.position = Vector2(PAGINA.position.x, PAGINA.end.y - alto)
		_pagina_desplazable.size.y = maxf(120.0, respuestas.position.y - 24.0 - PAGINA.position.y)
		_desplazar_pagina.call_deferred(actual)
	elif _decision_dramatica or modo == "nvl":
		respuestas.position.y = minf((BASE.y - alto) * 0.5, tope - alto) if modo == "adv" else (BASE.y - alto) * 0.5
	else:
		# H-07: una lista larga (las preguntas de la anfitriona al 140 %) no sube sobre el HUD:
		# se compacta y empieza bajo la franja superior.
		if tope - alto - 10 < MARGEN_SUPERIOR_OPCIONES:
			alto = _compactar_respuestas()
		respuestas.position.y = maxf(MARGEN_SUPERIOR_OPCIONES, tope - alto - 10)

## Franja superior reservada al nombre de la sala y al HUD.
const MARGEN_SUPERIOR_OPCIONES := 92.0

func _compactar_respuestas() -> float:
	var separacion := 4
	respuestas.add_theme_constant_override("separation", separacion)
	var alto := float(separacion * (botones.size() - 1))
	for boton in botones:
		boton.custom_minimum_size.y = 0
		for estado in [&"normal", &"hover", &"focus"]:
			var estilo := boton.get_theme_stylebox(estado)
			if estilo is StyleBoxFlat:
				estilo.content_margin_top = 5
				estilo.content_margin_bottom = 5
		alto += boton.get_combined_minimum_size().y
	respuestas.size.y = alto
	return alto

func _seguir_pagina_nvl() -> void:
	if visible and modo == "nvl" and _desde > 0:
		_desplazar_pagina.call_deferred(actual)

func _desplazar_pagina(linea: String) -> void:
	if visible and modo == "nvl" and actual == linea:
		var desplazamiento := _pagina_desplazable.get_v_scroll_bar()
		_pagina_desplazable.scroll_vertical = ceili(desplazamiento.max_value - desplazamiento.page)

func _quitar_respuestas() -> void:
	_velo_decision.hide()
	if modo == "nvl":
		_pagina_desplazable.size = PAGINA.size
	for boton in botones:
		respuestas.remove_child(boton)
		boton.queue_free()
	botones.clear()
	boton_saltar.focus_neighbor_bottom = NodePath()

func _process(delta: float) -> void:
	if not visible or panel_historial.visible:
		return
	var hay_opciones := not _opciones.is_empty()
	var espera_linea := espera_auto + (_activa().text.length() - _desde) * 0.012
	match _lectura.paso(delta, Input.is_key_pressed(KEY_CTRL), escribiendo(), hay_opciones, espera_linea):
		LecturaNovela.Paso.ESCRIBIR:
			pass
		LecturaNovela.Paso.AVANZAR:
			avanzar()
			return
		LecturaNovela.Paso.COMPLETAR:
			if escribiendo(): completar()
			return
		LecturaNovela.Paso.SALTAR_LINEA:
			if escribiendo(): completar()
			if _opciones.is_empty(): avanzar()
			return
		_:
			return
	if velocidad <= 0.0:
		completar()
		return
	var etiqueta := _activa()
	_tiempo_escritura += delta
	var total := etiqueta.get_total_character_count()
	var paso := 1.0 / velocidad
	while _escritos < total and _tiempo_escritura >= paso + _pausa_escritura:
		_tiempo_escritura -= paso + _pausa_escritura
		var signo := etiqueta.text[_escritos]
		_escritos += 1
		_pausa_escritura = float(PAUSAS.get(signo, 0.0))
		if signo == "." and _escritos < total and etiqueta.text[_escritos] == ".":
			_pausa_escritura = 0.0
	etiqueta.visible_characters = _escritos
	if _escritos >= total:
		completar()

## Clic, Enter o E: completa la línea, pasa a la siguiente o cierra. Con respuestas, espera.
func avanzar() -> void:
	if escribiendo():
		completar()
	elif not _opciones.is_empty():
		return
	else:
		var destino := conversacion.siguiente(actual, evaluar)
		if destino.is_empty():
			cerrar()
		else:
			_mostrar(destino)

func elegir(indice: int) -> void:
	if indice < 0 or indice >= _opciones.size() or escribiendo():
		return
	var opcion: Dictionary = _opciones[indice]
	if _decision_dramatica:
		sonido.emit("decision")
	if not str(opcion.get("solicitud", "")).is_empty():
		solicitud.emit(str(opcion.solicitud))
	var destino := str(opcion.get("ir", ""))
	if destino.is_empty():
		cerrar()
	else:
		_mostrar(destino)

func alternar_auto() -> void:
	_lectura.alternar_auto()

func alternar_salto() -> void:
	_lectura.alternar_salto()

func _detener_salto() -> void:
	_lectura.detener_salto()

## Clave de «Saltar leído» (H-03); ver LecturaNovela.clave.
func clave_linea(id: String) -> String:
	return LecturaNovela.clave(conversacion, id)

func _registrar_lectura() -> void:
	_lectura.registrar_mostradas()

## Controles de lectura que se ocultan para mirar la ilustración.
func _interfaz_lectura() -> Array[CanvasItem]:
	var lista: Array[CanvasItem] = [_sombra, velo_texto, _marco_nvl, _caja, _placa, nombre, texto, _pagina_desplazable,
		indicacion, respuestas, barra, cara, retrato, _velo_decision, boton_saltar]
	if is_instance_valid(_anexo):
		lista.append(_anexo)
	return lista.filter(func(nodo: CanvasItem) -> bool: return nodo != null)

func alternar_cuadro() -> void:
	if cuadro_oculto:
		mostrar_cuadro()
		return
	cuadro_oculto = true
	_detener_salto()
	for nodo in _interfaz_lectura():
		nodo.modulate.a = 0.0

func mostrar_cuadro() -> void:
	cuadro_oculto = false
	for nodo in _interfaz_lectura():
		nodo.modulate.a = 1.0

func abrir_historial() -> void:
	panel_historial.abrir()

func cerrar_historial() -> void:
	panel_historial.cerrar()

func _desplazar_historial(evento: InputEvent) -> void:
	panel_historial.desplazar(evento)

func cerrar() -> void:
	if not visible:
		return
	_registrar_lectura()
	panel_historial.hide()
	hide()
	poner_anexo(null)
	cerrado.emit()

## Control que tenía el foco antes de llevarlo a «Saltar escena» (I9-05a).
var _foco_antes_de_saltar: Control

func puede_saltar() -> bool:
	return visible and permitir_saltar and salto_total_habilitado and boton_saltar.visible

## Lleva el foco a «Saltar escena» sin saltar todavía: ✕ confirma y ○ vuelve.
func enfocar_saltar() -> void:
	if not puede_saltar():
		return
	var previo := get_viewport().gui_get_focus_owner()
	boton_saltar.grab_focus()
	_foco_antes_de_saltar = previo if previo != boton_saltar else null

## Devuelve el foco al control previsto: la respuesta que lo tenía, o ninguno durante la lectura.
func devolver_foco_saltar() -> void:
	var previo := _foco_antes_de_saltar
	if is_instance_valid(previo) and previo.is_visible_in_tree():
		previo.grab_focus()
	elif not botones.is_empty() and is_instance_valid(botones[0]):
		botones[0].grab_focus()
	else:
		boton_saltar.release_focus()
	_foco_antes_de_saltar = null

## I9-A1: si el foco pasa a otra respuesta, se olvida el origen; si lo toma una capa encima
## (Historial, Pausa) o queda sin dueño un momento, se conserva para volver a él con ○.
func _al_salir_de_saltar() -> void:
	_olvidar_origen_si_procede.call_deferred()

func _olvidar_origen_si_procede() -> void:
	if not is_inside_tree():
		return
	var foco := get_viewport().gui_get_focus_owner()
	if foco != null and foco != boton_saltar and (foco in botones or not is_instance_valid(_foco_antes_de_saltar)):
		_foco_antes_de_saltar = null

func _colocar_saltar() -> void:
	boton_saltar.position.x = BASE.x - 40 - boton_saltar.size.x

## Deja la historia sin terminarla. Solo con `permitir_saltar`.
func saltar() -> void:
	if not visible or not permitir_saltar or not salto_total_habilitado:
		return
	_registrar_lectura()
	hide()
	saltado.emit()

func _gui_input(evento: InputEvent) -> void:
	if not evento is InputEventMouseButton or not evento.pressed:
		return
	if cuadro_oculto or evento.button_index == MOUSE_BUTTON_RIGHT:
		alternar_cuadro()
		accept_event()
		return
	if evento.button_index == MOUSE_BUTTON_WHEEL_UP and modo != "nvl" and barra.visible and not panel_historial.visible:
		abrir_historial()
		accept_event()
	elif evento.button_index == MOUSE_BUTTON_LEFT and not panel_historial.visible:
		avanzar()
		accept_event()

## Atajos de la barra (H-05): teclas libres durante la lectura y botones del mando que en la
## mesa piden, se plantan o devuelven llaves, y aquí no hacen nada más. I9-05d: salen del mapa
## de entrada, así que un botón reasignado cambia también el texto de la barra.
const ATAJOS := {
	"Historial": &"lectura_historial", "Auto": &"lectura_auto",
	"Saltar leído": &"lectura_saltar_leido", "Ocultar": &"lectura_ocultar",
}

func _actualizar_atajos_lectura() -> void:
	for boton: Button in [boton_historial, boton_auto, boton_adelantar, boton_ocultar]:
		var titulo: String = boton.get_meta(&"titulo", boton.text)
		boton.set_meta(&"titulo", titulo)
		var atajo := Acciones.atajo_visible(ATAJOS[titulo])
		boton.text = titulo if atajo.is_empty() else "%s · %s" % [titulo, atajo]
	barra.reset_size()
	var tactil := DispositivoEntrada.tipo == DispositivoEntrada.Tipo.MANDO and MapaEntrada.boton(&"saltar_escena") == JOY_BUTTON_TOUCHPAD
	boton_saltar.icon = preload("res://entrada/icono-panel-tactil.svg") if tactil else null
	boton_saltar.text = "Saltar escena" if tactil else Acciones.aviso("Saltar escena", &"saltar_escena")
	boton_saltar.accessibility_name = "Panel táctil · Saltar escena" if tactil else boton_saltar.text
	boton_saltar.tooltip_text = "Panel táctil" if tactil else ""
	boton_saltar.reset_size()
	boton_saltar.position.x = BASE.x - 40 - boton_saltar.size.x

## Qué atajo de la barra corresponde a la pulsación, o "".
static func atajo_de(evento: InputEvent) -> String:
	for nombre in ATAJOS:
		if evento.is_action(ATAJOS[nombre], true):
			return nombre
	return ""

## Cancelar atiende las capas del diálogo. La conversación avanza por sus líneas o sus opciones.
func _unhandled_input(evento: InputEvent) -> void:
	if not visible or not Acciones.es_pulsacion(evento):
		return
	var es_volver := evento.is_action_pressed(Acciones.VOLVER)
	if es_volver and conversacion != null and conversacion.resource_name.begins_with("aviso:"):
		get_viewport().set_input_as_handled()
		cerrar()
		return
	# I9-05a: con el foco en «Saltar escena», ○ (o volver a pulsar su botón) devuelve el foco.
	if boton_saltar.has_focus() and (es_volver or evento.is_action_pressed(&"saltar_escena")):
		devolver_foco_saltar()
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed(&"saltar_escena") and not panel_historial.visible:
		if puede_saltar():
			if cuadro_oculto:
				mostrar_cuadro()
			enfocar_saltar()
			get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed(Acciones.PAUSA) and not (es_volver and (cuadro_oculto or panel_historial.visible)):
		return
	if cuadro_oculto:
		mostrar_cuadro()
		get_viewport().set_input_as_handled()
		return
	if panel_historial.visible:
		if es_volver or evento.is_action_pressed(Acciones.ACEPTAR) or evento.is_action_pressed(Acciones.INTERACTUAR) or atajo_de(evento) == "Historial":
			cerrar_historial()
			get_viewport().set_input_as_handled()
		return
	if es_volver:
		get_viewport().set_input_as_handled()
		return
	var atajo := atajo_de(evento) if barra.visible else ""
	match atajo:
		"Historial":
			if modo != "nvl": abrir_historial()
		"Auto": alternar_auto()
		"Saltar leído": alternar_salto()
		"Ocultar": alternar_cuadro()
		_:
			if evento.is_action_pressed(Acciones.INTERACTUAR) or evento.is_action_pressed(Acciones.ACEPTAR):
				var foco := get_viewport().gui_get_focus_owner()
				if foco in botones and not escribiendo():
					elegir(botones.find(foco))
				else:
					avanzar()
			else:
				return
	get_viewport().set_input_as_handled()
