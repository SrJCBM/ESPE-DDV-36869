extends GutTest
## I4-01: la vitrina compara precios a la vista, confirma antes de cobrar y vuelve al mostrador.

func after_each() -> void:
	await get_tree().process_frame

func _casino_en_tienda(saldo := 10):
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego._entregar()
	juego._cerrar()
	juego.campana.saldo = saldo
	juego.entrar("tienda")
	juego.tienda()
	return juego

func _ficha(juego, id: String):
	for ficha in juego.vitrina.fichas:
		if ficha.id == id: return ficha
	return null

func _esc(juego) -> void:
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ESCAPE
	tecla.pressed = true
	juego.vitrina._unhandled_input(tecla)

func test_cada_ficha_muestra_imagen_nombre_y_precio_sin_abrirla() -> void:
	var juego = _casino_en_tienda()
	assert_true(juego.vitrina.visible)
	assert_eq(juego.vitrina.fichas.size(), CampanaCasino.TIENDA.objetos.size())
	for objeto: ObjetoTienda in CampanaCasino.TIENDA.objetos:
		var ficha = _ficha(juego, objeto.id)
		assert_eq(ficha.precio.text, str(objeto.precio))
		assert_eq(ficha.nombre.text, objeto.nombre)
		assert_not_null(ficha.imagen.texture)
	var iconos := {}
	for id in ["eliminar", "subir", "bajar"]:
		var textura: Texture2D = _ficha(juego, id).imagen.texture
		if textura != null:
			if textura is AtlasTexture:
				assert_true(textura.region.has_area())
				assert_true(Rect2(Vector2.ZERO, textura.atlas.get_size()).encloses(textura.region))
				iconos[[textura.atlas.resource_path, textura.region]] = true
			else:
				iconos[textura.resource_path] = true
	assert_eq(iconos.size(), 3, "Cada servicio tiene un icono distinto")
	assert_eq(juego.vitrina.saldo.cifra.text, "10")
	assert_true(juego.visitante.bloqueado)
	assert_false(juego.indicador_objetivo.visible)

func test_confirmar_cobra_una_vez_y_muestra_el_saldo_resultante() -> void:
	var juego = _casino_en_tienda()
	_ficha(juego, "lente").pressed.emit()
	assert_string_contains(juego.vitrina.detalle.resto.text, "saldo tras la compra: 4")
	assert_eq(juego.campana.saldo, 10, "Seleccionar no cobra")
	juego.vitrina.detalle.boton_comprar.pressed.emit()
	assert_eq(juego.campana.saldo, 4)
	assert_eq(juego.campana.lentes, 1)
	assert_eq(juego.vitrina.saldo.cifra.text, "4")
	assert_eq(juego.hud.saldo.cifra.text, "4", "El encabezado también se actualiza")
	assert_string_contains(juego.vitrina.confirmacion.text, "Lente de humo")
	assert_string_contains(juego.vitrina.confirmacion.text, "−6 fichas · Saldo 4")
	assert_false(juego.vitrina.confirmacion.text.contains("Vera"), "La tienda no revela el encargo antes de tiempo")
	assert_eq(juego.campana.transacciones_gabinete, 1)
	juego.vitrina.detalle.boton_comprar.pressed.emit()
	assert_eq(juego.campana.lentes, 1, "Tras comprar, el botón ya no repite la compra")
	assert_eq(juego.campana.transacciones_gabinete, 1)
	assert_eq(get_viewport().gui_get_focus_owner(), _ficha(juego, "lente"), "El foco vuelve al producto")
	juego.campana.atender("historia:restauradora.plan")
	juego.vitrina.abrir(juego.campana)
	assert_string_contains(juego.vitrina.confirmacion.text, "1/3 transacciones")

func test_un_bloqueo_explica_cuanto_falta_y_conserva_el_saldo() -> void:
	var juego = _casino_en_tienda(10)
	var corona = _ficha(juego, "corona")
	assert_eq(corona.marca_bloqueo.text, "No disponible")
	corona.pressed.emit()
	assert_eq(juego.vitrina.detalle.aviso.text, "Faltan 5 fichas.")
	assert_string_contains(juego.vitrina.detalle.resto.text, "saldo actual: 10")
	assert_false(juego.vitrina.detalle.boton_comprar.visible)
	assert_eq(juego.campana.saldo, 10)
	assert_eq(juego.campana.transacciones_gabinete, 0)

