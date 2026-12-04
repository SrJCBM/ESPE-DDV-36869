class_name GuionCasino
extends RefCounted
## Guion del casino como datos (I5-10, guion v4): conversaciones de la anfitriona, los
## crupieres y los visitantes, y las funciones puras que las adaptan al progreso de la campaña.
## El casino decide cuándo abrir cada una; aquí solo se decide qué dicen.

const ANFITRIONA: Conversacion = preload("res://datos/dialogos/anfitriona.tres")
const PROLOGO: Conversacion = preload("res://datos/dialogos/prologo.tres")
const LLEGADA: Conversacion = preload("res://datos/dialogos/llegada_vestibulo.tres")
const DERROTA: Conversacion = preload("res://datos/dialogos/derrota_v5.tres")
## Finales del guion v5 (§14), I8: A y B tras la oferta del Dueño; C al volver a casa sin
## entregar la invitación.
const FINALES := {
	"a": preload("res://datos/dialogos/final_a.tres"),
	"b": preload("res://datos/dialogos/final_b.tres"),
	"c": preload("res://datos/dialogos/final_c.tres"),
}
## Rótulo de cierre de cada final («FIN · …» del guion).
const CIERRES := {
	"a": "Has salido de la Casa.",
	"b": "La Casa tiene un nuevo Dueño.",
	"c": "No entraste. La Casa esperó.",
}
## Elecciones del prólogo que se completan si se salta antes de hacerlas (H-09).
const PROLOGO_POR_DEFECTO := {"motivo": "taller"}
## Elecciones del prólogo que pasan de un intento al siguiente (N-1).
const CLAVES_PROLOGO := ["motivo", "farolero", "farolero_hablo", "quemo_invitacion", "prologo_visto"]

## Prólogo abreviado tras una derrota (H-04): empieza en los golpes de la puerta del taller (P2),
## donde están los ecos, y conserva las claves de «Saltar leído» del prólogo completo.
static func prologo_abreviado() -> Conversacion:
	var escena: Conversacion = PROLOGO.duplicate()
	escena.resource_name = PROLOGO.resource_path
	escena.entradas = [{"ir": "p2c_1"}]
	return escena

## La anfitriona en la vitrina (guion §7.4): una línea al abrirla, sin repetir la anterior, otra
## al comprar y otra cuando faltan fichas.
const TIENDA_APERTURA := [
	"Mira sin prisa. Las fichas no se cobran en años; las campanadas sí.",
	"Retirar una carta también es una decisión. Y si es una Máscara, quizá un favor.",
	"La Corona premia a quien se planta sin saber lo que tiene. Así ganó el Dueño su noche.",
	"Todo lo de esta vitrina perteneció a alguien. Ninguno vino a reclamarlo.",
	"Todo tiene precio. Hasta lo que te regalé.",
]
const TIENDA_COMPRA := ["Anotado.", "Que te dure más que a su último dueño.", "Bien."]
const TIENDA_SIN_SALDO := "Te faltan fichas. La Casa no fía. Para eso está el Recaudador, y su interés es otro."
const CRUPIERES := {
	"custodio": preload("res://datos/dialogos/custodio.tres"),
	"recaudador": preload("res://datos/dialogos/recaudador.tres"),
	"coleccionista": preload("res://datos/dialogos/coleccionista.tres"),
	"dueno": preload("res://datos/dialogos/dueno.tres"),
}
const RECUERDOS := {
	"custodio": preload("res://datos/dialogos/fb_campanario.tres"),
	"recaudador": preload("res://datos/dialogos/fb_deuda_muerto.tres"),
	"coleccionista": preload("res://datos/dialogos/fb_habitacion_cristal.tres"),
	"dueno": preload("res://datos/dialogos/fb_apuesta_alba.tres"),
}
const VISITANTES := {
	"amparo": preload("res://datos/dialogos/amparo.tres"),
	"tobias": preload("res://datos/dialogos/tobias.tres"),
	"benavides": preload("res://datos/dialogos/benavides.tres"),
}
## Nombre del protagonista hasta que el jugador pueda elegirlo.
const PROTAGONISTA := {"nombre": "Klein", "apellido": "Moretti"}

