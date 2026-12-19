extends RefCounted
## Versión breve de la entrada. Reutiliza las opciones y solicitudes del guion principal.

static func prologo() -> Conversacion:
	var original := GuionCasino.PROLOGO
	var escena := Conversacion.new()
	escena.resource_name = "prologo_casual"
	escena.personajes = original.personajes
	escena.fondos = original.fondos
	escena.entradas = [{"ir": "motivo"}]
	var motivos: Array = original.intervencion("p3_motivo").opciones.duplicate(true)
	for opcion: Dictionary in motivos:
		opcion.ir = "farolero"
	var farolero: Array = original.intervencion("p4_farolero").opciones.duplicate(true)
	farolero[0].ir = "escucho"
	farolero[1].ir = "pregunto"
	farolero[2].ir = "llegada"
	escena.intervenciones = {
		"motivo": {"personaje": "narrador", "modo": "nvl", "fondo": "taller_ferrer",
			"texto": "Ignacio Ferrer ha desaparecido. En su taller, una invitación promete pagar las deudas si sobrevives a las mesas de la Casa. ¿Por qué vas?",
			"opciones": motivos},
		"farolero": {"personaje": "narrador", "modo": "nvl", "pagina_nueva": true, "fondo": "cg_farolero",
			"texto": "Un farolero te aguarda en la niebla, junto al casino.", "opciones": farolero},
		"escucho": {"personaje": "narrador", "modo": "nvl", "pagina_nueva": true,
			"texto": "El farolero te advierte que la Casa lleva la cuenta de cada campanada.",
			"solicitud": "historia:farolero_hablo", "siguiente": "llegada"},
		"pregunto": {"personaje": "narrador", "modo": "nvl", "pagina_nueva": true,
			"texto": "El farolero recuerda haber visto a Ignacio cruzar esas puertas.",
			"solicitud": "historia:farolero_hablo", "siguiente": "llegada"},
		"llegada": {"personaje": "narrador", "modo": "nvl", "pagina_nueva": true,
			"texto": "La Casa te espera. Entra por la puerta principal y entrega la invitación a la anfitriona.",
			"solicitud": "historia:prologo_visto"},
	}
	return escena

static func recepcion() -> Conversacion:
	var original := GuionCasino.ANFITRIONA
	var escena: Conversacion = original.duplicate(true)
	escena.resource_name = "recepcion_casual"
	escena.entradas = [{"ir": "recepcion_casual"}]
	escena.intervenciones["recepcion_casual"] = {"personaje": "anfitriona",
		"texto": "«Tu invitación. Entrégamela y te daré una baraja, diez fichas y una pieza para el camino.»",
		"opciones": [{"texto": "Entregar la invitación", "ir": "oferta"}, {"texto": "Volver", "ir": ""}]}
	escena.intervenciones.oferta.solicitud = "historia:tono=cortes"
	for id in ["entrega_lente", "entrega_prudente", "entrega_moneda"]:
		escena.intervenciones[id].siguiente = "ruta_casual"
	escena.intervenciones["ruta_casual"] = {"personaje": "anfitriona",
		"texto": "«La Casa ya cerró la puerta. Busca al Custodio por el pasillo de la derecha. Cada campanada será un año tuyo.»"}
	return escena

static func custodio(original: Conversacion) -> Conversacion:
	var escena: Conversacion = original.duplicate(true)
	escena.resource_name = "custodio_casual"
	escena.entradas = [{"ir": "asiento"}]
	escena.intervenciones.asiento.texto = "«Tienes {campanadas} campanadas. Cada mano cuesta una. Pide o plántate. Si pasas de {umbral}, sumas cero. Llega a {meta} puntos para ganar mi sello.»"
	return escena

## Conservar las ramas y opciones de los interludios que dependen del viaje.
static func interludio(id: String, original: Conversacion) -> Conversacion:
	if not id.begins_with("e"):
		return original
	var escena: Conversacion = original.duplicate(true)
	escena.resource_name = "%s_casual" % id
	var lineas := escena.intervenciones
	match id:
		"e1":
			lineas.inicio.texto = "Un solo tic. En el reflejo del reloj encuentro canas que ayer no tenía."
			lineas.inicio.siguiente = "leonor"
		"e2":
			lineas.inicio.texto = "En sueños vuelvo al hospicio. Ignacio me elige por las manos y pregunta cuánto le pagarán por llevarme."
			lineas.inicio.siguiente = "despertar"
		"e3":
			lineas.inicio.siguiente = "nombre"
			lineas.precio.texto = "El Dueño apostó la noche para que yo siguiera viva. Si lo vences, amanece y yo muero."
		"e4":
			lineas.alba.siguiente = "verdad_minuto"
			lineas.verdad_minuto.texto = "La Casa me paga un minuto de vista por cada persona que guío hasta aquí, si logra salir. Nadie ha salido."
			lineas.dueno.siguiente = "mascara"
		"e5":
			lineas.inicio.texto = "Las Máscaras susurran sus nombres. En el reflejo del candelabro veo a un viejo con mi chaleco."
			lineas.inicio.siguiente = lineas.reflejo.siguiente
	return escena