func test_comparar_cuenta_solo_alternativas_que_se_pueden_comprar_ahora() -> void:
	var juego = _casino_en_tienda(15)
	var vitrina = juego.vitrina
	_ficha(juego, "lente").pressed.emit()
	assert_eq(vitrina.confirmacion.text, "Si compras, te faltarán 6 fichas para Corona del riesgo.")
	juego.campana.amuletos.append("corona")
	_ficha(juego, "lente").pressed.emit()
	assert_eq(vitrina.confirmacion.text, "Si compras, te faltarán 3 fichas para Sello del prudente.")
	juego.campana.saldo = 16
	juego.campana.amuletos.append("prudente")
	_ficha(juego, "lente").pressed.emit()
	assert_eq(vitrina.confirmacion.text, "", "Diez fichas todavía alcanzan para la Moneda")
	assert_eq(juego.campana.saldo, 16)
	assert_eq(juego.campana.transacciones_gabinete, 0)

func test_servicio_sin_saldo_informa_faltante_antes_de_escoger_carta() -> void:
	var juego = _casino_en_tienda(4)
	_ficha(juego, "subir").pressed.emit()
	assert_eq(juego.vitrina.detalle.aviso.text, "Falta 1 ficha.")
	assert_false(juego.vitrina.selector.visible)
	assert_false(juego.vitrina.detalle.boton_comprar.visible)

func test_cobro_rechazado_actualiza_la_prevision_y_el_foco() -> void:
	var juego = _casino_en_tienda(10)
	var lente = _ficha(juego, "lente")
	lente.pressed.emit()
	juego.campana.saldo = 5
	juego.vitrina.detalle.boton_comprar.pressed.emit()
	assert_eq(juego.vitrina.detalle.aviso.text, "Falta 1 ficha.")
	assert_string_contains(juego.vitrina.detalle.resto.text, "saldo actual: 5")
	assert_false(juego.vitrina.detalle.boton_comprar.visible)
	assert_eq(get_viewport().gui_get_focus_owner(), lente)
	assert_eq(juego.campana.transacciones_gabinete, 0)

func test_esc_vuelve_del_detalle_al_catalogo_y_despues_al_mostrador() -> void:
	var juego = _casino_en_tienda()
	var lente = _ficha(juego, "lente")
	lente.pressed.emit()
	assert_string_contains(juego.vitrina._aviso_salir.text, "volver al catálogo")
	_esc(juego)
	assert_true(juego.vitrina.visible, "La primera Esc vuelve al catálogo")
	assert_string_contains(juego.vitrina._aviso_salir.text, "volver al mostrador")
	assert_eq(get_viewport().gui_get_focus_owner(), lente)
	assert_eq(juego.campana.saldo, 10, "Salir sin confirmar no cobra")
	_esc(juego)
	assert_false(juego.vitrina.visible, "La segunda Esc vuelve al mostrador")
	assert_false(juego.velo.visible)
	assert_false(juego.visitante.bloqueado)

func test_comparacion_del_servicio_usa_el_valor_efectivo_y_se_limpia_al_cancelar() -> void:
	var juego = _casino_en_tienda(30)
	var vitrina = juego.vitrina
	var reloj := FabricaCartas.crear_carta(Palos.RELOJES, 2)
	juego.campana.baraja.append(reloj)
	var inicial: Dictionary = juego.campana.estadisticas_baraja()
	var prevista: Dictionary = juego.campana.estadisticas_baraja("bajar", reloj)
	assert_eq(prevista, inicial, "Reloj de 2 → 1 conserva su valor efectivo")
	_ficha(juego, "bajar").pressed.emit()
	vitrina._elegir_carta(reloj)
	assert_true(vitrina.comparacion.visible)
	assert_string_contains(vitrina.comparacion.text, "Cartas\n25 → 25")
	assert_string_contains(vitrina.detalle.efecto.text, "Valor efectivo 1 → 1")
	assert_eq(reloj.definicion.valor_impreso, 2)
	_esc(juego)
	assert_false(vitrina.comparacion.visible)
	_ficha(juego, "eliminar").pressed.emit()
	vitrina._elegir_carta(reloj)
	var retirada: Dictionary = juego.campana.estadisticas_baraja("eliminar", reloj)
	assert_eq(retirada.por_palo[Palos.RELOJES], inicial.por_palo[Palos.RELOJES] - 1)
	assert_string_contains(vitrina.comparacion.text, "Cartas\n25 → 24")
	vitrina.detalle.boton_comprar.pressed.emit()
	assert_eq(juego.campana.estadisticas_baraja(), retirada)
	assert_false(vitrina.comparacion.visible)

