class_name LeccionAvanzada
extends RefCounted
## Segunda lección opcional del Custodio (I14-02): Relojes, Máscara, Velas y Llaves
## sobre un ControladorMesa aislado. Todos los textos se calculan desde la vista pública
## sin anticipar jamás un valor privado.

const Ronda := preload("res://duelo/ronda.gd")

const MAZO_ORDEN := [
	[Palos.RELOJES, 6],
	[Palos.MASCARAS, 9],
	[Palos.VELAS, 4],
	[Palos.LLAVES, 3],
	[Palos.VELAS, 2],
]

static func preparar(practica: ControladorMesa) -> void:
	practica.reiniciar(14)
	practica.partida.mazo.clear()
	for entrada: Array in MAZO_ORDEN:
		practica.partida.mazo.append(FabricaCartas.crear_carta(str(entrada[0]), int(entrada[1])))
	practica.procesar_comando(IniciarMano.new())

static func actuar(practica: ControladorMesa, accion: String) -> StringName:
	match accion:
		"pedir":
			var res := practica.procesar_comando(PedirCarta.new())
			return &"naipe" if res.aceptado else &""
		"plantarse":
			var res := practica.procesar_comando(Plantarse.new())
			if not res.aceptado:
				return &""
			var vista := practica.obtener_vista()
			var ultima: Dictionary = vista.get("ultima_mano", {})
			return &"quiebra" if bool(ultima.get("quiebra", false)) else &"sello"
		"llave":
			var vista := practica.obtener_vista()
			var llaves: Array = vista.get("llaves_disponibles", [])
			if llaves.is_empty():
				return &""
			var res := practica.procesar_comando(DevolverLlave.new(str(llaves[0])))
			return &"naipe" if res.aceptado else &""
		"repetir":
			preparar(practica)
			return &"campana"
	return &""

static func presentacion(practica: ControladorMesa) -> Dictionary:
	var vista: Dictionary = practica.obtener_vista()
	var publica := Ronda.mano_publica(practica)
	var fase: String = str(vista.get("fase", "decision"))
	var umbral: int = int(vista.get("umbral", 17))
	var intervalo: Dictionary = vista.get("intervalo", {})
	var ocultas: int = int(intervalo.get("ocultas", 0))
	var minimo: int = int(intervalo.get("minimo", 0))
	var maximo: int = int(intervalo.get("maximo", 0))
	var conocido: int = int(intervalo.get("conocido", 0))
	var llaves: Array = vista.get("llaves_disponibles", [])
	var acciones: Dictionary = vista.get("acciones", {})
	var cartas: Array = vista.get("cartas", [])

	if fase == "decision":
		var cuenta := "%d a %d" % [minimo, maximo] if ocultas > 0 else "Suma %d" % conocido
		var partes := PackedStringArray()
		for c: Dictionary in cartas:
			var palo := str(c.get("palo", ""))
			if palo == Palos.RELOJES and not bool(c.get("oculta", false)):
				partes.append("Relojes %d cuenta %d" % [int(c.get("valor", 0)), int(c.get("valor_efectivo", 0))])
			elif palo == Palos.MASCARAS and bool(c.get("oculta", false)):
				partes.append("Máscara oculta (1–10)")
			elif palo == Palos.VELAS and not bool(c.get("oculta", false)):
				partes.append("Velas %d (+1 mult.)" % int(c.get("valor_efectivo", 0)))
		if not llaves.is_empty():
			partes.append("Llave lista para cambiar")
		var pista := "  ·  ".join(partes) if not partes.is_empty() else "Decide sin coste para tu campaña."
		var dialogo := "«Un 6 de Relojes cuenta 5 y la Máscara esconde de 1 a 10.\nLa suma visible es %d a %d. Tú decides.»" % [minimo, maximo]
		if maximo > umbral:
			dialogo = "«Tu rango visible es %d a %d: ya podría superar %d.\n¿Te plantas ahora o cambias el destino?»" % [minimo, maximo, umbral]
		var botones: Array = [["Plantarse", "plantarse"]]
		if bool(acciones.get("pedir", false)):
			botones.push_front(["Pedir carta", "pedir"])
		if not llaves.is_empty():
			botones.append(["Cambiar Llave", "llave"])
		return {
			"cartas": publica.cartas,
			"cara": 1 if maximo <= umbral else 2,
			"dialogo": dialogo,
			"cuenta": cuenta,
			"pista": pista,
			"quiebra": false,
			"resuelta": false,
			"botones": botones,
		}

	var ultima: Dictionary = vista.get("ultima_mano", {})
	var quiebra: bool = bool(ultima.get("quiebra", false))
	var total: int = int(ultima.get("total", 0))
	var multiplicador: int = int(ultima.get("multiplicador", 1))
	var puntos: int = int(ultima.get("puntos", 0))
	var aportes := _aportes_palos(cartas, ultima)
	if quiebra:
		return {
			"cartas": publica.cartas,
			"cara": 2,
			"dialogo": "«Sello en cero: %d supera el umbral de %d.\nCon una Máscara oculta, pedir podía pasarte del límite.»" % [total, umbral],
			"cuenta": "0  ·  Quiebra (%d supera %d)" % [total, umbral],
			"pista": aportes,
			"quiebra": true,
			"resuelta": true,
			"botones": [["Repetir situación", "repetir"], ["Terminar", "terminar"]],
		}
	return {
		"cartas": publica.cartas,
		"cara": 3,
		"dialogo": "«Sello estampado: %d puntos.\nCon el rango anterior, pedir otra carta podía superar %d.»" % [puntos, umbral],
		"cuenta": "%d × %d = %d puntos" % [total, multiplicador, puntos],
		"pista": aportes,
		"quiebra": false,
		"resuelta": true,
		"botones": [["Repetir situación", "repetir"], ["Terminar", "terminar"]],
	}

static func _aportes_palos(cartas: Array, ultima: Dictionary) -> String:
	var partes := PackedStringArray()
	for c: Dictionary in cartas:
		var palo := str(c.get("palo", ""))
		var val := int(c.get("valor", 0))
		var ef := int(c.get("valor_efectivo", val))
		match palo:
			Palos.RELOJES:
				partes.append("Relojes %d→%d" % [val, ef])
			Palos.MASCARAS:
				partes.append("Máscara=%d" % ef)
			Palos.VELAS:
				partes.append("Velas %d (+1 mult.)" % ef)
			Palos.LLAVES:
				partes.append("Llaves %d" % ef)
	var patrones: Array = ultima.get("patrones", [])
	if not patrones.is_empty():
		partes.append(", ".join(patrones))
	return "  ·  ".join(partes)
