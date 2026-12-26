extends Control

const CierreViaje := preload("res://casino/interfaz/cierre_viaje.gd")
## Casino explorable: monta las salas, abre cada pantalla y reparte la entrada. El guion vive en
## GuionCasino, las notas en NotasCasino, el estado del intento en CampanaCasino y la pantalla
## que está encima en PilaPantallas; este nodo solo los coordina.

const Visitante := preload("res://casino/exploracion/visitante.gd")
const SalaExplorable := preload("res://casino/exploracion/sala_explorable.gd")
const Libro := preload("res://casino/interfaz/libro.gd")
const VitrinaGabinete := preload("res://casino/interfaz/vitrina/vitrina_gabinete.gd")
const PantallaRecompensa := preload("res://casino/interfaz/recompensa/pantalla_recompensa.gd")
const IndicadorObjetivo := preload("res://casino/interfaz/indicador_objetivo.gd")
const Minimapa := preload("res://casino/interfaz/minimapa.gd")
const HudCampana := preload("res://casino/interfaz/hud/hud_campana.gd")
const CifrasMesa := preload("res://casino/interfaz/cifras_mesa.gd")
const DialogoNovela := preload("res://casino/dialogos/dialogo_novela.gd")
const MenuCasino := preload("res://casino/interfaz/menus/menu_casino.gd")
const VistaBaraja := preload("res://casino/interfaz/baraja/vista_baraja.gd")
const InventarioCampana := preload("res://casino/interfaz/inventario_campana.gd")
const Cinematica := preload("res://casino/dialogos/cinematica.gd")
const FirmaInvitacion := preload("res://casino/interfaz/firma/firma_invitacion.gd")
## Lienzo de diseño; el proyecto lo escala a la ventana (Proyecto › Pantalla › Estirar).
const SesionGuardada := preload("res://casino/sesion_guardada_casino.gd")
const EnrutadorEntrada := preload("res://casino/entrada_casino_ui.gd")
const PresentacionExploracion := preload("res://casino/exploracion/presentacion_exploracion.gd")
const FlujoCinematica := preload("res://casino/dialogos/flujo_cinematica.gd")
const EventosNovela := preload("res://casino/dialogos/eventos_novela.gd")
const EntradaCasual := preload("res://casino/dialogos/entrada_casual.gd")
const EncuentroCasino := preload("res://casino/encuentro_casino.gd")

const BASE := Vector2(1440, 810)

var campana := CampanaCasino.new()
var sala := ""
var pagina := Control.new()
var mundo := Node2D.new()
var decorado := Node2D.new()
## Marcas de interacción, por encima del mundo y debajo de los diálogos.
var capa_superior := Node2D.new()
var visitante := Visitante.new()
var libro := Libro.new()
var velo := ColorRect.new()
var _cierre_en_silencio := false
var titulo: Label
var hud := HudCampana.new()
var pista: Label
var _transiciones := preload("res://casino/interfaz/transiciones_exploracion.gd").new()
var exploracion := SalaExplorable.new(decorado, capa_superior)
var mesa: MesaUI
var audio := AudioCasino.new()
var indicador_objetivo := IndicadorObjetivo.new()
var minimapa := Minimapa.new()
var vitrina := VitrinaGabinete.new()
var globo := GloboConsejo.new()
var recompensa := PantallaRecompensa.new()
var dialogo := DialogoNovela.new()
## Escena de cinemática (prólogo, llegada al vestíbulo): pantalla completa con fundidos.
var cinematica := Cinematica.new()
var firma := FirmaInvitacion.new()
## Su diálogo; solo se deja con «Saltar».
var historia: Control:
	get: return cinematica.dialogo
## Lo que sigue al terminar la cinemática en curso.
var _flujo_cinematica := FlujoCinematica.new()
var _presentacion_exploracion := PresentacionExploracion.new()
var piloto := RegistroPiloto.actual
var _aviso_guardado := Libro.new()
var _velo_guardado := ColorRect.new()
var _foco_previo_guardado: Control
var _cargando := false
var _guardado_fallido := false
## Lo que el fallo de guardado dejó a medias: su acción y el rótulo para hacerla sin guardar.
var _accion_sin_guardar := Callable()
var _rotulo_sin_guardar := ""
var menu := MenuCasino.new()
var vista_baraja := VistaBaraja.new()
## Qué pantalla está encima; la única que recibe la entrada.
var pantallas := PilaPantallas.new()
## Guardado automático de la campaña (I5). Solo se activa cuando el casino es la escena
## principal, para que las pruebas que montan el casino no toquen la partida de quien juega.
var guardado_activo := false
const VELO_NORMAL := Color(0.015, 0.035, 0.026, 0.66)
## Fondo del cierre (H-04): oscuro y opaco, sin la sala ni el HUD detrás.
const VELO_CIERRE := Color(0.012, 0.02, 0.018, 1.0)