## Condiciones de los diálogos: las de la campaña y «mesa_superada» para el crupier de `sala`.
static func condicion(texto: String, sala: String, campana: CampanaCasino) -> bool:
	# «a&b»: se cumplen todas (p. ej., el saludo de llegada con ecos).
	if texto.contains("&"):
		for parte in texto.split("&"):
			if not condicion(parte, sala, campana):
				return false
		return true
	if texto.begins_with("no:") and texto.trim_prefix("no:").begins_with("intentos>="):
		return not condicion(texto.trim_prefix("no:"), sala, campana)
	# Ecos de la repetición (guion §3): los intentos perdidos se guardan fuera de la partida.
	if texto.begins_with("intentos>=") and texto.trim_prefix("intentos>=").is_valid_int():
		return AjustesJuego.intentos() >= int(texto.trim_prefix("intentos>="))
	if texto == "ruta_sombra":
		return campana.ruta_sombra()
	if texto == "mesa_superada":
		var mesa_actual := CampanaCasino.MESAS.find(sala)
		return mesa_actual >= 0 and mesa_actual < campana.superadas
	if texto == "historia:lore.garantia":
		return campana.cumple(texto) or campana.cumple("historia:garantia")
	return campana.cumple(texto)

## Resumen del viaje bajo el rótulo «FIN» (I8-11): quién firmó, cuánto costó la noche, qué fue de
## Ignacio y qué ruta tomó. Solo cuenta lo que ocurrió; el final C no llegó a ninguna mesa.
static func resumen_final(campana: CampanaCasino, final_id: String) -> String:
	var lineas := notas_final(campana, final_id)
	if final_id != "c":
		var nombre := formatear("{nombre} {apellido}", "", campana)
		lineas.insert(0, "%s · %s campanadas gastadas · %s de 4 sellos." % [nombre, campana.gastadas, campana.superadas])
	return "\n".join(lineas)

static func notas_final(campana: CampanaCasino, final_id: String) -> PackedStringArray:
	var nombre := formatear("{nombre} {apellido}", "", campana)
	var noche := AjustesJuego.intentos() + 1
	var lineas := PackedStringArray()
	if final_id == "c":
		lineas.append("%s no presentó la invitación." % nombre)
		lineas.append("La silla de la última mesa sigue vacía.")
	else:
		var destino := str(campana.historia.get("ignacio.destino", ""))
		var ignacio := {"liberado": "Ignacio Ferrer descansa: su Máscara es polvo blanco.",
			"en_la_baraja": "Ignacio Ferrer viaja en tu baraja.",
			"vitrina": "Ignacio Ferrer sigue tras el cristal de la Coleccionista."}
		if ignacio.has(destino):
			lineas.append(ignacio[destino])
		lineas.append("Ruta de sombra." if campana.ruta_sombra() else "Ruta del alba.")
	lineas.append("Noche número %s." % noche if noche > 1 else "Primera noche.")
	return lineas

## Marcas del guion: el nombre del protagonista, el saludo según el tono y las cifras de la mesa.
static func formatear(texto: String, sala: String, campana: CampanaCasino) -> String:
	var marcas := PROTAGONISTA.duplicate()
	if not campana.nombre.is_empty():
		marcas["nombre"] = campana.nombre
	if not campana.apellido.is_empty():
		marcas["apellido"] = campana.apellido
	marcas["campanadas_gastadas"] = campana.gastadas
	# La anfitriona saluda según el tono de la primera respuesta (guion 7.3).
	var tono := str(campana.historia.get("tono", ""))
	marcas["saludo"] = str(ANFITRIONA.intervencion("saludo_" + tono).get("texto", "")) if not tono.is_empty() else ""
	var regla: ReglaMesa = CampanaCasino.MESAS_CAMPANA.de(sala) if CampanaCasino.MESAS.has(sala) else null
	if regla != null:
		marcas.merge({"umbral": regla.umbral, "meta": regla.meta, "campanadas": campana.campanadas_de_regla(sala)})
	return texto.format(marcas)

## Final que corresponde a la decisión del Dueño: B si tomó su lugar, A en los demás casos.
static func final_tras_m4(campana: CampanaCasino) -> String:
	return "b" if campana.historia.get("decision.m4", "") == "ocupar" else "a"

