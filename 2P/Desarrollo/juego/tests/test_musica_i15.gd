extends GutTest
## I15-P2: música en OGG y capa de tensión de las mesas. `tests/musica` tiene tonos mínimos con
## los nombres de las pistas reales: la tensión del Recaudador dura menos que su base y la
## Coleccionista no tiene capa.

const PISTAS := "res://tests/musica/"
const SIN_PISTAS := "res://tests/sin_musica/"

var _audio: AudioCasino

func after_each() -> void:
	if is_instance_valid(_audio):
		_audio.detener_todo()
	_audio = null

func _preparar(audio: AudioCasino, carpeta: String) -> void:
	_audio = audio
	audio.set(&"carpeta_musica", carpeta)
	# Sin pantalla el servicio no crea emisores: se montan los dos bucles.
	if audio._musica == null:
		audio._musica = audio._crear_bucle(&"Musica", AudioCasino.MUSICA)
		audio._ambiente = audio._crear_bucle(&"Ambiente", AudioCasino.AMBIENTE)

func _servicio(carpeta := PISTAS) -> AudioCasino:
	var audio := AudioCasino.new()
	add_child_autofree(audio)
	_preparar(audio, carpeta)
	return audio

func _origen(audio: AudioCasino) -> String:
	return audio._musica.origen.resource_path

func _capas(audio: AudioCasino) -> AudioStreamSynchronized:
	return audio._musica.vigente.stream as AudioStreamSynchronized

func _tension_db(audio: AudioCasino) -> float:
	var capas := _capas(audio)
	return capas.get_sync_stream_volume(1) if capas != null else NAN

func _comprobar_tono_estable(audio: AudioCasino) -> void:
	assert_almost_eq(audio._musica.vigente.pitch_scale, 1.0, 0.0001, "Tono de la música")
	assert_almost_eq(audio._ambiente.vigente.pitch_scale, 1.0, 0.0001, "Tono del ambiente")

func test_la_exploracion_usa_su_ogg_y_sigue_sonando_al_repetirse() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("vestibulo")
	assert_eq(_origen(audio), PISTAS + "exploracion.ogg")
	var emisor := audio._musica.vigente
	await wait_seconds(0.8) # Más del doble de lo que dura la pista.
	assert_true(emisor.playing)
	assert_true(emisor.stream is AudioStreamOggVorbis)

func test_sin_pistas_nuevas_se_conservan_los_wav() -> void:
	var audio := _servicio(SIN_PISTAS)
	audio.seleccionar_espacio("tienda")
	assert_eq(audio._musica.origen, AudioCasino.MUSICA)
	audio.seleccionar_espacio("custodio", true)
	assert_eq(_origen(audio), AudioCasino.RUTA_AMBIENTES + "mesa_custodio.wav")

func test_el_gabinete_tiene_su_pieza_y_al_salir_vuelve_la_de_exploracion() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("tienda")
	assert_eq(_origen(audio), PISTAS + "gabinete.ogg")
	audio.seleccionar_espacio("pasillo_custodio")
	assert_eq(_origen(audio), PISTAS + "exploracion.ogg")

func test_la_mesa_empieza_con_la_base_y_la_tension_en_silencio() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("custodio", true)
	assert_eq(_origen(audio), PISTAS + "mesa_custodio.ogg")
	var capas := _capas(audio)
	assert_not_null(capas, "Base y tensión suenan sincronizadas")
	if capas == null:
		return
	assert_eq(capas.stream_count, 2)
	assert_almost_eq(capas.get_sync_stream_volume(0), 0.0, 0.01)
	assert_lte(capas.get_sync_stream_volume(1), AudioCasino.SILENCIO_DB)

func test_la_ultima_campanada_sube_la_capa_sin_cambiar_el_tono() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("custodio", true)
	audio.ajustar_tension(true)
	_comprobar_tono_estable(audio)
	await wait_seconds(1.0)
	assert_almost_eq(_tension_db(audio), 0.0, 0.1)
	assert_true(audio._musica.vigente.playing)

func test_el_riesgo_alto_deja_la_capa_por_debajo_de_la_ultima_campanada() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("custodio", true)
	audio.ajustar_tension(false, true)
	_comprobar_tono_estable(audio)
	await wait_seconds(1.0)
	assert_between(_tension_db(audio), -12.0, -3.0)

func test_al_pasar_el_peligro_la_capa_vuelve_al_silencio() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("custodio", true)
	audio.ajustar_tension(true)
	await wait_seconds(0.4) # A mitad de la subida.
	audio.ajustar_tension(false)
	await wait_seconds(1.0)
	assert_lte(_tension_db(audio), AudioCasino.SILENCIO_DB)

func test_una_mesa_que_empieza_en_tension_trae_la_capa_abierta() -> void:
	var audio := _servicio()
	audio.ajustar_tension(true)
	audio.seleccionar_espacio("custodio", true)
	assert_almost_eq(_tension_db(audio), 0.0, 0.1)

func test_si_las_dos_pistas_duran_distinto_solo_suena_la_base() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("recaudador", true)
	assert_eq(_origen(audio), PISTAS + "mesa_recaudador.ogg")
	assert_null(_capas(audio))
	assert_true(audio._musica.vigente.playing)

func test_una_mesa_sin_capa_conserva_el_matiz_de_tono() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("coleccionista", true)
	assert_eq(_origen(audio), PISTAS + "mesa_coleccionista.ogg")
	audio.ajustar_tension(true)
	assert_almost_eq(audio._musica.vigente.pitch_scale, 1.03, 0.0001)
	assert_almost_eq(audio._ambiente.vigente.pitch_scale, 0.96, 0.0001)

func test_levantarse_en_tension_devuelve_la_exploracion_sin_capa() -> void:
	var audio := _servicio()
	audio.seleccionar_espacio("custodio", true)
	audio.ajustar_tension(true)
	audio.ajustar_tension(false)
	audio.seleccionar_espacio("custodio")
	assert_eq(_origen(audio), PISTAS + "exploracion.ogg")
	assert_null(_capas(audio))
	_comprobar_tono_estable(audio)

func test_la_portada_suena_en_el_inicio_y_da_paso_a_la_sala() -> void:
	var juego = _casino()
	juego.abrir_inicio()
	assert_eq(_origen(juego.audio), PISTAS + "portada.ogg")
	juego._reanudar()
	assert_eq(_origen(juego.audio), PISTAS + "exploracion.ogg")

func test_la_pausa_en_la_mesa_no_cambia_su_tema() -> void:
	var juego = _casino()
	juego._jugar()
	await wait_physics_frames(3)
	assert_eq(_origen(juego.audio), PISTAS + "mesa_custodio.ogg")
	var emisor: AudioStreamPlayer = juego.audio._musica.vigente
	juego.pausar()
	juego._reanudar()
	assert_eq(juego.audio._musica.vigente, emisor, "La pieza sigue sin reiniciarse")
	assert_eq(_origen(juego.audio), PISTAS + "mesa_custodio.ogg")

func _casino():
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	_preparar(juego.audio, PISTAS)
	juego._reanudar()
	juego.campana.recibir_invitacion()
	juego.entrar("custodio")
	return juego
