extends GutTest
## I15-P5: los seis desenlaces se alcanzan desde la pantalla de inicio, en Novela y en Casual, con
## las decisiones que ofrece el juego y las fichas que se ganan al jugar.

const Viajero := preload("res://tests/viajero_campana.gd")
const Estampa := preload("res://casino/interfaz/estampa_final.gd")

## Decisiones de M1 a M4 y lo que debe mostrar el cierre. Las claves son las de Estampa.FINALES.
const RUTAS := {
	"propias": {"decisiones": ["rechazar", "irse", "liberado", "propias"], "sello": "A", "titulo": "El amanecer devuelto"},
	"todas": {"decisiones": ["rechazar", "acompanar", "vitrina", "todas"], "sello": "A", "titulo": "El amanecer robado"},
	"ninguna": {"decisiones": ["firmar", "irse", "liberado", "ninguna"], "sello": "A", "titulo": "El primer amanecer"},
	"b": {"decisiones": ["firmar", "aceptar", "liberado", "ocupar"], "sello": "B", "titulo": "La medianoche eterna"},
	"c": {"decisiones": [], "sello": "C", "titulo": "La invitación sin entregar"},
	"d": {"decisiones": ["rechazar", "acompanar", "en_la_baraja", "propias"], "sello": "D", "titulo": "La salida de servicio"},
}

var _ruta_ajustes := ""
var _ruta_partida := ""

func before_each() -> void:
	_ruta_ajustes = AjustesJuego.ruta
	_ruta_partida = PartidaGuardada.ruta
	AjustesJuego.ruta = "user://ajustes_test_finales_i15.cfg"
	PartidaGuardada.ruta = "user://partida_test_finales_i15.json"
	_limpiar()

func after_each() -> void:
	_limpiar()
	AjustesJuego.ruta = _ruta_ajustes
	PartidaGuardada.ruta = _ruta_partida
	await get_tree().process_frame

func _limpiar() -> void:
	AjustesJuego.borrar()
	PartidaGuardada.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)

func test_cada_desenlace_del_juego_tiene_su_ruta() -> void:
	assert_eq(RUTAS.keys(), Estampa.FINALES.keys(), "Un final nuevo necesita su recorrido")

func test_final_a_recuperar_los_anios_propios() -> void:
	await _comprobar("propias")

func test_final_a_llevarse_los_anios_de_todos() -> void:
	await _comprobar("todas")

func test_final_a_dejar_las_fichas() -> void:
	await _comprobar("ninguna")

func test_final_b_ocupar_el_lugar_del_dueno() -> void:
	await _comprobar("b")

func test_final_c_volver_a_casa_sin_entregar_la_invitacion() -> void:
	await _comprobar("c")

func test_final_d_salir_con_vera() -> void:
	await _comprobar("d")

func _comprobar(final: String) -> void:
	for casual in [false, true]:
		_limpiar()
		var modo := "Casual" if casual else "Novela"
		var viajero = await _viajar(final, casual)
		assert_eq(viajero.problema, "", "%s en %s" % [final, modo])
		assert_true(viajero.llego_al_cierre(), "%s llega a su cierre en %s" % [final, modo])
		if viajero.llego_al_cierre():
			_comprobar_cierre(viajero.juego, final, modo)
		viajero.juego.queue_free()
		await get_tree().process_frame

func _comprobar_cierre(juego, final: String, modo: String) -> void:
	var ruta: Dictionary = RUTAS[final]
	assert_eq(juego.libro.lista.get_node("SelloFinal").get_child(0).text, "FIN  ·  DESENLACE " + ruta.sello, modo)
	assert_eq(juego.libro.nombre.text, ruta.titulo, modo)
	for i in ruta.decisiones.size():
		assert_eq(juego.campana.historia.get("decision.m%d" % (i + 1)), ruta.decisiones[i], "M%d se decide en %s" % [i + 1, modo])
	var veredicto: Node = juego.libro.find_child("Veredicto", true, false)
	assert_not_null(veredicto, "El cierre muestra su grabado")
	if veredicto != null:
		assert_eq(veredicto.text, Estampa.FINALES[final][1], modo)
	assert_false(PartidaGuardada.existe(), "La partida terminada no queda para continuar")

func _viajar(final: String, casual: bool):
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child(juego)
	var deseos: Array[String] = []
	var decisiones: Array = RUTAS[final].decisiones
	for i in decisiones.size():
		deseos.append("decision:m%d:%s" % [i + 1, decisiones[i]])
	var viajero = Viajero.new(juego, deseos)
	await viajero.empezar(casual)
	await viajero.ir("vestibulo")
	if final == "c":
		viajero.quiere.append("historia:final.c")
		await viajero.ir("entrada")
		await viajero.usar("casa")
		return viajero
	viajero.quiere.append_array(["objeto_inicial:lente", "tomar_asiento"])
	await viajero.usar("anfitriona")
	for jefe: String in CampanaCasino.MESAS:
		await viajero.ir(jefe)
		await viajero.usar("mesa")
		if final == "d" and jefe != "dueno":
			await _ver_a_vera(viajero)
	if final == "d":
		viajero.quiere.append("historia:final.d")
		await viajero.ir("tienda")
	elif final != "b":
		await viajero.usar("salida")
	return viajero

## Tras cada sello, la pregunta pendiente; en la primera visita, los tres servicios más baratos.
func _ver_a_vera(viajero) -> void:
	await viajero.ir("tienda")
	if viajero.juego.campana.superadas == 1:
		await viajero.usar("restauradora")
		viajero.compras.assign(["eliminar", "eliminar", "eliminar"])
		viajero.quiere.append("abrir_vitrina")
	await viajero.usar("restauradora")
	if viajero.juego.campana.superadas == 3:
		await viajero.usar("restauradora")
