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
	# H-09: un interludio por cruce. E3 al volver hacia el vestíbulo; E4 en otro cruce, por los
	# pasillos del fondo; E5 queda para la mesa del Dueño (al_presentar_mesa).
	if campana.superadas >= 3:
		if campana.superadas == 3 and origen == "coleccionista" and not campana.historia.has("decision.m3"):
			return "m3"
		if destino in ["vestibulo", "pasillo_dueno", "dueno"] and not visto(campana, "e3"):
			return "e3"
		if destino in ["pasillo_coleccionista", "pasillo_dueno", "dueno"] and visto(campana, "e3") and not visto(campana, "e4"):
			return "e4"
	return ""

## Tras un interludio, solo E2 encadena otro en el mismo cruce: la oferta de M2 (H-09).
static func encadena(id: String) -> bool:
	return id == "e2"

## E5 se oye al acercarse a la mesa del Dueño, antes de su presentación (H-09).
static func al_presentar_mesa(campana: CampanaCasino, sala: String) -> String:
	if sala == "dueno" and campana.superadas == 3 and visto(campana, "e4") and not visto(campana, "e5"):
		return "e5"
	return ""
