extends RefCounted
## Próximo paso local derivado del plano y la meta vigente, incluso tras omitir una escena.

const DIRECCIONES := {"norte": "del norte", "sur": "del sur", "este": "de la derecha", "oeste": "de la izquierda"}

static func ruta(sala: String, campana: CampanaCasino) -> Dictionary:
	if sala == "entrada":
		return {"tipo": "puerta", "destino": "vestibulo", "texto": "Entra por la puerta principal, al norte."}
	if sala == "vestibulo":
		if not campana.recibida:
			return {"tipo": "anfitriona", "texto": "La anfitriona está en el mostrador, arriba a la derecha."}
		return {"tipo": "puerta", "destino": "pasillo_custodio", "texto": "Cruza la puerta de la derecha hacia la galería."}
	var meta := PlanoGaleria.objetivo(campana)
	if sala == meta:
		if campana.superadas >= CampanaCasino.MESAS.size():
			return {"tipo": "salida", "texto": "Cruza el portón del norte."}
		return {"tipo": "mesa", "texto": "Acércate a la silla frente a la mesa y habla con el crupier."}
	var siguiente := PlanoGaleria.siguiente(campana, sala)
	if not siguiente.is_empty() and campana.puerta_abierta(siguiente):
		return {"tipo": "puerta", "destino": siguiente,
			"texto": "Sigue por la puerta %s." % DIRECCIONES[PlanoGaleria.lado(sala, siguiente)]}
	if PlanoGaleria.PADRE.has(sala):
		return {"tipo": "puerta", "destino": PlanoGaleria.PADRE[sala], "texto": "Vuelve al pasillo por la puerta del sur."}
	return {}
