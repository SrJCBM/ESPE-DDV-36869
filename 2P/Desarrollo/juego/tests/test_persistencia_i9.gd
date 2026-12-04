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
	assert_engine_error_count(1, "El archivo dañado se informa al leerlo")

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
