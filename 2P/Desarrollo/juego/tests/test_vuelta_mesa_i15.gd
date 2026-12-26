extends GutTest
## I15-P8: tras perder, «Volver ante el Custodio» empieza un intento nuevo sentado en la primera
## mesa. Repite la oferta de la anfitriona y omite el prólogo, la recepción y los pasillos.

const RUTA_PARTIDA := "user://partida_prueba_vuelta_i15.json"
const VOLVER := "Volver ante el Custodio"
var _ruta_partida := ""
var _ruta_ajustes := ""

func before_each() -> void:
	_ruta_partida = PartidaGuardada.ruta
	_ruta_ajustes = AjustesJuego.ruta
	PartidaGuardada.ruta = RUTA_PARTIDA
	AjustesJuego.ruta = "user://ajustes_prueba_vuelta_i15.cfg"
	PartidaGuardada.borrar()
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)

func after_each() -> void:
	PartidaGuardada.borrar()
	PartidaGuardada.ruta = _ruta_partida
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_ajustes
	await get_tree().process_frame

## Un casino con la partida avanzada hasta `sala`, sentado y con la mano perdida.
func _perder(sala := "custodio", casual := false):
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = true
	juego.campana.experiencia_casual = casual
	juego.campana.historia.merge({"motivo": "ignacio", "tono": "burlon", "vio_vestibulo": "si"})
	juego._solicitud("objeto_inicial:moneda")
	juego.campana.superadas = CampanaCasino.MESAS.find(sala)
	juego.campana.ingresar(40)
	juego.campana.historia["decision.m1"] = "rechazar"
	juego.entrar(sala)
	assert_true(juego.campana.iniciar(sala))
	juego._levantarse(false, 0)
	return juego

## Cierra el juego y continúa la partida guardada.
func _continuar():
	var otro = load("res://casino/casino.tscn").instantiate()
	add_child_autofree(otro)
	otro.guardado_activo = true
	assert_true(otro.continuar())
	return otro

func _textos(dialogo) -> Array:
	return dialogo.botones.map(func(b: Button) -> String: return b.text.get_slice("\n", 0))

func _hasta_opciones(dialogo) -> void:
	for _paso in range(30):
		if not dialogo.visible: return
		dialogo.completar()
		if not dialogo.botones.is_empty(): return
		dialogo.avanzar()

func _elegir(dialogo, texto: String) -> void:
	_hasta_opciones(dialogo)
	assert_has(_textos(dialogo), texto)
	if _textos(dialogo).has(texto):
		dialogo.elegir(_textos(dialogo).find(texto))

func test_volver_es_la_primera_opcion_en_la_primera_derrota_y_en_las_siguientes() -> void:
	for veces in 2:
		var juego = _perder()
		_hasta_opciones(juego.historia)
		assert_eq(_textos(juego.historia), [VOLVER, "Revivir el camino", "Nuevo intento"], "Derrota %d" % (veces + 1))
		assert_true(juego.historia.botones[0].has_focus(), "Con el mando basta con aceptar")

func test_la_unica_parada_es_la_oferta_de_la_anfitriona() -> void:
	for casual in [false, true]:
		var juego = _perder("custodio", casual)
		_elegir(juego.historia, VOLVER)
		await get_tree().process_frame
		assert_false(juego.cinematica.activa, "No repite el prólogo ni la llegada")
		assert_true(juego.dialogo.visible)
		_hasta_opciones(juego.dialogo)
		assert_eq(_textos(juego.dialogo), ["Lente de humo", "Sello del prudente", "Moneda mellada"])
		juego.dialogo.elegir(0)
		await get_tree().process_frame
		assert_eq(juego.sala, "custodio")
		assert_true(is_instance_valid(juego.mesa), "Elegir la pieza sienta a Klein")
		assert_eq(juego.campana.activa, "custodio")

func test_el_intento_empieza_de_cero_con_la_pieza_elegida() -> void:
	var juego = _perder("coleccionista")
	_elegir(juego.historia, VOLVER)
	_elegir(juego.dialogo, "Lente de humo")
	var campana: CampanaCasino = juego.campana
	assert_eq(campana.superadas, 0, "Sin sellos")
	assert_eq(campana.saldo, 10, "Con las diez fichas del principio")
	assert_eq(campana.baraja.size(), 24)
	assert_eq(campana.lentes, 1)
	assert_eq(campana.amuletos, [] as Array[String], "La pieza del intento anterior no se conserva")
	assert_false(campana.historia.has("decision.m1"), "Las decisiones se vuelven a tomar")
	assert_eq(AjustesJuego.intentos(), 1, "Cuenta como un intento perdido, igual que las otras salidas")

func test_conserva_lo_que_ya_se_sabe_del_visitante() -> void:
	var juego = _perder()
	_elegir(juego.historia, VOLVER)
	_elegir(juego.dialogo, "Sello del prudente")
	assert_eq(juego.campana.historia.get("motivo"), "ignacio")
	assert_eq(juego.campana.historia.get("tono"), "burlon", "El final A depende de él")
	juego._quitar_mesa()
	juego.campana.activa = ""
	juego.entrar("vestibulo")
	await get_tree().process_frame
	assert_false(juego.cinematica.activa, "La llegada al vestíbulo no salta a mitad del intento")

func test_salir_al_menu_ante_la_oferta_no_deja_nada_a_medias() -> void:
	var juego = _perder()
	_elegir(juego.historia, VOLVER)
	assert_true(juego.dialogo.visible)
	juego.pausar()
	juego.volver_al_inicio()
	assert_false(juego.dialogo.visible)
	assert_false(is_instance_valid(juego.mesa))
	assert_false(PartidaGuardada.existe(), "Sin invitación no hay partida, como tras «Nuevo intento»")
	assert_eq(juego.menu.botones[0].text, "Entrar al casino")

func test_la_recepcion_normal_no_sienta_a_nadie() -> void:
	var juego = _perder()
	_elegir(juego.historia, "Nuevo intento")
	juego.campana.historia.merge({"vio_vestibulo": "si", "tono": "cortes"})
	juego.entrar("vestibulo")
	juego._recepcion()
	_elegir(juego.dialogo, "Entregar la invitación")
	_elegir(juego.dialogo, "No vine a hablar de él.")
	_elegir(juego.dialogo, "Lente de humo")
	for _paso in range(10):
		juego.dialogo.completar()
		juego.dialogo.avanzar()
	assert_true(juego.campana.recibida)
	assert_false(juego.dialogo.visible)
	assert_false(is_instance_valid(juego.mesa))
	assert_eq(juego.sala, "vestibulo")

func test_saltar_la_derrota_lleva_a_la_eleccion() -> void:
	var juego = _perder()
	juego.historia.saltar()
	assert_true(juego.cinematica.activa, "Saltar omite el relato, no la elección")
	_hasta_opciones(juego.historia)
	assert_has(_textos(juego.historia), VOLVER)
	assert_false(juego.historia.puede_saltar())
	_elegir(juego.historia, "Nuevo intento")
	assert_eq(juego.sala, "entrada")
	assert_false(juego.cinematica.activa)

func test_la_partida_guardada_en_la_mesa_se_puede_continuar() -> void:
	var juego = _perder("recaudador")
	_elegir(juego.historia, VOLVER)
	_elegir(juego.dialogo, "Moneda mellada")
	assert_true(PartidaGuardada.existe())
	var otro = _continuar()
	assert_eq(otro.sala, "custodio")
	assert_eq(otro.campana.superadas, 0)
	assert_eq(otro.campana.amuletos, ["moneda"] as Array[String])
