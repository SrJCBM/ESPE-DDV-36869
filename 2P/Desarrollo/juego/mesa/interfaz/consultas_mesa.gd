extends RefCounted
## Construye el contenido de ayuda, ampliación de carta y desglose en el modal.

const Piezas = preload("res://mesa/piezas_mesa.gd")
const Guia = preload("res://mesa/guia_custodio.gd")
const Carta = preload("res://cartas/carta.tscn")
const ModalMesa := preload("res://mesa/interfaz/modal_mesa.gd")
const Desglose = preload("res://mesa/desglose_mano.gd")
const ConteoDesglose := preload("res://mesa/interfaz/conteo_desglose.gd")
const MUTED := Piezas.MUTED
const ORO := Piezas.ORO
const MARFIL := Piezas.MARFIL

static func ayuda(modal: ModalMesa, en_campana: bool, reglas: Dictionary, movimiento_reducido: bool, al_cambiar_movimiento: Callable) -> void:
	var guia := Guia.new()
	guia.name = "Reglamento"
	guia.en_campana = en_campana
	guia.reglas = reglas
	guia.position = Vector2(32, 100)
	modal.contenido.add_child(guia)
	guia.movimiento.set_pressed_no_signal(movimiento_reducido)
	guia.movimiento_cambiado.connect(al_cambiar_movimiento)
	var cerrar := modal.boton_cerrar()
	cerrar.position = Vector2(278, 649)
	cerrar.size = Vector2(810, 42)
	Piezas.etiqueta(modal.contenido, "REGLAMENTO DE LA CASA", Rect2(32, 650, 220, 39), 12, MUTED)
	guia.navegacion[0].grab_focus()

static func carta(modal: ModalMesa, datos: Dictionary) -> void:
	var ampliada = Carta.instantiate()
	ampliada.position = Vector2(50, 110)
	ampliada.size = Vector2(260, 470)
	ampliada.focus_mode = Control.FOCUS_NONE
	ampliada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.contenido.add_child(ampliada)
	ampliada.establecer_movimiento_reducido(true)
	ampliada.presentar(datos)
	var palo := str(datos.get("palo", Palos.MASCARAS))
	var nombres := Palos.NOMBRES
	Piezas.etiqueta(modal.contenido, nombres.get(palo, "Carta"), Rect2(350, 144, 370, 58), 40, ORO, true)
	var efecto := Palos.efecto(palo, str(datos.get("rasgo", "")))
	var detalle := Piezas.etiqueta(modal.contenido, efecto, Rect2(350, 230, 362, 220), 21, MARFIL)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lectura := "VALOR OCULTO · 1–10" if datos.get("oculta", false) else "VALOR EFECTIVO: %s" % datos.get("valor_efectivo", datos.get("valor", "—"))
	Piezas.etiqueta(modal.contenido, lectura, Rect2(350, 489, 362, 65), 18, ORO)
	modal.boton_cerrar()

static func desglose(modal: ModalMesa, vista: VistaPublicaMesa, textura_tapete: Texture2D, movimiento_reducido: bool, audio: AudioCasino) -> void:
	var patrones := Desglose.construir(modal.contenido, vista, textura_tapete, movimiento_reducido)
	var cerrar := modal.boton_cerrar()
	cerrar.size.x = 1136
	Piezas.estilo_modal(cerrar, true)
	for estado in ["normal", "hover", "pressed"]:
		var estilo := cerrar.get_theme_stylebox(estado) as StyleBoxFlat
		estilo.set_corner_radius_all(5)
		estilo.border_width_bottom = 3
		estilo.border_color = Color("aa8852")
	var conteo := ConteoDesglose.new()
	conteo.name = "ConteoDesglose"
	conteo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.contenido.add_child(conteo)
	conteo.iniciar(modal.contenido.get_node("TapeteDesglose/CentroCartas/CartasResueltas"),
		modal.contenido.get_node("CuentaDesglose"), cerrar, vista.ultima_mano, vista.puntos, movimiento_reducido, audio)
	Desglose.conectar_foco(patrones, cerrar)
