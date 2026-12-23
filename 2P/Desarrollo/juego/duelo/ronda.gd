extends Node
## Serie de duelo LAN autoritativa. Soporta partida rápida (17) y tres rondas (17, 21, 25).

const MODO_RAPIDA := "rapida"
const MODO_TRES_RONDAS := "tres_rondas"
const UMBRALES_POR_MODO := {
	MODO_RAPIDA: [17],
	MODO_TRES_RONDAS: [17, 21, 25],
}

var mesas: Array[ControladorMesa] = []
var modo := MODO_RAPIDA
var umbrales: Array[int] = [17]
var ronda_actual := 1
var total_rondas := 1
var victorias: Array[int] = [0, 0]
var cierre_anterior := {}
var listos: Array[bool] = [false, false]
var revancha: Array[bool] = [false, false]
var en_curso := false
var turno := -1
## Quien abre la primera ronda; cambia en cada revancha, porque cerrar da ventaja.
var apertura := 0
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

func configurar_modo(nuevo_modo: String) -> bool:
	if en_curso or fin or not UMBRALES_POR_MODO.has(nuevo_modo) or modo == nuevo_modo:
		return false
	modo = nuevo_modo
	umbrales.assign(UMBRALES_POR_MODO[modo])
	total_rondas = umbrales.size()
	ronda_actual = 1
	victorias = [0, 0]
	cierre_anterior = {}
	listos = [false, false]
	_preparar_mesas_ronda()
	revision += 1
	return true

func umbral_actual() -> int:
	return umbrales[clampi(ronda_actual - 1, 0, umbrales.size() - 1)]

func _preparar_mesas_ronda() -> void:
	var limite := umbral_actual()
	for mesa in mesas:
		mesa.reiniciar()
		mesa.partida.meta = 1000000
		mesa.partida.umbral = limite

func actuar(jugador: int, accion: String) -> bool:
	if jugador not in [0, 1]:
		return false
	if fin:
		if not abandono and accion == "revancha" and not revancha[jugador]:
			revancha[jugador] = true
			if revancha[0] and revancha[1]:
				_iniciar_revancha()
			revision += 1
			return true
		return false
	if accion == "salir":
		abandono = true
		ganador = 1 - jugador
		fin = true
		revancha = [false, false]
	elif accion == "listo" and turno == -1 and not listos[jugador]:
		listos[jugador] = true
		if listos[0] and listos[1]:
			en_curso = true
			turno = (apertura + ronda_actual - 1) % 2
			_repartir()
	elif turno == jugador and accion in ["pedir", "plantarse"]:
		var orden: ComandoMesa = PedirCarta.new() if accion == "pedir" else Plantarse.new()
		if not mesas[jugador].procesar_comando(orden).aceptado:
			return false
		if accion == "plantarse":
			turno = 1 - turno
			if mesas[turno].partida.campanadas == 0:
				_cerrar_ronda_actual()
			else:
				_repartir()
	else:
		return false
	revision += 1
	return true

## Cierra lo que alguien dejó sin jugar: la mano en curso o la confirmación entre rondas.
func resolver_inactividad() -> bool:
	if not en_curso or fin:
		return false
	if turno != -1:
		return actuar(turno, "plantarse")
	var hubo := false
	for jugador in 2:
		if turno == -1 and not listos[jugador]:
			hubo = actuar(jugador, "listo") or hubo
	return hubo

func _cerrar_ronda_actual() -> void:
	var p0 := mesas[0].partida.puntos
	var p1 := mesas[1].partida.puntos
	var diferencia := p0 - p1
	var ganador_ronda := -1 if diferencia == 0 else (0 if diferencia > 0 else 1)
	if ganador_ronda != -1:
		victorias[ganador_ronda] += 1
	cierre_anterior = {
		"ronda": ronda_actual,
		"umbral": umbral_actual(),
		"puntos": [p0, p1],
		"ganador": ganador_ronda,
	}
	if ronda_actual >= total_rondas:
		fin = true
		var dif_total: int = victorias[0] - victorias[1]
		ganador = -1 if dif_total == 0 else (0 if dif_total > 0 else 1)
	else:
		ronda_actual += 1
		turno = -1
		listos = [false, false]
		_preparar_mesas_ronda()

func _iniciar_revancha() -> void:
	ronda_actual = 1
	victorias = [0, 0]
	cierre_anterior = {}
	revancha = [false, false]
	fin = false
	abandono = false
	ganador = -1
	en_curso = true
	listos = [true, true]
	_preparar_mesas_ronda()
	apertura = 1 - apertura
	turno = apertura
	_repartir()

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
	var prev_puntos: Array = cierre_anterior.get("puntos", [0, 0])
	datos.merge({
		"revision": revision, "listo": listos[jugador], "rival_listo": listos[1 - jugador],
		"turno": turno, "rival": otro.puntos, "manos_rival": otro.manos_resueltas,
		"fin": fin, "ganador": ganador, "abandono": abandono,
		"modo": modo, "umbral": umbral_actual(),
		"ronda": ronda_actual, "total_rondas": total_rondas,
		"victorias": victorias[jugador], "victorias_rival": victorias[1 - jugador],
		"en_curso": en_curso,
		"revancha": revancha[jugador], "rival_revancha": revancha[1 - jugador],
		"ronda_previa_puntos": int(prev_puntos[jugador]),
		"ronda_previa_rival": int(prev_puntos[1 - jugador]),
		"ronda_previa_ganador": int(cierre_anterior.get("ganador", -1)),
	})
	return datos
