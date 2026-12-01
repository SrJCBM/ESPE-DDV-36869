class_name VistaPublicaMesa
extends RefCounted
## Instantánea de presentación. El controlador solo entrega datos públicos de la mano.

class Intervalo:
	extends RefCounted

	var _datos: Dictionary

	var conocido: int:
		get: return _datos.get("conocido", 0)
	var ocultas: int:
		get: return _datos.get("ocultas", 0)
	var minimo: int:
		get: return _datos.get("minimo", 0)
	var maximo: int:
		get: return _datos.get("maximo", 0)

	func _init(datos: Dictionary) -> void:
		_datos = datos

class Disponibilidad:
	extends RefCounted

	var _datos: Dictionary

	var iniciar: bool:
		get: return _datos.get("iniciar", false)
	var pedir: bool:
		get: return _datos.get("pedir", false)
	var plantarse: bool:
		get: return _datos.get("plantarse", false)
	var devolver: bool:
		get: return _datos.get("devolver", false)
	var reiniciar: bool:
		get: return _datos.get("reiniciar", true)

	func _init(datos: Dictionary) -> void:
		_datos = datos

class Carta:
	extends RefCounted

	var _datos: Dictionary

	var id: String:
		get: return _datos.get("id", "")
	var palo: String:
		get: return _datos.get("palo", "")
	var rasgo: String:
		get: return _datos.get("rasgo", "")
	var oculta: bool:
		get: return _datos.get("oculta", false)
	var valor: Variant:
		get: return _datos.get("valor", null)
	var valor_efectivo: Variant:
		get: return _datos.get("valor_efectivo", null)
	var puede_devolver: bool:
		get: return _datos.get("puede_devolver", false)

	func _init(datos: Dictionary) -> void:
		_datos = datos

	func a_diccionario() -> Dictionary:
		return _datos.duplicate(true)

class Resultado:
	extends RefCounted

	var _datos: Dictionary

	var total: int:
		get: return _datos.get("total", 0)
	var puntos: int:
		get: return _datos.get("puntos", 0)
	var quiebra: bool:
		get: return _datos.get("quiebra", false)
	var multiplicador: int:
		get: return _datos.get("multiplicador", 1)
	var velas: int:
		get: return _datos.get("velas", 0)
	var corona: int:
		get: return _datos.get("corona", 0)
	## Fichas que dio la Moneda mellada en esta mano (I7-11).
	var moneda: int:
		get: return _datos.get("moneda", 0)
	## Campanadas que devolvió el Sello del prudente en esta mano (I7-11).
	var prudente: int:
		get: return _datos.get("prudente", 0)

	var patrones: Array[String]:
		get:
			var nombres: Array[String] = []
			nombres.assign(_datos.get("patrones", []))
			return nombres
	var valores: Array[int]:
		get:
			var numeros: Array[int] = []
			numeros.assign(_datos.get("valores", []))
			return numeros
	var bonos: Dictionary[String, int]:
		get:
			var aportes: Dictionary[String, int] = {}
			aportes.assign(_datos.get("bonos", {}))
			return aportes

	func indices_del_patron(nombre: String) -> Array[int]:
		var partes: Dictionary = _datos.get("cartas_por_patron", {})
		var indices: Array[int] = []
		indices.assign(partes.get(nombre, []))
		return indices

	func _init(datos: Dictionary) -> void:
		_datos = datos

class Patron:
	extends RefCounted

	var _datos: Dictionary

	var nombre: String:
		get: return _datos.get("nombre", "")
	var estado: String:
		get: return _datos.get("estado", "")
	var detalle: String:
		get: return _datos.get("detalle", "")
	var explicacion: String:
		get: return _datos.get("explicacion", "")
	var bono: int:
		get: return _datos.get("bono", 0)
	var condicionado: bool:
		get: return _datos.get("condicionado", false)

	func _init(datos: Dictionary) -> void:
		_datos = datos

class Resumen:
	extends RefCounted

	var _datos: Dictionary

	var manos: int:
		get: return _datos.get("manos", 0)
	var validas: int:
		get: return _datos.get("validas", 0)
	var quiebras: int:
		get: return _datos.get("quiebras", 0)

	func _init(datos: Dictionary) -> void:
		_datos = datos

var _datos: Dictionary

var mesa: String:
	get: return _datos.get("mesa", "")
var fase: String:
	get: return _datos.get("fase", "preparado")
var retenidas: int:
	get: return _datos.get("retenidas", 0)
var saldo: int:
	get: return _datos.get("saldo", 0)
var campanadas: int:
	get: return _datos.get("campanadas", 0)
var presupuesto: int:
	get: return _datos.get("presupuesto", 10)
var puntos: int:
	get: return _datos.get("puntos", 0)
var meta: int:
	get: return _datos.get("meta", 200)
var umbral: int:
	get: return _datos.get("umbral", 17)
var umbral_siguiente: int:
	get: return _datos.get("umbral_siguiente", -1)
var umbral_anterior: int:
	get: return _datos.get("umbral_anterior", -1)
var mazo: int:
	get: return _datos.get("mazo", 0)
var descarte: int:
	get: return _datos.get("descarte", 0)
var numero_mano: int:
	get: return _datos.get("numero_mano", 0)
var mensaje: String:
	get: return _datos.get("mensaje", "")
var comision: bool:
	get: return _datos.get("comision", false)
var modo_demostracion: bool:
	get: return _datos.get("modo_demostracion", false)
var terminado: bool:
	get: return _datos.get("terminado", false)
var victoria: bool:
	get: return _datos.get("victoria", false)
var intervalo: Intervalo:
	get: return Intervalo.new(_datos.get("intervalo", {}))
var acciones: Disponibilidad:
	get: return Disponibilidad.new(_datos.get("acciones", {}))
var resumen_intento: Resumen:
	get: return Resumen.new(_datos.get("resumen_intento", {"manos": numero_mano}))
var ultima_mano: Resultado:
	get: return _resultado("ultima_mano")
var resultado_visible: Resultado:
	get: return _resultado("resultado_visible")

var cartas: Array[Carta]:
	get: return _cartas
var patrones_visibles: Array[Patron]:
	get: return _patrones
var llaves_disponibles: Array[String]:
	get: return _llaves

var _cartas: Array[Carta] = []
var _patrones: Array[Patron] = []
var _llaves: Array[String] = []

func _init(datos: Dictionary = {}) -> void:
	_datos = datos.duplicate(true)
	for carta: Dictionary in _datos.get("cartas", []):
		if carta.get("oculta", false):
			carta["valor"] = null
			carta["valor_efectivo"] = null
		_cartas.append(Carta.new(carta))
	for patron: Dictionary in _datos.get("patrones_visibles", []):
		_patrones.append(Patron.new(patron))
	_llaves.assign(_datos.get("llaves_disponibles", []))
	_cartas.make_read_only()
	_patrones.make_read_only()
	_llaves.make_read_only()

func _resultado(clave: String) -> Resultado:
	var datos: Dictionary = _datos.get(clave, {})
	return null if datos.is_empty() else Resultado.new(datos)

## Frontera de compatibilidad para simuladores y consumidores del formato anterior.
func a_diccionario() -> Dictionary:
	return _datos.duplicate(true)

## El mismo naipe se utiliza en recompensa, tienda y baraja.
func cartas_para_ui() -> Array[Dictionary]:
	var datos: Array[Dictionary] = []
	for carta in cartas:
		datos.append(carta.a_diccionario())
	return datos
