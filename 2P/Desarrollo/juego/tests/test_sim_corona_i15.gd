extends GutTest
## I15-P7: el simulador limita la Corona por mesa y reparte las semillas sin cambiar el juego.

const Sim := preload("res://tests/sim_campana.gd")
const SOLO_CORONA := {"nombre": "Solo Corona", "inicial": "", "compras": ["corona"]}
const SEMILLAS := 8

func _activaciones(limite: int) -> Array:
	var todas := []
	for semilla in SEMILLAS:
		var registro := {}
		Sim.campana(semilla, SOLO_CORONA, 6, true, registro, {"usos_corona": limite})
		for mesa: int in registro.mesas:
			todas.append(registro.mesas[mesa].corona)
	return todas

func test_el_limite_de_la_corona_se_cumple_en_cada_mesa() -> void:
	assert_gt(_activaciones(0).max(), 2, "Sin límite, alguna mesa pasa de dos activaciones")
	assert_eq(_activaciones(2).max(), 2, "Con límite dos, se usan las dos y ninguna más")

func test_un_limite_inalcanzable_equivale_a_no_tenerlo() -> void:
	assert_eq(_activaciones(99), _activaciones(0))

func test_la_corona_vuelve_en_la_mesa_siguiente() -> void:
	var registro := {}
	for semilla in SEMILLAS:
		registro = {}
		if Sim.campana(semilla, SOLO_CORONA, 6, true, registro, {"usos_corona": 1}) >= 2:
			break
	assert_eq(registro.mesas[1].corona, 1)
	assert_eq(registro.mesas[2].corona, 1, "El límite es por mesa, no por campaña")

func test_las_semillas_repartidas_dan_el_mismo_resultado() -> void:
	var entero: Array = Sim.simular(6, SOLO_CORONA, 6, true).superadas
	var partes: Array = Sim.simular(4, SOLO_CORONA, 6, true).superadas
	partes.append_array(Sim.simular(2, SOLO_CORONA, 6, true, {}, 4).superadas)
	assert_eq(partes, entero)
