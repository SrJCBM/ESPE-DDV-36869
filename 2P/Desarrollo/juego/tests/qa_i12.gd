extends SceneTree
## Ejecutar con --resolution 1024x576 --script res://tests/qa_i12.gd
const DESTINO := "res://exportaciones/qa/i12/"

func _init() -> void:
	call_deferred("_recorrer")

func _foto(nombre: String) -> void:
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var imagen := root.get_texture().get_image()
	if imagen.save_png(DESTINO + nombre + ".png") != OK:
		push_error(nombre)
		quit(1)

func _recorrer() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	AjustesJuego.ruta = "user://ajustes_qa_i12.cfg"
	AjustesJuego.guardar_movimiento_reducido(true)
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	for sala in ["tienda", "custodio"]:
		var juego: Control = load("res://casino/casino.tscn").instantiate()
		juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		juego.guardado_activo = false
		root.add_child(juego)
		await process_frame
		juego._configurar_lectura()
		juego._entregar()
		juego._cerrar()
		juego.entrar(sala)
		if sala == "tienda":
			juego.campana.saldo = 10
			juego.tienda()
			for ficha in juego.vitrina.fichas:
				if ficha.id == "lente":
					ficha.pressed.emit()
			await _foto("compra")
		else:
			juego.campana.historia["decision.m1"] = "rechazar"
			juego._presentar_jefe()
			juego._solicitud("tomar_asiento")
			var mesa = juego.mesa
			mesa.establecer_movimiento_reducido(true)
			mesa.modal.hide()
			mesa.controlador.partida.mazo.clear()
			for valor in [6, 7, 3, 5]:
				mesa.controlador.partida.mazo.append(FabricaCartas.crear_carta("velas", valor))
			mesa.boton_iniciar_pedir.pressed.emit()
			await _foto("decision")
			mesa.boton_plantarse.pressed.emit()
			await _foto("ritmo")
		juego.queue_free()
		await process_frame
	var palos := [Palos.VELAS, Palos.LLAVES, Palos.RELOJES, Palos.MASCARAS]
	for i in range(4):
		for compacta in [true, false]:
			var carta = load("res://cartas/carta.tscn").instantiate()
			root.add_child(carta)
			carta.custom_minimum_size = Vector2.ZERO
			carta.size = Vector2(88, 128) if compacta else Vector2(210, 300)
			carta.position = Vector2(100 + i * 290, 100 if compacta else 300)
			carta.establecer_movimiento_reducido(true)
			carta.presentar({"palo": palos[i], "valor": 10, "oculta": i == 3})
			if i == 1:
				carta.establecer_devolucion_disponible(true)
				carta.establecer_seleccionada(true)
	await _foto("cartas")
	AjustesJuego.borrar()
	quit()
