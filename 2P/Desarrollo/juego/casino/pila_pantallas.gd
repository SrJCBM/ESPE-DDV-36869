class_name PilaPantallas
extends RefCounted

var _focos: Dictionary[StringName, WeakRef] = {}

func recordar_foco(pantalla: StringName, control: Control) -> void:
	_focos.erase(pantalla)
	if control != null:
		_focos[pantalla] = weakref(control)

func restaurar_foco(pantalla: StringName, alternativas: Array[Control] = []) -> void:
	var referencia: WeakRef = _focos.get(pantalla)
	_focos.erase(pantalla)
	var previo := referencia.get_ref() as Control if referencia != null else null
	if _enfocable(previo):
		previo.grab_focus()
		return
	for control in alternativas:
		if _enfocable(control):
			control.grab_focus()
			return
	# Un botón desactivado admite el foco: es mejor que dejar la cruceta sin punto de partida.
	if is_instance_valid(previo) and previo.is_visible_in_tree() and previo.focus_mode != Control.FOCUS_NONE:
		previo.grab_focus()

static func _enfocable(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or control.focus_mode == Control.FOCUS_NONE:
		return false
	return not (control is BaseButton and control.disabled)
## Qué pantalla del casino está encima de las demás. Cada pantalla se registra una vez, de la
## más alta a la más baja, con la pregunta que dice si está abierta; el resto del código solo
## pregunta `superior()` o `alguna()`, en lugar de repetir cadenas de «a.visible or b.visible».
## Solo la pantalla de arriba recibe la entrada. `cambiada` avisa cuando algo se abre o se cierra.

signal cambiada

var _pantallas: Array[Dictionary] = []

## `esta_abierta` devuelve si la pantalla está abierta. Si se da `control`, sus cambios de
## visibilidad avisan solos; si no, quien la abre o la cierra llama a `avisar()`.
func registrar(id: StringName, esta_abierta: Callable, control: CanvasItem = null) -> void:
	_pantallas.append({"id": id, "abierta": esta_abierta})
	if control != null:
		control.visibility_changed.connect(avisar)

## La pantalla abierta más alta, o &"" si solo se ve el casino.
func superior() -> StringName:
	for pantalla in _pantallas:
		if pantalla.abierta.call():
			return pantalla.id
	return &""

func abierta(id: StringName) -> bool:
	for pantalla in _pantallas:
		if pantalla.id == id:
			return pantalla.abierta.call()
	return false

## Si hay alguna pantalla abierta además de las de `excepto`.
func alguna(excepto: Array[StringName] = []) -> bool:
	for pantalla in _pantallas:
		if not excepto.has(pantalla.id) and pantalla.abierta.call():
			return true
	return false

func avisar() -> void:
	cambiada.emit()
