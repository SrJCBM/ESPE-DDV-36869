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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directorio))
	var args := OS.get_cmdline_user_args()
	rol = args[0] if args.size() else "practica"
	salida = args.has("salida")
	AjustesJuego.ruta = "user://qa_i13_" + rol + ".cfg"
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	juego = load("res://casino/casino.tscn").instantiate()
	juego.guardado_activo = false
	root.add_child(juego)
	juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	juego.abrir_inicio()
	await process_frame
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
