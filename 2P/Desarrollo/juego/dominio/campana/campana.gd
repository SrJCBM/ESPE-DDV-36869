class_name CampanaCasino
extends RefCounted
## Recursos de un intento local. Solo un encuentro activo puede pagar su recompensa.

const MESAS := ["custodio", "recaudador", "coleccionista", "dueno"]
const NOMBRES := {"entrada":"Entrada al casino", "vestibulo":"Vestíbulo", "pasillo_custodio":"Pasillo del Custodio", "pasillo_recaudador":"Pasillo del Recaudador", "pasillo_coleccionista":"Pasillo de la Coleccionista","pasillo_dueno":"Pasillo del Dueño", "tienda":"Gabinete", "custodio":"El Custodio", "recaudador":"El Recaudador", "coleccionista":"La Coleccionista", "dueno":"El Dueño de la Casa"}
## Objetos que la anfitriona ofrece gratis al aceptar la invitación (I5). Uno por intento.
const OBJETOS_INICIALES := ["lente", "prudente", "moneda"]
const COBRAR_RECOMPENSA := -2
const PASAR_RECOMPENSA := -1
const FICHAS_CUSTODIO := 3
## Sellos que exige cada espacio que no es una mesa (I5). Todos piden además la invitación;
## un espacio que no figura aquí está siempre abierto.
const ACCESO := {"pasillo_custodio": 0, "pasillo_recaudador": 1, "tienda": 1, "pasillo_coleccionista": 2, "pasillo_dueno": 3}
## Catálogos de datos (Resources): condiciones de las mesas y productos de la tienda.
const MESAS_CAMPANA: CatalogoMesas = preload("res://datos/mesas/mesas_campana.tres")
const TIENDA: CatalogoTienda = preload("res://datos/tienda/catalogo_tienda.tres")
var recibida := false
var saldo := 0
## Compras y servicios completados en el Gabinete durante este intento.
var transacciones_gabinete := 0
## Variante de presentación elegida al comenzar el viaje.
var experiencia_casual := false
var superadas := 0
var activa := ""
var derrota := false
var lentes := 0
var amuletos: Array[String] = []
var baraja: Array[CartaEnPartida] = []
## id_instancia → cambio aplicado (+1 o −1). Una carta solo se ajusta una vez por intento.
var ajustadas := {}
## id_instancia de las cartas ganadas como recompensa.
var ganadas := {}
## Cartas retiradas en la tienda: [{"palo", "valor"}].
var retiradas: Array[Dictionary] = []
## Variante de I5: una de las tres cartas de recompensa es una Vela que cuenta doble para Racha.
var variante_vela := true
## Elecciones y descubrimientos de la historia (I5-10): motivo, tono, farolero, lo ya visto…
## Claves y valores son textos; se guardan con la partida.
var historia := {}
## Campanadas que sonaron en todo el intento (I8, guion §5): cada una es un año, y son las
## fichas propias que Klein reconoce en la oferta del Dueño (M4).
var gastadas := 0
## Nombre firmado en la invitación (I8-08). Vacío: el nombre por defecto del guion.
var nombre := ""
var apellido := ""
## -1 identifica un recibo anterior que no guardaba el importe.
var premio_pendiente := -1
var _recompensas: Array[CartaDef] = []
var azar_recompensas := RandomNumberGenerator.new()

## Límites de los objetos: se leen del catálogo de la tienda, nunca se repiten en el código.
static func usos_por_mesa(id: String) -> int:
	var producto := TIENDA.buscar(id)
	return producto.usos_por_mesa if producto != null else 0

static func maximo_llevado(id: String) -> int:
	var producto := TIENDA.buscar(id)
	return producto.maximo_llevado if producto != null else 0

## Las fichas solo cambian por estos dos métodos, para que nadie las deje en negativo.
func ingresar(fichas: int) -> void:
	saldo += maxi(0, fichas)

func gastar(fichas: int) -> bool:
	if fichas < 0 or saldo < fichas:
		return false
	saldo -= fichas
	return true

func recibir_invitacion() -> void:
	if recibida: return
	recibida = true
	saldo = 10
	baraja = FabricaCartas.crear_baraja()

