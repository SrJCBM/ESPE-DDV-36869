extends GutTest
## Auditoría visual de interfaces de I8 (UI-01 a UI-07, Opción A): marcos con esquineros,
## acción principal en latón, cierres acotados, foco redondeado, deslizadores y barras de la
## casa, y el consejo de la Vitrina que abarca todas las fichas y se retira al elegir una.

const Libro := preload("res://casino/interfaz/libro.gd")
const MarcoCasa := preload("res://mesa/marco_casa.gd")

var _ruta_previa := ""

func before_all() -> void:
	_ruta_previa = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_previa

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_interfaces_i8.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego._entregar()
	juego._cerrar()
	return juego

func _tiene_marco(panel: Node) -> bool:
	for hijo in panel.get_children():
		if hijo.get_script() == MarcoCasa:
			return true
	return false

## UI-01: el anillo abarca las cuatro columnas y las dos filas; el globo no tapa ninguna ficha.
func test_el_consejo_de_la_vitrina_abarca_todas_las_fichas() -> void:
	var juego = _casino()
	juego.entrar("tienda")
	juego.tienda()
	await get_tree().process_frame
	assert_eq(juego.globo.id, "tienda")
	var origen: Transform2D = juego.pagina.get_global_transform().affine_inverse()
	var anillo := Rect2(juego.globo.anillo.position, juego.globo.anillo.size)
	for ficha in juego.vitrina.fichas:
		var rect: Rect2 = origen * ficha.get_global_rect()
		assert_true(anillo.encloses(rect), "El anillo rodea %s" % ficha.id)
		assert_false(juego.globo._caja.intersects(rect), "El globo no tapa %s" % ficha.id)

func test_elegir_una_pieza_retira_el_consejo() -> void:
	var juego = _casino()
	juego.entrar("tienda")
	juego.tienda()
	await get_tree().process_frame
	assert_true(juego.globo.visible)
	juego.vitrina._elegir("corona")
	assert_false(juego.globo.visible, "El consejo no tapa «Comprar»")

## UI-02 y A2: el cierre del final lleva esquineros, sombra, filete y un botón dorado acotado.
func test_el_cierre_del_final_tiene_marco_y_boton_principal() -> void:
	var juego = _casino()
	juego.campana.superadas = 4
	juego._mostrar_cierre("a")
	var libro = juego.libro
	assert_true(_tiene_marco(libro), "Esquineros MarcoCasa")
	var panel: StyleBoxFlat = libro.get_theme_stylebox("panel")
	assert_gt(panel.shadow_size, 0, "Sombra")
	assert_not_null(libro.get_node_or_null("Filete"), "Filete bajo el título")
	var volver: Button = libro.primero
	assert_eq(volver.size_flags_horizontal, Control.SIZE_SHRINK_CENTER)
	assert_lt(volver.custom_minimum_size.x, 400.0, "Ancho proporcionado")
	var normal: StyleBoxFlat = volver.get_theme_stylebox("normal")
	assert_eq(normal.bg_color, Color("dcc391"), "Latón")
	assert_eq(normal.border_width_bottom, 3, "Bisel inferior")
	assert_eq((volver.get_theme_stylebox("pressed") as StyleBoxFlat).border_width_bottom, 1, "Se hunde al pulsar")

## UI-02: un aviso breve sin retrato ya no deja media ventana vacía; con retrato, la imagen cabe.
func test_el_libro_ajusta_su_alto_al_contenido() -> void:
	var juego = _casino()
	juego._aviso("Aviso", "Una línea.")
	assert_lt(juego.libro.size.y, 360.0)
	juego._aviso("Aviso", "Una línea.", "res://historia/retratos/anfitriona_neutral.webp")
	assert_gte(juego.libro.size.y, Libro.ALTO_CON_RETRATO)
	juego.inventario()
	assert_true(_tiene_marco(juego.libro), "Pertenencias con esquineros")

## A3: el anillo de foco del tema es redondeado, sin picos sobre los naipes.
func test_el_foco_del_tema_es_redondeado() -> void:
	var foco: StyleBoxFlat = Libro.TEMA.get_stylebox(&"focus", &"Button")
	for esquina in [CORNER_TOP_LEFT, CORNER_TOP_RIGHT, CORNER_BOTTOM_LEFT, CORNER_BOTTOM_RIGHT]:
		assert_eq(foco.get_corner_radius(esquina), 8)

## UI-03: los deslizadores de Opciones y de Sonido usan el riel y el pomo de la casa.
func test_los_deslizadores_tienen_estilo_propio() -> void:
	var audio := AudioCasino.new()
	add_child_autofree(audio)
	var panel: VBoxContainer = load("res://casino/interfaz/menus/panel_opciones.gd").new()
	add_child_autofree(panel)
	panel.construir(audio)
	var barras := panel.find_children("*", "HSlider", true, false)
	assert_eq(barras.size(), 8, "Cuatro de sonido y cuatro de lectura")
	for barra: HSlider in barras:
		assert_true(barra.has_theme_stylebox_override("slider"))
		assert_true(barra.has_theme_icon_override("grabber"))
		assert_eq((barra.get_theme_stylebox("slider") as StyleBoxFlat).bg_color, Color("13261e"))

