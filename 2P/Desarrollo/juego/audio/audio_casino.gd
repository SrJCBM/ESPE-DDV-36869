class_name AudioCasino
extends Node
## Traduce eventos del juego a sonidos. La campaña y la puntuación viven fuera de este nodo.

const CANALES := {&"Musica": "Música", &"Ambiente": "Ambiente", &"Efectos": "Efectos", &"Interfaz": "Interfaz"}
const NIVELES := {&"Musica": 40, &"Ambiente": 35, &"Efectos": 65, &"Interfaz": 50}
const SONIDOS := {
	&"campana": preload("res://audio/recursos/campana.wav"),
	&"naipe": preload("res://audio/recursos/naipe.wav"),
	&"sello": preload("res://audio/recursos/sello.wav"),
	&"quiebra": preload("res://audio/recursos/quiebra.wav"),
	&"decision": preload("res://audio/recursos/sello.wav"),
	&"porcelana": preload("res://audio/recursos/porcelana.wav"),
	&"paso": preload("res://audio/recursos/paso.wav"),
	&"puerta": preload("res://audio/recursos/puerta.wav"),
	&"interfaz": preload("res://audio/recursos/interfaz.wav"),
	&"foco_menu": preload("res://audio/recursos/interfaz.wav"),
	&"conteo": preload("res://audio/recursos/interfaz.wav"),
	&"liquidar": preload("res://audio/recursos/sello.wav"),
	&"compra": preload("res://audio/recursos/porcelana.wav"),
	&"derrota": preload("res://audio/recursos/campana.wav"),
	## I7-11: la Corona, el Sello o la Moneda actuaron en la mano.
	&"reliquia": preload("res://audio/recursos/porcelana.wav"),
	## I8 (guion v5): el tic enorme del reloj del vestíbulo y los pájaros del amanecer.
	&"tic": preload("res://audio/recursos/tic.wav"),
	&"pajaros": preload("res://audio/recursos/pajaros.wav"),
	## I10-02: las gaviotas del callejón al salir por la puerta de servicio (final D).
	&"gaviotas": preload("res://audio/recursos/gaviotas.wav"),
	## I13: acentos de gamefeel en mesa reutilizando recursos existentes.
	&"patron": preload("res://audio/recursos/porcelana.wav"),
	&"mascara": preload("res://audio/recursos/naipe.wav"),
	&"umbral": preload("res://audio/recursos/campana.wav"),
}
const SONIDOS_UI := [&"interfaz", &"foco_menu", &"conteo"]
const GANANCIAS := {
	&"decision": -7.0, &"foco_menu": -15.0, &"conteo": -8.0, &"liquidar": -5.0,
	&"compra": -5.0, &"derrota": -5.0, &"reliquia": -6.0,
	&"patron": -7.0, &"mascara": -4.0, &"umbral": -10.0,
}
const MUSICA := preload("res://audio/recursos/salon_sin_ventanas.wav")
const AMBIENTE := preload("res://audio/recursos/aire_del_casino.wav")
const RUTA_AMBIENTES := "res://audio/recursos/ambientes_i5/"
## Pistas de I15 en OGG. Las que falten se sustituyen por los WAV anteriores.
const CARPETA_MUSICA := "res://audio/recursos/musica/"
const FUNDIDO := 0.7
const FUNDIDO_TENSION := 0.8
## Nivel de la capa de tensión con riesgo alto; en la última campanada suena a 0 dB.
const RIESGO_DB := -8.0
## Diferencia de duración, en segundos, a partir de la cual dos capas se separarían al repetirse.
const MARGEN_CAPAS := 0.01
const SILENCIO_DB := -60.0
const VOCES_TONO := 4
const SONIDOS_CON_TONO_VARIABLE := [&"paso", &"naipe", &"conteo", &"patron", &"mascara", &"campana", &"compra", &"interfaz", &"sello"]
const DEBOUNCE_SLIDER_MS := 120

class Bucle:
	var vigente: AudioStreamPlayer
	var saliente: AudioStreamPlayer
	var transicion: Tween
	var origen: AudioStream
	## Base y tensión sincronizadas; nulo si la pieza tiene una sola pista.
	var capas: AudioStreamSynchronized
	var fundido_tension: Tween

