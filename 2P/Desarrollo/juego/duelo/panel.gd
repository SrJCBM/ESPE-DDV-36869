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
		practica = ControladorMesa.new()
		add_child(practica)
		_ensayar(0)
	else:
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
		if i == 0:
			b.grab_focus()

func _iniciar_leccion_avanzada() -> void:
	leccion_avanzada = true
	LeccionAvanzada.preparar(practica)
	if audio:
		audio.reproducir(&"campana")
	_pintar_leccion_avanzada()

func _actuar_leccion_avanzada(accion: String) -> void:
	if accion == "terminar":
		volver.emit()
		return
	var sonido := LeccionAvanzada.actuar(practica, accion)
	if audio and sonido != &"":
		audio.reproducir(sonido)
	_pintar_leccion_avanzada()

func _pintar_leccion_avanzada() -> void:
	var datos := LeccionAvanzada.presentacion(practica)
	_limpiar(_cuerpo)
	escenario.cambiar("practica", int(datos.cara))
	_mostrar_cartas(datos.cartas)
	_letra("M E S A   D E   P R Á C T I C A   ·   O P C I O N A L",Rect2(534,20,705,40),17,Escenario.ORO)
	_letra("La segunda lección",Rect2(515,51,762,92),62,Libro.PAPEL,true)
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

func _sala(aviso := "") -> void:
	_limpiar(_fila)
	if is_instance_valid(sesion):
		remove_child(sesion)
		sesion.queue_free()
		sesion = null
	_confirmando = false
	_ultimo = -1
	escenario.cambiar("sala")
	_titulo_sala("Duelo de porcelana")
	_letra("I     /     ANFITRIÓN",Rect2(153,544,459,36),19,Escenario.VINO,false,true)
	_letra("Abre la mesa y comparte tu IP.",Rect2(153,580,465,52),Tipografia.lectura(19),Escenario.TINTA,false,true)
	_letra("II     /     INVITADO",Rect2(710,544,560,36),19,Escenario.VINO,false,true)
	_letra("Escribe la IP del anfitrión en tu red local.",Rect2(710,580,585,52),Tipografia.lectura(19),Escenario.TINTA,false,true)
	ip = LineEdit.new()
	ip.position = Vector2(708,642)
	ip.size = Vector2(337,62)
	ip.placeholder_text = "Dirección IPv4"
	ip.max_length = 15
	ip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_theme_font_override("font",Libro.SANS)
	ip.add_theme_font_size_override("font_size",mini(Tipografia.lectura(24),32))
	ip.add_theme_color_override("font_color",Escenario.TINTA)
	ip.add_theme_color_override("font_placeholder_color",Color("664632"))
	ip.add_theme_color_override("caret_color",Escenario.VINO)
	var raya := StyleBoxFlat.new()
	raya.bg_color = Color("ead6ac")
	raya.border_width_bottom = 2
	raya.border_color = Escenario.VINO
	ip.add_theme_stylebox_override("normal",raya)
	var foco := Libro.caja(Color("f4e4c1"),Escenario.VINO)
	foco.set_border_width_all(3)
	ip.add_theme_stylebox_override("focus",foco)
	ip.text_submitted.connect(func(_valor: String) -> void: _conectar(false))
	_cuerpo.add_child(ip)
	_letra(aviso,Rect2(100,747,1240,60),23,Color("ffc4a2"))
	_accion("Crear mesa",_conectar.bind(true),Rect2(153,644,460,60),true,true).grab_focus()
	_accion("Unirse",_conectar.bind(false),Rect2(1070,644,212,60),true,true)
	_volver("‹  Volver al inicio",volver.emit)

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
	escenario.cambiar("espera")
	_titulo_sala("Esperando al rival" if anfitrion else "Conectando…")
	if anfitrion:
		var direcciones := PackedStringArray()
		for local in IP.get_local_addresses():
			if not local.contains(":") and not local.begins_with("127.") and not local.begins_with("169.254."):
				direcciones.append(local)
		_letra("Comparte con tu rival la IP de la red que ambos usan.",Rect2(160,545,1120,52),Tipografia.lectura(20),Escenario.TINTA)
		_letra("   /   ".join(direcciones) if not direcciones.is_empty() else "No hay una IPv4 de red disponible",Rect2(162,595,1116,108),26,Escenario.VINO)
	else:
		_letra(destino,Rect2(162,575,1116,100),44,Escenario.TINTA,true)
	_volver("‹  Cancelar",_sala).grab_focus()

