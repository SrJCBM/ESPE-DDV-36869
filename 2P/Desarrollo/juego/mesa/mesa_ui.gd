class_name MesaUI
extends Control
## Adaptador visual: toda decisión y cálculo pertenece al controlador. El lienzo mide BASE y el
## proyecto lo escala a la ventana; los atajos se leen del mapa de entrada (Acciones).

const Consultas := preload("res://mesa/interfaz/consultas_mesa.gd")
const Controlador = preload("res://mesa/controlador_mesa.gd")
const Iniciar = preload("res://dominio/comandos/iniciar_mano.gd")
const Pedir = preload("res://dominio/comandos/pedir_carta.gd")
const ComandoPlantarse = preload("res://dominio/comandos/plantarse.gd")
const Devolver = preload("res://dominio/comandos/devolver_llave.gd")
const Lectura = preload("res://mesa/lectura_mesa.gd")
const Piezas = preload("res://mesa/piezas_mesa.gd")
const PlacaRegla := preload("res://mesa/placa_regla.gd")
const Respuesta = preload("res://mesa/respuesta_resultado.gd")
const FranjaPatrones := preload("res://mesa/interfaz/franja_patrones.gd")
const EleccionLlave := preload("res://mesa/interfaz/eleccion_llave.gd")
const RevelacionMano := preload("res://mesa/interfaz/revelacion_mano.gd")
const ManoMesa := preload("res://mesa/interfaz/mano_mesa.gd")
const ModalMesa := preload("res://mesa/interfaz/modal_mesa.gd")
const HudCampana := preload("res://casino/interfaz/hud/hud_campana.gd")
const InventarioMesa := preload("res://mesa/interfaz/inventario_mesa.gd")
const DialCampanadas := preload("res://mesa/interfaz/dial_campanadas.gd")
const C := preload("res://mesa/interfaz/composicion_mesa.gd")
const BASE := Vector2(1440, 810)
## Reacciones del crupier durante la mano (I6-10, guion §9).
const REACCIONES: ReaccionesCrupier = preload("res://datos/reacciones/reacciones.tres")
## Encima del retrato, con la cola hacia su rostro.

signal salir_de_mesa(victoria: bool, exactos: int)
var _tablero := preload("res://mesa/interfaz/tablero_mesa.gd").new()

var campana: CampanaCasino
var audio: AudioCasino
var boton_lente: Button:
	get: return _tablero.boton_lente

@export var conectar_controlador := true
var controlador: ControladorMesa
var _vista := VistaPublicaMesa.new()
## Acceso para las herramientas que consultan la vista en formato de diccionario.
var vista: Dictionary:
	get: return _vista.a_diccionario()
var bocadillo: Control:
	get: return _tablero.bocadillo
## Última línea dicha por disparador, para no repetirla.
var _ultimas_reacciones := {}
var _azar_reacciones := RandomNumberGenerator.new()
## Tutorial en contexto (Consejos): solo cuando el casino lo activa según Opciones.
var consejos := false
var globo: GloboConsejo
## Si es false, la mesa no comenta (Opciones · Comentarios de los crupieres).
var comentarios := true:
	set(activos):
		comentarios = activos
		if not activos and is_instance_valid(bocadillo):
			bocadillo.ocultar()
var lienzo: Control:
	get: return _tablero.lienzo
var boton_iniciar_pedir: Button:
	get: return _tablero.boton_iniciar_pedir
var boton_plantarse: Button:
	get: return _tablero.boton_plantarse
var boton_ayuda: Button:
	get: return _tablero.boton_ayuda
var boton_reiniciar: Button:
	get: return _tablero.boton_reiniciar
var boton_demostracion: Button:
	get: return _tablero.boton_demostracion
var boton_desglose: Button:
	get: return _tablero.boton_desglose
## Abre y cierra la consulta de patrones (I6-04). T hace lo mismo.
var boton_patrones: Button:
	get: return _tablero.boton_patrones
## Patrón cercano junto a la mano, p. ej. «Mano larga · 4/5».
var _cercano: Label:
	get: return _tablero.cercano
