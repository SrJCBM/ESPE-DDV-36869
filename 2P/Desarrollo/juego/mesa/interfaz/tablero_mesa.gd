extends RefCounted
## Construye el tablero y presenta los datos públicos del marcador y de la mano.

const Piezas = preload("res://mesa/piezas_mesa.gd")
const Lectura = preload("res://mesa/lectura_mesa.gd")
const PlacaRegla = preload("res://mesa/placa_regla.gd")
const FranjaPatrones := preload("res://mesa/interfaz/franja_patrones.gd")
const ManoMesa := preload("res://mesa/interfaz/mano_mesa.gd")
const ModalMesa := preload("res://mesa/interfaz/modal_mesa.gd")
const HudCampana := preload("res://casino/interfaz/hud/hud_campana.gd")
const DialCampanadas := preload("res://mesa/interfaz/dial_campanadas.gd")
const BocadilloCrupier := preload("res://mesa/interfaz/bocadillo_crupier.gd")
const C := preload("res://mesa/interfaz/composicion_mesa.gd")
const ORO := Piezas.ORO
const MARFIL := Piezas.MARFIL
const MUTED := Piezas.MUTED
const TINTA := Piezas.TINTA
const BASE := Vector2(1440, 810)
const LUGAR_BOCADILLO := Vector2(34, 48)
const FONDOS_SALA := {
	"custodio": "res://casino/arte/custodio.webp",
	"recaudador": "res://casino/arte/recaudador.webp",
	"coleccionista": "res://casino/arte/coleccionista.webp",
	"dueno": "res://casino/arte/dueno.webp",
}
const TAPETES := {
	"custodio": "res://mesa/arte/tapete_custodio_i6.webp",
	"recaudador": "res://mesa/arte/tapete_recaudador.webp",
	"coleccionista": "res://mesa/arte/tapete_coleccionista.webp",
	"dueno": "res://mesa/arte/tapete_dueno.webp",
}

var lienzo: Control
var boton_reiniciar: Button
var boton_ayuda: Button
var boton_demostracion: Button
var boton_lente: Button
var boton_objetos: Button
## Si se lleva al menos una Lente; la explicación del total posible la nombra.
var _con_lente := false
var hud: HudCampana
var bocadillo: Control
var subtitulo: Label
var titulo_estado: Label
var cercano: Label
var tapete: TextureRect
var aura_tapete: Panel
var _estilo_aura: StyleBoxFlat
var _ambiente_actual := "neutro"
var _tween_ambiente: Tween
var _tween_entrada: Tween
var _estilo_avance: StyleBoxFlat
var umbral: Label
var nota_umbral: Label
var dial: DialCampanadas
var contador: Label
var presupuesto: Label
var boleto: TextureRect
var _meta: Label
var puntos: Label
var _progreso: ProgressBar
var boton_desglose: Button
var modal: ModalMesa
var mano: ManoMesa
var franja_fondo: Panel
var franja_patrones: FranjaPatrones
var boton_patrones: Button
var lectura_titulo: Label
var lectura: Label
var explicacion: Label
var mensaje: Label
var boton_iniciar_pedir: Button
var boton_plantarse: Button
var _mazo: Label
var placa_regla: PlacaRegla
var regla_texto: Label
var _transicion_progreso: Tween

