extends GutTest

const Ronda := preload("res://duelo/ronda.gd")
const Sesion := preload("res://duelo/sesion.gd")
const PanelDuelo := preload("res://duelo/panel.gd")

func test_practica_permite_corregir_quiebra_sin_alterar_campana() -> void:
	var juego = load("res://casino/casino.tscn").instantiate()
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego.abrir_inicio()
	var saldo = juego.campana.saldo
	juego.menu.find_child("practica", true, false).pressed.emit()
	var p: PanelDuelo = juego.menu.especial
	assert_eq(p.practica.obtener_vista().intervalo.minimo, 12)
	p._ensayar(1)
	assert_eq(p.practica.obtener_vista().intervalo.minimo, 16)
	p._ensayar(2)
	assert_eq(p.practica.partida.quiebras, 1)
	p._ensayar(1)
	assert_eq(p.practica.partida.quiebras, 0)
	p._ensayar(3)
	assert_eq(p.practica.partida.puntos, 128)
	p.atras()
	assert_eq(juego.menu.pantalla, "inicio")
	assert_eq(juego.campana.saldo, saldo)

func test_servidor_filtra_mascaras_e_ignora_turno_invalido() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	r.mesas[0].partida.mazo.push_front(FabricaCartas.crear_carta(Palos.MASCARAS, 9))
	assert_false(r.actuar(0, "pedir"))
	assert_true(r.actuar(1, "listo"))
	assert_false(r.actuar(1, "listo"))
	assert_true(r.actuar(0, "listo"))
	var antes := r.vista(0)
	assert_null(antes.cartas[0].valor)
	assert_null(antes.cartas[0].valor_efectivo)
	assert_false(antes.cartas[0].has("id"))
	assert_false(antes.has("mazo"))
	assert_eq(r.vista(1).cartas, [])
	assert_false(r.actuar(1, "plantarse"))
	assert_false(r.actuar(0, "ganar"))
	assert_eq(r.vista(0), antes)
	assert_true(r.actuar(0, "plantarse"))
	assert_eq(r.vista(0).cartas[0].valor, 9)
	assert_eq(r.vista(1).rival, r.vista(0).puntos)

func test_fin_y_abandono() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	r.actuar(1, "listo")
	r.actuar(0, "listo")
	assert_true(r.actuar(0, "salir"))
	assert_eq(r.ganador, 1)
	assert_true(r.fin)
	assert_false(r.actuar(1, "pedir"))

func test_diez_manos_por_jugador_y_resultado_compartido() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	r.actuar(0, "listo")
	r.actuar(1, "listo")
	for i in 20:
		assert_false(r.fin)
		assert_true(r.actuar(i % 2, "plantarse"))
	assert_true(r.fin)
	assert_eq(r.vista(0).manos, 10)
	assert_eq(r.vista(1).manos, 10)
	assert_eq(r.vista(0).ganador, r.vista(1).ganador)
	assert_eq(r.vista(0).rival, r.vista(1).puntos)

func test_red_local_y_desconexion_sin_ganador() -> void:
	var a := Sesion.new()
	var b := Sesion.new()
	add_child_autofree(a)
	add_child_autofree(b)
	assert_eq(a.crear(0), OK)
	assert_eq(b.unirse("127.0.0.1", a.servidor.get_local_port()), OK)
	for i in 90:
		await get_tree().process_frame
		if not b.datos.is_empty(): break
	assert_false(b.datos.is_empty())
	a.actuar("listo")
	b.actuar("listo")
	for i in 90:
		await get_tree().process_frame
		if b.datos.get("turno", -1) == 0: break
	assert_eq(a.ronda.turno, 0)
	watch_signals(a)
	b._cerrar()
	for i in 90:
		await get_tree().process_frame
		if not a._conectado: break
	assert_signal_emitted(a,"cerrada")
	assert_false(a.ronda.fin)
	assert_eq(a.ronda.ganador, -1)
