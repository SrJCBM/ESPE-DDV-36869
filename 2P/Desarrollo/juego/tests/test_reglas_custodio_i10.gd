extends GutTest
## I10-09: ventana de reglas al sentarse por primera vez ante el Custodio, antes de la primera
## mano. «Entendido» devuelve el foco a «Iniciar mano»; no vuelve a aparecer en el intento.

const RUTA_PARTIDA := "user://partida_prueba_reglas_i10.json"
var _ruta_partida := ""
var _ruta_ajustes := ""
var _tipo := DispositivoEntrada.Tipo.TECLADO

func before_each() -> void:
	_ruta_partida = PartidaGuardada.ruta
	_ruta_ajustes = AjustesJuego.ruta
	PartidaGuardada.ruta = RUTA_PARTIDA
	AjustesJuego.ruta = "user://ajustes_prueba_reglas_i10.cfg"
	PartidaGuardada.borrar()
	AjustesJuego.borrar()
	AjustesJuego.guardar_movimiento_reducido(true)
	_tipo = DispositivoEntrada.tipo

func after_each() -> void:
	DispositivoEntrada.tipo = _tipo
	PartidaGuardada.borrar()
	PartidaGuardada.ruta = _ruta_partida
	AjustesJuego.borrar()
	AjustesJuego.ruta = _ruta_ajustes
	await get_tree().process_frame

func _casino(casual := false):
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = false
	juego.campana.experiencia_casual = casual
	juego._entregar()
	return juego

func _sentarse(juego, sala := "custodio") -> MesaUI:
	juego.entrar(sala)
	juego._jugar()
	await get_tree().process_frame
	await get_tree().process_frame
	return juego.mesa

func _textos(nodo: Node) -> String:
	var textos := PackedStringArray()
	for etiqueta: Label in nodo.find_children("*", "Label", true, false):
		textos.append(etiqueta.text)
	return " | ".join(textos)

func test_aparece_al_sentarse_en_visual_novel_y_casual() -> void:
	for casual in [false, true]:
		AjustesJuego.reiniciar_consejos() # Cada modo, como un perfil nuevo.
		var juego = _casino(casual)
		var mesa := await _sentarse(juego)
		assert_true(mesa.modal.visible, "Casual=%s: la ventana aparece antes de la primera mano" % casual)
		var contenido := _textos(mesa.modal.contenido)
		assert_string_contains(contenido, "«Escucha antes de la primera mano, relojero.»")
		assert_string_contains(contenido, "Acumula 200 puntos antes de agotar las campanadas. Iniciar una mano cuesta una campanada.")
		assert_string_contains(contenido, "Pide otra carta o plántate para cerrar la mano y cobrar puntos. Si superas 17, esa mano vale cero.")
		for palo in ["Velas suben el multiplicador.", "Llaves te permiten cambiar una carta.", "Relojes suman uno menos.", "Máscaras revelan su valor al plantarte."]:
			assert_string_contains(contenido, palo)
		assert_string_contains(contenido, "Puedes consultar las reglas en Cómo jugar desde la mesa.")
		var entendido: Button = mesa.modal.contenido.find_child("boton_entendido", true, false)
		assert_true(entendido.has_focus(), "El foco empieza en Entendido")
		assert_false(mesa.boton_iniciar_pedir.focus_mode != Control.FOCUS_NONE, "La mesa no recibe el foco detrás")
		entendido.pressed.emit()
		assert_false(mesa.modal.visible)
		assert_true(mesa.boton_iniciar_pedir.has_focus(), "Entendido devuelve el foco a Iniciar mano")
		juego._quitar_mesa()

func test_cerrar_con_volver_tambien_devuelve_el_foco() -> void:
	var juego = _casino()
	var mesa := await _sentarse(juego)
	var volver := InputEventJoypadButton.new()
	volver.button_index = JOY_BUTTON_B
	volver.pressed = true
	mesa.get_viewport().push_input(volver)
	assert_false(mesa.modal.visible)
	assert_true(mesa.boton_iniciar_pedir.has_focus())

func test_no_interrumpe_las_manos_siguientes_ni_otro_asiento() -> void:
	var juego = _casino()
	var mesa := await _sentarse(juego)
	mesa.modal.contenido.find_child("boton_entendido", true, false).pressed.emit()
	mesa.boton_iniciar_pedir.pressed.emit()
	await get_tree().process_frame
	assert_false(mesa.modal.visible, "Iniciar la mano no reabre las reglas")
	mesa.controlador.procesar_comando(mesa.ComandoPlantarse.new())
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(mesa.modal.visible and _textos(mesa.modal.contenido).contains("Escucha antes"), "Ni al cerrar la mano")
	# Levantarse y volver a sentarse en el mismo intento: ya no aparece.
	juego._quitar_mesa()
	juego.campana.activa = ""
	mesa = await _sentarse(juego)
	assert_false(mesa.modal.visible, "Segundo asiento en el mismo intento, sin ventana")
	assert_true(mesa.boton_iniciar_pedir.has_focus())

func test_una_mano_ya_iniciada_no_se_interrumpe() -> void:
	var juego = _casino()
	juego.entrar("custodio")
	juego._jugar()
	juego.mesa.controlador.procesar_comando(juego.mesa.Iniciar.new())
	await get_tree().process_frame
	assert_false(juego.mesa.modal.visible, "Si la mano empezó antes de abrirse, la ventana no aparece")

func test_solo_el_custodio() -> void:
	var juego = _casino()
	juego.campana.superadas = 1
	var mesa := await _sentarse(juego, "recaudador")
	assert_false(mesa.modal.visible, "Las demás mesas no muestran la ventana")

func test_tras_perder_y_reintentar_no_vuelve_a_salir() -> void:
	var juego = _casino()
	var mesa := await _sentarse(juego)
	assert_true(mesa.modal.visible)
	mesa.modal.contenido.find_child("boton_entendido", true, false).pressed.emit()
	assert_true(AjustesJuego.reglas_custodio_vistas(), "La marca vive en el perfil")
	juego._levantarse(false, 0)
	juego._nuevo_intento()
	juego._entregar()
	assert_false(juego.campana.historia.has("reglas.custodio"), "La partida no guarda la marca")
	mesa = await _sentarse(juego)
	assert_false(mesa.modal.visible, "En el intento siguiente no reaparece")
	# Un casino nuevo con el mismo perfil (cerrar y abrir el juego) tampoco la muestra.
	var otro = _casino()
	mesa = await _sentarse(otro)
	assert_false(mesa.modal.visible)

func test_repetir_los_consejos_la_vuelve_a_mostrar() -> void:
	AjustesJuego.marcar_reglas_custodio()
	var juego = _casino()
	juego.menu.abrir("opciones")
	juego.menu.panel_opciones.repetir_consejos.pressed.emit()
	assert_false(AjustesJuego.reglas_custodio_vistas())
	juego.menu.cerrar()
	var mesa := await _sentarse(juego)
	assert_true(mesa.modal.visible, "Tras «Repetir los consejos» aparece de nuevo")