## Condiciones de progreso que usan los diálogos: «sin_invitacion», «con_invitacion»,
## «sellos==N», «sellos>=N», «historia:clave=valor» y «historia:clave» (la clave existe).
## «sombra==N» y «sombra>=N» comparan `moral.sombra`; «transacciones>=N» cuenta compras y servicios.
## «a&b» exige ambas.
## «no:» delante niega cualquier otra. Una condición desconocida no se cumple.
func cumple(condicion: String) -> bool:
	# «a&b»: todas a la vez. Se resuelve antes que «no:», que niega solo su parte.
	if condicion.contains("&"):
		for parte in condicion.split("&"):
			if not cumple(parte):
				return false
		return true
	# Los ecos (`intentos>=N`) dependen del progreso entre intentos, que lee GuionCasino.
	if condicion.begins_with("intentos>="):
		return false
	if condicion.begins_with("no:"):
		return not cumple(condicion.trim_prefix("no:"))
	if condicion.begins_with("historia:"):
		var par := condicion.trim_prefix("historia:").split("=", true, 1)
		if par.size() == 1:
			return historia.has(par[0])
		return str(historia.get(par[0], "")) == par[1]
	match condicion:
		"sin_invitacion": return not recibida
		"con_invitacion": return recibida
	for prefijo in ["sombra==", "sombra>="]:
		if condicion.begins_with(prefijo) and condicion.trim_prefix(prefijo).is_valid_int():
			var sombra := int(historia.get("moral.sombra", "0"))
			var valor := int(condicion.trim_prefix(prefijo))
			return sombra == valor if prefijo == "sombra==" else sombra >= valor
	if condicion.begins_with("sellos==") and condicion.trim_prefix("sellos==").is_valid_int():
		return superadas == int(condicion.trim_prefix("sellos=="))
	if condicion.begins_with("sellos>=") and condicion.trim_prefix("sellos>=").is_valid_int():
		return superadas >= int(condicion.trim_prefix("sellos>="))
	if condicion.begins_with("transacciones>=") and condicion.trim_prefix("transacciones>=").is_valid_int():
		return transacciones_gabinete >= int(condicion.trim_prefix("transacciones>="))
	push_warning("Condición de diálogo desconocida: %s" % condicion)
	return false

## Una elección de diálogo pide un cambio; la campaña decide si corresponde y lo aplica.
## «objeto_inicial:<id>» entrega la baraja, las fichas y el objeto elegido en una sola
## operación; una segunda confirmación no entrega nada. «entregar_invitacion» entrega solo
## la baraja y las fichas (pruebas y capturas).
func atender(solicitud: String) -> bool:
	if solicitud.begins_with("decision:"):
		return _decidir(solicitud.trim_prefix("decision:"))
	if solicitud.begins_with("historia:"):
		var par := solicitud.trim_prefix("historia:").split("=", true, 1)
		if par[0].is_empty():
			return false
		historia[par[0]] = par[1] if par.size() == 2 else "si"
		return true
	if solicitud == "entregar_invitacion":
		if recibida: return false
		recibir_invitacion()
		return true
	if solicitud.begins_with("objeto_inicial:"):
		var id := solicitud.trim_prefix("objeto_inicial:")
		if recibida or not OBJETOS_INICIALES.has(id): return false
		recibir_invitacion()
		if id == "lente": lentes += 1
		else: amuletos.append(id)
		return true
	return false

## La mesa avisa de cada campanada que suena al iniciar una mano.
func contar_campanada() -> void:
	gastadas += 1

func ruta_sombra() -> bool:
	return int(historia.get("moral.sombra", "0")) >= 2

func campanadas_de_regla(sala: String) -> int:
	var regla := MESAS_CAMPANA.de(sala)
	var anio_cedido: bool = sala == "coleccionista" and historia.get("decision.m2") == "aceptar"
	return regla.campanadas + int(anio_cedido)

func _decidir(solicitud: String) -> bool:
	var partes := solicitud.split(":", false)
	if partes.size() != 2 or not recibida or derrota or not activa.is_empty():
		return false
	var decision := partes[0]
	var opcion := partes[1]
	var clave := "decision." + decision
	var opciones := {"m1": ["firmar", "rechazar"], "m2": ["aceptar", "acompanar", "irse"],
		"m3": ["liberado", "en_la_baraja", "vitrina"], "m4": ["propias", "todas", "ninguna", "ocupar"]}
	if historia.has(clave) or not opcion in opciones.get(decision, []):
		return false
	if superadas != int(decision.right(1)) or (decision == "m4" and opcion == "ocupar" and not ruta_sombra()):
		return false
	var sombra := false
	match decision:
		"m1":
			if opcion == "firmar":
				historia["tobias.estado"] = "cobrado"
				ingresar(5)
				sombra = true
		"m2":
			if opcion == "aceptar":
				historia["benavides.estado"] = "cedio_su_año"
				sombra = true
		"m3":
			historia["ignacio.destino"] = opcion
			if opcion == "en_la_baraja":
				var carta := FabricaCartas.crear_carta(Palos.MASCARAS, 10)
				baraja.append(carta)
				ganadas[carta.id_instancia] = true
				historia["ignacio.carta"] = carta.id_instancia
			sombra = opcion != "liberado"
		"m4":
			historia["final.fichas"] = opcion
			sombra = opcion == "todas"
	historia[clave] = opcion
	if sombra:
		historia["moral.sombra"] = str(int(historia.get("moral.sombra", "0")) + 1)
	return true

