class_name ObjetoTienda
extends Resource
## Producto o servicio del gabinete de la anfitriona. Dato de catálogo: no se modifica durante el juego.
## Los límites de cada objeto viven aquí y solo aquí: la campaña, la mesa y el inventario los leen.

@export var id: String = ""
@export var nombre: String = ""
@export var precio: int = 0
@export_multiline var descripcion: String = ""
## Veces que el efecto se aplica en cada mesa (0 = sin límite o pasivo).
@export var usos_por_mesa: int = 0
## Cuántos se pueden llevar a la vez; solo los consumibles (0 = es un amuleto, uno por intento).
@export var maximo_llevado: int = 0
## Fichas que entrega cada uso, si entrega alguna.
@export var fichas_por_uso: int = 0
## Bono al multiplicador del efecto, si suma alguno (la Corona).
@export var bono_multiplicador: int = 0
## I7-11: «automatico» si actúa solo en la mesa, «manual» si hay que usarlo. Vacío en los servicios,
## que se aplican al comprarlos.
@export var activacion: String = ""
## Qué cifra de la mesa cambia el efecto, en pocas palabras («multiplicador», «campanadas»…).
@export var modifica: String = ""

## Descripción con las cifras del catálogo en lugar de {precio}, {usos}, {fichas} y {bono}, para que
## un cambio de balance no deje el texto desfasado.
func efecto() -> String:
	return descripcion.format({"precio": precio, "usos": usos_por_mesa, "fichas": fichas_por_uso, "bono": bono_multiplicador,
		"veces": _veces(usos_por_mesa)})

## Cómo se activa y qué cambia, en una línea: «Automático · multiplicador». Vacío en los servicios.
func modo() -> String:
	match activacion:
		"automatico": return "Automático · %s" % modifica
		"manual": return "Se usa en la mesa · %s" % modifica
	return ""

static func _veces(n: int) -> String:
	return ["ninguna vez", "una vez", "dos veces", "tres veces", "cuatro veces", "cinco veces"][n] if n >= 0 and n <= 5 else "%s veces" % n
