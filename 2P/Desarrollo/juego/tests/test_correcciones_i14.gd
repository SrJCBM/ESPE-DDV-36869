extends GutTest
## Regresiones de la revisión de I14: salida con el guardado roto, consejo sobre la baraja,
## nombre de Vera, frase del final A y sesión LAN.

const Ronda := preload("res://duelo/ronda.gd")
const Sesion := preload("res://duelo/sesion.gd")
const PanelDuelo := preload("res://duelo/panel.gd")
const Estampa := preload("res://casino/interfaz/estampa_final.gd")
const Libro := preload("res://casino/interfaz/libro.gd")
const InventarioCampana := preload("res://casino/interfaz/inventario_campana.gd")
const RUTA := "user://partida_correcciones_i14.json"

var _ruta_partida := ""
var _ruta_ajustes := ""

func before_each() -> void:
	_ruta_partida = PartidaGuardada.ruta
	_ruta_ajustes = AjustesJuego.ruta
	PartidaGuardada.ruta = RUTA
	PartidaGuardada.borrar()
	AjustesJuego.ruta = "user://ajustes_correcciones_i14.cfg"
	AjustesJuego.borrar()

func after_each() -> void:
	if DirAccess.dir_exists_absolute(RUTA + ".tmp"):
		DirAccess.remove_absolute(RUTA + ".tmp")
	PartidaGuardada.borrar()
	PartidaGuardada.ruta = _ruta_partida
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_ajustes
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego._reanudar()
	juego.campana.recibir_invitacion()
	juego.entrar("custodio")
	return juego

## Un directorio con el nombre del temporal hace fallar toda escritura.
func _casino_sin_escritura():
	var juego = _casino()
	juego.guardado_activo = true
	assert_eq(DirAccess.make_dir_absolute(RUTA + ".tmp"), OK)
	return juego

func _opcion(juego, texto: String) -> Button:
	for boton: Button in juego._aviso_guardado.find_children("*", "Button", true, false):
		if boton.text == texto:
			return boton
	return null

func _frames(cantidad: int) -> void:
	for i in cantidad:
		await get_tree().process_frame

func _hasta(condicion: Callable, limite := 120) -> void:
	for i in limite:
		if condicion.call():
			return
		await get_tree().process_frame

# --- Guardado roto

func test_volver_al_inicio_se_puede_hacer_sin_guardar() -> void:
	var juego = _casino_sin_escritura()
	juego.volver_al_inicio()
	await _frames(2)
	assert_false(juego.menu.visible, "Primero se pregunta")
	assert_not_null(_opcion(juego, "Reintentar guardado"))
	var seguir := _opcion(juego, "Volver al inicio sin guardar")
	assert_not_null(seguir)
	seguir.pressed.emit()
	await _frames(2)
	assert_true(juego.menu.visible)
	assert_false(juego._aviso_guardado.visible)

func test_jugar_sin_guardar_abre_la_mesa() -> void:
	var juego = _casino_sin_escritura()
	juego._jugar()
	await _frames(2)
	assert_false(is_instance_valid(juego.mesa))
	_opcion(juego, "Jugar sin guardar").pressed.emit()
	await _frames(2)
	assert_true(is_instance_valid(juego.mesa))
	assert_false(juego._aviso_guardado.visible)

func test_salir_ofrece_hacerlo_sin_guardar_aunque_el_aviso_ya_estuviera_abierto() -> void:
	var juego = _casino_sin_escritura()
	juego.guardar()
	await _frames(2)
	assert_true(juego._aviso_guardado.visible)
	assert_null(_opcion(juego, "Salir sin guardar"), "Un guardado automático no propone salir")
	juego._solicitar_salida()
	await _frames(2)
	assert_not_null(_opcion(juego, "Salir sin guardar"))
	assert_eq(juego._accion_sin_guardar, Callable(juego, "_salir"))
	juego._cerrar_aviso_guardado()
	assert_false(juego._accion_sin_guardar.is_valid(), "Volver al juego olvida la salida")

