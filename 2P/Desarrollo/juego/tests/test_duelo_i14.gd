extends GutTest
## I14-05: Duelo LAN íntegro — estabilidad TCP, foco, atajos, revancha y tres rondas (17, 21, 25).

const Ronda := preload("res://duelo/ronda.gd")
const Sesion := preload("res://duelo/sesion.gd")
const PanelDuelo := preload("res://duelo/panel.gd")

var _ruta_ajustes_previa := ""

func before_each() -> void:
	_ruta_ajustes_previa = AjustesJuego.ruta
	AjustesJuego.ruta = "user://test_duelo_i14.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	for i in 4:
		await get_tree().process_frame
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_ajustes_previa

func _conectar_par(modo := Ronda.MODO_RAPIDA) -> Array[Sesion]:
	var host := Sesion.new()
	var cliente := Sesion.new()
	add_child_autofree(host)
	add_child_autofree(cliente)
	assert_eq(host.crear(0, modo), OK)
	assert_eq(cliente.unirse("127.0.0.1", host.servidor.get_local_port()), OK)
	for i in 90:
		await get_tree().process_frame
		if not cliente.datos.is_empty() and not host.datos.is_empty():
			break
	assert_false(host.datos.is_empty())
	assert_false(cliente.datos.is_empty())
	return [host, cliente]

func _montar_panel(tamano := Vector2(1440, 810)) -> PanelDuelo:
	var marco := Control.new()
	marco.size = tamano
	add_child_autofree(marco)
	var contenedor := Control.new()
	contenedor.position = Vector2(120, 80)
	contenedor.size = Vector2(1200, 650)
	marco.add_child(contenedor)
	var panel := PanelDuelo.new()
	contenedor.add_child(panel)
	panel.preparar("duelo", null)
	return panel

func _conectar_paneles(p_host: PanelDuelo, p_cliente: PanelDuelo, modo := Ronda.MODO_RAPIDA) -> void:
	p_host._modo_duelo = modo
	p_host._soltar_sesion(false)
	p_host.sesion = Sesion.new()
	p_host.add_child(p_host.sesion)
	p_host.sesion.actualizada.connect(p_host._refrescar)
	p_host.sesion.cerrada.connect(p_host._sala)
	p_host.sesion.rival_salio_final.connect(p_host._al_salir_rival_en_final)
	assert_eq(p_host.sesion.crear(0, modo), OK)
	var puerto := p_host.sesion.servidor.get_local_port()

	p_cliente._ultima_ip = "127.0.0.1"
	p_cliente.ip.text = "127.0.0.1"
	p_cliente._soltar_sesion(false)
	p_cliente.sesion = Sesion.new()
	p_cliente.add_child(p_cliente.sesion)
	p_cliente.sesion.actualizada.connect(p_cliente._refrescar)
	p_cliente.sesion.cerrada.connect(p_cliente._sala)
	p_cliente.sesion.rival_salio_final.connect(p_cliente._al_salir_rival_en_final)
	assert_eq(p_cliente.sesion.unirse("127.0.0.1", puerto), OK)

	for i in 90:
		await get_tree().process_frame
		if not p_host.sesion.datos.is_empty() and not p_cliente.sesion.datos.is_empty():
			break

func test_rafaga_tcp_100_lineas_repetidas_publica_como_maximo_una_vez() -> void:
	var par := await _conectar_par()
	var host := par[0]
	var cliente := par[1]
	var base_host := host.publicaciones
	var linea := "{\"accion\":\"listo\",\"revision\":0}\n"
	var rafaga := linea.repeat(100).to_utf8_buffer()
	assert_lt(rafaga.size(), Sesion.MAX_BUFFER_BYTES)
	assert_eq(cliente.par.put_data(rafaga), OK)
	for i in 30:
		await get_tree().process_frame
	assert_true(host.ronda.listos[1], "La primera intención válida se procesó")
	assert_eq(host._bytes.size(), 0, "Toda la cola se drenó por lotes")
	assert_lte(host.publicaciones - base_host, 1, "100 líneas repetidas generan <= 1 publicación")

