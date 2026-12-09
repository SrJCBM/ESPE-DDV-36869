extends GutTest
## I10-01 (la Restauradora en el Gabinete) e I10-05 (parches de continuidad), según el guion v6.1.

const Eventos := preload("res://casino/dialogos/eventos_novela.gd")
const VitrinaGabinete := preload("res://casino/interfaz/vitrina/vitrina_gabinete.gd")

var _ruta_previa := ""

func before_all() -> void:
	_ruta_previa = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_previa

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_guion_jugable_i10.cfg"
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

func _recorrer(dialogo, maximo := 200) -> int:
	var pasos := 0
	while dialogo.visible and pasos < maximo:
		dialogo.completar()
		if dialogo.botones.is_empty():
			dialogo.avanzar()
		else:
			dialogo.elegir(0)
		pasos += 1
	return pasos

static func _dialogo(id: String) -> Conversacion:
	return load("res://datos/dialogos/%s.tres" % id)

static func _evaluar(campana: CampanaCasino, sala := "") -> Callable:
	return func(c: String) -> bool: return GuionCasino.condicion(c, sala, campana)

## Textos de las opciones visibles de una intervención con la campaña dada.
static func _opciones(conversacion: Conversacion, id: String, campana: CampanaCasino) -> PackedStringArray:
	var textos := PackedStringArray()
	for opcion: Dictionary in conversacion.intervencion(id).get("opciones", []):
		if not opcion.has("si") or GuionCasino.condicion(str(opcion.si), "tienda", campana):
			textos.append(str(opcion.texto))
	return textos

static func _campana_recibida() -> CampanaCasino:
	var campana := CampanaCasino.new()
	campana.recibir_invitacion()
	return campana

# --- I10-01 · la Restauradora ---

func test_conversaciones_nuevas_sin_referencias_rotas() -> void:
	for nombre in ["restauradora", "recaudador", "coleccionista", "e3", "e4", "m2", "m3", "m4", "prologo"]:
		assert_eq(_dialogo(nombre).errores(), PackedStringArray(), nombre)
	assert_eq(GuionCasino.garantia_forzada().errores(), PackedStringArray(), "garantía forzada")
	assert_eq(GuionCasino.TIENDA_TALLER.largas(), PackedStringArray(), "Las líneas del taller caben en el bocadillo")

func test_presentacion_una_vez_y_saludos_sin_repetir() -> void:
	var campana := _campana_recibida()
	var primera := GuionCasino.restauradora(campana)
	assert_eq(primera.inicio(_evaluar(campana, "tienda")), "presentacion_1")
	assert_eq(primera.intervencion("presentacion_1").solicitud, "historia:restauradora.presentada")
	assert_eq(_opciones(primera, "taller", campana), PackedStringArray(["Ver la vitrina", "Volver a la sala"]),
		"Antes del primer sello no aparece «Preguntar…»")
	campana.atender("historia:restauradora.presentada")
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var anterior := ""
	for i in range(12):
		var saludo := GuionCasino.restauradora(campana, azar).inicio(_evaluar(campana, "tienda"))
		assert_true(saludo in ["saludo_relojero", "saludo_mascara", "saludo_cera"], saludo)
		assert_ne(saludo, anterior, "El saludo no repite el anterior")
		anterior = saludo

func test_saludos_condicionados_entran_en_el_sorteo() -> void:
	var campana := _campana_recibida()
	campana.historia.merge({"restauradora.presentada": "si", "restauradora_pregunta_3": "si", "ignacio.destino": "en_la_baraja"})
	var vistos := {}
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	for i in range(60):
		vistos[GuionCasino.restauradora(campana, azar).inicio(_evaluar(campana, "tienda"))] = true
	assert_true(vistos.has("saludo_colega"), str(vistos))
	assert_true(vistos.has("saludo_maestro"), str(vistos))
	assert_false(vistos.has("saludo_habitual"), "Sin intentos previos no hay «cliente habitual»")

