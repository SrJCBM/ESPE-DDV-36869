extends Control
## Modos de portada. No se enlazan a una campaña ni escriben en su guardado.
signal volver
const Libro := preload("res://casino/interfaz/libro.gd")
const Sesion := preload("res://duelo/sesion.gd")
const Ronda := preload("res://duelo/ronda.gd")
const Carta := preload("res://cartas/carta.tscn")
var audio: AudioCasino
var sesion: Sesion
var practica: ControladorMesa
var paso := 0
var ip: LineEdit
var _cuerpo := Control.new()
var _confirmando := false
var _ultimo := -1
var _practica_completa := false
var _partida_iniciada := false
var _partida_finalizada := false
var _fila := HBoxContainer.new()

const Escenario := preload("res://duelo/escenario.gd")
const LeccionAvanzada := preload("res://duelo/leccion_avanzada.gd")
var escenario := Escenario.new()
var leccion_avanzada := false

func preparar(modo: String, sonidos: AudioCasino) -> void:
	audio = sonidos
	custom_minimum_size = Vector2(1200,650)
	add_child(escenario)
	add_child(_cuerpo)
	_cuerpo.position = escenario.position
	_cuerpo.size = escenario.size
	add_child(_fila)
	_fila.size = Vector2(820,290)
	_fila.position = Vector2(410 if modo == "practica" else 190,153)
	_fila.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila.add_theme_constant_override("separation", 14)
	if modo == "practica":
		RegistroPiloto.practica("apertura")
		practica = ControladorMesa.new()
		add_child(practica)
		_ensayar(0)
	else:
		RegistroPiloto.lan("apertura")
		_sala()

func _limpiar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()

func _letra(texto: String, rect: Rect2, puntos: int, color := Libro.PAPEL, serif := false, izquierda := false) -> Label:
	var l := Libro.rotulo("", puntos, color, serif)
	l.position = rect.position
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if izquierda else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = rect.size
	_cuerpo.add_child(l)
	l.text = texto
	l.size = rect.size
	return l

