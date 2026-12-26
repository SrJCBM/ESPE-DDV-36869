extends GutTest
## I15-P9: ambientes y efectos grabados, y música de exploración 14 dB más baja en los pasillos.

const AMBIENTES := "res://audio/recursos/ambientes/"
const EFECTOS := "res://audio/recursos/efectos/"
const JEFES := ["custodio", "recaudador", "coleccionista", "dueno"]
const PASILLO_DB := -14.0
## Duración en segundos de los efectos aprobados: la misma que tenían los originales.
const DURACIONES := {
	"campana": 1.4, "naipe": 0.18, "sello": 0.53, "quiebra": 0.44, "porcelana": 0.56, "paso": 0.16,
	"puerta": 0.65, "interfaz": 0.1, "tic": 1.1, "pajaros": 3.2, "gaviotas": 3.4,
}

var _audio: AudioCasino
var _ruta_partida := ""

func before_each() -> void:
	_ruta_partida = PartidaGuardada.ruta

func after_each() -> void:
	if is_instance_valid(_audio):
		_audio.detener_todo()
	_audio = null
	PartidaGuardada.borrar()
	PartidaGuardada.ruta = _ruta_partida

func _preparar(audio: AudioCasino) -> void:
	_audio = audio
	# Sin pantalla el servicio no crea emisores: se montan los dos bucles.
	if audio._musica == null:
		audio._musica = audio._crear_bucle(&"Musica", AudioCasino.MUSICA)
		audio._ambiente = audio._crear_bucle(&"Ambiente", AudioCasino.AMBIENTE)

func _servicio() -> AudioCasino:
	var audio := AudioCasino.new()
	add_child_autofree(audio)
	_preparar(audio)
	return audio

func _en(espacio: String) -> AudioCasino:
	var audio := _servicio()
	audio.seleccionar_espacio(espacio)
	await wait_seconds(0.85)
	return audio

func _pieza(audio: AudioCasino) -> String:
	return audio._musica.origen.resource_path.get_file()

func _musica_db(audio: AudioCasino) -> float:
	return audio._musica.vigente.volume_db

func _casino(sala: String):
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	_preparar(juego.audio)
	juego.campana.recibir_invitacion()
	juego.campana.historia.merge({"vio_vestibulo": "si", "tono": "cortes"})
	juego.entrar(sala)
	return juego

# --- Ambientes ---

func test_cada_espacio_tiene_su_ambiente_grabado() -> void:
	var audio := _servicio()
	for espacio in ["portada", "entrada", "vestibulo", "galeria", "tienda"]:
		audio.seleccionar_espacio(espacio)
		assert_eq(audio._ambiente.origen.resource_path, AMBIENTES + "casino.ogg", espacio)
	for jefe: String in JEFES:
		var suyo := AMBIENTES + "pasillo_%s.ogg" % jefe
		audio.seleccionar_espacio("pasillo_" + jefe)
		assert_eq(audio._ambiente.origen.resource_path, suyo, "Pasillo")
		var emisor := audio._ambiente.vigente
		audio.seleccionar_espacio(jefe)
		audio.seleccionar_espacio(jefe, true)
		assert_eq(audio._ambiente.origen.resource_path, suyo, "La sala y la mesa comparten el del pasillo")
		assert_eq(audio._ambiente.vigente, emisor, "Sin volver a empezar")

func test_los_ambientes_siguen_sonando_al_terminar_la_vuelta() -> void:
	var audio := _servicio()
	for nombre in ["casino", "pasillo_custodio", "pasillo_recaudador", "pasillo_coleccionista", "pasillo_dueno"]:
		var pista := audio._en_bucle(load(AMBIENTES + nombre + ".ogg"))
		assert_gt(pista.get_length(), 60.0, nombre)
		var voz := pista.instantiate_playback()
		voz.start(pista.get_length() - 0.2)
		voz.mix_audio(1.0, 44100)
		assert_true(voz.is_playing(), nombre)
		voz.stop()

# --- Música en los pasillos ---

func test_en_los_cuatro_pasillos_la_exploracion_baja_14_db() -> void:
	var audio := _servicio()
	for jefe: String in JEFES:
		audio.seleccionar_espacio("pasillo_" + jefe)
		await wait_seconds(0.85)
		assert_eq(_pieza(audio), "exploracion.ogg")
		assert_almost_eq(_musica_db(audio), PASILLO_DB, 0.01, jefe)
		assert_almost_eq(audio._ambiente.vigente.volume_db, 0.0, 0.01, "El ambiente conserva su nivel")

func test_la_bajada_es_gradual_y_no_reinicia_la_musica() -> void:
	var audio := await _en("vestibulo")
	var emisor := audio._musica.vigente
	var posicion := emisor.get_playback_position()
	audio.seleccionar_espacio("pasillo_custodio")
	assert_almost_eq(emisor.volume_db, 0.0, 0.5, "Empieza en el nivel normal")
	await wait_seconds(0.35)
	assert_between(emisor.volume_db, PASILLO_DB + 1.0, -1.0, "A mitad del fundido")
	await wait_seconds(0.5)
	audio.seleccionar_espacio("vestibulo")
	await wait_seconds(0.85)
	assert_almost_eq(emisor.volume_db, 0.0, 0.01, "Al salir recupera su nivel")
	assert_eq(audio._musica.vigente, emisor)
	assert_gt(emisor.get_playback_position(), posicion + 1.0, "La pieza siguió avanzando")