func test_una_pregunta_por_sello_y_nunca_dos_a_la_vez() -> void:
	var campana := _campana_recibida()
	var conversacion := GuionCasino.restauradora(campana)
	var esperadas := {
		0: [], 1: ["¿Cómo acabó trabajando aquí?"],
	}
	for sellos in esperadas:
		campana.superadas = sellos
		var preguntas := _opciones(conversacion, "preguntas", campana)
		preguntas.remove_at(preguntas.find("Nada más"))
		assert_eq(Array(preguntas), esperadas[sellos], "Con %s sellos" % sellos)
	# Vuelve tarde con tres sellos: solo la primera, luego la segunda, luego la tercera.
	campana.superadas = 3
	var orden := ["¿Cómo acabó trabajando aquí?", "¿De quién era el nombre tachado?", "¿Qué es esa perla?"]
	for n in range(3):
		assert_true(GuionCasino.condicion("restauradora_pendiente", "tienda", campana))
		var visibles := _opciones(conversacion, "preguntas", campana)
		assert_eq(Array(visibles), [orden[n], "Nada más"])
		campana.atender("historia:restauradora_pregunta_%s" % (n + 1))
	assert_false(GuionCasino.condicion("restauradora_pendiente", "tienda", campana))
	assert_false(_opciones(conversacion, "taller", campana).has("Preguntar…"))

func test_la_tercera_respuesta_cambia_la_placa_a_vera() -> void:
	var campana := _campana_recibida()
	assert_eq(GuionCasino.nombre_restauradora(campana), "Restauradora")
	var conversacion := GuionCasino.restauradora(campana)
	assert_eq(conversacion.nombre("pregunta_3_nombre"), "Restauradora")
	assert_eq(conversacion.siguiente("pregunta_3_nombre"), "taller_vera")
	assert_eq(conversacion.nombre("taller_vera"), "Vera", "Tras decir su nombre, la placa cambia")
	campana.atender("historia:restauradora_pregunta_3")
	assert_eq(GuionCasino.nombre_restauradora(campana), "Vera")
	assert_eq(GuionCasino.restauradora(campana).nombre("taller"), "Vera")

func test_pregunta_dos_con_garantia_klein_piensa_en_ignacio() -> void:
	var campana := _campana_recibida()
	var conversacion := GuionCasino.restauradora(campana)
	assert_eq(conversacion.siguiente("pregunta_2_garantia", _evaluar(campana)), "taller")
	campana.atender("historia:garantia")
	assert_eq(conversacion.siguiente("pregunta_2_garantia", _evaluar(campana)), "pregunta_2_ignacio")

func test_el_taller_se_abre_hablando_y_lleva_a_la_vitrina() -> void:
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	juego.campana.superadas = 1
	juego.entrar("tienda", "pasillo_recaudador")
	var punto: Dictionary = {}
	for p: Dictionary in juego.exploracion.puntos:
		if p.tipo == "restauradora":
			punto = p
	assert_false(punto.is_empty(), "El mostrador ofrece hablar con la Restauradora")
	assert_eq(punto.accion, "Hablar con la Restauradora")
	juego.interactuar(punto)
	assert_true(juego.dialogo.visible)
	assert_eq(juego.dialogo.conversacion.resource_name, GuionCasino.RESTAURADORA.resource_path)
	assert_true(_recorrer(juego.dialogo, 30) > 0) # La primera opción de cada menú: «Ver la vitrina».
	await get_tree().process_frame
	assert_true(juego.campana.historia.has("restauradora.presentada"))
	assert_true(juego.vitrina.visible, "«Ver la vitrina» abre la vitrina tras cerrar el diálogo")
	assert_true(juego.vitrina.confirmacion.text.begins_with("Restauradora: «"), juego.vitrina.confirmacion.text)

# --- I10-01 · la Máscara de Ignacio y el contador del Gabinete ---

func _con_ignacio() -> CampanaCasino:
	var campana := _campana_recibida()
	campana.superadas = 3
	campana.saldo = 30
	assert_true(campana.atender("decision:m3:en_la_baraja"))
	return campana

