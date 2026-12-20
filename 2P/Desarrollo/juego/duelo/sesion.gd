extends Node
## TCP local, un rival. Solo se aceptan intenciones de la revisión actual.
signal actualizada(datos: Dictionary)
signal cerrada(motivo: String)
const Ronda := preload("res://duelo/ronda.gd")
const PUERTO := 37117
var servidor := TCPServer.new()
var par: StreamPeerTCP
var ronda: Ronda
var jugador := 0
var datos := {}
var _bytes := PackedByteArray()
var _conectado := false
var _espera := 0.0
var _pendiente := false

func crear(puerto := PUERTO) -> Error:
	var error := servidor.listen(puerto, "0.0.0.0")
	if error == OK:
		ronda = Ronda.new()
		add_child(ronda)
	return error

func unirse(ip: String, puerto := PUERTO) -> Error:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return ERR_INVALID_PARAMETER
	jugador = 1
	par = StreamPeerTCP.new()
	return par.connect_to_host(ip, puerto)

func actuar(accion: String) -> void:
	if not _conectado or datos.is_empty():
		return
	if jugador == 0:
		if ronda.actuar(0, accion):
			_publicar()
	elif not _pendiente or accion == "salir":
		_pendiente = true
		_enviar({"accion": accion, "revision": datos.revision})

func _publicar() -> void:
	datos = ronda.vista(0)
	_enviar(ronda.vista(1))
	if _conectado:
		actualizada.emit(datos)

func _enviar(mensaje: Dictionary) -> void:
	var bloque := (JSON.stringify(mensaje) + "\n").to_utf8_buffer()
	if par.put_data(bloque) != OK:
		_perdida()

func _process(delta: float) -> void:
	if servidor.is_listening() and servidor.is_connection_available():
		par = servidor.take_connection()
		servidor.stop()
	if par == null:
		return
	par.poll()
	match par.get_status():
		StreamPeerTCP.STATUS_CONNECTING:
			_espera += delta
			if _espera > 8.0:
				_perdida()
			return
		StreamPeerTCP.STATUS_CONNECTED:
			if not _conectado:
				_conectado = true
				par.set_no_delay(true)
				if jugador == 0:
					_publicar()
		_:
			_perdida()
			return
	if par == null:
		return
	var n := par.get_available_bytes()
	if n <= 0:
		return
	if n + _bytes.size() > 16384:
		_perdida()
		return
	var lectura := par.get_data(n)
	if lectura[0] != OK:
		_perdida()
		return
	_bytes.append_array(lectura[1])
	while _bytes.has(10) and par != null and is_inside_tree():
		var corte := _bytes.find(10)
		var linea := _bytes.slice(0, corte).get_string_from_utf8()
		_bytes = _bytes.slice(corte + 1)
		var mensaje: Variant = JSON.parse_string(linea)
		if not mensaje is Dictionary:
			_perdida()
			return
		if jugador == 0:
			var accion: Variant = mensaje.get("accion")
			if not accion is String or accion not in ["pedir", "plantarse", "listo", "salir"]:
				_perdida()
				return
			if not mensaje.get("revision") is float:
				_perdida()
				return
			if accion == "salir" or mensaje.revision == ronda.revision or accion == "listo":
				ronda.actuar(1, accion)
			_publicar()
		else:
			if not _vista_valida(mensaje):
				_perdida()
				return
			datos = mensaje
			_pendiente = false
			actualizada.emit(datos)

func _vista_valida(v: Dictionary) -> bool:
	for clave in ["revision","turno","puntos","rival","manos","manos_rival","ganador","minimo","maximo","ultimo"]:
		if not v.get(clave) is float:
			return false
	for clave in ["fin","listo","rival_listo","pedir","abandono"]:
		if not v.get(clave) is bool:
			return false
	if not v.get("cartas") is Array or v.cartas.size() > 40:
		return false
	for c in v.cartas:
		if not c is Dictionary or not c.get("oculta") is bool or not c.get("palo") is String:
			return false
		if not Palos.es_valido(c.palo):
			return false
		if not c.oculta:
			if not c.get("valor") is float or not c.get("valor_efectivo") is float:
				return false
			c.valor = int(c.valor)
			c.valor_efectivo = int(c.valor_efectivo)
	return true

func _perdida() -> void:
	_cerrar()
	if not datos.get("fin", false):
		cerrada.emit("Conexión interrumpida. Ronda sin ganador." if not datos.is_empty() else "No se pudo conectar. Comprueba la IP y la red local.")

func _cerrar() -> void:
	_conectado = false
	servidor.stop()
	if par != null:
		par.disconnect_from_host()
		par = null

func _exit_tree() -> void:
	_cerrar()
