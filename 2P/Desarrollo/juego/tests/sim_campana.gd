extends SceneTree
## Simula campañas completas con CampanaCasino, ControladorMesa y los comandos reales.
## La estrategia solo usa la vista pública. Informa, por mesa, cuántos intentos llegan y cuántos la superan.
##
## godot --headless --path . --script res://tests/sim_campana.gd -- --semillas=1000
##   --margen=6           solo ese margen (por omisión 4, 6 y 8)
##   --grupo=i10          compara sin compras, Corona/Sello y una compra de cada servicio de baraja
##                        otros grupos: base (por omisión), i702, i703, i809, curva, moneda o todas.
##   --extra-sello=N      fichas extra por victoria, solo en la simulación
##   --extra-campanada=N  fichas extra por campanada restante al ganar
##   --extra-exacto=N     fichas extra por Punto exacto al ganar (además del premio vigente)
##   --cambio=clave=valor cambia un dato en memoria antes de simular; se puede repetir.
##                        mesa.<id>.<meta|campanadas|umbral>=N · objeto.<id>.<precio|usos_por_mesa|fichas_por_uso|maximo_llevado>=N
##   --detalle            añade Quiebras, campanadas restantes, fichas y compras por estrategia
##   --recompensas        toma la carta de menor valor efectivo; --sin-vela desactiva la Vela de Racha ×2.
##   --fichas-custodio    cobra las fichas del Custodio en vez de elegir una carta u omitir.
##   --cobro-custodio=4  compara +4 con el cobro vigente, solo con --fichas-custodio.
##   --cobrar-tres-sellos añade el cobro simulado de +3 en el segundo y tercer sello
##   --economia-i14      imprime primera compra, saldo de salida y eliminaciones por mesa.
##   --usos-corona=N      la Corona deja de actuar tras N activaciones en cada mesa (I15-P7, 0 = sin límite).
##                        El juego no tiene ese límite: lo aplica la simulación.
##   --desde=N            primera semilla, para repartir una corrida entre procesos.
##   --json               imprime una línea JSON por estrategia en vez de las tablas.
##
## Todas las variantes usan las mismas semillas: la semilla n baraja igual cada mesa en cada estrategia.