func test_vista_valida_rechaza_fuera_de_rango_nan_y_datos_privados() -> void:
	var s := Sesion.new()
	var r := Ronda.new()
	add_child_autofree(s)
	add_child_autofree(r)
	r.actuar(0, "listo")
	r.actuar(1, "listo")
	var base := r.vista(1)
	assert_true(s._vista_valida(base.duplicate(true)))

	var manos_invalidas := base.duplicate(true)
	manos_invalidas.manos = 999
	assert_false(s._vista_valida(manos_invalidas), "manos=999 debe rechazarse")

	var con_nan := base.duplicate(true)
	con_nan.puntos = NAN
	assert_false(s._vista_valida(con_nan), "NaN debe rechazarse")

	var con_inf := base.duplicate(true)
	con_inf.rival = INF
	assert_false(s._vista_valida(con_inf), "INF debe rechazarse")

	var turno_invalido := base.duplicate(true)
	turno_invalido.turno = 4
	assert_false(s._vista_valida(turno_invalido), "turno fuera de [-1,1] debe rechazarse")

	var umbral_invalido := base.duplicate(true)
	umbral_invalido.umbral = 19
	assert_false(s._vista_valida(umbral_invalido), "umbral arbitrario debe rechazarse")

	var intervalo_invertido := base.duplicate(true)
	intervalo_invertido.minimo = 15
	intervalo_invertido.maximo = 10
	assert_false(s._vista_valida(intervalo_invertido), "maximo < minimo debe rechazarse")

	var mascara_filtrada := base.duplicate(true)
	mascara_filtrada.cartas = [{"palo": Palos.MASCARAS, "oculta": true, "valor": 7, "valor_efectivo": 7}]
	assert_false(s._vista_valida(mascara_filtrada), "Carta oculta con valor filtrado debe rechazarse")

	var id_filtrado := base.duplicate(true)
	id_filtrado.cartas = [{"palo": Palos.VELAS, "oculta": false, "valor": 5, "valor_efectivo": 5, "id": "velas_05"}]
	assert_false(s._vista_valida(id_filtrado), "Identificador privado en carta debe rechazarse")

func test_latido_mantiene_sesion_y_silencio_dispara_cierre_controlado() -> void:
	var par := await _conectar_par()
	var host := par[0]
	var cliente := par[1]
	host.actuar("listo")
	cliente.actuar("listo")
	for i in 30:
		await get_tree().process_frame
		if cliente.datos.get("turno", -1) == 0:
			break

	host.intervalo_latido = 0.06
	cliente.intervalo_latido = 0.06
	host.limite_silencio = 0.22
	cliente.limite_silencio = 0.22
	var pub_previas := cliente.publicaciones
	await get_tree().create_timer(0.30).timeout
	assert_true(host.conectada(), "El latido conserva viva la conexión en espera")
	assert_true(cliente.conectada())
	assert_eq(cliente.publicaciones, pub_previas, "Los latidos no disparan reconstrucciones de UI")

	watch_signals(host)
	cliente.set_process(false)
	cliente.intervalo_latido = 99.0
	await get_tree().create_timer(0.30).timeout
	assert_signal_emitted(host, "cerrada")
	assert_false(host.conectada())
	assert_false(host.ronda.fin, "Desconexión silenciosa cierra sin adjudicar ganador")
	assert_eq(host.ronda.ganador, -1)

