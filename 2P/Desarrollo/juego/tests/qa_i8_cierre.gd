extends SceneTree
## Capturas del cierre de I8 (H-04 a H-08): firma con y sin nombre guardado, anfitriona con
## todas sus preguntas, vitrina sin existencias, barra de lectura, último paso de la derrota,
## notas, «Volver a casa» en la acera y el Plano, y el resumen final. Sin ventana visible:
## godot --path . --resolution 1024x576 --position 30000,30000 --script res://tests/qa_i8_cierre.gd
const DESTINO := "res://exportaciones/qa/i8_cierre"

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
	return j

func _quitar(j: Control) -> void:
	j.queue_free()
	await process_frame

## Avanza la conversación del diálogo hasta que ofrezca opciones.
func _hasta_opciones(d) -> void:
	for _i in range(30):
		if not d.botones.is_empty() or not d.visible: return
		d.completar()
		d.avanzar()

func _r() -> void:
	AjustesJuego.ruta = "user://ajustes_qa_i8_cierre.cfg"
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	for tamano in [100, 140]:
		AjustesJuego.guardar_lectura("tamano_texto", tamano)
		var t := "_%s" % tamano
		# Firma: vacía, con el cursor; larga con tildes; con un nombre del viaje anterior.
		var j := await _juego()
		j.firma.abrir(true)
		await _foto("01_firma_vacia" + t)
		j.firma.nombre.text = "Maximiliano José"
		j.firma.apellido.text = "Villalobos-Ñúñez"
		j.firma._reescribir()
		await _foto("02_firma_larga" + t)
		j.firma.abrir(true, {"nombre": "Lía", "apellido": "Soto"})
		await _foto("03_firma_nombre_guardado" + t)
		j.firma.boton_restaurar.grab_focus()
		await _foto("04_firma_foco_restaurar" + t)
		await _quitar(j)
		# Anfitriona con todas las preguntas abiertas.
		j = await _juego()
		j._entregar()
		j.campana.superadas = 3
		j.campana.historia.merge({"anfitriona_puede_salir": "si", "lore.garantia": "si", "tono": "cortes"}, true)
		j.entrar("vestibulo")
		j._recepcion()
		_hasta_opciones(j.dialogo)
		j.dialogo.elegir(0) # «Preguntar…»
		_hasta_opciones(j.dialogo)
		await _foto("05_anfitriona_opciones" + t)
		await _quitar(j)
		# Vitrina con artículos agotados.
		j = await _juego()
		j._entregar()
		j.entrar("tienda")
		j.tienda()
		j.campana.saldo = 0
		j.vitrina._actualizar()
		j.vitrina._elegir("corona")
		await _foto("06_vitrina_agotados" + t)
		await _quitar(j)
		# Barra de lectura con sus atajos.
		j = await _juego()
		j.iniciar_prologo()
		j.historia.completar()
		await _foto("07_barra_lectura" + t)
		await _quitar(j)
		# Último paso de la derrota.
		j = await _juego()
		j._entregar()
		j.entrar("custodio")
		# Sin jugar una mano no hay captura de la mesa: se usa la sala del Custodio como fondo.
		var relato := GuionCasino.derrota("custodio", j.campana, load("res://casino/arte/custodio.webp").get_image())
		j.reproducir_cinematica(relato, j._tras_derrota.bind(relato))
		_hasta_opciones(j.historia)
		await _foto("08_derrota_final" + t)
		await _quitar(j)
		# Notas.
		j = await _juego()
		j._entregar()
		j.entrar("vestibulo")
		j.examinar("jugadores")
		await _foto("09_nota_jugadores" + t)
		await _quitar(j)
		# «Volver a casa» en la acera y en el Plano.
		j = await _juego()
		j.entrar("vestibulo")
		j.entrar("entrada", "vestibulo")
		await _foto("10_acera_volver_a_casa" + t)
		j._alternar_mapa()
		await _foto("11_plano_volver_a_casa" + t)
		await _quitar(j)
		# Resumen final sobre fondo limpio.
		j = await _juego()
		j._entregar()
		j.campana.superadas = 4
		j.campana.gastadas = 42
		j.campana.historia.merge({"decision.m4": "propias", "ignacio.destino": "liberado"}, true)
		j._mostrar_cierre("a")
		await _foto("12_cierre_a" + t)
		await _quitar(j)
	AjustesJuego.borrar()
	quit()
