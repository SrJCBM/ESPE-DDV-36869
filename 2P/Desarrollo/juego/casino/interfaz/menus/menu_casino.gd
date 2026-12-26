extends Control
## Inicio y pausa (I4-07). Muestra pantallas y emite lo que elige el jugador; el casino decide
## qué congelar y cómo volver. Esc retrocede una pantalla: desde la pausa reanuda y desde el
## inicio no hace nada. Se navega con ratón, flechas, Tab y Enter.

signal entrar
var experiencia_casual := false
signal continuar
signal reanudar
signal volver_al_inicio
signal salir
signal movimiento_cambiado(reducido: bool)
## Cambió un ajuste de lectura de las conversaciones (I5-10).
signal lectura_cambiada
signal ver_baraja

const Libro := preload("res://casino/interfaz/libro.gd")
const PanelOpciones := preload("res://casino/interfaz/menus/panel_opciones.gd")
const PanelMando := preload("res://casino/interfaz/menus/panel_mando.gd")
## Subpantallas que vuelven a otra subpantalla, no a la raíz (I9-05).
const PADRES := {"configurar_mando": "opciones", "controles": "como_jugar", "glosario": "como_jugar"}
const RotuloGlosario := preload("res://casino/interfaz/rotulo_glosario.gd")
const PORTADAS := [
	preload("res://casino/interfaz/menus/arte/portada_invitacion.webp"),
	preload("res://casino/interfaz/menus/arte/portada_corvera.webp"),
]
const INTERVALO_PORTADA := 14.0
const FUNDIDO_PORTADA := 1.4
## Cada portada se desliza despacio hacia la izquierda mientras está a la vista (px del lienzo).
const PANEO_PORTADA := 72.0
const BASE := Vector2(1440, 810)
const MUTED := Color("b9ad91")
## Créditos (I5-10): el equipo y su parte, como en la exposición.
const CREDITOS := [
	["Julio", "Concepto, diseño visual y balance"],
	["Ariel", "Cartas, mecánicas, objetos y personajes"],
	["Kenned", "Programación, navegación, experiencia de usuario y narrativa"],
]
const GUIA_RAPIDA := [
	["Moverte", "{mover} para caminar. {interactuar} para hablar, entrar o examinar."],
	["Jugar una mano", "Iniciar cuesta una campanada. Pide cartas sin pasar el umbral. Plántate para revelar las Máscaras y puntuar."],
	["Salir del casino", "Gana tres sellos y derrota al Dueño. Abre el plano con {mapa}. La tienda está junto al Recaudador."],
]

var audio: AudioCasino
## Añade las pertenencias de la campaña al contenedor de la página.
var mostrar_inventario: Callable
## Devuelve si hay algo que se perdería al volver al inicio.
var intento_activo: Callable
## Devuelve el aviso de lo que se pierde al volver al inicio (opcional).
var texto_confirmar: Callable
## Devuelve si hay una partida guardada que se pueda continuar (opcional).
var hay_partida: Callable
const PanelDuelo := preload("res://duelo/panel.gd")
var especial: PanelDuelo
var pantalla := ""
var botones: Array[Button] = []
var _raiz := "inicio"
## I7-05: botón de la raíz que abrió la subpantalla, para devolverle el foco al volver.
var _indice_previo := -1
var _textos_guia: Array[Label] = []
## Panel de Opciones y de «Configurar mando» de la pantalla abierta (o null).
var panel_opciones: VBoxContainer
var panel_mando: HBoxContainer
var _lienzo := Control.new()
var _fondo: TextureRect
var _fondo_siguiente: TextureRect
var _sombra_portada: TextureRect
var _tempo_portada: Timer
var _fundido_portada: Tween
var _indice_portada := 0
var _marco_portada: Control
var _paneos := {}
var _velo := ColorRect.new()
var _panel := Panel.new()
var _contenido := VBoxContainer.new()

