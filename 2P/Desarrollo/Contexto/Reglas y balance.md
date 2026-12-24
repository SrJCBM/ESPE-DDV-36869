---
tags:
  - balance
---

# Reglas y balance

[Volver al contexto](../CONTEXTO_PROYECTO.md)

La baraja de partida tiene 24 cartas. Las recompensas de las tres primeras mesas permiten añadir una carta entre tres u omitir. La tienda permite retirar y ajustar cartas. La Vela de Racha ×2 cuenta dos veces para la Racha y una vez como Vela para el multiplicador. Las reglas completas y las cifras están en el [catálogo](../Diseno/CATALOGO_JUEGO.md).

El coste central se decidió durante I1. Se gasta una campanada al iniciar una mano. Pedir es gratis en el Custodio y el resto de mesas salvo el Recaudador, que cobra fichas. La tensión proviene del umbral y del valor oculto de las Máscaras. Si el intervalo apunta a una Quiebra, plantarse sigue revelando la carta y resolviendo la mano. Las Llaves elegibles se eligen sobre la carta, se confirman en el sitio y el reemplazo se incorpora a la mano. Tras pedir, solo una Llave recién recibida puede volver a habilitar la devolución, si queda el uso R07. [Reglas y revisiones de I1](../Archivo/I1/REVISION_JUGABILIDAD_I1.md).

La Anfitriona entrega baraja, diez fichas y **un** objeto a elegir entre Lente de humo, Sello del prudente y Moneda mellada. El diseño contempla el coste de oportunidad de revelar una Máscara con la Lente frente al bono de la Corona. El álbum agrupa por palo y valor y protege los valores de Máscaras mientras hay una mano activa.

En I10 se mantuvieron los premios y precios de I9. La simulación encontró que los tres servicios del Gabinete cabían en el saldo de la primera visita con la política de solo servicios. La partida real sigue pendiente para saber si resultan compras atractivas. Las tres transacciones completadas son un requisito del Final D. [Simulación de I10](../ITERACION_10.md#simulación-sobre-la-línea-base-de-i9) · [Final D](../ITERACION_10.md#i10-02--final-d).

Se comparó la variante de Racha con 1.000 semillas por escenario y se mantuvo para el piloto. La auditoría de Kenned observó ventaja del Sello inicial, una combinación Corona y Sello muy fuerte y un salto al Dueño. El bot con Moneda apenas aporta evidencia de su utilidad porque no gasta fichas en esa estrategia. Probar con intervenciones aisladas y las mismas semillas. Los cambios de economía, curva y progreso entre intentos dependen de la observación y la decisión del equipo. [Balance](../BALANCE_CAMPANA.md) · [Validación en I5](../ITERACION_05.md#validación-de-balance) · [Piloto](Piloto%20y%20pr%C3%B3ximos%20cambios.md).

## Corona del riesgo en I15

El estudio de I15 confirma en simulación la ventaja de la Corona. Con 1000 semillas, el bot que solo la compra gana el 69 % de las campañas, frente al 32 % sin compras. Subir el precio a 17 o 19 fichas no lo corrige, porque alcanza para comprarla en la primera visita. Limitarla a tres activaciones por mesa la deja en el 51 %. La recomendación es no cambiar nada hasta contrastarlo con el piloto. [Estudio de la Corona](../ITERACION_15.md#estudio-de-la-corona-i15-p7) · [Resultados del piloto](../RESULTADOS_PILOTO_I14.md).
