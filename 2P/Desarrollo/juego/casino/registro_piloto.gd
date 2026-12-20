class_name RegistroPiloto
extends RefCounted
## Activación explícita con -- --piloto, después de obtener consentimiento.
## Los eventos y contextos son vocabularios cerrados. Nunca se serializa una vista.
const EVENTOS := ["inicio", "salida", "abandono", "modo", "sala", "reparto", "primera_mano",
	"pedir", "llave", "lente", "plantarse", "quiebra", "victoria", "derrota",
	"oferta", "oferta_recuperada", "cancelacion", "recompensa", "gabinete",
	"consulta", "compra", "primera_compra", "dispositivo",
	"practica_apertura", "practica_repeticion", "practica_finalizacion", "practica_salida",
	"lan_apertura", "lan_inicio", "lan_finalizacion", "lan_salida", "lan_desconexion", "lan_revancha"]
const CONTEXTOS := ["portada", "practica", "lan", "casual", "novela", "carta", "fichas",
	"omitir", "pendiente", "seleccion", "teclado", "mando", "raton",
	"lente", "moneda", "prudente", "corona", "eliminar", "subir", "bajar"]

static var _actual: RegistroPiloto
static var actual: RegistroPiloto:
	get:
		if _actual == null:
			_actual = RegistroPiloto.new()
		return _actual

var archivo: FileAccess
var inicio := 0
var cantidad := 0
var mano := 0
var lentes := 0
var modo := ""
var _primera_mano := true
var _primera_compra := true
var _ultima_entrada := ""
var _version := ""

func _init(activar := OS.get_cmdline_user_args().has("--piloto"), ruta := "") -> void:
	if not activar:
		return
	inicio = Time.get_ticks_msec()
	if ruta.is_empty():
		ruta = "user://piloto_%d.csv" % int(Time.get_unix_time_from_system() * 1000)
	archivo = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		push_warning("No se pudo abrir el registro del piloto.")
		return
	_version = "%s+I14" % ProjectSettings.get_setting("application/config/version", "")
	archivo.store_csv_line(["ms", "evento", "contexto", "saldo", "puntos", "campanadas",
		"saldo_previo", "premio", "version", "modo", "dispositivo"])
	evento("inicio", "portada")

static func practica(accion: String) -> void:
	actual.evento("practica_" + accion, "practica")

static func lan(accion: String) -> void:
	actual.evento("lan_" + accion, "lan")

func cerrar() -> void:
	if archivo != null:
		archivo.close()
		archivo = null

func dispositivo() -> void:
	var entrada := ["teclado", "mando", "raton"][DispositivoEntrada.tipo] as String
	if entrada != _ultima_entrada:
		_ultima_entrada = entrada
		evento("dispositivo", entrada)

func establecer_modo(casual: bool) -> void:
	modo = "casual" if casual else "novela"
	evento("modo", modo)

func evento(tipo: String, contexto: String, saldo := 0, puntos := 0, campanadas := 0, previo := -1, premio := -1) -> void:
	if archivo == null or tipo not in EVENTOS:
		return
	if contexto not in CONTEXTOS and not CampanaCasino.NOMBRES.has(contexto) and CampanaCasino.TIENDA.buscar(contexto) == null:
		return
	archivo.store_csv_line([str(Time.get_ticks_msec() - inicio), tipo, contexto, str(saldo),
		str(puntos), str(campanadas), str(previo), str(premio), _version, modo, _ultima_entrada])
	archivo.flush()

func compra(id: String, saldo: int, previo: int) -> void:
	evento("compra", id, saldo, 0, 0, previo)
	if _primera_compra:
		_primera_compra = false
		evento("primera_compra", id, saldo, 0, 0, previo)

func iniciar_mesa(lentes_disponibles: int) -> void:
	cantidad = 0
	mano = 0
	lentes = lentes_disponibles

func cambio(vista: VistaPublicaMesa, sala: String, lentes_actuales: int) -> void:
	if archivo == null:
		return
	var tipo := ""
	var n := vista.cartas.size()
	if vista.fase == "decision":
		if vista.numero_mano != mano or cantidad == 0:
			tipo = "reparto"
			if _primera_mano:
				_primera_mano = false
				evento("primera_mano", sala, vista.saldo, vista.puntos, vista.campanadas)
		elif n > cantidad:
			tipo = "pedir"
		elif lentes_actuales < lentes:
			tipo = "lente"
		else:
			tipo = "llave"
		cantidad = n
	elif cantidad > 0:
		tipo = "plantarse"
		var liquidacion := vista.ultima_mano
		if liquidacion != null and liquidacion.quiebra:
			evento("quiebra", sala, vista.saldo, vista.puntos, vista.campanadas)
		cantidad = 0
	mano = vista.numero_mano
	lentes = lentes_actuales
	if not tipo.is_empty():
		evento(tipo, sala, vista.saldo, vista.puntos, vista.campanadas)