var _franja_fondo: Panel:
	get: return _tablero.franja_fondo
var mano: ManoMesa:
	get: return _tablero.mano
var _titulo_estado: Label:
	get: return _tablero.titulo_estado
@warning_ignore("unused_private_class_variable")
var _contador: Label:
	get: return _tablero.contador
var _puntos: Label:
	get: return _tablero.puntos
var _umbral: Label:
	get: return _tablero.umbral
var _lectura: Label:
	get: return _tablero.lectura
var _lectura_titulo: Label:
	get: return _tablero.lectura_titulo
var _explicacion: Label:
	get: return _tablero.explicacion
var _mensaje: Label:
	get: return _tablero.mensaje
@warning_ignore("unused_private_class_variable")
var _subtitulo: Label:
	get: return _tablero.subtitulo
## Sellos y saldo de la campaña (I4-04); solo existe dentro del casino.
var hud: HudCampana:
	get: return _tablero.hud
var modal: ModalMesa:
	get: return _tablero.modal
var movimiento_reducido := false
## Dial de campanadas con el aro que gira al gastar una (I4-05).
var dial: DialCampanadas:
	get: return _tablero.dial
var boleto: TextureRect:
	get: return _tablero.boleto
var tapete: TextureRect:
	get: return _tablero.tapete
var franja_patrones: FranjaPatrones:
	get: return _tablero.franja_patrones
var eleccion_llave: EleccionLlave
var revelacion: RevelacionMano
## Respuesta visual al resolver y aviso del cambio de umbral (respuesta_resultado.gd).
var _respuesta: Respuesta
## La cuenta de puntos en curso, o null si no hay ninguna. Solo la leen las pruebas.
@warning_ignore("unused_private_class_variable")
var _feedback: Tween:
	get: return _respuesta.tween if _respuesta != null else null
## Placa con la regla del crupier sobre el pie del retrato (placa_regla.gd).
@warning_ignore("unused_private_class_variable")
var _regla: PlacaRegla:
	get: return _tablero.placa_regla
@warning_ignore("unused_private_class_variable")
var _regla_texto: Label:
	get: return _tablero.regla_texto
@warning_ignore("unused_private_class_variable")
var _nota_umbral: Label:
	get: return _tablero.nota_umbral

func _ready() -> void:
	_construir()
	if conectar_controlador:
		controlador = Controlador.new()
		if campana != null: controlador.configurar_campana(campana)
		controlador.name = "ControladorMesa"
		add_child(controlador)
		controlador.vista_actualizada.connect(presentar_proyeccion)
		presentar_proyeccion(controlador.proyectar_vista())
	boton_iniciar_pedir.grab_focus()
	_tablero.animar_entrada(movimiento_reducido)
	if debe_mostrar_reglas():
		mostrar_reglas_iniciales.call_deferred()

func activar_audio(servicio: AudioCasino) -> void:
	# El volumen vive en Opciones del menú de pausa (I4-07); V sigue abriendo el panel aquí.
	audio = servicio
	if _respuesta != null:
		_respuesta.audio = servicio
	_tablero.vincular_audio(servicio)

func _sonido() -> void:
	if audio == null or revelacion.activa or modal.visible:
		return
	_abrir_modal("Sonido")
	audio.reproducir(&"interfaz")
	var controles := ControlesSonido.new()
	controles.position = Vector2(36, 110)
	controles.size.x = 680
	modal.contenido.add_child(controles)
	controles.construir(audio, true)
	modal.boton_cerrar()

