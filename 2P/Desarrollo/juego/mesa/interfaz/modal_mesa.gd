extends Control
## Diálogo de la mesa. Aísla el foco del fondo mientras permanece abierto.

const Piezas := preload("res://mesa/piezas_mesa.gd")
const Marco := preload("res://mesa/marco_casa.gd")
const MARCO_NORMAL := Rect2(340, 62, 760, 686)

signal foco_requerido

var panel := Panel.new()
var contenido := Control.new()
var movimiento_reducido := false
var _sombra: ColorRect
var _transicion: Tween
var _foco_anterior: Control
var _focos_suspendidos: Dictionary = {}

func _ready() -> void:
	size = get_parent().size
	hide()
	DispositivoEntrada.cambiado.connect(_rotular_cierre)
	_sombra = ColorRect.new()
	_sombra.color = Color(0.008, 0.025, 0.018, 0.93)
	_sombra.size = size
	add_child(_sombra)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("10291e")
	estilo.border_color = Piezas.ORO
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(2)
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)
	var marco := Marco.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(marco)
	panel.add_child(contenido)

func abrir(titulo: String, caja: Rect2 = MARCO_NORMAL) -> void:
	panel.position = caja.position
	panel.size = caja.size
	contenido.size = panel.size
	if not visible:
		_foco_anterior = get_viewport().gui_get_focus_owner()
		for control in get_parent().find_children("*", "Control", true, false):
			if control != self and not is_ancestor_of(control):
				_suspender(control)
	for nodo in contenido.get_children():
		contenido.remove_child(nodo)
		nodo.queue_free()
	Piezas.etiqueta(contenido, titulo, Rect2(32, 22, 660, 54), 32, Piezas.ORO, true)
	_detener_transicion()
	show()
	if not movimiento_reducido and is_inside_tree():
		panel.pivot_offset = panel.size * 0.5
		panel.scale = Vector2(0.97, 0.97)
		modulate.a = 0.0
		_transicion = create_tween().set_parallel(true)
		_transicion.tween_property(self, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_transicion.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _detener_transicion() -> void:
	if _transicion != null and _transicion.is_valid():
		_transicion.kill()
	_transicion = null
	modulate.a = 1.0
	panel.scale = Vector2.ONE

func cerrar() -> void:
	if not visible:
		return
	_detener_transicion()
	hide()
	for control in _focos_suspendidos:
		if is_instance_valid(control):
			control.focus_mode = _focos_suspendidos[control]
	_focos_suspendidos.clear()
	var anterior := _foco_anterior
	_foco_anterior = null
	if is_instance_valid(anterior) and anterior.is_visible_in_tree() and not (anterior is BaseButton and anterior.disabled):
		anterior.grab_focus()
	else:
		foco_requerido.emit()

func suspender_si_abierto(control: Control) -> void:
	if visible:
		_suspender(control)

func _suspender(control: Control) -> void:
	if control.focus_mode != Control.FOCUS_NONE and not _focos_suspendidos.has(control):
		_focos_suspendidos[control] = control.focus_mode
		control.focus_mode = Control.FOCUS_NONE

func boton_cerrar(texto := "VOLVER A LA MESA") -> Button:
	var boton := Piezas.boton_texto(contenido, "boton_cerrar_modal", texto, Rect2(32, 618, 696, 42), cerrar)
	boton.set_meta(&"titulo", texto)
	_rotular_cierre()
	Piezas.estilo_modal(boton)
	# UI-07: esquinas de 9 px, bisel inferior y foco redondeado, como el resto de la mesa.
	Piezas.relieve(boton)
	boton.grab_focus()
	return boton

## I9-05e: el cierre nombra Esc con teclado y ○ con mando, y cambia con el dispositivo.
func _rotular_cierre() -> void:
	if contenido == null:
		return
	var boton := contenido.get_node_or_null(^"boton_cerrar_modal") as Button
	if boton == null or not boton.has_meta(&"titulo"):
		return
	var titulo := str(boton.get_meta(&"titulo"))
	var atajo := Acciones.atajo_texto(Acciones.VOLVER)
	boton.text = titulo if atajo.is_empty() else "%s  ·  %s" % [titulo, atajo]

func pedir_confirmacion(mensaje: String, accion: Callable) -> void:
	var detalle := Piezas.etiqueta(contenido, mensaje, Rect2(48, 112, 724, 175), 22, Piezas.MARFIL)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var confirmar := Piezas.boton_texto(contenido, "boton_confirmar", "CONFIRMAR", Rect2(424, 315, 348, 54), func() -> void:
		cerrar()
		accion.call())
	Piezas.estilo_modal(confirmar, true)
	Piezas.relieve(confirmar)
	var cancelar := boton_cerrar("CANCELAR")
	cancelar.position = Vector2(48, 315)
	cancelar.size = Vector2(348, 54)
	cancelar.focus_neighbor_right = cancelar.get_path_to(confirmar)
	confirmar.focus_neighbor_left = confirmar.get_path_to(cancelar)
	Piezas.etiqueta(contenido, "Tu partida solo cambia al confirmar.", Rect2(48, 406, 724, 32), 16, Piezas.MUTED)
