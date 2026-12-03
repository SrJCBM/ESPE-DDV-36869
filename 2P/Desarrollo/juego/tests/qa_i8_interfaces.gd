extends SceneTree
## Capturas de la auditoría visual de interfaces de I8 (UI-01 a UI-07, Opción A) al 100 % y al
## 140 % del tamaño de texto: Vitrina con el consejo, con una pieza y con el selector; Opciones
## y Sonido; cierre del final A y pertenencias; baraja y recompensa; firma con nombre guardado;
## modal y tablero de la mesa; barra de lectura, historial y Plano. Sin ventana visible:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i8_interfaces.gd
const DESTINO := "res://exportaciones/qa/i8_interfaces"

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _juego(entregar := true) -> Control:
	var j: Control = load("res://casino/casino.tscn").instantiate()
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(j)
	j.guardado_activo = false
	await process_frame
	j._configurar_lectura()
	if entregar:
		j._entregar()
		j._cerrar()
	return j

func _quitar(j: Control) -> void:
	j.queue_free()
	await process_frame

func _mesa(j: Control, jefe: String) -> void:
	j.campana.superadas = CampanaCasino.MESAS.find(jefe)
	j.entrar(jefe)
	j._presentar_jefe()
	j._solicitud("tomar_asiento")
	j.mesa.establecer_movimiento_reducido(true)
	j.mesa.set("comentarios", false)

func _mazo(j: Control, cartas: Array) -> void:
	var m: ControladorMesa = j.mesa.controlador
	m.partida.mazo.clear()
	for d in cartas:
		m.partida.mazo.append(FabricaCartas.crear_carta(d[0], d[1]))

func _hasta_opciones(d) -> void:
	for _i in range(30):
		if not d.botones.is_empty() or not d.visible: return
		d.completar()
		d.avanzar()

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_i8_interfaces.cfg"
	for tamano in [100, 140]:
		AjustesJuego.borrar()
		AjustesJuego.guardar_movimiento_reducido(true)
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var t := "_%s" % tamano
		# UI-01: Vitrina recién abierta, con una pieza y con el selector de cartas.
		var j := await _juego()
		j.campana.saldo = 25
		j.entrar("tienda")
		j.tienda()
		await _foto("01_vitrina_consejo" + t)
		j.vitrina._elegir("corona")
		await _foto("02_vitrina_pieza" + t)
		j.vitrina._elegir("subir")
		await _foto("03_vitrina_selector" + t)
		await _quitar(j)
		# UI-03: Opciones desde la pausa y Sonido (V).
		j = await _juego()
		j.entrar("vestibulo")
		j.menu.abrir("pausa")
		j.menu.abrir("opciones")
		await _foto("04_menu_opciones" + t)
		j.menu.hide()
		j._sonido()
		await _foto("05_libro_sonido" + t)
		await _quitar(j)
		# UI-02: cierre del final A y pertenencias en exploración.
		j = await _juego()
		j.campana.superadas = 4
		j.campana.gastadas = 42
		j.campana.historia.merge({"decision.m4": "propias", "ignacio.destino": "liberado"}, true)
		j._mostrar_cierre("a")
		await _foto("06_libro_cierre_a" + t)
		await _quitar(j)
		j = await _juego()
		j.campana.lentes = 2
		j.campana.amuletos.assign(["corona"])
		j.entrar("vestibulo")
		j.inventario()
		await _foto("07_libro_pertenencias" + t)
		# UI-06: baraja con una carta enfocada.
		j._cerrar()
		j.ver_baraja()
		if not j.vista_baraja.cartas.is_empty():
			j.vista_baraja.cartas[0].grab_focus()
		await _foto("08_vista_baraja" + t)
		await _quitar(j)
		# UI-06: recompensa tras ganar la primera mano.
		j = await _juego()
		_mesa(j, "custodio")
		j.mesa.controlador.partida.meta = 1
		_mazo(j, [["llaves", 7], ["velas", 10]])
		j.mesa.boton_iniciar_pedir.pressed.emit()
		j.mesa.boton_plantarse.pressed.emit()
		j.mesa.boton_iniciar_pedir.pressed.emit()
		await _foto("09_recompensa" + t)
		await _quitar(j)
		# UI-07: firma con nombre guardado.
		j = await _juego(false)
		j.firma.abrir(true, {"nombre": "Lía", "apellido": "Soto"})
		j.firma.boton_firmar.grab_focus()
		await _foto("10_firma_guardada" + t)
		await _quitar(j)
		# UI-07: tablero con la Lente y modal de objetos de la mesa.
		j = await _juego()
		j.campana.lentes = 1
		j.campana.saldo = 33
		_mesa(j, "recaudador")
		_mazo(j, [["llaves", 4], ["mascaras", 6], ["velas", 2], ["relojes", 3]])
		j.mesa.boton_iniciar_pedir.pressed.emit()
		await _foto("11_mesa_partida" + t)
		j.mesa._ver_objetos()
		await _foto("12_mesa_modal_objetos" + t)
		await _quitar(j)
		# UI-04: barra de lectura e historial.
		j = await _juego()
		j.entrar("vestibulo")
		j._recepcion()
		j.dialogo.completar()
		j.dialogo.avanzar()
		j.dialogo.completar()
		await _foto("13_dialogo_barra" + t)
		j.dialogo.abrir_historial()
		await _foto("14_dialogo_historial" + t)
		await _quitar(j)
		# UI-05: Plano ampliado.
		j = await _juego()
		j.entrar("vestibulo")
		j._alternar_mapa()
		await _foto("15_plano_ampliado" + t)
		await _quitar(j)
	AjustesJuego.borrar()
	quit()