func _construir() -> void:
	_tablero.construir(self, campana, {
		&"solicitar_reinicio": _solicitar_reinicio, &"mostrar_ayuda": mostrar_ayuda,
		&"solicitar_demostracion": _solicitar_demostracion, &"ver_objetos": _ver_objetos,
		&"usar_lente": _usar_lente, &"mostrar_desglose": mostrar_desglose,
		&"alternar_patrones": alternar_patrones, &"iniciar_o_pedir": _iniciar_o_pedir,
		&"plantarse": _plantarse,
	})
	mano.carta_activada.connect(_activar_carta)
	_tablero.configurar_franja(_puede_resaltar_patrones)
	franja_patrones.detalle_cambiado.connect(_mostrar_detalle_patron)
	franja_patrones.patron_solicitado.connect(_mostrar_patron)
	_respuesta = Respuesta.new(_lectura, _puntos, _umbral)
	_respuesta.boleto = boleto
	add_child(_respuesta)
	eleccion_llave = EleccionLlave.new()
	lienzo.add_child(eleccion_llave)
	eleccion_llave.configurar(lienzo, mano.fila, mano.scroll)
	eleccion_llave.seleccion_cambiada.connect(_cambio_eleccion_llave)
	eleccion_llave.devolucion_solicitada.connect(func(id: String) -> void: _enviar(Devolver.new(id)))
	revelacion = RevelacionMano.new()
	add_child(revelacion)
	revelacion.iniciada.connect(_iniciar_revelacion)
	revelacion.carta_revelada.connect(_mostrar_carta_revelada)
	revelacion.terminada.connect(_pintar_vista)
	modal.name = "Modal"
	modal.foco_requerido.connect(_enfocar_accion_legal)
	lienzo.add_child(modal)
	globo = GloboConsejo.new()
	lienzo.add_child(globo)

func presentar_vista(nueva_vista: Dictionary) -> void:
	presentar_proyeccion(VistaPublicaMesa.new(nueva_vista))

func presentar_proyeccion(nueva_vista: VistaPublicaMesa) -> void:
	revelacion.presentar(_vista, nueva_vista, movimiento_reducido)

func _iniciar_revelacion() -> void:
	globo.ocultar()
	franja_patrones.limpiar()
	eleccion_llave.cancelar(false)
	_titulo_estado.text = "LA CASA REVELA TU MANO"
	_lectura_titulo.text = "REVELANDO"
	_mensaje.hide()
	boton_iniciar_pedir.disabled = true
	boton_iniciar_pedir.modulate.a = 0.65
	boton_plantarse.disabled = false
	Piezas.texto_accion(boton_plantarse, "MOSTRAR RESULTADO", "")

func _mostrar_carta_revelada(indice: int, datos: VistaPublicaMesa.Carta) -> void:
	var reveladas := mano.revelar(indice, datos.a_diccionario())
	if audio != null:
		audio.reproducir(&"mascara", 0.88 + minf(indice * 0.04, 0.24))
	_lectura_titulo.text = "SUMA REVELADA"
	_lectura.text = str(reveladas.suma) + (" + ?" if reveladas.ocultas > 0 else "")
	_explicacion.text = "%s por revelar" % reveladas.ocultas if reveladas.ocultas > 0 else ""

## El comentario vigente se retira al actuar. Solo se muestra la reacción más relevante.
func _reaccionar(previa: Dictionary, nueva: Dictionary) -> void:
	if not is_instance_valid(bocadillo):
		return
	bocadillo.ocultar()
	if not comentarios:
		return
	var crupier: String = campana.activa if campana != null and not campana.activa.is_empty() else "custodio"
	for id in ReaccionesCrupier.disparadores(previa, nueva):
		if id in ["iniciar_mano", "pedir", "plantarse_pronto"] and _azar_reacciones.randf() > 0.35:
			continue
		# I10-05: con el año de Benavides, la Coleccionista nota la campanada de más al sentarse.
		if id == "sentarse" and crupier == "coleccionista" and campana.cumple("historia:benavides.estado=cedio_su_año"):
			id = "sentarse_ano"
		var linea := REACCIONES.linea(crupier, id, str(_ultimas_reacciones.get(id, "")), _azar_reacciones)
		if linea.is_empty():
			continue
		_ultimas_reacciones[id] = linea
		var usadas := int(nueva.get("presupuesto", 0)) - int(nueva.get("campanadas", 0))
		bocadillo.mostrar(CampanaCasino.NOMBRES.get(crupier, ""), linea.format({
			"umbral": nueva.get("umbral_siguiente", nueva.get("umbral", 0)), "usadas": usadas,
		}), ReaccionesCrupier.tono(id))
		break

