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
	## I10-02: la charla, la elección y la salida de servicio con Vera (guion v6.1, §14.5).
	"d": preload("res://datos/dialogos/final_d.tres"),
}
## Rótulo de cierre de cada final («FIN · …» del guion).
const CIERRES := {
	"a": "Has salido de la Casa.",
	"b": "La Casa tiene un nuevo Dueño.",
	"c": "No entraste. La Casa esperó.",
	"d": "Saliste por la puerta de servicio.",
}
## Elecciones del prólogo que se completan si se salta antes de hacerlas (H-09).
const PROLOGO_POR_DEFECTO := {"motivo": "taller"}
## Elecciones del prólogo que pasan de un intento al siguiente (N-1).
const CLAVES_PROLOGO := ["motivo", "farolero", "farolero_hablo", "quemo_invitacion", "prologo_visto"]
const OFERTA_DE_VUELTA := "oferta_de_vuelta"

## Prólogo abreviado tras una derrota (H-04): empieza en los golpes de la puerta del taller (P2),
## donde están los ecos, y conserva las claves de «Saltar leído» del prólogo completo.
static func prologo_abreviado() -> Conversacion:
	var escena: Conversacion = PROLOGO.duplicate()
	escena.resource_name = PROLOGO.resource_path
	escena.entradas = [{"ir": "p2c_1"}]
	return escena

## El taller de empeños del Gabinete (I10-01, guion §7.5): la Restauradora atiende la vitrina.
## Su conversación (presentación, saludos y tres preguntas, una por sello) y sus líneas de tienda
## por momento, con la misma forma que las reacciones de los crupieres.
const RESTAURADORA: Conversacion = preload("res://datos/dialogos/restauradora.tres")
const TIENDA_TALLER: ReaccionesCrupier = preload("res://datos/reacciones/restauradora_tienda.tres")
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
	# Hay una pregunta de la Restauradora esperando: la siguiente sin responder y con su sello.
	if texto == "restauradora_pendiente":
		for n in range(1, 4):
			if not campana.historia.has("restauradora_pregunta_%s" % n):
				return campana.superadas >= n
		return false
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
		if final_id == "d":
			lineas.append("Vera Ilundain salió contigo por la puerta de servicio.")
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
## Paso del final D que toca al entrar en el Gabinete o hablar con Vera (guion v6.1, §14.5):
## «charla» (preguntas y tres transacciones, con tres sellos; la sombra la comprueba el casino al
## reproducirla), «eleccion» tras M4 con confianza, «rechazo» si se llevó todas las fichas,
## «cierre» si ya eligió irse con ella, o vacío.
static func paso_final_d(campana: CampanaCasino) -> String:
	var h := campana.historia
	if h.has("final.d"):
		return "cierre"
	if campana.superadas < 3:
		return ""
	var m4 := str(h.get("decision.m4", ""))
	var preparada := h.has("restauradora_pregunta_3") and campana.cumple("transacciones>=3")
	if m4 == "todas":
		return "rechazo" if (preparada or h.has("restauradora.confianza")) and not h.has("restauradora.rechazo") else ""
	if h.has("restauradora.confianza"):
		return "eleccion" if m4 in ["propias", "ninguna"] and not campana.ruta_sombra() else ""
	if not preparada or h.has("restauradora.sin_charla") or m4 == "ocupar":
		return ""
	return "charla"

static func final_tras_m4(campana: CampanaCasino) -> String:
	if paso_final_d(campana) == "cierre":
		return "d"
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

## Placa de la Restauradora: «Vera» desde que responde la tercera pregunta (§7.5).
static func nombre_restauradora(campana: CampanaCasino) -> String:
	return "Vera" if campana.historia.has("restauradora_pregunta_3") else "Restauradora"

static var _ultimo_saludo := ""

## Conversación del taller: la presentación la primera vez en el intento; después, un saludo al
## azar sin repetir el anterior, entre los que cumplen su condición («saludo» en el recurso).
static func restauradora(campana: CampanaCasino, azar: RandomNumberGenerator = null) -> Conversacion:
	var escena: Conversacion = RESTAURADORA.duplicate(true)
	escena.resource_name = RESTAURADORA.resource_path
	escena.personajes["restauradora"]["nombre"] = nombre_restauradora(campana)
	if not campana.historia.has("restauradora.presentada"):
		return escena
	var saludos: Array[String] = []
	for id: String in escena.intervenciones:
		var linea: Dictionary = escena.intervenciones[id]
		if linea.has("saludo") and (str(linea.saludo).is_empty() or condicion(str(linea.saludo), "tienda", campana)):
			saludos.append(id)
	if saludos.size() > 1:
		saludos.erase(_ultimo_saludo)
	var indice := azar.randi_range(0, saludos.size() - 1) if azar != null else randi_range(0, saludos.size() - 1)
	_ultimo_saludo = saludos[indice]
	escena.entradas = [{"ir": _ultimo_saludo}]
	return escena

## M1 forzada (I10-05): si Klein toma asiento ante el Recaudador sin haber preguntado por su
## entrada, el Recaudador le lee la página de Ignacio antes del reparto. La página fija
## `historia:garantia` en su primera línea, así que no se repite; al responder, la escena termina
## y llega M1.
static func garantia_forzada() -> Conversacion:
	var base: Conversacion = CRUPIERES["recaudador"]
	var escena: Conversacion = base.duplicate(true)
	escena.resource_name = base.resource_path + "#garantia_forzada"
	escena.entradas = [{"ir": "garantia_forzada"}]
	escena.intervenciones["garantia_forzada"] = {"personaje": "recaudador", "expresion": "neutral",
		"texto": "«Un momento. Antes del reparto, una formalidad. Usted no ha preguntado por el origen de su entrada. Se lo leo igual. Aquí nadie se sienta sin conocer su saldo.»",
		"siguiente": "garantia_1"}
	for respuesta in ["garantia_miente", "garantia_silencio", "garantia_gano"]:
		escena.intervenciones[respuesta].erase("siguiente")
	return escena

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

## Lo que queda de la derrota al saltarla: solo la elección del intento siguiente, que no se omite.
static func eleccion_tras_derrota(relato: Conversacion) -> Conversacion:
	var escena: Conversacion = relato.duplicate()
	escena.entradas = [{"ir": "invitacion"}]
	escena.permite_omitir = false
	return escena

## «Volver ante el Custodio» (I15): la oferta de la anfitriona, sin su charla. Elegir la cierra.
static func oferta_de_vuelta() -> Conversacion:
	var escena := Conversacion.new()
	escena.resource_name = OFERTA_DE_VUELTA
	escena.personajes = ANFITRIONA.personajes
	escena.entradas = [{"ir": "oferta"}]
	var oferta: Dictionary = ANFITRIONA.intervencion("oferta").duplicate(true)
	oferta.opciones = oferta.opciones.filter(func(o: Dictionary) -> bool: return o.has("solicitud"))
	for opcion: Dictionary in oferta.opciones:
		opcion.ir = ""
	escena.intervenciones = {"oferta": oferta}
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
