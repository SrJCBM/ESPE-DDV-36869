class_name LecturaNovela
extends RefCounted
## Ritmo de lectura del diálogo (I9-07, separado de DialogoNovela): modo automático, «Saltar
## leído» (también manteniendo Ctrl) y registro de las líneas vistas. No toca nodos: cada
## fotograma `paso` dice qué hacer con la línea, y los cambios de Auto y del salto se avisan con
## señales para que la barra los refleje.

## Segundos entre líneas al saltar.
const PASO_SALTO := 0.06

enum Paso {
	ESCRIBIR, ## Sigue escribiendo la línea a su ritmo.
	ESPERAR, ## Nada que hacer en este fotograma.
	AVANZAR, ## Pasa a la siguiente línea (Auto).
	COMPLETAR, ## Completa la línea y se detiene (salto que llega a una elección).
	SALTAR_LINEA, ## Completa la línea y, si no hay elección, pasa a la siguiente.
}

signal auto_cambiado(activo: bool)
signal salto_cambiado(activo: bool)

## Recibe la clave de una línea y dice si ya se leyó en cualquier intento. Sin ella, todo
## cuenta como leído y el salto llega hasta la próxima elección.
var consulta := Callable()
## Recibe las claves mostradas al cerrar o saltar la escena.
var registrar := Callable()
var auto := false
var saltando := false
var espera := 0.0
var leida := true
var mostradas := PackedStringArray()

## Clave de «Saltar leído» (H-03): recurso, intervención y huella del texto sin formatear. Las
## escenas armadas en código (notas, avisos, derrota por sala) no comparten clave, y una línea
## que cambia en el guion vuelve a contar como nueva.
static func clave(conversacion: Conversacion, id: String) -> String:
	var origen := conversacion.resource_path if not conversacion.resource_path.is_empty() else conversacion.resource_name
	var texto := str(conversacion.intervencion(id).get("texto", ""))
	return "%s#%s#%x" % [origen, id, texto.hash()]

## Al abrir una conversación: sin Auto, sin salto y sin líneas vistas.
func reiniciar() -> void:
	poner_auto(false)
	poner_salto(false)
	mostradas.clear()

## Una línea nueva en pantalla.
func marcar(clave_linea: String) -> void:
	leida = not consulta.is_valid() or bool(consulta.call(clave_linea)) or mostradas.has(clave_linea)
	mostradas.append(clave_linea)
	espera = 0.0

func alternar_auto() -> void:
	poner_auto(not auto)

func alternar_salto() -> void:
	poner_salto(not saltando)

func poner_auto(activo: bool) -> void:
	auto = activo
	espera = 0.0
	auto_cambiado.emit(auto)

func poner_salto(activo: bool) -> void:
	saltando = activo
	espera = 0.0
	salto_cambiado.emit(saltando)

## Detiene el salto sin reiniciar la espera de Auto.
func detener_salto() -> void:
	saltando = false
	salto_cambiado.emit(false)

## Entrega las claves vistas a `registrar` y las olvida.
func registrar_mostradas() -> void:
	if registrar.is_valid() and not mostradas.is_empty():
		registrar.call(mostradas)
	mostradas.clear()

## Qué hacer en este fotograma. `ctrl`: Ctrl mantenido; `espera_linea`: segundos que Auto deja
## leer la línea completa antes de pasar.
func paso(delta: float, ctrl: bool, escribiendo: bool, hay_opciones: bool, espera_linea: float) -> Paso:
	var adelantar := saltando or ctrl
	if adelantar and not leida:
		# Saltar leído: una línea nueva detiene el salto y se lee a su ritmo.
		detener_salto()
		adelantar = false
	if adelantar:
		espera += delta
		if hay_opciones:
			# En una elección el salto se detiene ya, con la línea completa: nunca a medias.
			detener_salto()
			return Paso.COMPLETAR
		if espera >= PASO_SALTO:
			espera = 0.0
			return Paso.SALTAR_LINEA
		return Paso.ESPERAR
	if not escribiendo:
		if auto and not hay_opciones:
			espera += delta
			if espera >= espera_linea:
				return Paso.AVANZAR
		return Paso.ESPERAR
	return Paso.ESCRIBIR