## Estado del intento como datos simples, para la partida guardada (I5). Solo se guarda
## entre encuentros: la mesa en curso (`activa`) y la derrota no forman parte de los datos.
func a_datos() -> Dictionary:
	var cartas := []
	for carta in baraja:
		cartas.append({"id": carta.id_instancia, "palo": carta.definicion.palo,
			"valor": carta.definicion.valor_impreso, "rasgo": carta.definicion.rasgo})
	var oferta := []
	for carta in _recompensas:
		oferta.append({"palo": carta.palo, "valor": carta.valor_impreso, "rasgo": carta.rasgo})
	return {
		"recibida": recibida, "saldo": saldo, "superadas": superadas, "lentes": lentes,
		"amuletos": Array(amuletos), "baraja": cartas, "ajustadas": ajustadas.duplicate(),
		"ganadas": ganadas.keys(), "retiradas": retiradas.duplicate(true),
		"recompensas": oferta, "premio_pendiente": premio_pendiente, "variante_vela": variante_vela, "historia": historia.duplicate(), "gastadas": gastadas,
		"nombre": nombre, "apellido": apellido,
		"transacciones_gabinete": transacciones_gabinete,
		"experiencia_casual": experiencia_casual,
	}

## Reconstruye un intento desde `a_datos()`. Descarta lo que no sea válido (palos,
## valores, objetos desconocidos) en lugar de fallar: un archivo editado no rompe el juego.
static func desde_datos(datos: Dictionary) -> CampanaCasino:
	var c := CampanaCasino.new()
	c.recibida = datos.get("recibida") == true
	c.saldo = maxi(0, _entero(datos.get("saldo", 0)))
	c.transacciones_gabinete = maxi(0, _entero(datos.get("transacciones_gabinete", 0)))
	c.experiencia_casual = datos.get("experiencia_casual") == true
	c.gastadas = maxi(0, _entero(datos.get("gastadas", 0)))
	c.nombre = str(datos.get("nombre", "")).left(24)
	c.apellido = str(datos.get("apellido", "")).left(24)
	c.superadas = clampi(_entero(datos.get("superadas", 0)), 0, MESAS.size())
	c.lentes = clampi(_entero(datos.get("lentes", 0)), 0, maximo_llevado("lente"))
	c.variante_vela = datos.get("variante_vela", true) == true
	for id in _lista(datos.get("amuletos")):
		if not id is String:
			continue
		var objeto := TIENDA.buscar(id)
		if objeto != null and objeto.activacion == "automatico" and not c.amuletos.has(id):
			c.amuletos.append(id)
	for d in _lista(datos.get("baraja")):
		if not d is Dictionary or not _carta_valida(d): continue
		c.baraja.append(FabricaCartas.crear_carta(str(d.palo), int(d.valor), str(d.get("id", "")), str(d.get("rasgo", ""))))
	var ajustes: Dictionary = datos.get("ajustadas", {}) if datos.get("ajustadas") is Dictionary else {}
	for id in ajustes:
		c.ajustadas[str(id)] = clampi(_entero(ajustes[id]), -1, 1)
	for id in _lista(datos.get("ganadas")):
		if id is String:
			c.ganadas[id] = true
	for d in _lista(datos.get("retiradas")):
		if d is Dictionary and _carta_valida(d):
			c.retiradas.append({"palo": str(d.palo), "valor": int(d.valor)})
	for d in _lista(datos.get("recompensas")):
		if d is Dictionary and _carta_valida(d):
			c._recompensas.append(CartaDef.new("%s_%02d" % [d.palo, int(d.valor)], str(d.palo), int(d.valor), str(d.get("rasgo", ""))))
	if c.hay_recompensa():
		c.premio_pendiente = maxi(-1, _entero(datos.get("premio_pendiente"), -1))
	var relato = datos.get("historia", {})
	if relato is Dictionary:
		for clave in relato:
			c.historia[str(clave)] = str(relato[clave])
	return c

