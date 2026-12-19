extends RefCounted
## Traduce la vista pública a explicaciones breves; no evalúa cartas ocultas.

static func resultado(vista: VistaPublicaMesa) -> Dictionary:
	var mano := vista.ultima_mano
	if mano == null:
		return {"formula": "", "detalle": "", "completo": ""}
	var total: int = int(mano.total)
	var umbral: int = int(vista.umbral)
	if mano.quiebra:
		return {"formula": "Quiebra · %s supera %s" % [total, umbral],
			"detalle": "Esta mano no suma puntos.", "completo": "Superaste el umbral por %s." % (total - umbral)}
	# A primera vista, el aporte y los patrones obtenidos; la fórmula queda en «Ver desglose».
	var partes := PackedStringArray()
	var bonos: Dictionary = mano.bonos
	for nombre in mano.patrones:
		partes.append("%s +%s" % ["Exacto" if nombre == "Punto exacto" else nombre, int(bonos.get(nombre, 0))])
	partes.append_array(objetos_activados(mano))
	var completo := "%s × %s = %s" % [total, mano.multiplicador, mano.puntos]
	return {"formula": "+%s puntos" % mano.puntos,
		"detalle": " · ".join(partes), "completo": completo}

## I7-11: qué objetos actuaron solos en la mano resuelta, para que se note que funcionaron.
static func objetos_activados(mano: VistaPublicaMesa.Resultado) -> PackedStringArray:
	var partes := PackedStringArray()
	if mano == null: return partes
	if mano.corona > 0: partes.append("Corona +%s mult." % mano.corona)
	if mano.prudente > 0: partes.append("Sello +%s campanada" % mano.prudente)
	if mano.moneda > 0: partes.append("Moneda +%s fichas" % mano.moneda)
	return partes

## Regla del crupier aplicada a la mano en curso, para leerla sin abrir la ayuda.
## texto: placa bajo el retrato (vacía si la mesa no tiene regla especial). nota: línea junto al umbral.
static func regla(vista: VistaPublicaMesa) -> Dictionary:
	var nota := ""
	var umbral: int = int(vista.umbral)
	var siguiente: int = int(vista.umbral_siguiente)
	var anterior: int = int(vista.umbral_anterior)
	match str(vista.mesa):
		"recaudador":
			return {"texto": "Cada carta que pides tras el reparto cuesta 1 ficha. Saldo: %s." % vista.saldo, "nota": nota}
		"coleccionista":
			var retenidas: int = int(vista.retenidas)
			return {"texto": "Al cerrar cada mano se queda tu carta más alta hasta el final de la mesa. Retenidas: %s." % retenidas, "nota": nota}
		"dueno":
			if vista.terminado:
				return {"texto": "El umbral bajó uno por cada mano cerrada sin Quiebra.", "nota": nota}
			if vista.fase == "decision":
				var texto := ""
				if anterior > umbral: texto = "El umbral bajó de %s a %s. " % [anterior, umbral]
				elif anterior == umbral and siguiente < umbral: texto = "El umbral sigue en %s: tu última mano fue Quiebra. " % umbral
				if siguiente < umbral:
					texto += "Si cierras esta mano sin Quiebra, bajará a %s." % siguiente
					nota = "Baja a %s sin Quiebra." % siguiente
				else:
					texto += "El umbral ya está en su mínimo: %s." % umbral
					nota = "Mínimo alcanzado."
				return {"texto": texto, "nota": nota}
			if anterior < 0:
				return {"texto": "Empieza en %s y baja uno por cada mano que cierres sin Quiebra, hasta 17." % siguiente, "nota": "Baja sin Quiebra."}
			if siguiente < anterior:
				return {"texto": "Tu próxima mano tendrá umbral %s: baja de %s." % [siguiente, anterior], "nota": "Próxima mano: %s." % siguiente}
			if siguiente > 17:
				return {"texto": "La Quiebra no baja el umbral: tu próxima mano sigue en %s." % siguiente, "nota": "Próxima mano: %s." % siguiente}
			return {"texto": "El umbral se mantiene en su mínimo: %s." % siguiente, "nota": "Mínimo alcanzado."}
	return {"texto": "", "nota": nota}