func test_tres_rondas_17_21_25_reinicia_mazos_y_puntua_por_victorias_de_ronda() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	assert_true(r.configurar_modo(Ronda.MODO_TRES_RONDAS))
	assert_eq(r.umbrales, [17, 21, 25])
	assert_eq(r.total_rondas, 3)

	# Ronda 1 (umbral 17): gana jugador 0.
	r.actuar(0, "listo")
	r.actuar(1, "listo")
	assert_eq(r.umbral_actual(), 17)
	assert_eq(r.mesas[0].partida.umbral, 17)
	assert_eq(r.turno, 0)
	for m in 20:
		var j := r.turno
		if j == 1:
			# Forzamos quiebra del jugador 1 en ronda 1 para que gane jugador 0 con pocos puntos.
			while r.mesas[1].obtener_vista().acciones.pedir:
				r.actuar(1, "pedir")
		assert_true(r.actuar(j, "plantarse"))
	assert_false(r.fin, "Tras ronda 1 aún quedan 2 rondas")
	assert_eq(r.ronda_actual, 2)
	assert_eq(r.turno, -1)
	assert_eq(r.victorias, [1, 0])
	assert_eq(r.umbral_actual(), 21)
	assert_eq(r.mesas[0].partida.disponibles(), 24, "Mazo reiniciado a 24 cartas en ronda 2")
	assert_eq(r.mesas[1].partida.disponibles(), 24)
	assert_eq(r.mesas[0].partida.puntos, 0)
	assert_eq(r.mesas[0].partida.manos_resueltas, 0)

	# Ronda 2 (umbral 21): también gana jugador 0 (abre jugador 1).
	assert_true(r.actuar(0, "listo"))
	assert_true(r.actuar(1, "listo"))
	assert_eq(r.turno, 1, "El invitado abre la segunda ronda")
	assert_eq(r.mesas[1].partida.umbral, 21)
	for m in 20:
		var j := r.turno
		if j == 1:
			while r.mesas[1].obtener_vista().acciones.pedir:
				r.actuar(1, "pedir")
		assert_true(r.actuar(j, "plantarse"))
	assert_false(r.fin)
	assert_eq(r.ronda_actual, 3)
	assert_eq(r.victorias, [2, 0])
	assert_eq(r.umbral_actual(), 25)
	assert_eq(r.mesas[0].partida.disponibles(), 24, "Mazo reiniciado en ronda 3")

	# Ronda 3 (umbral 25): jugador 0 quiebra todo (0 pts) y jugador 1 suma mucho en umbral 25.
	assert_true(r.actuar(0, "listo"))
	assert_true(r.actuar(1, "listo"))
	assert_eq(r.turno, 0)
	assert_eq(r.mesas[0].partida.umbral, 25)
	for m in 20:
		var j := r.turno
		if j == 0:
			while r.mesas[0].obtener_vista().acciones.pedir:
				r.actuar(0, "pedir")
		assert_true(r.actuar(j, "plantarse"))
	assert_true(r.fin)
	assert_eq(r.victorias, [2, 1])
	assert_gt(r.mesas[1].partida.puntos, r.mesas[0].partida.puntos, "Jugador 1 dominó la ronda de umbral 25")
	assert_eq(r.ganador, 0, "Gana jugador 0 por 2 rondas a 1: el umbral 25 no pesa más")

func test_empate_de_ronda_no_suma_victoria_y_permite_empate_general() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	r.configurar_modo(Ronda.MODO_TRES_RONDAS)
	for num_ronda in [1, 2, 3]:
		r.actuar(0, "listo")
		r.actuar(1, "listo")
		for m in 20:
			var j := r.turno
			# Ambos quiebran todas sus manos -> 0 a 0 en cada ronda.
			while r.mesas[j].obtener_vista().acciones.pedir:
				r.actuar(j, "pedir")
			r.actuar(j, "plantarse")
	assert_true(r.fin)
	assert_eq(r.victorias, [0, 0], "Empates de ronda no otorgan victorias")
	assert_eq(r.ganador, -1, "Se permite empate general")