func _accion(texto: String, accion: Callable, rect: Rect2, principal := false, tinta := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_override("font",Libro.SANS)
	b.add_theme_font_size_override("font_size",22)
	for tipo in ["normal","hover","pressed","focus"]:
		var papel: bool = principal or tipo == "hover" or tipo == "pressed"
		var fondo := Escenario.VINO if tinta else Color("e8d1a0")
		var borde := Color("491a12") if tinta else Escenario.ORO
		var estilo := Libro.caja(fondo if papel else Color("0b1b18"), borde)
		estilo.set_corner_radius_all(1)
		estilo.set_border_width_all(1)
		estilo.border_width_bottom = 4 if tipo != "pressed" else 1
		if tipo == "focus":
			estilo.bg_color = Color.TRANSPARENT
			estilo.set_expand_margin_all(5)
			estilo.set_border_width_all(2)
			estilo.border_color = Escenario.TINTA if tinta else Libro.PAPEL
		b.add_theme_stylebox_override(tipo,estilo)
		var claro: bool = tinta or not papel
		if tipo == "focus": claro = tinta or not principal
		b.add_theme_color_override("font_color" if tipo == "normal" else "font_"+tipo+"_color", Libro.PAPEL if claro else Escenario.TINTA)
	b.pressed.connect(accion)
	if audio: audio.vincular_boton(b)
	_cuerpo.add_child(b)
	return b

func _volver(texto: String, accion: Callable) -> Button:
	var b := _accion(texto, accion, Rect2(32,28,198,46))
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b

func _pareja(opciones: Array, centro: int, y: int, tinta := false) -> void:
	var ancho := 268
	var x := centro - (ancho * opciones.size() + 24 * (opciones.size()-1)) / 2
	for i in opciones.size():
		var b := _accion(opciones[i][0],opciones[i][1],Rect2(x + i*(ancho+24),y,ancho,60),i == 0,tinta)
		if i == 0: b.grab_focus()

func _titulo_sala(titulo: String) -> void:
	_limpiar(_cuerpo)
	_plantilla_sala(titulo)
	_letra("Diez manos por persona. Si pasas de 17, pierdes la mano. Gana quien más sume.", Rect2(140,181,1160,65),Tipografia.lectura(19))

func _plantilla_sala(titulo: String) -> void:
	_letra("C O R V E R A     /     R E D   L O C A L", Rect2(320,28,800,38),17,Escenario.ORO)
	_letra(titulo,Rect2(180,60,1080,102),76,Libro.PAPEL,true)


func _mostrar_cartas(cartas: Array) -> void:
	var anteriores := _fila.get_child_count()
	_limpiar(_fila)
	var ancho := minf(184, (820.0 + 14) / maxi(1, cartas.size()) - 14)
	for datos: Dictionary in cartas:
		var carta = Carta.instantiate()
		carta.custom_minimum_size = Vector2(ancho, minf(274, ancho * 1.52))
		carta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		carta.focus_mode = Control.FOCUS_NONE
		carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fila.add_child(carta)
		carta.establecer_movimiento_reducido(AjustesJuego.movimiento_reducido())
		carta.presentar(datos)
		if _fila.get_child_count() > anteriores:
			carta.animar_entrada()
	if audio and cartas.size() > anteriores:
		audio.reproducir(&"naipe")

func _ensayar(destino: int) -> void:
	if destino == 3 and not _practica_completa:
		_practica_completa = true
		RegistroPiloto.practica("finalizacion")
	elif destino == 1 and paso == 3:
		RegistroPiloto.practica("repeticion")
	leccion_avanzada = false
	paso = destino
	# Reconstrucción determinista para poder deshacer sin alterar la campaña.
	practica.reiniciar(13)
	practica.partida.mazo.clear()
	for n in [5, 7, 4, 3]:
		practica.partida.mazo.append(FabricaCartas.crear_carta(Palos.VELAS, n))
	practica.procesar_comando(IniciarMano.new())
	if paso >= 1:
		practica.procesar_comando(PedirCarta.new())
	if paso == 2:
		practica.procesar_comando(PedirCarta.new())
	if paso >= 2:
		practica.procesar_comando(Plantarse.new())
		if audio:
			audio.reproducir(&"quiebra" if paso == 2 else &"sello")
	var v := Ronda.mano_publica(practica)
	_limpiar(_cuerpo)
	escenario.cambiar("practica",paso)
	_mostrar_cartas(v.cartas)
	_letra("M E S A   D E   P R Á C T I C A",Rect2(554,20,685,40),17,Escenario.ORO)
	_letra("La lección del Custodio",Rect2(515,51,762,92),62,Libro.PAPEL,true)
	_letra("17",Rect2(1240,52,108,60),52,Libro.PAPEL,true)
	_letra("UMBRAL",Rect2(1240,106,108,28),16,Escenario.ORO)
	var lineas := [
		"«Una campanada por mano.\nSumas 12. Aún caben cinco.\nPide otra carta.»",
		"«A un punto del límite.\n¿Cobras o tientas a la Casa\nuna vez más?»",
		"«La Casa gana esta mano.\nPor una vez, te dejaré\nvolver atrás.»",
		"«Has sabido parar. Reúne\n200 puntos en diez manos\ny mi sello será tuyo.»"]
	_letra("EL CUSTODIO",Rect2(80,565,395,37),19,Escenario.VINO,false,true)
	_letra(lineas[paso],Rect2(80,600,401,137),Tipografia.lectura(18),Escenario.TINTA,false,true)
	var cuentas := ["5 + 7 = 12","12 + 4 = 16","19    /    Quiebra","16 × %d = %d puntos" % [practica.obtener_vista().ultima_mano.get("multiplicador",0),v.puntos]]
	var pistas := ["Ensayo sin coste para tu partida.", "Si pasas de 17, esta mano vale cero.", "16 + 3 supera el umbral. Sumas cero.", "Base 1   +   Velas 3   +   Al filo 2   +   Racha 2"]
	_letra(cuentas[paso],Rect2(542,590,788,66),46,Color("ffa781") if paso==2 else Libro.PAPEL,true)
	_letra(pistas[paso],Rect2(535,655,800,41),Tipografia.lectura(18),Libro.ORO)
	var elecciones := [
		[["Pedir carta",_ensayar.bind(1)]],
		[["Plantarse",_ensayar.bind(3)],["Pedir otra",_ensayar.bind(2)]],
		[["Deshacer",_ensayar.bind(1)]],
		[["Terminar",volver.emit],["Segunda lección",_iniciar_leccion_avanzada],["Probar otra",_ensayar.bind(1)]]]
	_botones_practica(elecciones[paso],936,711)
	_volver("‹  Salir de la práctica",volver.emit)

func _botones_practica(opciones: Array, centro: int, y: int) -> void:
	var ancho := 248 if opciones.size() >= 3 else 268
	var separacion := 16 if opciones.size() >= 3 else 24
	var x := centro - (ancho * opciones.size() + separacion * (opciones.size() - 1)) / 2
	for i in opciones.size():
		var b := _accion(opciones[i][0], opciones[i][1], Rect2(x + i * (ancho + separacion), y, ancho, 60), i == 0, false)
		var tecla: StringName = {"Pedir carta": Acciones.PEDIR, "Pedir otra": Acciones.PEDIR,
			"Pedir": Acciones.PEDIR, "Plantarse": Acciones.PLANTARSE, "Devolver": Acciones.DEVOLVER_LLAVE,
			"Devolver Llave": Acciones.DEVOLVER_LLAVE, "Cambiar Llave": Acciones.DEVOLVER_LLAVE}.get(b.text, &"")
		if tecla != &"":
			b.set_meta("atajo_practica", tecla)
			b.text = Acciones.rotulo(b.text, tecla)
		var fuente := b.get_theme_font("font")
		var puntos := Tipografia.lectura(22)
		while puntos > 17 and fuente.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, puntos).x > ancho - 34:
			puntos -= 1
		b.add_theme_font_size_override("font_size", puntos)
		if i == 0:
			b.grab_focus()

