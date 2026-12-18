extends Control
## Firma de la invitación (I8-08): antes del prólogo de una partida nueva, el jugador escribe
## el nombre y el apellido que la anfitriona pondrá en lugar del de Ignacio Ferrer. El texto de
## la invitación flota al fondo, bajo un haz de luz fría, y se reescribe mientras se teclea.
## Los campos empiezan vacíos. En el primer viaje, firmar en blanco da el nombre del guion
## (Klein Moretti); en los siguientes, el nombre ya firmado (H-04), que se puede devolver al
## original con «Restaurar el nombre original». Cada campo vacío toma su parte. Con mando basta
## bajar a «Firmar» y pulsar A; Esc o B vuelve al menú.

signal confirmada
signal firmada(nombre: String, apellido: String)
signal cancelada

const Libro := preload("res://casino/interfaz/libro.gd")
const MAXIMO := 16 ## Caracteres por campo: cabe en la placa del cuadro de diálogo al 140 %.
const TINTA := Color("bfe3ea") ## Luz fría del haz; el oro queda para el botón.
const FONDO := Color("070d0f")
static var _caracteres_invalidos := RegEx.create_from_string("[^\\p{L}\\p{M} '’\\-\\.]")

var nombre := LineEdit.new()
var apellido := LineEdit.new()
var boton_firmar := Button.new()
var boton_restaurar := Button.new()
var boton_confirmar: Button
var _boton_editar: Button
var movimiento_reducido := false
var _invitacion := RichTextLabel.new()
var _retrato := TextureRect.new()
var _haz := Polygon2D.new()
var _linea := Linea.new()
const ORIGINAL := {"nombre": "Klein", "apellido": "Moretti"}
var _defecto := ORIGINAL.duplicate()
var _tiempo := 0.0
var _firmando := false
var _animacion_sello: Tween
var _firma_pendiente := PackedStringArray()
var _pedido: Label
const PEDIDO := "Escribe tu nombre en la invitación."
## I10-07: una firma propia lleva nombre y apellido; con un solo campo no se completa con el
## apellido del guion («Ana» terminaba en «Ana Moretti»).
const PEDIDO_INCOMPLETO := "Escribe nombre y apellido, o deja ambos en blanco."
const COLOR_AVISO := Color("e0a07a")
var _ayuda: Label
var _escala := -1.0
var _velo_confirmacion := ColorRect.new()
var _confirmacion := Libro.new()

## Ornamento «── ◆ Firma ◆ ──», el subrayado discontinuo de cada campo y la línea de luz
## con su destello, que sigue al campo enfocado.
class Linea extends Control:
	var foco := 0.0 ## 0: nombre, 1: apellido, 2: botón.
	var brillo := 0.0
	var campos: Array[Rect2] = []
	func _draw() -> void:
		var tinta := Color("bfe3ea")
		var centro := size.x * 0.5
		# Ornamento del rótulo: dos trazos con rombos y una curva a cada lado.
		for lado in [-1.0, 1.0]:
			var a := Vector2(centro + lado * 74.0, 22.0)
			var b := Vector2(centro + lado * 300.0, 22.0)
			draw_line(a, b, Color(tinta, 0.75), 1.5, true)
			_rombo(a + Vector2(lado * 8.0, 0), 5.0, tinta)
			_rombo(b, 3.5, Color(tinta, 0.8))
			var curva := PackedVector2Array()
			for i in range(13):
				var t := float(i) / 12.0
				curva.append(Vector2(lerpf(a.x + lado * 40.0, b.x - lado * 40.0, t), 22.0 - sin(t * TAU) * 7.0))
			draw_polyline(curva, Color(tinta, 0.5), 1.2, true)
		# Subrayado discontinuo bajo cada campo.
		for campo in campos:
			var x := campo.position.x
			while x < campo.end.x:
				draw_line(Vector2(x, campo.end.y), Vector2(minf(x + 14.0, campo.end.x), campo.end.y), Color(tinta, 0.85), 2.0)
				x += 26.0
		# Línea de luz bajo los campos, con un destello en el campo activo.
		if campos.size() == 2:
			var y := campos[0].end.y + 30.0
			var izquierda := campos[0].position.x - 60.0
			var derecha := campos[1].end.x + 60.0
			draw_line(Vector2(izquierda, y), Vector2(derecha, y), Color(tinta, 0.35), 6.0, true)
			draw_line(Vector2(izquierda, y), Vector2(derecha, y), Color(tinta, 0.9), 1.6, true)
			var objetivo := campos[0].get_center().x if foco < 0.5 else campos[1].get_center().x
			if foco > 1.5:
				objetivo = centro
			draw_circle(Vector2(objetivo, y), 9.0 + brillo * 6.0, Color(tinta, 0.22 + brillo * 0.3))
			draw_circle(Vector2(objetivo, y), 4.0, Color(1, 1, 1, 0.95))
	func _rombo(p: Vector2, r: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), color)