func test_revancha_por_acuerdo_mutuo_sin_arrastrar_puntos_ni_manos() -> void:
	var par := await _conectar_par()
	var host := par[0]
	var cliente := par[1]
	host.actuar("listo")
	cliente.actuar("listo")
	for i in 60:
		await get_tree().process_frame
		if host.datos.get("turno", -1) == 0:
			break
	for paso in 20:
		var turno_actual := int(host.datos.turno)
		if turno_actual == 0:
			host.actuar("plantarse")
		else:
			cliente.actuar("plantarse")
		for i in 60:
			await get_tree().process_frame
			if host.datos.fin == cliente.datos.fin and (host.datos.fin or int(cliente.datos.turno) != turno_actual):
				break
	assert_true(host.datos.fin)
	assert_true(cliente.datos.fin)
	assert_eq(cliente.datos.manos, 10)

	cliente.actuar("revancha")
	for i in 60:
		await get_tree().process_frame
		if host.datos.get("rival_revancha", false):
			break
	assert_true(host.datos.fin, "Un solo voto aún no reinicia el duelo")
	assert_true(host.datos.rival_revancha)
	assert_true(cliente.datos.revancha)

	host.actuar("revancha")
	for i in 60:
		await get_tree().process_frame
		if not cliente.datos.get("fin", true) and cliente.datos.get("turno", -1) == 1:
			break
	assert_false(host.datos.fin)
	assert_eq(host.datos.turno, 1, "En la revancha abre el invitado")
	assert_false(cliente.datos.fin)
	assert_eq(host.datos.puntos, 0)
	assert_eq(host.datos.rival, 0)
	assert_eq(host.datos.manos, 0)
	assert_eq(host.datos.manos_rival, 0)
	assert_eq(cliente.datos.puntos, 0)
	assert_eq(cliente.datos.manos, 0)
	assert_eq(host.datos.cartas.size(), 0)
	assert_eq(cliente.datos.cartas.size(), 2)

func test_abandono_del_invitado_entrega_victoria_al_anfitrion_y_conserva_ip_antes_de_empezar() -> void:
	var p_host := _montar_panel()
	var p_cliente := _montar_panel()
	await _conectar_paneles(p_host, p_cliente)
	p_host._refrescar(p_host.sesion.datos)
	p_cliente._refrescar(p_cliente.sesion.datos)

	# Salida antes de que ambos estén listos: Esc/atras vuelve a _sala conservando la IP, sin victoria.
	p_host.sesion.actuar("listo")
	for i in 30:
		await get_tree().process_frame
		if p_cliente.sesion.datos.get("rival_listo", false):
			break
	p_cliente.atras()
	assert_eq(p_cliente.escenario.escena, "sala", "Esc en vestíbulo vuelve a _sala, no al inicio")
	assert_eq(p_cliente.ip.text, "127.0.0.1", "Conserva la IP escrita para no reescribirla")
	for i in 60:
		await get_tree().process_frame
		if p_host.escenario.escena == "sala":
			break
	assert_eq(p_host.escenario.escena, "sala", "El anfitrión vuelve a la sala sin victoria")

	# Reconectar, marcar ambos listos y probar abandono real del invitado con _abandonar().
	await _conectar_paneles(p_host, p_cliente)
	p_host.sesion.actuar("listo")
	p_cliente.sesion.actuar("listo")
	for i in 60:
		await get_tree().process_frame
		if p_cliente.sesion.datos.get("turno", -1) == 0:
			break
	p_cliente._abandonar()
	for i in 90:
		await get_tree().process_frame
		if is_instance_valid(p_host.sesion) and p_host.sesion.datos.get("fin", false):
			break
	assert_true(p_host.sesion.datos.fin)
	assert_true(p_host.sesion.datos.abandono)
	assert_eq(p_host.sesion.datos.ganador, 0, "El anfitrión recibe la victoria cuando el invitado abandona")