func _pintar_vista(nueva_vista: VistaPublicaMesa) -> void:
	if not is_instance_valid(lienzo):
		return
	franja_patrones.limpiar()
	_respuesta.detener()
	var umbral_previo := _vista.umbral
	var mesa_previa: String = str(_vista.mesa)
	var recien_resuelta: bool = _vista.fase == "decision" and nueva_vista.fase != "decision" and nueva_vista.ultima_mano != null
	if recien_resuelta:
		# I9-06a: pulsos del mando, opcionales, al hacer Quiebra y al ganar el Sello de la mesa.
		if nueva_vista.ultima_mano.quiebra: Vibracion.quiebra()
		elif nueva_vista.victoria: Vibracion.sello()
	if recien_resuelta and audio != null:
		var ultima := nueva_vista.ultima_mano
		if ultima.quiebra: audio.reproducir(&"quiebra")
		elif nueva_vista.victoria or "Punto exacto" in ultima.patrones: audio.reproducir(&"sello")
		elif not ultima.patrones.is_empty(): audio.reproducir(&"patron")
		if nueva_vista.terminado and not nueva_vista.victoria: audio.reproducir(&"derrota")
		# I7-11: un objeto que actúa solo suena aparte, para notar que funcionó.
		if not Lectura.objetos_activados(ultima).is_empty(): audio.reproducir(&"reliquia", 1.35)
	var puntos_previos := _vista.puntos
	var vista_previa := _vista.a_diccionario()
	var datos_nuevos := nueva_vista.a_diccionario()
	if recien_resuelta and audio != null and movimiento_reducido:
		if _tenia_ocultas(vista_previa):
			audio.reproducir(&"mascara")
		if not nueva_vista.ultima_mano.quiebra and int(nueva_vista.ultima_mano.puntos) > 0:
			audio.reproducir(&"liquidar")
	globo.ocultar()
	_reaccionar(vista_previa, datos_nuevos)
	_vista = nueva_vista
	eleccion_llave.presentar(_vista)
	var fase: String = _vista.fase
	var terminada: bool = _vista.terminado
	_tablero.presentar_marcador(_vista, movimiento_reducido)
	_presentar_regla(umbral_previo, mesa_previa)
	_tablero.presentar_acciones(_vista, campana, movimiento_reducido)
	var cartas: Array = _vista.cartas_para_ui()
	mano.presentar(cartas, _vista.llaves_disponibles, movimiento_reducido, fase != "decision" and not cartas.is_empty())
	_tablero.presentar_lectura(_vista, cartas, _hay_resultado_revelado())
	_actualizar_orientacion()
	franja_patrones.presentar(_vista)
	_tablero.actualizar_ambiente(_vista, movimiento_reducido)
	if audio != null:
		var ultima_campanada := _vista.fase == "decision" and int(_vista.campanadas) == 0
		var riesgo_alto := _vista.fase == "decision" and int(_vista.umbral) - int(_vista.intervalo.minimo) <= 1
		audio.ajustar_tension(ultima_campanada, riesgo_alto)
	mano.objetivo.text = "Meta %s  ·  umbral %s" % [_vista.meta, _vista.umbral]
	_sincronizar_consulta()
	if not modal.visible:
		var actual := get_viewport().gui_get_focus_owner()
		if terminada or actual == null or not actual.is_visible_in_tree() or (actual is BaseButton and actual.disabled):
			_enfocar_accion_legal()
	if recien_resuelta and not movimiento_reducido and not modal.visible:
		_respuesta.celebrar(_vista, mano.fila.get_children(), puntos_previos)
		franja_patrones.celebrar_aplicados(movimiento_reducido)
	_mostrar_consejo(vista_previa, datos_nuevos)