func _ejercicio_llave(accion: String) -> void:
	if accion == "llaves":
		practica.reiniciar(14)
		practica.partida.mazo.clear()
		for pieza in [[Palos.LLAVES, 10], [Palos.VELAS, 8], [Palos.VELAS, 9]]:
			practica.partida.mazo.append(FabricaCartas.crear_carta(pieza[0], pieza[1]))
		practica.procesar_comando(IniciarMano.new())
	else:
		if accion == "devolver":
			LeccionAvanzada.actuar(practica, "llave")
		LeccionAvanzada.actuar(practica, "plantarse")
	var mano := Ronda.mano_publica(practica)
	var inicio := accion == "llaves"
	var devuelta := accion == "devolver"
	var frase := "«Pasaste de 17. Cambia la Llave por otra carta sin gastar campanadas.»"
	if not inicio:
		frase = "«La Llave volvió al fondo. La siguiente carta era un nueve. Esta vez salió bien.»" if devuelta else "«Conservaste la Llave y cerraste con 18. Prueba a devolverla antes de plantarte.»"
	_pintar_ejercicio({"cartas":mano.cartas, "cara":1 if inicio else (3 if devuelta else 2),
		"dialogo":frase, "cuenta":"10 + 8 = 18" if inicio else "%d  ·  %d puntos" % [mano.minimo, mano.ultimo],
		"pista":"Un cambio por mano. No eliges la carta que llega.", "quiebra":not devuelta,
		"botones":[["Devolver Llave","devolver"],["Plantarse","conservar"]] if inicio else [["El recibo","oferta"],["Repetir","llaves"]]}, "La segunda oportunidad")

func _ejercicio_compra(accion: String) -> void:
	var bonus := CampanaCasino.FICHAS_CUSTODIO
	var precio: int = CampanaCasino.TIENDA.buscar("eliminar").precio
	var saldo := precio - 1
	var oferta := accion == "oferta"
	var carta := accion == "carta"
	var retiro := accion == "retirar"
	var opciones := [["Añadir carta","carta"], ["Cobrar +%d" % bonus,"cobrar"]]
	var frase := "«Te ofrezco una Vela o %d fichas. Retirar una carta en el Gabinete cuesta %d. ¿Qué te conviene?»" % [bonus, precio]
	if not oferta:
		opciones = [["Otra elección","oferta"],["Mano libre","libre"]]
		if carta:
			frase = "«Otra Vela favorece las combinaciones de su palo. Todavía te falta una ficha para retirar una carta.»"
		else:
			saldo += bonus
			if retiro:
				saldo -= precio
				frase = "«La Restauradora retiró la Vela. Ahora hay una carta menos en el mazo. Es un ensayo, tu partida sigue intacta.»"
			else:
				frase = "«Ahora puedes retirar una carta. También puedes guardar las fichas y jugar una mano libre.»"
				opciones.push_front(["Retirar −%d" % precio,"retirar"])
	var ejemplo := [{"palo":Palos.VELAS, "valor":4,"valor_efectivo":4,"oculta":false}]
	_pintar_ejercicio({"cartas":[] if retiro else ejemplo, "cara":3 if not oferta else 1,
		"dialogo":frase, "cuenta":"Saldo de ensayo   ·   %d fichas" % saldo,
		"pista":"Baraja de ejemplo   ·   %d cartas" % (25 if carta else (23 if retiro else 24)), "quiebra":false,
		"botones":opciones}, "La cuenta del Gabinete")

func _mano_libre(accion: String) -> void:
	if accion == "libre":
		practica.reiniciar()
		practica.procesar_comando(IniciarMano.new())
	else:
		LeccionAvanzada.actuar(practica, accion.trim_prefix("libre_"))
	var mano := Ronda.mano_publica(practica)
	var vista := practica.obtener_vista()
	var fin: bool = vista.fase != "decision"
	var opciones := [["Plantarse","libre_plantarse"]]
	if mano.pedir: opciones.push_front(["Pedir","libre_pedir"])
	if not vista.llaves_disponibles.is_empty(): opciones.append(["Devolver","libre_llave"])
	var suma := str(mano.minimo) if mano.minimo == mano.maximo else "%d a %d" % [mano.minimo, mano.maximo]
	_pintar_ejercicio({"cartas":mano.cartas, "cara":1 if not fin else (2 if mano.ultimo == 0 else 3),
		"dialogo":"«Esta vez tú decides.»" if not fin else "«¿Qué harías si te repartiera otra mano?»",
		"cuenta": suma if not fin else "%s  ·  %d puntos" % [suma, mano.ultimo], "pista":"Ensayo sin coste en tu campaña.",
		"quiebra":fin and mano.ultimo == 0, "botones":[["Otra mano","libre"],["Terminar","terminar"]] if fin else opciones}, "Una mano a solas")

