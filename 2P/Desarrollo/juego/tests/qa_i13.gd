extends SceneTree
## Ejecutar dos procesos con -- host y -- cliente. La variante -- host salida
## permite verificar que el abandono conceda la victoria al invitado.
var rol := ""
var juego
var salida := false
var directorio := "res://exportaciones/qa/i13/"

func _init() -> void:
	call_deferred("_probar")

func _foto(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var imagen := root.get_texture().get_image()
	var ruta := directorio + rol + "_" + id + "_" + str(imagen.get_width()) + ".png"
	if imagen.save_png(ruta) != OK:
		quit(1)

func _probar() -> void:
	if OS.get_cmdline_user_args().has("i14"):
		directorio = "res://exportaciones/qa/i14/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directorio))
	var args := OS.get_cmdline_user_args()
	if args.has("exacta"):
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.size = Vector2i(1920, 1080) if args.has("1080") else Vector2i(1366, 768)
		await process_frame
	rol = args[0] if args.size() else "practica"
	salida = args.has("salida")
	AjustesJuego.ruta = "user://qa_i13_" + rol + ".cfg"
	AjustesJuego.guardar_lectura("tamano_texto", 100 if args.has("normal") else 140)
	for mando in Input.get_connected_joypads():
		print("Mando detectado por Godot: ", Input.get_joy_name(mando))
	juego = load("res://casino/casino.tscn").instantiate()
	juego.guardado_activo = false
	root.add_child(juego)
	juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	juego.abrir_inicio()
	await process_frame
	if rol == "mando":
		await _boton(JOY_BUTTON_DPAD_DOWN)
		await _boton(JOY_BUTTON_A)
		print("Mando simulado: ", juego.menu.pantalla)
		if juego.menu.pantalla != "practica":
			_cerrar(1)
			return
		await _boton(JOY_BUTTON_A)
		var avance: int = juego.menu.especial.paso
		await _boton(JOY_BUTTON_B)
		print("Paso ", avance, " y regreso a ", juego.menu.pantalla)
		_cerrar(0 if avance == 1 and juego.menu.pantalla == "inicio" else 1)
		return
	if rol == "campana":
		juego._reanudar()
		juego._entregar()
		juego._cerrar()
		juego.entrar("custodio")
		juego.campana.historia["decision.m1"] = "rechazar"
		juego._presentar_jefe()
		juego._solicitud("tomar_asiento")
		var mesa = juego.mesa
		mesa.modal.hide()
		mesa.controlador.partida.mazo.clear()
		for valor in [2, 3, 4, 8]:
			mesa.controlador.partida.mazo.append(FabricaCartas.crear_carta("velas", valor))
		mesa.boton_iniciar_pedir.pressed.emit()
		await create_timer(0.5).timeout
		mesa.boton_iniciar_pedir.pressed.emit()
		await create_timer(0.5).timeout
		mesa.boton_iniciar_pedir.pressed.emit()
		await create_timer(0.5).timeout
		await _foto("mano")
		mesa.boton_plantarse.pressed.emit()
		await create_timer(1.3).timeout
		await _foto("puntos")
		mesa.boton_iniciar_pedir.pressed.emit()
		await create_timer(1.3).timeout
		for i in 120:
			if juego.recompensa.visible and not juego.recompensa.cartas[-1]._vista.oculta:
				break
			await process_frame
		await create_timer(0.45).timeout
		await _foto("premio")
		if not juego.recompensa.visible or juego.recompensa.cartas[-1]._vista.oculta:
			printerr("No se revelaron las cartas de recompensa")
			_cerrar(1)
			return
		var saldo: int = juego.campana.saldo
		juego.recompensa.boton_fichas.pressed.emit()
		if juego.campana.saldo != saldo + 3:
			printerr("Saldo incorrecto")
			_cerrar(1)
			return
		juego._cerrar()
		juego.menu.abrir("pausa")
		juego.menu.abrir("inventario")
		await _foto("inventario")
		if args.has("libro"):
			juego.campana.amuletos.assign(["corona", "prudente", "moneda"])
			juego.campana.lentes = 1
			juego.menu.abrir("inventario")
			for i in 6: await process_frame
			await _foto("libro_lleno")
			_cerrar(0)
			return
		juego._reanudar()
		juego.entrar("tienda")
		juego.tienda()
		await process_frame
		for ficha in juego.vitrina.fichas:
			if ficha.id == "lente":
				ficha.pressed.emit()
		juego.vitrina.detalle.boton_comprar.pressed.emit()
		await create_timer(0.55).timeout
		await _foto("compra")
		_cerrar(0)
		return
	if rol == "practica":
		await _foto("portada")
		juego.menu.abrir("practica")
		for i in [0, 1, 2, 1, 3]:
			juego.menu.especial._ensayar(i)
			await _foto("paso%d" % i)
		juego.menu.especial.atras()
		juego.menu.abrir("duelo")
		await _foto("sala")
		_cerrar(0)
		return
	juego.menu.abrir("duelo")
	var p = juego.menu.especial
	p.ip.text = "127.0.0.1"
	p._conectar(rol == "host")
	var s = p.sesion
	var limite := Time.get_ticks_msec() + 30000
	var visto := -1
	while Time.get_ticks_msec() < limite and is_instance_valid(s) and s.is_inside_tree():
		await process_frame
		if not is_instance_valid(s) or s.datos.is_empty() or s.datos.revision == visto:
			continue
		var d: Dictionary = s.datos
		visto = int(d.revision)
		if d.fin:
			print("FIN ", rol, " ganador=", d.ganador, " local=", d.puntos, " rival=", d.rival, " manos=", d.manos)
			await _foto("final")
			await create_timer(0.35).timeout
			_cerrar(0 if (salida and d.abandono and d.ganador == 1) or (not salida and d.manos == 10 and d.manos_rival == 10) else 1)
			return
		if not d.listo:
			s.actuar("listo")
		elif d.turno == s.jugador:
			if salida and rol == "host":
				p._abandonar()
				_cerrar(0)
				return
			if d.manos == 0 and d.cartas.size() == 2:
				await _foto("turno")
			s.actuar("pedir" if d.pedir and d.minimo < 13 else "plantarse")
	printerr("Sin resultado ", rol)
	_cerrar(1)

func _cerrar(codigo: int) -> void:
	juego.queue_free()
	AjustesJuego.borrar()
	quit(codigo)

func _boton(indice: JoyButton) -> void:
	for presionado in [true, false]:
		var evento := InputEventJoypadButton.new()
		evento.button_index = indice
		evento.pressed = presionado
		Input.parse_input_event(evento)
		for i in 4: await process_frame
