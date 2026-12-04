extends HBoxContainer
## «Configurar mando» (I9-05d): el mapa ilustrado a la izquierda y, a la derecha, las acciones
## del contexto elegido. Al elegir una, se pide pulsar el botón nuevo. Si otra acción del mismo
## contexto ya lo usa, se avisa y se ofrece intercambiarlos antes de aplicar nada.
##
## ✕, ○, Opciones, la cruceta y PS están reservados (MapaEntrada.RESERVADOS): mientras se
## espera un botón, ○ cancela, y la confirmación de un conflicto siempre se responde con la
## cruceta y ✕, así que nunca se queda sin una vía para confirmar, cancelar o volver.

signal estado_cambiado(texto: String)

const Libro := preload("res://casino/interfaz/libro.gd")
const Piezas := preload("res://mesa/piezas_mesa.gd")

enum Estado { LISTA, ESPERANDO, CONFLICTO }
var estado := Estado.LISTA
var guia: GuiaControles
var lista: VBoxContainer
var aviso: Label
var boton_restaurar: Button
var boton_intercambiar: Button
var boton_cancelar: Button
## Acción → botón de la lista.
var botones := {}
var accion_elegida: StringName = &""
var _boton_pendiente := -1
var _volver: Button

func construir() -> void:
	add_theme_constant_override("separation", 28)
	guia = GuiaControles.new()
	guia.vista = "mando"
	guia.alto_cuerpo = 430.0
	guia.proporcion_mapa = 0.38
	guia.custom_minimum_size = Vector2(790, 0)
	guia.contexto = "Exploración"
	add_child(guia)
	guia.contexto_cambiado.connect(_al_cambiar_contexto)
	var derecha := VBoxContainer.new()
	derecha.custom_minimum_size = Vector2(350, 0)
	derecha.add_theme_constant_override("separation", 8)
	add_child(derecha)
	derecha.add_child(Libro.rotulo("Acciones reasignables", Tipografia.lectura(20), Libro.ORO, true))
	lista = VBoxContainer.new()
	lista.name = "Acciones"
	lista.add_theme_constant_override("separation", 6)
	derecha.add_child(lista)
	aviso = Libro.rotulo("", Tipografia.lectura(16), Libro.PAPEL)
	aviso.name = "Aviso"
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size = Vector2(350, 0)
	derecha.add_child(aviso)
	var confirmar := HBoxContainer.new()
	confirmar.add_theme_constant_override("separation", 8)
	derecha.add_child(confirmar)
	boton_intercambiar = _boton("Intercambiar", _intercambiar)
	boton_cancelar = _boton("Cancelar", cancelar)
	confirmar.add_child(boton_intercambiar)
	confirmar.add_child(boton_cancelar)
	boton_intercambiar.hide()
	boton_cancelar.hide()
	boton_restaurar = _boton("Restaurar valores de fábrica", restaurar)
	boton_restaurar.custom_minimum_size.x = 350
	derecha.add_child(boton_restaurar)
	_llenar_lista()
	_avisar_conexion()
	var dispositivo := get_node_or_null(^"/root/DispositivoEntrada")
	if dispositivo != null:
		dispositivo.conexion_cambiada.connect(_al_cambiar_conexion)

## Aviso según haya o no un mando conectado.
func _avisar_conexion() -> void:
	var dispositivo := get_node_or_null(^"/root/DispositivoEntrada")
	var hay: bool = dispositivo.hay_mando() if dispositivo != null else not Input.get_connected_joypads().is_empty()
	if not hay:
		_avisar("No hay ningún mando conectado. Conéctalo para reasignar sus botones.")
	else:
		_avisar("Elige una acción y pulsa el botón nuevo. ✕, ○, Opciones y la cruceta están reservados.")

## I9-A7: conectar o desconectar el mando actualiza el aviso al momento. Si se queda sin mando
## mientras espera un botón, la reasignación se cancela.
func _al_cambiar_conexion(_dispositivo: int, _conectado: bool) -> void:
	if not is_inside_tree():
		return
	var dispositivo := get_node_or_null(^"/root/DispositivoEntrada")
	if estado != Estado.LISTA and dispositivo != null and not dispositivo.hay_mando():
		_abandonar()
	if estado == Estado.LISTA:
		_avisar_conexion()

