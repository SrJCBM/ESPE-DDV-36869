extends ComandoMesa

func ejecutar(receptor: EstadoMesaBase) -> ResultadoAccion:
	return receptor.usar_lente()