static func _ignacio(campana: CampanaCasino) -> CartaEnPartida:
	for carta in campana.baraja:
		if carta.id_instancia == str(campana.historia.get("ignacio.carta", "")):
			return carta
	return null

func test_el_taller_no_retira_ni_ajusta_a_ignacio() -> void:
	var campana := _con_ignacio()
	var ignacio := _ignacio(campana)
	assert_not_null(ignacio, "M3 anota la identidad de la Máscara de Ignacio")
	for servicio in ["eliminar", "subir", "bajar"]:
		assert_eq(campana.impedimento(servicio, ignacio), CampanaCasino.RECHAZO_IGNACIO, servicio)
		assert_false(campana.comprar(servicio, ignacio), servicio)
	assert_eq(campana.transacciones_gabinete, 0, "Los servicios rechazados no cuentan")
	assert_true(campana.baraja.has(ignacio))
	var otra: CartaEnPartida = campana.baraja.filter(func(c): return c != ignacio and c.definicion.valor_impreso > 1)[0]
	assert_true(campana.comprar("bajar", otra))
	assert_eq(campana.transacciones_gabinete, 1)

func test_la_proteccion_sobrevive_al_guardado() -> void:
	var campana := _con_ignacio()
	var copia := CampanaCasino.desde_datos(campana.a_datos())
	var ignacio := _ignacio(copia)
	assert_not_null(ignacio)
	assert_eq(copia.impedimento("eliminar", ignacio), CampanaCasino.RECHAZO_IGNACIO)

func test_partida_anterior_sin_identidad_protege_la_mascara_de_diez_ganada() -> void:
	var campana := _con_ignacio()
	var ignacio := _ignacio(campana)
	campana.historia.erase("ignacio.carta")
	assert_true(campana.es_ignacio(ignacio))
	var mascara := FabricaCartas.crear_carta(Palos.MASCARAS, 10)
	campana.baraja.append(mascara)
	assert_false(campana.es_ignacio(mascara), "Una Máscara de diez del mazo inicial no es Ignacio")

func test_vitrina_habla_por_momento_y_no_cobra_sin_fichas() -> void:
	var juego = _casino()
	juego._entregar()
	var campana: CampanaCasino = juego.campana
	campana.saldo = 30
	juego.tienda()
	var vitrina: VitrinaGabinete = juego.vitrina
	var lineas: Dictionary = GuionCasino.TIENDA_TALLER.lineas.restauradora
	var reloj: CartaEnPartida = campana.baraja.filter(func(c): return c.definicion.palo == Palos.RELOJES and c.definicion.valor_impreso > 1)[0]
	vitrina._elegir("bajar")
	vitrina._elegir_carta(reloj)
	vitrina._confirmar()
	assert_eq(campana.transacciones_gabinete, 1)
	var primera: String = vitrina.confirmacion.text.split("\n")[0]
	assert_has(lineas.bajar_reloj, primera.trim_prefix("Restauradora: "), "Un Reloj recortado tiene su línea")
	assert_eq(VitrinaGabinete.momento("eliminar", FabricaCartas.crear_carta(Palos.MASCARAS, 4)), "retirar_mascara")
	assert_eq(VitrinaGabinete.momento("subir", reloj), "subir")
	assert_eq(VitrinaGabinete.momento("corona", null), "compra")
	campana.saldo = 0
	vitrina._elegir("corona")
	vitrina._confirmar()
	assert_eq(campana.transacciones_gabinete, 1, "Sin fichas no hay transacción")
	assert_has(lineas.sin_fichas, vitrina.confirmacion.text.trim_prefix("Restauradora: "))