## Proyección pública de la baraja: ordenada por palo y valor, nunca por el mazo. Durante una
## mano (`en_mano`) las Máscaras van boca abajo, sin valor ni ajuste, para no delatar las de la mano.
func proyeccion_baraja(en_mano: bool) -> Dictionary:
	var cartas := []
	for carta in baraja:
		var id := carta.id_instancia
		var oculta := en_mano and carta.definicion.palo == Palos.MASCARAS
		var ajuste := 0 if oculta else int(ajustadas.get(id, 0))
		var notas := PackedStringArray()
		if not oculta and carta.definicion.rasgo == CartaEnPartida.RASGO_RACHA_DOBLE: notas.append("RACHA ×2")
		if ganadas.has(id): notas.append("GANADA")
		if ajuste != 0: notas.append("AJUSTE %+d" % ajuste)
		var valor: Variant = null
		var efectivo: Variant = null
		if not oculta:
			valor = carta.definicion.valor_impreso
			efectivo = carta.valor_efectivo()
		cartas.append({
			"palo": carta.definicion.palo, "oculta": oculta,
			"valor": valor, "valor_efectivo": efectivo,
			"rasgo": "" if oculta else carta.definicion.rasgo, "nota": " · ".join(notas),
			"ganada": ganadas.has(id), "ajuste": ajuste,
		})
	return {"cartas": cartas, "retiradas": retiradas.duplicate(true), "en_mano": en_mano}

## Composición de la baraja completa, independiente del orden de robo.
## La proyección de un servicio se calcula sin modificar las cartas del intento.
func estadisticas_baraja(servicio := "", objetivo_servicio: CartaEnPartida = null) -> Dictionary:
	var por_palo := {}
	for palo in Palos.TODOS:
		por_palo[palo] = 0
	var total := 0
	var suma := 0
	var altas := 0
	for carta in baraja:
		if carta == objetivo_servicio and servicio == "eliminar":
			continue
		var impreso := carta.definicion.valor_impreso
		if carta == objetivo_servicio:
			match servicio:
				"subir": impreso += 1
				"bajar": impreso -= 1
		var palo := carta.definicion.palo
		var valor := CartaEnPartida.calcular_valor_efectivo(palo, impreso)
		por_palo[palo] += 1
		total += 1
		suma += valor
		altas += int(valor >= 8)
	return {"total": total, "por_palo": por_palo, "media": float(suma) / maxi(1, total),
		"altas": altas, "porcentaje_altas": 100.0 * altas / maxi(1, total)}

static func _carta_valida(d: Dictionary) -> bool:
	var valor := _entero(d.get("valor"))
	var palo: Variant = d.get("palo")
	return palo is String and Palos.es_valido(palo) and valor >= 1 and valor <= 10

static func _lista(valor: Variant) -> Array:
	return valor if valor is Array else []

static func _entero(valor: Variant, defecto := 0) -> int:
	if valor is int:
		return valor
	if valor is float and is_finite(valor) and absf(valor) < 1.0e15 and valor == floorf(valor):
		return int(valor)
	return defecto

## Un archivo incompleto puede omitir campos de una versión anterior, pero una colección
## presente con tipo incorrecto o cartas inválidas requiere recuperar la copia anterior.
static func datos_validos(datos: Dictionary) -> bool:
	for clave in ["amuletos", "baraja", "ganadas", "retiradas", "recompensas"]:
		if datos.has(clave) and not datos[clave] is Array:
			return false
	for clave in ["baraja", "retiradas", "recompensas"]:
		for carta in _lista(datos.get(clave)):
			if not carta is Dictionary or not _carta_valida(carta):
				return false
	if datos.has("recompensas") and datos.recompensas.size() > 3:
		return false
	for id in _lista(datos.get("amuletos")):
		if not id is String:
			return false
	return true

## Objetivo de exploración derivado solo del progreso; tienda y paseos no lo cambian.
func objetivo() -> String:
	if not recibida: return "Habla con la anfitriona"
	match superadas:
		0: return "Encuentra la mesa del Custodio"
		1: return "Encuentra la mesa del Recaudador"
		2: return "Encuentra la mesa de la Coleccionista"
		3: return "Encuentra la mesa del Dueño de la Casa"
	return "Abre el portón del amanecer"

func puerta_abierta(sala: String) -> bool:
	var nivel := MESAS.find(sala)
	if nivel >= 0: return recibida and nivel <= superadas
	if ACCESO.has(sala): return recibida and superadas >= int(ACCESO[sala])
	return true

