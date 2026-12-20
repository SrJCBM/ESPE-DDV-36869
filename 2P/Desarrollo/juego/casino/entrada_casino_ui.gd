extends RefCounted
## Selecciona la intención que corresponde a la pantalla superior.

const Libro := preload("res://casino/interfaz/libro.gd")

static func resolver(evento: InputEvent, pantalla: StringName, libro: Libro, cerrar_libro: Callable) -> StringName:
	if not Acciones.es_pulsacion(evento) or pantalla in [&"menu", &"firma", &"baraja", &"recompensa"]:
		return &""
	if pantalla == &"mapa":
		return &"mapa" if evento.is_action_pressed(Acciones.MAPA) or evento.is_action_pressed(Acciones.VOLVER) else &""
	if evento.is_action_pressed(Acciones.PAUSA) and pantalla != &"libro":
		return &"pausa"
	if pantalla == &"libro":
		if evento.is_action_pressed(Acciones.VOLVER) or (evento.is_action_pressed(Acciones.INVENTARIO) and libro.cierre == cerrar_libro):
			return &"cerrar_libro"
		if evento.is_action_pressed(Acciones.INTERACTUAR) and libro.lista.get_child_count() == 1:
			return &"aceptar_libro"
		return &""
	if pantalla in [&"", &"mesa"] and evento.is_action_pressed(Acciones.BARAJA):
		return Acciones.BARAJA
	if pantalla not in [&"", &"velo"]:
		return &""
	for accion in [Acciones.MAPA, Acciones.INTERACTUAR, Acciones.INVENTARIO, Acciones.SONIDO]:
		if evento.is_action_pressed(accion):
			return accion
	return &""