func construir(raiz: Control, campana: CampanaCasino, acciones: Dictionary[StringName, Callable]) -> void:
	var fondo := ColorRect.new()
	fondo.color = Color("0b2119")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fondo)
	if campana != null and FONDOS_SALA.has(campana.activa):
		var textura_sala := load(FONDOS_SALA[campana.activa]) as Texture2D
		if textura_sala != null:
			var fondo_sala := TextureRect.new()
			fondo_sala.name = "FondoSala"
			fondo_sala.texture = textura_sala
			fondo_sala.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fondo_sala.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			fondo_sala.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			fondo_sala.modulate = Color(0.42, 0.50, 0.45, 0.22)
			fondo_sala.mouse_filter = Control.MOUSE_FILTER_IGNORE
			raiz.add_child(fondo_sala)
	lienzo = Control.new()
	lienzo.name = "LienzoMesa"
	lienzo.size = BASE
	raiz.add_child(lienzo)
	Piezas.imagen(lienzo, "res://mesa/arte/marco-casino.svg", Rect2(24, 24, 1391, 761))
	# El título del juego queda solo en el menú de inicio; la esquina nombra la mesa.
	subtitulo = Piezas.etiqueta(lienzo, "MESA I  /  EL PRIMER SELLO", Rect2(44, 41, 480, 22), 13, MUTED)
	boton_reiniciar = Piezas.boton_texto(lienzo, "boton_reiniciar", Acciones.rotulo("REINICIAR", Acciones.REINICIAR), Rect2(1025, 32, 158, 38), acciones[&"solicitar_reinicio"])
	boton_ayuda = Piezas.boton_texto(lienzo, "boton_ayuda", "CÓMO JUGAR", Rect2(1200, 32, 195, 38), acciones[&"mostrar_ayuda"])
	_estilo_acceso(boton_ayuda, preload("res://mesa/arte/icono-guia.svg"))
	boton_demostracion = Piezas.boton_texto(lienzo, "boton_demostracion", "DEMOSTRACIÓN GUIADA", Rect2(531, 66, 245, 30), acciones[&"solicitar_demostracion"])
	boton_demostracion.tooltip_text = "Cargar una secuencia preparada para aprender las reglas. Reinicia el intento."
	var retrato := "res://recursos/arte/custodio-grabado.png"
	var nombre := "El Custodio"
	if campana != null:
		nombre = CampanaCasino.NOMBRES[campana.activa]
		if campana.activa != "custodio": retrato = "res://casino/arte/personaje_%s.webp" % campana.activa
		boton_demostracion.hide()
		boton_reiniciar.hide()
		boton_objetos = Piezas.boton_texto(lienzo, "bolsa_campana", "OBJETOS", Rect2(1025, 32, 158, 38), acciones[&"ver_objetos"])
		_estilo_acceso(boton_objetos, preload("res://mesa/arte/icono-bolsa.svg"))
		subtitulo.hide()
		hud = HudCampana.new()
		hud.position = Vector2(560, 30)
		hud.size = Vector2(440, 40)
		lienzo.add_child(hud)
	Piezas.imagen(lienzo, retrato, Rect2(22, 124, 356, 534), true)
	_construir_regla()
	bocadillo = BocadilloCrupier.new()
	bocadillo.position = LUGAR_BOCADILLO
	lienzo.add_child(bocadillo)
	Piezas.etiqueta(lienzo, nombre, C.NOMBRE, 46, MARFIL, true)
	titulo_estado = Piezas.etiqueta(lienzo, "", C.ESTADO, 16, ORO)
	cercano = Piezas.etiqueta(lienzo, "", C.CERCANO, 16, MARFIL)
	cercano.name = "PatronCercano"
	cercano.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var id_tapete := campana.activa if campana != null else "custodio"
	tapete = Piezas.imagen(lienzo, TAPETES.get(id_tapete, TAPETES.custodio), C.TAPETE)
	tapete.name = "Tapete"
	aura_tapete = Panel.new()
	aura_tapete.name = "AuraTapete"
	aura_tapete.position = C.TAPETE.position
	aura_tapete.size = C.TAPETE.size
	aura_tapete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estilo_aura = StyleBoxFlat.new()
	_estilo_aura.bg_color = Color(0, 0, 0, 0)
	_estilo_aura.border_color = Color(ORO, 0.0)
	_estilo_aura.set_border_width_all(3)
	_estilo_aura.set_corner_radius_all(8)
	aura_tapete.add_theme_stylebox_override("panel", _estilo_aura)
	lienzo.add_child(aura_tapete)
	umbral = Piezas.etiqueta(lienzo, "", Rect2(32, 660, 115, 112), 88, ORO, true)
	Piezas.etiqueta(lienzo, "UMBRAL", Rect2(155, 671, 215, 28), 18, ORO)
	nota_umbral = Piezas.etiqueta(lienzo, "", Rect2(155, 703, 215, 29), 20, MUTED)
	dial = DialCampanadas.new(C.DIAL.size.x)
	dial.position = C.DIAL.position
	lienzo.add_child(dial)
	contador = dial.cifra
	presupuesto = dial.presupuesto
	var rotulo_dial := Piezas.etiqueta(lienzo, "CAMPANADAS", C.ETIQUETA_DIAL, 17, ORO)
	rotulo_dial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Boleto compacto alrededor de «acumulado / meta» y su barra.
	boleto = Piezas.imagen(lienzo, "res://mesa/arte/boleto.svg", C.BOLETO)
	boleto.name = "Boleto"
	Piezas.etiqueta(lienzo, "ACUMULADO / META", C.BOLETO_TITULO, 12, TINTA)
	_meta = Piezas.etiqueta(lienzo, "", C.BOLETO_TITULO, 12, TINTA)
	_meta.hide()
	puntos = Piezas.etiqueta(lienzo, "", C.BOLETO_PUNTOS, 38, TINTA, true)
	_progreso = ProgressBar.new()
	_progreso.position = C.BOLETO_BARRA.position
	_progreso.show_percentage = false
	_progreso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pista := StyleBoxFlat.new()
	pista.bg_color = Color("9b8965")
	pista.set_corner_radius_all(4)
	_progreso.add_theme_stylebox_override("background", pista)
	var avance := StyleBoxFlat.new()
	avance.bg_color = Color("b07929")
	avance.border_color = Color("f7cf75")
	avance.border_width_top = 2
	avance.set_corner_radius_all(4)
	_estilo_avance = avance
	_progreso.add_theme_stylebox_override("fill", avance)
	lienzo.add_child(_progreso)
	_progreso.size = C.BOLETO_BARRA.size
	boton_desglose = Piezas.boton_texto(lienzo, "boton_desglose", "▤   VER DESGLOSE", C.DESGLOSE, acciones[&"mostrar_desglose"], 16)
	Piezas.estilo_modal(boton_desglose)
	Piezas.relieve(boton_desglose)
	boton_desglose.hide()
	modal = ModalMesa.new()
	mano = ManoMesa.new()
	mano.configurar(func() -> bool: return modal.visible)
	mano.carta_creada.connect(modal.suspender_si_abierto)
	lienzo.add_child(mano)
	mano.colocar(C.MANO, C.ALTO_CARTA)
	franja_fondo = Panel.new()
	franja_fondo.name = "FranjaPatrones"
	franja_fondo.position = C.FRANJA.position
	franja_fondo.size = C.FRANJA.size
	franja_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var oscuro := StyleBoxFlat.new()
	oscuro.bg_color = Color(0.02, 0.07, 0.05, 0.72)
	oscuro.set_corner_radius_all(4)
	franja_fondo.add_theme_stylebox_override("panel", oscuro)
	lienzo.add_child(franja_fondo)
	franja_fondo.hide()
	franja_patrones = FranjaPatrones.new()
	lienzo.add_child(franja_patrones)
	franja_patrones.boton_creado.connect(modal.suspender_si_abierto)
	# T lleva el foco a los patrones y lo devuelve a la acción; no hay botón que los abra.
	boton_patrones = Piezas.boton_texto(lienzo, "boton_patrones", Acciones.rotulo("PATRONES", Acciones.PATRONES), Rect2(990, 610, 150, 34), acciones[&"alternar_patrones"])
	boton_patrones.hide()
	lectura_titulo = Piezas.etiqueta(lienzo, "SIGUIENTE PASO", C.LECTURA_TITULO, 12, MUTED)
	lectura_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lectura = Piezas.etiqueta(lienzo, "—", C.LECTURA, 36, MARFIL, true)
	explicacion = Piezas.etiqueta(lienzo, "", C.EXPLICACION, 16, MUTED)
	explicacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje = Piezas.etiqueta(lienzo, "", C.DETALLE, 16, MUTED)
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Acciones apiladas a la derecha, bajo el boleto: solo la acción, su atajo y un coste real.
	boton_iniciar_pedir = Piezas.boton_accion(lienzo, "boton_iniciar_pedir", C.PEDIR, true, acciones[&"iniciar_o_pedir"], Acciones.tecla(Acciones.PEDIR))
	boton_plantarse = Piezas.boton_accion(lienzo, "boton_plantarse", C.PLANTARSE, false, acciones[&"plantarse"], Acciones.tecla(Acciones.PLANTARSE))
	if campana != null:
		boton_lente = Piezas.boton_texto(lienzo, "boton_lente", "LENTE DE HUMO", C.LENTE, acciones[&"usar_lente"], 15)
		_estilo_acceso(boton_lente, icono_lente())
		boton_lente.focus_neighbor_top = boton_lente.get_path_to(boton_plantarse)
	Piezas.texto_accion(boton_plantarse, "PLANTARSE", "")
	DispositivoEntrada.cambiado.connect(_actualizar_atajos)
	_actualizar_atajos()
	_mazo = Piezas.etiqueta(lienzo, "", Rect2(40, 780, 350, 24), 12, MUTED)
	_mazo.name = "Mazo"