func _init() -> void:
	name = "FirmaInvitacion"
	size = Vector2(1440, 810)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.size = size
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	# El protagonista, a la izquierda y en penumbra, como en la escena de la pluma de P0.
	_retrato.texture = preload("res://historia/retratos/klein_neutral.webp")
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_retrato.position = Vector2(0, 90)
	_retrato.size = Vector2(520, 720)
	_retrato.modulate = Color(0.42, 0.62, 0.66, 0.55)
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_retrato)
	# Haz de luz diagonal que cae sobre la invitación.
	_haz.polygon = PackedVector2Array([Vector2(560, 0), Vector2(830, 0), Vector2(1240, 810), Vector2(700, 810)])
	_haz.vertex_colors = PackedColorArray([Color(TINTA, 0.16), Color(TINTA, 0.12), Color(TINTA, 0.0), Color(TINTA, 0.02)])
	add_child(_haz)
	# El texto de la invitación, grande y translúcido; se reescribe con el nombre tecleado.
	_invitacion.bbcode_enabled = true
	_invitacion.scroll_active = false
	_invitacion.fit_content = true
	_invitacion.position = Vector2(560, 34)
	_invitacion.size = Vector2(840, 220)
	_invitacion.add_theme_font_override("normal_font", Libro.SERIF)
	_invitacion.add_theme_font_override("italics_font", Libro.SERIF)
	_invitacion.add_theme_font_size_override("normal_font_size", Tipografia.tamano(30))
	_invitacion.add_theme_font_size_override("italics_font_size", Tipografia.tamano(30))
	# H-06: más contraste que el resto del fondo; se lee sin competir con los campos.
	_invitacion.add_theme_color_override("default_color", Color(TINTA, 0.8))
	_invitacion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_invitacion)
	_linea.position = Vector2(560, 300)
	_linea.size = Vector2(840, 260)
	_linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_linea)
	var rotulo := Libro.rotulo("Firma", 34, TINTA, true)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.position = Vector2(560, 296)
	rotulo.size = Vector2(840, 50)
	add_child(rotulo)
	_pedido = Libro.rotulo(PEDIDO, 19, Color(TINTA, 0.9))
	_pedido.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pedido.position = Vector2(560, 350)
	_pedido.size = Vector2(840, 30)
	add_child(_pedido)
	_campo(nombre, "Nombre", Vector2(620, 404))
	_campo(apellido, "Apellido", Vector2(1010, 404))
	_linea.campos.assign([Rect2(60, 104, 330, 46), Rect2(450, 104, 330, 46)])
	nombre.text_submitted.connect(func(_t: String) -> void: apellido.grab_focus())
	apellido.text_submitted.connect(func(_t: String) -> void: firmar())
	for campo in [nombre, apellido]:
		campo.text_changed.connect(func(_t: String) -> void:
			_reescribir()
			_pedir(false))
		campo.focus_entered.connect(_seguir_foco)
	boton_firmar.text = "Firmar la invitación"
	boton_firmar.custom_minimum_size = Vector2(300, 52)
	boton_firmar.position = Vector2(830, 576)
	# UI-07: firmar es la acción principal; restaurar queda en verde secundario.
	Libro.estilizar_primario(boton_firmar)
	boton_firmar.pressed.connect(firmar)
	boton_firmar.focus_entered.connect(_seguir_foco)
	add_child(boton_firmar)
	boton_restaurar.text = "Restaurar el nombre original"
	boton_restaurar.custom_minimum_size = Vector2(300, 44)
	boton_restaurar.position = Vector2(830, 640)
	Libro.estilizar_boton(boton_restaurar)
	boton_restaurar.pressed.connect(restaurar_original)
	boton_restaurar.focus_entered.connect(_seguir_foco)
	add_child(boton_restaurar)
	_ayuda = Libro.rotulo("%s · firmar     %s · volver al menú" % [Acciones.tecla(Acciones.ACEPTAR), Acciones.tecla(Acciones.VOLVER)], 17, Color(TINTA, 0.85))
	_ayuda.name = "Ayuda"
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.position = Vector2(560, 736)
	_ayuda.size = Vector2(840, 34)
	add_child(_ayuda)
	nombre.focus_neighbor_bottom = boton_firmar.get_path()
	apellido.focus_neighbor_bottom = boton_firmar.get_path()
	boton_firmar.focus_neighbor_top = nombre.get_path()
	boton_restaurar.focus_neighbor_top = boton_firmar.get_path()
	boton_firmar.focus_neighbor_bottom = boton_restaurar.get_path()
	_velo_confirmacion.color = Color(0.02, 0.04, 0.04, 0.78)
	_velo_confirmacion.size = size
	_velo_confirmacion.hide()
	add_child(_velo_confirmacion)
	_velo_confirmacion.add_child(_confirmacion)
	DispositivoEntrada.cambiado.connect(_actualizar_ayuda)
	_actualizar_ayuda()

