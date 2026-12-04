extends SceneTree
## Capturas de I9-05 e I9-05a–e al 100 % y al 140 % del tamaño de texto: Opciones con el foco en
## un deslizador y en un interruptor, «Configurar mando» (lista, espera y conflicto), «Cómo
## jugar» y «Controles» con teclado y con mando, el libro de la mesa («Patrones y puntos» y «A tu
## ritmo»), «Saltar escena» con el foco y el cambio de pestaña durante una espera (I9-A5). El mando se simula: estas capturas no sustituyen la
## prueba con un DualSense físico. Sin ventana visible:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i9_controles.gd
const DESTINO := "res://exportaciones/qa/i9_controles"

var dispositivo: Node

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(8): await process_frame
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
	j._entregar()
	j._cerrar()
	return j

func _quitar(j: Control) -> void:
	j.queue_free()
	await process_frame

func _usar(tipo: int) -> void:
	dispositivo.tipo = tipo
	dispositivo.cambiado.emit()

func _r() -> void:
	dispositivo = root.get_node("DispositivoEntrada")
	AjustesJuego.ruta = "user://ajustes_qa_i9_controles.cfg"
	for tamano in [100, 140]:
		AjustesJuego.borrar()
		MapaEntrada.restaurar()
		AjustesJuego.guardar_movimiento_reducido(true)
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var t := "_%s" % tamano
		_usar(0)
		# I9-05 y I9-05b: Opciones con el foco inicial (primer volumen) y en un interruptor.
		var j := await _juego()
		j.entrar("vestibulo")
		j.menu.abrir("pausa")
		j.menu.abrir("opciones")
		await _foto("01_opciones_foco_deslizador" + t)
		j.menu.panel_opciones.movimiento.grab_focus()
		await _foto("02_opciones_foco_interruptor" + t)
		j.menu.panel_opciones.lectura["opacidad"].value = 60
		j.menu.panel_opciones.lectura["opacidad"].grab_focus()
		await _foto("03_opciones_muestra_opacidad" + t)
		# I9-05d: «Configurar mando»: lista, espera de botón y conflicto.
		_usar(1)
		j.menu.abrir("configurar_mando")
		var panel = j.menu.panel_mando
		await process_frame
		panel.guia.elegir_contexto("Diálogo")
		await process_frame
		panel.botones[&"lectura_historial"].grab_focus()
		await _foto("04_configurar_mando_lista" + t)
		panel.elegir(&"lectura_historial")
		await _foto("05_configurar_mando_espera" + t)
		panel.recibir(JOY_BUTTON_X)
		await _foto("06_configurar_mando_conflicto" + t)
		panel.cancelar()
		# I9-A5 e I9-V2: cambiar de pestaña durante una espera la cancela y el foco acompaña.
		panel.guia.botones_pestana[1].grab_focus()
		panel.elegir(&"lectura_historial")
		panel.guia.elegir_contexto("Mesa")
		await _foto("15_configurar_mando_cambio_pestana" + t)
		await _quitar(j)
		# I9-05 y I9-05e: «Cómo jugar» y «Controles» con teclado y con mando.
		_usar(0)
		j = await _juego()
		j.entrar("vestibulo")
		j.menu.abrir("pausa")
		j.menu.abrir("como_jugar")
		await _foto("07_como_jugar_teclado" + t)
		_usar(1)
		await _foto("08_como_jugar_mando" + t)
		j.menu.abrir("controles")
		await process_frame
		j.menu._contenido.get_node("GuiaControles").elegir_contexto("Diálogo")
		await _foto("09_controles_mando_dialogo" + t)
		_usar(0)
		j.menu._contenido.get_node("GuiaControles").elegir_contexto("Mesa")
		await _foto("10_controles_teclado_mesa" + t)
		await _quitar(j)
		# I9-05 y I9-05c: libro de la mesa, patrones como opciones y «A tu ritmo».
		j = await _juego()
		j.campana.superadas = 0
		j.entrar("custodio")
		j._presentar_jefe()
		j._solicitud("tomar_asiento")
		j.mesa.establecer_movimiento_reducido(true)
		j.mesa.set("comentarios", false)
		j.mesa.mostrar_ayuda()
		await process_frame
		var guia = j.mesa.find_child("MovimientoReducido", true, false).get_parent()
		guia.ir_a_pagina(2)
		guia.botones_patron["Racha"].grab_focus()
		await _foto("11_libro_patrones" + t)
		guia.ir_a_pagina(3)
		await _foto("12_libro_a_tu_ritmo_teclado" + t)
		_usar(1)
		await _foto("13_libro_a_tu_ritmo_mando" + t)
		await _quitar(j)
		# I9-05a: «Saltar escena» con el foco tras pulsar su botón.
		j = await _juego()
		j.iniciar_prologo()
		j.historia.completar()
		j.historia.enfocar_saltar()
		await _foto("14_saltar_escena_foco" + t)
		await _quitar(j)
	_usar(0)
	AjustesJuego.borrar()
	quit()