func _ready() -> void:
	name = "MenuCasino"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_lienzo)
	_lienzo.size = BASE
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var negro := ColorRect.new()
	negro.color = Color("0a1915")
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(negro)
	move_child(negro, 0)
	_fondo = _capa_portada()
	_fondo.texture = PORTADAS[0]
	_fondo_siguiente = _capa_portada()
	_fondo_siguiente.hide()
	_sombra_portada = _capa_portada()
	_sombra_portada.stretch_mode = TextureRect.STRETCH_SCALE
	_sombra_portada.size = BASE
	var degradado := Gradient.new()
	degradado.offsets = PackedFloat32Array([0.0, 0.34, 0.57, 1.0])
	degradado.colors = PackedColorArray([Color(0.01, 0.02, 0.018, 0.78), Color(0.01, 0.02, 0.018, 0.57), Color(0.01, 0.02, 0.018, 0.08), Color.TRANSPARENT])
	var sombra := GradientTexture2D.new()
	sombra.gradient = degradado
	sombra.width = 256
	sombra.height = 1
	_sombra_portada.texture = sombra
	_tempo_portada = Timer.new()
	_tempo_portada.wait_time = INTERVALO_PORTADA
	_tempo_portada.timeout.connect(_rotar_portada)
	add_child(_tempo_portada)
	_velo.size = BASE
	_velo.color = Color(0.015, 0.035, 0.026, 0.72)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.add_child(_velo)
	_panel.add_theme_stylebox_override("panel", Libro.caja(Color(0.06, 0.145, 0.12, 0.97), Libro.ORO))
	_lienzo.add_child(_panel)
	_contenido.add_theme_constant_override("separation", 10)
	_panel.add_child(_contenido)
	var filigrana := preload("res://mesa/marco_casa.gd").new()
	filigrana.name = "Filigrana"
	filigrana.filetes = false
	filigrana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(filigrana)
	# Si una etiqueta o un botón cambia de tamaño después de abrir, el marco vuelve a medirse.
	_contenido.minimum_size_changed.connect(_ajustar_marco)
	resized.connect(_adaptar)
	_adaptar()
	DispositivoEntrada.cambiado.connect(_al_cambiar_dispositivo)
	hide()

func _adaptar() -> void:
	var escala := minf(size.x / BASE.x, size.y / BASE.y)
	_lienzo.scale = Vector2.ONE * escala
	_lienzo.position = (size - BASE * escala) * 0.5

