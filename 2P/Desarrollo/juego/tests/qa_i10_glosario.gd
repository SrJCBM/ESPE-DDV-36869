extends SceneTree
## godot --path . --resolution 1024x576 --script res://tests/qa_i10_glosario.gd

const DESTINO := "res://exportaciones/qa/i10_glosario"
var _errores := 0

func _init() -> void:
	call_deferred("_verificar")

func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var imagen := root.get_texture().get_image()
	if imagen.get_size() != Vector2i(1024, 576) or imagen.save_png("%s/%s.png" % [DESTINO, nombre]) != OK:
		printerr("Captura inválida: ", nombre, " ", imagen.get_size())
		_errores += 1

func _verificar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	AjustesJuego.ruta = "user://ajustes_qa_i10_glosario.cfg"
	AjustesJuego.guardar_movimiento_reducido(true)
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var juego: Control = load("res://casino/casino.tscn").instantiate()
		juego.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(juego)
		juego.guardado_activo = false
		await process_frame
		juego.menu.abrir("como_jugar")
		await process_frame
		await _foto("como_jugar_%s" % tamano)
		juego.menu.botones[1].pressed.emit()
		await process_frame
		await _foto("glosario_%s" % tamano)
		juego.menu.hide()
		juego.campana.recibir_invitacion()
		juego.entrar("custodio")
		juego._jugar()
		juego.mesa.mostrar_ayuda()
		await process_frame
		var guia: Control = juego.mesa.find_child("MovimientoReducido", true, false).get_parent()
		guia.ir_a_pagina(4)
		guia.navegacion[4].grab_focus()
		await _foto("libro_%s" % tamano)
		juego._quitar_mesa()
		juego.campana.activa = ""
		juego.campana.superadas = 1
		juego.campana.saldo = 100
		juego.entrar("tienda")
		juego.tienda()
		for producto: ObjetoTienda in CampanaCasino.TIENDA.objetos:
			juego.vitrina._elegir(producto.id)
			await process_frame
			await process_frame
			var detalle: PanelContainer = juego.vitrina.detalle
			_comprobar_texto(detalle.efecto, 458 - detalle.position.y, "Vitrina %s · %s %%" % [producto.id, tamano])
			if producto.id in ["lente", "subir"]:
				await _foto("vitrina_%s_%s" % [producto.id, tamano])
		juego.vitrina.hide()
		juego.entrar("custodio")
		juego.campana._recompensas.assign([
			CartaDef.new("qa_mascara", Palos.MASCARAS, 4),
			CartaDef.new("qa_vela", Palos.VELAS, 10, CartaEnPartida.RASGO_RACHA_DOBLE),
			CartaDef.new("qa_reloj", Palos.RELOJES, 9),
		])
		juego._mostrar_recompensa(10)
		juego.recompensa.revelar_ya()
		for indice in 3:
			juego.recompensa._mostrar(indice, false)
			await process_frame
			await process_frame
			_comprobar_texto(juego.recompensa.texto_detalle, 656, "Recompensa %s · %s %%" % [indice, tamano])
			if indice < 2:
				await _foto("recompensa_%s_%s" % [indice, tamano])
		juego.queue_free()
		await process_frame
	AjustesJuego.borrar()
	print("I10 glosario: %d errores" % _errores)
	quit(int(_errores > 0))

func _comprobar_texto(rotulo: RichTextLabel, limite: float, caso: String) -> void:
	if rotulo.position.y + rotulo.get_content_height() > limite or rotulo.get_theme_font_size("normal_font_size") < Tipografia.MINIMA:
		printerr("Texto fuera de su área: ", caso, " · contenido: ", rotulo.get_content_height())
		_errores += 1