func _iniciar_leccion_avanzada() -> void:
	leccion_avanzada = true
	LeccionAvanzada.preparar(practica)
	if audio:
		audio.reproducir(&"campana")
	_pintar_leccion_avanzada()

func _actuar_leccion_avanzada(accion: String) -> void:
	if accion == "repetir":
		RegistroPiloto.practica("repeticion")
	if accion == "terminar":
		volver.emit()
		return
	if accion in ["llaves", "devolver", "conservar"]:
		_ejercicio_llave(accion)
		return
	if accion in ["oferta", "cobrar", "carta", "retirar"]:
		_ejercicio_compra(accion)
		return
	if accion.begins_with("libre"):
		_mano_libre(accion)
		return
	var sonido := LeccionAvanzada.actuar(practica, accion)
	if audio and sonido != &"":
		audio.reproducir(sonido)
	_pintar_leccion_avanzada()

func _pintar_leccion_avanzada() -> void:
	var datos := LeccionAvanzada.presentacion(practica)
	if datos.resuelta:
		datos.botones = [["Las Llaves", "llaves"], ["Repetir", "repetir"], ["Terminar", "terminar"]]
	_pintar_ejercicio(datos, "Relojes y Máscaras")

func _pintar_ejercicio(datos: Dictionary, titulo: String) -> void:
	_limpiar(_cuerpo)
	escenario.cambiar("practica", int(datos.cara))
	_mostrar_cartas(datos.cartas)
	if datos.cartas.is_empty():
		_letra("Vela retirada", Rect2(540, 288, 790, 100), 52, Libro.ORO, true)
	_letra("M E S A   D E   P R Á C T I C A   ·   O P C I O N A L",Rect2(534,20,705,40),17,Escenario.ORO)
	_letra(titulo,Rect2(515,51,762,92),52,Libro.PAPEL,true)
	_letra("17",Rect2(1240,52,108,60),52,Libro.PAPEL,true)
	_letra("UMBRAL",Rect2(1240,106,108,28),16,Escenario.ORO)
	_letra("EL CUSTODIO",Rect2(80,565,395,37),19,Escenario.VINO,false,true)
	_letra(str(datos.dialogo),Rect2(80,600,401,137),Tipografia.lectura(18),Escenario.TINTA,false,true)
	_letra(str(datos.cuenta),Rect2(542,590,788,66),42 if bool(datos.quiebra) else 46,Color("ffa781") if bool(datos.quiebra) else Libro.PAPEL,true)
	_letra(str(datos.pista),Rect2(535,655,800,41),Tipografia.lectura(17),Libro.ORO)
	var botones: Array = []
	for par: Array in datos.botones:
		botones.append([str(par[0]), _actuar_leccion_avanzada.bind(str(par[1]))])
	_botones_practica(botones, 936, 711)
	_volver("‹  Salir de la práctica",volver.emit)

var _modo_duelo := Ronda.MODO_RAPIDA
var _ultima_ip := ""
var _aviso_final := ""
var _boton_pedir: Button
var _boton_plantarse: Button

func _conectar_dispositivo_duelo() -> void:
	if not DispositivoEntrada.cambiado.is_connected(_actualizar_atajos_duelo):
		DispositivoEntrada.cambiado.connect(_actualizar_atajos_duelo)

func _exit_tree() -> void:
	if practica != null:
		RegistroPiloto.practica("salida")
	else:
		RegistroPiloto.lan("salida")
	if DispositivoEntrada.cambiado.is_connected(_actualizar_atajos_duelo):
		DispositivoEntrada.cambiado.disconnect(_actualizar_atajos_duelo)

func _actualizar_atajos_duelo() -> void:
	if practica != null or not is_visible_in_tree():
		return
	if is_instance_valid(_boton_pedir):
		_boton_pedir.text = Acciones.rotulo("Pedir", Acciones.PEDIR)
	if is_instance_valid(_boton_plantarse):
		_boton_plantarse.text = Acciones.rotulo("Plantarse", Acciones.PLANTARSE)

func _unhandled_input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or _confirmando or not Acciones.es_pulsacion(evento):
		return
	if practica != null:
		for nodo in _cuerpo.get_children():
			if nodo.has_meta("atajo_practica") and evento.is_action_pressed(nodo.get_meta("atajo_practica")):
				get_viewport().set_input_as_handled()
				nodo.pressed.emit()
				return
		return
	if not is_instance_valid(sesion) or not sesion.conectada() or sesion.datos.is_empty():
		return
	var d: Dictionary = sesion.datos
	if d.get("fin", false) or d.get("turno", -1) != sesion.jugador:
		return
	if evento.is_action_pressed(Acciones.PEDIR) and d.get("pedir", false):
		if audio:
			audio.reproducir(&"interfaz")
		sesion.actuar("pedir")
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(Acciones.PLANTARSE):
		if audio:
			audio.reproducir(&"interfaz")
		sesion.actuar("plantarse")
		get_viewport().set_input_as_handled()

