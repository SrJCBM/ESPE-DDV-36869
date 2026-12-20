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
var _fila := HBoxContainer.new()

func preparar(modo: String, sonidos: AudioCasino) -> void:
	audio = sonidos
	custom_minimum_size = Vector2(1200, 650)
	var fondo := TextureRect.new()
	fondo.texture = preload("res://casino/arte/custodio.webp")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.position = Vector2(-30, -22)
	fondo.size = Vector2(1260, 694)
	fondo.modulate = Color(0.72, 0.88, 0.78, 0.33)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	add_child(_cuerpo)
	_cuerpo.size = custom_minimum_size
	add_child(_fila)
	_fila.position = Vector2(0, 126)
	_fila.size = Vector2(1200, 274)
	_fila.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila.add_theme_constant_override("separation", 14)
	if modo == "practica":
		practica = ControladorMesa.new()
		add_child(practica)
		_ensayar(0)
	else:
		_sala()

func _limpiar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()

func _texto(texto: String, y: float, tamano := 24, color := Libro.PAPEL, alto := 60.0, titulo := false) -> Label:
	var escala := Tipografia.lectura(tamano - 3) if tamano <= 24 else tamano
	var l := Libro.rotulo(texto, escala, color, titulo)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.position = Vector2(0, y)
	l.size = Vector2(1200, alto)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cuerpo.add_child(l)
	return l

func _cabecera(titulo: String, subtitulo: String) -> void:
	_limpiar(_cuerpo)
	_texto(titulo, 0, 44, Libro.PAPEL, 62, true)
	_texto(subtitulo, 63, 22, Libro.ORO, 46)
	Libro.filete(_cuerpo, Vector2(120, 112), 960)

func _acciones(opciones: Array) -> void:
	var fila := HBoxContainer.new()
	fila.position = Vector2(0, 560)
	fila.size = Vector2(1200, 64)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 20)
	_cuerpo.add_child(fila)
	for opcion: Array in opciones:
		var boton := Button.new()
		boton.text = opcion[0]
		boton.custom_minimum_size.x = 230
		boton.add_theme_font_override("font", Libro.SANS)
		boton.add_theme_font_size_override("font_size", 22)
		Libro.estilizar_boton(boton)
		boton.pressed.connect(opcion[1])
		if audio:
			audio.vincular_boton(boton)
		fila.add_child(boton)
		if fila.get_child_count() == 1 and boton.text != "Abandonar":
			Libro.estilizar_primario(boton)
			boton.grab_focus()

func _mostrar_cartas(cartas: Array) -> void:
	var anteriores := _fila.get_child_count()
	_limpiar(_fila)
	var ancho := minf(184, (1200.0 + 14) / maxi(1, cartas.size()) - 14)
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
	_cabecera("La lección del Custodio", "PRÁCTICA   ·   UMBRAL 17   ·   Sin gastar fichas ni campanadas de tu partida")
	_mostrar_cartas(v.cartas)
	var opciones := []
	match paso:
		0:
			_texto("5 + 7 = 12", 407, 32, Libro.ORO)
			_texto("Iniciar cuesta una campanada. Tienes margen para sumar 5. Pide otra carta.", 468)
			opciones.append(["Pedir carta", _ensayar.bind(1)])
		1:
			_texto("12 + 4 = 16    ·    Margen de 1", 407, 32, Libro.ORO)
			_texto("Plantarte asegura los puntos. Si pides y pasas de 17, pierdes la mano. ¿Qué decides?", 468)
			opciones.append(["Plantarse", _ensayar.bind(3)])
			opciones.append(["Pedir otra", _ensayar.bind(2)])
		2:
			_texto("16 + 3 = 19    ·    Quiebra", 407, 32, Color("ffb198"))
			_texto("Superaste 17 y sumaste cero. Solo en esta práctica puedes volver a decidir.", 468)
			opciones.append(["Deshacer", _ensayar.bind(1)])
		3:
			var resultado: Dictionary = practica.obtener_vista().ultima_mano
			_texto("16 × %d = %d puntos" % [resultado.multiplicador, resultado.puntos], 407, 32, Libro.ORO)
			_texto("Base 1 + Velas 3 + Al filo 2 + Racha 2. En la primera mesa, suma 200 puntos en 10 manos.", 462, 22, Libro.PAPEL, 85)
			opciones.append(["Terminar", volver.emit])
			opciones.append(["Probar otra decisión", _ensayar.bind(1)])
	if paso != 3:
		opciones.append(["Salir de la práctica", volver.emit])
	_acciones(opciones)

