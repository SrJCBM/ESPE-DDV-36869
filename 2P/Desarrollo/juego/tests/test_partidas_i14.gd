extends GutTest
## I15-P5: las partidas guardadas con LaUltimaMesa-I14.exe se abren, se vuelven a guardar y se
## terminan en esta versión. Los archivos de `partidas_i14/` salieron del ejecutable del piloto.

const Viajero := preload("res://tests/viajero_campana.gd")
const Estampa := preload("res://casino/interfaz/estampa_final.gd")
const CARPETA := "res://tests/partidas_i14/"

var _ruta_ajustes := ""
var _ruta_partida := ""

func before_each() -> void:
	_ruta_ajustes = AjustesJuego.ruta
	_ruta_partida = PartidaGuardada.ruta
	AjustesJuego.ruta = "user://ajustes_test_partidas_i14.cfg"
	PartidaGuardada.ruta = "user://partida_test_partidas_i14.json"
	AjustesJuego.borrar()
	PartidaGuardada.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	PartidaGuardada.borrar()
	AjustesJuego.ruta = _ruta_ajustes
	PartidaGuardada.ruta = _ruta_partida
	await get_tree().process_frame

func test_recien_entregada_la_invitacion() -> void:
	var viajero = await _continuar("recien_invitado", ["decision:m1:rechazar", "decision:m2:irse", "decision:m3:liberado", "decision:m4:propias"])
	await _vencer_lo_que_falta(viajero)
	await viajero.usar("salida")
	_comprobar_final(viajero, "propias")

func test_con_la_recompensa_del_custodio_sin_elegir() -> void:
	var viajero = await _continuar("recompensa_pendiente", ["decision:m1:firmar", "decision:m2:irse", "decision:m3:liberado", "decision:m4:ninguna"])
	assert_true(viajero.juego.recompensa.visible, "La oferta pendiente vuelve a la pantalla")
	assert_eq(viajero.juego.get_viewport().gui_get_focus_owner(), viajero.juego.recompensa.cartas[0], "Se puede elegir con teclado o mando")
	# La oferta pide el foco con el menú aún delante: Godot avisa y «Continuar» se lo da después.
	for error in get_errors():
		if error.contains_text("can't grab focus"):
			error.handled = true
	await viajero.atender()
	assert_eq(viajero.juego.campana.ganadas.size(), 1, "La carta elegida entra en la baraja")
	await _vencer_lo_que_falta(viajero)
	await viajero.usar("salida")
	_comprobar_final(viajero, "ninguna")

func test_con_ignacio_en_la_baraja_y_la_confianza_de_vera() -> void:
	var viajero = await _continuar("ignacio_y_confianza_de_vera", ["decision:m4:propias"])
	await _vencer_lo_que_falta(viajero)
	viajero.quiere.append("historia:final.d")
	await viajero.ir("tienda")
	_comprobar_final(viajero, "d")

func test_con_el_final_d_interrumpido() -> void:
	var viajero = await _continuar("final_d_interrumpido", [])
	assert_true(viajero.juego.cinematica.activa, "La salida con Vera se reanuda")
	await viajero.atender()
	_comprobar_final(viajero, "d")

func test_en_casual_con_corona_y_sombra_ante_el_dueno() -> void:
	var viajero = await _continuar("casual_sombra_ante_el_dueno", ["decision:m4:ocupar"])
	assert_true(viajero.juego.campana.experiencia_casual)
	await _vencer_lo_que_falta(viajero)
	_comprobar_final(viajero, "b")

func test_tras_decidir_ante_el_dueno() -> void:
	var viajero = await _continuar("tras_m4_ante_el_porton", [])
	await viajero.usar("salida")
	_comprobar_final(viajero, "todas")

func test_los_ajustes_del_piloto_se_conservan() -> void:
	_copiar("ajustes.cfg", AjustesJuego.ruta)
	AjustesJuego.recargar()
	assert_eq(AjustesJuego.protagonista(), {"nombre": "Klein", "apellido": "Moretti"})
	assert_true(AjustesJuego.movimiento_reducido())
	assert_true(AjustesJuego.prologo_visto())

## Abre la partida desde «Continuar» y comprueba que nada se pierde al cargarla ni al guardarla.
func _continuar(nombre: String, deseos: Array):
	AjustesJuego.guardar_movimiento_reducido(true)
	_copiar(nombre + ".json", PartidaGuardada.ruta)
	var original := PartidaGuardada.cargar_principal()
	assert_false(original.is_empty(), "La partida del piloto es válida")
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = true
	juego.abrir_inicio()
	assert_eq(juego.menu.botones[0].text, "Continuar")
	juego.menu.botones[0].pressed.emit()
	assert_false(juego.menu.visible, "«Continuar» entra en la partida")
	assert_eq(JSON.parse_string(JSON.stringify(juego.campana.a_datos())), original.campana, "La campaña llega completa")
	PartidaGuardada.borrar()
	juego.guardar()
	assert_eq(PartidaGuardada.cargar_principal(), original, "Se vuelve a guardar igual, con su sala y posición")
	var solicitudes: Array[String] = ["tomar_asiento"]
	solicitudes.append_array(deseos)
	return Viajero.new(juego, solicitudes)

func _copiar(archivo: String, destino: String) -> void:
	var copia := FileAccess.open(destino, FileAccess.WRITE)
	copia.store_string(FileAccess.get_file_as_string(CARPETA + archivo))
	copia.close()

func _vencer_lo_que_falta(viajero) -> void:
	for jefe: String in CampanaCasino.MESAS.slice(viajero.juego.campana.superadas):
		await viajero.ir(jefe)
		await viajero.usar("mesa")

func _comprobar_final(viajero, final: String) -> void:
	assert_eq(viajero.problema, "")
	assert_true(viajero.llego_al_cierre(), "La partida del piloto llega a su final")
	if viajero.llego_al_cierre():
		assert_eq(viajero.juego.libro.find_child("Veredicto", true, false).text, Estampa.FINALES[final][1])
		assert_string_contains(viajero.juego.libro.lista.get_node("SelloFinal").get_child(0).text,
			"DESENLACE " + ("A" if Estampa.FINALES.keys().find(final) < 3 else final.to_upper()))
