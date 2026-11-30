class_name EstadoPreparado
extends EstadoMesaBase

func _init(receptor: EstadoMesaBase.Operaciones = null) -> void:
	super(receptor)
	nombre = "preparado"

func iniciar() -> ResultadoAccion:
	return contexto.iniciar.call()