func _estilo_acceso(boton: Button, icono: Texture2D) -> void:
	Piezas.estilo_modal(boton)
	Piezas.relieve(boton)
	boton.icon = icono
	boton.add_theme_constant_override("h_separation", 9)

func _actualizar_atajos() -> void:
	Piezas.atajo_accion(boton_iniciar_pedir, Acciones.atajo_visible(Acciones.PEDIR))
	Piezas.atajo_accion(boton_plantarse, Acciones.atajo_visible(Acciones.PLANTARSE))
	# I9-05e: los accesos con texto siguen al dispositivo y a la reasignación del mando.
	boton_patrones.text = Acciones.rotulo("PATRONES", Acciones.PATRONES)
	if is_instance_valid(boton_reiniciar):
		boton_reiniciar.text = Acciones.rotulo("REINICIAR", Acciones.REINICIAR)

func configurar_franja(puede_resaltar: Callable) -> void:
	franja_patrones.configurar(mano.fila, puede_resaltar)
	franja_patrones.position = C.PATRONES.position
	franja_patrones.size = C.PATRONES.size

func presentar_marcador(vista: VistaPublicaMesa, reducido: bool) -> void:
	var fase: String = vista.fase
	if _transicion_progreso != null and _transicion_progreso.is_valid():
		_transicion_progreso.kill()
	_progreso.max_value = float(vista.meta)
	var destino := float(vista.puntos)
	if reducido or destino == 0:
		_progreso.value = destino
	else:
		_transicion_progreso = lienzo.create_tween()
		_transicion_progreso.tween_property(_progreso, "value", destino, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _estilo_avance != null:
		var fraccion := destino / maxf(1.0, float(vista.meta))
		_estilo_avance.bg_color = Color("e0b34c") if fraccion >= 1.0 else (Color("cb9337") if fraccion >= 0.85 else Color("b07929"))
	var texto_presupuesto := "ÚLTIMA MANO" if fase == "decision" and int(vista.campanadas) == 0 else "DE %s" % vista.presupuesto
	dial.presentar(int(vista.campanadas), int(vista.presupuesto), int(vista.numero_mano), texto_presupuesto, reducido)
	_meta.text = str(vista.meta)
	puntos.text = "%s / %s" % [vista.puntos, vista.meta]
	umbral.text = str(vista.umbral)
	_mazo.text = "MAZO %s  ·  DESCARTE %s" % [vista.mazo, vista.descarte]
	subtitulo.text = "MESA I  /  EL PRIMER SELLO" + ("  ·  DEMOSTRACIÓN" if vista.modo_demostracion else "")

func presentar_acciones(vista: VistaPublicaMesa, campana: CampanaCasino, reducido: bool) -> void:
	var acciones := vista.acciones
	var fase: String = vista.fase
	var terminada: bool = vista.terminado
	boton_iniciar_pedir.disabled = not bool(acciones.iniciar or acciones.pedir)
	boton_plantarse.disabled = not bool(acciones.plantarse)
	_con_lente = campana != null and campana.lentes > 0
	if campana != null:
		hud.presentar(campana, reducido)
		boton_lente.text = "LENTE DE HUMO (%s)" % campana.lentes
		boton_lente.visible = campana.lentes > 0
		boton_lente.disabled = fase != "decision" or int(vista.intervalo.ocultas) == 0
		boton_plantarse.focus_neighbor_bottom = boton_plantarse.get_path_to(boton_lente) if boton_lente.visible and not boton_lente.disabled else NodePath()
	boton_reiniciar.disabled = not bool(acciones.reiniciar)
	Piezas.texto_accion(boton_iniciar_pedir, "PEDIR" if fase == "decision" else "INICIAR MANO", ("−1 ficha" if vista.comision else "") if fase == "decision" else "−1 campanada")
	boton_plantarse.visible = fase == "decision"
	for boton in [boton_iniciar_pedir, boton_plantarse]:
		boton.modulate.a = 0.78 if boton.disabled else 1.0
	titulo_estado.text = "VICTORIA · EL PRIMER SELLO ES TUYO" if vista.victoria else ("DERROTA · FIN DEL INTENTO" if terminada else ("MANO %s" % vista.numero_mano if fase == "decision" else ""))
	if campana != null and vista.victoria: titulo_estado.text = "VICTORIA · MESA SUPERADA"
	var color_estado := Color("f6d680") if vista.victoria else (Color("f29a8e") if terminada else ORO)
	titulo_estado.add_theme_color_override("font_color", color_estado)

func fijar_progreso(acumulado: int) -> void:
	if _transicion_progreso != null and _transicion_progreso.is_valid():
		_transicion_progreso.kill()
	_progreso.value = float(acumulado)

func presentar_regla(vista: VistaPublicaMesa) -> void:
	var regla: Dictionary = Lectura.regla(vista)
	placa_regla.mostrar(str(regla.texto))
	nota_umbral.text = regla.nota

func presentar_lectura(vista: VistaPublicaMesa, cartas: Array, hay_resultado: bool) -> void:
	var intervalo := vista.intervalo
	boton_desglose.visible = hay_resultado
	lectura.position = C.LECTURA.position
	lectura.size = C.LECTURA.size
	lectura_titulo.visible = not cartas.is_empty() and not boton_desglose.visible
	lectura.visible = not cartas.is_empty()
	explicacion.position = C.EXPLICACION.position
	explicacion.size = C.EXPLICACION.size
	explicacion.tooltip_text = ""
	if boton_desglose.visible:
		var resultado: Dictionary = Lectura.resultado(vista)
		lectura.position = C.RESULTADO.position
		lectura.size = C.RESULTADO.size
		lectura.text = resultado.formula
		lectura.add_theme_font_size_override("font_size", 34)
		var es_quiebra := vista.ultima_mano != null and bool(vista.ultima_mano.quiebra)
		lectura.add_theme_color_override("font_color", Color("f49c90") if es_quiebra else Color("f6df9d"))
		explicacion.position = C.RESULTADO_DETALLE.position
		explicacion.size = C.RESULTADO_DETALLE.size
		explicacion.text = resultado.detalle
		explicacion.tooltip_text = resultado.completo
		explicacion.add_theme_color_override("font_color", Color("e9b9b0") if es_quiebra else MARFIL)
	else:
		lectura.add_theme_color_override("font_color", MARFIL)
		explicacion.add_theme_color_override("font_color", MUTED)
		lectura_titulo.text = "TOTAL POSIBLE" if intervalo.ocultas > 0 else ("SUMA EFECTIVA" if not cartas.is_empty() else "SIGUIENTE PASO")
		# Intervalo y umbral juntos: se comparan sin buscar el umbral en otra esquina.
		if not cartas.is_empty(): lectura_titulo.text += "\nUMBRAL %s" % vista.umbral
		lectura.text = "%s–%s" % [intervalo.minimo, intervalo.maximo] if intervalo.ocultas > 0 else (str(intervalo.conocido) if not cartas.is_empty() else "—")
		lectura.add_theme_font_size_override("font_size", 36)
		explicacion.text = ""
		if intervalo.ocultas > 0:
			explicacion.text = explicar_mascaras(int(intervalo.conocido), int(intervalo.ocultas), _con_lente)
		elif vista.mesa == "custodio" and vista.fase == "preparado" and cartas.is_empty():
			explicacion.position.x = C.LECTURA_TITULO.position.x
			explicacion.size.x = C.EXPLICACION.end.x - explicacion.position.x
			explicacion.text = "Cada mano cuesta una campanada. Acércate a %s sin pasarte.\nSuma %s puntos entre manos para ganar el sello." % [vista.umbral, vista.meta]
		elif vista.mesa == "custodio" and vista.fase == "decision":
			explicacion.text = "Pedir: otra carta. Plantarse: cierra la mano y cobra puntos si no te pasas."
	explicacion.visible = not explicacion.text.is_empty()

## I7-11: de dónde sale el total posible y cómo se descubre. Cada Máscara oculta suma de 1 a 10.
static func explicar_mascaras(conocido: int, ocultas: int, con_lente: bool) -> String:
	var suma := "%s + Máscara (1–10)" % conocido if ocultas == 1 else "%s + %s Máscaras (%s–%s)" % [conocido, ocultas, ocultas, 10 * ocultas]
	var revela := ""
	if con_lente:
		revela = "Lente o plantarte la revela" if ocultas == 1 else "Lente o plantarte las revela"
	else:
		revela = "se revela al plantarte" if ocultas == 1 else "se revelan al plantarte"
	return suma + "\n" + revela

func _construir_regla() -> void:
	placa_regla = PlacaRegla.new()
	lienzo.add_child(placa_regla)
	regla_texto = placa_regla.texto

## Transición de entrada al sentarse a la mesa (I13), respetando movimiento reducido.
func animar_entrada(reducido: bool) -> void:
	if _tween_entrada != null and _tween_entrada.is_valid():
		_tween_entrada.kill()
	if reducido or not is_instance_valid(lienzo):
		if is_instance_valid(lienzo):
			lienzo.modulate.a = 1.0
		return
	lienzo.modulate.a = 0.0
	_tween_entrada = lienzo.create_tween()
	_tween_entrada.tween_property(lienzo, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## Ambiente visual reactivo del tapete según tensión o resultado de la mano (I13).
func actualizar_ambiente(vista: VistaPublicaMesa, reducido: bool) -> void:
	if _estilo_aura == null or not is_instance_valid(aura_tapete):
		return
	var estado := "neutro"
	if vista.victoria:
		estado = "victoria"
	elif vista.terminado:
		estado = "derrota"
	elif vista.fase != "decision" and vista.ultima_mano != null and vista.ultima_mano.quiebra:
		estado = "quiebra"
	elif vista.fase == "decision":
		var margen := int(vista.umbral) - int(vista.intervalo.minimo)
		if margen < 0 or int(vista.campanadas) <= 1:
			estado = "tension"
	_ambiente_actual = estado
	var borde_objetivo := Color(ORO, 0.0)
	var fondo_objetivo := Color(0, 0, 0, 0.0)
	match estado:
		"victoria":
			borde_objetivo = Color("f6d680", 0.72)
			fondo_objetivo = Color(0.95, 0.80, 0.35, 0.06)
		"derrota", "quiebra":
			borde_objetivo = Color("d96b5e", 0.65)
			fondo_objetivo = Color(0.75, 0.22, 0.18, 0.07)
		"tension":
			borde_objetivo = Color("e39d52", 0.45)
			fondo_objetivo = Color(0.78, 0.42, 0.14, 0.04)
	if _tween_ambiente != null and _tween_ambiente.is_valid():
		_tween_ambiente.kill()
	if reducido or not aura_tapete.is_inside_tree():
		_estilo_aura.border_color = borde_objetivo
		_estilo_aura.bg_color = fondo_objetivo
		return
	_tween_ambiente = aura_tapete.create_tween().set_parallel(true)
	_tween_ambiente.tween_property(_estilo_aura, "border_color", borde_objetivo, 0.28).set_trans(Tween.TRANS_SINE)
	_tween_ambiente.tween_property(_estilo_aura, "bg_color", fondo_objetivo, 0.28).set_trans(Tween.TRANS_SINE)

## Vincula el audio de foco/confirmación a los botones principales de la mesa (I13).
func vincular_audio(servicio: AudioCasino) -> void:
	if servicio == null:
		return
	for boton in [boton_ayuda, boton_desglose, boton_reiniciar, boton_demostracion, boton_objetos]:
		if is_instance_valid(boton):
			servicio.vincular_boton(boton, true)
	for boton in [boton_iniciar_pedir, boton_plantarse, boton_lente]:
		if is_instance_valid(boton):
			servicio.vincular_boton(boton, false)

static var _glifo_lente: ImageTexture

## Lente de mano de 24 px: aro y mango en latón sobre fondo transparente.
static func icono_lente() -> ImageTexture:
	if _glifo_lente != null:
		return _glifo_lente
	var imagen := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	var centro := Vector2(9.5, 9.5)
	var mango_a := Vector2(15.0, 15.0)
	var mango_b := Vector2(21.5, 21.5)
	for y in range(24):
		for x in range(24):
			var p := Vector2(x + 0.5, y + 0.5)
			var aro := absf(p.distance_to(centro) - 6.5)
			var t := clampf((p - mango_a).dot(mango_b - mango_a) / mango_a.distance_squared_to(mango_b), 0.0, 1.0)
			var mango := p.distance_to(mango_a.lerp(mango_b, t))
			var alfa := maxf(clampf(1.8 - aro, 0.0, 1.0), clampf(2.4 - mango, 0.0, 1.0))
			if p.distance_to(centro) < 5.5:
				alfa = maxf(alfa, 0.18)
			if alfa > 0.0:
				imagen.set_pixel(x, y, Color(Piezas.ORO, alfa))
	_glifo_lente = ImageTexture.create_from_image(imagen)
	return _glifo_lente