## I5: el objeto inicial lo regala la anfitriona y la tienda abre tras el primer sello, así que
## las compras empiezan antes del Recaudador. «compras» es una lista de prioridad: en cada visita
## a la tienda se compra en ese orden todo lo que alcance, sin ahorrar, y se repite mientras se pueda
## (la Lente hasta su máximo).
const SERVICIOS := ["eliminar", "subir", "bajar"]
const GRUPOS := {
	"i10": [
		{"nombre": "Sin compras", "inicial": "", "compras": []},
		{"nombre": "Solo Corona", "inicial": "", "compras": ["corona"]},
		{"nombre": "Solo Sello", "inicial": "", "compras": ["prudente"]},
		{"nombre": "Corona y Sello", "inicial": "", "compras": ["corona", "prudente"]},
		{"nombre": "Servicios", "inicial": "", "compras": [], "servicios": true},
		{"nombre": "Corona, Sello y servicios", "inicial": "", "compras": ["corona", "prudente"], "servicios": true},
		{"nombre": "Lente inicial, Corona y Sello", "inicial": "lente", "compras": ["corona", "prudente"]},
	],
	## I15-P7: las estrategias que llevan la Corona.
	"corona": [
		{"nombre": "Solo Corona", "inicial": "", "compras": ["corona"]},
		{"nombre": "Corona y Sello", "inicial": "", "compras": ["corona", "prudente"]},
		{"nombre": "Corona, Sello y servicios", "inicial": "", "compras": ["corona", "prudente"], "servicios": true},
	],
	"base": [
		{"nombre": "Sin objeto ni compras", "inicial": "", "compras": []},
		{"nombre": "Inicial Lente", "inicial": "lente", "compras": []},
		{"nombre": "Inicial Sello del prudente", "inicial": "prudente", "compras": []},
		{"nombre": "Inicial Moneda mellada", "inicial": "moneda", "compras": []},
		{"nombre": "Inicial Lente, luego Corona y Sello", "inicial": "lente", "compras": ["corona", "prudente"]},
	],
	## I7-02: cada objeto inicial sin compras y con la misma política de tienda.
	"i702": [
		{"nombre": "Sin objeto ni compras", "inicial": "", "compras": []},
		{"nombre": "Sin objeto, compra", "inicial": "", "compras": ["corona", "prudente", "lente"]},
		{"nombre": "Lente ni compras", "inicial": "lente", "compras": []},
		{"nombre": "Lente, compra", "inicial": "lente", "compras": ["corona", "prudente", "lente"]},
		{"nombre": "Sello ni compras", "inicial": "prudente", "compras": []},
		{"nombre": "Sello, compra", "inicial": "prudente", "compras": ["corona", "prudente", "lente"]},
		{"nombre": "Moneda ni compras", "inicial": "moneda", "compras": []},
		{"nombre": "Moneda, compra", "inicial": "moneda", "compras": ["corona", "prudente", "lente"]},
	],
	## I7-03: Corona sola, Sello solo y ambos, sin objeto inicial, frente a la referencia sin compras.
	"i703": [
		{"nombre": "Sin objeto ni compras", "inicial": "", "compras": []},
		{"nombre": "Solo Corona", "inicial": "", "compras": ["corona"]},
		{"nombre": "Solo Sello", "inicial": "", "compras": ["prudente"]},
		{"nombre": "Corona y Sello", "inicial": "", "compras": ["corona", "prudente"]},
	],
	## Barridos de la Moneda: su utilidad está en adelantar compras.
	"moneda": [
		{"nombre": "Sin objeto, compra", "inicial": "", "compras": ["corona", "prudente", "lente"]},
		{"nombre": "Moneda ni compras", "inicial": "moneda", "compras": []},
		{"nombre": "Moneda, compra", "inicial": "moneda", "compras": ["corona", "prudente", "lente"]},
	],
	## I8-09: efectos de juego de las decisiones morales. «decisiones» elige la opción de M1–M3
	## al terminar la mesa correspondiente: M1 firmar da 5 fichas, M2 aceptar una campanada en la
	## Coleccionista y M3 «en la baraja» añade una Máscara de 10.
	"i809": [
		{"nombre": "Sin objeto ni compras", "inicial": "", "compras": []},
		{"nombre": "Sin compras · M2 acepta", "inicial": "", "compras": [], "decisiones": {"m2": "aceptar"}},
		{"nombre": "Sin compras · M3 en la baraja", "inicial": "", "compras": [], "decisiones": {"m3": "en_la_baraja"}},
		{"nombre": "Sin compras · M1, M2 y M3 de sombra", "inicial": "", "compras": [], "decisiones": {"m1": "firmar", "m2": "aceptar", "m3": "en_la_baraja"}},
		{"nombre": "Sin objeto, compra", "inicial": "", "compras": ["corona", "prudente", "lente"]},
		{"nombre": "Compra · M1 firma", "inicial": "", "compras": ["corona", "prudente", "lente"], "decisiones": {"m1": "firmar"}},
		{"nombre": "Compra · M1, M2 y M3 de sombra", "inicial": "", "compras": ["corona", "prudente", "lente"], "decisiones": {"m1": "firmar", "m2": "aceptar", "m3": "en_la_baraja"}},
	],
	## Barridos de un parámetro: la referencia sin compras y la política de tienda sin objeto inicial.
	"curva": [
		{"nombre": "Sin objeto ni compras", "inicial": "", "compras": []},
		{"nombre": "Sin objeto, compra", "inicial": "", "compras": ["corona", "prudente", "lente"]},
	],
}
const MARGENES := [4, 6, 8]