func _ready() -> void:
	# Hasta que entren en el árbol, un Control cuenta como visible.
	menu.visible = false
	vista_baraja.visible = false
	get_window().min_size = Vector2i(1024, 576)
	add_child(audio)
	visitante.pisada.connect(audio.reproducir.bind(&"paso"))
	visitante.movido.connect(actualizar_exploracion)
	var fondo := ColorRect.new()
	fondo.color = Color("0a1915")
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pagina)
	pagina.size = BASE
	pagina.add_child(mundo)
	mundo.position = Vector2(80, 52)
	# Orden por la altura de los pies: el visitante queda detrás de quien está más abajo.
	mundo.y_sort_enabled = true
	decorado.y_sort_enabled = true
	mundo.add_child(decorado)
	mundo.add_child(visitante)
	pagina.add_child(capa_superior)
	capa_superior.position = mundo.position
	# Revisión de pantallas (26 nov 2026): el título del juego queda solo en el menú de inicio.
	titulo = Libro.rotulo("", 26, Libro.PAPEL, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(435, 5)
	titulo.size.x = 570
	pagina.add_child(titulo)
	hud.position = Vector2(982, 6)
	hud.size = Vector2(376, 40)
	pagina.add_child(hud)
	pista = Libro.rotulo("", 19, Color("f7deb0"))
	pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pista.mouse_filter = Control.MOUSE_FILTER_STOP
	pista.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pista.gui_input.connect(_pulsar_pista)
	var cartel := Libro.caja(Color("182b22"), Libro.ORO)
	cartel.set_corner_radius_all(7)
	cartel.border_width_bottom = 2
	cartel.shadow_color = Color(0, 0, 0, 0.48)
	cartel.shadow_size = 3
	pista.add_theme_stylebox_override("normal", cartel)
	pista.hide()
	_transiciones.configurar(pista, BASE)
	pagina.add_child(_transiciones)
	pagina.add_child(pista)
	indicador_objetivo.name = "IndicadorObjetivo"
	pagina.add_child(indicador_objetivo)
	minimapa.size = BASE
	minimapa.alternar_solicitado.connect(_pulsar_plano)
	pagina.add_child(minimapa)
	dialogo.audio = audio
	historia.audio = audio
	pagina.add_child(dialogo)
	dialogo.solicitud.connect(_solicitud)
	dialogo.cerrado.connect(_al_cerrar_dialogo)
	dialogo.formatear = _formatear
	dialogo.sonido.connect(_sonar)
	dialogo.musica_cambiada.connect(_musica_del_guion)
	dialogo.visibility_changed.connect(_actualizar_mezcla_dialogo)
	velo.size = BASE
	velo.color = VELO_NORMAL
	pagina.add_child(velo)
	libro.audio = audio
	vitrina.audio = audio
	pagina.add_child(libro)
	pagina.add_child(vitrina)
	vitrina.cerrada.connect(_cerrar)
	vitrina.producto_consultado.connect(func(id: String) -> void: piloto.evento("consulta", id, campana.saldo))
	vitrina.pieza_consultada.connect(func() -> void:
		if globo.id == "tienda": globo.ocultar())
	pagina.add_child(recompensa)
	recompensa.resuelta.connect(_resolver_recompensa)
	recompensa.cancelada.connect(func(contexto: String) -> void:
		piloto.evento("cancelacion", contexto, campana.saldo))
	recompensa.naipe_volteado.connect(func() -> void: audio.reproducir(&"naipe"))
	pagina.add_child(globo)
	pagina.add_child(cinematica)
	pagina.add_child(firma)
	firma.confirmada.connect(_sonar.bind("sello"))
	firma.firmada.connect(_al_firmar)
	firma.cancelada.connect(_al_cancelar_firma)
	historia.formatear = _formatear
	# Saltar leído (I8): solo la partida real recuerda lo leído; las pruebas leen como antes.
	for novela in [dialogo, historia]:
		novela.lectura = func(clave: String) -> bool: return not guardado_activo or AjustesJuego.linea_leida(clave)
		novela.registrar = func(claves: PackedStringArray) -> void:
			if guardado_activo: AjustesJuego.marcar_leidas(claves)
	historia.musica_cambiada.connect(_musica_del_guion)
	cinematica.solicitud.connect(_solicitud)
	cinematica.sonido.connect(_sonar)
	cinematica.terminada.connect(_fin_cinematica)
	vitrina.compra_realizada.connect(func(_id: String) -> void:
		piloto.compra(_id, campana.saldo, campana.saldo + CampanaCasino.TIENDA.buscar(_id).precio)
		audio.reproducir(&"compra", 1.25)
		_refrescar())
	velo.hide()
	libro.hide()
	add_child(menu)
	menu.audio = audio
	menu.mostrar_inventario = _mostrar_inventario
	menu.intento_activo = _algo_se_pierde
	menu.texto_confirmar = _aviso_volver_al_inicio
	menu.hay_partida = func() -> bool: return guardado_activo and PartidaGuardada.existe()
	menu.entrar.connect(_entrar_desde_menu)
	menu.continuar.connect(_continuar_desde_menu)
	menu.reanudar.connect(_reanudar)
	menu.volver_al_inicio.connect(volver_al_inicio)
	menu.salir.connect(_solicitar_salida)
	menu.movimiento_cambiado.connect(_cambiar_movimiento)
	menu.lectura_cambiada.connect(_configurar_lectura)
	menu.ver_baraja.connect(ver_baraja)
	vista_baraja.audio = audio
	add_child(vista_baraja)
	vista_baraja.cerrada.connect(_baraja_cerrada)
	_presentacion_exploracion.indicador_objetivo = indicador_objetivo
	_presentacion_exploracion.minimapa = minimapa
	_presentacion_exploracion.pista = pista
	_presentacion_exploracion.pantallas = pantallas
	_presentacion_exploracion.visitante = visitante
	_presentacion_exploracion.exploracion = exploracion
	_presentacion_exploracion.mundo = mundo
	_presentacion_exploracion.transiciones = _transiciones
	DispositivoEntrada.cambiado.connect(actualizar_exploracion, CONNECT_DEFERRED)
	_velo_guardado.size = BASE
	_velo_guardado.color = VELO_NORMAL
	_velo_guardado.hide()
	add_child(_velo_guardado)
	_aviso_guardado.hide()
	add_child(_aviso_guardado)
	DispositivoEntrada.cambiado.connect(_registrar_dispositivo)
	piloto.dispositivo()
	_registrar_pantallas()
	_configurar_lectura()
	entrar("entrada")
	_inicio_si_principal.call_deferred()

func _registrar_dispositivo() -> void:
	piloto.dispositivo()

## De la más alta a la más baja. El velo acompaña al libro, la vitrina y la recompensa.
func _registrar_pantallas() -> void:
	pantallas.registrar(&"guardado", func() -> bool: return _aviso_guardado.visible, _aviso_guardado)
	pantallas.registrar(&"menu", func() -> bool: return menu.visible, menu)
	pantallas.registrar(&"firma", func() -> bool: return firma.visible, firma)
	pantallas.registrar(&"baraja", func() -> bool: return vista_baraja.visible, vista_baraja)
	pantallas.registrar(&"cinematica", func() -> bool: return cinematica.activa, cinematica)
	pantallas.registrar(&"mesa", func() -> bool: return is_instance_valid(mesa))
	pantallas.registrar(&"recompensa", func() -> bool: return recompensa.visible, recompensa)
	pantallas.registrar(&"vitrina", func() -> bool: return vitrina.visible, vitrina)
	pantallas.registrar(&"libro", func() -> bool: return libro.visible, libro)
	pantallas.registrar(&"dialogo", func() -> bool: return dialogo.visible, dialogo)
	pantallas.registrar(&"velo", func() -> bool: return velo.visible, velo)
	pantallas.registrar(&"mapa", func() -> bool: return minimapa.ampliado)
	pantallas.cambiada.connect(actualizar_exploracion)
	pantallas.cambiada.connect(_limitar_foco)
	# H-05: una capa que se abre recalcula el foco antes de pedirlo, no al cambiar de pantalla.
	for capa in [_aviso_guardado, menu, vista_baraja, recompensa, vitrina, libro, dialogo, firma, cinematica]:
		capa.visibility_changed.connect(_limitar_foco)
	cinematica.terminada.connect(func(_completa: bool) -> void: pantallas.avisar())

## I7-05: solo la pantalla de arriba admite el foco. Sin esto, la cruceta salía de la pausa hacia
## las cartas de la mesa. Las capas sin control propio (mesa, mapa) dejan todo como estaba.
func _limitar_foco() -> void:
	# La capa abierta que se dibuja más arriba: «Ver baraja» desde la pausa queda sobre el menú.
	# H-05: el libro, el diálogo, la firma y las demás viven en `pagina`; se recorren los dos
	# niveles en orden de dibujo, de arriba abajo.
	var capas: Array = [_aviso_guardado, menu, vista_baraja, recompensa, vitrina, libro, dialogo, firma, cinematica]
	var orden: Array[Node] = []
	for hijo in get_children():
		if hijo == pagina:
			orden.append_array(pagina.get_children())
		orden.append(hijo)
	# La cinemática cuenta mientras está activa, no durante el fundido de salida.
	var abierta := func(nodo: Control) -> bool: return cinematica.activa if nodo == cinematica else nodo.visible
	var capa: Control = null
	for i in range(orden.size() - 1, -1, -1):
		if orden[i] in capas and abierta.call(orden[i]):
			capa = orden[i]
			break
	# Las capas cerradas quedan libres para poder pedir el foco al abrirse.
	for hijo in orden:
		if hijo is Control:
			var libre: bool = capa == null or hijo == capa or hijo.is_ancestor_of(capa) or (hijo in capas and not abierta.call(hijo))
			hijo.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if libre else Control.FOCUS_BEHAVIOR_DISABLED

## El menú de inicio solo aparece al arrancar el juego, no cuando las pruebas montan el casino.
func _inicio_si_principal() -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		guardado_activo = true
		get_tree().auto_accept_quit = false
		abrir_inicio()

func abrir_inicio() -> void:
	menu.abrir("inicio")
	audio.seleccionar_espacio("portada")
	_congelar(true)

## Pausa con la sala libre o en una mano sin nada abierto. Congela sala, mesa y animaciones.
func pausar() -> void:
	if menu.visible:
		return
	guardar() # Conserva también la posición exacta del visitante.
	pantallas.recordar_foco(&"pausa", get_viewport().gui_get_focus_owner())
	menu.abrir("pausa")
	_congelar(true)
	audio.reproducir(&"interfaz")

func _reanudar() -> void:
	menu.cerrar()
	audio.seleccionar_espacio(sala, is_instance_valid(mesa))
	_congelar(false)
	_restaurar_foco()

func _restaurar_foco() -> void:
	EncuentroCasino.restaurar_foco(pantallas, mesa)

func _congelar(congelado: bool) -> void:
	var modo := Node.PROCESS_MODE_DISABLED if congelado else Node.PROCESS_MODE_INHERIT
	pagina.process_mode = modo
	if is_instance_valid(mesa):
		mesa.process_mode = modo
	move_child(menu, -1)
	actualizar_exploracion()

## Vuelve a la pantalla de inicio. Con guardado, la partida queda guardada (una mesa en
## curso vuelve a como estaba al sentarse); sin él, se abandona el intento.
func volver_al_inicio() -> void:
	if _guardar_o_preguntar("Volver al inicio sin guardar", _ir_al_inicio):
		_ir_al_inicio()

func _ir_al_inicio() -> void:
	if campana.recibida or is_instance_valid(mesa):
		var vista := mesa.controlador.proyectar_vista() if is_instance_valid(mesa) else VistaPublicaMesa.new()
		piloto.evento("abandono", sala, campana.saldo, vista.puntos, vista.campanadas)
	_interrumpir_cinematica()
	_quitar_mesa()
	_intento_en_blanco()
	abrir_inicio()

func _algo_se_pierde() -> bool:
	if guardado_activo:
		return is_instance_valid(mesa)
	return campana.recibida or is_instance_valid(mesa)

func _aviso_volver_al_inicio() -> String:
	if guardado_activo:
		return "Se perderá la mano en curso. Al continuar, volverás frente al crupier con lo que tenías al sentarte."
	return "Se perderá el intento actual: la baraja, las fichas y los sellos."

## «Entrar al casino» o «Nueva partida» (ya confirmada): empieza de cero si había partida.
func _entrar_desde_menu() -> void:
	if guardado_activo and PartidaGuardada.existe():
		PartidaGuardada.borrar()
		_intento_en_blanco()
	campana.experiencia_casual = menu.experiencia_casual
	piloto.establecer_modo(campana.experiencia_casual)
	piloto.evento("sala", sala, campana.saldo)
	_reanudar()
	if guardado_activo:
		abrir_firma()

## Firma de la invitación (I8-08) antes del prólogo de una partida nueva.
func abrir_firma() -> void:
	visitante.bloqueado = true
	# H-04: en el primer viaje, en blanco es Klein Moretti; después, el nombre ya firmado.
	var guardado := AjustesJuego.protagonista() if guardado_activo else {"nombre": campana.nombre, "apellido": campana.apellido}
	firma.abrir(AjustesJuego.movimiento_reducido(), guardado)

func _al_cancelar_firma() -> void:
	visitante.bloqueado = false
	abrir_inicio()

func _al_firmar(nombre: String, apellido: String) -> void:
	campana.nombre = nombre
	campana.apellido = apellido
	if guardado_activo:
		AjustesJuego.guardar_protagonista(nombre, apellido)
	visitante.bloqueado = false
	iniciar_prologo()

func _continuar_desde_menu() -> void:
	if not continuar():
		return
	_reanudar()
	if recompensa.visible:
		recompensa.cartas[0].grab_focus()

## Guarda el intento si se puede: con invitación, sin derrota y fuera de una mesa.
func guardar() -> SesionGuardada.Guardado:
	# Un viaje terminado y una carga en curso no escriben una nueva partida.
	if not guardado_activo or _cargando or campana.historia.has("viaje.contado"):
		return SesionGuardada.Guardado.NO_APLICA
	if is_instance_valid(mesa):
		return SesionGuardada.Guardado.APLAZADO
	var resultado := SesionGuardada.guardar(campana, sala, visitante.position)
	_guardado_fallido = resultado == SesionGuardada.Guardado.FALLO
	if _guardado_fallido:
		_mostrar_fallo_guardado.call_deferred()
	return resultado

## Guarda antes de `accion`. Si la escritura falla devuelve false y el aviso ofrece hacerla
## sin guardar: un disco lleno o sin permisos no puede impedir salir del juego.
func _guardar_o_preguntar(rotulo: String, accion: Callable) -> bool:
	if guardar() != SesionGuardada.Guardado.FALLO:
		return true
	_rotulo_sin_guardar = rotulo
	_accion_sin_guardar = accion
	if _aviso_guardado.visible:
		_cerrar_aviso_guardado(false) # Se vuelve a abrir con la opción de esta acción.
	return false

func _seguir_sin_guardar() -> void:
	var accion := _accion_sin_guardar
	_guardado_fallido = false
	_cerrar_aviso_guardado()
	accion.call()

func _mostrar_fallo_guardado() -> void:
	if not _guardado_fallido or _aviso_guardado.visible:
		return
	_abrir_aviso_guardado("Partida sin guardar",
		"Los cambios siguen en esta sesión. Puedes reintentar el guardado sin repetir ninguna decisión.")
	var boton := _aviso_guardado.opcion("Reintentar guardado", _reintentar_guardado)
	Libro.estilizar_primario(boton)
	if _accion_sin_guardar.is_valid():
		_aviso_guardado.opcion(_rotulo_sin_guardar, _seguir_sin_guardar)
	_aviso_guardado.opcion("Volver al juego", _cerrar_aviso_guardado)

func _abrir_aviso_guardado(titular: String, mensaje: String) -> void:
	_foco_previo_guardado = get_viewport().gui_get_focus_owner()
	move_child(_velo_guardado, -1)
	move_child(_aviso_guardado, -1)
	_velo_guardado.show()
	_aviso_guardado.escala_texto = Tipografia.lectura(100) / 100.0
	_aviso_guardado.presentar(titular, mensaje, "", _cerrar_aviso_guardado, 318.0)
	pantallas.avisar()

func _cerrar_aviso_guardado(olvidar_accion := true) -> void:
	if olvidar_accion:
		_accion_sin_guardar = Callable()
	_aviso_guardado.hide()
	_velo_guardado.hide()
	pantallas.avisar()
	if is_instance_valid(_foco_previo_guardado) and _foco_previo_guardado.is_visible_in_tree():
		_foco_previo_guardado.grab_focus()

func _reintentar_guardado() -> void:
	if guardar() != SesionGuardada.Guardado.GUARDADO:
		return
	var accion := _accion_sin_guardar
	_cerrar_aviso_guardado()
	if accion.is_valid():
		accion.call()

func _avisar_recuperacion() -> void:
	_abrir_aviso_guardado("Partida recuperada",
		"Se cargó la copia anterior. Las decisiones posteriores a esa copia pueden requerir repetirse.")
	_aviso_guardado.opcion("Continuar", _cerrar_aviso_guardado)

func _solicitar_salida() -> void:
	if _guardar_o_preguntar("Salir sin guardar", _salir):
		_salir()

func _salir() -> void:
	piloto.evento("salida", sala, campana.saldo)
	piloto.cerrar()
	get_tree().quit()

## Carga la partida guardada. false si no hay ninguna válida.
func continuar() -> bool:
	var sesion := SesionGuardada.cargar()
	if sesion == null:
		return false
	_cargando = true
	campana = sesion.campana
	piloto.establecer_modo(campana.experiencia_casual)
	_cerrar()
	entrar(sesion.sala)
	if sesion.posicion is Vector2:
		visitante.position = sesion.posicion
	if GuionCasino.paso_final_d(campana) == "cierre":
		_reproducir_final()
	elif campana.hay_recompensa():
		_mostrar_recompensa(campana.premio_pendiente, _linea_crupier("victoria") if sala in CampanaCasino.MESAS else "", true)
	_cargando = false
	if sesion.recuperada:
		_avisar_recuperacion.call_deferred()
	return true

func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		if get_tree().current_scene == self and not get_tree().auto_accept_quit:
			_solicitar_salida()
		else:
			guardar()

func _cambiar_movimiento(reducido: bool) -> void:
	if is_instance_valid(mesa):
		mesa.establecer_movimiento_reducido(reducido)
	dialogo.establecer_movimiento_reducido(reducido)
	cinematica.establecer_movimiento_reducido(reducido)
	firma.establecer_movimiento_reducido(reducido)
	if recompensa.visible:
		recompensa.establecer_movimiento_reducido(reducido)
	if reducido:
		_transiciones.reducir()
	_refrescar()

func entrar(destino: String, origen := "") -> void:
	if not CampanaCasino.NOMBRES.has(destino) or not campana.puerta_abierta(destino):
		return
	sala = destino
	if not menu.visible or campana.recibida:
		piloto.evento("sala", sala, campana.saldo)
	audio.seleccionar_espacio(sala)
	visitante.position = exploracion.montar(sala, origen, campana, NotasCasino.titulo(sala))
	if sala == "vestibulo" and not campana.recibida:
		campana.historia["vestibulo.pisado"] = "si"
	_refrescar()
	# P6: la primera vez que se pisa el vestíbulo, una cinemática lleva a la anfitriona.
	if sala == "vestibulo" and guardado_activo and campana.cumple("no:historia:vio_vestibulo"):
		if campana.experiencia_casual:
			campana.atender("historia:vio_vestibulo")
		else:
			reproducir_cinematica.call_deferred(GuionCasino.LLEGADA, _recepcion)

func cercano() -> Dictionary:
	return exploracion.cercano(visitante.position)

## Objetivo, minimapa y pista de la sala. Se recalcula cuando el visitante se mueve o cuando
## una pantalla se abre o se cierra, nunca en cada fotograma.
func actualizar_exploracion() -> void:
	_presentacion_exploracion.presentar(sala, campana)

func _pista(elegido: Dictionary) -> String:
	return PresentacionExploracion.texto_pista(elegido, campana)

func _pulsar_pista(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed:
		var punto := cercano()
		if not pantallas.alguna() and not punto.is_empty():
			pista.accept_event()
			interactuar(punto)

func _pulsar_plano() -> void:
	if pantallas.superior() in [&"", &"mapa"]:
		_alternar_mapa()

## Solo actúa la pantalla de arriba. Las que tienen su propia entrada (menú, mesa, vitrina,
## diálogo…) la resuelven antes, porque son hijas de este nodo; si la pausa llega aquí, pausa.
func _unhandled_input(evento: InputEvent) -> void:
	if _aviso_guardado.visible:
		if evento.is_action_pressed(Acciones.VOLVER):
			_cerrar_aviso_guardado()
		get_viewport().set_input_as_handled()
		return
	var intencion := EnrutadorEntrada.resolver(evento, pantallas.superior(), libro, _cerrar)
	if intencion == &"":
		return
	get_viewport().set_input_as_handled()
	match intencion:
		&"pausa": pausar()
		Acciones.MAPA: _alternar_mapa()
		Acciones.BARAJA:
			if not is_instance_valid(mesa) or not mesa.modal.visible:
				ver_baraja()
		Acciones.INVENTARIO: inventario()
		Acciones.SONIDO: _sonido()
		Acciones.INTERACTUAR:
			var punto := cercano()
			if not punto.is_empty(): interactuar(punto)
		&"cerrar_libro":
			if libro.cierre.is_valid(): libro.cierre.call()
		&"aceptar_libro":
			libro.primero.pressed.emit()

func _alternar_mapa() -> void:
	minimapa.ampliado = not minimapa.ampliado
	visitante.bloqueado = minimapa.ampliado
	_transiciones.mostrar_pista(false, AjustesJuego.movimiento_reducido())
	pantallas.avisar()

func interactuar(p: Dictionary) -> void:
	match p.tipo:
		"anfitriona": _recepcion()
		"tienda": tienda()
		"restauradora": _taller()
		"nota": examinar(p.get("destino", ""))
		"mesa": _presentar_jefe()
		"visitante": _hablar_visitante(p.destino)
		"casa":
			if not campana.recibida:
				reproducir_cinematica(GuionCasino.FINALES["c"], _tras_final_c)
		"salida":
			if campana.superadas == 4:
				audio.reproducir(&"puerta")
				if GuionCasino.paso_final_d(campana) == "cierre" or EventosNovela.visto(campana, "m4"):
					_reproducir_final()
				else:
					_abrir("El primer amanecer", "El portón se abre. Antes de cruzarlo, el Dueño empuja un montón de fichas hacia ti.", "", _cerrar)
					libro.opcion("Escuchar al Dueño", _reproducir_evento.bind("m4", _tras_m4))
			else: _aviso_puerta("La verja del alba", "Falta vencer al Dueño de la Casa.")
		"puerta":
			if p.destino == "entrada" and campana.recibida:
				_aviso_puerta("La puerta de la calle", "Donde estaba la puerta solo queda su contorno grabado en el mármol. No hay picaporte.")
			elif campana.puerta_abierta(p.destino):
				audio.reproducir(&"puerta")
				var origen := sala
				entrar(p.destino, origen)
				_transiciones.cruzar(AjustesJuego.movimiento_reducido())
				_eventos_del_umbral(origen)
				if sala == "tienda":
					_ofrecer_final_d.call_deferred() # I10-02: la charla o la elección al entrar.
			else:
				_aviso_puerta(CampanaCasino.NOMBRES[p.destino], PlanoGaleria.requisito(p.destino))

func _eventos_del_umbral(origen: String) -> void:
	var id := EventosNovela.al_cruzar(campana, origen, sala)
	if not id.is_empty():
		_reproducir_evento(id, _eventos_del_umbral.bind(origen) if EventosNovela.encadena(id) else Callable())

func _reproducir_evento(id: String, despues: Callable) -> void:
	var escena: Conversacion = EventosNovela.ESCENAS[id]
	if campana.experiencia_casual:
		escena = EntradaCasual.interludio(id, escena)
	reproducir_cinematica(escena, _evento_terminado.bind(id, despues))

func _evento_terminado(id: String, despues: Callable) -> void:
	campana.atender("historia:i7." + id)
	guardar()
	if despues.is_valid():
		despues.call()

## Tras M4 (H-01): «Tomaré su lugar» lleva directo al final B. Las otras respuestas devuelven
## el control en la sala del Dueño, que se puede revisitar antes de cruzar el portón (final A).
func _tras_m4() -> void:
	if campana.historia.get("decision.m4", "") == "ocupar":
		_reproducir_final()
	else:
		_cerrar()

## Desenlace tras la oferta del Dueño. Al terminar, o al saltarlo, el cierre.
func _reproducir_final() -> void:
	var final_id := GuionCasino.final_tras_m4(campana)
	reproducir_cinematica(GuionCasino.FINALES[final_id], _mostrar_cierre.bind(final_id))

## Final C: solo si eligió «Volver a casa». Con «Todavía no» vuelve el control en la entrada.
func _tras_final_c() -> void:
	if campana.historia.has("final.c") and not campana.recibida:
		_mostrar_cierre("c")

## Cierre de un final: su nombre, el rótulo «FIN» del guion y un intento nuevo.
func _mostrar_cierre(final_id: String) -> void:
	var titulos := {"propias": "El amanecer devuelto", "todas": "El amanecer robado",
		"ninguna": "El primer amanecer", "ocupar": "La medianoche eterna"}
	var titulo: String = titulos.get(campana.historia.get("decision.m4", "ninguna"), "El primer amanecer")
	if final_id == "d":
		titulo = "La salida de servicio"
	_cierre_en_silencio = final_id == "c"
	if _cierre_en_silencio:
		titulo = "La invitación sin entregar"
		_actualizar_mezcla_dialogo()
		audio.reproducir(&"tic") # Guion §14.3: un tic enorme; después, silencio.
	# H-04: el resumen se calcula antes de contar este viaje, que se cuenta una sola vez.
	var notas := GuionCasino.notas_final(campana, final_id)
	if guardado_activo:
		PartidaGuardada.borrar()
		if not campana.historia.has("viaje.contado"):
			AjustesJuego.sumar_intento()
	campana.historia["viaje.contado"] = "si"
	# Sobre un fondo oscuro limpio, sin HUD ni sala detrás; tras los créditos, el menú.
	_preparar_libro()
	velo.color = VELO_CIERRE
	libro.escala_texto = Tipografia.escala()
	libro.presentar(titulo, GuionCasino.CIERRES[final_id], "", _volver_al_menu_tras_creditos)
	CierreViaje.presentar(libro, final_id, campana, notas)
	var volver := libro.opcion("Volver al menú", _volver_al_menu_tras_creditos)
	Libro.estilizar_primario(volver)
	volver.alignment = HORIZONTAL_ALIGNMENT_CENTER
	volver.custom_minimum_size = Vector2(320, 46) * libro.escala_texto
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estampa := preload("res://casino/interfaz/estampa_final.gd").new()
	estampa.presentar(libro, final_id, str(campana.historia.get("decision.m4", "ninguna")),
		str(campana.historia.get("motivo", "")))

func _volver_al_menu_tras_creditos() -> void:
	_nuevo_intento()
	if guardado_activo:
		abrir_inicio()

func _al_cerrar_dialogo() -> void:
	var ofrece_garantia := sala == "recaudador" and dialogo.conversacion == GuionCasino.CRUPIERES["recaudador"]
	var vuelve_a_la_mesa := dialogo.conversacion.resource_name == GuionCasino.OFERTA_DE_VUELTA and campana.recibida
	_cerrar()
	if ofrece_garantia and not is_instance_valid(mesa):
		_ofrecer_garantia()
	elif vuelve_a_la_mesa:
		entrar("custodio")
		_jugar()

## M1 tras la página de Ignacio. Al hablar con el Recaudador solo se ofrece si Klein ya preguntó
## por su entrada; al tomar asiento (`forzar`), la página se lee antes si faltaba (I10-05).
## La decisión se toma una vez por intento: con `decision.m1`, «Tomar asiento» va a la mesa.
func _ofrecer_garantia(despues := Callable(), forzar := false) -> bool:
	if campana.superadas != 1 or campana.historia.has("decision.m1"):
		return false
	if _condicion("historia:lore.garantia"):
		_reproducir_evento("m1", despues)
		return true
	if not forzar:
		return false
	reproducir_cinematica(GuionCasino.garantia_forzada(), _tras_garantia_forzada.bind(despues))
	return true

func _tras_garantia_forzada(despues: Callable) -> void:
	guardar() # La página ya leída sobrevive al guardado aunque se cierre el juego antes de M1.
	if not _ofrecer_garantia(despues) and despues.is_valid():
		despues.call()

## Abre una conversación en el diálogo de la sala; el visitante queda quieto mientras dure.
func _conversar(conversacion: Conversacion, describir := Callable(), barra_lectura := true) -> bool:
	visitante.bloqueado = dialogo.abrir(conversacion, _condicion, AjustesJuego.movimiento_reducido(), describir, barra_lectura)
	return visitante.bloqueado

func _hablar_visitante(id: String) -> void:
	if id == "tobias" and campana.cumple("historia:tobias.estado=cobrado"):
		_aviso_puerta("Tobías", "Un cadete de porcelana mira la puerta del Custodio. En su mejilla, alguien escribió «saldado».")
		return
	if id == "benavides" and campana.cumple("historia:benavides.estado=cedio_su_año"):
		_aviso_puerta("Benavides", "El notario de porcelana sigue sentado en el banco. Tiene los ojos cerrados.")
		return
	var encuentro := GuionCasino.visitante(id, campana.superadas)
	if encuentro != null and not dialogo.visible and not cinematica.activa:
		_conversar(encuentro)

func _aviso_puerta(titulo_puerta: String, mensaje: String) -> void:
	_conversar(GuionCasino.aviso_puerta(titulo_puerta, mensaje), Callable(), false)

## Conversación con la anfitriona en la escena de diálogos (I4-06); sus líneas son datos.
func _recepcion() -> void:
	visitante.bloqueado = true
	if dialogo.visible or cinematica.activa:
		return
	var conversacion := EntradaCasual.recepcion() if campana.experiencia_casual and not campana.recibida else GuionCasino.ANFITRIONA
	_conversar(conversacion, GuionCasino.describir_opcion)

## Una elección del diálogo pide un cambio; la campaña comprueba si corresponde.
func _solicitud(id: String) -> void:
	if id == "tomar_asiento":
		if sala != "recaudador" or not _ofrecer_garantia(_jugar, true):
			_jugar()
		return
	if id == "abrir_vitrina":
		tienda.call_deferred() # Tras cerrar el diálogo del taller.
		return
	if id == "ver_recuerdo":
		if GuionCasino.RECUERDOS.has(sala) and _condicion("mesa_superada"):
			reproducir_cinematica(GuionCasino.RECUERDOS[sala], _volver_del_recuerdo.bind(sala))
		return
	if id == "historia:prologo_visto" and guardado_activo:
		AjustesJuego.marcar_prologo_visto() # «Saltar prólogo» en los intentos siguientes.
	if campana.atender(id):
		if not id.begins_with("historia:") and not id.begins_with("decision:"):
			audio.reproducir(&"sello")
		_refrescar()
	if id == "historia:final.d":
		guardar()
		_reproducir_final.call_deferred() # Tras cerrar el diálogo del taller.

func _condicion(condicion: String) -> bool:
	return GuionCasino.condicion(condicion, sala, campana)

func _formatear(texto: String) -> String:
	return GuionCasino.formatear(texto, sala, campana)

func _linea_crupier(id: String) -> String:
	return GuionCasino.linea_crupier(id, sala, campana)

## Ajustes de lectura de Opciones para las conversaciones, las cinemáticas y la mesa.
func _configurar_lectura() -> void:
	var ajustes := AjustesJuego.ajustes_dialogo()
	dialogo.configurar(ajustes)
	historia.configurar(ajustes)
	indicador_objetivo.configurar_lectura()
	if is_instance_valid(mesa):
		mesa.comentarios = AjustesJuego.comentarios_crupieres()
		mesa.consejos = AjustesJuego.consejos()

func _sonar(id: String) -> void:
	audio.reproducir(StringName(id))

func _musica_del_guion(_marca: String) -> void:
	_actualizar_mezcla_dialogo()

func _actualizar_mezcla_dialogo() -> void:
	audio.atenuar_para_dialogo(dialogo.visible or cinematica.activa)
	var activo := historia if historia.visible else dialogo
	var marca: String = activo.musica_dramatica if activo.visible else "normal"
	audio.marcar_musica_guion("silencio" if _cierre_en_silencio else marca)

## Examinar una nota: escena de novela visual con la ilustración del objeto y su descripción.
## `nota` elige una de las notas de la sala (los jugadores del vestíbulo); vacía, la de la sala.
func examinar(nota := "") -> void:
	var escena := NotasCasino.escena(nota if not nota.is_empty() else sala, campana)
	if escena != null:
		reproducir_cinematica(escena)

## Prólogo de novela visual antes de la entrada (I5-10). Al terminar o saltarlo, el jugador
## aparece frente a la fachada con el control.
## Motivo del viaje anterior mientras se repite el prólogo; vacío fuera de él.
var _motivo_previo := ""

func iniciar_prologo() -> void:
	# I10-06: una escena que quedó abierta (por ejemplo, pausar en el prólogo y volver al inicio)
	# impedía empezar el prólogo nuevo; el jugador seguía en la línea donde lo dejó.
	_interrumpir_cinematica()
	_olvidar_prologo()
	var prologo := EntradaCasual.prologo() if campana.experiencia_casual else GuionCasino.PROLOGO
	reproducir_cinematica(prologo, _completar_prologo)

## N-7: al repetir el prólogo, sus elecciones se vuelven a tomar; las del intento anterior
## (invitación quemada, farolero) no deben sobrevivir si ahora se elige otra cosa.
func _olvidar_prologo() -> void:
	_motivo_previo = str(campana.historia.get("motivo", ""))
	for clave in GuionCasino.CLAVES_PROLOGO:
		if clave != "prologo_visto":
			campana.historia.erase(clave)

## Al terminar o saltar el prólogo (H-09): las elecciones hechas se conservan y las que faltan
## toman el valor canónico (sin motivo, «taller»). Si se salta un prólogo repetido antes de
## elegir un motivo nuevo, se conserva el del viaje anterior.
func _completar_prologo() -> void:
	if not campana.historia.has("motivo") and not _motivo_previo.is_empty():
		campana.historia["motivo"] = _motivo_previo
	_motivo_previo = ""
	for clave in GuionCasino.PROLOGO_POR_DEFECTO:
		if not campana.historia.has(clave):
			campana.historia[clave] = GuionCasino.PROLOGO_POR_DEFECTO[clave]

## Cierra la cinemática en curso sin ejecutar su continuación (I10-06).
func _interrumpir_cinematica() -> void:
	if not cinematica.activa:
		return
	_flujo_cinematica.descartar()
	cinematica.interrumpir()
	_actualizar_mezcla_dialogo()
	pantallas.avisar()

## Abre una cinemática a pantalla completa; al terminar, vuelve la exploración y se llama a
## `despues` (por ejemplo, la conversación que la continúa).
func reproducir_cinematica(conversacion: Conversacion, despues := Callable()) -> void:
	if cinematica.activa:
		return
	_cerrar()
	visitante.bloqueado = true
	if not _flujo_cinematica.iniciar(cinematica, conversacion, _condicion, despues):
		visitante.bloqueado = false
	_actualizar_mezcla_dialogo()

func _fin_cinematica(_completa: bool) -> void:
	_cerrar()
	_flujo_cinematica.continuar()
	_actualizar_mezcla_dialogo()

func _volver_del_recuerdo(jefe: String) -> void:
	if sala == jefe:
		_conversar(GuionCasino.revisita(jefe))

## Atajo de las pruebas y capturas: la misma solicitud que «Entregar la invitación».
func _entregar() -> void:
	_solicitud("entregar_invitacion")

## Presentación del crupier en la escena de novela visual (I5-10): sus líneas del guion, las
## tres cifras de la mesa encima del cuadro y «Tomar asiento», «Preguntar…» o «Volver».
## Tras vencerlo, la revisita y sus preguntas.
func _presentar_jefe() -> void:
	if dialogo.visible or cinematica.activa:
		return
	if sala == "recaudador" and _ofrecer_garantia():
		return
	var interludio := EventosNovela.al_presentar_mesa(campana, sala)
	if not interludio.is_empty():
		_reproducir_evento(interludio, _presentar_jefe)
		return
	visitante.bloqueado = true
	var conversacion: Conversacion = GuionCasino.CRUPIERES[sala]
	var explicacion_breve := sala == "custodio" and not _condicion("mesa_superada") and campana.experiencia_casual
	if explicacion_breve:
		conversacion = EntradaCasual.custodio(conversacion)
	if not _conversar(conversacion):
		return
	if not explicacion_breve and not _condicion("mesa_superada"):
		var regla := CampanaCasino.MESAS_CAMPANA.de(sala)
		dialogo.poner_anexo(CifrasMesa.new(regla, campana.campanadas_de_regla(sala)))

func _jugar() -> void:
	# Sin poder conservar el estado anterior, sentarse es una decisión del jugador.
	if _guardar_o_preguntar("Jugar sin guardar", _sentarse):
		_sentarse()

func _sentarse() -> void:
	if not campana.iniciar(sala): return
	_cerrar()
	visitante.bloqueado = true
	mesa = EncuentroCasino.crear(campana, _levantarse)
	EncuentroCasino.montar(mesa, self, pagina, audio, sala)
	piloto.iniciar_mesa(campana.lentes)
	mesa.controlador.vista_actualizada.connect(func(vista: VistaPublicaMesa) -> void:
		piloto.cambio(vista, sala, campana.lentes))
	pantallas.avisar()

func _quitar_mesa() -> void:
	if not is_instance_valid(mesa):
		return
	EncuentroCasino.retirar(mesa, pagina)
	mesa = null
	audio.ajustar_tension(false)
	pantallas.avisar()

func _levantarse(victoria: bool, exactos: int) -> void:
	var previo := campana.saldo
	var vista := mesa.controlador.proyectar_vista() if is_instance_valid(mesa) else VistaPublicaMesa.new()
	var premio := campana.cerrar(victoria, exactos)
	piloto.evento("victoria" if victoria else "derrota", sala, campana.saldo,
		vista.puntos, vista.campanadas, previo, premio)
	var ultima_mesa := EncuentroCasino.captura_derrota(victoria, get_viewport())
	_quitar_mesa()
	visitante.bloqueado = false
	audio.seleccionar_espacio(sala)
	_refrescar()
	if victoria:
		var ruta := "Dirígete al portón del norte." if campana.superadas == 4 else "La siguiente sala está abierta."
		var dicho := _linea_crupier("victoria")
		if campana.hay_recompensa():
			_mostrar_recompensa(premio, dicho)
		else:
			var hay_oferta := campana.superadas == 4 and not EventosNovela.visto(campana, "m4")
			_abrir("Mesa superada", "%s\n\n%s" % [dicho, ruta], "", _cerrar)
			CierreViaje.premio(libro, premio)
			var siguiente := libro.opcion("Escuchar al Dueño", _reproducir_evento.bind("m4", _tras_m4)) if hay_oferta else libro.opcion("Continuar", _cerrar)
			Libro.estilizar_primario(siguiente)
	else:
		audio.reproducir(&"derrota", 0.72)
		if guardado_activo:
			PartidaGuardada.borrar()
			AjustesJuego.sumar_intento() # Ecos de la repetición (guion §3).
		var relato := GuionCasino.derrota(sala, campana, ultima_mesa)
		reproducir_cinematica(relato, _tras_derrota.bind(relato))

## La frase de victoria del crupier acompaña la elección; sus preguntas quedan para la revisita.
func _mostrar_recompensa(premio: int, dicho := "", recuperada := false) -> void:
	_preparar_libro()
	recompensa.movimiento_reducido = AjustesJuego.movimiento_reducido()
	var jefe: String = CampanaCasino.MESAS[clampi(campana.superadas - 1, 0, 2)]
	piloto.evento("oferta_recuperada" if recuperada else "oferta", jefe, campana.saldo, 0, 0, -1, premio)
	recompensa.presentar(jefe, dicho, premio, campana.superadas, campana.opciones_recompensa(), campana.baraja, campana.saldo)
	if recompensa.cartas.size() < 3: return
	var primera: Control = recompensa.cartas[0]
	var ultima: Control = recompensa.cartas[-1]
	# El espacio entre la segunda y la tercera carta deja libres el título y el sello postal.
	var segunda: Control = recompensa.cartas[1]
	var borde_derecho := (segunda.position.x + segunda.size.x + ultima.position.x) / 2.0 + 15.0
	var ancla := Rect2(Vector2(borde_derecho, ultima.position.y - 7), Vector2(1, ultima.size.y))
	_consejo("recompensa", Rect2(primera.position, ultima.position + ultima.size - primera.position), ancla)

func _resolver_recompensa(indice: int) -> void:
	var previo := campana.saldo
	if campana.resolver_recompensa(indice):
		var eleccion := "carta" if indice >= 0 else ("fichas" if indice == CampanaCasino.COBRAR_RECOMPENSA else "omitir")
		piloto.evento("recompensa", eleccion, campana.saldo, 0, 0, previo, campana.saldo - previo)
		audio.reproducir(&"naipe" if indice >= 0 else &"interfaz")
		recompensa.hide()
		_cerrar()

func _sonido() -> void:
	if libro.visible:
		return
	_abrir("Sonido", "Ajusta el volumen de cada canal.", "", _cerrar)
	audio.reproducir(&"interfaz")
	var controles := ControlesSonido.new()
	controles.construir(audio)
	libro.lista.add_child(controles)
	var aire := Control.new()
	aire.custom_minimum_size.y = 10
	libro.lista.add_child(aire)
	# O-3: el cierre de Sonido es una pieza acotada, como en Opciones y en el cierre del final.
	var volver := libro.opcion("Volver al casino", _cerrar)
	volver.alignment = HORIZONTAL_ALIGNMENT_CENTER
	volver.custom_minimum_size.x = 320
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

## Tras la derrota (H-04): «Revivir el camino» repite el prólogo abreviado (desde los golpes
## en la puerta del taller) para que se oigan los ecos de P2 y P4; «Nuevo intento», la entrada;
## «Volver ante el Custodio» (I15), directamente su mesa. «Saltar escena» lleva a esta elección.
func _tras_derrota(relato: Conversacion) -> void:
	var reintento := str(campana.historia.get("reintento", ""))
	if reintento.is_empty():
		reproducir_cinematica(GuionCasino.eleccion_tras_derrota(relato), _tras_derrota.bind(relato))
		return
	var tono := str(campana.historia.get("tono", ""))
	_nuevo_intento()
	match reintento:
		"prologo":
			_olvidar_prologo()
			var prologo := EntradaCasual.prologo() if campana.experiencia_casual else GuionCasino.prologo_abreviado()
			reproducir_cinematica(prologo, _completar_prologo)
		"mesa":
			_ofrecer_vuelta(tono)

## Un intento nuevo como los demás: solo omite lo que ya se vio (prólogo, llegada y recepción).
## La pieza se vuelve a elegir y, al cerrar la oferta, Klein se sienta (`_al_cerrar_dialogo`).
func _ofrecer_vuelta(tono: String) -> void:
	campana.historia["vio_vestibulo"] = "si"
	if not tono.is_empty():
		campana.historia["tono"] = tono # De la primera charla depende una línea del final A.
	entrar("vestibulo")
	_conversar(GuionCasino.oferta_de_vuelta(), GuionCasino.describir_opcion)

func _nuevo_intento() -> void:
	if guardado_activo:
		PartidaGuardada.borrar()
	_intento_en_blanco()

## Intento nuevo en memoria, sin tocar la partida guardada.
func _intento_en_blanco() -> void:
	var firmado := AjustesJuego.protagonista() if guardado_activo else {"nombre": campana.nombre, "apellido": campana.apellido}
	var casual := campana.experiencia_casual
	# N-1: el intento nuevo no repite el prólogo; conserva lo que se eligió en él (motivo,
	# farolero…) y completa lo que falte con los valores canónicos.
	var del_prologo := {}
	for clave in GuionCasino.CLAVES_PROLOGO:
		if campana.historia.has(clave):
			del_prologo[clave] = campana.historia[clave]
	campana = CampanaCasino.new()
	campana.experiencia_casual = casual
	campana.historia.merge(del_prologo)
	for clave in GuionCasino.PROLOGO_POR_DEFECTO:
		if not campana.historia.has(clave):
			campana.historia[clave] = GuionCasino.PROLOGO_POR_DEFECTO[clave]
	# La noche se repite con el mismo nombre en la invitación.
	campana.nombre = str(firmado.nombre)
	campana.apellido = str(firmado.apellido)
	_cerrar()
	entrar("entrada")

func _abrir(t: String, mensaje: String, foto: String, volver: Callable) -> void:
	_preparar_libro()
	libro.presentar(t, mensaje, foto, volver)

func _preparar_libro() -> void:
	visitante.bloqueado = true
	velo.show()

func _aviso(t: String, mensaje: String, foto := "") -> void:
	_abrir(t, mensaje, foto, _cerrar)
	libro.opcion("Continuar", _cerrar)

func _cerrar() -> void:
	minimapa.ampliado = false
	globo.ocultar()
	vitrina.hide()
	recompensa.hide()
	dialogo.hide()
	dialogo.poner_anexo(null)
	libro.hide()
	velo.hide()
	velo.color = VELO_NORMAL
	libro.escala_texto = 1.0
	if _cierre_en_silencio:
		_cierre_en_silencio = false
		_actualizar_mezcla_dialogo()
	# Al tomar asiento desde el diálogo, este se cierra con la mesa ya abierta.
	visitante.bloqueado = is_instance_valid(mesa) or cinematica.activa
	_refrescar()

func _refrescar() -> void:
	titulo.text = CampanaCasino.NOMBRES.get(sala, "")
	hud.presentar(campana, AjustesJuego.movimiento_reducido())
	actualizar_exploracion()
	guardar()

func inventario() -> void:
	_preparar_libro()
	libro.presentar("Tus pertenencias", "", "", _cerrar, 390.0)
	_mostrar_inventario(libro.lista)
	if campana.recibida:
		libro.opcion("Ver baraja", ver_baraja)
	libro.opcion("Continuar", _cerrar)

## «Ver baraja» desde el inventario, en exploración o en la pausa durante una mano.
## Al cerrarla, el foco vuelve al botón desde el que se abrió.
func ver_baraja() -> void:
	if not campana.recibida or vista_baraja.visible:
		return
	pantallas.recordar_foco(&"baraja", get_viewport().gui_get_focus_owner())
	if not menu.visible:
		_congelar(true)
	move_child(vista_baraja, -1)
	vista_baraja.abrir(datos_baraja())
	audio.reproducir(&"naipe")

func _baraja_cerrada() -> void:
	if not menu.visible:
		_congelar(false)
	pantallas.restaurar_foco(&"baraja")

## Proyección pública de la baraja; durante una mano, sin delatar las Máscaras.
func datos_baraja() -> Dictionary:
	return campana.proyeccion_baraja(is_instance_valid(mesa))

func _mostrar_inventario(destino: Control) -> void:
	var panel := InventarioCampana.new()
	panel.presentar(campana)
	destino.add_child(panel)

func tienda() -> void:
	if not campana.recibida:
		_aviso("Mostrador cerrado", "Presenta primero tu invitación en el vestíbulo.")
		return
	_preparar_libro()
	piloto.evento("gabinete", "tienda", campana.saldo)
	vitrina.abrir(campana)
	_consejo_tienda.call_deferred() # Tras colocar las fichas de la vitrina.

## El mostrador del Gabinete (I10-01): la Restauradora se presenta o saluda y ofrece su menú;
## «Ver la vitrina» abre la vitrina de siempre.
func _taller() -> void:
	if dialogo.visible or cinematica.activa:
		return
	if not campana.recibida:
		tienda() # Mostrador cerrado hasta entregar la invitación.
		return
	if not _ofrecer_final_d():
		_conversar(GuionCasino.restauradora(campana))

## Final D en el Gabinete (I10-02). La sombra se mira al reproducir la charla: con 2 o más, la
## charla no aparece y no se vuelve a ofrecer en este intento. «Todavía no.» no cierra la opción.
func _ofrecer_final_d() -> bool:
	if sala != "tienda" or dialogo.visible or cinematica.activa:
		return false
	var paso := GuionCasino.paso_final_d(campana)
	if paso == "charla" and campana.ruta_sombra():
		campana.atender("historia:restauradora.sin_charla")
		return false
	if paso == "cierre":
		_reproducir_final()
		return true
	if paso.is_empty():
		return false
	return _conversar(GuionCasino.FINALES["d"])

func _consejo_tienda() -> void:
	if not vitrina.visible or vitrina.hay_seleccion():
		return
	var origen := pagina.get_global_transform().affine_inverse()
	# UI-01: las filas tienen 4 y 3 fichas; el marco abarca todas, también la 4.ª columna.
	var objetos := origen * vitrina.fichas[0].get_global_rect()
	for ficha in vitrina.fichas:
		objetos = objetos.merge(origen * ficha.get_global_rect())
	# A la derecha, sobre el detalle aún vacío, sin tapar el título del gabinete.
	_consejo("tienda", objetos, Rect2(), true)

## Consejo del tutorial en contexto fuera de la mesa: una vez y si Opciones lo permite.
func _consejo(id: String, objetivo: Rect2, ancla := Rect2(), a_la_derecha := false) -> void:
	if not AjustesJuego.consejos() or AjustesJuego.consejos_vistos().has(id):
		return
	AjustesJuego.marcar_consejo(id)
	globo.senalar(id, Consejos.texto(id), objetivo, AjustesJuego.movimiento_reducido(), ancla, a_la_derecha)
