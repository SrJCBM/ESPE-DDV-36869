extends GutTest
## I9-07: persistencia atómica y migración de las preferencias (AjustesJuego) y de la partida
## con su progreso narrativo (PartidaGuardada). Un guardado interrumpido o un archivo dañado no
## hacen perder lo anterior; un archivo de I8 se lleva al formato actual al leerlo.

var _ruta_ajustes := ""
var _ruta_partida := ""

func before_all() -> void:
	_ruta_ajustes = AjustesJuego.ruta
	_ruta_partida = PartidaGuardada.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_ajustes
	PartidaGuardada.ruta = _ruta_partida

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_persistencia_i9.cfg"
	AjustesJuego.borrar()
	PartidaGuardada.ruta = "user://partida_test_persistencia_i9.json"
	PartidaGuardada.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	PartidaGuardada.borrar()

func _escribir(ruta: String, texto: String) -> void:
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(texto)
	archivo.close()

# --- Preferencias ---

func test_guardar_no_deja_temporales_y_conserva_la_version_anterior() -> void:
	AjustesJuego.guardar_lectura("velocidad", 80)
	assert_true(FileAccess.file_exists(AjustesJuego.ruta))
	assert_false(FileAccess.file_exists(AjustesJuego.ruta + ".tmp"), "El temporal se renombra")
	AjustesJuego.guardar_lectura("velocidad", 30)
	var copia := ConfigFile.new()
	assert_eq(copia.load(AjustesJuego.ruta + ".bak"), OK, "Queda la versión anterior")
	assert_eq(int(copia.get_value("lectura", "velocidad")), 80)
	var actual := ConfigFile.new()
	actual.load(AjustesJuego.ruta)
	assert_eq(int(actual.get_value("meta", "version")), AjustesJuego.VERSION, "Lleva la versión")

func test_un_archivo_danado_se_recupera_de_la_copia() -> void:
	AjustesJuego.guardar_lectura("tamano_texto", 120)
	AjustesJuego.guardar_movimiento_reducido(true)
	AjustesJuego.marcar_prologo_visto()
	AjustesJuego.guardar_lectura("opacidad", 50) # La copia es el estado anterior a este cambio.
	_escribir(AjustesJuego.ruta, "[lectura\nesto no es un ConfigFile = = =")
	AjustesJuego.recargar()
	assert_eq(AjustesJuego.lectura("tamano_texto"), 120, "Preferencia recuperada")
	assert_true(AjustesJuego.movimiento_reducido())
	assert_true(AjustesJuego.prologo_visto(), "Progreso narrativo recuperado")
	assert_eq(AjustesJuego.lectura("opacidad"), 96, "Solo se pierde el último cambio")
	assert_engine_error_count(2, "El archivo dañado se informa al leerlo y al decidir si renueva la copia")

func _preferencias_completas() -> void:
	AjustesJuego.guardar_lectura("tamano_texto", 130)
	AjustesJuego.guardar_mando({"lectura_historial": JOY_BUTTON_MISC1})
	AjustesJuego.marcar_leidas(PackedStringArray(["guion#a#1"]))

func _comprobar_preferencias(motivo: String) -> void:
	assert_eq(AjustesJuego.lectura("tamano_texto"), 130, "Preferencia: " + motivo)
	assert_eq(int(AjustesJuego.mando().get("lectura_historial", -1)), JOY_BUTTON_MISC1, "Reasignación: " + motivo)
	assert_true(AjustesJuego.linea_leida("guion#a#1"), "Línea leída: " + motivo)

func _mover(origen: String, destino: String) -> void:
	DirAccess.rename_absolute(ProjectSettings.globalize_path(origen), ProjectSettings.globalize_path(destino))

func _quitar(archivo: String) -> void:
	if FileAccess.file_exists(archivo):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))

