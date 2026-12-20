extends Node
## Respuesta visual al resolver una mano (I3-01) y aviso del cambio de umbral (I3-03).
## Solo recorre textos que el controlador ya calculó y siempre termina en ellos. Nunca altera la vista.

const DURACION_CUENTA := 0.45
const Piezas := preload("res://mesa/piezas_mesa.gd")

var tween: Tween
var _aviso_umbral: Tween
var _textos_finales: Dictionary = {}
var _lectura: Label
var _puntos: Label
var _umbral: Label
## Boleto de la mesa: su borde se ilumina al sumar el aporte (I4-05). Opcional.
var boleto: CanvasItem
## Servicio de audio opcional para los tics de conteo y liquidación (I13).
var audio: AudioCasino
var _flotantes: Array[Label] = []
var _ultimo_tic := -1

func _init(lectura: Label, puntos: Label, umbral: Label) -> void:
	_lectura = lectura
	_puntos = puntos
	_umbral = umbral

## La cuenta sube desde cero hasta el aporte; las cartas saltan con Punto exacto o tiemblan con Quiebra.
func celebrar(vista: VistaPublicaMesa, cartas: Array, puntos_previos: int) -> void:
	var mano := vista.ultima_mano
	if mano == null:
		return
	_textos_finales = {_lectura: _lectura.text, _puntos: _puntos.text}
	_lectura.pivot_offset = _lectura.size * 0.5
	_puntos.pivot_offset = _puntos.size * 0.5
	_ultimo_tic = -1
	tween = create_tween()
	if mano.quiebra:
		for carta in cartas:
			carta.sacudir(0.8)
		tween.tween_property(_lectura, "modulate", Color(1.0, 0.62, 0.55), 0.08)
		tween.tween_property(_lectura, "modulate", Color.WHITE, 0.4)
		tween.tween_callback(detener)
		return
	var aporte: int = mano.puntos
	var meta: int = vista.meta
	var pasos_audio := clampi(aporte / 15, 1, 4) if aporte > 0 else 0
	var cuenta := func(valor: float) -> void:
		_lectura.text = "+%s puntos" % roundi(valor)
		_puntos.text = "%s / %s" % [puntos_previos + roundi(valor), meta]
		if audio != null and pasos_audio > 0 and aporte > 0:
			var paso := int(floor((valor / float(aporte)) * float(pasos_audio)))
			if paso > _ultimo_tic and paso < pasos_audio:
				_ultimo_tic = paso
				audio.reproducir(&"conteo", 0.92 + paso * 0.08)
	cuenta.call(0.0)
	tween.tween_method(cuenta, 0.0, float(aporte), DURACION_CUENTA).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if audio != null and aporte > 0:
			audio.reproducir(&"liquidar")
		if not mano.patrones.is_empty():
			_lanzar_flotante(_resumen_patrones(mano))
	)
	tween.tween_property(_lectura, "scale", Vector2.ONE * 1.12, 0.07)
	tween.parallel().tween_property(_puntos, "scale", Vector2.ONE * 1.09, 0.07)
	if boleto != null and aporte > 0:
		tween.parallel().tween_property(boleto, "modulate", Color(1.32, 1.22, 0.94), 0.09)
	tween.tween_property(_lectura, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_puntos, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if boleto != null and aporte > 0:
		tween.parallel().tween_property(boleto, "modulate", Color.WHITE, 0.24)
	tween.tween_callback(detener)
	if mano.patrones.has("Punto exacto"):
		for i in range(cartas.size()):
			cartas[i].celebrar(DURACION_CUENTA * 0.45 + minf(i * 0.04, 0.2), 16.0, 1.06)
	elif not mano.patrones.is_empty():
		var participantes := {}
		for patron in mano.patrones:
			for indice in mano.indices_del_patron(patron):
				participantes[indice] = true
		for i in range(cartas.size()):
			if participantes.has(i):
				cartas[i].celebrar(DURACION_CUENTA * 0.45 + minf(i * 0.04, 0.2), 10.0, 1.035)

func _resumen_patrones(mano: VistaPublicaMesa.Resultado) -> String:
	var partes := PackedStringArray(["%d × %d" % [mano.total, mano.multiplicador]])
	for nombre in mano.patrones:
		var etiqueta := "EXACTO" if nombre == "Punto exacto" else str(nombre).to_upper()
		partes.append("%s +%s" % [etiqueta, int(mano.bonos.get(nombre, 0))])
	return " · ".join(partes)

func _lanzar_flotante(texto: String) -> void:
	if texto.is_empty() or _lectura == null or _lectura.get_parent() == null:
		return
	var padre := _lectura.get_parent()
	var nota := Piezas.etiqueta(padre, texto, Rect2(_lectura.position + Vector2(0, -18), Vector2(520, 26)), 15, Color("f6d680"))
	nota.theme_type_variation = &"BoldLabel"
	nota.z_index = 12
	nota.add_theme_color_override("font_shadow_color", Color("081810"))
	nota.add_theme_constant_override("shadow_offset_x", 1)
	nota.add_theme_constant_override("shadow_offset_y", 2)
	_flotantes.append(nota)
	var vuelo := nota.create_tween().set_parallel(true)
	vuelo.tween_property(nota, "position:y", nota.position.y - 22.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	vuelo.tween_property(nota, "modulate:a", 0.0, 0.28).set_delay(0.37)
	vuelo.chain().tween_callback(func() -> void:
		_flotantes.erase(nota)
		if is_instance_valid(nota):
			nota.queue_free()
	)

## Interrumpe la cuenta y deja los textos finales exactos.
func detener() -> void:
	if tween != null and tween.is_valid():
		tween.kill()
	tween = null
	for etiqueta in _textos_finales:
		etiqueta.text = _textos_finales[etiqueta]
	_textos_finales.clear()
	_lectura.scale = Vector2.ONE
	_lectura.modulate = Color.WHITE
	_puntos.scale = Vector2.ONE
	if boleto != null:
		boleto.modulate = Color.WHITE
	for nota in _flotantes:
		if is_instance_valid(nota):
			nota.queue_free()
	_flotantes.clear()

## El número del umbral late en oro al cambiar; la placa explica el cambio con texto.
func avisar_cambio_umbral(reducido: bool) -> void:
	detener_aviso()
	if reducido: return
	_umbral.pivot_offset = _umbral.size * 0.5
	_umbral.scale = Vector2.ONE * 1.3
	_umbral.modulate = Color(1.25, 1.12, 0.8)
	_aviso_umbral = create_tween().set_parallel(true)
	_aviso_umbral.tween_property(_umbral, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_aviso_umbral.tween_property(_umbral, "modulate", Color.WHITE, 0.9)

func detener_aviso() -> void:
	if _aviso_umbral != null and _aviso_umbral.is_valid(): _aviso_umbral.kill()
	_umbral.scale = Vector2.ONE
	_umbral.modulate = Color.WHITE