func test_reintentar_con_exito_completa_la_accion_pendiente() -> void:
	var juego = _casino_sin_escritura()
	juego._jugar()
	await _frames(2)
	assert_eq(DirAccess.remove_absolute(RUTA + ".tmp"), OK)
	juego._reintentar_guardado()
	await _frames(2)
	assert_true(is_instance_valid(juego.mesa))
	assert_true(PartidaGuardada.existe())

# --- Consejo, nombre de Vera y final

func test_el_consejo_se_aparta_al_ver_la_baraja_y_vuelve() -> void:
	var juego = _casino()
	juego._jugar()
	await _frames(3)
	if juego.mesa.modal.visible: # Reglas de la primera mesa.
		juego.mesa.cerrar_modal()
	var globo: GloboConsejo = juego.mesa.globo
	globo.senalar("pedir", "Prueba", Rect2(900, 600, 200, 80), true)
	juego.ver_baraja()
	await _frames(2)
	assert_true(juego.vista_baraja.visible)
	assert_false(globo.visible, "El globo no tapa la baraja")
	juego.vista_baraja.cerrar()
	await _frames(2)
	assert_true(globo.visible, "El consejo vuelve con la mesa")
	juego.ver_baraja()
	globo.ocultar()
	juego.vista_baraja.cerrar()
	await _frames(2)
	assert_false(globo.visible, "Un consejo retirado no reaparece")

func _textos(nodo: Node) -> String:
	var partes := PackedStringArray()
	for l: Label in nodo.find_children("*", "Label", true, false):
		partes.append(l.text)
	return "\n".join(partes)

func test_el_nombre_de_vera_no_se_adelanta() -> void:
	var campana := CampanaCasino.new()
	campana.recibir_invitacion()
	var antes := InventarioCampana.new()
	add_child_autofree(antes)
	antes.presentar(campana)
	assert_false(_textos(antes).contains("Vera"))
	assert_string_contains(_textos(antes), "La Restauradora los vende")
	campana.historia["restauradora_pregunta_3"] = "si"
	var despues := InventarioCampana.new()
	add_child_autofree(despues)
	despues.presentar(campana)
	assert_string_contains(_textos(despues), "Vera los vende")
	var panel := PanelDuelo.new()
	add_child_autofree(panel)
	panel.preparar("practica", null)
	for accion in ["oferta", "carta", "oferta", "cobrar", "retirar"]:
		panel._actuar_leccion_avanzada(accion)
		assert_false(_textos(panel).contains("Vera"), accion)

func test_la_tienda_de_sombreros_solo_aparece_con_el_motivo_del_taller() -> void:
	for motivo in ["taller", "ignacio", "curiosidad", ""]:
		var libro := Libro.new()
		add_child_autofree(libro)
		libro.presentar("El primer amanecer", "", "", func() -> void: pass)
		libro.opcion("Volver", func() -> void: pass)
		var estampa := Estampa.new()
		estampa.presentar(libro, "a", "ninguna", motivo)
		assert_eq(estampa.get_node("Memoria").text.contains("sombreros"), motivo == "taller", motivo)

# --- Duelo LAN

func _par() -> Array[Sesion]:
	var host := Sesion.new()
	var cliente := Sesion.new()
	add_child_autofree(host)
	add_child_autofree(cliente)
	assert_eq(host.crear(0), OK)
	assert_eq(cliente.unirse("127.0.0.1", host.servidor.get_local_port()), OK)
	await _hasta(func() -> bool: return not cliente.datos.is_empty() and not host.datos.is_empty())
	return [host, cliente]

func _empezar(par: Array[Sesion]) -> void:
	par[0].actuar("listo")
	par[1].actuar("listo")
	await _hasta(func() -> bool: return par[0].datos.turno == 0 and par[1].datos.turno == 0)