func _actualizar_ayuda() -> void:
	_ayuda.visible = not _velo_confirmacion.visible
	_ayuda.text = "%s     %s" % [Acciones.aviso("volver al menú", Acciones.VOLVER), Acciones.aviso("seleccionar", Acciones.ACEPTAR)] if DispositivoEntrada.tipo != DispositivoEntrada.Tipo.RATON else ""
	if _velo_confirmacion.visible and is_instance_valid(_boton_editar):
		_boton_editar.text = Acciones.rotulo_previo("Volver a editar", Acciones.VOLVER)

func _campo(campo: LineEdit, marcador: String, posicion: Vector2) -> void:
	campo.placeholder_text = marcador
	campo.max_length = MAXIMO
	# H-06: alineado a la izquierda, el cursor no pisa el marcador; alto según el tamaño de texto.
	campo.alignment = HORIZONTAL_ALIGNMENT_LEFT
	campo.position = posicion
	campo.size = Vector2(330, 46)
	campo.add_theme_font_override("font", Libro.SERIF)
	campo.add_theme_font_size_override("font_size", Tipografia.tamano(30))
	campo.add_theme_color_override("font_color", Color.WHITE)
	campo.add_theme_color_override("font_placeholder_color", Color(TINTA, 0.62))
	campo.add_theme_color_override("caret_color", TINTA)
	campo.add_theme_color_override("selection_color", Color(TINTA, 0.3))
	# H-06: margen interior para que el cursor no toque la primera letra del marcador.
	var vacio := StyleBoxEmpty.new()
	vacio.content_margin_left = 14
	vacio.content_margin_right = 10
	for estilo in [&"normal", &"read_only"]:
		campo.add_theme_stylebox_override(estilo, vacio)
	var foco := StyleBoxFlat.new()
	foco.bg_color = Color(TINTA, 0.07)
	foco.set_corner_radius_all(4)
	foco.content_margin_left = 14
	foco.content_margin_right = 10
	campo.add_theme_stylebox_override(&"focus", foco)
	add_child(campo)

## Abre la firma con los dos campos vacíos y el foco en el nombre. `guardado` es el nombre del
## viaje anterior: en blanco se conserva y su marcador lo recuerda. Sin él, el del guion.
func abrir(reducido := false, guardado := {}) -> void:
	if _animacion_sello != null:
		_animacion_sello.kill()
		_animacion_sello = null
	_firma_pendiente.clear()
	movimiento_reducido = reducido
	_firmando = false
	_velo_confirmacion.hide()
	aplicar_escala(Tipografia.escala())
	modulate.a = 1.0
	_defecto = ORIGINAL.duplicate()
	if not str(guardado.get("nombre", "")).is_empty():
		_defecto = {"nombre": str(guardado.nombre), "apellido": str(guardado.get("apellido", ""))}
		if _defecto.apellido.is_empty():
			_defecto.apellido = ORIGINAL.apellido
	var propio := _defecto != ORIGINAL
	nombre.placeholder_text = _defecto.nombre if propio else "Nombre"
	apellido.placeholder_text = _defecto.apellido if propio else "Apellido"
	boton_restaurar.visible = propio
	nombre.clear()
	apellido.clear()
	_reescribir()
	_pedir(false)
	show()
	nombre.grab_focus()