## Un consejo del tutorial, una sola vez, señalando la parte de la mesa de la que habla.
func _mostrar_consejo(previa: Dictionary, nueva: Dictionary) -> void:
	if not consejos or modal.visible:
		return
	var vistos := AjustesJuego.consejos_vistos()
	var id := Consejos.en_mesa(previa, nueva, vistos)
	if id.is_empty() and not nueva.terminado:
		if boton_lente.visible and not boton_lente.disabled and not vistos.has("lente"):
			id = "lente"
		elif boton_desglose.visible and previa.get("fase") == "decision" and not vistos.has("desglose"):
			id = "desglose"
	if id.is_empty():
		return
	var objetivo: Rect2
	match id:
		"umbral": objetivo = Rect2(32, 664, 340, 100)
		"pedir": objetivo = _rect_en_lienzo(boton_iniciar_pedir).merge(_rect_en_lienzo(boton_plantarse))
		"llave": objetivo = C.MANO
		# Señala el total posible y su explicación, que es de lo que habla.
		"mascara": objetivo = C.LECTURA_TITULO.merge(C.EXPLICACION)
		"quiebra": objetivo = C.RESULTADO
		"patron": objetivo = _rect_en_lienzo(franja_patrones)
		"lente": objetivo = _rect_en_lienzo(boton_lente)
		"desglose": objetivo = _rect_en_lienzo(boton_desglose)
		"campanadas": objetivo = _rect_en_lienzo(dial)
		_: return
	AjustesJuego.marcar_consejo(id)
	var lado_preferido := "abajo" if id == "patron" else ""
	globo.senalar(id, Consejos.texto(id), objetivo, movimiento_reducido, Rect2(), false, lado_preferido)
	# El globo ya lo dice: la pista de abajo no lo repite mientras se ve.
	_mensaje.hide()

func _tenia_ocultas(vista_previa: Dictionary) -> bool:
	for carta in vista_previa.get("cartas", []):
		if carta is Dictionary and bool(carta.get("oculta", false)):
			return true
	return false

func _rect_en_lienzo(control: Control) -> Rect2:
	return lienzo.get_global_transform().affine_inverse() * control.get_global_rect()

## Patrones siempre a la vista (revisión de pantallas): T lleva el foco al primer patrón y, si
## ya estaba en ellos, lo devuelve a la acción. Esc también lo devuelve.
func alternar_patrones() -> void:
	if franja_patrones.tiene_foco():
		cerrar_patrones()
	else:
		abrir_patrones()

func abrir_patrones() -> void:
	if not franja_patrones.visible or modal.visible or revelacion.activa or not eleccion_llave.seleccionada.is_empty():
		return
	for boton in franja_patrones.get_children():
		if boton.visible:
			boton.grab_focus()
			return

func cerrar_patrones(enfocar := true) -> void:
	var tenia_foco := franja_patrones.tiene_foco()
	franja_patrones.limpiar()
	if tenia_foco:
		_actualizar_orientacion()
		if enfocar: _enfocar_accion_legal()

## La franja se ve siempre que hay cartas, en su propia fila: nunca tapa la lectura.
func _sincronizar_consulta() -> void:
	franja_patrones.abierta = not _vista.cartas.is_empty()
	franja_patrones.ocultar_por_seleccion(false)
	_franja_fondo.visible = franja_patrones.visible
	boton_patrones.hide()
	_mensaje.size = C.DETALLE.size
	# El progreso de cada patrón ya se lee en la franja: no se repite sobre el tapete.
	_cercano.text = ""

func _presentar_regla(umbral_previo: int, mesa_previa: String) -> void:
	_tablero.presentar_regla(_vista)
	var umbral := int(_vista.umbral)
	if umbral_previo > 0 and umbral != umbral_previo and mesa_previa == str(_vista.mesa):
		_respuesta.avisar_cambio_umbral(movimiento_reducido)
		if audio != null:
			audio.reproducir(&"umbral", 0.92)

func _hay_resultado_revelado() -> bool:
	if _vista.fase == "decision" or _vista.ultima_mano == null:
		return false
	for carta in _vista.cartas:
		if carta.oculta:
			return false
	return true

