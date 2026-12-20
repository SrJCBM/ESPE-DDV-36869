extends SceneTree
## Validación I14-05 con dos procesos reales en puerto TCP 37117 y capturas desde Godot.
## Uso:
##   godot --resolution 1024x576 -s tests/qa_duelo_i14.gd -- host rapida_revancha
##   godot --resolution 1024x576 -s tests/qa_duelo_i14.gd -- cliente rapida_revancha
## Variantes: rapida_revancha | tres_rondas | abandono_invitado (opcional: normal | 1080)

const Ronda := preload("res://duelo/ronda.gd")

var rol := "host"
var escenario_qa := "rapida_revancha"
var juego
var directorio := "res://exportaciones/qa/i14/"

func _init() -> void:
	call_deferred("_ejecutar")

func _foto(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var imagen := root.get_texture().get_image()
	var ruta := "%s%s_%s_%dx%d.png" % [directorio, rol, id, imagen.get_width(), imagen.get_height()]
	if imagen.save_png(ruta) != OK:
		printerr("Fallo al guardar captura: ", ruta)
		_salir(1)

func _verificar_foco(etapa: String) -> bool:
	var foco := root.gui_get_focus_owner()
	if foco == null:
		printerr("FOCO NULO en ", rol, " etapa=", etapa)
		return false
	return true

func _ejecutar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directorio))
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		rol = args[0]
	if args.size() >= 2:
		escenario_qa = args[1]
	if args.has("1080"):
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.size = Vector2i(1920, 1080)
		await process_frame
	AjustesJuego.ruta = "user://qa_duelo_i14_%s_%s.cfg" % [rol, escenario_qa]
	AjustesJuego.guardar_lectura("tamano_texto", 100 if args.has("normal") else 140)

	juego = load("res://casino/casino.tscn").instantiate()
	juego.guardado_activo = false
	root.add_child(juego)
	juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	juego.abrir_inicio()
	await process_frame

	juego.menu.abrir("duelo")
	await process_frame
	var p = juego.menu.especial
	if not _verificar_foco("sala_inicial"):
		_salir(1)
		return

	if escenario_qa == "tres_rondas" and rol == "host":
		p._modo_duelo = Ronda.MODO_TRES_RONDAS
		p._sala("", Ronda.MODO_TRES_RONDAS)
		await process_frame
		if not _verificar_foco("sala_tres_rondas"):
			_salir(1)
			return
		await _foto("sala_tres_rondas")
	elif escenario_qa == "rapida_revancha" and rol == "host":
		await _foto("sala_rapida")

	if rol == "cliente":
		await create_timer(0.35).timeout
		p.ip.text = "127.0.0.1"
	p._conectar(rol == "host")
	await process_frame
	if not _verificar_foco("conectando"):
		_salir(1)
		return

	match escenario_qa:
		"rapida_revancha":
			await _correr_rapida_y_revancha(p)
		"tres_rondas":
			await _correr_tres_rondas(p)
		"abandono_invitado":
			await _correr_abandono_invitado(p)
		_:
			printerr("Escenario desconocido: ", escenario_qa)
			_salir(1)

func _correr_rapida_y_revancha(p) -> void:
	var s = p.sesion
	var limite := Time.get_ticks_msec() + 45000
	var visto := -1
	var fase_revancha := 0
	var foto_vestibulo := false
	var foto_turno := false
	while Time.get_ticks_msec() < limite and is_instance_valid(s) and s.is_inside_tree():
		await process_frame
		if not is_instance_valid(s) or s.datos.is_empty() or int(s.datos.revision) == visto:
			continue
		var d: Dictionary = s.datos
		visto = int(d.revision)
		if not _verificar_foco("rapida_rev=%d_fase=%d" % [visto, fase_revancha]):
			_salir(1)
			return
		if d.fin:
			if fase_revancha == 0:
				print("PARTIDA_1 ", rol, " ganador=", d.ganador, " puntos=", d.puntos, " rival=", d.rival, " manos=", d.manos)
				if int(d.manos) != 10 or int(d.manos_rival) != 10:
					_salir(1)
					return
				if rol == "cliente" and not d.get("revancha", false):
					await _foto("final_antes_revancha")
					s.actuar("revancha")
				elif rol == "host" and d.get("rival_revancha", false) and not d.get("revancha", false):
					await _foto("revancha_propuesta")
					fase_revancha = 1
					s.actuar("revancha")
				elif rol == "cliente" and d.get("revancha", false):
					fase_revancha = 1
			else:
				print("REVANCHA_FIN ", rol, " ganador=", d.ganador, " puntos=", d.puntos, " rival=", d.rival, " manos=", d.manos)
				await _foto("revancha_final")
				await create_timer(0.35).timeout
				_salir(0 if int(d.manos) == 10 and int(d.manos_rival) == 10 else 1)
				return
			continue
		if fase_revancha == 1 and int(d.manos) == 0 and int(d.manos_rival) == 0:
			if int(d.puntos) != 0 or int(d.rival) != 0:
				printerr("Arrastre inválido en revancha")
				_salir(1)
				return
			fase_revancha = 2
		if not d.listo:
			if not foto_vestibulo:
				foto_vestibulo = true
				await _foto("vestibulo")
			s.actuar("listo")
		elif int(d.turno) == s.jugador:
			if not foto_turno and int(d.manos) == 0 and d.cartas.size() == 2:
				foto_turno = true
				await _foto("turno_rapida")
			s.actuar("pedir" if d.pedir and int(d.minimo) < 13 else "plantarse")
	printerr("Timeout en rapida_revancha rol=", rol)
	_salir(1)

