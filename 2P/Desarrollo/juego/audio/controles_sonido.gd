class_name ControlesSonido
extends VBoxContainer
## Vista compartida entre el vestíbulo y la mesa; se navega mediante Tab y flechas.

const Libro := preload("res://casino/interfaz/libro.gd")

func construir(audio: AudioCasino, incluir_master := false) -> void:
	add_theme_constant_override("separation", 9)
	if incluir_master:
		_agregar_fila_master(audio)
	for canal: StringName in AudioCasino.CANALES:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 18)
		var nombre := Libro.rotulo(AudioCasino.CANALES[canal], 18, Libro.PAPEL)
		nombre.custom_minimum_size.x = 115
		fila.add_child(nombre)
		var barra := HSlider.new()
		barra.max_value = 100
		barra.step = 5
		barra.value = AudioCasino.volumen(canal)
		barra.accessibility_name = nombre.text
		barra.custom_minimum_size.y = 29
		barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Libro.estilizar_deslizador(barra)
		fila.add_child(barra)
		var lectura := Libro.rotulo("", 18, Libro.ORO)
		lectura.custom_minimum_size.x = 56
		lectura.text = "%d %%" % barra.value
		fila.add_child(lectura)
		barra.value_changed.connect(_actualizar.bind(audio, canal, lectura))
		# I9-05b: con el foco, la fila y el pomo se resaltan.
		add_child(Libro.resaltar_fila(fila, barra))
	_agregar_silencio(audio)

func _agregar_fila_master(audio: AudioCasino) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	var nombre := Libro.rotulo("General", 18, Libro.PAPEL)
	nombre.custom_minimum_size.x = 115
	fila.add_child(nombre)
	var barra := HSlider.new()
	barra.name = "VolumenMaster"
	barra.max_value = 100
	barra.step = 5
	barra.value = AudioCasino.master()
	barra.accessibility_name = "Volumen general"
	barra.custom_minimum_size.y = 29
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Libro.estilizar_deslizador(barra)
	fila.add_child(barra)
	var lectura := Libro.rotulo("%d %%" % barra.value, 18, Libro.ORO)
	lectura.custom_minimum_size.x = 56
	fila.add_child(lectura)
	barra.value_changed.connect(func(valor: float) -> void:
		lectura.text = "%d %%" % valor
		audio.cambiar_master(valor))
	add_child(Libro.resaltar_fila(fila, barra))

func _agregar_silencio(audio: AudioCasino) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	var interruptor := CheckButton.new()
	interruptor.name = "SilenciarTodo"
	interruptor.text = "Silenciar todo"
	interruptor.button_pressed = AudioCasino.silencio_total()
	interruptor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	interruptor.add_theme_font_size_override("font_size", 18)
	interruptor.add_theme_color_override("font_color", Libro.PAPEL)
	interruptor.toggled.connect(func(mudo: bool) -> void:
		audio.establecer_silencio_total(mudo))
	fila.add_child(interruptor)
	add_child(Libro.resaltar_fila(fila, interruptor))

func _actualizar(valor: float, audio: AudioCasino, canal: StringName, lectura: Label) -> void:
	lectura.text = "%d %%" % valor
	audio.cambiar_volumen(canal, valor)