func mostrar_desglose() -> void:
	revelacion.terminar()
	if not _hay_resultado_revelado():
		return
	_abrir_modal("DESGLOSE DE LA MANO", Rect2(120, 62, 1200, 686))
	Consultas.desglose(modal, _vista, tapete.texture, movimiento_reducido, audio)

func _enfocar_accion_legal() -> void:
	var candidatos: Array = [boton_iniciar_pedir, boton_plantarse, boton_reiniciar]
	if _vista.terminado:
		candidatos = [boton_iniciar_pedir, boton_reiniciar]
	for boton in candidatos:
		if boton.visible and not boton.disabled and boton.focus_mode != Control.FOCUS_NONE:
			boton.grab_focus()
			return
	boton_ayuda.grab_focus()

func _enviar(comando: RefCounted) -> void:
	if revelacion.activa or not is_instance_valid(controlador):
		return
	var resultado = controlador.procesar_comando(comando)
	if not resultado.aceptado:
		_mensaje.text = resultado.motivo
		_mensaje.show()
	elif audio != null:
		if comando is IniciarMano: audio.reproducir(&"campana")
		elif comando is PedirCarta or comando is DevolverLlave: audio.reproducir(&"naipe")
		elif comando is Plantarse: audio.reproducir(&"decision")

func _iniciar_o_pedir() -> void:
	if boton_iniciar_pedir.disabled:
		return
	if _vista.terminado:
		if campana != null: salir_de_mesa.emit(_vista.victoria, controlador.exactos)
		else: _reiniciar()
	elif _vista.fase == "decision":
		_enviar(Pedir.new())
	else:
		_enviar(Iniciar.new())

## Inventario de la mesa: fichas, la regla del crupier y los objetos (inventario_mesa.gd).
func _ver_objetos() -> void:
	if campana == null or revelacion.activa or modal.visible: return
	_abrir_modal("Inventario de la mesa")
	InventarioMesa.construir(modal.contenido, campana, controlador.usos_objetos(), _vista)
	modal.boton_cerrar()

func _usar_lente() -> void:
	if not revelacion.activa and not modal.visible and campana != null:
		if controlador.usar_lente() and audio != null:
			audio.reproducir(&"naipe")

func _plantarse() -> void:
	if revelacion.activa:
		revelacion.terminar()
		return
	if not boton_plantarse.disabled:
		_enviar(ComandoPlantarse.new())

func _solicitar_reinicio() -> void:
	if boton_reiniciar.disabled:
		return
	if _vista.fase == "decision" or _vista.campanadas < _vista.presupuesto:
		_confirmar("¿REINICIAR EL INTENTO?", "Volverás a la mesa con tu baraja completa, cero puntos y %d campanadas." % _vista.presupuesto, _reiniciar)
	else:
		_reiniciar()

func _reiniciar() -> void:
	if is_instance_valid(controlador):
		controlador.reiniciar()
	boton_iniciar_pedir.grab_focus()

func _solicitar_demostracion() -> void:
	_confirmar("DEMOSTRACIÓN GUIADA", "Reinicia el intento y prepara tres manos: 102 puntos, una Quiebra y 119 puntos. Tú decides cuándo pedir y plantarte; la baraja está preparada para aprender.", _demostracion)

func _demostracion() -> void:
	if is_instance_valid(controlador) and controlador.has_method("cargar_demostracion"):
		controlador.cargar_demostracion()

func _abrir_modal(titulo: String, caja: Rect2 = ModalMesa.MARCO_NORMAL) -> void:
	globo.ocultar()
	revelacion.terminar()
	_respuesta.detener()
	dial.detener()
	eleccion_llave.cancelar()
	cerrar_patrones(false)
	franja_patrones.limpiar()
	_actualizar_orientacion()
	modal.abrir(titulo, caja)