# I9-A8: sin archivo principal, la copia válida se recupera y se reescribe como principal.
func test_sin_principal_se_recupera_de_la_copia() -> void:
	_preferencias_completas()
	_quitar(AjustesJuego.ruta + ".bak")
	_mover(AjustesJuego.ruta, AjustesJuego.ruta + ".bak")
	AjustesJuego.recargar()
	_comprobar_preferencias("desde .bak")
	assert_push_warning("recuperadas")
	assert_true(FileAccess.file_exists(AjustesJuego.ruta), "Se vuelve a escribir el principal")
	AjustesJuego.recargar()
	_comprobar_preferencias("en el siguiente arranque")

func test_sin_principal_se_recupera_del_temporal() -> void:
	_preferencias_completas()
	_quitar(AjustesJuego.ruta + ".bak")
	_mover(AjustesJuego.ruta, AjustesJuego.ruta + ".tmp")
	AjustesJuego.recargar()
	_comprobar_preferencias("desde .tmp")
	assert_push_warning("recuperadas")
	assert_false(FileAccess.file_exists(AjustesJuego.ruta + ".tmp"), "El temporal pasa a ser el principal")
	AjustesJuego.recargar()
	_comprobar_preferencias("en el siguiente arranque")

# I9-A9: un principal dañado en disco no sustituye al último respaldo válido.
func test_un_principal_danado_no_pisa_el_respaldo() -> void:
	AjustesJuego.guardar_lectura("velocidad", 40)
	AjustesJuego.guardar_lectura("velocidad", 50) # El .bak tiene 40; el principal, 50.
	_escribir(AjustesJuego.ruta, "[lectura
roto = = =")
	AjustesJuego.guardar_lectura("opacidad", 70) # Lo cargado en memoria sigue vivo.
	var copia := ConfigFile.new()
	assert_eq(copia.load(AjustesJuego.ruta + ".bak"), OK, "El respaldo sigue legible")
	assert_eq(int(copia.get_value("lectura", "velocidad")), 40, "y conserva su contenido")
	var actual := ConfigFile.new()
	assert_eq(actual.load(AjustesJuego.ruta), OK, "El principal vuelve a ser válido")
	assert_eq(int(actual.get_value("lectura", "opacidad")), 70)
	assert_engine_error_count(1, "Solo la comprobación del principal dañado informa del error")

func test_un_guardado_interrumpido_no_pierde_el_archivo() -> void:
	AjustesJuego.guardar_lectura("opacidad", 70)
	# Simula un cierre entre escribir el temporal y renombrarlo: el temporal está a medias.
	_escribir(AjustesJuego.ruta + ".tmp", "[lectura]\nopacidad=")
	AjustesJuego.recargar()
	assert_eq(AjustesJuego.lectura("opacidad"), 70, "El archivo principal sigue intacto")

func test_un_archivo_de_i8_se_migra_al_leerlo() -> void:
	_escribir(AjustesJuego.ruta, "[lectura]\nvelocidad=\"rapido\"\ntamano_texto=130\n\n[progreso]\nprologo_visto=true\nleidas=[\"a:1\", \"b:2\"]\nintentos=2\n")
	AjustesJuego.recargar()
	assert_eq(AjustesJuego.lectura("velocidad"), AjustesJuego.LECTURA.velocidad.predeterminado, "Un valor de tipo inválido vuelve al predeterminado")
	assert_eq(AjustesJuego.lectura("tamano_texto"), 130)
	assert_true(AjustesJuego.linea_leida("a:1"), "«leidas» como Array se convierte")
	assert_eq(AjustesJuego.intentos(), 2)
	var disco := ConfigFile.new()
	disco.load(AjustesJuego.ruta)
	assert_eq(int(disco.get_value("meta", "version", 1)), AjustesJuego.VERSION, "Se reescribe en el formato actual")
	assert_true(disco.get_value("progreso", "leidas") is PackedStringArray)

func test_sin_archivo_no_se_escribe_nada_al_leer() -> void:
	assert_false(AjustesJuego.movimiento_reducido())
	assert_false(FileAccess.file_exists(AjustesJuego.ruta), "Leer valores por defecto no crea el archivo")

func test_la_reasignacion_del_mando_vive_en_las_preferencias() -> void:
	AjustesJuego.guardar_mando({"pedir": JOY_BUTTON_MISC1})
	AjustesJuego.recargar()
	assert_eq(int(AjustesJuego.mando().get("pedir")), JOY_BUTTON_MISC1)
	AjustesJuego.guardar_vibracion(false)
	AjustesJuego.recargar()
	assert_false(AjustesJuego.vibracion())

# --- Partida y progreso narrativo ---

func _datos(saldo: int) -> Dictionary:
	return {"campana": {"saldo": saldo, "historia": {"motivo": "ignacio"}}, "sala": "vestibulo"}

func test_la_partida_conserva_la_anterior_y_se_recupera_si_se_dana() -> void:
	assert_true(PartidaGuardada.guardar(_datos(10)))
	assert_true(PartidaGuardada.guardar(_datos(25)))
	assert_false(FileAccess.file_exists(PartidaGuardada.ruta + ".tmp"))
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 25)
	_escribir(PartidaGuardada.ruta, "{ partida rota")
	assert_true(PartidaGuardada.existe(), "«Continuar» sigue disponible con la copia")
	var recuperada := PartidaGuardada.cargar()
	assert_eq(int(recuperada.campana.saldo), 10, "Se continúa desde la copia anterior")
	assert_eq(recuperada.campana.historia.motivo, "ignacio", "Con su progreso narrativo")