func test_vitrina_rechaza_a_ignacio_con_la_voz_del_taller() -> void:
	var juego = _casino()
	juego._entregar()
	var campana: CampanaCasino = juego.campana
	campana.superadas = 3
	campana.saldo = 30
	campana.atender("decision:m3:en_la_baraja")
	juego.tienda()
	var vitrina: VitrinaGabinete = juego.vitrina
	vitrina._elegir("eliminar")
	vitrina._elegir_carta(_ignacio(campana))
	assert_eq(vitrina.confirmacion.text, "Restauradora: " + CampanaCasino.RECHAZO_IGNACIO)
	vitrina._confirmar()
	assert_eq(campana.transacciones_gabinete, 0)
	assert_not_null(_ignacio(campana), "Ignacio sigue en la baraja")

# --- I10-05 · M1 forzada ---

func test_m1_forzada_al_tomar_asiento_sin_preguntar() -> void:
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	var campana: CampanaCasino = juego.campana
	campana.superadas = 1
	juego.entrar("recaudador")
	assert_false(juego._ofrecer_garantia(), "Hablar sin preguntar no fuerza M1")
	juego._solicitud("tomar_asiento")
	assert_true(juego.cinematica.activa, "Antes del reparto se lee la página de Ignacio")
	assert_false(is_instance_valid(juego.mesa), "Aún no se reparte")
	assert_true(juego.historia.conversacion.resource_name.ends_with("#garantia_forzada"))
	_recorrer(juego.historia, 20)
	await get_tree().process_frame
	assert_true(campana.cumple("historia:garantia"), "La página fija la garantía")
	assert_eq(juego.historia.conversacion, Eventos.ESCENAS["m1"], "Después llega M1")
	_recorrer(juego.historia, 20)
	await get_tree().process_frame
	assert_true(campana.historia.has("decision.m1"))
	assert_true(is_instance_valid(juego.mesa), "Tras decidir, se reparte")

func test_m1_no_se_repite_y_la_pagina_leida_sobrevive_al_guardado() -> void:
	var campana := _campana_recibida()
	campana.superadas = 1
	campana.atender("historia:garantia")
	var copia := CampanaCasino.desde_datos(campana.a_datos())
	assert_true(GuionCasino.condicion("historia:lore.garantia", "recaudador", copia), "Con la página leída no se fuerza otra vez")
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	juego.campana.superadas = 1
	juego.campana.atender("decision:m1:rechazar")
	juego.entrar("recaudador")
	juego._solicitud("tomar_asiento")
	assert_false(juego.cinematica.activa, "Con M1 decidida, «Tomar asiento» va a la mesa")
	assert_true(is_instance_valid(juego.mesa))

func test_escena_forzada_termina_tras_responder() -> void:
	var escena := GuionCasino.garantia_forzada()
	assert_eq(escena.inicio(Callable()), "garantia_forzada")
	assert_eq(escena.siguiente("garantia_forzada"), "garantia_1")
	assert_eq(escena.intervencion("garantia_1").solicitud, "historia:garantia")
	for respuesta in ["garantia_miente", "garantia_silencio", "garantia_gano"]:
		assert_eq(escena.siguiente(respuesta), "", respuesta)
	assert_true(_dialogo("recaudador").intervencion("garantia_miente").has("siguiente"), "El recurso original no cambia")

# --- I10-05 · continuidad ---

func test_m3_tiene_tres_inicios_segun_la_vitrina() -> void:
	var m3 := _dialogo("m3")
	var campana := _campana_recibida()
	assert_eq(m3.inicio(_evaluar(campana)), "inicio_sin_vitrina")
	assert_eq(m3.siguiente("inicio_sin_vitrina"), "inicio_sin_vitrina_2")
	campana.atender("historia:vio_vitrina")
	assert_eq(m3.inicio(_evaluar(campana)), "inicio_vio")
	campana.atender("historia:coleccionista.prometio")
	assert_eq(m3.inicio(_evaluar(campana)), "inicio")
	assert_eq(_dialogo("coleccionista").intervencion("vitrina_devuelva").solicitud, "historia:coleccionista.prometio")
	for id in ["inicio", "inicio_vio", "inicio_sin_vitrina_2"]:
		assert_eq(m3.siguiente(id), "oferta", id)