func _sala(aviso := "") -> void:
	_limpiar(_fila)
	if is_instance_valid(sesion):
		remove_child(sesion)
		sesion.queue_free()
		sesion = null
	_confirmando = false
	_ultimo = -1
	_cabecera("Duelo en red local", "1 CONTRA 1    ·    UMBRAL 17    ·    10 MANOS POR JUGADOR")
	_texto("Gana quien sume más puntos.", 146, 36, Libro.PAPEL, 65, true)
	_texto("Alternen manos completas. Pide cartas o plántate. Si pasas de 17, esa mano vale cero.", 215, 23)
	_texto("Usen la misma red de confianza. Uno crea la mesa y el otro escribe la IP del anfitrión.", 285, 22, Libro.ORO)
	ip = LineEdit.new()
	ip.position = Vector2(370, 373)
	ip.size = Vector2(460, 62)
	ip.placeholder_text = "IP del anfitrión"
	ip.max_length = 15
	ip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_theme_font_size_override("font_size", 24)
	ip.text_submitted.connect(func(_valor: String) -> void: _conectar(false))
	_cuerpo.add_child(ip)
	_texto(aviso, 452, 22, Color("ffb198"))
	_acciones([["Crear mesa", _conectar.bind(true)], ["Unirse", _conectar.bind(false)], ["Volver", volver.emit]])

func _conectar(anfitrion: bool) -> void:
	var destino := ip.text.strip_edges()
	sesion = Sesion.new()
	add_child(sesion)
	sesion.actualizada.connect(_refrescar)
	sesion.cerrada.connect(_sala)
	var error := sesion.crear() if anfitrion else sesion.unirse(destino)
	if error != OK:
		_sala("Puerto TCP 37117 ocupado." if anfitrion else "Escribe una dirección IPv4 válida.")
		return
	_cabecera("Esperando al rival" if anfitrion else "Conectando…", "DUELO LAN    ·    TCP 37117")
	if anfitrion:
		var direcciones := PackedStringArray()
		for local in IP.get_local_addresses():
			if not local.contains(":") and not local.begins_with("127.") and not local.begins_with("169.254."):
				direcciones.append(local)
		_texto("Comparte la IP de tu red con el otro jugador", 180, 32, Libro.PAPEL, 62, true)
		_texto("    ·    ".join(direcciones) if not direcciones.is_empty() else "No hay IPv4 de red disponible", 260, 30, Libro.ORO, 164)
	else:
		_texto(destino, 254, 32)
	_acciones([["Cancelar", _sala]])

func _refrescar(v: Dictionary) -> void:
	if _confirmando and not v.fin:
		return
	_confirmando = false
	if v.turno == -1 and not v.fin:
		_cabecera("Mesa conectada", "ANFITRIÓN" if sesion.jugador == 0 else "INVITADO")
		_texto("Tu rival está listo" if v.rival_listo else "Esperando confirmación del rival", 216, 32)
		_texto("Has confirmado tu lugar." if v.listo else "Confirma para empezar. El anfitrión juega primero.", 314)
		var opciones := [["Volver", _sala]]
		if not v.listo:
			opciones.push_front(["Estoy listo", sesion.actuar.bind("listo")])
		_acciones(opciones)
		return
	var propio: bool = v.turno == sesion.jugador
	var titulo := "Tu turno" if propio else "Turno del rival"
	if v.fin:
		titulo = "Empate" if v.ganador == -1 else ("Victoria" if v.ganador == sesion.jugador else "Derrota")
	_cabecera(titulo, "TÚ   %d pts   ·   %d/10 manos                UMBRAL 17                RIVAL   %d pts   ·   %d/10 manos" % [v.puntos, v.manos, v.rival, v.manos_rival])
	_mostrar_cartas(v.cartas)
	if v.fin:
		_texto("El rival abandonó." if v.abandono else "Ronda terminada   ·   %d a %d" % [v.puntos, v.rival], 421, 30, Libro.ORO)
		_acciones([["Otra mesa", _sala], ["Volver", volver.emit]])
		return
	var acciones := []
	if propio:
		var suma := str(int(v.minimo)) if v.minimo == v.maximo else "%d a %d" % [v.minimo, v.maximo]
		_texto("Suma efectiva   ·   " + suma, 407, 30, Libro.ORO)
		_texto("Elige si quieres arriesgar otra carta o cerrar la mano." if v.pedir else "No puedes pedir más. Plántate para resolver.", 470)
		if v.pedir:
			acciones.append(["Pedir", sesion.actuar.bind("pedir")])
		acciones.append(["Plantarse", sesion.actuar.bind("plantarse")])
	else:
		_texto("Última mano   ·   %d puntos" % v.ultimo if v.manos else "El anfitrión abre la ronda.", 416, 30, Libro.ORO)
		_texto("Tu siguiente mano se reparte al terminar el turno rival.", 476)
	if v.manos > _ultimo and v.manos > 0 and audio:
		audio.reproducir(&"sello" if v.ultimo > 0 else &"quiebra")
	_ultimo = int(v.manos)
	acciones.append(["Abandonar", atras])
	_acciones(acciones)

func atras() -> void:
	if not is_instance_valid(sesion) or sesion.datos.is_empty() or sesion.datos.fin or sesion.datos.turno == -1:
		volver.emit()
	elif _confirmando:
		_confirmando = false
		_refrescar(sesion.datos)
	else:
		_confirmando = true
		_cabecera("¿Abandonar el duelo?", "Si sales, tu rival gana la ronda.")
		_acciones([["Seguir jugando", atras], ["Abandonar", _abandonar]])

func _abandonar() -> void:
	sesion.actuar("salir")
	volver.emit()