## Abre una pantalla: "inicio" o "pausa" son raíces; las demás vuelven a la raíz con Esc.
func abrir(nombre: String) -> void:
	var volviendo := nombre == _raiz and not pantalla.is_empty() and pantalla != _raiz and visible
	var desde := pantalla
	if pantalla == _raiz and nombre != _raiz and visible:
		_indice_previo = botones.find(get_viewport().gui_get_focus_owner())
	elif not volviendo:
		_indice_previo = -1
	if nombre in ["inicio", "pausa"]:
		_raiz = nombre
	pantalla = nombre
	show()
	var en_inicio := _raiz == "inicio"
	var portada := nombre == "inicio"
	_panel.get_node("Filigrana").visible = not portada and nombre not in ["practica", "duelo"]
	_detener_portada()
	_fondo.visible = en_inicio
	_sombra_portada.visible = portada
	_velo.visible = not portada
	if portada and not AjustesJuego.movimiento_reducido():
		_tempo_portada.start()
		_panear(_fondo)
	var marco: StyleBox = StyleBoxEmpty.new()
	if not portada:
		# I9-05: el marco de las subpantallas lleva esquinas suaves y sombra, como el Libro.
		var redondeado := Libro.panel_casa(Color(0.06, 0.145, 0.12, 0.97), Libro.ORO)
		redondeado.set_corner_radius_all(10)
		marco = redondeado
	_panel.add_theme_stylebox_override("panel", marco)
	negro_visible(en_inicio)
	for hijo in _contenido.get_children():
		_contenido.remove_child(hijo)
		hijo.queue_free()
	botones.clear()
	_textos_guia.clear()
	panel_opciones = null
	panel_mando = null
	match nombre:
		"inicio":
			_marco(Rect2(65, 22, 574, 698))
			var puerto := Libro.rotulo("P U E R T O   D E   C O R V E R A", 16, Libro.ORO)
			_contenido.add_child(puerto)
			var titulo := Libro.rotulo("La Última\nMesa", 91, Libro.PAPEL, true)
			titulo.add_theme_constant_override("line_spacing", -26)
			_contenido.add_child(titulo)
			var llave := Control.new()
			llave.custom_minimum_size = Vector2(372, 28)
			llave.draw.connect(_dibujar_llave.bind(llave))
			_contenido.add_child(llave)
			if hay_partida.is_valid() and hay_partida.call():
				_boton("Continuar", continuar.emit)
				_boton("Nueva partida", abrir.bind("confirmar_nueva"))
			else:
				_boton("Entrar al casino", abrir.bind("experiencia"))
			_accesos()
			_boton("Cómo jugar", abrir.bind("como_jugar"))
			_boton("Opciones", abrir.bind("opciones"))
			_boton("Créditos", abrir.bind("creditos"))
			_boton("Salir", salir.emit)
		"practica", "duelo":
			_marco(Rect2(80, 48, 1280, 714))
			especial = PanelDuelo.new()
			_contenido.add_child(especial)
			especial.volver.connect(abrir.bind("inicio"))
			especial.preparar(nombre, audio)
		"pausa":
			_marco(Rect2(470, 200, 500, 410))
			_titulo("Pausa", 44)
			_separador()
			_boton("Reanudar", reanudar.emit)
			_boton("Inventario", abrir.bind("inventario"))
			_boton("Cómo jugar", abrir.bind("como_jugar"))
			_boton("Opciones", abrir.bind("opciones"))
			_boton("Volver al inicio", _pedir_inicio)
		"opciones":
			_marco(Rect2(150, 90, 1140, 560))
			_titulo("Opciones", 40)
			var opciones := PanelOpciones.new()
			panel_opciones = opciones
			_contenido.add_child(opciones)
			opciones.construir(audio)
			opciones.movimiento_cambiado.connect(movimiento_cambiado.emit)
			opciones.lectura_cambiada.connect(lectura_cambiada.emit)
			opciones.configurar_mando.connect(abrir.bind("configurar_mando"))
			_separador()
			_boton("Volver", abrir.bind(_raiz))
			# I9-05: al volver de «Configurar mando», el foco vuelve a su botón.
			(opciones.boton_mando if desde == "configurar_mando" else opciones.primer_foco()).grab_focus()
		"configurar_mando":
			_marco(Rect2(60, 40, 1320, 660))
			_titulo("Configurar mando", 40)
			var mando := PanelMando.new()
			panel_mando = mando
			_contenido.add_child(mando)
			mando.construir()
			_separador()
			_boton("Volver", abrir.bind("opciones"))
			mando.enlazar_volver(botones.back())
			var foco := mando.primer_foco()
			if foco != null:
				foco.grab_focus.call_deferred()
		"controles":
			_marco(Rect2(150, 60, 1140, 620))
			_titulo("Controles", 40)
			var guia := GuiaControles.new()
			guia.name = "GuiaControles"
			guia.alto_cuerpo = 400.0
			guia.contexto = "Exploración"
			_contenido.add_child(guia)
			_separador()
			_boton("Volver", abrir.bind("como_jugar"))
			guia.botones_pestana[0].grab_focus.call_deferred()
		"creditos":
			_marco(Rect2(370, 150, 700, 500))
			_titulo("Créditos", 40)
			_nota("La Última Mesa · Desarrollo de Videojuegos · ESPE")
			_separador()
			for persona: Array in CREDITOS:
				_contenido.add_child(Libro.rotulo(persona[0], 30, Libro.PAPEL, true))
				_contenido.add_child(Libro.rotulo(persona[1], 17, MUTED))
			_separador()
			_nota("Hecho con Godot 4.7 y GUT. Letras: Cormorant Garamond y DM Sans.")
			_nota("Música original con los instrumentos de MuseScore_General (licencia MIT).")
			_nota("Ambientes y efectos con grabaciones CC0 de Freesound, Casino Audio de Kenney y VSCO 2 CE.")
			_boton("Volver", abrir.bind(_raiz))
		"como_jugar":
			_marco(Rect2(300, 144, 840, 510))
			_titulo("Cómo jugar", 40)
			for fila: Array in GUIA_RAPIDA:
				_contenido.add_child(Libro.rotulo(fila[0], 22, Libro.ORO, true))
				_textos_guia.append(_texto("", false))
			_al_cambiar_dispositivo()
			_separador()
			# I9-05: los atajos se dibujan como teclas (o glifos del mando) y siguen al dispositivo.
			var atajos := FilaAtajos.new()
			atajos.name = "Atajos"
			atajos.atajos = [[Acciones.BARAJA, "Baraja"], [Acciones.INVENTARIO, "Objetos"], [Acciones.AYUDA, "Reglas"], [Acciones.SONIDO, "Sonido"], [Acciones.PAUSA, "Pausa"]]
			_contenido.add_child(atajos)
			_separador()
			_boton("Ver los controles", abrir.bind("controles"))
			_boton("Glosario", abrir.bind("glosario"))
			if _raiz == "inicio":
				_boton("Práctica guiada", abrir.bind("practica"))
			_boton("Volver", abrir.bind(_raiz))
			if desde == "controles":
				botones[0].grab_focus()
			elif desde == "glosario":
				botones[1].grab_focus()
		"glosario":
			_marco(Rect2(240, 130, 960, 480))
			_titulo("Glosario", 40)
			_separador()
			for termino: String in RotuloGlosario.TERMINOS:
				var fila := HBoxContainer.new()
				var rotulo := Libro.rotulo(termino, Tipografia.lectura(18), Libro.ORO, true)
				rotulo.custom_minimum_size.x = 166
				fila.add_child(rotulo)
				var definicion := RotuloGlosario.new()
				definicion.custom_minimum_size.x = 680
				definicion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				definicion.presentar(RotuloGlosario.TERMINOS[termino], 16, Libro.PAPEL)
				fila.add_child(definicion)
				_contenido.add_child(fila)
			_separador()
			_boton("Volver", abrir.bind("como_jugar"))
		"inventario":
			_marco(Rect2(88, 20, 1264, BASE.y - 40))
			_titulo("Tus pertenencias", 40)
			var lectura := ScrollContainer.new()
			lectura.name = "LecturaInventario"
			lectura.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			lectura.follow_focus = true
			lectura.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_contenido.add_child(lectura)
			var pagina := VBoxContainer.new()
			pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lectura.add_child(pagina)
			pagina.minimum_size_changed.connect(_ajustar_libro.bind(pagina), CONNECT_DEFERRED)
			if mostrar_inventario.is_valid():
				mostrar_inventario.call(pagina)
			var pie := HBoxContainer.new()
			pie.name = "AccionesInventario"
			pie.add_theme_constant_override("separation", 16)
			_contenido.add_child(pie)
			if intento_activo.is_valid() and intento_activo.call():
				_boton("Ver baraja", ver_baraja.emit, 19, pie)
				botones.back().size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_boton("Volver", abrir.bind(_raiz), 19, pie)
		"confirmar":
			_marco(Rect2(420, 240, 600, 330))
			_titulo("¿Volver al inicio?", 38)
			_texto(str(texto_confirmar.call()) if texto_confirmar.is_valid() else "Se perderá el intento actual: la baraja, las fichas y los sellos.")
			_boton("Seguir jugando", abrir.bind("pausa"))
			_boton("Volver al inicio", volver_al_inicio.emit)
		"confirmar_nueva":
			_marco(Rect2(420, 240, 600, 330))
			_titulo("¿Empezar de nuevo?", 38)
			_texto("Se borrará la partida guardada: la baraja, las fichas y los sellos.")
			_boton("Cancelar", abrir.bind("inicio"))
			_boton("Empezar de nuevo", abrir.bind("experiencia"))
		"experiencia":
			_marco(Rect2(375, 164, 690, 468))
			_titulo("Elige tu experiencia", Tipografia.lectura(36))
			_boton("Visual Novel", _elegir_experiencia.bind(false), Tipografia.lectura(19))
			_texto("Prólogo completo y diálogos al ritmo de la historia.", false, Tipografia.lectura(18))
			_separador()
			_boton("Casual", _elegir_experiencia.bind(true), Tipografia.lectura(19))
			_texto("Escenas clave más breves. Conserva las mesas y las decisiones morales.", false, Tipografia.lectura(18))
			_separador()
			_boton("Volver", abrir.bind("inicio"), Tipografia.lectura(19))
	if volviendo and _indice_previo >= 0 and _indice_previo < botones.size():
		botones[_indice_previo].grab_focus()
	_ajustar_marco()

