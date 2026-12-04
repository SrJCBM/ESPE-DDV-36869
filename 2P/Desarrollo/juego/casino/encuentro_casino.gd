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

static func montar(mesa: MesaUI, casino: Control, exploracion: Control, audio: AudioCasino, sala: String) -> void:
	exploracion.hide()
	casino.add_child(mesa)
	mesa.activar_audio(audio)
	audio.seleccionar_espacio(sala, true)
	mesa.establecer_movimiento_reducido(AjustesJuego.movimiento_reducido())

static func retirar(mesa: MesaUI, exploracion: Control) -> void:
	mesa.get_parent().remove_child(mesa)
	mesa.queue_free()
	exploracion.show()

static func restaurar_foco(pantallas: PilaPantallas, mesa: MesaUI) -> void:
	var alternativas: Array[Control] = []
	if is_instance_valid(mesa):
		alternativas.assign([mesa.boton_iniciar_pedir, mesa.boton_plantarse, mesa.boton_ayuda])
	pantallas.restaurar_foco(&"pausa", alternativas)

static func captura_derrota(victoria: bool, puerto: Viewport) -> Image:
	if victoria or DisplayServer.get_name() == "headless":
		return null
	return puerto.get_texture().get_image()