func _init() -> void:
	var semillas := 500
	var desde := 0
	var usos_corona := 0
	var margenes: Array = MARGENES
	var grupo := "base"
	var cambios := PackedStringArray()
	var extras := {"sello": 0, "campanada": 0, "exacto": 0}
	var argumentos := OS.get_cmdline_user_args()
	var cobro_custodio := CampanaCasino.FICHAS_CUSTODIO
	for argumento in argumentos:
		if argumento == "--cobro-custodio=4": cobro_custodio = 4
		if argumento.begins_with("--semillas="): semillas = int(argumento.get_slice("=", 1))
		if argumento.begins_with("--desde="): desde = int(argumento.get_slice("=", 1))
		if argumento.begins_with("--usos-corona="): usos_corona = int(argumento.get_slice("=", 1))
		if argumento.begins_with("--margen="): margenes = [int(argumento.get_slice("=", 1))]
		if argumento.begins_with("--grupo="): grupo = argumento.get_slice("=", 1)
		if argumento.begins_with("--cambio="): cambios.append(argumento.trim_prefix("--cambio="))
		for clave: String in extras:
			var prefijo := "--extra-%s=" % clave
			if argumento.begins_with(prefijo): extras[clave] = maxi(0, int(argumento.trim_prefix(prefijo)))
	for cambio in cambios:
		if not aplicar_cambio(cambio):
			printerr("Cambio no reconocido: ", cambio)
			quit(1)
			return
	extras["cobro_custodio"] = cobro_custodio
	extras["cobrar_tres"] = argumentos.has("--cobrar-tres-sellos")
	extras["usos_corona"] = usos_corona
	var estrategias: Array = []
	if grupo == "todas":
		for nombre: String in ["i702", "i703"]: estrategias.append_array(GRUPOS[nombre])
	else:
		estrategias = GRUPOS.get(grupo, GRUPOS.base)
	var tomar_cartas := argumentos.has("--recompensas")
	if argumentos.has("--json"):
		for estrategia: Dictionary in estrategias:
			for margen: int in margenes:
				var datos := simular(semillas, estrategia, margen, tomar_cartas, extras, desde)
				datos.merge({"estrategia": estrategia.nombre, "margen": margen, "desde": desde, "semillas": semillas,
					"usos_corona": usos_corona, "cambios": cambios})
				print(JSON.stringify(datos))
		quit()
		return
	var detalle := argumentos.has("--detalle")
	var lineas := PackedStringArray(["| Estrategia | Margen | Custodio | Recaudador | Coleccionista | Dueño | Campañas ganadas |", "|---|---:|---:|---:|---:|---:|---:|"])
	var detalles := PackedStringArray(["| Estrategia | Margen | Quiebras por intento (C/R/Co/D) | Campanadas al ganar (C/R/Co/D) | Fichas de la Moneda | Gasto en tienda | Compras (intentos · mesa media) |", "|---|---:|---|---|---:|---:|---|"])
	var economia_i14 := PackedStringArray(["| Estrategia | Margen | Primera compra antes de R / Co / D | Saldo medio al salir | Eliminaciones C / R / Co / D |", "|---|---:|---|---:|---|"])
	var economia := PackedStringArray(["| Estrategia | Margen | Saldo al ganar (C/R/Co/D) | ≥3 transacciones antes del Dueño | Con Corona y Sello al llegar | Charla D disponible* | Gana con charla D disponible* |", "|---|---:|---|---:|---:|---:|---:|"])
	for estrategia: Dictionary in estrategias:
		for margen: int in margenes:
			var r := simular(semillas, estrategia, margen, tomar_cartas, extras, desde)
			var celdas := PackedStringArray()
			for mesa in range(4):
				celdas.append("%s/%s (%d %%)" % [r.superan[mesa], r.llegan[mesa], roundi(100.0 * r.superan[mesa] / maxi(1, r.llegan[mesa]))])
			lineas.append("| %s | %s | %s | %d %% |" % [estrategia.nombre, margen, " | ".join(celdas), roundi(100.0 * r.superan[3] / semillas)])
			var quiebras := PackedStringArray()
			var restantes := PackedStringArray()
			var saldos := PackedStringArray()
			for mesa in range(4):
				quiebras.append("%.1f" % (float(r.quiebras[mesa]) / maxi(1, r.llegan[mesa])))
				restantes.append("%.1f" % (float(r.campanadas[mesa]) / maxi(1, r.superan[mesa])))
				saldos.append("%.1f" % (float(r.saldos[mesa]) / maxi(1, r.superan[mesa])))
			economia.append("| %s | %d | %s | %d/%d | %d/%d | %d/%d | %d |" % [estrategia.nombre, margen,
				" / ".join(saldos), r.tres, r.llegan[3], r.combo, r.llegan[3], r.charla_d, r.llegan[3], r.victoria_con_d])
			var primera := "%d / %d / %d" % [r.primera_compra[1], r.primera_compra[2], r.primera_compra[3]]
			var eliminaciones := "%d / %d / %d / %d" % [
				r.llegan[0] - r.superan[0], r.llegan[1] - r.superan[1],
				r.llegan[2] - r.superan[2], r.llegan[3] - r.superan[3]]
			economia_i14.append("| %s | %d | %s | %.2f | %s |" % [
				estrategia.nombre, margen, primera, float(r.saldo_salida) / maxi(1, semillas), eliminaciones])
			var compras := PackedStringArray()
			for id: String in r.compras:
				var dato: Dictionary = r.compras[id]
				compras.append("%s %d · %.1f" % [id, dato.intentos, float(dato.suma_mesa) / maxi(1, dato.veces)])
			detalles.append("| %s | %s | %s | %s | %.1f | %.1f | %s |" % [estrategia.nombre, margen, " / ".join(quiebras), " / ".join(restantes),
				float(r.fichas_moneda) / semillas, float(r.gasto) / semillas, ", ".join(compras) if not compras.is_empty() else "—"])
	print("Semillas: %d · Recompensas: %s · Cambios: %s" % [semillas, "tomar la de menor valor efectivo" if tomar_cartas else "omitir", ", ".join(cambios) if not cambios.is_empty() else "ninguno"])
	if argumentos.has("--fichas-custodio"):
		print("Custodio: cobrar +%d fichas" % cobro_custodio)
	if argumentos.has("--economia-i14"):
		print("\n".join(economia_i14))
	print("\n".join(lineas))
	if detalle:
		print("")
		print("\n".join(detalles))
	if grupo == "i10":
		print("Bonos de simulación: ", extras)
		print("\n".join(economia))
		print("* Supone que el jugador completó las preguntas de la Restauradora. La simulación mide el acceso a la charla.")
	quit()

