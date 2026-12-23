extends Node
## TCP local, un rival. Solo se aceptan intenciones de la revisión actual, con control de ráfagas y latido.
signal actualizada(datos: Dictionary)
signal cerrada(motivo: String)
signal rival_salio_final

const Ronda := preload("res://duelo/ronda.gd")
const PUERTO := 37117
const MAX_BUFFER_BYTES := 16384
const MAX_MENSAJES_TICK := 8
## Segundos sin jugar tras los que el anfitrión cierra la mano pendiente.
const LIMITE_TURNO := 90.0
## Sube cuando cambian las reglas o los mensajes: dos copias distintas no juegan entre sí.
const VERSION := 2
const AVISO_VERSION := "El otro equipo tiene una versión distinta del juego. Usad la misma en los dos."
const ACCIONES_VALIDAS := ["pedir", "plantarse", "listo", "salir", "revancha"]

var servidor := TCPServer.new()
var par: StreamPeerTCP
var ronda: Ronda
var jugador := 0
var datos := {}
var publicaciones := 0
var limite_conexion := 8.0
var intervalo_latido := 2.5
var limite_silencio := 9.0
var limite_turno := LIMITE_TURNO
## Margen para que quien conecta se identifique con un latido antes de ocupar la mesa.
var limite_saludo := 4.0

var _bytes := PackedByteArray()
var _conectado := false
var _espera := 0.0
var _silencio := 0.0
var _ultimo_envio := 0.0
var _pendiente := false
var _saliendo := false
var _mudando := false
var _inactividad := 0.0
var _revision_vista := -1
var _drenaje := 0.0

func crear(puerto := PUERTO, modo_inicial := Ronda.MODO_RAPIDA) -> Error:
	var error := servidor.listen(puerto, "0.0.0.0")
	if error == OK:
		ronda = Ronda.new()
		add_child(ronda)
		if modo_inicial != Ronda.MODO_RAPIDA:
			ronda.configurar_modo(modo_inicial)
	return error

func unirse(ip: String, puerto := PUERTO) -> Error:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return ERR_INVALID_PARAMETER
	jugador = 1
	par = StreamPeerTCP.new()
	return par.connect_to_host(ip, puerto)

func conectada() -> bool:
	return _conectado and par != null and not _saliendo

func configurar_modo(nuevo_modo: String) -> bool:
	if jugador != 0 or ronda == null or _saliendo:
		return false
	if not ronda.configurar_modo(nuevo_modo):
		return false
	if _conectado:
		_publicar()
	return true

func actuar(accion: String) -> void:
	if not _conectado or datos.is_empty() or _saliendo or accion not in ACCIONES_VALIDAS:
		return
	if jugador == 0:
		if ronda.actuar(0, accion):
			_publicar()
	elif not _pendiente or accion in ["salir", "revancha"]:
		_pendiente = true
		_enviar({"accion": accion, "revision": datos.revision})

## Cambia de padre sin cerrar el socket: al salir del árbol, `_exit_tree` lo cortaría antes
## de que el rival reciba la despedida.
func mudar(destino: Node) -> void:
	_mudando = true
	get_parent().remove_child(self)
	destino.add_child(self)
	_mudando = false

## Drena brevemente el socket antes de cerrarlo para evitar WSAECONNRESET al abandonar o salir.
func iniciar_drenaje(notificar_cierre := false, espera := 0.08) -> void:
	if _saliendo:
		return
	if not _conectado or par == null:
		_cerrar()
		queue_free()
		return
	if notificar_cierre and par.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		var bloque := (JSON.stringify({"cierre": 1}) + "\n").to_utf8_buffer()
		par.put_data(bloque)
	_saliendo = true
	_drenaje = espera

func _publicar() -> void:
	publicaciones += 1
	datos = ronda.vista(0)
	_enviar(_vista_rival())
	if _conectado and not _saliendo:
		actualizada.emit(datos)

func _vista_rival() -> Dictionary:
	var vista := ronda.vista(1)
	vista.version = VERSION
	return vista

func _enviar(mensaje: Dictionary) -> void:
	if par == null:
		if _conectado and not _saliendo:
			_perdida()
		return
	if par.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		if _conectado and not _saliendo:
			_perdida()
		return
	var bloque := (JSON.stringify(mensaje) + "\n").to_utf8_buffer()
	_ultimo_envio = 0.0
	if par.put_data(bloque) != OK and not _saliendo:
		_perdida()

func _process(delta: float) -> void:
	if _saliendo:
		_procesar_drenaje(delta)
		return
	if par == null and servidor.is_listening() and servidor.is_connection_available():
		par = servidor.take_connection()
		_espera = 0.0
	if par == null:
		return
	par.poll()
	if jugador == 0 and not _conectado:
		_identificar_rival(delta)
		return
	if _conectado:
		if not _leer_bytes_disponibles():
			return
		if not _procesar_cola_mensajes():
			return
		if par == null:
			return
	match par.get_status():
		StreamPeerTCP.STATUS_CONNECTING:
			_espera += delta
			if _espera > limite_conexion:
				_perdida()
			return
		StreamPeerTCP.STATUS_CONNECTED:
			if not _conectado:
				_conectado = true
				_silencio = 0.0
				_ultimo_envio = 0.0
				par.set_no_delay(true)
				_enviar({"latido": 1, "version": VERSION}) # Saludo: el anfitrión no ocupa la mesa sin él.
				if par != null and _leer_bytes_disponibles():
					_procesar_cola_mensajes()
				return
			_silencio += delta
			_ultimo_envio += delta
			if _silencio > limite_silencio:
				_perdida()
				return
			if _ultimo_envio >= intervalo_latido:
				_enviar({"latido": 1})
			if jugador == 0:
				_vigilar_inactividad(delta)
		_:
			_perdida()
			return

