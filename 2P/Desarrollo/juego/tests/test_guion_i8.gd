extends GutTest
## I8: adaptación del guion final v5. Grafos de todas las conversaciones, finales A, B y C,
## campanadas gastadas, derrota con la Coleccionista, ecos de la repetición, «Saltar leído» y
## «Ocultar cuadro».

const DIALOGOS := "res://datos/dialogos/"
## Intervenciones que abre el código y no otra intervención: victoria y derrota del crupier,
## el saludo que se inserta con {saludo} y la vuelta de un recuerdo.
const ENTRADAS_DE_CODIGO := ["victoria", "derrota", "pos_fin_recuerdo", "saludo_cortes",
	"saludo_desconfiado", "saludo_desafiante", "saludo_burlon"]

var _ruta_previa := ""

func before_all() -> void:
	_ruta_previa = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_previa

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_guion_i8.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	return juego

static func _destinos(linea: Dictionary) -> Array:
	var lista := []
	var siguiente = linea.get("siguiente", "")
	if siguiente is Array:
		for paso: Dictionary in siguiente:
			lista.append(str(paso.get("ir", "")))
	else:
		lista.append(str(siguiente))
	for opcion: Dictionary in linea.get("opciones", []):
		lista.append(str(opcion.get("ir", "")))
	return lista.filter(func(id: String) -> bool: return not id.is_empty())

## Ids que se recorren sin elegir: sigue «siguiente» con las condiciones de la campaña.
static func _recorrido(conversacion: Conversacion, campana: CampanaCasino) -> PackedStringArray:
	var evaluar := func(condicion: String) -> bool: return GuionCasino.condicion(condicion, "dueno", campana)
	var ids := PackedStringArray()
	var id := conversacion.inicio(evaluar)
	while not id.is_empty() and ids.size() < 80:
		ids.append(id)
		id = conversacion.siguiente(id, evaluar)
	return ids

func _campana_final(fichas: String, motivo := "taller", destino := "vitrina", sombra := 1) -> CampanaCasino:
	var campana := CampanaCasino.new()
	campana.historia = {"decision.m4": fichas, "final.fichas": fichas, "motivo": motivo,
		"ignacio.destino": destino, "moral.sombra": str(sombra)}
	return campana

func test_todas_las_conversaciones_tienen_destinos_validos_y_ningun_nodo_suelto() -> void:
	var archivos := Array(DirAccess.get_files_at(DIALOGOS)).filter(func(f: String) -> bool: return f.ends_with(".tres"))
	assert_gt(archivos.size(), 25)
	for archivo: String in archivos:
		var conversacion: Conversacion = load(DIALOGOS + archivo)
		assert_eq(conversacion.errores(), PackedStringArray(), archivo)
		var alcanzados := {}
		var pila: Array = conversacion.entradas.map(func(e: Dictionary) -> String: return str(e.get("ir", "")))
		pila.append_array(ENTRADAS_DE_CODIGO) # Lo que encadenan la victoria o la derrota también cuenta.
		while not pila.is_empty():
			var id: String = pila.pop_back()
			if id.is_empty() or alcanzados.has(id) or not conversacion.intervenciones.has(id):
				continue
			alcanzados[id] = true
			pila.append_array(_destinos(conversacion.intervenciones[id]))
		for id: String in conversacion.intervenciones:
			if not id in ENTRADAS_DE_CODIGO:
				assert_true(alcanzados.has(id), "%s: «%s» no se alcanza desde ninguna entrada" % [archivo, id])
		for fondo: Dictionary in conversacion.fondos.values():
			var ruta := str(fondo.get("ruta", ""))
			if not ruta.is_empty():
				assert_true(ResourceLoader.exists(ruta), "%s: falta %s" % [archivo, ruta])

func test_cada_campanada_que_suena_cuenta_y_se_guarda() -> void:
	var campana := CampanaCasino.new()
	campana.recibir_invitacion()
	assert_true(campana.iniciar("custodio"))
	var controlador: ControladorMesa = autofree(ControladorMesa.new())
	controlador.configurar_campana(campana)
	assert_true(controlador.procesar_comando(IniciarMano.new()).aceptado)
	assert_eq(campana.gastadas, 1, "Iniciar una mano hace sonar una campanada")
	var copia := CampanaCasino.desde_datos(campana.a_datos())
	assert_eq(copia.gastadas, 1, "Se conserva al guardar y cargar")
	assert_eq(GuionCasino.formatear("Son {campanadas_gastadas}.", "dueno", copia), "Son 1.")

func test_las_condiciones_de_sombra_y_la_conjuncion() -> void:
	var campana := CampanaCasino.new()
	assert_true(campana.cumple("sombra==0"))
	campana.historia["moral.sombra"] = "2"
	assert_true(campana.cumple("sombra>=2"))
	assert_false(campana.cumple("sombra==0"))
	assert_true(GuionCasino.condicion("sombra>=2&no:historia:tono", "vestibulo", campana))
	campana.historia["tono"] = "cortes"
	assert_false(GuionCasino.condicion("sombra>=2&no:historia:tono", "vestibulo", campana))

