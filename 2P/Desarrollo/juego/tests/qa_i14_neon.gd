extends SceneTree
## Captura visual de verificación para I14 (Neon): mesa con globo de patrón abajo,
## bocadillo del crupier, segunda lección opcional, guía de Mano larga y controles de sonido.

const DIR_SALIDA := "res://exportaciones/qa/i14_neon"

func _init() -> void:
	call_deferred("_capturar")

func _capturar() -> void:
	var ruta_ajustes := AjustesJuego.ruta
	AjustesJuego.ruta = "user://qa_i14_neon_ajustes.cfg"
	AjustesJuego.borrar()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_SALIDA))
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.guardado_activo = false
	root.add_child(juego)
	await process_frame

	# 1. Mesa de campaña con patrón resuelto + globo de patrón abajo + bocadillo arriba del retrato
	AjustesJuego.marcar_consejo("umbral")
	AjustesJuego.marcar_consejo("pedir")
	AjustesJuego.marcar_consejo("mascara")
	AjustesJuego.marcar_consejo("llave")
	AjustesJuego.marcar_reglas_custodio()
	juego._entregar()
	juego._cerrar()
	juego.campana.superadas = 0
	juego.entrar("custodio")
	juego.campana.historia["decision.m1"] = "rechazar"
	juego._presentar_jefe()
	juego._solicitud("tomar_asiento")
	var mesa = juego.mesa
	mesa.establecer_movimiento_reducido(true)
	mesa.consejos = true
	var orden: Array[CartaEnPartida] = []
	for id in ["velas_08", "llaves_09"]:
		for carta in mesa.controlador.partida.mazo:
			if carta.definicion.id == id:
				orden.append(carta)
	for carta in mesa.controlador.partida.mazo:
		if not orden.has(carta):
			orden.append(carta)
	mesa.controlador.partida.mazo = orden
	mesa.controlador.procesar_comando(IniciarMano.new())
	mesa.controlador.procesar_comando(Plantarse.new())
	mesa.bocadillo.mostrar("El Custodio", "«Buena lectura de la mesa. Cada patrón multiplica tu cuenta.»", "triunfo")
	await _guardar("mesa_patron_globo_1024.png")

	# 2. Guía del Custodio: página Patrones con Mano larga (5 cartas legibles)
	mesa.mostrar_ayuda()
	var guia = mesa.modal.contenido.get_node("Reglamento")
	guia.mostrar_patron("Mano larga")
	await _guardar("guia_mano_larga_1024.png")
	mesa.cerrar_modal()

	# 3. Panel de Sonido con General + 4 canales + Silenciar todo
	mesa._sonido()
	await _guardar("sonido_controles_1024.png")
	mesa.cerrar_modal()

	# 4. Segunda lección opcional (decisión 10 a 19 y quiebra 18 supera 17)
	juego.abrir_inicio()
	juego.menu.find_child("practica", true, false).pressed.emit()
	var panel = juego.menu.especial
	panel._iniciar_leccion_avanzada()
	panel._actuar_leccion_avanzada("pedir")
	await _guardar("practica_leccion2_decision_1024.png")
	panel._actuar_leccion_avanzada("plantarse")
	await _guardar("practica_leccion2_quiebra_1024.png")

	juego.queue_free()
	await process_frame
	AjustesJuego.borrar()
	AjustesJuego.ruta = ruta_ajustes
	print("QA_I14_NEON_OK")
	quit(0)

func _guardar(archivo: String) -> void:
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(DIR_SALIDA + "/" + archivo))
