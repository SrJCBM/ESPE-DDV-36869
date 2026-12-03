extends SceneTree
## Capturas del velo NVL (N-6) al 100 % y al 140 %: la ilustración más clara (verja_alba),
## una nota, un fondo oscuro sin CG y una ilustración blanca de prueba que activa la sombra
## detrás del texto. Sin ventana visible:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i8_velo_nvl.gd
const DESTINO := "res://exportaciones/qa/i8_velo_nvl"
const TEXTO := "La verja se abre sin ruido. Detrás, la calle es la misma de siempre y no lo es: las farolas siguen encendidas aunque ya es de día, y el aire huele a hierro mojado.\n\nKlein cuenta sus pasos para no mirar atrás."

func _init() -> void:
	call_deferred("_r")

func _foto(nombre: String) -> void:
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.get_texture().get_image().save_png("%s/%s.png" % [DESTINO, nombre])

func _escena(fondos: Dictionary, fondo: String) -> Conversacion:
	var conv := Conversacion.new()
	conv.resource_name = "qa_velo_%s" % fondo
	conv.fondos = fondos
	conv.intervenciones = {"a": {"modo": "nvl", "texto": TEXTO, "fondo": fondo}}
	conv.entradas = [{"ir": "a"}]
	return conv

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_i8_velo.cfg"
	var blanca := Image.create_empty(160, 90, false, Image.FORMAT_RGB8)
	blanca.fill(Color("f4efe4"))
	var casos := {
		"01_verja_alba": [{"cg": {"ruta": "res://historia/ilustraciones/verja_alba.webp"}}, "cg"],
		"02_nota_recaudador": [{"cg": {"ruta": "res://historia/ilustraciones/nota_recaudador.webp"}}, "cg"],
		"03_fondo_oscuro": [{}, ""],
		"04_ilustracion_blanca": [{"cg": {"textura": ImageTexture.create_from_image(blanca)}}, "cg"],
	}
	for tamano in [100, 140]:
		AjustesJuego.borrar()
		AjustesJuego.guardar_movimiento_reducido(true)
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		for nombre in casos:
			var j: Control = load("res://casino/casino.tscn").instantiate()
			j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			root.add_child(j)
			j.guardado_activo = false
			await process_frame
			j._configurar_lectura()
			j.reproducir_cinematica(_escena(casos[nombre][0], casos[nombre][1]))
			j.historia.completar()
			await _foto("%s_%s" % [nombre, tamano])
			j.queue_free()
			await process_frame
	AjustesJuego.borrar()
	quit()