## N-4: la firma sigue el tamaño de texto de Opciones. Los campos crecen hacia arriba sobre su
## subrayado; la invitación, decorativa, crece menos para no tocar el ornamento.
func aplicar_escala(escala: float) -> void:
	if is_equal_approx(escala, _escala):
		return
	_escala = escala
	var invitacion := Tipografia.lectura(30, minf(escala, 1.15))
	_invitacion.add_theme_font_size_override("normal_font_size", invitacion)
	_invitacion.add_theme_font_size_override("italics_font_size", invitacion)
	_pedido.add_theme_font_size_override("font_size", Tipografia.lectura(19, escala))
	_ayuda.add_theme_font_size_override("font_size", Tipografia.lectura(17, escala))
	var alto := maxf(46.0, Tipografia.lectura(30, escala) + 14.0)
	for par in [[nombre, Vector2(620, 404)], [apellido, Vector2(1010, 404)]]:
		var campo: LineEdit = par[0]
		campo.add_theme_font_size_override("font_size", Tipografia.lectura(30, escala))
		campo.position = par[1] - Vector2(0, alto - 46.0)
		campo.size = Vector2(330, alto)
	for boton in [boton_firmar, boton_restaurar]:
		boton.add_theme_font_size_override("font_size", Tipografia.lectura(16, escala))
	boton_firmar.custom_minimum_size = Vector2(300 * maxf(1.0, escala * 0.9), 52)
	boton_restaurar.custom_minimum_size = Vector2(300 * maxf(1.0, escala * 0.9), 44)
	for boton in [boton_firmar, boton_restaurar]:
		boton.size = boton.custom_minimum_size
		boton.position.x = 980 - boton.size.x * 0.5

## Vuelve al nombre del guion: lo escribe en los campos para que se vea qué se firmará.
func restaurar_original() -> void:
	_defecto = ORIGINAL.duplicate()
	nombre.placeholder_text = "Nombre"
	apellido.placeholder_text = "Apellido"
	nombre.text = ORIGINAL.nombre
	apellido.text = ORIGINAL.apellido
	_reescribir()
	_pedir(false)
	boton_firmar.grab_focus()

## Nombre limpio: solo letras (con tildes), espacios, apóstrofos, guiones y puntos; sin llaves
## que el guion pudiera tomar por marcas. Vacío, el del guion.
static func limpiar(texto: String, defecto: String) -> String:
	var limpio := _caracteres_invalidos.sub(texto, "", true)
	limpio = " ".join(limpio.split(" ", false)).strip_edges().left(MAXIMO)
	return limpio if not limpio.is_empty() else defecto

func firmar() -> void:
	if _firmando or _velo_confirmacion.visible or not visible:
		return
	var sin_nombre := limpiar(nombre.text, "").is_empty()
	var sin_apellido := limpiar(apellido.text, "").is_empty()
	if sin_nombre != sin_apellido:
		_pedir(true)
		(nombre if sin_nombre else apellido).grab_focus()
		return
	var en_blanco := sin_nombre and sin_apellido
	# Ambos en blanco: la firma completa del viaje anterior o, en el primero, Klein Moretti.
	var n := limpiar(nombre.text, _defecto.nombre)
	var a := limpiar(apellido.text, _defecto.apellido)
	var mensaje := "La invitación se sellará con el nombre %s %s." % [n, a]
	if en_blanco:
		mensaje = "Dejaste la firma en blanco. Firmarás como %s %s." % [n, a]
	for control in [nombre, apellido, boton_firmar, boton_restaurar]:
		control.focus_mode = Control.FOCUS_NONE
	_velo_confirmacion.show()
	_confirmacion.escala_texto = Tipografia.escala()
	_confirmacion.presentar("Confirmar firma", mensaje, "", _volver_a_firma)
	_boton_editar = _confirmacion.opcion("Volver a editar", _volver_a_firma)
	boton_confirmar = _confirmacion.opcion("Sellar la invitación", _sellar.bind(n, a))
	Libro.estilizar_primario(boton_confirmar)
	_confirmacion.ajustar()
	_actualizar_ayuda()
	_boton_editar.grab_focus()