func _descripcion_modo(modo_sel: String) -> String:
	if modo_sel == Ronda.MODO_TRES_RONDAS:
		return "Tres rondas (17, 21 y 25) con reinicio de mazos · 1 victoria por ronda · Las Llaves no se devuelven."
	return "Diez manos por persona a umbral 17. Gana quien más sume. Las Llaves no se devuelven."

func _encabezado_duelo(titulo: String, subtitulo: String) -> void:
	_limpiar(_cuerpo)
	_plantilla_sala(titulo)
	_letra(subtitulo, Rect2(110, 178, 1220, 68), mini(Tipografia.lectura(19), 24))

func _opciones_duelo(opciones: Array, centro: int, y: int, tinta := false) -> Array[Button]:
	var creados: Array[Button] = []
	var ancho := 248 if opciones.size() >= 3 else 268
	var sep := 20 if opciones.size() >= 3 else 24
	var x := centro - (ancho * opciones.size() + sep * (opciones.size() - 1)) / 2
	for i in opciones.size():
		var b := _accion(opciones[i][0], opciones[i][1], Rect2(x + i * (ancho + sep), y, ancho, 60), i == 0, tinta)
		if i == 0:
			b.grab_focus()
		creados.append(b)
	return creados

func _boton_modo(texto: String, modo_id: String, rect: Rect2, aviso: String) -> Button:
	var seleccionado := _modo_duelo == modo_id
	var b := _accion(texto, func() -> void:
		_modo_duelo = modo_id
		_sala(aviso, modo_id)
	, rect, seleccionado, seleccionado)
	b.add_theme_font_size_override("font_size", 18)
	return b

func _soltar_sesion(notificar_cierre: bool) -> void:
	if not is_instance_valid(sesion):
		sesion = null
		return
	var antigua := sesion
	sesion = null
	if antigua.actualizada.is_connected(_refrescar):
		antigua.actualizada.disconnect(_refrescar)
	if antigua.cerrada.is_connected(_sala):
		antigua.cerrada.disconnect(_sala)
	if antigua.rival_salio_final.is_connected(_al_salir_rival_en_final):
		antigua.rival_salio_final.disconnect(_al_salir_rival_en_final)
	if antigua.conectada() and is_inside_tree() and get_tree() != null:
		if antigua.get_parent() == self:
			antigua.mudar(get_tree().root)
		antigua.iniciar_drenaje(notificar_cierre)
	else:
		antigua._cerrar()
		if antigua.get_parent() == self:
			remove_child(antigua)
		antigua.queue_free()

func _cancelar_espera() -> void:
	_sala()

func _salir_al_inicio() -> void:
	_soltar_sesion(true)
	volver.emit()

func _al_salir_rival_en_final() -> void:
	if is_instance_valid(sesion) and sesion.datos.get("fin", false):
		if not bool(sesion.datos.get("abandono", false)):
			_aviso_final = "Tu rival dejó la mesa."
		_refrescar(sesion.datos)

func _dibujar_marcadores_ronda(v: Dictionary) -> void:
	var total_r := int(v.get("total_rondas", 1))
	var umbral_vista := int(v.get("umbral", 17))
	_letra(str(umbral_vista), Rect2(1240, 46, 108, 60), 50, Libro.PAPEL, true)
	_letra("UMBRAL", Rect2(1240, 100, 108, 28), 16, Escenario.ORO)
	for i in 2:
		var x := 36 if i == 0 else 1174
		_letra("TÚ" if i == 0 else "RIVAL", Rect2(x, 265, 230, 36), 22, Escenario.VINO)
		_letra("%d" % (v.puntos if i == 0 else v.rival), Rect2(x, 296, 230, 91), 74, Escenario.TINTA, true)
		_letra("PUNTOS", Rect2(x, 376, 230, 34), 17, Escenario.TINTA)
		_letra("%d / 10 manos" % escenario.tantos[i], Rect2(x, 425, 230, 35), 18, Escenario.TINTA)
		if total_r > 1:
			var ganadas := int(v.get("victorias", 0)) if i == 0 else int(v.get("victorias_rival", 0))
			_letra("Rondas: %d / %d" % [ganadas, total_r], Rect2(x, 536, 230, 34), 19, Libro.ORO)

