class_name MapaEntrada
extends RefCounted
## Asignaciones de mando por contexto (I9-05c y I9-05d). Es la fuente que leen el mapa
## ilustrado, «Configurar mando» y los avisos del juego.
##
## Solo se reasignan botones de mando: las teclas no cambian. Confirmar (✕), volver (○), la
## pausa (Opciones), la cruceta y el botón PS están reservados, así que siempre queda una vía
## para aceptar, cancelar y salir aunque el jugador deje otra asignación en conflicto.
## Las asignaciones se guardan en AjustesJuego (sección «mando») y se aplican al InputMap.

const CONTEXTOS := ["Exploración", "Diálogo", "Mesa", "Menús"]

## Acciones reasignables: nombre visible, contextos donde actúan y botón de fábrica (-1: sin botón).
## El orden es el de la lista de «Configurar mando».
const ACCIONES := {
	&"mapa": {"nombre": "Abrir el plano", "contextos": ["Exploración"], "fabrica": JOY_BUTTON_LEFT_STICK},
	&"baraja": {"nombre": "Ver baraja", "contextos": ["Exploración", "Mesa"], "fabrica": JOY_BUTTON_TOUCHPAD},
	&"inventario": {"nombre": "Pertenencias", "contextos": ["Exploración"], "fabrica": JOY_BUTTON_BACK},
	&"lectura_historial": {"nombre": "Historial", "contextos": ["Diálogo"], "fabrica": JOY_BUTTON_Y},
	&"lectura_auto": {"nombre": "Lectura automática", "contextos": ["Diálogo"], "fabrica": JOY_BUTTON_RIGHT_SHOULDER},
	&"lectura_saltar_leido": {"nombre": "Saltar lo leído", "contextos": ["Diálogo"], "fabrica": JOY_BUTTON_LEFT_SHOULDER},
	&"lectura_ocultar": {"nombre": "Ocultar el cuadro", "contextos": ["Diálogo"], "fabrica": JOY_BUTTON_X},
	&"saltar_escena": {"nombre": "Saltar escena", "contextos": ["Diálogo"], "fabrica": JOY_BUTTON_TOUCHPAD},
	&"pedir": {"nombre": "Iniciar / pedir carta", "contextos": ["Mesa"], "fabrica": JOY_BUTTON_X},
	&"plantarse": {"nombre": "Plantarse", "contextos": ["Mesa"], "fabrica": JOY_BUTTON_Y},
	&"devolver_llave": {"nombre": "Elegir o cambiar Llave", "contextos": ["Mesa"], "fabrica": JOY_BUTTON_LEFT_SHOULDER},
	&"patrones": {"nombre": "Ver patrones", "contextos": ["Mesa"], "fabrica": JOY_BUTTON_RIGHT_SHOULDER},
	&"ayuda": {"nombre": "Libro de la mesa", "contextos": ["Mesa"], "fabrica": JOY_BUTTON_RIGHT_STICK},
	&"sonido": {"nombre": "Ajustar el sonido", "contextos": ["Mesa"], "fabrica": -1},
}

## Botones que nunca se reasignan y lo que hacen en cada contexto.
const RESERVADOS := {
	JOY_BUTTON_A: {"Exploración": "Interactuar", "Diálogo": "Avanzar / elegir", "Mesa": "Elegir / confirmar", "Menús": "Aceptar"},
	JOY_BUTTON_B: {"Exploración": "Cerrar", "Diálogo": "Volver del historial o del salto", "Mesa": "Cancelar / volver", "Menús": "Volver"},
	JOY_BUTTON_START: {"Exploración": "Pausa", "Diálogo": "Pausa", "Mesa": "Pausa", "Menús": "Pausa"},
	JOY_BUTTON_DPAD_UP: {"Exploración": "Caminar", "Diálogo": "Elegir respuesta", "Mesa": "Recorrer la mesa", "Menús": "Navegar"},
	JOY_BUTTON_DPAD_DOWN: {}, JOY_BUTTON_DPAD_LEFT: {}, JOY_BUTTON_DPAD_RIGHT: {},
	JOY_BUTTON_GUIDE: {},
}

## Botones que el jugador puede elegir al reasignar.
const ASIGNABLES := [
	JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_BACK, JOY_BUTTON_TOUCHPAD, JOY_BUTTON_MISC1,
]

static func es_reservado(boton: int) -> bool:
	return RESERVADOS.has(boton)

