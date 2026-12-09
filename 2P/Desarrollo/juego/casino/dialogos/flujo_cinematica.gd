extends RefCounted
## Conserva la continuación de la cinemática activa y la consume una sola vez.

const Cinematica := preload("res://casino/dialogos/cinematica.gd")

var _despues := Callable()

func iniciar(pantalla: Cinematica, conversacion: Conversacion, evaluar: Callable, despues: Callable) -> bool:
	_despues = despues
	if pantalla.reproducir(conversacion, evaluar, AjustesJuego.movimiento_reducido()):
		return true
	_despues = Callable()
	return false

## Olvida la continuación pendiente sin llamarla (escena interrumpida).
func descartar() -> void:
	_despues = Callable()

func continuar() -> void:
	var siguiente := _despues
	_despues = Callable()
	if siguiente.is_valid():
		siguiente.call()