## El servidor sigue escuchando hasta recibir un latido válido. Una conexión ajena al juego
## se descarta y la mesa continúa a la espera.
func _identificar_rival(delta: float) -> void:
	_espera += delta
	if par.get_status() != StreamPeerTCP.STATUS_CONNECTED or _espera > limite_saludo:
		_descartar_conexion()
		return
	var n := par.get_available_bytes()
	if n + _bytes.size() > MAX_BUFFER_BYTES:
		_descartar_conexion()
		return
	if n > 0:
		var lectura := par.get_data(n)
		if lectura[0] != OK:
			_descartar_conexion()
			return
		_bytes.append_array(lectura[1])
	var corte := _bytes.find(10)
	if corte == -1:
		return
	var lector := JSON.new()
	if lector.parse(_bytes.slice(0, corte).get_string_from_utf8()) != OK or not lector.data is Dictionary \
			or not lector.data.has("latido") or lector.data.size() > 2:
		_descartar_conexion()
		return
	if not _misma_version(lector.data):
		# La vista lleva la versión: así el otro equipo también sabe por qué no empieza.
		_enviar(_vista_rival())
		_cerrar()
		cerrada.emit(AVISO_VERSION)
		return
	_bytes = _bytes.slice(corte + 1)
	servidor.stop()
	_conectado = true
	_silencio = 0.0
	_ultimo_envio = 0.0
	par.set_no_delay(true)
	_publicar()
	if par != null:
		_procesar_cola_mensajes()

static func _misma_version(mensaje: Dictionary) -> bool:
	return _en_rango(mensaje.get("version"), VERSION, VERSION)

func _descartar_conexion() -> void:
	par.disconnect_from_host()
	par = null
	_bytes.clear()

## El latido solo prueba que el equipo sigue ahí. Quien deja de jugar no detiene el duelo.
func _vigilar_inactividad(delta: float) -> void:
	if ronda.revision != _revision_vista:
		_revision_vista = ronda.revision
		_inactividad = 0.0
		return
	_inactividad += delta
	if _inactividad >= limite_turno:
		_inactividad = 0.0
		if ronda.resolver_inactividad():
			_publicar()

func _procesar_drenaje(delta: float) -> void:
	_drenaje -= delta
	if par != null:
		par.poll()
		if par.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			var disp := par.get_available_bytes()
			if disp > 0:
				var lec := par.get_data(disp)
				if lec[0] == OK and PackedByteArray(lec[1]).get_string_from_utf8().contains("\"fin\":true"):
					_drenaje = 0.0
		else:
			_drenaje = 0.0
	if _drenaje <= 0.0:
		_cerrar()
		queue_free()

func _leer_bytes_disponibles() -> bool:
	if par == null or par.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return true
	var n := par.get_available_bytes()
	if n <= 0:
		return true
	if n + _bytes.size() > MAX_BUFFER_BYTES:
		_perdida()
		return false
	var lectura := par.get_data(n)
	if lectura[0] != OK:
		_perdida()
		return false
	_silencio = 0.0
	_bytes.append_array(lectura[1])
	return true

func _procesar_cola_mensajes() -> bool:
	var procesados := 0
	var hubo_cambio_host := false
	var vista_cliente_actualizada := false
	while procesados < MAX_MENSAJES_TICK and _bytes.has(10) and par != null and is_inside_tree():
		var corte := _bytes.find(10)
		var linea := _bytes.slice(0, corte).get_string_from_utf8()
		_bytes = _bytes.slice(corte + 1)
		procesados += 1
		var mensaje: Variant = JSON.parse_string(linea)
		if not mensaje is Dictionary:
			_perdida()
			return false
		if mensaje.has("latido") and mensaje.size() == 1:
			continue
		if mensaje.has("cierre") and mensaje.size() == 1:
			_al_recibir_cierre_par()
			return false
		if jugador == 0:
			var accion: Variant = mensaje.get("accion")
			var rev: Variant = mensaje.get("revision")
			if not accion is String or accion not in ACCIONES_VALIDAS:
				_perdida()
				return false
			if not _en_rango(rev, 0, 1000000):
				_perdida()
				return false
			var rev_int := int(rev)
			if accion in ["salir", "listo", "revancha"] or rev_int == ronda.revision:
				if ronda.actuar(1, accion):
					hubo_cambio_host = true
		else:
			if datos.is_empty() and not _misma_version(mensaje):
				_cerrar()
				cerrada.emit(AVISO_VERSION)
				return false
			if not _vista_valida(mensaje):
				_perdida()
				return false
			datos = mensaje
			_pendiente = false
			vista_cliente_actualizada = true
	if hubo_cambio_host and par != null and _conectado:
		_publicar()
	elif vista_cliente_actualizada and _conectado:
		publicaciones += 1
		actualizada.emit(datos)
	return true

