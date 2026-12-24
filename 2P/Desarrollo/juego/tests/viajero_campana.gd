extends RefCounted
## Recorre la campaña como una persona: cruza puertas, pulsa respuestas, compra en la vitrina y
## elige recompensas. Nunca escribe en la campaña. Solo da por ganadas las mesas, con el premio
## mínimo: si se puede ganar una mano lo miden las simulaciones de balance.

const LIMITE := 3000
const VUELTAS_POR_RESPUESTA := 3
## Respuestas que cambian el rumbo: solo se pulsan si la ruta las quiere.
const RUMBO := ["tomar_asiento", "abrir_vitrina", "ver_recuerdo", "historia:final.c", "historia:final.d"]

var juego
## Solicitudes que la ruta elige en cuanto una respuesta las ofrece.
var quiere: Array[String] = []
var compras: Array[String] = []
## Vacío mientras el viaje avanza; si se atasca, explica dónde y por qué.
var problema := ""
var traza: Array[String] = []
var _vueltas := {}
var _conversacion: Conversacion

func _init(partida, deseos: Array[String]) -> void:
	juego = partida
	quiere = deseos

## Desde la pantalla de inicio: modo de lectura, firma y prólogo.
func empezar(casual: bool) -> void:
	juego.guardado_activo = true
	juego.abrir_inicio()
	juego.menu.experiencia_casual = casual
	juego.menu.entrar.emit()
	juego.firma._terminar("Klein", "Moretti")
	await atender()

func llego_al_cierre() -> bool:
	return juego.libro.visible and juego.libro.lista.has_node("SelloFinal")

## Usa un punto de la sala, si está a la vista, y atiende todo lo que abra.
func usar(tipo: String, destino := "") -> void:
	if not problema.is_empty():
		return
	for punto: Dictionary in juego.exploracion.puntos:
		if punto.tipo == tipo and (destino.is_empty() or punto.destino == destino):
			juego.interactuar(punto)
			await atender()
			return
	_atascar("no hay «%s %s»" % [tipo, destino])

func ir(destino: String) -> void:
	while problema.is_empty() and juego.sala != destino:
		var antes: String = juego.sala
		await usar("puerta", _siguiente_sala(destino))
		if juego.sala == antes:
			_atascar("la puerta hacia «%s» no se abre" % destino)

func _siguiente_sala(destino: String) -> String:
	var sala: String = juego.sala
	if sala == "entrada":
		return "vestibulo"
	if sala == "vestibulo" and destino == "entrada":
		return "entrada"
	if not PlanoGaleria.es_pasillo(sala):
		return PlanoGaleria.PADRE[sala]
	var pasillos: Array = PlanoGaleria.PASILLOS.keys()
	var meta: String = destino if PlanoGaleria.es_pasillo(destino) else PlanoGaleria.PADRE[destino]
	if sala == meta:
		return destino
	return pasillos[pasillos.find(sala) + (1 if pasillos.find(meta) > pasillos.find(sala) else -1)]

## Resuelve lo que haya abierto, de arriba abajo, hasta recuperar el control o llegar a un cierre.
func atender() -> void:
	for _paso in LIMITE:
		if not problema.is_empty() or llego_al_cierre():
			return
		if juego.cinematica.activa and juego.historia.visible:
			_responder(juego.historia)
		elif juego.cinematica.activa:
			await _fotograma()
		elif is_instance_valid(juego.mesa):
			await _fotograma()
			traza.append("gana a " + juego.sala)
			juego.mesa.salir_de_mesa.emit(true, 0)
		elif juego.recompensa.visible:
			juego.recompensa.cartas[0].pressed.emit()
			juego.recompensa.boton_confirmar.pressed.emit()
		elif juego.vitrina.visible:
			_comprar()
		elif juego.libro.visible:
			_pulsar_libro()
		elif juego.dialogo.visible:
			_responder(juego.dialogo)
		else:
			# Algunas escenas se abren en diferido.
			await _fotograma()
			await _fotograma()
			if not _algo_abierto():
				return
	_atascar("la escena no termina")

func _algo_abierto() -> bool:
	return juego.cinematica.activa or is_instance_valid(juego.mesa) or juego.recompensa.visible \
		or juego.vitrina.visible or juego.libro.visible or juego.dialogo.visible

func _responder(dialogo) -> void:
	if dialogo.conversacion != _conversacion:
		_conversacion = dialogo.conversacion
		_vueltas.clear()
	dialogo.completar()
	if dialogo.botones.is_empty():
		dialogo.avanzar()
		return
	var indice := _elegir(dialogo)
	if indice < 0:
		var ofrecidas: Array = dialogo._opciones.map(func(o: Dictionary) -> String: return str(o.texto))
		_atascar("ninguna respuesta sirve en «%s»: %s" % [dialogo.actual, ofrecidas])
		return
	var solicitud := str(dialogo._opciones[indice].get("solicitud", ""))
	if not solicitud.is_empty():
		traza.append(solicitud)
	dialogo.botones[indice].pressed.emit()

## Primero lo que busca la ruta; después, lo que aún no ha preguntado; al final, despedirse.
func _elegir(dialogo) -> int:
	var opciones: Array = dialogo._opciones
	for i in opciones.size():
		if str(opciones[i].get("solicitud", "")) in quiere:
			return i
	var mejor := -1
	var despedida := -1
	for i in opciones.size():
		var solicitud := str(opciones[i].get("solicitud", ""))
		if solicitud in RUMBO or solicitud.begins_with("decision:") or solicitud.begins_with("objeto_inicial:"):
			continue
		if str(opciones[i].get("ir", "")).is_empty():
			despedida = i
		elif _veces(dialogo, i) < VUELTAS_POR_RESPUESTA and (mejor < 0 or _veces(dialogo, i) < _veces(dialogo, mejor)):
			mejor = i
	if mejor < 0:
		return despedida
	_vueltas[_clave(dialogo, mejor)] = _veces(dialogo, mejor) + 1
	return mejor

func _clave(dialogo, indice: int) -> String:
	return "%s|%s" % [dialogo.actual, dialogo._opciones[indice].texto]

func _veces(dialogo, indice: int) -> int:
	return _vueltas.get(_clave(dialogo, indice), 0)

func _comprar() -> void:
	var vitrina = juego.vitrina
	for id in compras:
		for ficha in vitrina.fichas:
			if ficha.id == id:
				ficha.pressed.emit()
		if vitrina.selector.visible:
			vitrina.selector.botones[0].pressed.emit()
		if not vitrina.detalle.boton_comprar.visible:
			_atascar("no puede comprar «%s» con %s fichas: %s" % [id, juego.campana.saldo, vitrina.detalle.aviso.text])
			return
		vitrina.detalle.boton_comprar.pressed.emit()
		traza.append("compra " + id)
	compras.clear()
	quiere.erase("abrir_vitrina")
	vitrina.cerrar()

func _pulsar_libro() -> void:
	for boton: Button in juego.libro.lista.find_children("*", "Button", true, false):
		if boton.text.contains("Escuchar al Dueño"):
			boton.pressed.emit()
			return
	juego.libro.primero.pressed.emit()

func _fotograma() -> void:
	await juego.get_tree().process_frame

func _atascar(motivo: String) -> void:
	if problema.is_empty():
		problema = "En «%s»: %s.\nRecorrido: %s" % [juego.sala, motivo, " > ".join(traza)]
