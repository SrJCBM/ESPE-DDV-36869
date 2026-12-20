extends Node
## Una ronda. Cada turno abarca una mano completa del jugador activo.
var mesas: Array[ControladorMesa] = []
var listos := [false, false]
var turno := -1
var ganador := -1
var fin := false
var abandono := false
var revision := 0

func _init() -> void:
	for i in 2:
		var mesa := ControladorMesa.new()
		add_child(mesa)
		# Se comparan los puntos tras diez manos, sin victoria anticipada a 200.
		mesa.partida.meta = 1000000
		mesas.append(mesa)

func actuar(jugador: int, accion: String) -> bool:
	if fin or jugador not in [0, 1]:
		return false
	if accion == "salir":
		abandono = true
		ganador = 1 - jugador
		fin = true
	elif accion == "listo" and turno == -1 and not listos[jugador]:
		listos[jugador] = true
		if listos[0] and listos[1]:
			turno = 0
			_repartir()
	elif turno == jugador and accion in ["pedir", "plantarse"]:
		var orden: ComandoMesa = PedirCarta.new() if accion == "pedir" else Plantarse.new()
		if not mesas[jugador].procesar_comando(orden).aceptado:
			return false
		if accion == "plantarse":
			turno = 1 - turno
			if mesas[turno].partida.campanadas == 0:
				fin = true
				var diferencia := mesas[0].partida.puntos - mesas[1].partida.puntos
				ganador = -1 if diferencia == 0 else (0 if diferencia > 0 else 1)
			else:
				_repartir()
	else:
		return false
	revision += 1
	return true

func _repartir() -> void:
	mesas[turno].procesar_comando(IniciarMano.new())

## Lista explícita: los identificadores, el mazo y la mano rival nunca salen del servidor.
static func mano_publica(mesa: ControladorMesa) -> Dictionary:
	var vista := mesa.obtener_vista()
	var cartas := []
	for c: Dictionary in vista.cartas:
		cartas.append({"palo": c.palo, "valor": c.valor, "valor_efectivo": c.valor_efectivo, "oculta": c.oculta})
	return {"cartas": cartas, "minimo": vista.intervalo.minimo, "maximo": vista.intervalo.maximo,
		"pedir": vista.acciones.pedir, "puntos": vista.puntos, "manos": mesa.partida.manos_resueltas,
		"ultimo": vista.ultima_mano.get("puntos", 0)}

func vista(jugador: int) -> Dictionary:
	var datos := mano_publica(mesas[jugador])
	var otro := mesas[1 - jugador].partida
	datos.merge({"revision": revision, "listo": listos[jugador], "rival_listo": listos[1 - jugador],
		"turno": turno, "rival": otro.puntos, "manos_rival": otro.manos_resueltas,
		"fin": fin, "ganador": ganador, "abandono": abandono})
	return datos