## I10-09: la primera vez que el jugador se sienta ante el Custodio (en el perfil, no en el
## intento), antes de iniciar la mano. Igual en Visual Novel y en Casual; no interrumpe manos
## siguientes. Opciones › «Repetir los consejos» la vuelve a mostrar.
func debe_mostrar_reglas() -> bool:
	if campana == null or campana.activa != "custodio" or AjustesJuego.reglas_custodio_vistas():
		return false
	return _vista.fase == "preparado" and _vista.campanadas == _vista.presupuesto

func mostrar_reglas_iniciales() -> void:
	# Diferida: si la mano ya empezó (o la mesa se retiró) entretanto, no interrumpe.
	if not is_inside_tree() or not debe_mostrar_reglas() or modal.visible:
		return
	# Se marca al mostrarla: cerrarla con ○ o Esc también cuenta como leída.
	AjustesJuego.marcar_reglas_custodio()
	boton_iniciar_pedir.grab_focus() # El modal devuelve el foco aquí al cerrarse.
	_abrir_modal(Consultas.TITULO_REGLAS)
	var reglas: Dictionary = controlador.reglas_ayuda() if controlador != null else {}
	Consultas.reglas_iniciales(modal, reglas, cerrar_modal)

func cerrar_modal() -> void:
	modal.cerrar()

func mostrar_ayuda() -> void:
	_abrir_modal("El libro de la casa" if campana != null else "El libro del Custodio", Rect2(160, 47, 1120, 716))
	var reglas: Dictionary = controlador.reglas_ayuda() if controlador != null and controlador.has_method("reglas_ayuda") else {}
	Consultas.ayuda(modal, campana != null, reglas, movimiento_reducido, _cambiar_movimiento_reducido)

## Elección de la persona en el libro: se aplica y se recuerda para la próxima sesión.
func _cambiar_movimiento_reducido(reducido: bool) -> void:
	establecer_movimiento_reducido(reducido)
	AjustesJuego.guardar_movimiento_reducido(reducido)

func establecer_movimiento_reducido(reducido: bool) -> void:
	movimiento_reducido = reducido
	bocadillo.movimiento_reducido = reducido
	modal.movimiento_reducido = reducido
	if reducido:
		revelacion.terminar()
		_respuesta.detener()
		_respuesta.detener_aviso()
		franja_patrones.detener_animaciones()
		dial.detener()
		_tablero.animar_entrada(true)
	mano.establecer_movimiento_reducido(reducido)
	if reducido:
		_tablero.fijar_progreso(_vista.puntos)

func mostrar_carta(carta: Dictionary) -> void:
	_abrir_modal("Los símbolos de tu mano")
	Consultas.carta(modal, carta)

func mostrar_devolucion() -> void:
	if not revelacion.activa and not modal.visible:
		eleccion_llave.siguiente()

func _activar_carta(carta: Dictionary, id: String) -> void:
	if revelacion.activa:
		revelacion.terminar()
		return
	if modal.visible:
		return
	if _vista.llaves_disponibles.has(id):
		eleccion_llave.seleccionar(id)
	else:
		mostrar_carta(carta)

func _cambio_eleccion_llave(activa: bool) -> void:
	if activa:
		cerrar_patrones(false)
	franja_patrones.ocultar_por_seleccion(activa)
	_sincronizar_consulta()
	if activa:
		franja_patrones.limpiar()
		_mensaje.hide()
	elif not revelacion.activa:
		_actualizar_orientacion()