## Cambia un valor de las mesas o de la tienda en memoria. Los recursos están precargados, así que
## la campaña, el controlador y los objetos leen el valor nuevo. Devuelve false si la clave no existe.
static func aplicar_cambio(cambio: String) -> bool:
	var par := cambio.split("=", false)
	if par.size() != 2 or not par[1].is_valid_int(): return false
	var partes := par[0].split(".", false)
	if partes.size() != 3: return false
	var recurso: Resource = null
	if partes[0] == "mesa": recurso = CampanaCasino.MESAS_CAMPANA.de(partes[1])
	elif partes[0] == "objeto": recurso = CampanaCasino.TIENDA.buscar(partes[1])
	if recurso == null or not partes[2] in recurso: return false
	recurso.set(partes[2], int(par[1]))
	return true

static func simular(semillas: int, estrategia: Dictionary, margen: int, tomar_cartas := false, extras: Dictionary = {}, desde := 0) -> Dictionary:
	var r := {"llegan": [0, 0, 0, 0], "superan": [0, 0, 0, 0], "quiebras": [0, 0, 0, 0], "campanadas": [0, 0, 0, 0],
		"fichas_moneda": 0, "gasto": 0, "compras": {}, "saldos": [0, 0, 0, 0], "tres": 0, "combo": 0,
		"charla_d": 0, "victoria_con_d": 0, "primera_compra": [0, 0, 0, 0], "saldo_salida": 0, "superadas": [], "coronas": [[], [], [], []], "manos": [0, 0, 0, 0]}
	for semilla in range(desde, desde + semillas):
		var registro := {}
		var superadas := campana(semilla, estrategia, margen, tomar_cartas, registro, extras)
		r.superadas.append(superadas)
		r.saldo_salida += registro.saldo_salida
		if not registro.compras.is_empty():
			r.primera_compra[registro.compras[0][1]] += 1
		if superadas >= 3:
			r.tres += int(registro.compras.size() >= 3)
			r.combo += int(registro.combo)
			r.charla_d += int(registro.charla_d)
			r.victoria_con_d += int(registro.charla_d and superadas == 4)
		for mesa in range(4):
			if superadas >= mesa: r.llegan[mesa] += 1
			if superadas > mesa: r.superan[mesa] += 1
		for mesa: int in registro.get("mesas", {}):
			var dato: Dictionary = registro.mesas[mesa]
			r.quiebras[mesa] += dato.quiebras
			r.coronas[mesa].append(dato.corona)
			r.manos[mesa] += dato.manos
			if dato.victoria:
				r.campanadas[mesa] += dato.campanadas
				r.saldos[mesa] += dato.saldo
		r.fichas_moneda += int(registro.get("fichas_moneda", 0))
		r.gasto += int(registro.get("gasto", 0))
		var vistos := {}
		for compra: Array in registro.get("compras", []):
			var id: String = compra[0]
			if not r.compras.has(id): r.compras[id] = {"intentos": 0, "veces": 0, "suma_mesa": 0}
			r.compras[id].veces += 1
			r.compras[id].suma_mesa += compra[1]
			if not vistos.has(id):
				vistos[id] = true
				r.compras[id].intentos += 1
	return r

