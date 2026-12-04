class_name FilaAtajos
extends HFlowContainer
## Fila de atajos «[tecla] texto» que sigue al dispositivo en uso (I9-05e): con teclado, la
## tecla dibujada; con mando, el glifo del botón vigente. Un atajo sin botón en el mando se
## omite; con ratón se muestran las teclas.

## Pares [acción, texto].
var atajos: Array = []
var sobre_papel := false
var puntos := 16

func _ready() -> void:
	add_theme_constant_override("h_separation", 26)
	add_theme_constant_override("v_separation", 10)
	var dispositivo := get_node_or_null(^"/root/DispositivoEntrada")
	if dispositivo != null:
		dispositivo.cambiado.connect(reconstruir)
	reconstruir()

func reconstruir() -> void:
	for hijo in get_children():
		hijo.queue_free()
	for par: Array in atajos:
		var accion: StringName = par[0]
		var nombre := _nombre(accion)
		if nombre.is_empty():
			continue
		var grupo := HBoxContainer.new()
		grupo.add_theme_constant_override("separation", 8)
		grupo.add_child(GuiaControles.tecla(nombre, puntos, sobre_papel))
		var texto := Label.new()
		texto.text = str(par[1])
		texto.add_theme_font_override("font", preload("res://casino/interfaz/libro.gd").SANS)
		texto.add_theme_font_size_override("font_size", Tipografia.lectura(puntos))
		texto.add_theme_color_override("font_color", Color("263a2b") if sobre_papel else Color("b9ad91"))
		texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grupo.add_child(texto)
		add_child(grupo)

static func _nombre(accion: StringName) -> String:
	var visible := Acciones.atajo_visible(accion)
	if not visible.is_empty():
		return visible
	var raiz := Engine.get_main_loop() as SceneTree
	var dispositivo := raiz.root.get_node_or_null(^"DispositivoEntrada") if raiz != null else null
	if dispositivo != null and dispositivo.tipo == dispositivo.Tipo.MANDO:
		return "" # Sin botón en el mando: no se muestra.
	return Acciones.tecla(accion)
