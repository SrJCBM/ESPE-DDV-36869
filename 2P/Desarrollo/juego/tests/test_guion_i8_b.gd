extends GutTest
## I8, segunda parte: cotejo del guion v5 (I8-01), firma del nombre (I8-08), panel de cierre con
## resumen y los efectos «tic» y «pajaros».

const FirmaInvitacion := preload("res://casino/interfaz/firma/firma_invitacion.gd")
const VitrinaGabinete := preload("res://casino/interfaz/vitrina/vitrina_gabinete.gd")

var _ruta_previa := ""

func before_all() -> void:
	_ruta_previa = AjustesJuego.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_previa

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_guion_i8_b.cfg"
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

static func _dialogo(id: String) -> Conversacion:
	return load("res://datos/dialogos/%s.tres" % id)

## Textos que se leen sin elegir desde `inicio`, siguiendo las condiciones de la campaña.
static func _textos(conversacion: Conversacion, desde: String, campana: CampanaCasino, sala := "") -> String:
	var evaluar := func(c: String) -> bool: return GuionCasino.condicion(c, sala, campana)
	var textos := PackedStringArray()
	var id := desde
	while not id.is_empty() and textos.size() < 40:
		textos.append(str(conversacion.intervencion(id).get("texto", "")))
		id = conversacion.siguiente(id, evaluar)
	return " | ".join(textos)

# --- I8-01 · cotejo del texto ---

func test_victorias_completas_del_guion() -> void:
	var campana := CampanaCasino.new()
	campana.superadas = 3
	var sin_motivo := GuionCasino.linea_crupier("victoria", "coleccionista", campana)
	assert_false(sin_motivo.contains("tu maestro abrió los ojos"), "Sin motivo, la Coleccionista no habla del maestro")
	campana.historia["motivo"] = "ignacio"
	var con_motivo := GuionCasino.linea_crupier("victoria", "coleccionista", campana)
	assert_true(con_motivo.begins_with("«700…"), con_motivo)
	assert_true(con_motivo.ends_with("No sé si pidiendo perdón o pidiendo que perdieras.»"), con_motivo)
	var dueno := GuionCasino.linea_crupier("victoria", "dueno", campana)
	assert_true(dueno.ends_with("escucha una última oferta.»"), dueno)
	assert_eq(_dialogo("dueno").intervencion("revisita").texto, "«Sigues aquí. La verja no se cerrará por esperar un poco. Ya no.»")

func test_preguntas_nuevas_de_coleccionista_y_dueno() -> void:
	var campana := CampanaCasino.new()
	var evaluar := func(c: String) -> bool: return GuionCasino.condicion(c, "dueno", campana)
	var textos := func(conversacion: Conversacion, id: String) -> Array:
		return conversacion.opciones(id, evaluar).map(func(o: Dictionary) -> String: return o.texto)
	assert_false(textos.call(_dialogo("dueno"), "preguntas").has("¿Usted puede perder?"))
	campana.historia["anfitriona_puede_salir"] = "si"
	assert_true(textos.call(_dialogo("dueno"), "preguntas").has("¿Usted puede perder?"))
	assert_eq(_dialogo("anfitriona").intervencion("respuesta_7").solicitud, "historia:anfitriona_puede_salir")
	assert_false(textos.call(_dialogo("dueno"), "preguntas_revisita").has("¿Por qué no se despide usted de ella?"))
	campana.historia["decision.m4"] = "propias"
	assert_true(textos.call(_dialogo("dueno"), "preguntas_revisita").has("¿Por qué no se despide usted de ella?"))
	for destino in ["vitrina", "liberado", "en_la_baraja"]:
		campana.historia["ignacio.destino"] = destino
		var opciones := _dialogo("coleccionista").opciones("preguntas_revisita", evaluar)
		var ferrer := opciones.filter(func(o: Dictionary) -> bool: return o.texto == "¿Qué hará con el sitio de Ferrer?")
		assert_eq(ferrer.size(), 1, destino)
		assert_eq(ferrer[0].ir, "pos_ferrer_" + destino)

