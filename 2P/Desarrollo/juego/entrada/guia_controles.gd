class_name GuiaControles
extends VBoxContainer
## Controles por contexto (I9-05): con mando, el mapa ilustrado; con teclado o ratón, los atajos
## dibujados como teclas. Cambia al momento si cambia el dispositivo o una asignación.
## Con `pestanas`, una fila de pestañas elige el contexto; sin ellas, `contexto` queda fijo.

const Libro := preload("res://casino/interfaz/libro.gd")

## Atajos de teclado por contexto: [acciones o teclas fijas, descripción]. Una cadena que no es
## una acción del mapa se muestra tal cual («WASD»).
const TECLADO := {
	"Exploración": [
		[["WASD", "Flechas"], "Caminar"], [[&"interactuar"], "Hablar, entrar o examinar"],
		[[&"mapa"], "Abrir el plano"], [[&"inventario"], "Pertenencias"], [[&"pausa"], "Pausa"],
	],
	"Diálogo": [
		[["Enter", "Espacio"], "Avanzar o elegir"], [[&"lectura_historial"], "Historial"],
		[[&"lectura_auto"], "Lectura automática"], [[&"lectura_saltar_leido"], "Saltar lo leído"],
		[[&"lectura_ocultar"], "Ocultar el cuadro"], [[&"saltar_escena"], "Saltar escena (si se permite)"],
	],
	"Mesa": [
		[[&"pedir"], "Iniciar / pedir carta"], [[&"plantarse"], "Plantarse"],
		[[&"devolver_llave"], "Elegir o cambiar Llave"], [[&"patrones"], "Ver patrones"],
		[[&"ayuda"], "Libro de la mesa"], [[&"sonido"], "Ajustar el sonido"],
	],
	"Menús": [
		[["Flechas", "Tab"], "Recorrer"], [["Enter", "Espacio"], "Aceptar"], [[&"ui_cancel"], "Volver"],
	],
}

signal contexto_cambiado(contexto: String)

var contexto := "Exploración"
var pestanas := true
var sobre_papel := false
## Alto del área del mapa o de la lista.
var alto_cuerpo := 360.0
## Forzar la vista: "" sigue al dispositivo, "mando" o "teclado" la fijan (Configurar mando).
var vista := ""
## Contexto cuyas teclas se añaden debajo en la vista de teclado (p. ej., «Menús»).
var contexto_extra := ""
## Parte del ancho del mapa que ocupa el dibujo del mando.
var proporcion_mapa := 0.42

var mapa: MapaMando
## Acción destacada en el mapa (se conserva aunque el mapa se cree más tarde).
var accion_resaltada: StringName = &"":
	set(nueva):
		accion_resaltada = nueva
		if mapa != null:
			mapa.accion_resaltada = nueva
var botones_pestana: Array[Button] = []
var _cuerpo: Control
var _listo := false

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	if pestanas:
		var fila := HBoxContainer.new()
		fila.name = "Pestanas"
		fila.add_theme_constant_override("separation", 8)
		add_child(fila)
		var grupo := ButtonGroup.new()
		for nombre: String in MapaEntrada.CONTEXTOS:
			var boton := Button.new()
			boton.text = nombre
			boton.toggle_mode = true
			boton.button_group = grupo
			boton.custom_minimum_size = Vector2(150, 38)
			boton.add_theme_font_override("font", Libro.SANS)
			boton.add_theme_font_size_override("font_size", Tipografia.lectura(16))
			Libro.estilizar_boton(boton, 10)
			boton.alignment = HORIZONTAL_ALIGNMENT_CENTER
			boton.add_theme_stylebox_override("pressed", Libro.caja_boton(Color("2c493b"), Libro.ORO, 10, 1))
			boton.add_theme_color_override("font_pressed_color", Libro.ORO)
			boton.set_pressed_no_signal(nombre == contexto)
			boton.toggled.connect(func(activo: bool) -> void:
				if activo: elegir_contexto(nombre))
			# Enfocar una pestaña con la cruceta ya la muestra.
			boton.focus_entered.connect(func() -> void:
				boton.set_pressed_no_signal(true)
				elegir_contexto(nombre))
			fila.add_child(boton)
			botones_pestana.append(boton)
	_cuerpo = Control.new()
	_cuerpo.name = "Cuerpo"
	_cuerpo.custom_minimum_size = Vector2(0, alto_cuerpo)
	_cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cuerpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cuerpo)
	_cuerpo.resized.connect(_reconstruir)
	var dispositivo := get_node_or_null(^"/root/DispositivoEntrada")
	if dispositivo != null:
		dispositivo.cambiado.connect(_reconstruir)
	_listo = true
	_reconstruir()

