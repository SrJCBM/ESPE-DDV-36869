extends SceneTree
## Capturas de I8 (guion v5): oferta del Dueño, finales A, B y C, derrota con la Coleccionista,
## eco de la repetición y el cuadro oculto. Sin ventana visible:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_finales_i8.gd
const DESTINO := "res://exportaciones/qa/i8_finales"

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _juego() -> Control:
	var j: Control = load("res://casino/casino.tscn").instantiate()
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(j)
	j.guardado_activo = false
	await process_frame
	j._configurar_lectura()
	j.historia.reducido = true
	return j

func _quitar(j: Control) -> void:
	j.queue_free()
	await process_frame

## Avanza la cinemática activa hasta la intervención `id` (o hasta que se cierre).
func _ir_a(j: Control, id: String) -> void:
	var h = j.historia
	for _paso in range(120):
		if not h.visible or h.actual == id: break
		h.completar()
		if h.botones.is_empty(): h.avanzar()
		else: break
	h.completar()

func _campana(j: Control, fichas: String, destino := "vitrina", sombra := 1, motivo := "taller") -> void:
	j._entregar()
	j.campana.superadas = 4
	j.campana.gastadas = 42
	j.campana.historia.merge({"decision.m4": fichas, "final.fichas": fichas, "motivo": motivo,
		"ignacio.destino": destino, "moral.sombra": str(sombra), "tono": "burlon", "i7.m4": "si"}, true)

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_finales_i8.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		# 1. Oferta del Dueño con la ruta de sombra (cuatro opciones) y la cuenta de fichas.
		var j := await _juego()
		j._entregar()
		j.campana.superadas = 4
		j.campana.gastadas = 42
		j.campana.historia["moral.sombra"] = "2"
		j.entrar("dueno")
		j.reproducir_cinematica(load("res://datos/dialogos/m4.tres"))
		await _ir_a(j, "silla")
		await _foto("01_m4_oferta_sombra_%s" % tamano)
		j.historia.elegir(0)
		await _ir_a(j, "propias")
		await _foto("02_m4_fichas_propias_%s" % tamano)
		await _quitar(j)
		# 2. Final A con sus tres variantes y la clemencia.
		for variante in [["propias", "liberado", 0, "taller"], ["todas", "en_la_baraja", 2, "ignacio"], ["ninguna", "vitrina", 1, "curiosidad"]]:
			j = await _juego()
			await _campana(j, variante[0], variante[1], variante[2], variante[3])
			j.entrar("dueno")
			j._reproducir_final()
			await _ir_a(j, "inicio")
			await _foto("03_final_a_%s_anfitriona_%s" % [variante[0], tamano])
			var nodo: String = {"propias": "devuelto_2", "todas": "robado_3", "ninguna": "viejo_2"}[variante[0]]
			await _ir_a(j, nodo)
			await _foto("04_final_a_%s_%s" % [variante[0], tamano])
			if variante[0] == "propias":
				await _ir_a(j, "clemencia_2")
				await _foto("05_final_a_clemencia_%s" % tamano)
			await _ir_a(j, "__fin__")
			await _foto("06_final_a_%s_cierre_%s" % [variante[0], tamano])
			await _quitar(j)
		# 3. Final B.
		j = await _juego()
		await _campana(j, "ocupar", "vitrina", 2)
		j.entrar("dueno")
		j._reproducir_final()
		await _ir_a(j, "nino")
		await _foto("07_final_b_anfitriona_%s" % tamano)
		await _ir_a(j, "__fin__")
		await _foto("08_final_b_cierre_%s" % tamano)
		await _quitar(j)
		# 4. Final C: la acera, la confirmación, el lecho y el cierre.
		j = await _juego()
		j.entrar("vestibulo")
		j.entrar("entrada", "vestibulo")
		await _foto("09_entrada_volver_a_casa_%s" % tamano)
		var casa: Dictionary = j.exploracion.puntos.filter(func(p: Dictionary) -> bool: return p.tipo == "casa")[0]
		j.interactuar(casa)
		await _ir_a(j, "irme")
		await _foto("10_final_c_confirmacion_%s" % tamano)
		j.historia.elegir(0)
		await _ir_a(j, "esperar")
		await _foto("11_final_c_lecho_%s" % tamano)
		j.historia.elegir(0)
		await _foto("12_final_c_cierre_%s" % tamano)
		await _quitar(j)
		# 5. Derrota con la Coleccionista y eco del segundo intento.
		AjustesJuego.sumar_intento()
		j = await _juego()
		j._entregar()
		j.campana.historia["moral.sombra"] = "2"
		j.entrar("custodio")
		j.reproducir_cinematica(GuionCasino.derrota("custodio", j.campana, null))
		await _ir_a(j, "coleccionista")
		await _foto("13_derrota_coleccionista_%s" % tamano)
		await _ir_a(j, "eco_dedos")
		await _foto("14_derrota_eco_taller_%s" % tamano)
		await _quitar(j)
		AjustesJuego.borrar()
		AjustesJuego.guardar_movimiento_reducido(true)
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		# 6. Cuadro oculto sobre una ilustración del prólogo.
		j = await _juego()
		j.iniciar_prologo()
		await _ir_a(j, "p2c_2")
		j.historia.alternar_cuadro()
		await _foto("15_cuadro_oculto_%s" % tamano)
		await _quitar(j)
	AjustesJuego.borrar()
	quit()
