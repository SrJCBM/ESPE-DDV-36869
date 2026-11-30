extends RefCounted
## Selecciona los interludios según el progreso. Casino conserva la navegación y el guardado.

const ESCENAS := {
	"e1": preload("res://datos/dialogos/e1.tres"),
	"e2": preload("res://datos/dialogos/e2.tres"),
	"e3": preload("res://datos/dialogos/e3.tres"),
	"e4": preload("res://datos/dialogos/e4.tres"),
	"e5": preload("res://datos/dialogos/e5.tres"),
	"m1": preload("res://datos/dialogos/m1.tres"),
	"m2": preload("res://datos/dialogos/m2.tres"),
	"m3": preload("res://datos/dialogos/m3.tres"),
	"m4": preload("res://datos/dialogos/m4.tres"),
}

static func visto(campana: CampanaCasino, id: String) -> bool:
	return campana.historia.has("i7." + id)

static func al_cruzar(campana: CampanaCasino, origen: String, destino: String) -> String:
	if campana.superadas >= 1 and not visto(campana, "e1") and destino in ["vestibulo", "pasillo_recaudador"]:
		return "e1"
	if campana.superadas >= 2 and destino in ["pasillo_recaudador", "pasillo_coleccionista"]:
		if not visto(campana, "e2"):
			return "e2"
		if campana.superadas == 2 and not campana.historia.has("decision.m2"):
			return "m2"
	if campana.superadas >= 3:
		if campana.superadas == 3 and origen == "coleccionista" and not campana.historia.has("decision.m3"):
			return "m3"
		if destino in ["vestibulo", "pasillo_dueno", "dueno"]:
			if not visto(campana, "e3"):
				return "e3"
			if not visto(campana, "e4"):
				return "e4"
		if destino in ["pasillo_dueno", "dueno"] and not visto(campana, "e5"):
			return "e5"
	return ""
