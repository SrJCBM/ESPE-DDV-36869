extends Node
## Dispositivo de la última entrada intencional. Los avisos se actualizan al cambiar.
## `cambiado` también se emite cuando cambian las asignaciones del mando (MapaEntrada).

signal cambiado

enum Tipo { TECLADO, MANDO, RATON }
var tipo := Tipo.TECLADO

func _ready() -> void:
	MapaEntrada.aplicar_guardadas()

func _input(evento: InputEvent) -> void:
	var nuevo := tipo
	if Acciones.es_pulsacion(evento):
		nuevo = Tipo.MANDO if evento is InputEventJoypadButton else Tipo.TECLADO
	elif evento is InputEventJoypadMotion and absf(evento.axis_value) >= 0.35:
		nuevo = Tipo.MANDO
	elif evento is InputEventMouseButton and evento.pressed:
		nuevo = Tipo.RATON
	elif evento is InputEventMouseMotion and evento.relative.length_squared() >= 9.0:
		nuevo = Tipo.RATON
	if nuevo != tipo:
		tipo = nuevo
		cambiado.emit()