func test_un_archivo_danado_no_pisa_la_copia_buena() -> void:
	PartidaGuardada.guardar(_datos(10))
	PartidaGuardada.guardar(_datos(20))
	_escribir(PartidaGuardada.ruta, "{ rota")
	PartidaGuardada.guardar(_datos(30))
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 30)
	_escribir(PartidaGuardada.ruta, "{ rota otra vez")
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 10, "La copia sigue siendo la última válida")

func test_borrar_quita_tambien_la_copia() -> void:
	PartidaGuardada.guardar(_datos(10))
	PartidaGuardada.guardar(_datos(20))
	PartidaGuardada.borrar()
	assert_false(PartidaGuardada.existe(), "N-5: tras el final no queda nada que continuar")
	assert_false(FileAccess.file_exists(PartidaGuardada.ruta + ".bak"))


func test_i14_recupera_copia_si_el_principal_tiene_tipos_invalidos() -> void:
	assert_true(PartidaGuardada.guardar(_datos(10)))
	assert_true(PartidaGuardada.guardar(_datos(25)))
	_escribir(PartidaGuardada.ruta, '{"version":[],"campana":{"baraja":null}}')
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 10)
	assert_true(PartidaGuardada.recuperada_desde_respaldo)
	_escribir(PartidaGuardada.ruta, '{"version":1,"campana":{"baraja":null}}')
	assert_eq(int(PartidaGuardada.cargar().campana.saldo), 10)

func test_i14_recibo_recupera_importe_sin_pagar_otra_vez() -> void:
	var campana := CampanaCasino.new()
	campana.recibir_invitacion()
	assert_true(campana.iniciar("custodio"))
	assert_eq(campana.cerrar(true, 2), 20)
	assert_true(PartidaGuardada.guardar({"campana": campana.a_datos()}))
	var datos: Dictionary = PartidaGuardada.cargar().campana
	var copia := CampanaCasino.desde_datos(datos)
	assert_eq(copia.premio_pendiente, 20)
	assert_eq(copia.saldo, 30)
	assert_eq(copia.opciones_recompensa(), campana.opciones_recompensa())
	datos.erase("premio_pendiente")
	assert_eq(CampanaCasino.desde_datos(datos).premio_pendiente, -1)
	assert_true(copia.resolver_recompensa(CampanaCasino.COBRAR_RECOMPENSA))
	assert_false(copia.resolver_recompensa(CampanaCasino.COBRAR_RECOMPENSA))
	assert_eq(copia.saldo, 33)