func test_eventos_y_decisiones_restaurados() -> void:
	var campana := CampanaCasino.new()
	assert_string_ends_with(_dialogo("e1").intervencion("mateo").texto, "Creo que le recuerdas al mayor.")
	assert_eq(_dialogo("e1").intervencion("salir_tos").texto, "Ve.")
	assert_string_contains(_textos(_dialogo("e2"), "voz", campana), "desde muy lejos: | «Yo también salí")
	assert_string_starts_with(_dialogo("e3").intervencion("pena").texto, "No lo sientas.")
	assert_string_contains(_dialogo("m2").intervencion("oferta").texto, "un año. Uno. No lo quiero.")
	assert_eq(_dialogo("m3").intervencion("polvo_furia").texto, "Una pieza de diez. Hecha polvo. Vete de mi sala.")
	assert_eq(_dialogo("m3").intervencion("baraja_deleite").texto, "Ahora sí te pareces a nosotros.")
	assert_eq(_dialogo("m3").intervencion("cristal_hastio").texto, "Qué cruel. Me gusta.")
	assert_eq(_dialogo("m3").opciones("hija", func(_c: String) -> bool: return true).size(), 3)
	# El farolero cuenta toda la verdad antes de las opciones.
	assert_string_contains(_textos(_dialogo("e4"), "alba", campana), "Muchacho. ¿Sigues ahí? Te debo una verdad. | No te guié por bondad.")

func test_e4_sombra_reprocha_solo_lo_que_hiciste() -> void:
	var campana := CampanaCasino.new()
	campana.historia = {"decision.m1": "firmar", "ignacio.destino": "vitrina"}
	var texto := _textos(_dialogo("e4"), "sombra", campana)
	assert_string_contains(texto, "Cobraste al cadete. | Dejaste a tu maestro donde estaba. | Has aprendido")
	assert_false(texto.contains("notario"))
	campana.historia = {"decision.m2": "aceptar", "ignacio.destino": "en_la_baraja"}
	texto = _textos(_dialogo("e4"), "sombra", campana)
	assert_string_contains(texto, "Aceptaste el año del notario. | Has aprendido")
	assert_false(texto.contains("cadete") or texto.contains("maestro donde"))

func test_pensarlo_un_momento_tiene_respuesta() -> void:
	var oferta := _dialogo("anfitriona").opciones("oferta", func(_c: String) -> bool: return true)
	var pensar := oferta.filter(func(o: Dictionary) -> bool: return o.texto == "Pensarlo un momento")
	assert_eq(pensar[0].ir, "pensar")
	assert_eq(_dialogo("anfitriona").intervencion("pensar").texto, "«Tómate tu tiempo. Aquí sobra.»")

func test_notas_nuevas_con_su_ilustracion() -> void:
	var campana := CampanaCasino.new()
	for clave in ["jugadores", "pasillo_custodio", "pasillo_recaudador"]:
		var escena := NotasCasino.escena(clave, campana)
		assert_not_null(escena, clave)
		var fondo: String = escena.intervencion("nota").fondo
		assert_true(ResourceLoader.exists("res://historia/ilustraciones/%s.webp" % fondo), fondo)
	assert_eq(NotasCasino.escena("pasillo_custodio", campana).intervencion("nota").fondo, "nota_pendulo_grande")
	var juego = _casino()
	juego.entrar("vestibulo")
	var notas: Array = juego.exploracion.puntos.filter(func(p: Dictionary) -> bool: return p.tipo == "nota")
	assert_eq(notas.size(), 2, "El reloj y los jugadores")
	juego._entregar()
	juego.entrar("pasillo_custodio", "vestibulo")
	notas = juego.exploracion.puntos.filter(func(p: Dictionary) -> bool: return p.tipo == "nota")
	assert_eq(notas.size(), 1)
	assert_eq(notas[0].accion, "Examinar el péndulo grande")
	juego.interactuar(notas[0])
	assert_true(juego.cinematica.activa, "La nota del pasillo abre su ilustración")

func test_vitrina_habla_sin_repetir_y_avisa_sin_saldo() -> void:
	var juego = _casino()
	juego._entregar()
	juego.campana.saldo = 0
	juego.tienda()
	var vitrina: VitrinaGabinete = juego.vitrina
	# I10-01: habla la Restauradora, con su nombre.
	assert_true(vitrina.confirmacion.text.begins_with("Restauradora: «"), vitrina.confirmacion.text)
	var anterior: String = vitrina.confirmacion.text
	for i in range(12):
		var nueva := vitrina.linea_apertura()
		assert_ne(nueva, anterior, "No repite la línea anterior")
		anterior = nueva
	vitrina._elegir("corona")
	var sin_fichas: Array = GuionCasino.TIENDA_TALLER.lineas.restauradora.sin_fichas
	assert_has(sin_fichas, vitrina.confirmacion.text.trim_prefix("Restauradora: "))

# --- I8-08 · firma del nombre ---

