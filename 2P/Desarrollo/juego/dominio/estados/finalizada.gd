class_name EstadoFinalizada
extends EstadoMesaBase

func _init(receptor: EstadoMesaBase.Operaciones = null) -> void:
	super(receptor)
	nombre = "finalizada"