## El rótulo bajo «Firma» pide los dos campos cuando falta uno (I10-07).
func _pedir(incompleta: bool) -> void:
	if _pedido == null:
		return
	_pedido.text = PEDIDO_INCOMPLETO if incompleta else PEDIDO
	_pedido.add_theme_color_override("font_color", COLOR_AVISO if incompleta else Color(TINTA, 0.9))

func firma_incompleta() -> bool:
	return _pedido != null and _pedido.text == PEDIDO_INCOMPLETO

func _volver_a_firma() -> void:
	_cerrar_confirmacion()
	boton_firmar.grab_focus()

func _cerrar_confirmacion() -> void:
	_velo_confirmacion.hide()
	_actualizar_ayuda()
	for control in [nombre, apellido, boton_firmar, boton_restaurar]:
		control.focus_mode = Control.FOCUS_ALL

func _sellar(n: String, a: String) -> void:
	if _firmando or not _velo_confirmacion.visible:
		return
	_firmando = true
	_firma_pendiente = PackedStringArray([n, a])
	_cerrar_confirmacion()
	nombre.text = n
	apellido.text = a
	_reescribir()
	confirmada.emit()
	if movimiento_reducido or not is_inside_tree():
		_terminar(n, a)
		return
	_linea.foco = 2.0
	_animacion_sello = create_tween()
	_animacion_sello.tween_property(_linea, "brillo", 1.0, 0.25)
	_animacion_sello.tween_interval(0.25)
	_animacion_sello.tween_property(self, "modulate:a", 0.0, 0.45)
	_animacion_sello.finished.connect(_terminar.bind(n, a))

func establecer_movimiento_reducido(activo: bool) -> void:
	movimiento_reducido = activo
	if not activo:
		return
	_invitacion.position.y = 34.0
	_linea.brillo = 0.0
	_linea.queue_redraw()
	if _animacion_sello != null and _animacion_sello.is_valid():
		_animacion_sello.kill()
		_terminar(_firma_pendiente[0], _firma_pendiente[1])

func _terminar(n: String, a: String) -> void:
	_firmando = false
	_animacion_sello = null
	_firma_pendiente.clear()
	hide()
	modulate.a = 1.0
	firmada.emit(n, a)

func _reescribir() -> void:
	# Mientras un campo está vacío, la invitación deja su hueco: el nombre del guion no se anuncia.
	var n := limpiar(nombre.text, "________")
	var a := limpiar(apellido.text, "________")
	_invitacion.text = "[i]La Casa tiene el honor de invitar a[/i] [s]D. Ignacio Ferrer[/s] [i]D. %s %s a la última mesa. Acudo por mi propia voluntad. La deuda no espera.[/i]" % [n.replace("[", ""), a.replace("[", "")]

func _seguir_foco() -> void:
	var dueno := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	_linea.foco = 0.0 if dueno == nombre else (1.0 if dueno == apellido else 2.0)
	_linea.queue_redraw()

func _process(delta: float) -> void:
	if not visible or movimiento_reducido:
		return
	_tiempo += delta
	_invitacion.position.y = 34.0 + sin(_tiempo * 0.5) * 4.0
	if not _firmando:
		_linea.brillo = 0.5 + sin(_tiempo * 2.4) * 0.5
	_linea.queue_redraw()

## Esc o B vuelve al menú sin firmar (H-05): la partida aún no ha empezado. Se atiende en
## `_input`, antes que el campo en edición, que si no se quedaría la primera pulsación (N-3).
func _input(evento: InputEvent) -> void:
	_unhandled_input(evento)

func _unhandled_input(evento: InputEvent) -> void:
	if not visible or _firmando or not Acciones.es_pulsacion(evento):
		return
	if evento.is_action_pressed(Acciones.VOLVER):
		DispositivoEntrada.registrar(evento)
		get_viewport().set_input_as_handled()
		if _velo_confirmacion.visible:
			_volver_a_firma()
			return
		hide()
		cancelada.emit()