func test_la_oferta_del_dueno_cuenta_tus_fichas_y_se_despide() -> void:
	var m4: Conversacion = load(DIALOGOS + "m4.tres")
	assert_string_contains(str(m4.intervencion("propias").texto), "{campanadas_gastadas}")
	assert_eq(str(m4.intervencion("propias_dueno").siguiente), "adios")
	assert_eq(str(m4.intervencion("adios").texto), "«Dile adiós a Leonor. Yo no sabría cómo.»")
	var campana := CampanaCasino.new()
	var sin_sombra: Array = m4.intervencion("elegir").opciones.map(func(o: Dictionary) -> String: return str(o.solicitud))
	assert_false("decision:m4:ocupar" in sin_sombra, "Sin ruta de sombra no se ofrece su lugar")
	campana.historia["moral.sombra"] = "2"
	assert_eq(m4.siguiente("leonor", func(c: String) -> bool: return GuionCasino.condicion(c, "dueno", campana)), "silla")

func test_el_final_a_cambia_con_las_fichas_el_motivo_y_el_destino_de_ignacio() -> void:
	var final_a: Conversacion = GuionCasino.FINALES["a"]
	var devuelto := _recorrido(final_a, _campana_final("propias", "ignacio", "en_la_baraja"))
	assert_true(devuelto.has("porcelana_paz") and devuelto.has("devuelto") and devuelto.has("devuelto_ignacio"))
	assert_eq(devuelto[-1], "ignacio_baraja")
	var robado := _recorrido(final_a, _campana_final("todas", "taller", "vitrina"))
	assert_true(robado.has("porcelana_todas") and robado.has("robado_4"))
	assert_eq(robado[-1], "ignacio_vitrina")
	var viejo := _recorrido(final_a, _campana_final("ninguna", "curiosidad", "liberado"))
	assert_true(viejo.has("viejo_curiosidad"))
	assert_eq(viejo[-1], "ignacio_liberado", "Con sombra 1 no hay clemencia")
	var clemencia := _recorrido(final_a, _campana_final("propias", "taller", "liberado", 0))
	assert_eq(clemencia[-1], "clemencia_2", "Sombra 0 e Ignacio liberado: el farolero ve")
	var burlon := _campana_final("propias")
	burlon.historia["tono"] = "burlon"
	assert_true(_recorrido(final_a, burlon).has("burlon"))

func test_el_final_b_elige_al_siguiente_segun_ignacio() -> void:
	var final_b: Conversacion = GuionCasino.FINALES["b"]
	assert_true(_recorrido(final_b, _campana_final("ocupar", "taller", "vitrina", 2)).has("nino"))
	assert_true(_recorrido(final_b, _campana_final("ocupar", "taller", "liberado", 2)).has("mujer"))
	assert_eq(GuionCasino.final_tras_m4(_campana_final("ocupar")), "b")
	assert_eq(GuionCasino.final_tras_m4(_campana_final("todas")), "a")

func test_el_final_a_termina_en_su_cierre_y_ofrece_otro_viaje() -> void:
	var juego = _casino()
	juego.campana = _campana_final("propias")
	juego.campana.recibir_invitacion()
	juego._reproducir_final()
	assert_true(juego.cinematica.activa)
	assert_eq(juego.historia.conversacion, GuionCasino.FINALES["a"])
	juego.historia.saltar()
	await get_tree().process_frame
	assert_true(juego.libro.visible)
	assert_eq(juego.libro.nombre.text, "El amanecer devuelto")
	assert_string_contains(juego.libro.cuerpo.text, "Has salido de la Casa.")

func test_el_final_c_solo_existe_antes_de_entregar_la_invitacion() -> void:
	var juego = _casino()
	juego.entrar("entrada")
	var tipos := func() -> Array: return juego.exploracion.puntos.map(func(p: Dictionary) -> String: return p.tipo)
	assert_false("casa" in tipos.call(), "Sin haber visto el vestíbulo no hay vuelta a casa")
	juego.entrar("vestibulo")
	juego.entrar("entrada", "vestibulo")
	assert_true("casa" in tipos.call(), "Tras ver el vestíbulo, «Volver a casa» en la acera")
	var casa: Dictionary = juego.exploracion.puntos.filter(func(p: Dictionary) -> bool: return p.tipo == "casa")[0]
	juego.visitante.position = casa.pos
	juego.actualizar_exploracion()
	assert_true(juego.pista.text.ends_with("Volver a casa"))
	assert_false(casa.marca.visible, "La marca de la acera se oculta al aparecer el aviso de interacción")
	# «Todavía no» devuelve el control en la entrada.
	juego.interactuar(casa)
	assert_eq(juego.historia.conversacion, GuionCasino.FINALES["c"])
	juego.historia.completar()
	juego.historia.avanzar()
	juego.historia.completar()
	juego.historia.elegir(1)
	await get_tree().process_frame
	assert_false(juego.campana.historia.has("final.c"))
	assert_false(juego.libro.visible)
	# «Volver a casa» lleva al final.
	juego.interactuar(casa)
	juego.historia.completar()
	juego.historia.avanzar()
	juego.historia.completar()
	juego.historia.elegir(0)
	juego.historia.saltar()
	await get_tree().process_frame
	assert_true(juego.libro.visible)
	assert_eq(juego.libro.nombre.text, "La invitación sin entregar")
	# Al entregar la invitación, la puerta se cierra y la acera ya no ofrece volver.
	var otro = _casino()
	otro.entrar("vestibulo")
	otro._entregar()
	otro.entrar("entrada", "vestibulo")
	assert_false("casa" in otro.exploracion.puntos.map(func(p: Dictionary) -> String: return p.tipo))
	otro.interactuar({"tipo": "casa", "accion": "Volver a casa"})
	assert_false(otro.cinematica.activa, "Con la invitación entregada no se abre el final C")

