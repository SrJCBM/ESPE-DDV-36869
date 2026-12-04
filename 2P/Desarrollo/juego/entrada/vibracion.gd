class_name Vibracion
extends RefCounted
## Vibración nativa opcional del mando (I9-06a). La Quiebra da un golpe largo y grave; ganar un
## Sello, tres pulsos que suben. No hace nada si la opción está desactivada o no hay mando.
## Cada pulso es [motor débil, motor fuerte, segundos]; un pulso a cero es una pausa.

const QUIEBRA := [[0.25, 1.0, 0.45]]
const SELLO := [[0.7, 0.25, 0.10], [0.0, 0.0, 0.07], [0.8, 0.35, 0.10], [0.0, 0.0, 0.07], [1.0, 0.55, 0.22]]
const PRUEBA := [[0.5, 0.2, 0.15]]

## Pruebas: patrones enviados y mandos que lo recibieron, en orden.
static var registro: Array = []
## Pruebas: sustituye la lista de mandos conectados.
static var fuente_mandos := Callable()

static func quiebra() -> bool:
	return _vibrar(QUIEBRA)

static func sello() -> bool:
	return _vibrar(SELLO)

## Un pulso corto al activar la opción, para notar que funciona.
static func probar() -> bool:
	return _vibrar(PRUEBA)

static func mandos() -> Array:
	return fuente_mandos.call() if fuente_mandos.is_valid() else Array(Input.get_connected_joypads())

## Devuelve si se envió el patrón a algún mando.
static func _vibrar(patron: Array) -> bool:
	if not AjustesJuego.vibracion():
		return false
	var conectados := mandos()
	if conectados.is_empty():
		return false
	registro.append({"patron": patron, "mandos": conectados})
	var arbol := Engine.get_main_loop() as SceneTree
	var espera := 0.0
	for pulso: Array in patron:
		if pulso[0] > 0.0 or pulso[1] > 0.0:
			if espera <= 0.0:
				_pulso(conectados, pulso)
			elif arbol != null:
				arbol.create_timer(espera, true, false, true).timeout.connect(_pulso.bind(conectados, pulso))
		espera += float(pulso[2])
	return true

static func _pulso(conectados: Array, pulso: Array) -> void:
	if fuente_mandos.is_valid():
		return # En las pruebas no se toca el hardware.
	for mando: int in conectados:
		Input.start_joy_vibration(mando, pulso[0], pulso[1], pulso[2])
