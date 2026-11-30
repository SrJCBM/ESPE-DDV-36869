extends ColorRect
## Fundidos de puerta y pista. No decide cuándo se puede entrar o interactuar.

var _pista: Label
var _fundido_puerta: Tween
var _fundido_pista: Tween
var _pista_activa := false

func configurar(pista: Label, medida: Vector2) -> void:
	_pista = pista
	color = Color("050d0a")
	size = medida
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func mostrar_pista(mostrar: bool, reducido: bool) -> void:
	if _pista_activa == mostrar:
		return
	_pista_activa = mostrar
	if _fundido_pista != null:
		_fundido_pista.kill()
	if reducido:
		_pista.modulate.a = 1.0
		_pista.visible = mostrar
		return
	if mostrar and not _pista.visible:
		_pista.modulate.a = 0.0
		_pista.show()
	_fundido_pista = create_tween()
	_fundido_pista.tween_property(_pista, "modulate:a", 1.0 if mostrar else 0.0, 0.13)
	if not mostrar:
		_fundido_pista.tween_callback(_pista.hide)

func cruzar(reducido: bool) -> void:
	if reducido:
		return
	if _fundido_puerta != null:
		_fundido_puerta.kill()
	modulate.a = 0.75
	show()
	_fundido_puerta = create_tween()
	_fundido_puerta.tween_property(self, "modulate:a", 0.0, 0.15)
	_fundido_puerta.tween_callback(hide)

func reducir() -> void:
	if _fundido_puerta != null: _fundido_puerta.kill()
	if _fundido_pista != null: _fundido_pista.kill()
	hide()
	_pista.modulate.a = 1.0
	_pista.visible = _pista_activa