func _correr_tres_rondas(p) -> void:
	var s = p.sesion
	var t_inicio := Time.get_ticks_msec()
	var limite := t_inicio + 60000
	var visto := -1
	var manos_totales_vistas := 0
	var t_espera_acum_ms := 0
	var t_ultima_marca := t_inicio
	var fotos_ronda := {}
	var fotos_corte := {}
	while Time.get_ticks_msec() < limite and is_instance_valid(s) and s.is_inside_tree():
		await process_frame
		if not is_instance_valid(s) or s.datos.is_empty() or int(s.datos.revision) == visto:
			continue
		var ahora := Time.get_ticks_msec()
		var d: Dictionary = s.datos
		visto = int(d.revision)
		if int(d.turno) != s.jugador and not d.fin:
			t_espera_acum_ms += ahora - t_ultima_marca
		t_ultima_marca = ahora
		if not _verificar_foco("tres_rondas_rev=%d" % visto):
			_salir(1)
			return
		var num_ronda := int(d.get("ronda", 1))
		var umbral := int(d.get("umbral", 17))
		if d.fin:
			var duracion_ms := Time.get_ticks_msec() - t_inicio
			print("TRES_RONDAS_FIN ", rol, " ganador=", d.ganador, " victorias=", d.get("victorias", -1), "-", d.get("victorias_rival", -1), " ultima=", d.puntos, "-", d.rival, " duracion_ms=", duracion_ms, " espera_ms=", t_espera_acum_ms)
			await _foto("tres_rondas_final")
			await create_timer(0.35).timeout
			var ok := int(d.get("total_rondas", 0)) == 3 and num_ronda == 3 and umbral == 25 and int(d.manos) == 10 and int(d.manos_rival) == 10
			_salir(0 if ok else 1)
			return
		if not d.listo:
			if num_ronda > 1 and not fotos_corte.has(num_ronda):
				fotos_corte[num_ronda] = true
				await _foto("corte_ronda%d_%d" % [num_ronda, umbral])
			s.actuar("listo")
		elif int(d.turno) == s.jugador:
			if not fotos_ronda.has(num_ronda) and int(d.manos) == 0 and d.cartas.size() == 2:
				fotos_ronda[num_ronda] = true
				await _foto("ronda%d_umbral%d" % [num_ronda, umbral])
			var margen_seguro := umbral - 4
			if d.pedir and int(d.minimo) < margen_seguro:
				s.actuar("pedir")
			else:
				manos_totales_vistas += 1
				s.actuar("plantarse")
	printerr("Timeout en tres_rondas rol=", rol, " manos_propias=", manos_totales_vistas)
	_salir(1)

func _correr_abandono_invitado(p) -> void:
	var s = p.sesion
	var limite := Time.get_ticks_msec() + 25000
	var visto := -1
	while Time.get_ticks_msec() < limite and is_instance_valid(s) and s.is_inside_tree():
		await process_frame
		if not is_instance_valid(s) or s.datos.is_empty() or int(s.datos.revision) == visto:
			continue
		var d: Dictionary = s.datos
		visto = int(d.revision)
		if not _verificar_foco("abandono_rev=%d" % visto):
			_salir(1)
			return
		if d.fin:
			print("ABANDONO_FIN ", rol, " abandono=", d.abandono, " ganador=", d.ganador)
			await _foto("victoria_abandono")
			await create_timer(0.30).timeout
			_salir(0 if d.abandono and int(d.ganador) == 0 else 1)
			return
		if not d.listo:
			s.actuar("listo")
		elif rol == "cliente" and int(d.turno) != -1:
			p.atras()
			await process_frame
			if not _verificar_foco("confirmar_abandono"):
				_salir(1)
				return
			await _foto("confirmar_abandono")
			p._abandonar()
			await create_timer(0.20).timeout
			_salir(0)
			return
	printerr("Timeout en abandono_invitado rol=", rol)
	_salir(1)

func _salir(codigo: int) -> void:
	if is_instance_valid(juego):
		juego.queue_free()
	AjustesJuego.borrar()
	quit(codigo)
