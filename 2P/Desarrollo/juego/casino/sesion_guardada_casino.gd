extends RefCounted
## Traduce entre la campaña, la posición de exploración y la ranura de guardado.

class Sesion:
	var campana: CampanaCasino
	var sala: String
	var posicion: Variant

static func guardar(campana: CampanaCasino, sala: String, posicion: Vector2) -> void:
	if not campana.recibida or campana.derrota or not campana.activa.is_empty():
		return
	PartidaGuardada.guardar({
		"campana": campana.a_datos(), "sala": sala,
		"posicion": [posicion.x, posicion.y],
	})

static func cargar() -> Sesion:
	var datos := PartidaGuardada.cargar()
	if datos.is_empty():
		return null
	var sesion := Sesion.new()
	sesion.campana = CampanaCasino.desde_datos(datos.campana)
	var sala_guardada := str(datos.get("sala", ""))
	sesion.sala = sala_guardada
	if not CampanaCasino.NOMBRES.has(sala_guardada) or not sesion.campana.puerta_abierta(sala_guardada):
		sesion.sala = "vestibulo"
	var posicion: Variant = datos.get("posicion")
	if sesion.sala == sala_guardada and posicion is Array and posicion.size() == 2:
		if (posicion[0] is float or posicion[0] is int) and (posicion[1] is float or posicion[1] is int):
			var punto := Vector2(float(posicion[0]), float(posicion[1]))
			if PlanoSalas.limites(sesion.sala).has_point(punto):
				sesion.posicion = punto
	return sesion
