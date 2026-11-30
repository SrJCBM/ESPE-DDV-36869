extends Node
## Ejecutar dos veces. La primera salida conserva la ranura de QA y la segunda la carga y limpia.

const CASINO := preload("res://casino/casino.tscn")
const CAPTURAS := "res://exportaciones/qa/i7_auditor/validacion_accesibilidad"
const RUTA_PARTIDA := "user://i7_revision_qa.json"
const RUTA_AJUSTES := "user://i7_revision_qa.cfg"

var _fallos := 0
var _arbol: SceneTree

func _ready() -> void:
	ejecutar.call_deferred()

func ejecutar() -> void:
	_arbol = get_tree()
	_arbol.root.size = Vector2i(1024, 576)
	PartidaGuardada.ruta = RUTA_PARTIDA
	AjustesJuego.ruta = RUTA_AJUSTES
	var restaurar := PartidaGuardada.existe()
	var base := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var juego = CASINO.instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arbol.root.add_child(juego)
	juego.guardado_activo = true
	juego.abrir_inicio()
	if restaurar:
		_comprobar(_pulsar(juego.menu.botones, "Continuar"), "Continuar disponible al volver a iniciar")
		_comprobar(juego.campana.superadas == 2 and juego.sala == "recaudador", "Se restauran dos sellos y la sala")
		_comprobar(juego.campana.baraja.size() == 25 and juego.campana.lentes == 1, "Se restauran la recompensa y la compra")
		PartidaGuardada.borrar()
		AjustesJuego.borrar()
	else:
		await _recorrer(juego)
	juego.audio.detener_todo()
	juego.queue_free()
	await _arbol.process_frame
	await _arbol.process_frame
	_comprobar(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == base, "Nodos huérfanos adicionales: 0")
	print("I7 QA · ", "CARGA" if restaurar else "RECORRIDO", " · fallos=", _fallos)
	# El MCP conserva la consola solo mientras el proceso está activo.
	await _arbol.create_timer(4.0).timeout
	_arbol.quit(1 if _fallos else 0)

func _recorrer(juego: Control) -> void:
	juego.menu.abrir("opciones")
	var opciones = juego.menu._contenido.get_child(1)
	opciones.lectura["tamano_texto"].value = AjustesJuego.LECTURA.tamano_texto.maximo
	opciones.movimiento.button_pressed = true
	_comprobar(AjustesJuego.lectura("tamano_texto") == 140 and AjustesJuego.movimiento_reducido(), "Opciones al 140 % y Movimiento reducido")
	await _capturar("00_opciones")

	juego.abrir_inicio()
	juego.menu.botones[0].pressed.emit()
	_comprobar(juego.cinematica.activa, "Inicio abre el Prólogo")
	_avanzar_cinematica(juego)
	_comprobar(not juego.cinematica.activa, "Prólogo recorrido")
	juego.entrar("vestibulo", "entrada")
	await _arbol.process_frame
	_avanzar_cinematica(juego)
	if not juego.dialogo.visible:
		juego._recepcion()
	juego.dialogo.completar()
	_comprobar(juego.sala == "vestibulo" and juego.dialogo.visible and is_equal_approx(juego.dialogo.escala_texto, 1.4), "Vestíbulo y diálogo al 140 %")
	await _capturar("01_dialogo_novela")

	juego._solicitud("objeto_inicial:prudente")
	juego._cerrar()
	juego.inventario()
	await _capturar("02_libro")
	_comprobar(juego.libro.cuerpo.get_rect().end.y <= juego.libro._desplazable.position.y, "Libro separa párrafo y acciones")
	_comprobar(juego.libro.lista.get_children().any(func(n: Node) -> bool: return n is Button and n.text == "Continuar"), "Libro incluye la acción de regreso")
	juego._cerrar()
	juego._aviso("Reglas de la casa", "%s\n\n%s\n\n%s" % [Palos.efecto(Palos.LLAVES), Palos.efecto(Palos.RELOJES), Palos.efecto(Palos.MASCARAS)])
	await _capturar("02b_libro_texto_largo")
	_comprobar(juego.libro.cuerpo.get_visible_line_count() == juego.libro.cuerpo.get_line_count(), "Se ven todas las líneas del Libro con texto largo")
	_comprobar(juego.libro.cuerpo.get_rect().end.y < juego.libro._desplazable.position.y, "El párrafo largo queda por encima del botón")
	juego._cerrar()

	juego.entrar("pasillo_custodio", "vestibulo")
	if not _ganar(juego, "custodio", true):
		return
	await _capturar("04_desglose")
	var panel: Control = juego.mesa.modal.contenido.get_node("CuentaDesglose")
	var acumulado: Control = panel.get_node("AcumuladoMeta")
	for patron in panel.find_children("Patron_*", "Button", false, false):
		_comprobar(patron.get_rect().end.y < acumulado.position.y, "Desglose separa patrón y avance")
	juego.mesa.cerrar_modal()
	juego.mesa.boton_iniciar_pedir.pressed.emit()
	_comprobar(juego.recompensa.visible, "Custodio entrega recompensa")
	juego.recompensa.boton_omitir.pressed.emit()

	juego.entrar("pasillo_recaudador", "pasillo_custodio")
	juego.entrar("tienda", "pasillo_recaudador")
	juego.tienda()
	juego.vitrina.fichas[0].pressed.emit()
	await _capturar("03_vitrina")
	var detalle = juego.vitrina.detalle
	_comprobar(detalle.efecto.get_global_rect().end.y < detalle.boton_comprar.get_global_rect().position.y, "Vitrina separa efecto y compra")
	detalle.boton_comprar.pressed.emit()
	_comprobar(juego.campana.lentes == 1, "Compra aplicada en la vitrina")
	juego._cerrar()

	juego.entrar("pasillo_recaudador", "tienda")
	if not _ganar(juego, "recaudador", false):
		return
	juego.mesa.boton_iniciar_pedir.pressed.emit()
	_comprobar(juego.recompensa.visible, "Recaudador entrega recompensa")
	juego.recompensa.cartas[0].pressed.emit()
	juego.recompensa.boton_confirmar.pressed.emit()
	_comprobar(juego.campana.baraja.size() == 25, "La recompensa entra en la baraja")
	_arbol.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	_comprobar(PartidaGuardada.existe() and PartidaGuardada.cargar().get("sala") == "recaudador", "Cierre guarda la sala del Recaudador")