func test_limpiar_nombre_largo_tildes_y_marcas() -> void:
	assert_eq(FirmaInvitacion.limpiar("  José   Ñúñez ", "Klein"), "José Ñúñez")
	assert_eq(FirmaInvitacion.limpiar("Maximiliano-Bartolomé", "Klein").length(), FirmaInvitacion.MAXIMO)
	assert_eq(FirmaInvitacion.limpiar("{nombre}", "Klein"), "nombre", "Sin llaves que el guion tome por marcas")
	assert_eq(FirmaInvitacion.limpiar("   ", "Klein"), "Klein")
	assert_eq(FirmaInvitacion.limpiar("O'Connor", "Moretti"), "O'Connor")

func test_firma_sustituye_el_nombre_y_sobrevive() -> void:
	var juego = _casino()
	var firma: FirmaInvitacion = juego.firma
	firma.abrir(true)
	assert_eq(firma.nombre.text, "", "Los campos empiezan vacíos")
	assert_eq(firma.apellido.text, "")
	assert_true(firma.nombre.has_focus())
	firma.nombre.text = "Ágata"
	firma.apellido.text = "Villalobos-Iturriaga"
	watch_signals(firma)
	juego.guardado_activo = true
	firma.firmar()
	assert_signal_not_emitted(firma, "firmada")
	firma.boton_confirmar.pressed.emit()
	juego.guardado_activo = false
	assert_signal_emitted(firma, "firmada")
	assert_false(firma.visible)
	assert_eq(juego.campana.nombre, "Ágata")
	assert_eq(juego.campana.apellido, "Villalobos-Iturr")
	assert_eq(GuionCasino.formatear("D. {nombre} {apellido}", "", juego.campana), "D. Ágata Villalobos-Iturr")
	assert_eq(AjustesJuego.protagonista().nombre, "Ágata", "La próxima firma lo trae escrito")
	# El nombre viaja con la partida guardada y con el intento siguiente.
	var copia := CampanaCasino.desde_datos(juego.campana.a_datos())
	assert_eq(copia.nombre, "Ágata")
	juego._intento_en_blanco()
	assert_eq(juego.campana.nombre, "Ágata")

func test_firmar_en_blanco_da_el_nombre_del_guion() -> void:
	var juego = _casino()
	var firma: FirmaInvitacion = juego.firma
	firma.abrir(true)
	firma.firmar()
	assert_string_contains(firma._confirmacion.cuerpo.text, "Firmarás como Klein Moretti")
	firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Klein", "Moretti"])
	# I10-07: con un solo campo no se firma; ya no se completa con el apellido del guion.
	firma.abrir(true)
	firma.nombre.text = "Lía"
	firma.firmar()
	assert_false(firma._velo_confirmacion.visible, "Sin apellido no se abre la confirmación")
	assert_true(firma.firma_incompleta())

func test_firma_con_mando_b_vuelve_al_menu() -> void:
	var juego = _casino()
	var firma: FirmaInvitacion = juego.firma
	juego.abrir_firma()
	firma.nombre.text = "Lía"
	assert_eq(juego.pantallas.superior(), &"firma")
	var cancelar := InputEventJoypadButton.new()
	cancelar.button_index = JOY_BUTTON_B
	cancelar.pressed = true
	firma._unhandled_input(cancelar)
	assert_false(firma.visible, "B deja la firma sin firmar (H-05)")
	assert_true(juego.menu.visible, "y vuelve al menú de inicio")
	assert_false(juego.cinematica.activa, "sin empezar el prólogo")

func test_cancelar_confirmacion_devuelve_el_foco_a_la_firma() -> void:
	var juego = _casino()
	var firma: FirmaInvitacion = juego.firma
	firma.abrir(true)
	firma.nombre.text = "Lía"
	firma.apellido.text = "Soto" # I10-07: la firma propia lleva los dos campos.
	watch_signals(firma)
	firma.boton_firmar.pressed.emit()
	assert_false(firma._ayuda.visible, "La confirmación no anuncia que se volverá al menú")
	assert_true(firma._boton_editar.has_focus())
	var cancelar := InputEventJoypadButton.new()
	cancelar.button_index = JOY_BUTTON_B
	cancelar.pressed = true
	firma._unhandled_input(cancelar)
	assert_true(firma.visible)
	assert_true(firma.boton_firmar.has_focus())
	assert_string_contains(firma._ayuda.text, Acciones.glifo_mando(JOY_BUTTON_B))
	assert_eq(firma.nombre.text, "Lía")
	assert_signal_not_emitted(firma, "confirmada")