static func pista(vista: VistaPublicaMesa) -> String:
	if vista.terminado:
		var resumen := vista.resumen_intento
		var manos: int = int(resumen.manos)
		var validas: int = int(resumen.validas)
		var quiebras: int = int(resumen.quiebras)
		var cuenta := "%s %s · %s %s · %s %s" % [manos, "mano" if manos == 1 else "manos",
			validas, "válida" if validas == 1 else "válidas", quiebras, "Quiebra" if quiebras == 1 else "Quiebras"]
		# I7-11: la derrota dice qué se acabó y cuánto faltó (el piloto la leyó como otra pérdida).
		if not vista.victoria:
			return "Sin campanadas: faltaron %s puntos · %s" % [maxi(0, int(vista.meta) - int(vista.puntos)), cuenta]
		return cuenta
	if vista.fase != "decision":
		if vista.cartas.is_empty():
			return "Inicia una mano: dos cartas, una campanada."
		var faltan := vista.meta - vista.puntos
		if vista.campanadas <= 0 or faltan <= 0:
			return ""
		if vista.campanadas == 1:
			return "Última mano · Te falta 1 punto" if faltan == 1 else "Última mano · Te faltan %d puntos" % faltan
		var ritmo := ceili(float(faltan) / vista.campanadas)
		return "Restan %d pts en %d manos · Objetivo medio: %d pts/mano" % [faltan, vista.campanadas, ritmo]
	var intervalo := vista.intervalo
	if int(intervalo.minimo) > int(vista.umbral):
		return "Quiebra segura. Cambia una Llave o plántate." if not vista.llaves_disponibles.is_empty() else "Quiebra segura. Plántate para revelar y cerrar."
	if vista.comision:
		return "Pedir cuesta 1 ficha · Saldo: %d → %d" % [vista.saldo, vista.saldo - 1] if vista.saldo > 0 else "Sin fichas para la comisión. Puedes plantarte."
	if not vista.acciones.pedir:
		return "No quedan cartas disponibles. Plántate para cerrar la mano."
	if int(vista.campanadas) == 0:
		return "Última mano: puedes pedir gratis o plantarte."
	var llaves: Array = vista.llaves_disponibles
	# Tutorial de la regla R07 en la mesa de aprendizaje (el Custodio o la práctica): al repartir
	# vale cualquier Llave inicial; tras pedir, solo la que acaba de llegar.
	if not llaves.is_empty() and str(vista.mesa) in ["", "custodio"]:
		if vista.cartas.size() == 2:
			return "Puedes cambiar una de tus dos Llaves iniciales, solo una y antes de pedir." if llaves.size() > 1 else "Puedes cambiar tu Llave inicial antes de pedir o plantarte."
		return "Acabas de recibir una Llave: solo esa puede cambiarse, y antes de volver a pedir."
	if vista.numero_mano == 1 and not llaves.is_empty():
		return "Puedes cambiar una Llave antes de pedir o plantarte."
	if int(intervalo.ocultas) > 0:
		return "Plantarte revela las Máscaras y cierra la mano."
	return "Pedir es gratis; si te pasas, esta mano no suma."

static func patron(vista: VistaPublicaMesa, indice: int) -> Dictionary:
	var filas: Array = vista.patrones_visibles
	if indice < 0 or indice >= filas.size(): return {"indices": [], "texto": ""}
	var fila: VistaPublicaMesa.Patron = filas[indice]
	var cartas: Array = vista.cartas
	var indices: Array[int] = []
	var primero: int = maxi(0, cartas.size() - 3) if fila.nombre == "Racha" else 0
	for i in range(primero, cartas.size()): indices.append(i)
	var umbral: int = int(vista.umbral)
	var frases := {
		"Punto exacto": "Exacto · suma exactamente %s." % umbral,
		"Al filo": "Al filo · suma %s, uno por debajo del umbral." % (umbral - 1),
		"Ascenso": "Ascenso · toda la mano de menor a mayor, con 3 cartas o más.",
		"Mano larga": "Mano larga · conserva 5 cartas o más sin superar %s." % umbral,
		"Racha": "Racha · las últimas 3 cartas del mismo palo.",
	}
	var texto: String = frases.get(fila.nombre, "")
	if fila.estado == "anulado": texto += " Sin bono: Quiebra segura."
	elif fila.estado == "pendiente" or (fila.estado == "activo" and fila.condicionado):
		texto += " Por confirmar al revelar."
	return {"indices": indices, "texto": texto}

## Patrón que conviene ver junto a la mano mientras se decide (I6-04): uno activo o uno al que
## le falta un paso, como «Mano larga · 4/5». Vacío si ninguno ayuda a decidir.
static func patron_cercano(vista: VistaPublicaMesa) -> String:
	if vista.fase != "decision":
		return ""
	var filas: Array = vista.patrones_visibles
	for fila in filas:
		if fila.estado == "activo" and not fila.condicionado:
			return "%s · activo" % fila.nombre
	var formato_progreso := RegEx.create_from_string("(\\d+)/(\\d+)")
	for fila in filas:
		if fila.estado in ["activo", "pendiente", "inactivo", "anulado"]:
			continue
		var cuenta := formato_progreso.search(str(fila.detalle))
		if cuenta != null and int(cuenta.get_string(2)) - int(cuenta.get_string(1)) == 1:
			return "%s · %s/%s" % [fila.nombre, cuenta.get_string(1), cuenta.get_string(2)]
	return ""

static func progreso(fila: VistaPublicaMesa.Patron) -> String:
	if fila.estado == "anulado": return "Sin bono"
	if fila.estado == "activo":
		return str(fila.detalle).get_slice(" ", 0) + " · al revelar" if fila.condicionado else "Activo"
	if fila.estado == "pendiente": return "Por revelar"
	if fila.estado == "inactivo": return "No se cumple"
	return str(fila.detalle).replace(" cartas", "").replace(" subiendo", "").replace(" del palo", "")