func _ganar(juego: Control, jefe: String, con_desglose: bool) -> bool:
	juego.entrar(jefe, "pasillo_" + jefe)
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	var mesa: MesaUI = juego.mesa
	if not _comprobar(mesa != null, "Tomar asiento con " + jefe):
		return false
	var controlador: ControladorMesa = mesa.controlador
	# Repartos fijos y meta mínima para recorrer las pantallas de cada etapa.
	controlador.partida.meta = 1
	controlador.partida.mazo.assign([
		FabricaCartas.crear_carta(Palos.MASCARAS, 1),
		FabricaCartas.crear_carta(Palos.VELAS, 2),
		FabricaCartas.crear_carta(Palos.RELOJES, 4),
		FabricaCartas.crear_carta(Palos.RELOJES, 6),
		FabricaCartas.crear_carta(Palos.RELOJES, 7),
	])
	mesa.boton_iniciar_pedir.pressed.emit()
	if con_desglose:
		for i in range(3):
			mesa.boton_iniciar_pedir.pressed.emit()
	mesa.boton_plantarse.pressed.emit()
	if not _comprobar(controlador.proyectar_vista().victoria, "Victoria contra " + jefe):
		return false
	if con_desglose:
		mesa.mostrar_desglose()
	return true

func _avanzar_cinematica(juego: Control) -> void:
	for i in range(100):
		if not juego.cinematica.activa:
			return
		juego.historia.completar()
		if juego.historia.botones.any(func(b: Button) -> bool: return b.is_visible_in_tree()):
			juego.historia.elegir(0)
		else:
			juego.historia.avanzar()

func _pulsar(botones: Array, titulo: String) -> bool:
	for boton: Button in botones:
		if boton.text == titulo:
			boton.pressed.emit()
			return true
	return false

func _capturar(nombre: String) -> void:
	for i in range(8):
		await _arbol.process_frame
	await RenderingServer.frame_post_draw
	var imagen := _arbol.root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURAS))
	_comprobar(imagen.get_size() == Vector2i(1024, 576), "Ventana 1024 × 576 para " + nombre)
	_comprobar(imagen.save_png(CAPTURAS.path_join(nombre + ".png")) == OK, "Captura " + nombre)

func _comprobar(condicion: bool, mensaje: String) -> bool:
	print("I7 QA · ", "OK" if condicion else "FALLO", " · ", mensaje)
	if not condicion:
		_fallos += 1
	return condicion
