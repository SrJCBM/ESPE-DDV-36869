extends GutTest
## Pendientes que Julio decidió tras la auditoría de I8: N-5 (cerrar en los créditos no vuelve
## a guardar el viaje terminado), N-6 (velo NVL al 70 % con ilustración y al 80 % sin ella, con
## sombra extra si una ilustración clara no llega a 7:1) y el motivo al saltar el prólogo
## revivido (se conserva el anterior si no se elige otro).

const Dialogo := preload("res://casino/dialogos/dialogo_novela.gd")
const Libro := preload("res://casino/interfaz/libro.gd")

var _ruta_ajustes := ""
var _ruta_partida := ""

func before_all() -> void:
	_ruta_ajustes = AjustesJuego.ruta
	_ruta_partida = PartidaGuardada.ruta

func after_all() -> void:
	AjustesJuego.ruta = _ruta_ajustes
	PartidaGuardada.ruta = _ruta_partida

func before_each() -> void:
	AjustesJuego.ruta = "user://ajustes_test_pendientes_i8.cfg"
	AjustesJuego.borrar()
	PartidaGuardada.ruta = "user://partida_test_pendientes_i8.json"
	PartidaGuardada.borrar()

func after_each() -> void:
	AjustesJuego.borrar()
	PartidaGuardada.borrar()
	await get_tree().process_frame

func _casino(guardado := false):
	var juego = load("res://casino/casino.tscn").instantiate()
	juego.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	juego.size = Vector2(1440, 810)
	add_child_autofree(juego)
	juego.guardado_activo = guardado
	return juego

func _textos_menu(juego) -> PackedStringArray:
	var textos := PackedStringArray()
	for boton in juego.menu.botones:
		textos.append(boton.text)
	return textos

# --- N-5 ---

func test_cerrar_desde_los_creditos_deja_continuar_deshabilitado() -> void:
	var juego = _casino(true)
	juego._entregar()
	juego._cerrar()
	juego.entrar("dueno")
	juego.guardar()
	assert_true(PartidaGuardada.existe(), "Antes del final hay partida")
	juego.campana.superadas = 4
	juego.campana.historia["decision.m4"] = "propias"
	juego._mostrar_cierre("a")
	assert_false(PartidaGuardada.existe(), "El final borra la partida")
	juego._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_false(PartidaGuardada.existe(), "Cerrar en los créditos no la vuelve a escribir")
	juego.abrir_inicio()
	assert_false(juego.menu.hay_partida.call())
	assert_false(_textos_menu(juego).has("Continuar"), "Sin «Continuar» en el menú")
	assert_true(_textos_menu(juego).has("Entrar al casino"))

func test_volver_al_menu_tras_los_creditos_tampoco_deja_partida() -> void:
	var juego = _casino(true)
	juego._entregar()
	juego._cerrar()
	juego.campana.superadas = 4
	juego._mostrar_cierre("a")
	juego._volver_al_menu_tras_creditos()
	juego._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_false(PartidaGuardada.existe())
	assert_false(_textos_menu(juego).has("Continuar"))

func test_cerrar_antes_del_final_sigue_guardando() -> void:
	var juego = _casino(true)
	juego._entregar()
	juego._cerrar()
	juego.entrar("vestibulo")
	PartidaGuardada.borrar()
	juego.campana.saldo = 37
	juego._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_true(PartidaGuardada.existe(), "Cerrar a mitad del viaje guarda")
	var sesion = preload("res://casino/sesion_guardada_casino.gd").cargar()
	assert_eq(sesion.campana.saldo, 37)
	assert_eq(sesion.sala, "vestibulo")
	juego.abrir_inicio()
	assert_true(_textos_menu(juego).has("Continuar"))

# --- N-6 ---

func _nvl(juego, fondo: String) -> void:
	var conv := Conversacion.new()
	conv.resource_name = "prueba_velo_%s" % fondo
	conv.fondos = {"cg": {"ruta": "res://historia/ilustraciones/cg_farolero.webp"}}
	conv.intervenciones = {"a": {"modo": "nvl", "texto": "Narración.", "fondo": fondo}}
	conv.entradas = [{"ir": "a"}]
	juego.historia.abrir(conv, func(_c: String) -> bool: return true, true)

func test_velo_nvl_al_70_con_ilustracion_y_al_80_sin_ella() -> void:
	var juego = _casino()
	_nvl(juego, "cg")
	assert_true(juego.historia.fondo.visible)
	assert_almost_eq(juego.historia._sombra.color.a, 0.70, 0.001)
	juego.historia.cerrar()
	_nvl(juego, "")
	assert_false(juego.historia.fondo.visible)
	assert_almost_eq(juego.historia._sombra.color.a, 0.80, 0.001)

func test_todas_las_ilustraciones_llegan_a_7_a_1_con_el_texto() -> void:
	var dir := DirAccess.open("res://historia/ilustraciones")
	var revisadas := 0
	for archivo in dir.get_files():
		if not archivo.ends_with(".webp"):
			continue
		var textura: Texture2D = load("res://historia/ilustraciones/" + archivo)
		var visto := Dialogo.tono_claro(textura).lerp(Dialogo.COLOR_VELO, Dialogo.VELO_NVL_CG)
		visto = visto.lerp(Dialogo.COLOR_VELO, Dialogo.refuerzo_texto(textura))
		assert_gte(Dialogo.contraste(Libro.PAPEL, visto), Dialogo.CONTRASTE_NVL, archivo)
		revisadas += 1
	assert_gt(revisadas, 40)

