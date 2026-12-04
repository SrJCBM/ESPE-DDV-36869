class_name PartidaGuardada
extends RefCounted
## Partida de campaña guardada (I5): una sola ranura en un archivo JSON con versión.
## Solo guarda entre encuentros; una mesa en curso nunca se escribe. El casino decide
## cuándo guardar; aquí solo se lee, se escribe y se borra el archivo.
## Sin Autoload, como AjustesJuego: las pruebas redirigen `ruta` a otro archivo.
## I9-07: antes de reemplazar la partida se copia la anterior en `.bak`; si el archivo
## principal no se puede leer (dañado o de otra versión), se continúa desde esa copia.

const VERSION := 1

static var ruta := "user://partida.json"
static var _archivo_validado := ""
static var _fecha_validada := -1
static var _tamano_validado := -1
static var _guardado_valido := false

static func existe() -> bool:
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		_archivo_validado = ""
		return not _respaldo().is_empty()
	var fecha := FileAccess.get_modified_time(ruta)
	var tamano := archivo.get_length()
	if ruta != _archivo_validado or fecha != _fecha_validada or tamano != _tamano_validado:
		_guardado_valido = not _decodificar(archivo.get_as_text()).is_empty()
		_archivo_validado = ruta
		_fecha_validada = fecha
		_tamano_validado = tamano
	return _guardado_valido or not _respaldo().is_empty()

## Escribe primero un archivo temporal y lo renombra: si el juego se cierra a mitad de la
## escritura, la partida anterior sigue intacta.
static func guardar(datos: Dictionary) -> bool:
	var copia := datos.duplicate(true)
	copia["version"] = VERSION
	var temporal := ruta + ".tmp"
	var archivo := FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		push_warning("No se pudo guardar la partida en %s" % ruta)
		return false
	archivo.store_string(JSON.stringify(copia, "\t"))
	archivo.flush()
	var error_escritura := archivo.get_error()
	archivo.close()
	var origen := ProjectSettings.globalize_path(temporal)
	var destino := ProjectSettings.globalize_path(ruta)
	if error_escritura == OK and not cargar_principal().is_empty():
		# Solo una partida válida pasa a ser la copia: un archivo dañado no pisa la buena.
		DirAccess.copy_absolute(destino, ProjectSettings.globalize_path(ruta + ".bak"))
	var error := error_escritura if error_escritura != OK else DirAccess.rename_absolute(origen, destino)
	if error != OK:
		DirAccess.remove_absolute(origen)
		push_warning("No se pudo actualizar la partida en %s (%s)" % [ruta, error_string(error)])
		return false
	_archivo_validado = ""
	return true

## Datos de la partida, o vacío si no hay archivo, está dañado o es de otra versión. Si el
## principal falla, se usa la copia anterior.
static func cargar() -> Dictionary:
	var datos := cargar_principal()
	if datos.is_empty():
		datos = _respaldo()
		if not datos.is_empty():
			push_warning("Partida recuperada de la copia anterior (%s.bak)" % ruta)
	return datos

static func cargar_principal() -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	return _decodificar(FileAccess.get_file_as_string(ruta))

static func _respaldo() -> Dictionary:
	var copia := ruta + ".bak"
	if not FileAccess.file_exists(copia):
		return {}
	return _decodificar(FileAccess.get_file_as_string(copia))

static func _decodificar(texto: String) -> Dictionary:
	var lector := JSON.new()
	if lector.parse(texto) != OK:
		return {}
	var datos = lector.data
	if not datos is Dictionary or int(datos.get("version", -1)) != VERSION or not datos.get("campana") is Dictionary:
		return {}
	return datos

static func borrar() -> void:
	_archivo_validado = ""
	for archivo in [ruta, ruta + ".tmp", ruta + ".bak"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