var carpeta_musica := CARPETA_MUSICA
var _emisores := {}
var _voces := {}
var _turno_voz := {}
var _azar := RandomNumberGenerator.new()
var _musica: Bucle
var _ambiente: Bucle
var _atenuacion := 0.0
var _dialogo_activo := false
var _musica_guion := "normal"
var _fundido_dialogo: Tween
var _ultimo_feedback_slider_ms := -1000
var _reproducciones_slider := 0
var _tension_ultima := false
var _tension_riesgo := false

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_aplicar_master(master(), silencio_total())
	for canal: StringName in CANALES:
		_aplicar(canal, volumen(canal))
	for id: StringName in SONIDOS:
		var emisor := _crear(&"Interfaz" if id in SONIDOS_UI else &"Efectos", SONIDOS[id])
		emisor.max_polyphony = 2
		emisor.volume_db = GANANCIAS.get(id, 0.0)
		_emisores[id] = emisor
		if id in SONIDOS_CON_TONO_VARIABLE:
			emisor.max_polyphony = 1
			var voces: Array[AudioStreamPlayer] = [emisor]
			for _i in range(1, VOCES_TONO):
				var voz := _crear(emisor.bus, emisor.stream)
				voz.volume_db = emisor.volume_db
				voces.append(voz)
			_voces[id] = voces
			_turno_voz[id] = 0
	_musica = _crear_bucle(&"Musica", _musica_de(""))
	_ambiente = _crear_bucle(&"Ambiente", AMBIENTE)

## Al cerrar el juego, un sonido que aún suena deja su reproducción retenida por el servidor
## de audio y Godot la informa como fuga («resources still in use at exit»). Se detienen y
## sueltan todos los emisores antes de salir.
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST or que == NOTIFICATION_EXIT_TREE:
		detener_todo()

func detener_todo() -> void:
	if _fundido_dialogo != null:
		_fundido_dialogo.kill()
	for bucle in [_musica, _ambiente]:
		if bucle == null:
			continue
		for fundido: Tween in [bucle.transicion, bucle.fundido_tension]:
			if fundido != null:
				fundido.kill()
	for hijo in get_children():
		if hijo is AudioStreamPlayer:
			hijo.stop()
			hijo.stream = null
	_emisores.clear()

func _crear(canal: StringName, sonido: AudioStream) -> AudioStreamPlayer:
	var emisor := AudioStreamPlayer.new()
	emisor.bus = canal
	emisor.stream = sonido
	add_child(emisor)
	return emisor

func _crear_bucle(canal: StringName, origen: AudioStream) -> Bucle:
	var bucle := Bucle.new()
	bucle.vigente = _crear(canal, _en_bucle(origen))
	bucle.saliente = _crear(canal, null)
	bucle.origen = origen
	bucle.vigente.play()
	return bucle

func _en_bucle(origen: AudioStream) -> AudioStream:
	var sonido := origen.duplicate() as AudioStream
	if sonido is AudioStreamWAV:
		sonido.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sonido.loop_end = roundi(sonido.get_length() * sonido.mix_rate)
	elif sonido is AudioStreamOggVorbis:
		sonido.loop = true
	return sonido

## La pista OGG con ese nombre, o nulo si todavía no existe.
func _pista(nombre: String) -> AudioStream:
	var ruta := carpeta_musica + nombre + ".ogg"
	return load(ruta) if ResourceLoader.exists(ruta) else null

func _musica_de(espacio: String) -> AudioStream:
	var propia: AudioStream = null
	match espacio:
		"portada": propia = _pista("portada")
		"tienda": propia = _pista("gabinete")
	if propia == null:
		propia = _pista("exploracion")
	return propia if propia != null else MUSICA

## Une base y tensión para que suenen a la vez y se repitan juntas. Sin capa, o si las dos no
## duran lo mismo, la pieza es solo la base.
func _montar(bucle: Bucle, base: AudioStream, tension: AudioStream) -> AudioStream:
	bucle.capas = null
	if tension == null:
		return _en_bucle(base)
	if absf(base.get_length() - tension.get_length()) > MARGEN_CAPAS:
		push_warning("%s no dura lo mismo que su base: se omite la capa de tensión." % tension.resource_path)
		return _en_bucle(base)
	var capas := AudioStreamSynchronized.new()
	capas.stream_count = 2
	capas.set_sync_stream(0, _en_bucle(base))
	capas.set_sync_stream(1, _en_bucle(tension))
	capas.set_sync_stream_volume(1, _nivel_tension())
	bucle.capas = capas
	return capas

