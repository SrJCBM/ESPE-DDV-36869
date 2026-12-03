extends GutTest
## Correcciones visuales tras jugar el cierre de I7 (3 dic 2026): las preguntas de la narración no
## tapan el texto, el plano ampliado muestra solo la sala y las cifras del crupier no quedan detrás
## de su retrato.

const PROLOGO: Conversacion = preload("res://datos/dialogos/prologo.tres")
const Minimapa := preload("res://casino/interfaz/minimapa.gd")

func before_each() -> void:
	AjustesJuego.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	await get_tree().process_frame

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	return juego

func test_las_preguntas_de_la_narracion_van_bajo_el_texto() -> void:
	var novela = load("res://casino/dialogos/dialogo_novela.gd").new()
	add_child_autofree(novela)
	novela.abrir(PROLOGO, func(_condicion): return true, true)
	var revisadas := 0
	for _paso in range(200):
		novela.completar()
		if novela.botones.is_empty():
			novela.avanzar()
			continue
		await get_tree().process_frame
		if novela.modo == "nvl" and not novela._decision_dramatica:
			var pagina: ScrollContainer = novela._pagina_desplazable
			var respuestas: Control = novela.respuestas
			assert_lte(pagina.position.y + pagina.size.y, respuestas.position.y, "%s: la página termina antes de las opciones" % novela.actual)
			assert_lte(respuestas.position.y + respuestas.size.y, novela.barra.position.y, "%s: las opciones no tapan la barra" % novela.actual)
			var barra := pagina.get_v_scroll_bar()
			assert_almost_eq(float(pagina.scroll_vertical), maxf(0.0, barra.max_value - barra.page), 2.0, "%s: se ve el final del texto" % novela.actual)
			revisadas += 1
		novela.elegir(0)
		if revisadas >= 3 or not novela.visible:
			break
	assert_eq(revisadas, 3, "Las tres primeras preguntas del prólogo")
	if novela.visible:
		novela.completar()
		if novela.botones.is_empty():
			novela.avanzar()
		assert_eq(novela._pagina_desplazable.size, novela.PAGINA.size, "Sin opciones, la página recupera su alto")

func test_el_plano_ampliado_muestra_solo_la_sala() -> void:
	var juego = _casino()
	juego._entregar()
	juego._cerrar()
	juego.entrar("vestibulo")
	juego.visitante.movido.emit()
	var mapa = juego.minimapa
	assert_false("CENTROS" in autofree(Minimapa.new()).get_script().get_script_constant_map(), "Ya no se dibuja el recorrido del casino")
	var rotulos: Array = mapa._puntos.map(func(p: Dictionary) -> String: return mapa._rotulo_punto(p))
	assert_has(rotulos, "→ Pasillo I", "Cada puerta dice adónde lleva")
	assert_has(rotulos, "La anfitriona")
	assert_has(rotulos, "Examinar el reloj")
	assert_false(rotulos.any(func(r: String) -> bool: return r.contains("Coleccionista")), "No aparecen salas que no están aquí")

func test_las_cifras_del_crupier_no_quedan_detras_del_retrato() -> void:
	for jefe in CampanaCasino.MESAS:
		var juego = _casino()
		juego._entregar()
		juego._cerrar()
		juego.campana.superadas = CampanaCasino.MESAS.find(jefe)
		juego.entrar(jefe)
		juego._presentar_jefe()
		await get_tree().process_frame
		var cifras: Control = juego.dialogo.get_node_or_null("CifrasMesa")
		assert_not_null(cifras, jefe)
		if cifras == null:
			continue
		var rect := cifras.get_global_rect()
		assert_true(Rect2(Vector2.ZERO, Vector2(1440, 810)).encloses(rect), "%s: las cifras caben en pantalla" % jefe)
		for retrato in juego.dialogo.escenario.find_children("*", "TextureRect", true, false):
			if retrato.is_visible_in_tree() and retrato.texture != null:
				assert_false(rect.intersects(retrato.get_global_rect()), "%s: las cifras no quedan detrás de %s" % [jefe, retrato.name])
		juego.free()