func _sala(aviso := "", foco_modo := "") -> void:
	_partida_iniciada = false
	_partida_finalizada = false
	_conectar_dispositivo_duelo()
	if is_instance_valid(ip) and not ip.text.strip_edges().is_empty():
		_ultima_ip = ip.text.strip_edges()
	_fila.show()
	_limpiar(_fila)
	_soltar_sesion(true)
	_confirmando = false
	_aviso_final = ""
	_ultimo = -1
	_boton_pedir = null
	_boton_plantarse = null
	escenario.cambiar("sala")
	_encabezado_duelo("Duelo de porcelana", _descripcion_modo(_modo_duelo))
	_letra("I     /     ANFITRIÓN", Rect2(153, 534, 460, 30), 19, Escenario.VINO, false, true)
	_letra("Elige modalidad y comparte tu IP.", Rect2(153, 563, 460, 34), mini(Tipografia.lectura(18), 22), Escenario.TINTA, false, true)
	var b_rapida := _boton_modo("Rápida · 17", Ronda.MODO_RAPIDA, Rect2(153, 602, 222, 40), aviso)
	var b_tres := _boton_modo("3 rondas · 17/21/25", Ronda.MODO_TRES_RONDAS, Rect2(391, 602, 222, 40), aviso)
	_letra("II     /     INVITADO", Rect2(710, 534, 560, 30), 19, Escenario.VINO, false, true)
	_letra("Escribe la IP del anfitrión en tu red local.", Rect2(710, 566, 585, 52), mini(Tipografia.lectura(18), 24), Escenario.TINTA, false, true)
	ip = LineEdit.new()
	ip.position = Vector2(708, 650)
	ip.size = Vector2(337, 58)
	ip.text = _ultima_ip
	ip.placeholder_text = "Dirección IPv4"
	ip.max_length = 15
	ip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_theme_font_override("font", Libro.SANS)
	ip.add_theme_font_size_override("font_size", mini(Tipografia.lectura(24), 32))
	ip.add_theme_color_override("font_color", Escenario.TINTA)
	ip.add_theme_color_override("font_placeholder_color", Color("664632"))
	ip.add_theme_color_override("caret_color", Escenario.VINO)
	var raya := StyleBoxFlat.new()
	raya.bg_color = Color("ead6ac")
	raya.border_width_bottom = 2
	raya.border_color = Escenario.VINO
	ip.add_theme_stylebox_override("normal", raya)
	var foco := Libro.caja(Color("f4e4c1"), Escenario.VINO)
	foco.set_border_width_all(3)
	ip.add_theme_stylebox_override("focus", foco)
	ip.text_submitted.connect(func(_valor: String) -> void: _conectar(false))
	_cuerpo.add_child(ip)
	_letra(aviso, Rect2(100, 747, 1240, 58), 22, Color("ffc4a2"))
	var b_crear := _accion("Crear mesa", _conectar.bind(true), Rect2(153, 650, 460, 58), true, true)
	_accion("Unirse", _conectar.bind(false), Rect2(1070, 650, 212, 58), true, true)
	_volver("‹  Volver al inicio", volver.emit)
	if foco_modo == Ronda.MODO_RAPIDA:
		b_rapida.grab_focus()
	elif foco_modo == Ronda.MODO_TRES_RONDAS:
		b_tres.grab_focus()
	else:
		b_crear.grab_focus()

func _conectar(anfitrion: bool) -> void:
	var destino := ip.text.strip_edges() if is_instance_valid(ip) else _ultima_ip
	if not destino.is_empty():
		_ultima_ip = destino
	_soltar_sesion(false)
	_aviso_final = ""
	sesion = Sesion.new()
	add_child(sesion)
	sesion.actualizada.connect(_refrescar)
	sesion.cerrada.connect(func(aviso: String) -> void:
		RegistroPiloto.lan("desconexion")
		_sala(aviso))
	sesion.rival_salio_final.connect(_al_salir_rival_en_final)
	var error := sesion.crear(Sesion.PUERTO, _modo_duelo) if anfitrion else sesion.unirse(destino)
	if error != OK:
		_sala("Puerto TCP 37117 ocupado." if anfitrion else "Escribe una dirección IPv4 válida.")
		return
	escenario.cambiar("espera")
	_encabezado_duelo(
		"Esperando al rival" if anfitrion else "Conectando…",
		_descripcion_modo(_modo_duelo) if anfitrion else "Puerto TCP 37117 · El anfitrión define la modalidad de la mesa."
	)
	if anfitrion:
		var direcciones := PackedStringArray()
		for local in IP.get_local_addresses():
			if not local.contains(":") and not local.begins_with("127.") and not local.begins_with("169.254."):
				direcciones.append(local)
		_letra("Comparte con tu rival la IP de la red que ambos usan.", Rect2(160, 545, 1120, 52), Tipografia.lectura(20), Escenario.TINTA)
		_letra("   /   ".join(direcciones) if not direcciones.is_empty() else "127.0.0.1 (solo este equipo)", Rect2(162, 595, 1116, 108), 26, Escenario.VINO)
	else:
		_letra(destino, Rect2(162, 575, 1116, 100), 44, Escenario.TINTA, true)
	_volver("‹  Cancelar", _cancelar_espera).grab_focus()