## El pie permanece fijo. Con pocas pertenencias el libro se recoge sobre el contenido.
func _ajustar_libro(pagina: Control) -> void:
	if pantalla != "inventario" or not is_instance_valid(pagina) or not pagina.is_inside_tree():
		return
	var pie_y_titulo := _contenido.get_combined_minimum_size().y
	var alto := clampf(pie_y_titulo + pagina.get_combined_minimum_size().y + 76, 330, BASE.y - 40)
	_panel.size.y = alto
	_panel.position.y = (BASE.y - alto) * 0.5
	_contenido.size.y = alto - 64

## La llave separa el título de las puertas de entrada al casino.
func _dibujar_llave(lienzo: Control) -> void:
	var oro := Libro.ORO
	for x in [10,21]:
		lienzo.draw_circle(Vector2(x,13),8,oro,false,1.5,true)
	lienzo.draw_line(Vector2(29,13),Vector2(356,13),oro,2)
	for x in [323,333,339,351]:
		lienzo.draw_line(Vector2(x,13),Vector2(x,23 if x != 333 else 18),oro,3)
	lienzo.draw_circle(Vector2(358,13),3,oro)

func _letra_portada(b: Button, primero: bool) -> void:
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(360, 49 if primero else 42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Libro.SERIF)
	b.add_theme_font_size_override("font_size", 31 if primero else 29)
	for estado in ["normal","hover","pressed","focus"]:
		var estilo := StyleBoxFlat.new()
		estilo.content_margin_left = 42
		estilo.bg_color = Color("e3c797") if primero else Color.TRANSPARENT
		if estado == "focus" or estado == "hover":
			estilo.bg_color = Color("f2dbaf") if primero else Color(0.32,0.22,0.10,0.68)
			estilo.border_width_left = 3
			estilo.border_color = Color("8a3422") if primero else Libro.ORO
		b.add_theme_stylebox_override(estado, estilo)
		b.add_theme_color_override("font_color" if estado == "normal" else "font_"+estado+"_color",Color("2c1b12") if primero else Libro.PAPEL)

