class_name ControlesSonido
extends VBoxContainer
## Vista compartida entre el vestíbulo y la mesa; se navega mediante Tab y flechas.

const Libro := preload("res://casino/interfaz/libro.gd")

func construir(audio: AudioCasino) -> void:
	add_theme_constant_override("separation", 9)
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

func _actualizar(valor: float, audio: AudioCasino, canal: StringName, lectura: Label) -> void:
	lectura.text = "%d %%" % valor
	audio.cambiar_volumen(canal, valor)