## El pasillo y su sala comparten ambiente. Sentarse añade el tema de esa mesa. «portada» es la
## pantalla de inicio.
func seleccionar_espacio(espacio: String, en_mesa := false) -> void:
	if _musica == null or _ambiente == null:
		return
	var jefe := espacio.trim_prefix("pasillo_")
	var tiene_tema := CampanaCasino.MESAS.has(jefe)
	var ambiente: AudioStream = AMBIENTE
	var musica: AudioStream = null
	var tension: AudioStream = null
	if tiene_tema:
		ambiente = load(RUTA_AMBIENTES + "pasillo_%s.wav" % jefe)
		if en_mesa:
			musica = _pista("mesa_" + jefe)
			if musica != null:
				tension = _pista("mesa_%s_tension" % jefe)
			else:
				musica = load(RUTA_AMBIENTES + "mesa_%s.wav" % jefe)
	_cambiar_bucle(_ambiente, ambiente)
	_cambiar_bucle(_musica, musica if musica != null else _musica_de(espacio), tension)

func _cambiar_bucle(bucle: Bucle, origen: AudioStream, tension: AudioStream = null) -> void:
	if bucle.origen == origen:
		return
	if bucle.transicion != null:
		bucle.transicion.kill()
	if bucle.fundido_tension != null:
		bucle.fundido_tension.kill()
	# Si se cruza otra puerta durante el fundido, conserva la pista que se oye más.
	var anterior := bucle.vigente
	var entrante := bucle.saliente
	if entrante.playing and entrante.volume_db > anterior.volume_db:
		anterior = bucle.saliente
		entrante = bucle.vigente
	entrante.stop()
	entrante.stream = _montar(bucle, origen, tension)
	entrante.volume_db = SILENCIO_DB
	entrante.pitch_scale = 1.0 # El emisor pudo quedar con el matiz de otra mesa.
	entrante.play()
	bucle.vigente = entrante
	bucle.saliente = anterior
	bucle.origen = origen
	var ganancia_anterior := db_to_linear(anterior.volume_db)
	bucle.transicion = create_tween()
	bucle.transicion.tween_method(_mezclar.bind(entrante, anterior, ganancia_anterior), 0.0, 1.0, FUNDIDO)
	bucle.transicion.tween_callback(_soltar.bind(anterior))

func _mezclar(progreso: float, entrante: AudioStreamPlayer, anterior: AudioStreamPlayer, ganancia_anterior: float) -> void:
	var angulo := progreso * PI / 2.0
	entrante.volume_db = linear_to_db(maxf(0.001, sin(angulo)))
	anterior.volume_db = linear_to_db(maxf(0.001, ganancia_anterior * cos(angulo)))

func _soltar(emisor: AudioStreamPlayer) -> void:
	emisor.stop()
	emisor.stream = null

func reproducir(id: StringName, tono := 0.0) -> void:
	var emisor: AudioStreamPlayer = _emisores.get(id)
	if emisor == null:
		return
	if _voces.has(id):
		var turno: int = _turno_voz[id]
		emisor = _voces[id][turno]
		_turno_voz[id] = (turno + 1) % VOCES_TONO
		if emisor.playing:
			emisor.stop()
	var tono_defecto := 1.0
	if id in [&"paso", &"naipe"]:
		tono_defecto = _azar.randf_range(0.91, 1.09)
	elif id in [&"campana", &"compra", &"interfaz", &"sello"]:
		tono_defecto = _azar.randf_range(0.96, 1.04)
	elif id == &"mascara":
		tono_defecto = _azar.randf_range(0.84, 0.94)
	elif id == &"patron":
		tono_defecto = _azar.randf_range(1.06, 1.18)
	emisor.pitch_scale = tono if tono > 0.0 else tono_defecto
	emisor.play()

## El cursor y el foco son fuentes alternativas para el mismo sonido de navegación.
func vincular_boton(boton: BaseButton, confirmar := true) -> void:
	boton.mouse_entered.connect(func() -> void:
		if not boton.disabled and DispositivoEntrada.tipo == DispositivoEntrada.Tipo.RATON:
			reproducir(&"foco_menu")
	)
	boton.focus_entered.connect(func() -> void:
		if not boton.disabled and DispositivoEntrada.tipo != DispositivoEntrada.Tipo.RATON:
			reproducir(&"foco_menu")
	)
	if confirmar:
		boton.pressed.connect(func() -> void: reproducir(&"interfaz"))

func atenuar_para_dialogo(activo: bool) -> void:
	if _musica == null or _dialogo_activo == activo:
		return
	_dialogo_activo = activo
	if _fundido_dialogo != null:
		_fundido_dialogo.kill()
	_fundido_dialogo = create_tween()
	_fundido_dialogo.tween_method(_mezcla_dialogo, _atenuacion, 1.0 if activo else 0.0, 0.24)