## UI-06: el «Volver» de la baraja es acotado y centrado; el marco lleva esquineros.
func test_la_baraja_cierra_con_un_boton_acotado() -> void:
	var juego = _casino()
	juego.ver_baraja()
	var vista = juego.vista_baraja
	assert_eq(vista.boton_volver.size.x, 320.0)
	assert_almost_eq(vista.boton_volver.position.x + 160.0, 720.0, 0.5, "Centrado")
	assert_eq(vista.find_children("MarcoCasa", "", true, false).size(), 1)

## UI-07: «Firmar la invitación» destaca sobre «Restaurar el nombre original».
func test_la_firma_distingue_la_accion_principal() -> void:
	var juego = _casino()
	juego.firma.abrir(true, {"nombre": "Lía", "apellido": "Soto"})
	var firmar: StyleBoxFlat = juego.firma.boton_firmar.get_theme_stylebox("normal")
	var restaurar: StyleBoxFlat = juego.firma.boton_restaurar.get_theme_stylebox("normal")
	assert_eq(firmar.bg_color, Color("dcc391"))
	assert_ne(firmar.bg_color, restaurar.bg_color)

## UI-04: el historial tapa lo de detrás y separa quién habla de lo que dice.
func test_el_historial_tiene_velo_y_hablante_propio() -> void:
	var juego = _casino()
	var d = juego.dialogo
	d.historial.append({"nombre": "La anfitriona", "texto": "Bienvenido."})
	d.historial.append({"nombre": "", "texto": "Silencio."})
	d.abrir_historial()
	var velo: ColorRect = d.panel_historial.get_node("VeloHistorial")
	assert_true(velo.show_behind_parent)
	assert_eq(velo.size, Vector2(1440, 810))
	assert_true(_tiene_marco(d.panel_historial))
	var primera: VBoxContainer = d._lista_historial.get_child(0)
	assert_eq((primera.get_child(0) as Label).text, "LA ANFITRIONA")
	assert_eq((primera.get_child(1) as Label).text, "Bienvenido.")

## UI-07: el botón de cierre del modal de la mesa tiene relieve y foco redondeado.
func test_el_cierre_del_modal_de_la_mesa_tiene_relieve() -> void:
	var lienzo := Control.new()
	lienzo.size = Vector2(1440, 810)
	add_child_autofree(lienzo)
	var modal = load("res://mesa/interfaz/modal_mesa.gd").new()
	lienzo.add_child(modal)
	modal.abrir("Prueba")
	var boton: Button = modal.boton_cerrar()
	var normal: StyleBoxFlat = boton.get_theme_stylebox("normal")
	assert_eq(normal.get_corner_radius(CORNER_TOP_LEFT), 9)
	assert_eq(normal.border_width_bottom, 3)
	assert_eq((boton.get_theme_stylebox("focus") as StyleBoxFlat).get_corner_radius(CORNER_TOP_LEFT), 9)

## O-1: el historial toma el foco, las flechas lo desplazan y al cerrar vuelve la opción.
func test_el_historial_toma_y_devuelve_el_foco() -> void:
	var juego = _casino()
	juego.entrar("vestibulo")
	juego._recepcion()
	var d = juego.dialogo
	for _i in range(30):
		if not d.botones.is_empty(): break
		d.completar()
		d.avanzar()
	assert_false(d.botones.is_empty(), "Hay opciones detrás")
	d.botones[0].grab_focus()
	for _i in range(30):
		d.historial.append({"nombre": "", "texto": "Línea de relleno para desplazar el historial."})
	d.abrir_historial()
	await get_tree().process_frame
	assert_eq(get_viewport().gui_get_focus_owner(), d.boton_cerrar_historial)
	d._desplazamiento.scroll_vertical = 0
	var abajo := InputEventAction.new()
	abajo.action = "ui_down"
	abajo.pressed = true
	d._desplazar_historial(abajo)
	assert_gt(d._desplazamiento.scroll_vertical, 0, "La flecha desplaza el historial")
	assert_eq(get_viewport().gui_get_focus_owner(), d.boton_cerrar_historial, "El foco no pasa a las opciones")
	d.cerrar_historial()
	assert_eq(get_viewport().gui_get_focus_owner(), d.botones[0], "Vuelve a la opción")

## O-2: la tira deja sitio al anillo de foco de la primera carta.
func test_la_tira_de_la_baraja_no_recorta_el_foco() -> void:
	var juego = _casino()
	juego.ver_baraja()
	var vista = juego.vista_baraja
	var margen: MarginContainer = vista.filas[0].get_parent()
	assert_gte(margen.get_theme_constant("margin_left"), 3)
	assert_gte(margen.get_theme_constant("margin_top"), 3)
