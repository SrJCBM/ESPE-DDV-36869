class_name HistorialNovela
extends Panel
## Historial de la conversación (I9-07, separado de DialogoNovela). Guarda las últimas líneas
## mostradas y las presenta en un panel con su velo: quién habla en versalitas doradas, lo que
## dice debajo en papel. Con el panel abierto, las flechas desplazan la lista y el foco no sale
## de «Cerrar»; al cerrarlo, vuelve al control que lo tenía.

const Libro := preload("res://casino/interfaz/libro.gd")
const MAXIMO := 150
const PASO := 60

## Entradas {"nombre", "texto"}, de la más antigua a la más reciente.
var lineas: Array[Dictionary] = []
## Escala del texto de lectura (1.0 = normal); la fija el diálogo con sus ajustes.
var escala_texto := 1.0
var lista: VBoxContainer
var desplazamiento: ScrollContainer
var boton_cerrar: Button
var _foco_antes: Control

## Crea el panel para una pantalla de tamaño `base`. El diálogo lo añade como hijo.
func construir(base: Vector2) -> void:
	position = Vector2(200, 70)
	size = Vector2(base.x - 400, base.y - 140)
	add_theme_stylebox_override("panel", Libro.panel_casa(Color(0.03, 0.08, 0.065, 0.98), Libro.ORO))
	hide()
	# UI-04: un velo detrás del panel tapa el cuadro y las cifras de la mesa.
	var velo := ColorRect.new()
	velo.name = "VeloHistorial"
	velo.color = Color(0.01, 0.03, 0.02, 0.88)
	velo.position = -position
	velo.size = base
	velo.show_behind_parent = true
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	Libro.decorar_marco(self)
	var titulo := Libro.rotulo("Historial", 30, Libro.PAPEL, true)
	titulo.position = Vector2(36, 18)
	add_child(titulo)
	boton_cerrar = Button.new()
	boton_cerrar.text = "Cerrar"
	boton_cerrar.position = Vector2(size.x - 150, 22)
	boton_cerrar.size = Vector2(114, 38)
	boton_cerrar.add_theme_font_override("font", Libro.SANS)
	boton_cerrar.add_theme_color_override("font_color", Libro.PAPEL)
	Libro.estilizar_boton(boton_cerrar)
	boton_cerrar.pressed.connect(cerrar)
	add_child(boton_cerrar)
	# Las flechas desplazan el historial en lugar de buscar las opciones de detrás.
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		boton_cerrar.set_focus_neighbor(lado, ^".")
	boton_cerrar.focus_next = ^"."
	boton_cerrar.focus_previous = ^"."
	boton_cerrar.gui_input.connect(desplazar)
	desplazamiento = ScrollContainer.new()
	desplazamiento.position = Vector2(36, 76)
	desplazamiento.size = size - Vector2(72, 104)
	desplazamiento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Libro.estilizar_desplazamiento(desplazamiento)
	add_child(desplazamiento)
	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 14)
	lista.custom_minimum_size.x = desplazamiento.size.x - 20
	desplazamiento.add_child(lista)

## Añade una línea; una frase vacía no se anota.
func anotar(quien: String, frase: String) -> void:
	if frase.strip_edges().is_empty():
		return
	lineas.append({"nombre": quien, "texto": frase})
	while lineas.size() > MAXIMO:
		lineas.pop_front()

func abrir() -> void:
	for hijo in lista.get_children():
		lista.remove_child(hijo)
		hijo.queue_free()
	# UI-04: un filete entre entradas para escanear el historial.
	var ancho := lista.custom_minimum_size.x
	for indice in lineas.size():
		var linea: Dictionary = lineas[indice]
		if indice > 0:
			var separador := ColorRect.new()
			separador.color = Color(Libro.ORO, 0.18)
			separador.custom_minimum_size = Vector2(ancho, 1)
			separador.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lista.add_child(separador)
		var entrada := VBoxContainer.new()
		entrada.add_theme_constant_override("separation", 2)
		entrada.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not str(linea.nombre).is_empty():
			entrada.add_child(Libro.rotulo(str(linea.nombre).to_upper(), Tipografia.lectura(14, escala_texto), Libro.ORO))
		var dicho := Libro.rotulo(str(linea.texto), roundi(18 * escala_texto), Libro.PAPEL)
		dicho.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dicho.custom_minimum_size.x = ancho
		entrada.add_child(dicho)
		lista.add_child(entrada)
	if not visible:
		var foco := get_viewport().gui_get_focus_owner()
		_foco_antes = foco if foco != boton_cerrar else null
	show()
	boton_cerrar.grab_focus()
	_al_final.call_deferred()

func _al_final() -> void:
	desplazamiento.scroll_vertical = int(desplazamiento.get_v_scroll_bar().max_value)

func cerrar() -> void:
	if not visible:
		return
	hide()
	var anterior := _foco_antes
	_foco_antes = null
	if is_instance_valid(anterior) and anterior.is_visible_in_tree():
		anterior.grab_focus()
	elif boton_cerrar.has_focus():
		boton_cerrar.release_focus()

## Flechas y avance de página sobre «Cerrar»: desplazan la lista; izquierda, derecha y Tab se
## consumen para que el foco no escape a las opciones de detrás.
func desplazar(evento: InputEvent) -> void:
	var paso := 0
	if evento.is_action_pressed("ui_up", true): paso = -PASO
	elif evento.is_action_pressed("ui_down", true): paso = PASO
	elif evento.is_action_pressed("ui_page_up", true): paso = -int(desplazamiento.size.y)
	elif evento.is_action_pressed("ui_page_down", true): paso = int(desplazamiento.size.y)
	elif evento.is_action_pressed("ui_left") or evento.is_action_pressed("ui_right") or evento.is_action_pressed("ui_focus_next") or evento.is_action_pressed("ui_focus_prev"):
		boton_cerrar.accept_event()
		return
	if paso != 0:
		desplazamiento.scroll_vertical += paso
		boton_cerrar.accept_event()
