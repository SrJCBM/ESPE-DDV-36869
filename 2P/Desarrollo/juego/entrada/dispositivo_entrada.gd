extends Node
## Dispositivo de la última entrada intencional. Los avisos se actualizan al cambiar.
## `cambiado` también se emite cuando cambian las asignaciones del mando (MapaEntrada).

signal cambiado
## I9-A7: un mando se conectó o desconectó, aunque no se haya pulsado nada.
signal conexion_cambiada(dispositivo: int, conectado: bool)

enum Tipo { TECLADO, MANDO, RATON }
var tipo := Tipo.TECLADO
## Mando de la última pulsación de mando (-1 si ninguno).
var mando_en_uso := -1
## Pruebas: sustituye la lista de mandos conectados.
var fuente_mandos := Callable()

func _ready() -> void:
	MapaEntrada.aplicar_guardadas()
	Input.joy_connection_changed.connect(al_cambiar_conexion)

func mandos() -> Array:
	return fuente_mandos.call() if fuente_mandos.is_valid() else Array(Input.get_connected_joypads())

func hay_mando() -> bool:
	return not mandos().is_empty()

## Conexión en caliente (I9-A7): si se desconecta el mando en uso, los avisos vuelven a teclado
## sin esperar otra pulsación. Las asignaciones viven en el InputMap para cualquier mando, así
## que se conservan al reconectarlo.
func al_cambiar_conexion(dispositivo: int, conectado: bool) -> void:
	var era_el_mando := dispositivo == mando_en_uso or mando_en_uso < 0 or not hay_mando()
	if not conectado and tipo == Tipo.MANDO and era_el_mando:
		mando_en_uso = -1
		tipo = Tipo.TECLADO
		cambiado.emit()
	conexion_cambiada.emit(dispositivo, conectado)

func _input(evento: InputEvent) -> void:
	registrar(evento)

func registrar(evento: InputEvent) -> void:
	var nuevo := tipo
	if Acciones.es_pulsacion(evento):
		nuevo = Tipo.MANDO if evento is InputEventJoypadButton else Tipo.TECLADO
		if evento is InputEventJoypadButton:
			mando_en_uso = evento.device
	elif evento is InputEventJoypadMotion and absf(evento.axis_value) >= 0.35:
		nuevo = Tipo.MANDO
		mando_en_uso = evento.device
	elif evento is InputEventMouseButton and evento.pressed:
		nuevo = Tipo.RATON
	elif evento is InputEventMouseMotion and evento.relative.length_squared() >= 9.0:
		nuevo = Tipo.RATON
	if nuevo != tipo:
		tipo = nuevo
		cambiado.emit()
