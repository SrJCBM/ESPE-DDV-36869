class_name AjustesJuego
extends RefCounted
## Preferencias que se conservan entre sesiones, como pide el documento de diseño.
## La campaña se guarda aparte, en PartidaGuardada (I5).
## Sin Autoload: las mesas y las pruebas no dependen de un estado global; solo los puntos de entrada lo leen.
## El archivo se lee una vez y queda en memoria; cada cambio se escribe en el disco al momento.
##
## I9-07: la escritura es atómica (archivo temporal y renombrado, con copia de la versión
## anterior en `.bak`). Si el archivo principal no se puede leer, se recupera la copia. El
## archivo lleva versión: uno antiguo se migra al leerlo y se reescribe en el formato actual.

## Versión del formato. 1: sin marca (hasta I8). 2: marca de versión, «leidas» como
## PackedStringArray y secciones «mando» y «vibracion» (I9).
const VERSION := 2

## Las pruebas la redirigen a otro archivo para no tocar las preferencias de quien juega.
static var ruta := "user://ajustes.cfg":
	set(nueva):
		ruta = nueva
		_archivo = null

static var _archivo: ConfigFile

## Olvida lo leído; la próxima consulta vuelve al disco (p. ej., si alguien borró el archivo).
static func recargar() -> void:
	_archivo = null

## Borra el archivo, sus copias y lo leído: todo vuelve a lo predeterminado (pruebas y capturas).
static func borrar() -> void:
	for archivo in [ruta, ruta + ".tmp", ruta + ".bak"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	_archivo = null

static func _leer(seccion: String, clave: String, predeterminado: Variant) -> Variant:
	return _cargado().get_value(seccion, clave, predeterminado)

static func _escribir(seccion: String, clave: String, valor: Variant) -> void:
	_cargado().set_value(seccion, clave, valor)
	_guardar_archivo()

## Escribe el temporal y lo pone en lugar del archivo; la versión anterior queda en `.bak`.
## Un cierre a mitad de la escritura deja intacto el archivo previo.
static func _guardar_archivo() -> bool:
	var temporal := ruta + ".tmp"
	_archivo.set_value("meta", "version", VERSION)
	var error := _archivo.save(temporal)
	var destino := ProjectSettings.globalize_path(ruta)
	# I9-A9: la copia solo se renueva con un principal que se pueda leer; uno dañado en disco
	# no sustituye al último respaldo válido.
	if error == OK and _legible(ruta):
		var copia := ProjectSettings.globalize_path(ruta + ".bak")
		if FileAccess.file_exists(ruta + ".bak"):
			DirAccess.remove_absolute(copia)
		DirAccess.copy_absolute(destino, copia)
	if error == OK:
		error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporal), destino)
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporal))
		push_warning("No se pudieron guardar las preferencias en %s (%s)" % [ruta, error_string(error)])
		return false
	return true

static func _cargado() -> ConfigFile:
	if _archivo == null:
		_archivo = ConfigFile.new()
		var recuperado := false
		# I9-A8: sin principal legible (ausente o dañado) se intenta el temporal completo de un
		# guardado interrumpido y, si no, la copia anterior. Sin ninguno, todo vale lo
		# predeterminado y no se escribe nada.
		if not FileAccess.file_exists(ruta) or _archivo.load(ruta) != OK:
			_archivo = ConfigFile.new()
			for respaldo in [ruta + ".tmp", ruta + ".bak"]:
				var candidato := ConfigFile.new()
				if FileAccess.file_exists(respaldo) and candidato.load(respaldo) == OK:
					_archivo = candidato
					recuperado = true
					push_warning("Preferencias recuperadas de %s" % respaldo)
					break
		# Lo recuperado se escribe ya como principal para el siguiente arranque.
		if _migrar(_archivo) or recuperado:
			_guardar_archivo()
	return _archivo

## Si el archivo existe y se puede leer como ConfigFile.
static func _legible(archivo: String) -> bool:
	return FileAccess.file_exists(archivo) and ConfigFile.new().load(archivo) == OK

## Lleva un archivo antiguo al formato actual. Devuelve si hubo cambios que escribir.
static func _migrar(archivo: ConfigFile) -> bool:
	var version := int(archivo.get_value("meta", "version", 1))
	if version >= VERSION:
		return false
	if archivo.get_sections().is_empty():
		return false # Archivo nuevo: no hay nada que migrar ni que escribir todavía.
	if version < 2:
		# v1 → v2: «leidas» podía quedar como Array al editarse a mano; los valores de tipo
		# inválido en lectura y audio vuelven al predeterminado (se borran).
		var leidas = archivo.get_value("progreso", "leidas", PackedStringArray())
		if leidas is Array:
			archivo.set_value("progreso", "leidas", PackedStringArray(leidas))
		for seccion in ["lectura", "audio"]:
			if not archivo.has_section(seccion):
				continue
			for clave in archivo.get_section_keys(seccion):
				var valor = archivo.get_value(seccion, clave)
				if not (valor is int or valor is float):
					archivo.erase_section_key(seccion, clave)
	archivo.set_value("meta", "version", VERSION)
	return true

## Vibración del mando en Quiebra y al ganar un Sello (I9-06a). Activada por defecto.
static func vibracion() -> bool:
	return bool(_leer("accesibilidad", "vibracion", true))

static func guardar_vibracion(activa: bool) -> void:
	_escribir("accesibilidad", "vibracion", activa)

## Botones reasignados (I9-05d): acción → botón de mando. Solo lo que difiere de fábrica.
static func mando() -> Dictionary:
	var datos = _leer("mando", "asignaciones", {})
	return (datos as Dictionary).duplicate() if datos is Dictionary else {}

static func guardar_mando(asignaciones: Dictionary) -> void:
	_escribir("mando", "asignaciones", asignaciones)