func marcar_musica_guion(marca: String) -> void:
	if marca == _musica_guion:
		return
	_musica_guion = marca
	_mezcla_dialogo(_atenuacion)

## Responde a la última campanada o al riesgo alto. Una mesa con dos pistas abre su capa de
## tensión; las que solo tienen una conservan el matiz de tono.
func ajustar_tension(ultima_campanada: bool, riesgo_alto := false) -> void:
	if _tension_ultima == ultima_campanada and _tension_riesgo == riesgo_alto:
		return
	_tension_ultima = ultima_campanada
	_tension_riesgo = riesgo_alto
	var con_capas := _musica != null and _musica.capas != null
	if con_capas:
		_fundir_tension(_musica)
	if _musica != null and is_instance_valid(_musica.vigente):
		_musica.vigente.pitch_scale = 1.0 if con_capas else (1.03 if ultima_campanada else (1.015 if riesgo_alto else 1.0))
	if _ambiente != null and is_instance_valid(_ambiente.vigente):
		_ambiente.vigente.pitch_scale = 0.96 if ultima_campanada and not con_capas else 1.0

func _nivel_tension() -> float:
	return 0.0 if _tension_ultima else (RIESGO_DB if _tension_riesgo else SILENCIO_DB)

## Funde en amplitud para que la capa entre y salga de forma gradual.
func _fundir_tension(bucle: Bucle) -> void:
	if bucle.fundido_tension != null:
		bucle.fundido_tension.kill()
	var capas := bucle.capas
	bucle.fundido_tension = create_tween()
	bucle.fundido_tension.tween_method(
		func(ganancia: float) -> void: capas.set_sync_stream_volume(1, linear_to_db(ganancia)),
		db_to_linear(capas.get_sync_stream_volume(1)), db_to_linear(_nivel_tension()), FUNDIDO_TENSION)

func _mezcla_dialogo(atenuacion: float) -> void:
	_atenuacion = atenuacion
	for canal: StringName in [&"Musica", &"Ambiente"]:
		_aplicar(canal, volumen(canal))

static func volumen(canal: StringName) -> int:
	return AjustesJuego.volumen(canal, NIVELES[canal])

static func master() -> int:
	return AjustesJuego.volumen(&"Master", 100)

static func silencio_total() -> bool:
	return AjustesJuego.volumen(&"SilencioTotal", 0) != 0

func cambiar_master(nivel: float) -> void:
	var entero := clampi(roundi(nivel), 0, 100)
	AjustesJuego.guardar_volumen(&"Master", entero)
	_aplicar_master(entero, silencio_total())

func establecer_silencio_total(mudo: bool) -> void:
	AjustesJuego.guardar_volumen(&"SilencioTotal", 1 if mudo else 0)
	_aplicar_master(master(), mudo)

func _aplicar_master(nivel: int, mudo: bool) -> void:
	var indice := AudioServer.get_bus_index(&"Master")
	if indice < 0:
		return
	AudioServer.set_bus_mute(indice, mudo or nivel == 0)
	var ganancia := nivel / 100.0
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(0.0001, ganancia * ganancia)))

func cambiar_volumen(canal: StringName, nivel: float) -> void:
	var entero := clampi(roundi(nivel), 0, 100)
	_aplicar(canal, entero)
	AjustesJuego.guardar_volumen(canal, entero)
	if canal == &"Interfaz":
		var ahora := Time.get_ticks_msec()
		if ahora - _ultimo_feedback_slider_ms >= DEBOUNCE_SLIDER_MS:
			_ultimo_feedback_slider_ms = ahora
			_reproducciones_slider += 1
			reproducir(&"interfaz")

func _aplicar(canal: StringName, nivel: int) -> void:
	var indice := AudioServer.get_bus_index(canal)
	if indice < 0:
		return
	var es_fondo := canal == &"Musica" or canal == &"Ambiente"
	AudioServer.set_bus_mute(indice, nivel == 0 or (es_fondo and _musica_guion == "silencio"))
	var ganancia := nivel / 100.0
	var atenuacion := 5.0 if canal == &"Musica" else (3.0 if canal == &"Ambiente" else 0.0)
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(0.0001, ganancia * ganancia)) - atenuacion * _atenuacion - (12.0 if es_fondo and _musica_guion == "atenuar" else 0.0))
