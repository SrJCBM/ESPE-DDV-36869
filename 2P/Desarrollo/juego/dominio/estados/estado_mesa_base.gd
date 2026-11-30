class_name EstadoMesaBase
extends RefCounted

## Operaciones que el controlador pone a disposición de los estados.
class Operaciones:
	var iniciar: Callable
	var pedir: Callable
	var devolver_llave: Callable
	var plantarse: Callable
	var usar_lente: Callable

var contexto: Operaciones
var nombre: String = "base"

func _init(receptor: Operaciones = null) -> void:
	contexto = receptor

func iniciar() -> ResultadoAccion:
	return ResultadoAccion.rechazar("No puedes iniciar en esta fase.")

func pedir() -> ResultadoAccion:
	return ResultadoAccion.rechazar("No puedes pedir en esta fase.")

func devolver_llave(_carta_id: String) -> ResultadoAccion:
	return ResultadoAccion.rechazar("No puedes devolver una Llave en esta fase.")

func plantarse() -> ResultadoAccion:
	return ResultadoAccion.rechazar("No hay una mano pendiente de resolver.")

func usar_lente() -> ResultadoAccion:
	return ResultadoAccion.rechazar("Solo puedes usar la Lente durante una decisión.")
