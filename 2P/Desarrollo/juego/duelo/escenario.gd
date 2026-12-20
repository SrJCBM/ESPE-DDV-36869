extends Control
## El escenario se dibuja en el lienzo lógico de la portada, sin paneles anidados.
const REGISTRO := preload("res://historia/ilustraciones/cg_jugadores_porcelana.webp")
const SALON := preload("res://casino/arte/custodio.webp")
const TAPETE := preload("res://mesa/arte/tapete_custodio_i6.webp")
const CARAS := [
	preload("res://historia/retratos/custodio_neutral.webp"),
	preload("res://historia/retratos/custodio_duelo.webp"),
	preload("res://historia/retratos/custodio_alarma.webp"),
	preload("res://historia/retratos/custodio_aprobacion.webp")]
const RELOJ := preload("res://mesa/arte/dial_campanadas_aro.png")
const ORO := Color("c9a15d")
const TINTA := Color("402719")
const MARFIL := Color("ecdbb6")
const VINO := Color("802d24")
var escena := ""
var paso := 0
var tantos := [0, 0]
var activo := -1

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(-120, -80)
	size = Vector2(1440, 810)
	clip_contents = true

func cambiar(nombre: String, indice := 0) -> void:
	escena = nombre
	paso = indice
	queue_redraw()

func _velo(arriba: float, abajo: float, a: float, b: float) -> void:
	var c := Color("030c0b", a)
	var d := Color("030c0b", b)
	draw_polygon(PackedVector2Array([Vector2(0,arriba),Vector2(1440,arriba),Vector2(1440,abajo),Vector2(0,abajo)]),PackedColorArray([c,c,d,d]))

func _papel(r: Rect2, reverso := false) -> void:
	# Troquel continuo de imprenta, muescas a ambos lados y doble filete de tinta.
	var p := PackedVector2Array()
	for i in 2:
		var lado := 1 if i == 0 else -1
		var esquina := Vector2(r.end.x, r.position.y) if i == 0 else Vector2(r.position.x,r.end.y)
		p.append(esquina - Vector2(10 * lado,0))
		p.append(esquina + Vector2(0,10 * lado))
		var centro := esquina + Vector2(0,r.size.y * lado * 0.5)
		for j in 17:
			var ang := PI * j / 16
			p.append(centro - Vector2(sin(ang),cos(ang)) * 12 * lado)
		p.append(esquina + Vector2(0,(r.size.y - 10) * lado))
		p.append(esquina + Vector2(-10,r.size.y) * lado)
	draw_set_transform(Vector2(2,8))
	draw_colored_polygon(p, Color(0,0,0,0.43))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(p, Color("dec397") if reverso else MARFIL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 37117
	for i in int(r.get_area() / 95):
		var punto := r.position + Vector2(rng.randf_range(12,r.size.x-12),rng.randf_range(2,r.size.y-2))
		draw_line(punto,punto+Vector2(rng.randf_range(1,5),0.5),Color(TINTA,rng.randf_range(0.02,0.10)),1)
	draw_rect(r.grow(-15),Color(TINTA,0.65),false,1)
	draw_rect(r.grow(-19),Color(TINTA,0.3),false,1)

func _regla(x: float, y: float, ancho: float) -> void:
	var centro := Vector2(x + ancho/2, y)
	for signo in [-1,1]:
		draw_line(centro + Vector2(signo*16,0), centro + Vector2(signo*ancho/2,0),Color(ORO,0.72),1.5)
		draw_circle(centro + Vector2(signo*12,0),2.0,ORO)
	draw_set_transform(centro,PI/4)
	draw_rect(Rect2(-4,-4,8,8),ORO,false,1.5)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("081613"))
	if escena in ["sala","espera"]:
		draw_texture_rect(REGISTRO,Rect2(0,-78,1440,810),false)
		_velo(0,222,0.94,0.68)
		_velo(222,350,0.68,0.0)
		_velo(410,740,0.0,1)
		_regla(484,171,472)
		_papel(Rect2(108,515,1224,232))
		if escena == "sala":
			draw_dashed_line(Vector2(665,517),Vector2(665,746),Color(TINTA,0.65),2,7)
			for y in [515,747]:
				draw_circle(Vector2(665,y),11,Color("081613"))
		return
	draw_texture_rect(SALON,Rect2(Vector2.ZERO,size),false,Color(0.43,0.47,0.43))
	_velo(0,810,0.51,0.94)
	if escena == "practica":
		draw_texture_rect(TAPETE,Rect2(485,168,916,420),false)
		draw_texture_rect(CARAS[paso],Rect2(-8,7,558,744),false)
		_papel(Rect2(42,544,480,223))
		_regla(656,152,480)
		draw_circle(Vector2(1294,96),62,Color("0c1a17"))
		draw_texture_rect(RELOJ,Rect2(1224,26,140,140),false)
	else:
		draw_texture_rect(TAPETE,Rect2(268,165,904,445),false)
		_regla(491,145,458)
		draw_circle(Vector2(1294,90),60,Color("0c1a17"))
		draw_texture_rect(RELOJ,Rect2(1224,20,140,140),false)
		for i in 2:
			var x := 36 if i == 0 else 1174
			_papel(Rect2(x,231,230,298), i != activo)
			draw_dashed_line(Vector2(x+15,417),Vector2(x+215,417),Color(TINTA,0.6),1.5,5)
			for n in 10:
				var pos := Vector2(x+51+(n%5)*32,469+28*(n/5))
				draw_circle(pos,8,VINO if n < tantos[i] else Color(TINTA,0.28),n < tantos[i],-1.0 if n < tantos[i] else 1.5,true)
			if activo == i:
				draw_circle(Vector2(x+115,231),18,VINO)
				draw_circle(Vector2(x+115,231),12,ORO,false,1.5,true)
				draw_circle(Vector2(x+115,231),4,ORO)