func test_cruzar_deprisa_no_acumula_reducciones() -> void:
	var audio := await _en("vestibulo")
	var emisor := audio._musica.vigente
	for _vuelta in 3:
		for espacio in ["pasillo_custodio", "vestibulo", "pasillo_recaudador", "pasillo_coleccionista"]:
			audio.seleccionar_espacio(espacio)
			await wait_seconds(0.05)
			assert_between(emisor.volume_db, PASILLO_DB - 0.01, 0.01)
	await wait_seconds(0.85)
	assert_almost_eq(emisor.volume_db, PASILLO_DB, 0.01)
	assert_eq(audio._musica.vigente, emisor)

func test_la_sala_del_jefe_no_es_un_pasillo() -> void:
	var audio := await _en("pasillo_custodio")
	audio.seleccionar_espacio("custodio")
	await wait_seconds(0.85)
	assert_almost_eq(_musica_db(audio), 0.0, 0.01, "La sala")
	audio.seleccionar_espacio("custodio", true)
	await wait_seconds(0.85)
	assert_eq(_pieza(audio), "mesa_custodio.ogg")
	assert_almost_eq(_musica_db(audio), 0.0, 0.01, "La mesa")

func test_las_otras_piezas_entran_a_su_nivel_y_la_exploracion_no_repunta() -> void:
	var audio := await _en("pasillo_recaudador")
	var exploracion := audio._musica.vigente
	audio.seleccionar_espacio("tienda")
	for _i in 6:
		await wait_seconds(0.08)
		assert_lte(exploracion.volume_db, PASILLO_DB + 0.01, "Se va sin subir antes")
	await wait_seconds(0.5)
	assert_eq(_pieza(audio), "gabinete.ogg")
	assert_almost_eq(_musica_db(audio), 0.0, 0.01, "El Gabinete")
	audio.seleccionar_espacio("pasillo_recaudador")
	for _i in 6:
		await wait_seconds(0.08)
		assert_lte(_musica_db(audio), PASILLO_DB + 0.01, "Vuelve ya reducida")
	await wait_seconds(0.5)
	assert_eq(_pieza(audio), "exploracion.ogg")
	assert_almost_eq(_musica_db(audio), PASILLO_DB, 0.01)

func test_un_cambio_a_mitad_del_fundido_termina_en_el_nivel_correcto() -> void:
	var audio := await _en("pasillo_custodio")
	audio.seleccionar_espacio("custodio", true)
	await wait_seconds(0.2)
	audio.seleccionar_espacio("custodio")
	await wait_seconds(0.2)
	audio.seleccionar_espacio("pasillo_custodio")
	await wait_seconds(0.85)
	assert_eq(_pieza(audio), "exploracion.ogg")
	assert_almost_eq(_musica_db(audio), PASILLO_DB, 0.01)
	assert_false(audio._musica.saliente.playing, "No queda otra pieza sonando")

func test_levantarse_en_tension_y_salir_al_pasillo() -> void:
	var audio := await _en("pasillo_custodio")
	audio.seleccionar_espacio("custodio", true)
	audio.ajustar_tension(true)
	await wait_seconds(0.9)
	audio.ajustar_tension(false)
	audio.seleccionar_espacio("custodio")
	audio.seleccionar_espacio("pasillo_custodio")
	await wait_seconds(0.85)
	assert_eq(_pieza(audio), "exploracion.ogg")
	assert_null(audio._musica.capas)
	assert_almost_eq(_musica_db(audio), PASILLO_DB, 0.01)
	assert_almost_eq(audio._musica.vigente.pitch_scale, 1.0, 0.0001)

func test_la_reduccion_no_toca_las_preferencias_ni_los_canales() -> void:
	var audio := _servicio()
	var canal := AudioServer.get_bus_index(&"Musica")
	var previo := AudioCasino.volumen(&"Musica")
	for nivel in [100, 40, 0]:
		audio.cambiar_volumen(&"Musica", nivel)
		var antes := AudioServer.get_bus_volume_db(canal)
		audio.seleccionar_espacio("pasillo_custodio")
		await wait_seconds(0.85)
		assert_eq(AudioServer.get_bus_volume_db(canal), antes, "Música al %d %%" % nivel)
		assert_eq(AudioServer.is_bus_mute(canal), nivel == 0)
		assert_eq(AudioCasino.volumen(&"Musica"), nivel)
		audio.seleccionar_espacio("vestibulo")
		await wait_seconds(0.85)
	audio.cambiar_volumen(&"Musica", previo)

