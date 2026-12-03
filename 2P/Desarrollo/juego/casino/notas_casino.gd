class_name NotasCasino
extends RefCounted
## Notas examinables del guion v4 (sección 11): título y texto de cada sala, sus variantes y la
## escena de novela visual que las muestra. Solo datos y funciones puras.

const NOTAS := {
	"entrada": ["La farola", "Una farola encendida en una calle que ya no existe. No da calor. No da sombra."],
	"vestibulo": ["El reloj detenido", "Todas las agujas señalan la hora a la que llegaste. Bajo el cristal alguien grabó tres ranuras del tamaño de un sello."],
	"tienda": ["La vitrina de humo", "La lámpara atraviesa la lente y dibuja dos rostros en el terciopelo. Uno desaparece cuando la luz toca el cristal. El otro sigue mirándote cuando apagas la lámpara."],
	"custodio": ["El péndulo", "Hay diez muescas en la caja. El péndulo solo avanza cuando alguien empieza una mano. Bajo cada muesca hay un nombre rayado."],
	"recaudador": ["El libro mayor", "Las primeras dos cartas de cada mano figuran como cortesía. Junto a cada petición posterior aparece una ficha de tinta roja. Una página tiene tu nombre en el encabezado y, debajo, otro nombre tachado."],
	"coleccionista": ["El expositor", "Las piezas más valiosas ocupan el estante superior. En caso de empate, la etiqueta lleva la fecha de la última adquisición. Hay una vitrina vacía, limpia, con una etiqueta en blanco."],
	"dueno": ["La inscripción", "El sol está tallado en el suelo, pero la luz que pasa bajo el portón es real. Alrededor del sol hay arañazos. Alguien intentó arrastrarse hasta él."],
	# Segunda nota del vestíbulo y las de los pasillos (I8-01).
	"jugadores": ["Los jugadores", "No levantan la vista. Tienen los dedos de porcelana. Sobre sus mesas, todas las cartas son Máscaras, y algunas Máscaras tienen la cara de quien las juega."],
	"pasillo_custodio": ["El péndulo grande", "Un péndulo de latón cuelga sobre la puerta. No se mueve. En el marco hay rayas, una por cada visitante que entró. Dejas de contar en la trescientas. Las últimas están frescas."],
	"pasillo_recaudador": ["La caja fuerte", "Una caja fuerte empotrada con un rótulo: «Años en depósito». Al apoyar la mano en el metal, se oye dentro un murmullo de muchas voces contando hacia atrás."],
}
## Ilustración de las notas cuyo id no coincide con el de la sala.
const FONDOS_NOTAS := {"pasillo_custodio": "nota_pendulo_grande", "pasillo_recaudador": "nota_caja_fuerte"}
## Variantes del guion: la farola según lo que se habló con el farolero en el prólogo, y el
## reloj del vestíbulo cuando ya tiene sellos ({n}).
const NOTAS_VARIANTES := {
	"entrada_escucho": "La farola del farolero sigue encendida. Bajo su luz, en el empedrado, alguien grabó con una uña: «levántate a tiempo».",
	"entrada_ignacio": "Bajo la luz hay un reloj de bolsillo aplastado, adelantado tres minutos. En la tapa: I. F. Dentro, un retrato tuyo de niño.",
	"vestibulo_sellos": "Hay {n} sellos en las ranuras. Si acercas el oído, oyes un tic cada mucho tiempo. Cada tic suena como un hueso.",
}
## Descripción de cada nota ilustrada. El fondo se carga por id en historia/ilustraciones.
const ILUSTRACIONES_NOTAS := {
	"nota_entrada": "La farola encendida sobre el empedrado vacío, sin calle alrededor: solo niebla y un halo que no proyecta sombra.",
	"nota_entrada_escucho": "El empedrado bajo la farola, con unas palabras grabadas a uña en la piedra.",
	"nota_entrada_ignacio": "Un reloj de bolsillo aplastado bajo la farola, con la tapa abierta: las iniciales I. F. y, dentro, el retrato de un niño.",
	"nota_vestibulo": "La esfera del reloj del vestíbulo de cerca: todas las agujas en la misma hora y tres ranuras vacías bajo el cristal.",
	"nota_vestibulo_sellos": "La misma esfera con sellos encajados en las ranuras; el segundero tiembla, a punto de moverse.",
	"nota_tienda": "La lente de humo bajo la lámpara: dos rostros proyectados en el terciopelo; uno se desvanece y el otro mira al espectador.",
	"nota_custodio": "La caja del péndulo del Custodio con diez muescas y, bajo cada una, un nombre rayado.",
	"nota_recaudador": "Una página del libro mayor: dos líneas de cortesía, fichas de tinta roja y un encabezado con un nombre tachado debajo de otro.",
	"nota_coleccionista": "El estante superior del expositor con sus etiquetas fechadas y, al lado, una vitrina vacía y limpia con la etiqueta en blanco.",
	"nota_dueno": "El sol tallado en el mármol negro, rodeado de arañazos como de uñas, y la línea de luz real bajo el portón.",
	"nota_jugadores": "Una mesa de jugadores de porcelana con la vista baja; todas sus cartas son Máscaras.",
	"nota_pendulo_grande": "El péndulo de latón quieto sobre la puerta y el marco lleno de rayas, las últimas recientes.",
	"nota_caja_fuerte": "Una caja fuerte empotrada con el rótulo «Años en depósito».",
}

static func titulo(sala: String) -> String:
	return str(NOTAS.get(sala, [""])[0])

## La escena de la nota de `sala` según el progreso, o null si la sala no tiene nota.
static func escena(sala: String, campana: CampanaCasino) -> Conversacion:
	if not NOTAS.has(sala):
		return null
	var variante := ""
	match sala:
		"entrada":
			match str(campana.historia.get("farolero", "")):
				"escucho": variante = "entrada_escucho"
				"pregunto_ignacio": variante = "entrada_ignacio"
		"vestibulo":
			if campana.superadas > 0: variante = "vestibulo_sellos"
	var texto: String = NOTAS[sala][1] if variante.is_empty() else str(NOTAS_VARIANTES[variante]).format({"n": mini(campana.superadas, 3)})
	var fondo: String = FONDOS_NOTAS.get(sala, "nota_" + (sala if variante.is_empty() else variante))
	return conversacion_nota(fondo, NOTAS[sala][0], texto)

static func conversacion_nota(fondo: String, titulo_nota: String, texto: String) -> Conversacion:
	var datos := Conversacion.new()
	datos.resource_name = "nota:" + fondo # Clave propia para «Saltar leído» (H-03).
	datos.personajes = {"narrador": {"nombre": ""}}
	datos.fondos = {fondo: {"ruta": "res://historia/ilustraciones/%s.webp" % fondo, "movimiento": "acercar", "descripcion": str(ILUSTRACIONES_NOTAS.get(fondo, titulo_nota))}}
	datos.entradas = [{"ir": "nota"}]
	datos.intervenciones = {"nota": {"personaje": "narrador", "modo": "nvl", "fondo": fondo, "texto": "%s\n%s" % [titulo_nota, texto]}}
	return datos