func iniciar(sala: String) -> bool:
	if derrota or not activa.is_empty() or hay_recompensa() or MESAS.find(sala) != superadas or not MESAS.has(sala) or not puerta_abierta(sala): return false
	activa = sala
	FabricaCrupieres.para(activa).al_sentarse(self)
	return true

func cerrar(victoria: bool, exactos: int) -> int:
	if activa.is_empty(): return 0
	activa = ""
	derrota = not victoria
	if derrota: return 0
	superadas += 1
	var premio := 10 + 5 * exactos
	ingresar(premio)
	if superadas < MESAS.size():
		_recompensas = OfertaCartas.generar(azar_recompensas, variante_vela)
		premio_pendiente = premio
	return premio

func hay_recompensa() -> bool:
	return not _recompensas.is_empty()

func opciones_recompensa() -> Array[Dictionary]:
	var opciones: Array[Dictionary] = []
	for carta in _recompensas:
		opciones.append({"palo": carta.palo, "valor": carta.valor_impreso, "rasgo": carta.rasgo})
	return opciones

## Se deriva de la oferta pendiente y del sello, ya presentes en partidas guardadas.
static func ofrece_fichas(sellos: int) -> bool:
	return sellos == 1

## -1 omite la oferta. Cobrar sustituye la carta y consume la misma oferta pendiente.
func resolver_recompensa(indice: int = PASAR_RECOMPENSA) -> bool:
	if not hay_recompensa() or indice < COBRAR_RECOMPENSA or indice >= _recompensas.size():
		return false
	if indice == COBRAR_RECOMPENSA:
		if not ofrece_fichas(superadas):
			return false
		ingresar(FICHAS_CUSTODIO)
	elif indice >= 0:
		var carta := _recompensas[indice]
		var nueva := FabricaCartas.crear_carta(carta.palo, carta.valor_impreso, "", carta.rasgo)
		baraja.append(nueva)
		ganadas[nueva.id_instancia] = true
	_recompensas.clear()
	premio_pendiente = -1
	return true

func impedimento(id: String, carta: CartaEnPartida = null) -> String:
	var producto := TIENDA.buscar(id)
	if producto == null or not recibida or derrota or not activa.is_empty() or hay_recompensa(): return "Compra no disponible."
	if saldo < producto.precio: return "Fichas insuficientes."
	var cantidad := lentes if id == "lente" else amuletos.count(id)
	if producto.maximo_llevado > 0 and cantidad >= producto.maximo_llevado: return "Ya llevas %s, el máximo." % producto.maximo_llevado
	if amuletos.has(id): return "Ya llevas este amuleto."
	if id in ["eliminar", "subir", "bajar"]:
		if not baraja.has(carta): return "Selecciona una carta de tu baraja."
		if es_ignacio(carta): return RECHAZO_IGNACIO
		if id == "eliminar": return "Deben quedar doce cartas." if baraja.size() <= 12 else ""
		if ajustadas.has(carta.id_instancia): return "Esta carta ya fue ajustada."
		if (id == "subir" and carta.definicion.valor_impreso >= 10) or (id == "bajar" and carta.definicion.valor_impreso <= 1): return "El valor debe quedar entre uno y diez."
	return ""

## La Restauradora no retira ni ajusta la Máscara de Ignacio (I10-01, guion §7.5).
const RECHAZO_IGNACIO := "«Esa no. Es tu maestro. A los maestros no se les recorta ni se les empeña.»"

## La Máscara de Ignacio que entregó la Coleccionista en M3. Las partidas guardadas antes de I10
## no anotaban su identidad: allí es la Máscara de diez ganada en la baraja.
func es_ignacio(carta: CartaEnPartida) -> bool:
	if carta == null or historia.get("ignacio.destino", "") != "en_la_baraja":
		return false
	var identidad := str(historia.get("ignacio.carta", ""))
	if not identidad.is_empty():
		return carta.id_instancia == identidad
	return carta.definicion.palo == Palos.MASCARAS and carta.definicion.valor_impreso == 10 and ganadas.has(carta.id_instancia)

func comprar(id: String, carta: CartaEnPartida = null) -> bool:
	if not impedimento(id, carta).is_empty(): return false
	gastar(TIENDA.buscar(id).precio)
	match id:
		"lente": lentes += 1
		"eliminar":
			baraja.erase(carta)
			retiradas.append({"palo": carta.definicion.palo, "valor": carta.definicion.valor_impreso})
		"subir", "bajar":
			var cambio := 1 if id == "subir" else -1
			carta.definicion.valor_impreso += cambio
			ajustadas[carta.id_instancia] = cambio
		_: amuletos.append(id)
	transacciones_gabinete += 1
	return true