func test_el_dialogo_y_el_guion_se_suman_a_la_reduccion_y_se_retiran() -> void:
	var audio := await _en("pasillo_custodio")
	var canal := AudioServer.get_bus_index(&"Musica")
	audio._mezcla_dialogo(0.0)
	var normal := AudioServer.get_bus_volume_db(canal)
	audio.atenuar_para_dialogo(true)
	audio.marcar_musica_guion("atenuar")
	await wait_seconds(0.4)
	assert_almost_eq(AudioServer.get_bus_volume_db(canal), normal - 5.0 - 12.0, 0.01)
	assert_almost_eq(_musica_db(audio), PASILLO_DB, 0.01)
	audio.marcar_musica_guion("silencio")
	assert_true(AudioServer.is_bus_mute(canal))
	audio.marcar_musica_guion("normal")
	audio.atenuar_para_dialogo(false)
	await wait_seconds(0.4)
	assert_almost_eq(AudioServer.get_bus_volume_db(canal), normal, 0.01)
	assert_false(AudioServer.is_bus_mute(canal))
	assert_almost_eq(_musica_db(audio), PASILLO_DB, 0.01)

func test_la_pausa_y_el_menu_de_inicio_desde_un_pasillo() -> void:
	var juego = _casino("pasillo_custodio")
	await wait_seconds(0.85)
	var emisor: AudioStreamPlayer = juego.audio._musica.vigente
	juego.pausar()
	await wait_seconds(0.2)
	juego._reanudar()
	assert_eq(juego.audio._musica.vigente, emisor, "La pausa no reinicia la pieza")
	assert_almost_eq(emisor.volume_db, PASILLO_DB, 0.01)
	juego._ir_al_inicio()
	await wait_seconds(0.85)
	assert_eq(_pieza(juego.audio), "portada.ogg")
	assert_almost_eq(_musica_db(juego.audio), 0.0, 0.01, "La portada suena a su nivel")

func test_continuar_una_partida_guardada_en_un_pasillo() -> void:
	PartidaGuardada.ruta = "user://partida_prueba_ambientes_i15.json"
	var juego = _casino("pasillo_custodio")
	juego.guardado_activo = true
	juego.guardar()
	juego.audio.detener_todo()
	var otro = _casino("vestibulo")
	otro.guardado_activo = true
	assert_true(otro.continuar())
	otro._reanudar()
	await wait_seconds(0.85)
	assert_eq(otro.sala, "pasillo_custodio")
	assert_almost_eq(_musica_db(otro.audio), PASILLO_DB, 0.01)
	assert_eq(otro.audio._ambiente.origen.resource_path, AMBIENTES + "pasillo_custodio.ogg")

func test_perder_y_volver_ante_el_custodio_deja_la_mesa_a_su_nivel() -> void:
	var juego = _casino("pasillo_custodio")
	await wait_seconds(0.3)
	juego.entrar("custodio")
	juego._jugar()
	juego.audio.ajustar_tension(true)
	juego._levantarse(false, 0)
	for destino in [juego.historia, juego.dialogo]:
		for _paso in 30:
			destino.completar()
			if not destino.botones.is_empty(): break
			destino.avanzar()
		destino.elegir(0)
	assert_true(is_instance_valid(juego.mesa))
	await wait_seconds(0.9)
	assert_eq(_pieza(juego.audio), "mesa_custodio.ogg")
	assert_almost_eq(_musica_db(juego.audio), 0.0, 0.01)
	assert_almost_eq(juego.audio._musica.vigente.pitch_scale, 1.0, 0.0001)
	assert_lte(juego.audio._musica.capas.get_sync_stream_volume(1), AudioCasino.SILENCIO_DB)

# --- Efectos ---

func test_todos_los_eventos_usan_los_efectos_grabados() -> void:
	var usados := {}
	for id: StringName in AudioCasino.SONIDOS:
		var ruta: String = AudioCasino.SONIDOS[id].resource_path
		assert_eq(ruta.get_base_dir() + "/", EFECTOS, str(id))
		usados[ruta.get_file().get_basename()] = true
	for nombre: String in DURACIONES:
		assert_true(usados.has(nombre), "«%s» suena en algún evento" % nombre)

func test_los_efectos_se_importan_sin_cambiar_ni_una_muestra() -> void:
	for nombre: String in DURACIONES:
		var ruta := EFECTOS + nombre + ".wav"
		assert_true(ResourceLoader.exists(ruta), ruta)
		var efecto := load(ruta) as AudioStreamWAV
		if efecto == null:
			continue
		assert_eq(efecto.mix_rate, 44100, nombre)
		assert_false(efecto.stereo, nombre)
		assert_eq(efecto.format, AudioStreamWAV.FORMAT_16_BITS, nombre)
		assert_eq(efecto.loop_mode, AudioStreamWAV.LOOP_DISABLED, nombre)
		assert_almost_eq(efecto.get_length(), float(DURACIONES[nombre]), 0.001, nombre)
		# La cabecera PCM ocupa 44 bytes; el resto son las muestras aprobadas, sin normalizar.
		var archivo := FileAccess.get_file_as_bytes(ruta)
		assert_eq(efecto.data.slice(0, archivo.size() - 44), archivo.slice(44), nombre)
