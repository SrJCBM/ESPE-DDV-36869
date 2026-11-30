class_name Palos
extends RefCounted
## Identificadores de los cuatro palos. Usar estas constantes evita que una errata pase desapercibida.

const VELAS := "velas"
const LLAVES := "llaves"
const RELOJES := "relojes"
const MASCARAS := "mascaras"
const TODOS: Array[String] = [VELAS, LLAVES, RELOJES, MASCARAS]
const NOMBRES := {VELAS: "Velas", LLAVES: "Llaves", RELOJES: "Relojes", MASCARAS: "Máscaras"}
const EFECTOS := {
	VELAS: "Cada Vela conservada suma +1 al multiplicador, siempre que la mano no quiebre.",
	LLAVES: "Puedes devolver una Llave elegible para recibir otra carta gratis. Solo una vez por mano; el reemplazo se añade al final.",
	RELOJES: "Su valor efectivo es el impreso menos uno, con mínimo uno. Pedirlo es gratis en campanadas, igual que las demás cartas.",
	MASCARAS: "Su valor permanece oculto hasta plantarte. El intervalo usa de 1 a 10 por Máscara y no predice el valor real.",
}

static func efecto(palo: String, rasgo := "") -> String:
	var texto: String = EFECTOS.get(palo, "")
	if rasgo == CartaEnPartida.RASGO_RACHA_DOBLE:
		texto += " Esta Vela cuenta como dos cartas para Racha; para el umbral vale lo impreso."
	return texto

static func es_valido(palo: String) -> bool:
	return TODOS.has(palo)