func _refrescar(v: Dictionary) -> void:
	if _confirmando and not v.fin:
		return
	_confirmando = false
	if v.turno == -1 and not v.fin:
		escenario.cambiar("espera")
		_titulo_sala("Mesa conectada")
		var puesto := "Anfitrión" if sesion.jugador == 0 else "Invitado"
		var estado := "Tu rival está listo." if v.rival_listo else "Falta la confirmación de tu rival."
		_letra(puesto + "    /    " + estado,Rect2(140,549,1160,69),34,Escenario.TINTA,true)
		if not v.listo:
			_pareja([["Estoy listo",sesion.actuar.bind("listo")]],720,640,true)
		else:
			_letra("Has confirmado tu lugar. El anfitrión juega primero.",Rect2(140,640,1160,60),24,Escenario.VINO)
		_volver("‹  Volver",_sala)
		return
	var propio: bool = v.turno == sesion.jugador
	var titulo := "Tu turno" if propio else "Turno del rival"
	if v.fin:
		titulo = "Empate" if v.ganador == -1 else ("Victoria" if v.ganador == sesion.jugador else "Derrota")
	_limpiar(_cuerpo)
	escenario.tantos = [int(v.manos),int(v.manos_rival)]
	escenario.activo = -1 if v.fin else (0 if propio else 1)
	escenario.cambiar("ronda")
	_letra("D U E L O   D E   P O R C E L A N A     /     U M B R A L   1 7",Rect2(240,14,960,40),17,Escenario.ORO)
	_letra(titulo,Rect2(258,44,924,99),72,Libro.PAPEL,true)
	for i in 2:
		var x := 36 if i == 0 else 1174
		_letra("TÚ" if i == 0 else "RIVAL",Rect2(x,265,230,36),22,Escenario.VINO)
		_letra("%d" % (v.puntos if i == 0 else v.rival),Rect2(x,296,230,91),74,Escenario.TINTA,true)
		_letra("PUNTOS",Rect2(x,376,230,34),17,Escenario.TINTA)
		_letra("%d / 10 manos" % escenario.tantos[i],Rect2(x,425,230,35),18,Escenario.TINTA)
	_mostrar_cartas(v.cartas)
	if v.fin:
		_letra("Tu rival abandonó." if v.abandono else "Resultado final    /    %d a %d" % [v.puntos,v.rival],Rect2(120,620,1200,67),42,Libro.PAPEL,true)
		_pareja([["Otra mesa",_sala],["Volver",volver.emit]],720,710)
		return
	if propio:
		var suma := str(int(v.minimo)) if v.minimo == v.maximo else "%d a %d" % [v.minimo, v.maximo]
		_letra("Suma efectiva    /    " + suma,Rect2(170,608,1100,64),40,Libro.PAPEL,true)
		var opciones := [["Plantarse",sesion.actuar.bind("plantarse")]]
		if v.pedir:
			opciones.push_front(["Pedir",sesion.actuar.bind("pedir")])
		else:
			_letra("No puedes pedir más. Cierra la mano.",Rect2(120,667,1200,38),21,Libro.ORO)
		_pareja(opciones,720,718)
	else:
		_letra("Última mano    /    %d puntos" % v.ultimo if v.manos else "El anfitrión abre la ronda.",Rect2(120,616,1200,70),40,Libro.PAPEL,true)
		_letra("Recibirás tus cartas cuando termine tu rival.",Rect2(120,693,1200,60),Tipografia.lectura(20),Libro.ORO)
		if v.manos == 0:
			_letra("Esperando el primer reparto",Rect2(348,317,744,100),38,Libro.PAPEL,true)
	if v.manos > _ultimo and v.manos > 0 and audio:
		audio.reproducir(&"sello" if v.ultimo > 0 else &"quiebra")
	_ultimo = int(v.manos)
	_volver("‹  Abandonar",atras)

func atras() -> void:
	if not is_instance_valid(sesion) or sesion.datos.is_empty() or sesion.datos.fin or sesion.datos.turno == -1:
		volver.emit()
	elif _confirmando:
		_confirmando = false
		_refrescar(sesion.datos)
	else:
		_confirmando = true
		_limpiar(_cuerpo)
		_letra("¿Abandonar el duelo?",Rect2(160,32,1120,97),59,Libro.PAPEL,true)
		_letra("Si sales, tu rival gana la ronda.",Rect2(160,611,1120,70),32)
		_pareja([["Seguir jugando",atras],["Abandonar",_abandonar]],720,710)

func _abandonar() -> void:
	sesion.actuar("salir")
	volver.emit()