func test_el_ano_de_benavides_se_explica_y_se_reconoce() -> void:
	var m2 := _dialogo("m2")
	assert_eq(m2.siguiente("oferta"), "oferta_mesa")
	assert_eq(m2.intervencion("oferta_mesa").decision, "moral")
	assert_true(m2.intervencion("oferta_mesa").texto.contains("doce en lugar de once"))
	assert_true(m2.intervencion("frio_ano").texto.ends_with("Lo gastaré en la mesa de la Coleccionista."))
	var coleccionista := _dialogo("coleccionista")
	var campana := _campana_recibida()
	campana.superadas = 2
	campana.historia["vio_vitrina"] = "si"
	assert_eq(coleccionista.siguiente("asiento", _evaluar(campana, "coleccionista")), "asiento_tras")
	campana.superadas = 2
	assert_true(campana.atender("decision:m2:aceptar"))
	assert_eq(campana.campanadas_de_regla("coleccionista"), 12)
	assert_eq(coleccionista.siguiente("asiento", _evaluar(campana, "coleccionista")), "asiento_ano")
	assert_eq(coleccionista.siguiente("asiento_ano", _evaluar(campana, "coleccionista")), "asiento_tras")
	assert_eq(GuionCasino.formatear("{campanadas}", "coleccionista", campana), "12")
	var reaccion := (load("res://datos/reacciones/reacciones.tres") as ReaccionesCrupier).linea("coleccionista", "sentarse_ano")
	assert_true(reaccion.begins_with("«Doce campanadas."), reaccion)

func test_m4_no_toco_nada_cuenta_los_anos() -> void:
	var m4 := _dialogo("m4")
	assert_eq(m4.siguiente("ninguna"), "ninguna_anos")
	assert_eq(m4.siguiente("ninguna_anos"), "ninguna_cuento")
	assert_eq(m4.siguiente("ninguna_cuento"), "adios")
	var campana := _campana_recibida()
	campana.gastadas = 23
	var texto := GuionCasino.formatear(m4.intervencion("ninguna_anos").texto, "dueno", campana)
	assert_true(texto.contains("Son 23 años. Corvera los ha vivido sin ti."), texto)

func test_corvera_leonor_y_farolero() -> void:
	var prologo := _dialogo("prologo")
	assert_eq(prologo.siguiente("p2_3"), "p2_corvera")
	assert_eq(prologo.siguiente("p2_corvera"), "p2_4")
	assert_true(prologo.intervencion("p4_1").texto.contains("muelle viejo de Corvera"))
	var campana := _campana_recibida()
	var victoria := GuionCasino.linea_crupier("victoria", "recaudador", campana)
	assert_true(victoria.contains("a nombre de una tal Leonor"), victoria)
	var e3 := _dialogo("e3")
	assert_eq(e3.siguiente("nombre"), "cuenta")
	assert_eq(e3.siguiente("cuenta"), "precio")
	var e4 := _dialogo("e4")
	assert_eq(e4.siguiente("alba", _evaluar(campana)), "verdad")
	campana.historia["farolero"] = "ignoro"
	assert_eq(e4.siguiente("alba", _evaluar(campana)), "verdad_ignorado")
	assert_eq(e4.siguiente("verdad_ignorado"), "verdad_minuto")
	assert_true(_dialogo("anfitriona").intervencion("entrega").texto.contains("hay una muchacha en el mostrador"))

func test_reacciones_nuevas_a_reliquias_y_lente() -> void:
	var reacciones: ReaccionesCrupier = load("res://datos/reacciones/reacciones.tres")
	var esperadas := {"custodio": ["corona", "moneda"], "recaudador": ["lente", "corona", "prudente", "moneda"],
		"coleccionista": ["lente", "prudente", "moneda", "corona"], "dueno": ["lente", "corona", "prudente", "moneda"]}
	for jefe in esperadas:
		for id in esperadas[jefe]:
			assert_false(reacciones.linea(jefe, id).is_empty(), "%s · %s" % [jefe, id])
	assert_eq(reacciones.largas(), PackedStringArray())