## Devuelve cuántas mesas superó el intento antes de perder (4 = campaña ganada).
## «registro» recibe por mesa las Quiebras y campanadas restantes, las fichas de la Moneda, el gasto
## en la tienda y cada compra con el índice de la mesa siguiente.
static func campana(semilla: int, estrategia: Dictionary, margen: int, tomar_cartas := false, registro: Dictionary = {}, extras: Dictionary = {}) -> int:
	var c := CampanaCasino.new()
	c.azar_recompensas.seed = semilla
	c.variante_vela = not OS.get_cmdline_user_args().has("--sin-vela")
	if estrategia.inicial.is_empty(): c.recibir_invitacion()
	else: c.atender("objeto_inicial:" + estrategia.inicial)
	registro.mesas = {}
	registro.compras = []
	registro.fichas_moneda = 0
	registro.gasto = 0
	registro.combo = false
	var servicios_realizados: Array[String] = []
	var compras: Array = estrategia.get("compras", estrategia.get("amuletos", []))
	var cobrar_fichas := OS.get_cmdline_user_args().has("--fichas-custodio")
	for indice in range(4):
		if indice > 0:
			var decision := "m%d" % indice
			if estrategia.get("decisiones", {}).has(decision):
				c.atender("decision:%s:%s" % [decision, estrategia.decisiones[decision]])
			ir_de_compras(c, compras, indice, registro)
			registro.combo = c.amuletos.has("corona") and c.amuletos.has("prudente")
			if estrategia.get("servicios", false) and (compras.is_empty() or registro.combo):
				usar_servicios(c, servicios_realizados, indice, registro)
			if indice == 3:
				c.atender("historia:restauradora_pregunta_3")
				registro.charla_d = GuionCasino.paso_final_d(c) == "charla" and not c.ruta_sombra()
		c.iniciar(CampanaCasino.MESAS[indice])
		var m := ControladorMesa.new()
		m.configurar_campana(c)
		m.partida._rng.seed = semilla * 10 + indice
		m.partida.mazo.assign(c.baraja)
		m.partida.descarte.clear()
		m.partida._barajar()
		var llevaba_corona := c.amuletos.has("corona")
		var corona := {"limite": int(extras.get("usos_corona", 0)), "usos": 0}
		var victoria := jugar_mesa(m, margen, corona)
		if llevaba_corona and not c.amuletos.has("corona"):
			c.amuletos.append("corona") # El límite es por mesa.
		registro.mesas[indice] = {"quiebras": m.partida.quiebras, "campanadas": m.partida.campanadas, "victoria": victoria,
			"corona": corona.usos, "manos": m.partida.manos_resueltas}
		registro.fichas_moneda += int(m._objetos.usos.get("moneda", 0)) * CampanaCasino.TIENDA.buscar("moneda").fichas_por_uso
		c.cerrar(victoria, m.exactos)
		if victoria:
			c.ingresar(int(extras.get("sello", 0)) + int(extras.get("campanada", 0)) * m.partida.campanadas
				+ int(extras.get("exacto", 0)) * m.exactos)
		if c.hay_recompensa():
			var eleccion := -1
			if indice in [1, 2] and extras.get("cobrar_tres", false):
				# Alternativa experimental a tomar carta, fuera de la economía de producción.
				c.ingresar(CampanaCasino.FICHAS_CUSTODIO)
			elif indice == 0 and cobrar_fichas:
				eleccion = CampanaCasino.COBRAR_RECOMPENSA
			elif tomar_cartas:
				eleccion = _carta_menor(c.opciones_recompensa())
			c.resolver_recompensa(eleccion)
			if eleccion == CampanaCasino.COBRAR_RECOMPENSA:
				var cobro: int = extras.get("cobro_custodio", CampanaCasino.FICHAS_CUSTODIO)
				c.ingresar(cobro - CampanaCasino.FICHAS_CUSTODIO)
		registro.saldo_salida = c.saldo
		registro.mesas[indice].saldo = c.saldo
		m.free()
		if not victoria: return indice
	return 4