func test_la_derrota_con_sombra_la_reclama_la_coleccionista() -> void:
	var campana := CampanaCasino.new()
	var escena := GuionCasino.derrota("custodio", campana, null)
	assert_false(_recorrido(escena, campana).has("coleccionista"))
	assert_true(_recorrido(escena, campana).has("vitrina"))
	campana.historia["moral.sombra"] = "2"
	var con_sombra := _recorrido(escena, campana)
	assert_true(con_sombra.has("coleccionista"))
	assert_false(con_sombra.has("vitrina"))

func test_los_ecos_aparecen_desde_el_segundo_intento() -> void:
	var campana := CampanaCasino.new()
	var escena := GuionCasino.derrota("custodio", campana, null)
	assert_false(_recorrido(escena, campana).has("eco_taller"), "El primer intento no tiene ecos")
	var custodio: Conversacion = GuionCasino.CRUPIERES["custodio"]
	assert_false(_recorrido(custodio, campana).has("eco_presentacion_2_1"))
	AjustesJuego.sumar_intento()
	assert_true(_recorrido(escena, campana).has("eco_taller"))
	assert_true(_recorrido(custodio, campana).has("eco_presentacion_2_1"))
	AjustesJuego.sumar_intento()
	AjustesJuego.sumar_intento()
	assert_true(_recorrido(custodio, campana).has("eco_presentacion_2_3"), "Con tres intentos, el eco más hondo")
	var anfitriona: Conversacion = GuionCasino.ANFITRIONA
	assert_eq(anfitriona.inicio(func(c: String) -> bool: return GuionCasino.condicion(c, "vestibulo", campana)), "llegada_eco_3")

func test_perder_suma_un_intento_y_el_prologo_visto_persiste() -> void:
	var juego = _casino()
	juego.guardado_activo = true
	juego._solicitud("historia:prologo_visto")
	assert_true(AjustesJuego.prologo_visto())
	assert_eq(AjustesJuego.intentos(), 0)
	juego.entrar("vestibulo")
	juego._entregar()
	juego.entrar("pasillo_custodio")
	juego.entrar("custodio")
	assert_true(juego.campana.iniciar("custodio"))
	juego._levantarse(false, 0)
	assert_eq(AjustesJuego.intentos(), 1)
	PartidaGuardada.borrar()

func test_saltar_leido_se_detiene_en_la_primera_linea_nueva() -> void:
	var juego = _casino()
	var h = juego.historia
	var vistas := {}
	h.lectura = func(clave: String) -> bool: return vistas.has(clave)
	h.registrar = func(claves: PackedStringArray) -> void:
		for clave in claves: vistas[clave] = true
	juego.iniciar_prologo()
	var primera: String = h.actual
	h.alternar_salto()
	await get_tree().create_timer(0.3).timeout
	assert_eq(h.actual, primera, "Nada leído: el salto no avanza")
	assert_false(h.saltando)
	for i in range(4):
		h.completar()
		h.avanzar()
	var hasta: String = h.conversacion.siguiente(h.actual, juego._condicion)
	h.saltar()
	assert_true(vistas.has(h.clave_linea(primera)), "Al salir se registran las líneas mostradas")
	juego.iniciar_prologo()
	h.alternar_salto()
	for i in range(40):
		await get_tree().create_timer(0.1).timeout
		if not h.saltando: break
	assert_eq(h.actual, hasta, "Salta lo leído y se detiene en la primera línea que no se mostró")

func test_ocultar_el_cuadro_deja_ver_la_ilustracion_y_vuelve_con_cualquier_pulsacion() -> void:
	var juego = _casino()
	var h = juego.historia
	juego.iniciar_prologo()
	h.alternar_cuadro()
	assert_true(h.cuadro_oculto)
	assert_eq(h.barra.modulate.a, 0.0)
	var actual: String = h.actual
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	h._gui_input(clic)
	assert_false(h.cuadro_oculto)
	assert_eq(h.barra.modulate.a, 1.0)
	assert_eq(h.actual, actual, "La pulsación que devuelve el cuadro no avanza el texto")
