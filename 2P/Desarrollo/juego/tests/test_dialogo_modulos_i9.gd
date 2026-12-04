extends GutTest
## I9-07: los módulos separados de DialogoNovela se prueban por sí solos. LecturaNovela decide el
## ritmo sin nodos; HistorialNovela guarda y presenta las líneas; EfectosNovela respeta el
## movimiento reducido. El diálogo conserva su fachada (las pruebas de I5–I8 siguen usándola).

const DialogoNovela := preload("res://casino/dialogos/dialogo_novela.gd")

# --- Lectura ---

func test_auto_avanza_tras_la_espera_de_la_linea() -> void:
	var l := LecturaNovela.new()
	assert_eq(l.paso(0.1, false, true, false, 1.0), LecturaNovela.Paso.ESCRIBIR, "Mientras se escribe, escribe")
	assert_eq(l.paso(0.5, false, false, false, 1.0), LecturaNovela.Paso.ESPERAR, "Sin Auto no avanza")
	l.alternar_auto()
	assert_eq(l.paso(0.5, false, false, false, 1.0), LecturaNovela.Paso.ESPERAR)
	assert_eq(l.paso(0.6, false, false, false, 1.0), LecturaNovela.Paso.AVANZAR, "Con Auto, pasa al cumplir la espera")
	assert_eq(l.paso(5.0, false, false, true, 1.0), LecturaNovela.Paso.ESPERAR, "Ante una elección, Auto espera")

func test_saltar_leido_se_detiene_en_lo_nuevo_y_en_las_elecciones() -> void:
	var vistas := ["a"]
	var l := LecturaNovela.new()
	l.consulta = func(clave: String) -> bool: return vistas.has(clave)
	watch_signals(l)
	l.marcar("a")
	l.alternar_salto()
	assert_eq(l.paso(0.1, false, true, false, 1.0), LecturaNovela.Paso.SALTAR_LINEA, "Una línea leída se salta")
	l.marcar("b")
	assert_false(l.leida)
	assert_eq(l.paso(0.1, false, true, false, 1.0), LecturaNovela.Paso.ESCRIBIR, "Una línea nueva se lee a su ritmo")
	assert_false(l.saltando, "y detiene el salto")
	assert_signal_emitted_with_parameters(l, "salto_cambiado", [false])
	l.marcar("b")
	assert_true(l.leida, "Vista en esta misma escena cuenta como leída")
	assert_eq(l.paso(0.0, true, true, true, 1.0), LecturaNovela.Paso.COMPLETAR, "Ctrl ante una elección completa y para")

func test_las_claves_vistas_se_registran_una_vez() -> void:
	var registradas: Array = []
	var l := LecturaNovela.new()
	l.registrar = func(claves: PackedStringArray) -> void: registradas.append(Array(claves))
	l.marcar("x")
	l.marcar("y")
	l.registrar_mostradas()
	l.registrar_mostradas()
	assert_eq(registradas, [["x", "y"]])
	l.alternar_auto()
	l.reiniciar()
	assert_false(l.auto, "Abrir otra conversación apaga Auto")

# --- Historial ---

func test_el_historial_guarda_las_ultimas_lineas() -> void:
	var h: HistorialNovela = autofree(HistorialNovela.new())
	h.anotar("", "   ")
	assert_eq(h.lineas.size(), 0, "Una frase vacía no se anota")
	for i in HistorialNovela.MAXIMO + 5:
		h.anotar("Crupier", "Línea %d" % i)
	assert_eq(h.lineas.size(), HistorialNovela.MAXIMO)
	assert_eq(h.lineas[0].texto, "Línea 5", "Se descartan las más antiguas")

func test_el_dialogo_delega_en_sus_modulos() -> void:
	var d: Control = add_child_autofree(DialogoNovela.new())
	assert_true(d.panel_historial is HistorialNovela)
	assert_eq(d.panel_historial.get_parent(), d)
	d.historial.append({"nombre": "", "texto": "Uno"})
	assert_eq(d.panel_historial.lineas.size(), 1, "La fachada `historial` es la lista del módulo")
	d.alternar_auto()
	assert_true(d.auto)
	assert_true(d.boton_auto.button_pressed, "La barra refleja Auto por señal")
	d.alternar_salto()
	assert_true(d.boton_adelantar.button_pressed)
	d._detener_salto()
	assert_false(d.boton_adelantar.button_pressed)

func test_un_dialogo_sin_arbol_no_deja_huerfanos() -> void:
	var d: Control = DialogoNovela.new()
	d.free()
	assert_no_new_orphans()

# --- Efectos ---

func test_los_efectos_respetan_el_movimiento_reducido() -> void:
	var d: Control = add_child_autofree(DialogoNovela.new())
	d.reducido = true
	d.aplicar_efecto("destello")
	assert_eq(d.destello.color.a, 0.0, "Con movimiento reducido nada destella")
	d.reducido = false
	d.aplicar_efecto("destello")
	assert_gt(d.destello.color.a, 0.5, "Sin él, el destello aparece")
	d._limpiar_animaciones()
	assert_eq(d.destello.color.a, 0.0, "Detener deja la escena en reposo")
	assert_eq(d.escena.position, Vector2.ZERO)
