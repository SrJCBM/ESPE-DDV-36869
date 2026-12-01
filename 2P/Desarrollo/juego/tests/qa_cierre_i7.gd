extends SceneTree
## Cierre de I7 (1 dic 2026): capturas de la primera Máscara, las Máscaras con Lente, el modo de los
## objetos en la oferta, la vitrina y el inventario, la activación de reliquias, la derrota por
## campanadas, la baraja compacta y el foco al volver a la pausa.
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_cierre_i7.gd
## La ventana queda fuera de la pantalla: no se ve mientras se usa el equipo.
const DESTINO := "res://exportaciones/qa/i7_cierre"

func _init() -> void:
	call_deferred("_r")

func _juego() -> Control:
	var j: Control = load("res://casino/casino.tscn").instantiate()
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(j)
	j.guardado_activo = false
	await process_frame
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
	j.mesa.comentarios = false

func _mazo(j: Control, cartas: Array) -> void:
	var m: ControladorMesa = j.mesa.controlador
	m.partida.mazo.clear()
	for d in cartas:
		m.partida.mazo.append(FabricaCartas.crear_carta(d[0], d[1]))

func _foto(nombre: String) -> void:
	for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	var imagen := root.get_texture().get_image()
	imagen.save_png("%s/%s_%dx%d.png" % [DESTINO, nombre, imagen.get_width(), imagen.get_height()])

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_cierre_i7.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)

	# 1. Primera Máscara: consejo junto al total posible.
	var j := await _juego()
	j._entregar()
	j._cerrar()
	AjustesJuego.marcar_consejo("umbral")
	_mesa(j, "custodio")
	_mazo(j, [["velas", 3], ["mascaras", 6], ["velas", 4]])
	j.mesa.boton_iniciar_pedir.pressed.emit()
	await _foto("01_primera_mascara")
	await _quitar(j)

	# 2. Dos Máscaras con una Lente en el bolsillo, y después de usarla.
	j = await _juego()
	j._entregar()
	j._cerrar()
	AjustesJuego.marcar_consejo("mascara")
	AjustesJuego.marcar_consejo("pedir")
	j.campana.lentes = 1
	_mesa(j, "custodio")
	_mazo(j, [["mascaras", 2], ["mascaras", 7]])
	j.mesa.boton_iniciar_pedir.pressed.emit()
	await _foto("02_dos_mascaras_con_lente")
	j.mesa.boton_lente.pressed.emit()
	await _foto("03_tras_la_lente")
	await _quitar(j)

	# 3. Corona, Sello y Moneda actúan en la mano: el resultado y el sonido lo señalan.
	j = await _juego()
	j._entregar()
	j._cerrar()
	AjustesJuego.guardar_consejos(false)
	j.campana.amuletos.assign(["corona", "prudente", "moneda"])
	_mesa(j, "custodio")
	_mazo(j, [["velas", 4], ["mascaras", 3]])
	j.mesa.boton_iniciar_pedir.pressed.emit()
	j.mesa.boton_plantarse.pressed.emit()
	await _foto("04_corona_y_sello_actuan")
	_mazo(j, [["velas", 9], ["relojes", 9]])
	j.mesa.boton_iniciar_pedir.pressed.emit()
	j.mesa.boton_plantarse.pressed.emit()
	await _foto("05_moneda_actua")
	# 4. El inventario de la pausa dice si cada objeto es automático o se usa.
	j.campana.lentes = 1
	j.pausar()
	j.menu.botones[1].grab_focus()
	j.menu.botones[1].pressed.emit()
	await _foto("06_inventario_modo")
	j.menu.botones[-1].pressed.emit()
	await _foto("07_pausa_foco_en_inventario")
	await _quitar(j)

	# 5. Derrota por campanadas.
	j = await _juego()
	j._entregar()
	j._cerrar()
	AjustesJuego.guardar_consejos(false)
	_mesa(j, "custodio")
	j.mesa.controlador.partida.campanadas = 1
	_mazo(j, [["velas", 2], ["velas", 3]])
	j.mesa.boton_iniciar_pedir.pressed.emit()
	j.mesa.boton_plantarse.pressed.emit()
	await _foto("08_derrota_por_campanadas")
	await _quitar(j)

	# 6. Vitrina con la Corona elegida.
	j = await _juego()
	j._entregar()
	j._cerrar()
	j.campana.superadas = 1
	j.campana.saldo = 40
	j.entrar("tienda")
	j.tienda()
	await process_frame
	j.vitrina._elegir("corona")
	await _foto("09_vitrina_corona")
	j.vitrina._elegir("lente")
	await _foto("10_vitrina_lente")
	await _quitar(j)

	# 7. Baraja compacta (I7-04) durante una mano: Máscara oculta y Relojes con su valor efectivo.
	j = await _juego()
	j._entregar()
	j._cerrar()
	AjustesJuego.guardar_consejos(false)
	_mesa(j, "custodio")
	_mazo(j, [["relojes", 4], ["mascaras", 6]])
	j.mesa.boton_iniciar_pedir.pressed.emit()
	j.ver_baraja()
	await _foto("11_baraja_compacta")
	# Al enfocar un Reloj y una Máscara, el panel de detalle da el texto completo.
	for buscado in ["Relojes", "Máscaras"]:
		var cartas: Array = j.vista_baraja.find_children("*", "BaseButton", true, false).filter(
			func(n: Node) -> bool: return n.is_visible_in_tree() and str(n.tooltip_text).contains(buscado))
		if cartas.size() > 3:
			cartas[3].grab_focus()
			await _foto("11_baraja_detalle_%s" % buscado.to_lower())
	await _quitar(j)

	# 8. Oferta inicial con texto normal y al 140 %.
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		j = await _juego()
		j._configurar_lectura()
		j.campana.historia = {"vio_vestibulo": "si", "tono": "cortes"}
		j._recepcion()
		for paso in [["elegir", 0], ["avanzar"], ["elegir", 2], ["avanzar"]]:
			j.dialogo.completar()
			if paso[0] == "elegir": j.dialogo.elegir(paso[1])
			else: j.dialogo.avanzar()
		j.dialogo.completar()
		await _foto("12_oferta_inicial_%s" % tamano)
		await _quitar(j)

	AjustesJuego.borrar()
	quit()