func test_servicio_de_baraja_elige_carta_con_cambio_previsto_y_motivos() -> void:
	var juego = _casino_en_tienda(30)
	var diez: CartaEnPartida
	for carta in juego.campana.baraja:
		if carta.definicion.valor_impreso == 10: diez = carta
	_ficha(juego, "subir").pressed.emit()
	assert_true(juego.vitrina.selector.visible)
	assert_string_contains(juego.vitrina.detalle.resto.text, "saldo tras la compra: 25")
	assert_false(juego.vitrina.detalle.boton_comprar.visible)
	var marco_derecho := 1320.0
	assert_lte(juego.vitrina.selector.get_rect().end.x, marco_derecho, "El selector no se sale del marco de la vitrina")
	assert_lte(juego.vitrina.selector.rejilla.get_combined_minimum_size().x, juego.vitrina.selector.size.x)
	assert_eq(juego.vitrina.selector.botones.size(), juego.campana.baraja.size())
	var indice: int = juego.campana.baraja.find(diez)
	var boton: Button = juego.vitrina.selector.botones[indice]
	assert_true(boton.disabled, "Un 10 no puede subir")
	assert_string_contains(boton.tooltip_text, "entre uno y diez")
	var uno: CartaEnPartida = juego.campana.baraja[0]
	var valor: int = uno.definicion.valor_impreso
	juego.vitrina.selector.botones[0].pressed.emit()
	assert_string_contains(juego.vitrina.detalle.efecto.text, "Pasará a %s." % (valor + 1))
	juego.vitrina.detalle.boton_comprar.pressed.emit()
	assert_eq(uno.definicion.valor_impreso, valor + 1)
	assert_eq(juego.campana.saldo, 25)

func test_prevision_visible_al_140_por_ciento_con_selector() -> void:
	var ruta_previa := AjustesJuego.ruta
	AjustesJuego.ruta = "user://ajustes_test_vitrina_i12.cfg"
	AjustesJuego.guardar_lectura("tamano_texto", 140)
	var juego = _casino_en_tienda(15)
	var vitrina = juego.vitrina
	_ficha(juego, "subir").pressed.emit()
	var boton: Button = vitrina.selector.botones[0]
	boton.pressed.emit()
	await get_tree().process_frame
	var resto: Label = vitrina.detalle.resto
	var oportunidad: Label = vitrina.confirmacion
	var comparacion: Label = vitrina.comparacion
	assert_eq(comparacion.get_theme_font_size("font_size"), 24)
	assert_eq(comparacion.get_visible_line_count(), comparacion.get_line_count())
	assert_lte(comparacion.get_rect().end.x, vitrina.selector.position.x)
	assert_eq(resto.get_theme_font_size("font_size"), 24)
	assert_eq(oportunidad.get_theme_font_size("font_size"), 25)
	assert_eq(resto.get_visible_line_count(), resto.get_line_count())
	assert_eq(oportunidad.get_visible_line_count(), oportunidad.get_line_count())
	assert_string_contains(oportunidad.text, "te faltarán 5 fichas para Corona del riesgo")
	# El viewport 1024 × 576 conserva la relación del lienzo 1440 × 810.
	assert_lte(vitrina.detalle.get_rect().end.y, vitrina.selector.position.y)
	assert_lte(vitrina.selector.get_rect().end.y, oportunidad.position.y)
	assert_lte(oportunidad.get_rect().end.y, 740.0)
	AjustesJuego.borrar()
	AjustesJuego.ruta = ruta_previa

func test_retirar_respeta_el_minimo_de_doce_cartas() -> void:
	var juego = _casino_en_tienda(200)
	while juego.campana.baraja.size() > 12: juego.campana.baraja.pop_back()
	juego.vitrina._actualizar()
	var retirar = _ficha(juego, "eliminar")
	assert_eq(retirar.marca_bloqueo.text, "No disponible")
	retirar.pressed.emit()
	assert_eq(juego.vitrina.detalle.aviso.text, "Deben quedar doce cartas.")
	assert_eq(juego.campana.baraja.size(), 12)

func test_abrir_y_cerrar_la_vitrina_no_deja_nodos_huerfanos() -> void:
	await get_tree().process_frame
	var antes := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var juego = load("res://casino/casino.tscn").instantiate()
	add_child(juego)
	juego._entregar()
	juego._cerrar()
	juego.entrar("tienda")
	juego.tienda()
	juego.vitrina.fichas[1].pressed.emit()
	juego.vitrina.fichas[5].pressed.emit()
	juego._cerrar()
	juego.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), antes, "Cada etiqueta se crea una sola vez")