func test_una_conexion_ajena_no_cierra_la_mesa_que_espera() -> void:
	var host := Sesion.new()
	add_child_autofree(host)
	host.limite_saludo = 0.15
	assert_eq(host.crear(0), OK)
	watch_signals(host)
	var puerto := host.servidor.get_local_port()
	# Una se va, otra calla y otra habla un protocolo distinto.
	for caso in ["fugaz", "muda", "ajena"]:
		var intruso := StreamPeerTCP.new()
		intruso.connect_to_host("127.0.0.1", puerto)
		await _hasta(func() -> bool:
			intruso.poll()
			return intruso.get_status() == StreamPeerTCP.STATUS_CONNECTED)
		if caso == "ajena":
			intruso.put_data("GET / HTTP/1.1\n".to_utf8_buffer())
		elif caso == "fugaz":
			intruso.disconnect_from_host()
		await get_tree().create_timer(0.3).timeout
		assert_false(host.conectada(), caso)
		assert_true(host.servidor.is_listening(), caso)
	assert_signal_not_emitted(host, "cerrada")
	assert_signal_not_emitted(host, "actualizada")
	var cliente := Sesion.new()
	add_child_autofree(cliente)
	cliente.unirse("127.0.0.1", puerto)
	await _hasta(func() -> bool: return not cliente.datos.is_empty())
	assert_true(host.conectada(), "El rival real entra después")
	assert_false(host.servidor.is_listening(), "Solo cabe un rival")

func test_la_despedida_llega_al_rival_antes_de_empezar() -> void:
	var par := await _par()
	watch_signals(par[0])
	var antigua := par[1]
	antigua.mudar(get_tree().root)
	antigua.iniciar_drenaje(true)
	await _hasta(func() -> bool: return not par[0].conectada())
	assert_signal_emitted_with_parameters(par[0], "cerrada", ["Tu rival salió de la sala antes de empezar."])

func test_cerrar_la_ventana_en_pleno_duelo_cuenta_como_abandono() -> void:
	for sale in 2:
		var par := await _par()
		await _empezar(par)
		var queda := par[1 - sale]
		par[sale].get_parent().remove_child(par[sale]) # Lo que ocurre al cerrar el juego.
		await _hasta(func() -> bool: return queda.datos.fin)
		assert_true(queda.datos.fin)
		assert_true(queda.datos.abandono)
		assert_eq(queda.datos.ganador, 1 - sale)
		par[sale].free()

func test_quien_no_juega_no_detiene_el_duelo() -> void:
	var par := await _par()
	await _empezar(par)
	par[0].limite_turno = 0.15
	await _hasta(func() -> bool: return par[0].ronda.mesas[1].partida.manos_resueltas >= 1, 600)
	assert_gte(par[0].ronda.mesas[0].partida.manos_resueltas, 1, "Se cierra la mano del anfitrión")
	assert_gte(par[0].ronda.mesas[1].partida.manos_resueltas, 1, "Y la del invitado")
	assert_true(par[1].conectada())

func test_la_inactividad_no_corre_antes_de_empezar_y_confirma_entre_rondas() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	r.configurar_modo(Ronda.MODO_TRES_RONDAS)
	assert_false(r.resolver_inactividad(), "En el vestíbulo nadie está obligado a empezar")
	r.actuar(0, "listo")
	r.actuar(1, "listo")
	for i in 20:
		assert_true(r.resolver_inactividad())
	assert_eq(r.ronda_actual, 2)
	assert_eq(r.turno, -1)
	r.actuar(0, "listo")
	assert_true(r.resolver_inactividad())
	assert_eq(r.turno, 1, "Empieza la segunda ronda")

func test_la_apertura_se_alterna_en_cada_revancha() -> void:
	var r := Ronda.new()
	add_child_autofree(r)
	r.actuar(0, "listo")
	r.actuar(1, "listo")
	for esperado in [0, 1, 0]:
		assert_eq(r.turno, esperado)
		while not r.fin:
			r.actuar(r.turno, "plantarse")
		r.actuar(0, "revancha")
		r.actuar(1, "revancha")
