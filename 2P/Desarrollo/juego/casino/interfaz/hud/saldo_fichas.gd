extends HBoxContainer
## Icono de ficha del casino con el saldo en cifras (I4-04). El mismo recuadro se usa
## en la exploración, la mesa y la vitrina; quien lo usa decide cuándo actualizarlo.

const FICHA := preload("res://recursos/hud/ficha_casino.png")
const LETRA := preload("res://recursos/fuentes/DMSans.ttf")

var icono := TextureRect.new()
var cifra := Label.new()
var _saldo: int = -1
var _pulso: Tween

func _init(lado := 30.0, tamano_letra := 20) -> void:
	name = "Saldo"
	add_theme_constant_override("separation", 6)
	icono.texture = FICHA
	icono.custom_minimum_size = Vector2(lado, lado)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(icono)
	cifra.name = "Cifra"
	cifra.add_theme_font_override("font", LETRA)
	cifra.add_theme_font_size_override("font_size", tamano_letra)
	cifra.add_theme_color_override("font_color", Color("f1e4c9"))
	cifra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Cifras alineadas: el ancho no salta al pasar de 9 a 10 fichas.
	cifra.custom_minimum_size.x = tamano_letra * 1.9
	add_child(cifra)

func presentar(saldo: int, reducido := false) -> void:
	if reducido and _pulso != null:
		_pulso.kill()
		_pulso = null
		icono.scale = Vector2.ONE
	var cambio := _saldo >= 0 and _saldo != saldo
	_saldo = saldo
	cifra.text = str(saldo)
	tooltip_text = "%s %s" % [saldo, "ficha" if saldo == 1 else "fichas"]
	icono.tooltip_text = tooltip_text
	if cambio and not reducido and is_visible_in_tree():
		if _pulso != null:
			_pulso.kill()
		icono.pivot_offset = icono.size * 0.5
		icono.scale = Vector2.ONE
		_pulso = create_tween().set_trans(Tween.TRANS_SINE)
		_pulso.tween_property(icono, "scale", Vector2.ONE * 1.16, 0.09)
		_pulso.tween_property(icono, "scale", Vector2.ONE, 0.15)
