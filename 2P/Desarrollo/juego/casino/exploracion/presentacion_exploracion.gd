extends RefCounted
## Actualiza el plano, el objetivo y la pista desde la sala y la campaña vigentes.

const Indicador := preload("res://casino/interfaz/indicador_objetivo.gd")
const Minimapa := preload("res://casino/interfaz/minimapa.gd")
const SalaExplorable := preload("res://casino/exploracion/sala_explorable.gd")
const Transiciones := preload("res://casino/interfaz/transiciones_exploracion.gd")
const Orientacion := preload("res://casino/exploracion/orientacion_casino.gd")
const Libro := preload("res://casino/interfaz/libro.gd")

var indicador_objetivo: Indicador
var minimapa: Minimapa
var pista: Label
var pantallas: PilaPantallas
var visitante: CharacterBody2D
var exploracion: SalaExplorable
var mundo: Node2D
var transiciones: Transiciones
var _pista_es_salida := false
var _marca_ruta: Label

func presentar(sala: String, campana: CampanaCasino) -> void:
	var ruta := Orientacion.ruta(sala, campana)
	var mostrar_ruta := not pantallas.alguna()
	indicador_objetivo.presentar(campana.objetivo(), mostrar_ruta, str(ruta.get("texto", "")))
	_marcar_ruta(ruta if mostrar_ruta else {})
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

func _marcar_ruta(ruta: Dictionary) -> void:
	if _marca_ruta == null:
		_marca_ruta = Libro.rotulo("◆", 27, Libro.ORO)
		_marca_ruta.name = "MarcaObjetivo"
		_marca_ruta.z_index = 2
		_marca_ruta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marca_ruta.add_theme_constant_override("outline_size", 7)
		_marca_ruta.add_theme_color_override("font_outline_color", Color("15231e"))
		mundo.add_child(_marca_ruta)
	if not ruta.is_empty():
		for punto: Dictionary in exploracion.puntos:
			if punto.tipo == ruta.tipo and punto.destino == ruta.get("destino", "") and visitante.position.distance_to(punto.pos) > 90.0:
				_marca_ruta.position = punto.pos - Vector2(11, 44)
				_marca_ruta.show()
				return
	_marca_ruta.hide()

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