static func movimiento_reducido() -> bool:
	return bool(_leer("accesibilidad", "movimiento_reducido", false))

static func guardar_movimiento_reducido(reducido: bool) -> void:
	_escribir("accesibilidad", "movimiento_reducido", reducido)

static func volumen(canal: StringName, predeterminado: int) -> int:
	return clampi(int(_leer("audio", str(canal), predeterminado)), 0, 100)

static func guardar_volumen(canal: StringName, nivel: int) -> void:
	_escribir("audio", str(canal), clampi(nivel, 0, 100))

## Comentarios de los crupieres durante la mano (I6-10). Activados por defecto.
static func comentarios_crupieres() -> bool:
	return bool(_leer("accesibilidad", "comentarios_crupieres", true))

static func guardar_comentarios_crupieres(activos: bool) -> void:
	_escribir("accesibilidad", "comentarios_crupieres", activos)

## Ajustes de lectura de las conversaciones (I5-10): velocidad del texto en caracteres por
## segundo (el máximo es instantáneo), espera del modo automático en segundos, tamaño del
## texto en porcentaje y opacidad del cuadro en porcentaje.
const LECTURA := {
	"velocidad": {"predeterminado": 55, "minimo": 20, "maximo": 120},
	"espera_auto": {"predeterminado": 15, "minimo": 5, "maximo": 40},
	"tamano_texto": {"predeterminado": 100, "minimo": 90, "maximo": 140},
	"opacidad": {"predeterminado": 96, "minimo": 40, "maximo": 100},
}

static func lectura(clave: String) -> int:
	var limites: Dictionary = LECTURA[clave]
	return clampi(int(_leer("lectura", clave, limites.predeterminado)), limites.minimo, limites.maximo)

static func guardar_lectura(clave: String, valor: int) -> void:
	var limites: Dictionary = LECTURA[clave]
	_escribir("lectura", clave, clampi(valor, limites.minimo, limites.maximo))

## Los ajustes de lectura en el formato de `DialogoNovela.configurar`.
static func ajustes_dialogo() -> Dictionary:
	var velocidad := lectura("velocidad")
	return {
		"velocidad": 0.0 if velocidad >= int(LECTURA.velocidad.maximo) else float(velocidad),
		"espera_auto": lectura("espera_auto") / 10.0,
		"escala_texto": lectura("tamano_texto") / 100.0,
		"opacidad": lectura("opacidad") / 100.0,
	}

## Consejos del tutorial en contexto (26 nov 2026). Activados por defecto; cada uno sale una vez.
static func consejos() -> bool:
	return bool(_leer("tutorial", "consejos", true))

static func guardar_consejos(activos: bool) -> void:
	_escribir("tutorial", "consejos", activos)

static func consejos_vistos() -> Array:
	var vistos = _leer("tutorial", "vistos", [])
	return Array(vistos).duplicate() if vistos is Array else []

static func marcar_consejo(id: String) -> void:
	var vistos := consejos_vistos()
	if vistos.has(id):
		return
	vistos.append(id)
	_escribir("tutorial", "vistos", vistos)

## Vuelve a mostrar todos los consejos (Opciones › «Repetir los consejos»).
static func reiniciar_consejos() -> void:
	_escribir("tutorial", "vistos", [])
	_escribir("progreso", "reglas_custodio", false) # I10-09: la ventana del Custodio también.

## I10-09: la ventana de reglas del Custodio sale solo la primera vez que el jugador se sienta
## ante él, también si después pierde y reintenta. Vive en el perfil, no en la partida.
static func reglas_custodio_vistas() -> bool:
	return bool(_leer("progreso", "reglas_custodio", false))

static func marcar_reglas_custodio() -> void:
	if not reglas_custodio_vistas():
		_escribir("progreso", "reglas_custodio", true)

## Progreso que sobrevive a la derrota (I8, guion §5): el prólogo visto, los intentos perdidos
## (ecos de la repetición) y las líneas leídas («Saltar leído»). Va en este archivo y no en la
## partida, que se borra al perder; `borrar()` lo reinicia junto con las preferencias.
static func prologo_visto() -> bool:
	return bool(_leer("progreso", "prologo_visto", false))

static func marcar_prologo_visto() -> void:
	if not prologo_visto():
		_escribir("progreso", "prologo_visto", true)

## Último nombre firmado en la invitación (I8-08): lo hereda cada intento nuevo.
static func protagonista() -> Dictionary:
	return {"nombre": str(_leer("progreso", "nombre", "")), "apellido": str(_leer("progreso", "apellido", ""))}

static func guardar_protagonista(nombre: String, apellido: String) -> void:
	_escribir("progreso", "nombre", nombre)
	_escribir("progreso", "apellido", apellido)

static func intentos() -> int:
	return int(_leer("progreso", "intentos", 0))

static func sumar_intento() -> void:
	_escribir("progreso", "intentos", intentos() + 1)

## Clave estable de una línea: la ruta del recurso y el id de la intervención.
static func linea_leida(clave: String) -> bool:
	return _leidas().has(clave)

static func marcar_leidas(claves: PackedStringArray) -> void:
	var leidas := _leidas()
	var antes := leidas.size()
	for clave in claves:
		if not leidas.has(clave):
			leidas[clave] = true
	if leidas.size() != antes:
		_escribir("progreso", "leidas", PackedStringArray(leidas.keys()))

static var _cache_leidas := {}
static var _cache_de: ConfigFile

static func _leidas() -> Dictionary:
	if _cache_de != _cargado():
		_cache_de = _archivo
		_cache_leidas.clear()
		for clave: String in PackedStringArray(_leer("progreso", "leidas", PackedStringArray())):
			_cache_leidas[clave] = true
	return _cache_leidas
