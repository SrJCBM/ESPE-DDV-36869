extends PanelContainer
## Detalle del producto elegido (I4-01): efecto, motivo si está bloqueado y, antes de cobrar,
## el coste y el saldo resultante. Solo presenta; la vitrina decide qué hacer al confirmar.

const Libro := preload("res://casino/interfaz/libro.gd")
const RotuloGlosario := preload("res://casino/interfaz/rotulo_glosario.gd")
const SaldoFichas := preload("res://casino/interfaz/hud/saldo_fichas.gd")

signal compra_confirmada

var titulo: Label
## I7-11: cómo se activa y qué cifra cambia («Automático · multiplicador»).
var modo: Label
var efecto := RotuloGlosario.new()
var aviso: Label
var resto: Label
var _precio := HBoxContainer.new()
var boton_comprar := Button.new()
var contenedor := VBoxContainer.new()

func _init() -> void:
	name = "DetalleProducto"
	var panel := Libro.caja(Color(0.07, 0.045, 0.03, 0.92), Color("8a6f43"))
	panel.set_corner_radius_all(6)
	panel.shadow_color = Color(0, 0, 0, 0.4)
	panel.shadow_size = 10
	panel.shadow_offset = Vector2(3, 4)
	panel.content_margin_top = 10
	panel.content_margin_bottom = 12
	add_theme_stylebox_override("panel", panel)
	contenedor.add_theme_constant_override("separation", 12)
	add_child(contenedor)
	titulo = Libro.rotulo("", 30, Libro.PAPEL, true)
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenedor.add_child(titulo)
	modo = Libro.rotulo("", 17, Libro.ORO, true)
	modo.name = "Modo"
	modo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var pastilla := Libro.caja(Color("35291c"), Color("927044"))
	pastilla.set_corner_radius_all(12)
	modo.add_theme_stylebox_override("normal", pastilla)
	contenedor.add_child(modo)
	efecto.name = "Efecto"
	efecto.custom_minimum_size.x = 320
	contenedor.add_child(efecto)
	aviso = Libro.rotulo("", 17, Color("e8b9a0"))
	aviso.name = "Aviso"
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenedor.add_child(aviso)
	resto = Libro.rotulo("", 17, Libro.ORO)
	resto.name = "SaldoResultante"
	resto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_precio.add_theme_constant_override("separation", 8)
	contenedor.add_child(_precio)
	var ficha := TextureRect.new()
	ficha.texture = SaldoFichas.FICHA
	ficha.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ficha.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ficha.custom_minimum_size = Vector2(24, 24)
	_precio.add_child(ficha)
	resto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_precio.add_child(resto)
	boton_comprar.name = "Comprar"
	boton_comprar.custom_minimum_size = Vector2(0, 46)
	Libro.estilizar_primario(boton_comprar)
	boton_comprar.add_theme_font_override("font", Libro.SANS)
	boton_comprar.add_theme_font_size_override("font_size", 18)
	boton_comprar.pressed.connect(compra_confirmada.emit)
	contenedor.add_child(boton_comprar)

func vaciar() -> void:
	titulo.text = "Elige una pieza"
	modo.text = ""
	modo.hide()
	efecto.text = ""
	aviso.text = ""
	resto.text = ""
	_precio.hide()
	boton_comprar.hide()

## El saldo proyectado solo se presenta si la operación sigue disponible.
func presentar(objeto: ObjetoTienda, detalle: String, motivo: String, saldo: int, confirmable: bool) -> void:
	titulo.text = objeto.nombre
	modo.text = objeto.modo().to_upper()
	modo.visible = not modo.text.is_empty()
	var tipo := ""
	match objeto.activacion:
		"manual": tipo = "Consumible. "
		"automatico": tipo = "Pasiva. "
	efecto.presentar(tipo + detalle, 18, Libro.PAPEL)
	aviso.text = motivo
	aviso.add_theme_font_size_override("font_size", Tipografia.lectura(17))
	aviso.visible = not motivo.is_empty()
	var tras := saldo - objeto.precio
	_precio.show()
	resto.add_theme_font_size_override("font_size", Tipografia.lectura(17))
	resto.text = "Precio %s · saldo tras la compra: %s" % [objeto.precio, tras] if motivo.is_empty() else "Precio %s · saldo actual: %s" % [objeto.precio, saldo]
	boton_comprar.visible = confirmable and motivo.is_empty()
	boton_comprar.text = "Comprar · −%s fichas" % objeto.precio