static func _en_rango(valor: Variant, minimo: int, maximo: int) -> bool:
	if not (valor is float or valor is int):
		return false
	var f := float(valor)
	if not is_finite(f) or floorf(f) != f:
		return false
	var n := int(f)
	return n >= minimo and n <= maximo

func _vista_valida(v: Dictionary) -> bool:
	var rangos := {
		"revision": [0, 1000000],
		"turno": [-1, 1],
		"puntos": [0, 100000],
		"rival": [0, 100000],
		"manos": [0, 10],
		"manos_rival": [0, 10],
		"ganador": [-1, 1],
		"minimo": [0, 500],
		"maximo": [0, 500],
		"ultimo": [0, 10000],
	}
	for clave: String in rangos:
		var lim: Array = rangos[clave]
		if not _en_rango(v.get(clave), lim[0], lim[1]):
			return false
		v[clave] = int(v[clave])
	if int(v.maximo) < int(v.minimo):
		return false
	for clave in ["fin", "listo", "rival_listo", "pedir", "abandono"]:
		if not v.get(clave) is bool:
			return false
	if v.has("umbral"):
		if not _en_rango(v.get("umbral"), 17, 25) or int(v.umbral) not in [17, 21, 25]:
			return false
		v.umbral = int(v.umbral)
	if v.has("modo") and (not v.get("modo") is String or not Ronda.UMBRALES_POR_MODO.has(v.modo)):
		return false
	if v.has("total_rondas"):
		if not _en_rango(v.get("total_rondas"), 1, 3) or int(v.total_rondas) not in [1, 3]:
			return false
		v.total_rondas = int(v.total_rondas)
	if v.has("ronda"):
		var tope_r := int(v.get("total_rondas", 3))
		if not _en_rango(v.get("ronda"), 1, tope_r):
			return false
		v.ronda = int(v.ronda)
	for clave_v in ["victorias", "victorias_rival"]:
		if v.has(clave_v):
			if not _en_rango(v.get(clave_v), 0, 3):
				return false
			v[clave_v] = int(v[clave_v])
	for clave_p in ["ronda_previa_puntos", "ronda_previa_rival"]:
		if v.has(clave_p):
			if not _en_rango(v.get(clave_p), 0, 100000):
				return false
			v[clave_p] = int(v[clave_p])
	if v.has("ronda_previa_ganador"):
		if not _en_rango(v.get("ronda_previa_ganador"), -1, 1):
			return false
		v.ronda_previa_ganador = int(v.ronda_previa_ganador)
	for clave_b in ["en_curso", "revancha", "rival_revancha"]:
		if v.has(clave_b) and not v.get(clave_b) is bool:
			return false
	if not v.get("cartas") is Array or v.cartas.size() > 40:
		return false
	for c in v.cartas:
		if not c is Dictionary or not c.get("oculta") is bool or not c.get("palo") is String:
			return false
		if c.has("id") or c.has("id_instancia") or not Palos.es_valido(c.palo):
			return false
		if c.oculta:
			if c.get("valor") != null or c.get("valor_efectivo") != null:
				return false
		else:
			if not _en_rango(c.get("valor"), 1, 20) or not _en_rango(c.get("valor_efectivo"), -10, 30):
				return false
			c.valor = int(c.valor)
			c.valor_efectivo = int(c.valor_efectivo)
	return true

func _al_recibir_cierre_par() -> void:
	_cerrar()
	if datos.get("fin", false):
		rival_salio_final.emit()
	else:
		cerrada.emit("Tu rival salió de la sala antes de empezar." if not datos.get("en_curso", false) else "Conexión interrumpida. Ronda sin ganador.")

func _perdida() -> void:
	_cerrar()
	if datos.get("fin", false):
		rival_salio_final.emit()
	else:
		cerrada.emit("Conexión interrumpida. Ronda sin ganador." if not datos.is_empty() else "No se pudo conectar. Comprueba la IP y la red local.")

func _cerrar() -> void:
	_conectado = false
	servidor.stop()
	if par != null:
		if par.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			var resto := par.get_available_bytes()
			if resto > 0:
				par.get_data(resto)
		par.disconnect_from_host()
		par = null

func _exit_tree() -> void:
	if _mudando:
		return
	_abandonar_si_en_juego()
	_cerrar()

## Cerrar la ventana a mitad del duelo es abandonarlo. Un corte de red sigue sin ganador.
func _abandonar_si_en_juego() -> void:
	if not conectada() or not datos.get("en_curso", false) or datos.get("fin", false):
		return
	_saliendo = true # El nodo ya se va: no se avisa a la interfaz.
	if jugador == 1:
		_enviar({"accion": "salir", "revision": datos.revision})
	elif ronda.actuar(0, "salir"):
		_enviar(_vista_rival())