## Compra en orden de prioridad todo lo que alcance y repite mientras alguna compra entre.
static func ir_de_compras(c: CampanaCasino, compras: Array, indice: int, registro: Dictionary) -> void:
	var compro := true
	while compro:
		compro = false
		for id: String in compras:
			var precio := CampanaCasino.TIENDA.buscar(id).precio
			if c.comprar(id):
				registro.compras.append([id, indice])
				registro.gasto += precio
				compro = true

## Cada servicio se usa una vez por intento y solo sobre cartas admitidas por el Gabinete.
## Retirar y bajar priorizan valores altos. Subir potencia una Llave baja para devolverla si hace falta.
static func usar_servicios(c: CampanaCasino, realizados: Array[String], indice: int, registro: Dictionary) -> void:
	for id: String in SERVICIOS:
		if realizados.has(id): continue
		var elegida: CartaEnPartida
		var mejor := -11
		var sentido := -1 if id == "subir" else 1
		for carta: CartaEnPartida in c.baraja:
			if id == "subir" and carta.definicion.palo != Palos.LLAVES: continue
			if not c.impedimento(id, carta).is_empty(): continue
			var prioridad := carta.valor_efectivo() * sentido
			if prioridad > mejor:
				mejor = prioridad
				elegida = carta
		if elegida != null and c.comprar(id, elegida):
			realizados.append(id)
			registro.compras.append([id, indice])
			registro.gasto += CampanaCasino.TIENDA.buscar(id).precio

static func _carta_menor(opciones: Array[Dictionary]) -> int:
	var elegida := 0
	var menor := 11
	for i in range(opciones.size()):
		var carta := opciones[i]
		var valor: int = maxi(1, carta.valor - 1) if carta.palo == Palos.RELOJES else carta.valor
		if valor < menor:
			menor = valor
			elegida = i
	return elegida

## «corona» recibe las activaciones y, si trae un límite, retira el amuleto al agotarlo.
static func jugar_mesa(m: ControladorMesa, margen: int, corona := {"limite": 0, "usos": 0}) -> bool:
	var manos := 0
	for _paso in range(600):
		var v := m.obtener_vista()
		if int(v.resumen_intento.manos) > manos:
			manos = int(v.resumen_intento.manos)
			corona.usos += int(int(v.ultima_mano.get("corona", 0)) > 0)
			if corona.limite > 0 and corona.usos >= corona.limite:
				m.campana.amuletos.erase("corona")
		if v.terminado: return bool(v.victoria)
		if v.fase == "preparado":
			m.procesar_comando(IniciarMano.new())
			continue
		var iv: Dictionary = v.intervalo
		if int(iv.ocultas) > 0 and m.usar_lente(): continue
		var umbral := int(v.umbral)
		if int(iv.minimo) > umbral:
			var llave := _mejor_llave(v)
			if not llave.is_empty():
				m.procesar_comando(DevolverLlave.new(llave))
				continue
			m.procesar_comando(Plantarse.new())
			continue
		var quiere := (float(iv.minimo) + float(iv.maximo)) / 2.0 <= umbral - margen
		if quiere and bool(v.acciones.pedir):
			m.procesar_comando(PedirCarta.new())
		else:
			m.procesar_comando(Plantarse.new())
	return false

static func _mejor_llave(v: Dictionary) -> String:
	var elegida := ""
	var valor := -1
	for carta: Dictionary in v.cartas:
		if v.llaves_disponibles.has(carta.id) and int(carta.valor) > valor:
			valor = int(carta.valor)
			elegida = carta.id
	return elegida
