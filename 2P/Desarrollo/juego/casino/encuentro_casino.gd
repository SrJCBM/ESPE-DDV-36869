extends RefCounted
## Compone la escena de mesa y prepara el regreso a la exploración.

const EscenaMesa := preload("res://mesa/mesa.tscn")

static func crear(campana: CampanaCasino, al_salir: Callable) -> MesaUI:
	var mesa := EscenaMesa.instantiate() as MesaUI
	mesa.campana = campana
	mesa.comentarios = AjustesJuego.comentarios_crupieres()
	mesa.consejos = AjustesJuego.consejos()
	mesa.salir_de_mesa.connect(al_salir, CONNECT_ONE_SHOT)
	return mesa

static func captura_derrota(victoria: bool, puerto: Viewport) -> Image:
	if victoria or DisplayServer.get_name() == "headless":
		return null
	return puerto.get_texture().get_image()