func test_una_ilustracion_clara_oscurece_la_zona_del_texto() -> void:
	var imagen := Image.create_empty(160, 90, false, Image.FORMAT_RGB8)
	imagen.fill(Color.WHITE)
	var clara := ImageTexture.create_from_image(imagen)
	var refuerzo := Dialogo.refuerzo_texto(clara)
	assert_gt(refuerzo, 0.0, "El blanco velado al 70 % no llega a 7:1")
	var visto := Color.WHITE.lerp(Dialogo.COLOR_VELO, Dialogo.VELO_NVL_CG).lerp(Dialogo.COLOR_VELO, refuerzo)
	assert_gte(Dialogo.contraste(Libro.PAPEL, visto), Dialogo.CONTRASTE_NVL)
	var juego = _casino()
	var conv := Conversacion.new()
	conv.resource_name = "prueba_velo_claro"
	conv.fondos = {"blanco": {"textura": clara}}
	conv.intervenciones = {"a": {"modo": "nvl", "texto": "Narración.", "fondo": "blanco"}}
	conv.entradas = [{"ir": "a"}]
	juego.historia.abrir(conv, func(_c: String) -> bool: return true, true)
	assert_true(juego.historia.velo_texto.visible)
	assert_almost_eq(juego.historia.velo_texto.self_modulate.a, refuerzo, 0.001)

# --- Motivo del prólogo revivido ---

func _revivir(juego) -> void:
	juego._entregar()
	juego.entrar("custodio")
	assert_true(juego.campana.iniciar("custodio"))
	juego._levantarse(false, 0)
	var h = juego.historia
	for _paso in range(30):
		if not h.botones.is_empty(): break
		h.completar()
		h.avanzar()
	assert_eq(h.botones[0].text, "Revivir el camino")
	h.elegir(0)
	assert_true(juego.cinematica.activa)

func test_saltar_el_prologo_revivido_conserva_el_motivo_anterior() -> void:
	var juego = _casino()
	juego.campana.historia["motivo"] = "ignacio"
	_revivir(juego)
	assert_false(juego.campana.historia.has("motivo"), "Durante el prólogo se vuelve a elegir")
	juego.historia.saltar()
	await get_tree().process_frame
	assert_eq(juego.campana.historia.get("motivo"), "ignacio")

func test_elegir_un_motivo_nuevo_en_el_prologo_revivido_lo_usa() -> void:
	var juego = _casino()
	juego.campana.historia["motivo"] = "ignacio"
	_revivir(juego)
	juego.campana.historia["motivo"] = "deuda"
	juego.historia.saltar()
	await get_tree().process_frame
	assert_eq(juego.campana.historia.get("motivo"), "deuda")

func test_sin_motivo_previo_el_prologo_toma_taller() -> void:
	var juego = _casino()
	juego.iniciar_prologo()
	juego.historia.saltar()
	await get_tree().process_frame
	assert_eq(juego.campana.historia.get("motivo"), "taller")


func test_el_final_c_mantiene_silencio_hasta_salir_de_los_creditos() -> void:
	var juego = _casino()
	juego.reproducir_cinematica(GuionCasino.FINALES["c"], juego._tras_final_c)
	juego.campana.historia["final.c"] = "si"
	juego.historia.cerrar()
	assert_true(juego.libro.visible)
	assert_eq(juego.audio._musica_guion, "silencio")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Musica")))
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambiente")))
	juego.libro.primero.pressed.emit()
	assert_eq(juego.audio._musica_guion, "normal")
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Musica")))

func test_la_firma_dispara_el_sello_antes_de_terminar_la_animacion() -> void:
	var juego = _casino()
	var sello: AudioStreamPlayer = juego.audio._crear(&"Efectos", AudioCasino.SONIDOS[&"sello"])
	juego.audio._emisores[&"sello"] = sello
	juego.firma.abrir(false)
	watch_signals(juego.firma)
	juego.firma.firmar()
	assert_signal_not_emitted(juego.firma, "confirmada")
	juego.firma.boton_confirmar.pressed.emit()
	assert_true(juego.firma.visible)
	assert_signal_emitted(juego.firma, "confirmada")
	assert_signal_not_emitted(juego.firma, "firmada")
	assert_true(sello.playing, "El sello suena mientras la firma sigue en pantalla")

func test_movimiento_reducido_termina_una_firma_en_curso_una_sola_vez() -> void:
	var juego = _casino()
	juego.firma.abrir(false)
	juego.firma.nombre.text = "Lía"
	juego.firma.apellido.text = "Moretti"
	watch_signals(juego.firma)
	juego.firma.firmar()
	juego.firma.boton_confirmar.pressed.emit()
	assert_true(juego.firma.visible)
	juego._cambiar_movimiento(true)
	juego._cambiar_movimiento(true)
	assert_false(juego.firma.visible)
	assert_signal_emit_count(juego.firma, "confirmada", 1)
	assert_signal_emitted_with_parameters(juego.firma, "firmada", ["Lía", "Moretti"])
	assert_signal_emit_count(juego.firma, "firmada", 1)
