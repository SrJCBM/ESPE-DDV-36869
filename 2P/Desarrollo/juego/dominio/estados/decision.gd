class_name EstadoDecision
extends EstadoMesaBase

func _init(receptor: EstadoMesaBase.Operaciones = null) -> void:
	super(receptor)
	nombre = "decision"

func pedir() -> ResultadoAccion:
	return contexto.pedir.call()

func devolver_llave(carta_id: String) -> ResultadoAccion:
	return contexto.devolver_llave.call(carta_id)

func plantarse() -> ResultadoAccion:
	return contexto.plantarse.call()

func usar_lente() -> ResultadoAccion:
	return contexto.usar_lente.call()