func _refrescar(v: Dictionary) -> void:
	if v.fin and not _partida_finalizada:
		RegistroPiloto.lan("finalizacion")
		_partida_finalizada = true
	elif not v.fin and v.turno != -1 and (not _partida_iniciada or _partida_finalizada):
		RegistroPiloto.lan("revancha" if _partida_finalizada else "inicio")
		_partida_finalizada = false
		_partida_iniciada = true
	if _confirmando and not v.fin:
		return
	_confirmando = false
	_fila.show()
	_boton_pedir = null
	_boton_plantarse = null
	var modo_vista := str(v.get("modo", _modo_duelo))
	var total_r := int(v.get("total_rondas", 1))
	var ronda_num := int(v.get("ronda", 1))
	var umbral_vista := int(v.get("umbral", 17))
	var en_curso := bool(v.get("en_curso", v.turno != -1))
	if v.turno == -1 and not v.fin:
		_fila.show()
		_limpiar(_fila)
		_ultimo = -1
		escenario.cambiar("espera")
		if en_curso and ronda_num > 1:
			var prev_r := ronda_num - 1
			var g_prev := int(v.get("ronda_previa_ganador", -1))
			var titulo_corte := "Empate en la ronda %d" % prev_r if g_prev == -1 else ("Ganaste la ronda %d" % prev_r if g_prev == sesion.jugador else "Tu rival ganó la ronda %d" % prev_r)
			var sub_corte := "Rondas ganadas: %d a %d   ·   Puntos de la ronda %d: %d a %d" % [
				int(v.get("victorias", 0)), int(v.get("victorias_rival", 0)), prev_r,
				int(v.get("ronda_previa_puntos", 0)), int(v.get("ronda_previa_rival", 0))
			]
			_encabezado_duelo(titulo_corte, sub_corte)
			_letra("Ronda %d de %d   /   Umbral %d   ·   Mazos reiniciados" % [ronda_num, total_r, umbral_vista], Rect2(140, 542, 1160, 58), 32, Escenario.TINTA, true)
			var estado_sig := "Tu rival ya está listo." if v.rival_listo else "Esperando confirmación para repartir."
			_letra(estado_sig, Rect2(140, 596, 1160, 36), mini(Tipografia.lectura(18), 22), Escenario.VINO)
			var b_ab_corte := _volver("‹  Abandonar", atras)
			if not v.listo:
				_pareja([["Siguiente ronda", sesion.actuar.bind("listo")]], 720, 644, true)
			else:
				_letra("Listo para la ronda %d. Esperando a tu rival…" % ronda_num, Rect2(140, 646, 1160, 52), 24, Escenario.VINO)
				b_ab_corte.grab_focus()
			return
		_encabezado_duelo("Mesa conectada", _descripcion_modo(modo_vista))
		var puesto := "Anfitrión" if sesion.jugador == 0 else "Invitado"
		var estado := "Tu rival está listo." if v.rival_listo else "Falta la confirmación de tu rival."
		_letra(puesto + "    /    " + estado, Rect2(140, 542, 1160, 58), 33, Escenario.TINTA, true)
		var etiqueta_mod := "Modalidad: Tres rondas (17, 21 y 25)" if total_r > 1 else "Modalidad: Partida rápida (umbral 17)"
		_letra(etiqueta_mod, Rect2(140, 596, 1160, 36), mini(Tipografia.lectura(18), 22), Escenario.VINO)
		var b_vol_espera := _volver("‹  Volver", _cancelar_espera)
		if not v.listo:
			_pareja([["Estoy listo", sesion.actuar.bind("listo")]], 720, 644, true)
		else:
			_letra("Has confirmado tu lugar. El anfitrión juega primero.", Rect2(140, 646, 1160, 52), 24, Escenario.VINO)
			b_vol_espera.grab_focus()
		return
	var propio: bool = v.turno == sesion.jugador
	var titulo := "Tu turno" if propio else "Turno del rival"
	if v.fin:
		titulo = "Empate" if v.ganador == -1 else ("Victoria" if v.ganador == sesion.jugador else "Derrota")
	_limpiar(_cuerpo)
	escenario.tantos = [int(v.manos), int(v.manos_rival)]
	escenario.activo = -1 if v.fin else (0 if propio else 1)
	escenario.cambiar("ronda")
	var cinta := "D U E L O   D E   P O R C E L A N A     /     U M B R A L   %d" % umbral_vista
	if total_r > 1:
		cinta = "D U E L O   D E   P O R C E L A N A     /     R O N D A   %d / %d     /     U M B R A L   %d" % [ronda_num, total_r, umbral_vista]
	_letra(cinta, Rect2(236, 14, 968, 40), 17, Escenario.ORO)
	_letra(titulo, Rect2(258, 44, 924, 99), 72, Libro.PAPEL, true)
	_dibujar_marcadores_ronda(v)
	_mostrar_cartas(v.cartas)
	if v.manos == 0:
		_ultimo = 0
	elif v.manos > _ultimo and audio:
		audio.reproducir(&"sello" if v.ultimo > 0 else &"quiebra")
		_ultimo = int(v.manos)
	if v.fin:
		var resumen := "Resultado final    /    %d a %d" % [v.puntos, v.rival]
		if v.abandono:
			resumen = "Tu rival abandonó."
		elif total_r > 1:
			resumen = "Rondas ganadas    /    %d a %d   (Ronda final: %d a %d)" % [
				int(v.get("victorias", 0)), int(v.get("victorias_rival", 0)), v.puntos, v.rival
			]
		_letra(resumen, Rect2(120, 610, 1200, 56), 38, Libro.PAPEL, true)
		var puede_revancha: bool = not bool(v.abandono) and is_instance_valid(sesion) and sesion.conectada()
		if puede_revancha:
			if v.get("revancha", false):
				_letra("Revancha solicitada · Esperando la confirmación de tu rival…", Rect2(120, 666, 1200, 38), mini(Tipografia.lectura(19), 23), Libro.ORO)
				_opciones_duelo([["Otra mesa", _cancelar_espera], ["Volver", _salir_al_inicio]], 720, 712)
			else:
				if v.get("rival_revancha", false):
					_letra("Tu rival propone la revancha sin volver a escribir la IP.", Rect2(120, 666, 1200, 38), mini(Tipografia.lectura(19), 23), Libro.ORO)
				var texto_rev := "Aceptar revancha" if v.get("rival_revancha", false) else "Revancha"
				_opciones_duelo([[texto_rev, sesion.actuar.bind("revancha")], ["Otra mesa", _cancelar_espera], ["Volver", _salir_al_inicio]], 720, 712)
		else:
			if not _aviso_final.is_empty():
				_letra(_aviso_final, Rect2(120, 666, 1200, 38), mini(Tipografia.lectura(19), 23), Libro.ORO)
			_opciones_duelo([["Otra mesa", _cancelar_espera], ["Volver", _salir_al_inicio]], 720, 712)
		return
	var b_abandonar := _volver("‹  Abandonar", atras)
	if propio:
		var suma := str(int(v.minimo)) if v.minimo == v.maximo else "%d a %d" % [v.minimo, v.maximo]
		_letra("Suma efectiva    /    " + suma, Rect2(170, 608, 1100, 60), 40, Libro.PAPEL, true)
		var opciones := [[Acciones.rotulo("Plantarse", Acciones.PLANTARSE), sesion.actuar.bind("plantarse")]]
		if v.pedir:
			opciones.push_front([Acciones.rotulo("Pedir", Acciones.PEDIR), sesion.actuar.bind("pedir")])
			_letra("Tras %d segundos sin jugar, tu mano se cierra sola." % int(Sesion.LIMITE_TURNO), Rect2(120, 667, 1200, 38), mini(Tipografia.lectura(18), 22), Libro.ORO)
		else:
			_letra("No puedes pedir más. Cierra la mano.", Rect2(120, 667, 1200, 38), 21, Libro.ORO)
		var botones_turno := _opciones_duelo(opciones, 720, 718)
		if v.pedir:
			_boton_pedir = botones_turno[0]
			_boton_plantarse = botones_turno[1]
		else:
			_boton_plantarse = botones_turno[0]
	else:
		# Sin manos propias y en turno ajeno, quien abrió es el rival.
		var abridor := "El invitado abre esta ronda." if sesion.jugador == 0 else "El anfitrión abre la ronda."
		_letra("Última mano    /    %d puntos" % v.ultimo if v.manos else abridor, Rect2(120, 616, 1200, 70), 40, Libro.PAPEL, true)
		_letra("Recibirás tus cartas cuando termine tu rival. Si tarda más de %d segundos, su mano se cierra sola." % int(Sesion.LIMITE_TURNO), Rect2(120, 693, 1200, 60), Tipografia.lectura(20), Libro.ORO)
		if v.manos == 0:
			_letra("Esperando el primer reparto", Rect2(348, 317, 744, 100), 38, Libro.PAPEL, true)
		b_abandonar.grab_focus()

func atras() -> void:
	if practica != null or not is_instance_valid(sesion):
		volver.emit()
		return
	var d: Dictionary = sesion.datos
	if d.is_empty() or d.get("fin", false) or not d.get("en_curso", d.get("turno", -1) != -1):
		_sala()
	elif _confirmando:
		_confirmando = false
		_refrescar(d)
	else:
		_confirmando = true
		_boton_pedir = null
		_boton_plantarse = null
		_fila.hide()
		_limpiar(_cuerpo)
		if escenario.escena == "ronda":
			_dibujar_marcadores_ronda(d)
			_letra("El duelo sigue en curso", Rect2(348, 330, 744, 100), 38, Libro.PAPEL, true)
		_letra("¿Abandonar el duelo?", Rect2(258, 44, 924, 97), 59, Libro.PAPEL, true)
		_letra("Si sales ahora, tu rival gana el duelo.", Rect2(160, 616, 1120, 64), 32)
		_pareja([["Seguir jugando", atras], ["Abandonar", _abandonar]], 720, 710)

func _abandonar() -> void:
	if is_instance_valid(sesion):
		sesion.actuar("salir")
		_soltar_sesion(false)
	volver.emit()