func test_aviso_de_sala_cierra_con_circulo_o_escape() -> void:
	var juego = _casino()
	juego.menu.hide()
	var mando := InputEventJoypadButton.new()
	mando.button_index = JOY_BUTTON_B
	mando.pressed = true
	var teclado := InputEventKey.new()
	teclado.keycode = KEY_ESCAPE
	teclado.pressed = true
	for evento in [mando, teclado]:
		juego._aviso_puerta("Puerta", "La puerta está cerrada.")
		assert_true(juego.visitante.bloqueado)
		get_viewport().push_input(evento)
		assert_false(juego.dialogo.visible)
		assert_false(juego.visitante.bloqueado)

func test_firma_en_blanco_conserva_el_nombre_y_puede_restaurarse() -> void:
	var juego = _casino()
	var firma: FirmaInvitacion = juego.firma
	# Primer viaje: en blanco es Klein Moretti y no hay botón de restaurar.
	firma.abrir(true)
	assert_false(firma.boton_restaurar.visible)
	firma.boton_firmar.pressed.emit()
	firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Klein", "Moretti"])
	# Viajes siguientes: en blanco conserva el nombre firmado; el marcador lo recuerda.
	firma.abrir(true, {"nombre": "Lía", "apellido": "Soto"})
	assert_eq(firma.nombre.text, "", "Los campos siguen empezando vacíos")
	assert_eq(firma.nombre.placeholder_text, "Lía")
	assert_true(firma.boton_restaurar.visible)
	firma.boton_firmar.pressed.emit()
	firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Lía", "Soto"])
	# «Restaurar el nombre original» escribe Klein Moretti y deja el foco en Firmar.
	firma.abrir(true, {"nombre": "Lía", "apellido": "Soto"})
	firma.boton_restaurar.pressed.emit()
	assert_eq(firma.nombre.text, "Klein")
	assert_true(firma.boton_firmar.has_focus())
	firma.boton_firmar.pressed.emit()
	firma.boton_confirmar.pressed.emit()
	assert_eq([juego.campana.nombre, juego.campana.apellido], ["Klein", "Moretti"])
	# El casino pasa el nombre del viaje anterior al abrir la firma.
	juego.abrir_firma()
	assert_eq(firma.nombre.placeholder_text, "Nombre", "Tras restaurar, el marcador vuelve a ser genérico")

# --- Mejoras abiertas de I8-11 ---

func test_cierre_con_resumen_del_viaje() -> void:
	var juego = _casino()
	juego._entregar()
	juego.campana.superadas = 4
	juego.campana.gastadas = 37
	juego.campana.nombre = "Lía"
	juego.campana.apellido = "Soto"
	juego.campana.historia.merge({"decision.m4": "propias", "ignacio.destino": "liberado", "moral.sombra": "0"}, true)
	juego._mostrar_cierre("a")
	assert_eq(juego.libro.cuerpo.text, "Has salido de la Casa.")
	assert_eq(juego.libro.lista.get_node("SelloFinal").get_child(0).text, "FIN  ·  DESENLACE A")
	var metricas: Control = juego.libro.lista.get_node("MetricasViaje")
	assert_eq(metricas.get_child(0).get_child(0).text, "Lía Soto")
	assert_eq(metricas.get_child(1).get_child(0).text, "37 campanadas gastadas")
	assert_eq(metricas.get_child(2).get_child(0).text, "4 de 4 sellos")
	var texto: String = juego.libro.lista.get_node("ResumenViaje").text
	assert_string_contains(texto, "Ignacio Ferrer descansa")
	assert_string_contains(texto, "Ruta del alba.")
	assert_eq(juego.libro.lista.get_node("CreditosViaje").get_child(0).text, "La Última Mesa · Kenned, Julio y Ariel")
	var estampa := juego.libro.get_node("Estampa") as Control
	assert_eq(estampa.get_node("Veredicto").text, "BUEN FINAL")
	assert_eq(estampa.get_node("Titulo").text, "El amanecer devuelto")
	assert_false(juego.libro.lista.is_visible_in_tree())
	estampa.get_node("Balance").pressed.emit()
	assert_true(juego.libro.lista.is_visible_in_tree())
	assert_lte(juego.libro.size.y, 770.0)
	assert_true(GuionCasino.resumen_final(juego.campana, "c").contains("no presentó la invitación"))

func test_sonidos_nuevos_del_guion() -> void:
	for id in [&"tic", &"pajaros"]:
		assert_true(AudioCasino.SONIDOS.has(id), str(id))
	assert_eq(_dialogo("e1").intervencion("inicio").sonido, "tic")
	assert_eq(_dialogo("e3").intervencion("inicio").sonido, "tic")
	assert_eq(_dialogo("final_a").intervencion("verja").sonido, "pajaros")