func _accesos() -> void:
	for modo in ["practica", "duelo"]:
		var boton := Button.new()
		boton.text = "Práctica guiada" if modo == "practica" else "Duelo LAN"
		boton.name = modo
		_letra_portada(boton,false)
		boton.pressed.connect(abrir.bind(modo))
		if audio:
			audio.vincular_boton(boton)
		_contenido.add_child(boton)

func _elegir_experiencia(casual: bool) -> void:
	experiencia_casual = casual
	entrar.emit()

func _capa_portada() -> TextureRect:
	if _marco_portada == null:
		# Recorta lo que sobra de la imagen al deslizarse, también con ventanas de otra proporción.
		_marco_portada = Control.new()
		_marco_portada.name = "MarcoPortada"
		_marco_portada.size = BASE
		_marco_portada.clip_contents = true
		_marco_portada.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lienzo.add_child(_marco_portada)
	var capa := TextureRect.new()
	capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	capa.size = BASE + Vector2(PANEO_PORTADA, 0)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco_portada.add_child(capa)
	return capa

## Desliza la portada hacia la izquierda durante el tiempo que se ve, fundido incluido.
func _panear(capa: TextureRect) -> void:
	_parar_paneo(capa)
	capa.position.x = 0.0
	var tween := create_tween()
	tween.tween_property(capa, "position:x", -PANEO_PORTADA, INTERVALO_PORTADA + FUNDIDO_PORTADA * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_paneos[capa] = tween

func _parar_paneo(capa: TextureRect) -> void:
	var tween: Tween = _paneos.get(capa)
	if tween != null and tween.is_valid():
		tween.kill()
	_paneos.erase(capa)

func _rotar_portada() -> void:
	if _tempo_portada.is_stopped() or not visible:
		return
	var siguiente := (_indice_portada + 1) % PORTADAS.size()
	var entrante := _fondo_siguiente
	var saliente := _fondo
	entrante.texture = PORTADAS[siguiente]
	entrante.modulate.a = 0.0
	entrante.show()
	_marco_portada.move_child(entrante, saliente.get_index() + 1)
	_panear(entrante)
	_fundido_portada = create_tween()
	_fundido_portada.tween_property(entrante, "modulate:a", 1.0, FUNDIDO_PORTADA)
	_fundido_portada.tween_callback(func() -> void:
		_indice_portada = siguiente
		_parar_paneo(saliente)
		saliente.hide()
		_fondo = entrante
		_fondo_siguiente = saliente)

func _detener_portada() -> void:
	_tempo_portada.stop()
	if _fundido_portada != null and _fundido_portada.is_valid():
		_fundido_portada.kill()
	_fondo.modulate.a = 1.0
	_fondo_siguiente.hide()
	for capa in [_fondo, _fondo_siguiente]:
		_parar_paneo(capa)
		capa.position.x = 0.0

func negro_visible(visible_negro: bool) -> void:
	get_child(0).visible = visible_negro

func cerrar() -> void:
	_detener_portada()
	pantalla = ""
	hide()

func _pedir_inicio() -> void:
	if intento_activo.is_valid() and intento_activo.call():
		abrir("confirmar")
	else:
		volver_al_inicio.emit()

func _marco(rect: Rect2) -> void:
	_panel.position = rect.position
	_panel.size = rect.size
	_contenido.position = Vector2(40, 32)
	_contenido.size = Vector2(rect.size.x - 80, rect.size.y - 64)

## El marco crece hacia arriba si el contenido no cabe (p. ej. el inicio con «Continuar» y
## «Nueva partida» suma un botón), sin cambiar su borde inferior ni salirse de la pantalla.
func _ajustar_marco() -> void:
	# También a lo ancho, centrado (cierre de I7): con cuatro objetos, el inventario de la pausa
	# pide dos columnas de tarjetas y se salía del marco por la derecha.
	var ancho := _contenido.get_combined_minimum_size().x + 80
	if ancho > _panel.size.x:
		var centro := _panel.position.x + _panel.size.x / 2.0
		_panel.size.x = minf(ancho, BASE.x - 40)
		_panel.position.x = clampf(centro - _panel.size.x / 2.0, 20, BASE.x - 20 - _panel.size.x)
		_contenido.size.x = _panel.size.x - 80
	var necesario := _contenido.get_combined_minimum_size().y + 64
	if necesario <= _panel.size.y:
		return
	var inferior := _panel.position.y + _panel.size.y
	_panel.size.y = minf(necesario, BASE.y - 40)
	_panel.position.y = maxf(20, inferior - _panel.size.y)
	_contenido.size.y = _panel.size.y - 64

## I9-05e: «Cómo jugar» nombra los controles del dispositivo en uso; al cambiar de dispositivo
## se vuelve a escribir sin perder el botón enfocado.
func _al_cambiar_dispositivo() -> void:
	if not is_visible_in_tree() or pantalla != "como_jugar":
		return
	var mover := "El stick izquierdo o la cruceta" if DispositivoEntrada.tipo == DispositivoEntrada.Tipo.MANDO else "WASD o flechas"
	for indice in _textos_guia.size():
		_textos_guia[indice].text = str(GUIA_RAPIDA[indice][1]).format({"mover": mover, "interactuar": _atajo(Acciones.INTERACTUAR), "mapa": _atajo(Acciones.MAPA)})

## Atajo que se nombra en un texto: el del dispositivo en uso, o la tecla con el ratón.
static func _atajo(accion: StringName) -> String:
	var visible := Acciones.atajo_visible(accion)
	return visible if not visible.is_empty() else Acciones.tecla(accion)

func _titulo(texto: String, puntos: int) -> void:
	_contenido.add_child(Libro.rotulo(texto, puntos, Libro.PAPEL, true))

func _nota(texto: String) -> void:
	_contenido.add_child(Libro.rotulo(texto, 17, MUTED))

func _texto(texto: String, expandir := true, puntos := 18) -> Label:
	var etiqueta := Libro.rotulo(texto, puntos, Libro.PAPEL)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = _contenido.size.x
	if expandir:
		etiqueta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenido.add_child(etiqueta)
	return etiqueta

func _separador() -> void:
	var espacio := Control.new()
	espacio.custom_minimum_size.y = 8
	_contenido.add_child(espacio)

func _boton(texto: String, accion: Callable, puntos := 19, destino: Container = null) -> void:
	var boton := Button.new()
	boton.text = texto
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.custom_minimum_size.y = 46
	boton.add_theme_font_override("font", Libro.SANS)
	boton.add_theme_font_size_override("font_size", puntos)
	boton.add_theme_color_override("font_color", Libro.PAPEL)
	var con_sello := pantalla in ["inicio", "pausa"]
	Libro.estilizar_boton(boton, 44 if con_sello else 14)
	if pantalla == "inicio":
		_letra_portada(boton, botones.is_empty())
	elif texto in ["Volver", "Ver los controles", "Glosario"] and pantalla in ["opciones", "creditos", "como_jugar", "inventario", "configurar_mando", "controles", "glosario"]:
		# A2: el cierre de una subpantalla es una pieza acotada, no una barra de todo el ancho.
		boton.alignment = HORIZONTAL_ALIGNMENT_CENTER
		boton.custom_minimum_size = Vector2(280, 44)
		boton.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if con_sello:
		var sello := Libro.rotulo("◆", 17, Libro.ORO)
		sello.name = "Sello"
		sello.position = Vector2(15, 0)
		sello.size = Vector2(20, boton.custom_minimum_size.y)
		sello.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sello.add_theme_color_override("font_color", Color("785025") if pantalla == "inicio" and botones.is_empty() else Libro.ORO)
		sello.hide()
		boton.add_child(sello)
		boton.focus_entered.connect(sello.show)
		boton.focus_exited.connect(sello.hide)
	boton.pressed.connect(accion)
	if audio != null:
		audio.vincular_boton(boton)
	var padre: Container = destino if destino != null else _contenido
	padre.add_child(boton)
	botones.append(boton)
	if botones.size() == 1 and not pantalla in ["opciones", "configurar_mando", "controles"]:
		boton.grab_focus()

## Esc: desde una subpantalla vuelve a la raíz; desde la pausa reanuda; en el inicio, nada.
func _unhandled_input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or not Acciones.es_pulsacion(evento):
		return
	if evento.is_action_pressed(Acciones.VOLVER) or evento.is_action_pressed(Acciones.PAUSA):
		if pantalla in ["practica", "duelo"]:
			especial.atras()
		elif pantalla == "pausa":
			reanudar.emit()
		elif pantalla == "confirmar":
			abrir("pausa")
		elif PADRES.has(pantalla):
			abrir(PADRES[pantalla])
		elif pantalla != "inicio":
			abrir(_raiz)
		else:
			return
		get_viewport().set_input_as_handled()