func test_foco_no_nulo_en_todos_los_estados_atajos_y_escala_140() -> void:
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	var p_host := _montar_panel(Vector2(1024, 576))
	var p_cliente := _montar_panel(Vector2(1024, 576))
	var vp := p_host.get_viewport()

	# 1. Sala inicial
	await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco activo en sala")

	# 2. Espera de conexión (simulando estado espera)
	await _conectar_paneles(p_host, p_cliente)
	p_host._refrescar(p_host.sesion.datos)
	await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco activo en mesa conectada antes de listo")

	# 3. Tras pulsar Estoy listo (esperando al rival)
	p_host.sesion.actuar("listo")
	for i in 30:
		await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco no nulo tras pulsar Estoy listo")

	# 4. Turno propio (host) y turno rival (cliente tiene el mismo viewport en test, verificamos al enfocar cliente)
	p_cliente.sesion.actuar("listo")
	for i in 60:
		await get_tree().process_frame
		if p_host.sesion.datos.get("turno", -1) == 0 and p_cliente.sesion.datos.get("turno", -1) == 0:
			break
	p_cliente._refrescar(p_cliente.sesion.datos)
	await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco no nulo durante turno del rival")

	p_host._refrescar(p_host.sesion.datos)
	await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco recuperado en turno propio")
	assert_not_null(p_host._boton_pedir)
	assert_not_null(p_host._boton_plantarse)
	assert_string_contains(p_host._boton_pedir.text, Acciones.tecla(Acciones.PEDIR))
	assert_string_contains(p_host._boton_plantarse.text, Acciones.tecla(Acciones.PLANTARSE))

	# 5. Confirmación de abandono y cancelación
	p_host.atras()
	await get_tree().process_frame
	assert_true(p_host._confirmando)
	assert_not_null(vp.gui_get_focus_owner(), "Foco activo en confirmación de abandono")
	p_host.atras()
	await get_tree().process_frame
	assert_false(p_host._confirmando)
	assert_not_null(vp.gui_get_focus_owner(), "Foco restaurado al cancelar abandono")

	# 6. Uso de atajos reales Acciones.PEDIR y Acciones.PLANTARSE
	var cartas_antes: int = p_host.sesion.datos.cartas.size()
	if p_host.sesion.datos.pedir:
		var ev_pedir := InputEventKey.new()
		ev_pedir.keycode = KEY_P
		ev_pedir.physical_keycode = KEY_P
		ev_pedir.pressed = true
		vp.push_input(ev_pedir)
		var ev_pedir_up := ev_pedir.duplicate()
		ev_pedir_up.pressed = false
		vp.push_input(ev_pedir_up)
		for i in 30:
			await get_tree().process_frame
			if p_host.sesion.datos.cartas.size() > cartas_antes:
				break
		assert_gt(p_host.sesion.datos.cartas.size(), cartas_antes, "Atajo PEDIR pidió carta")

	var ev_plantarse := InputEventKey.new()
	ev_plantarse.keycode = KEY_S
	ev_plantarse.physical_keycode = KEY_S
	ev_plantarse.pressed = true
	vp.push_input(ev_plantarse)
	var ev_plantarse_up := ev_plantarse.duplicate()
	ev_plantarse_up.pressed = false
	vp.push_input(ev_plantarse_up)
	for i in 30:
		await get_tree().process_frame
		if p_host.sesion.datos.get("turno", 0) == 1:
			break
	assert_eq(p_host.sesion.datos.turno, 1, "Atajo PLANTARSE cerró la mano")
	assert_not_null(vp.gui_get_focus_owner(), "Foco mantenido tras pasar a turno del rival")

	# 7. Fin de partida y solicitud de revancha mantienen foco no nulo
	for paso in 19:
		var j := int(p_host.sesion.datos.turno)
		if j == 0:
			p_host.sesion.actuar("plantarse")
		else:
			p_cliente.sesion.actuar("plantarse")
		for i in 40:
			await get_tree().process_frame
			if p_host.sesion.datos.fin or int(p_host.sesion.datos.turno) != j:
				break
	assert_true(p_host.sesion.datos.fin)
	p_host._refrescar(p_host.sesion.datos)
	await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco activo en pantalla final con Revancha")
	p_host.sesion.actuar("revancha")
	for i in 20:
		await get_tree().process_frame
	assert_not_null(vp.gui_get_focus_owner(), "Foco no nulo tras solicitar Revancha y esperar al rival")