## I9-A5: cambiar de pestaña cancela la reasignación en curso sin aplicar nada; la lista nueva
## queda operable y el foco se queda en la pestaña.
func _al_cambiar_contexto(_contexto: String) -> void:
	if estado != Estado.LISTA:
		_abandonar()
		_avisar("Reasignación cancelada al cambiar de contexto.")
	_llenar_lista()

func primer_foco() -> Control:
	return guia.botones_pestana[0] if not guia.botones_pestana.is_empty() else null

func enlazar_volver(boton: Button) -> void:
	_volver = boton
	_enlazar_foco()

func _boton(texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(160, 38)
	Piezas.estilo_modal(boton)
	Piezas.relieve(boton)
	boton.add_theme_font_override("font", Libro.SANS)
	boton.add_theme_font_size_override("font_size", Tipografia.lectura(16))
	boton.add_theme_stylebox_override("focus", Libro.foco_redondeado(9, 3))
	boton.pressed.connect(accion)
	return boton

func _llenar_lista() -> void:
	for hijo in lista.get_children():
		lista.remove_child(hijo)
		hijo.queue_free()
	botones.clear()
	var acciones := MapaEntrada.acciones_de(guia.contexto)
	if acciones.is_empty():
		lista.add_child(Libro.rotulo("En los menús todo está reservado: la cruceta recorre, ✕ acepta y ○ vuelve.", Tipografia.lectura(16), Color("b9ad91")))
		lista.get_child(0).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lista.get_child(0).custom_minimum_size.x = 350
		guia.accion_resaltada = &""
		_enlazar_foco()
		return
	for accion in acciones:
		var boton := _boton("", elegir.bind(accion))
		boton.name = str(accion)
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.custom_minimum_size.x = 350
		boton.focus_entered.connect(func() -> void:
			if estado == Estado.LISTA: guia.accion_resaltada = accion)
		lista.add_child(boton)
		botones[accion] = boton
	_rotular()
	_enlazar_foco()

func _enlazar_foco() -> void:
	var pestanas := guia.botones_pestana
	var contexto: Button = pestanas[MapaEntrada.CONTEXTOS.find(guia.contexto)]
	var filas: Array = botones.values()
	filas.append(boton_restaurar)
	if _volver != null:
		filas.append(_volver)
	for i in range(pestanas.size()):
		var pestana := pestanas[i]
		pestana.focus_neighbor_left = pestanas[maxi(0, i - 1)].get_path()
		pestana.focus_neighbor_right = pestanas[i + 1].get_path() if i + 1 < pestanas.size() else filas[0].get_path()
		pestana.focus_neighbor_bottom = filas[0].get_path()
	for i in range(filas.size()):
		var fila: Button = filas[i]
		fila.focus_neighbor_top = contexto.get_path() if i == 0 else filas[i - 1].get_path()
		fila.focus_neighbor_bottom = filas[mini(i + 1, filas.size() - 1)].get_path()
		fila.focus_neighbor_left = contexto.get_path()
		fila.focus_neighbor_right = fila.get_path()
	boton_intercambiar.focus_neighbor_right = boton_cancelar.get_path()
	boton_cancelar.focus_neighbor_left = boton_intercambiar.get_path()
	for boton in [boton_intercambiar, boton_cancelar]:
		boton.focus_neighbor_top = boton.get_path()
		boton.focus_neighbor_bottom = boton.get_path()

func _rotular() -> void:
	for accion: StringName in botones:
		var glifo := Acciones.glifo_mando(MapaEntrada.boton(accion))
		botones[accion].text = "%s   %s" % [MapaEntrada.ACCIONES[accion].nombre, glifo if not glifo.is_empty() else "—"]

## Empieza a esperar el botón nuevo para la acción.
func elegir(accion: StringName) -> void:
	if estado != Estado.LISTA:
		return
	accion_elegida = accion
	estado = Estado.ESPERANDO
	guia.accion_resaltada = accion
	botones[accion].text = "%s   pulsa un botón…" % MapaEntrada.ACCIONES[accion].nombre
	boton_cancelar.show()
	_avisar("Pulsa el botón nuevo para «%s». ○ cancela." % MapaEntrada.ACCIONES[accion].nombre)

## Recibe el botón durante la espera. Devuelve si lo consumió.
func recibir(boton: int) -> bool:
	if estado != Estado.ESPERANDO:
		return false
	if boton == JOY_BUTTON_B:
		cancelar()
		return true
	if MapaEntrada.es_reservado(boton) or not MapaEntrada.es_asignable(boton):
		var reservado := MapaEntrada.funcion(boton, guia.contexto)
		_avisar("%s está reservado%s. Elige otro botón o pulsa ○ para cancelar." % [_nombre(boton), "" if reservado.is_empty() else " para «%s»" % reservado])
		return true
	if boton == MapaEntrada.boton(accion_elegida):
		_avisar("«%s» ya usa %s. Sin cambios." % [MapaEntrada.ACCIONES[accion_elegida].nombre, _nombre(boton)])
		_terminar()
		return true
	var otra := MapaEntrada.conflicto(accion_elegida, boton)
	if not otra.is_empty():
		estado = Estado.CONFLICTO
		_boton_pendiente = boton
		boton_intercambiar.show()
		boton_cancelar.show()
		boton_cancelar.grab_focus()
		_avisar("%s ya hace «%s» en %s. ¿Intercambiar los botones de las dos acciones?" % [_nombre(boton), MapaEntrada.ACCIONES[otra].nombre, guia.contexto])
		return true
	MapaEntrada.asignar(accion_elegida, boton)
	_avisar("«%s» ahora usa %s." % [MapaEntrada.ACCIONES[accion_elegida].nombre, _nombre(boton)])
	_terminar()
	return true

func _intercambiar() -> void:
	if estado != Estado.CONFLICTO:
		return
	var otra := MapaEntrada.asignar(accion_elegida, _boton_pendiente)
	_avisar("«%s» ahora usa %s y «%s» pasa a %s." % [MapaEntrada.ACCIONES[accion_elegida].nombre, _nombre(_boton_pendiente), MapaEntrada.ACCIONES[otra].nombre, _nombre(MapaEntrada.boton(otra))])
	_terminar()

func cancelar() -> void:
	if estado == Estado.LISTA:
		return
	_avisar("Reasignación cancelada.")
	_terminar()

func restaurar() -> void:
	MapaEntrada.restaurar()
	_avisar("Botones de fábrica restaurados.")
	_terminar()
	boton_restaurar.grab_focus()

## Vuelve a la lista sin tocar asignaciones ni mover el foco.
func _abandonar() -> void:
	estado = Estado.LISTA
	_boton_pendiente = -1
	accion_elegida = &""
	guia.accion_resaltada = &""
	boton_intercambiar.hide()
	boton_cancelar.hide()
	_rotular()

func _terminar() -> void:
	var accion := accion_elegida
	estado = Estado.LISTA
	_boton_pendiente = -1
	boton_intercambiar.hide()
	boton_cancelar.hide()
	_rotular()
	if botones.has(accion):
		botones[accion].grab_focus()
	accion_elegida = &""

func _nombre(boton: int) -> String:
	var glifo := Acciones.glifo_mando(boton)
	return glifo if not glifo.is_empty() else "Ese botón"

func _avisar(texto: String) -> void:
	aviso.text = texto
	estado_cambiado.emit(texto)

## La espera atrapa cualquier botón del mando antes que la interfaz; Esc también cancela.
func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or estado == Estado.LISTA:
		return
	if estado == Estado.ESPERANDO:
		if evento is InputEventJoypadButton and evento.pressed:
			recibir(evento.button_index)
			get_viewport().set_input_as_handled()
		elif evento is InputEventKey and evento.pressed and not evento.echo and evento.is_action(&"ui_cancel"):
			cancelar()
			get_viewport().set_input_as_handled()
	# I9-A6: Opciones del mando también cancela el conflicto, en lugar de salir de la pantalla.
	elif estado == Estado.CONFLICTO and Acciones.es_pulsacion(evento) and (evento.is_action(&"ui_cancel") or evento.is_action(Acciones.PAUSA)):
		cancelar()
		get_viewport().set_input_as_handled()
