extends RefCounted
## Solo en sesiones iniciadas con -- --piloto. No registra identidad, direcciones ni cartas.
var archivo: FileAccess
var inicio := 0
var cantidad := 0

func _init() -> void:
	if not OS.get_cmdline_user_args().has("--piloto"):
		return
	inicio = Time.get_ticks_msec()
	archivo = FileAccess.open("user://piloto_%d.csv" % int(Time.get_unix_time_from_system() * 1000), FileAccess.WRITE)
	if archivo:
		archivo.store_csv_line(["ms", "evento", "contexto", "saldo", "puntos", "campanadas"])
		evento("inicio", "portada")
	else:
		push_warning("No se pudo abrir el registro del piloto.")

func evento(tipo: String, contexto: String, saldo := 0, puntos := 0, campanadas := 0) -> void:
	if archivo:
		archivo.store_csv_line([str(Time.get_ticks_msec() - inicio), tipo, contexto, str(saldo), str(puntos), str(campanadas)])
		archivo.flush()

func cambio(vista: VistaPublicaMesa, sala: String) -> void:
	if not archivo:
		return
	var n := vista.cartas.size()
	if vista.fase == "decision":
		if n > cantidad:
			evento("reparto" if cantidad == 0 else "pedir", sala, vista.saldo, vista.puntos, vista.campanadas)
		cantidad = n
	elif cantidad > 0:
		evento("plantarse", sala, vista.saldo, vista.puntos, vista.campanadas)
		cantidad = 0