func elegir_contexto(nombre: String) -> void:
	if nombre == contexto:
		return
	contexto = nombre
	var foco := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	for boton in botones_pestana:
		boton.set_pressed_no_signal(boton.text == nombre)
		# I9-V2: si el foco estaba en otra pestaña, acompaña a la que muestra su contenido.
		if boton.text == nombre and foco in botones_pestana and foco != boton:
			boton.grab_focus()
	_reconstruir()
	contexto_cambiado.emit(nombre)

func muestra_mando() -> bool:
	if vista != "":
		return vista == "mando"
	return DispositivoEntrada.tipo == DispositivoEntrada.Tipo.MANDO

func _reconstruir() -> void:
	if not _listo or not is_inside_tree() or _cuerpo.size.x <= 0.0:
		return
	if muestra_mando():
		for hijo in _cuerpo.get_children():
			if hijo != mapa:
				_cuerpo.remove_child(hijo)
				hijo.queue_free()
		if mapa == null:
			mapa = MapaMando.new()
			mapa.name = "MapaMando"
			mapa.sobre_papel = sobre_papel
			mapa.proporcion = proporcion_mapa
			_cuerpo.add_child(mapa)
		mapa.size = _cuerpo.size
		mapa.contexto = contexto
		mapa.accion_resaltada = accion_resaltada
		return
	mapa = null
	for hijo in _cuerpo.get_children():
		_cuerpo.remove_child(hijo)
		hijo.queue_free()
	_cuerpo.add_child(lista_teclado(contexto, _cuerpo.size.x, sobre_papel, contexto_extra))

## Atajos de un contexto como filas «[tecla] descripción», en dos columnas si caben.
static func lista_teclado(nombre: String, ancho: float, papel := false, extra := "") -> GridContainer:
	var rejilla := GridContainer.new()
	rejilla.name = "Teclas"
	rejilla.columns = 2 if ancho >= 640.0 else 1
	rejilla.add_theme_constant_override("h_separation", 36)
	rejilla.add_theme_constant_override("v_separation", 12)
	var tinta := Color("263a2b") if papel else Libro.PAPEL
	var entradas: Array = TECLADO[nombre].duplicate()
	if not extra.is_empty():
		entradas.append_array(TECLADO[extra])
	for entrada: Array in entradas:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 6)
		fila.custom_minimum_size.x = (ancho - 36.0) / rejilla.columns
		for clave in entrada[0]:
			var nombre_tecla := Acciones.tecla(clave) if clave is StringName else str(clave)
			if nombre_tecla.is_empty():
				continue
			fila.add_child(tecla(nombre_tecla, 16, papel))
		var texto := Libro.rotulo(str(entrada[1]), Tipografia.lectura(17), tinta)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var espacio := Control.new()
		espacio.custom_minimum_size.x = 6
		fila.add_child(espacio)
		fila.add_child(texto)
		rejilla.add_child(fila)
	return rejilla

## Una tecla dibujada como tecla: caja clara con bisel inferior y el nombre centrado.
static func tecla(texto: String, puntos := 16, papel := false) -> Label:
	var etiqueta := Label.new()
	etiqueta.name = "Tecla"
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tamano := Tipografia.lectura(puntos)
	etiqueta.custom_minimum_size = Vector2(tamano * 2.0, tamano * 1.75)
	etiqueta.add_theme_font_override("font", Libro.SANS)
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", Color("17211a") if not papel else Color("263a2b"))
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("e9d8b2") if not papel else Color("f8efd9")
	caja.border_color = Color("8a6a35")
	caja.set_border_width_all(1)
	caja.border_width_bottom = 4
	caja.set_corner_radius_all(6)
	caja.content_margin_left = 9
	caja.content_margin_right = 9
	caja.content_margin_top = 1
	caja.content_margin_bottom = 3
	etiqueta.add_theme_stylebox_override("normal", caja)
	return etiqueta
