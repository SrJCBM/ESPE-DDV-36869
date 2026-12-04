class_name EfectosNovela
extends RefCounted
## Efectos de cinemática del diálogo (I9-07, separados de DialogoNovela): temblor de la escena,
## destello y movimiento lento sobre una ilustración. Con movimiento reducido no hace nada. Las
## animaciones viven en el diálogo (create_tween), que sigue siendo dueño de los nodos.

var _dialogo: Control
var _movimiento: Tween
var _sacudida: Tween
var _brillo: Tween

func _init(dialogo: Control) -> void:
	_dialogo = dialogo

func _activo() -> bool:
	return not _dialogo.reducido and _dialogo.is_inside_tree()

## "temblor", "temblor_fuerte" o "destello"; otro nombre no hace nada.
func aplicar(efecto: String) -> void:
	if not _activo():
		return
	match efecto:
		"temblor", "temblor_fuerte":
			var fuerza := 16.0 if efecto == "temblor_fuerte" else 8.0
			parar(_sacudida)
			_sacudida = _dialogo.create_tween()
			for i in range(8):
				var desvio := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * fuerza * (1.0 - i / 8.0)
				_sacudida.tween_property(_dialogo.escena, "position", desvio, 0.04)
			_sacudida.tween_property(_dialogo.escena, "position", Vector2.ZERO, 0.05)
		"destello":
			parar(_brillo)
			_dialogo.destello.color.a = 0.85
			_brillo = _dialogo.create_tween()
			_brillo.tween_property(_dialogo.destello, "color:a", 0.0, 0.55)

## Movimiento lento sobre la ilustración de fondo: "acercar" (zoom) o "desplazar" (paneo).
func mover_fondo(tipo: String) -> void:
	var fondo: TextureRect = _dialogo.fondo
	if not tipo in ["acercar", "desplazar"] or not _activo() or not fondo.visible:
		return
	_movimiento = _dialogo.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	match tipo:
		"acercar":
			_movimiento.tween_property(fondo, "scale", Vector2.ONE * 1.1, 16.0)
		"desplazar":
			fondo.scale = Vector2.ONE * 1.08
			fondo.position.x = 50
			_movimiento.tween_property(fondo, "position:x", -50.0, 18.0)

## Detiene el movimiento del fondo (al cambiar de fondo).
func parar_fondo() -> void:
	parar(_movimiento)

## Detiene todo y deja la escena en reposo.
func detener() -> void:
	parar(_movimiento)
	parar(_sacudida)
	parar(_brillo)
	_dialogo.destello.color.a = 0.0
	_dialogo.escena.position = Vector2.ZERO

static func parar(animacion: Tween) -> void:
	if animacion != null and animacion.is_valid():
		animacion.kill()