## Línea del crupier de `sala` para la victoria o la derrota, o vacío.
static func linea_crupier(id: String, sala: String, campana: CampanaCasino) -> String:
	var conversacion: Conversacion = CRUPIERES.get(sala)
	if conversacion == null:
		return ""
	# Sigue la cadena de `siguiente` (con sus condiciones): la victoria de la Coleccionista y la
	# del Dueño continúan en otra línea del guion (I8-01).
	var partes := PackedStringArray()
	var actual := id
	var evaluar := func(texto: String) -> bool: return condicion(texto, sala, campana)
	for _paso in range(4):
		var texto := str(conversacion.intervencion(actual).get("texto", ""))
		if texto.is_empty():
			break
		partes.append(texto)
		actual = conversacion.siguiente(actual, evaluar)
		if actual.is_empty():
			break
	return formatear(" ".join(partes), sala, campana)

## Conversación de un visitante con los retratos de la etapa que corresponde al progreso.
static func visitante(id: String, superadas: int) -> Conversacion:
	var base: Conversacion = VISITANTES.get(id)
	if base == null:
		return null
	var encuentro: Conversacion = base.duplicate(true)
	encuentro.resource_name = base.resource_path
	var etapa := mini(superadas + 1, 3)
	var personaje: Dictionary = encuentro.personajes[id]
	personaje.retrato = "res://historia/retratos/%s_neutral_p%s.webp" % [id, etapa]
	personaje.expresiones = "res://historia/retratos/%s_%%s_p%s.webp" % [id, etapa]
	return encuentro

## Aviso breve de exploración, sin hablante.
static func aviso_puerta(titulo: String, mensaje: String) -> Conversacion:
	var aviso := Conversacion.new()
	aviso.resource_name = "aviso:" + titulo
	aviso.entradas = [{"ir": "aviso"}]
	aviso.intervenciones = {"aviso": {"texto": mensaje}}
	return aviso

## La revisita al crupier tras volver de su recuerdo.
static func revisita(jefe: String) -> Conversacion:
	var conversacion: Conversacion = CRUPIERES[jefe].duplicate()
	conversacion.resource_name = CRUPIERES[jefe].resource_path
	conversacion.entradas = [{"ir": "pos_fin_recuerdo"}]
	return conversacion

## Escena de derrota con el crupier de `sala` y, si la hay, la imagen de la última mesa.
static func derrota(sala: String, campana: CampanaCasino, ultima_mesa: Image) -> Conversacion:
	var escena: Conversacion = DERROTA.duplicate(true)
	escena.resource_name = "%s@%s" % [DERROTA.resource_path, sala] # «Saltar leído» por sala (H-03).
	var jefe: Conversacion = CRUPIERES[sala]
	var pistas := {
		"custodio": "Señor, pruebe a buscar el umbral justo. Esas manos le compran otro turno de campana.",
		"recaudador": "Cada carta extra tiene un precio. Si la mano ya puntúa, a veces lo más barato es plantarse.",
		"coleccionista": "Si una Máscara está oculta, cuente también con que valga diez. Una Lente de humo le dirá cuánto vale en realidad.",
		"dueno": "En la última mesa, una sola mano puede quedarse corta. Mire qué patrones ya suma antes de arriesgar otra campanada.",
	}
	escena.intervenciones.pista.texto = pistas[sala]
	escena.personajes.jefe = jefe.personajes[sala].duplicate()
	escena.intervenciones.inicio.texto = linea_crupier("derrota", sala, campana)
	escena.fondos.mesa.ruta = "res://casino/arte/%s.webp" % sala
	if ultima_mesa != null and not ultima_mesa.is_empty():
		escena.fondos.mesa.textura = ImageTexture.create_from_image(ultima_mesa)
	return escena

## Las opciones de la oferta inicial muestran el icono y el efecto del catálogo de la tienda.
static func describir_opcion(opcion: Dictionary) -> Dictionary:
	var solicitud := str(opcion.get("solicitud", ""))
	if not solicitud.begins_with("objeto_inicial:"):
		return {}
	var producto := CampanaCasino.TIENDA.buscar(solicitud.trim_prefix("objeto_inicial:"))
	if producto == null:
		return {}
	return {"icono": "res://casino/arte/objeto_%s.webp" % producto.id, "detalle": "%s. %s" % [producto.modo(), producto.efecto()]}