static func es_asignable(boton: int) -> bool:
	return boton in ASIGNABLES

## Botón vigente de una acción (-1 si no tiene).
static func boton(accion: StringName) -> int:
	if not InputMap.has_action(accion):
		return -1
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventJoypadButton:
			return evento.button_index
	return -1

static func acciones_de(contexto: String) -> Array[StringName]:
	var lista: Array[StringName] = []
	for accion: StringName in ACCIONES:
		if contexto in ACCIONES[accion].contextos:
			lista.append(accion)
	return lista

## Qué hace un botón en un contexto: la acción reasignable que lo usa o la función reservada.
static func funcion(boton_mando: int, contexto: String) -> String:
	for accion in acciones_de(contexto):
		if boton(accion) == boton_mando:
			return str(ACCIONES[accion].nombre)
	var reservado: Dictionary = RESERVADOS.get(boton_mando, {})
	return str(reservado.get(contexto, ""))

## Acción del mismo contexto que ya usa el botón (vacía si está libre). Ignora `propia`.
static func conflicto(accion: StringName, boton_mando: int) -> StringName:
	for contexto: String in ACCIONES[accion].contextos:
		for otra in acciones_de(contexto):
			if otra != accion and boton(otra) == boton_mando:
				return otra
	return &""

## Asigna el botón a la acción. Si otra acción del mismo contexto lo usaba, recibe el botón
## anterior (intercambio); así ninguna queda duplicada. Devuelve la acción intercambiada.
static func asignar(accion: StringName, boton_mando: int) -> StringName:
	assert(ACCIONES.has(accion), "Acción no reasignable: %s" % accion)
	if boton_mando >= 0 and not es_asignable(boton_mando):
		return &""
	var anterior := boton(accion)
	var otra := conflicto(accion, boton_mando) if boton_mando >= 0 else &""
	_poner(accion, boton_mando)
	if not otra.is_empty():
		_poner(otra, anterior)
	_guardar()
	return otra

## Vuelve a los botones de fábrica y borra la preferencia guardada.
static func restaurar() -> void:
	for accion: StringName in ACCIONES:
		_poner(accion, int(ACCIONES[accion].fabrica))
	AjustesJuego.guardar_mando({})
	_avisar()

## Aplica al InputMap lo guardado en las preferencias (al arrancar). Un valor fuera de lo
## asignable se ignora: la acción conserva su botón de fábrica.
static func aplicar_guardadas() -> void:
	var guardadas := AjustesJuego.mando()
	for accion: StringName in ACCIONES:
		var valor := int(ACCIONES[accion].fabrica)
		if guardadas.has(str(accion)):
			var guardado := int(guardadas[str(accion)])
			if guardado == -1 or es_asignable(guardado):
				valor = guardado
		_poner(accion, valor)
	_sanear_conflictos()
	_avisar()

## Si un archivo editado a mano dejó dos acciones de un contexto en el mismo botón, la segunda
## vuelve a su botón de fábrica (o queda sin botón si ese también está ocupado).
static func _sanear_conflictos() -> void:
	for contexto: String in CONTEXTOS:
		var usados := {}
		for accion in acciones_de(contexto):
			var actual := boton(accion)
			if actual < 0:
				continue
			if usados.has(actual):
				var fabrica := int(ACCIONES[accion].fabrica)
				_poner(accion, fabrica if not usados.has(fabrica) else -1)
				actual = boton(accion)
			if actual >= 0:
				usados[actual] = accion

static func _poner(accion: StringName, boton_mando: int) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion)
	for evento in InputMap.action_get_events(accion):
		if evento is InputEventJoypadButton:
			InputMap.action_erase_event(accion, evento)
	if boton_mando >= 0:
		var nuevo := InputEventJoypadButton.new()
		nuevo.button_index = boton_mando as JoyButton
		nuevo.device = -1
		InputMap.action_add_event(accion, nuevo)

static func _guardar() -> void:
	var datos := {}
	for accion: StringName in ACCIONES:
		var actual := boton(accion)
		if actual != int(ACCIONES[accion].fabrica):
			datos[str(accion)] = actual
	AjustesJuego.guardar_mando(datos)
	_avisar()

static func _avisar() -> void:
	var raiz := Engine.get_main_loop() as SceneTree
	var dispositivo := raiz.root.get_node_or_null(^"DispositivoEntrada") if raiz != null else null
	if dispositivo != null:
		dispositivo.cambiado.emit()