func _actualizar_orientacion() -> void:
	_mensaje.position = C.DETALLE.position
	_mensaje.size = C.DETALLE.size
	_mensaje.text = Lectura.pista(_vista)
	_mensaje.visible = not _mensaje.text.is_empty()
	Piezas.texto_accion(boton_plantarse, "PLANTARSE", "")
	boton_plantarse.tooltip_text += ". Revela y puntúa; no gasta campanadas."
	if _vista.fase == "decision":
		var resultado := _vista.resultado_visible
		if resultado != null:
			# Lo que daría plantarse ahora se lee junto a la suma, no dentro del botón.
			var margen := _vista.umbral - resultado.total
			var riesgo := "Margen hasta el umbral: %d" % margen
			var color_riesgo := Piezas.MUTED
			var color_suma := Piezas.MARFIL
			if margen < 0:
				riesgo = "Superas el umbral por %d" % -margen
				color_riesgo = Color("f49c90")
				color_suma = Color("f49c90")
			elif margen == 0:
				riesgo = "Umbral exacto"
				color_riesgo = Color("f6d680")
				color_suma = Color("f6d680")
			elif margen <= 2:
				color_riesgo = Color("f3bc70")
			_explicacion.add_theme_color_override("font_color", color_riesgo)
			_lectura.add_theme_color_override("font_color", color_suma)
			_explicacion.text = "Plantarse: %s puntos\n%s" % [resultado.puntos, riesgo]
			_explicacion.show()
	elif _vista.terminado:
		boton_iniciar_pedir.disabled = false
		boton_iniciar_pedir.modulate.a = 1.0
		Piezas.texto_accion(boton_iniciar_pedir, "LEVANTARSE" if campana != null else "VOLVER A JUGAR", "")

func _puede_resaltar_patrones() -> bool:
	return not modal.visible and not revelacion.activa and eleccion_llave.seleccionada.is_empty()

func _mostrar_detalle_patron(texto: String) -> void:
	if revelacion.activa or not eleccion_llave.seleccionada.is_empty():
		return
	_actualizar_orientacion()
	if not texto.is_empty():
		_mensaje.position = C.DETALLE.position
		_mensaje.size = C.DETALLE.size
		_mensaje.text = texto
		_mensaje.show()

func _mostrar_patron(indice: int) -> void:
	revelacion.terminar()
	mostrar_ayuda()
	var guia = modal.contenido.get_node("Reglamento")
	var patrones := _vista.patrones_visibles
	if indice < patrones.size():
		guia.mostrar_patron(str(patrones[indice].nombre))
		modal.contenido.get_child(0).text = str(patrones[indice].nombre) + " · cómo conseguirlo"
	guia.navegacion[2].grab_focus()

func _confirmar(titulo: String, mensaje: String, accion: Callable) -> void:
	_abrir_modal(titulo, Rect2(310, 170, 820, 470))
	modal.pedir_confirmacion(mensaje, accion)

## Atajos de la mesa por acción del mapa de entrada (teclado o mando). Volver cierra primero lo
## que esté abierto; si no hay nada, la pausa sigue hasta el casino.
func _unhandled_input(evento: InputEvent) -> void:
	if not Acciones.es_pulsacion(evento):
		return
	var volver := evento.is_action_pressed(Acciones.VOLVER)
	if modal.visible:
		# I9-A3: Opciones del mando (PAUSA sin VOLVER) también la atiende el modal de arriba;
		# antes llegaba al casino y abría la pausa encima del modal.
		if volver or evento.is_action_pressed(Acciones.PAUSA):
			cerrar_modal()
			get_viewport().set_input_as_handled()
		return
	if volver and revelacion.activa:
		revelacion.terminar()
	elif volver and franja_patrones.tiene_foco():
		cerrar_patrones()
	elif volver and not eleccion_llave.seleccionada.is_empty():
		eleccion_llave.cancelar()
	else:
		# Levantarse tras el final saca la mesa del árbol: el viewport se toma antes de actuar.
		var puerto := get_viewport()
		for atajo: Array in _atajos():
			if evento.is_action_pressed(atajo[0]):
				atajo[1].call()
				puerto.set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()

func _atajos() -> Array:
	return [
		[Acciones.PEDIR, _iniciar_o_pedir], [Acciones.PLANTARSE, _plantarse],
		[Acciones.DEVOLVER_LLAVE, mostrar_devolucion], [Acciones.AYUDA, mostrar_ayuda],
		[Acciones.PATRONES, alternar_patrones], [Acciones.INVENTARIO, _ver_objetos],
		[Acciones.SONIDO, _sonido], [Acciones.REINICIAR, _solicitar_reinicio],
	]
