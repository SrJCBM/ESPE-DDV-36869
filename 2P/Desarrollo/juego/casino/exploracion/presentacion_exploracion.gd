extends RefCounted
## Actualiza el plano, el objetivo y la pista desde la sala y la campaña vigentes.

const Indicador := preload("res://casino/interfaz/indicador_objetivo.gd")
const Minimapa := preload("res://casino/interfaz/minimapa.gd")
const SalaExplorable := preload("res://casino/exploracion/sala_explorable.gd")
const Transiciones := preload("res://casino/interfaz/transiciones_exploracion.gd")

var indicador_objetivo: Indicador
var minimapa: Minimapa
var pista: Label
var pantallas: PilaPantallas
var visitante: CharacterBody2D
var exploracion: SalaExplorable
var mundo: Node2D
var transiciones: Transiciones
var _pista_es_salida := false

func presentar(sala: String, campana: CampanaCasino) -> void:
	indicador_objetivo.presentar(campana.objetivo(), not pantallas.alguna())
	var libre := not pantallas.alguna([&"mapa", &"velo", &"baraja"])
	minimapa.visible = libre
	if not libre:
		transiciones.mostrar_pista(false, AjustesJuego.movimiento_reducido())
		return
	minimapa.presentar(sala, visitante.position, exploracion.puntos, campana)
	if minimapa.ampliado:
		transiciones.mostrar_pista(false, AjustesJuego.movimiento_reducido())
		return
	var elegido: Dictionary = exploracion.cercano(visitante.position)
	var texto := texto_pista(elegido, campana)
	var mostrar := not texto.is_empty() and not pantallas.alguna([&"dialogo", &"menu", &"mesa", &"cinematica"])
	exploracion.marcar(elegido if mostrar else {})
	if mostrar:
		pista.text = texto
		pista.size = pista.get_minimum_size() + Vector2(10, 4)
		var punto := mundo.position + Vector2(elegido.pos)
		pista.position = Vector2(clampf(punto.x - pista.size.x * 0.5, 80, 1360 - pista.size.x),
			clampf(punto.y - 76, 76, 728))
	var es_salida: bool = mostrar and elegido.tipo == "casa"
	# La marca fija y el aviso se relevan en el mismo fotograma, también al alejarse.
	transiciones.mostrar_pista(mostrar, AjustesJuego.movimiento_reducido() or es_salida or _pista_es_salida)
	_pista_es_salida = es_salida

## La indicación de la puerta se limita al control; el requisito se lee al interactuar.
static func texto_pista(elegido: Dictionary, campana: CampanaCasino) -> String:
	if elegido.is_empty():
		return ""
	if elegido.tipo == "puerta":
		var cerrada: bool = (elegido.destino == "entrada" and campana.recibida) or not campana.puerta_abierta(elegido.destino)
		return Acciones.aviso("Examinar la puerta" if cerrada else "Entrar", Acciones.INTERACTUAR)
	if elegido.tipo == "visitante":
		var tobias: bool = elegido.destino == "tobias" and campana.cumple("historia:tobias.estado=cobrado")
		var benavides: bool = elegido.destino == "benavides" and campana.cumple("historia:benavides.estado=cedio_su_año")
		if campana.superadas >= 3 or tobias or benavides:
			return Acciones.aviso("Examinar la figura", Acciones.INTERACTUAR)
	return Acciones.aviso(elegido.accion, Acciones.INTERACTUAR)
