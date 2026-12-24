---
tags:
  - evidencia
---

# Auditoría I13 — Gamefeel, Tutorial y UX (La Última Mesa)

[Volver a I13](ITERACION_13.md)

Revisión del estado actual del proyecto (`2P/Desarrollo/juego`) previa a los ajustes de I13, con foco en mesa, cartas, audio, reacciones y experiencia de aprendizaje.

## 1. Gamefeel audiovisual (mesa, cartas, audio)

### Hallazgos
- **Respuestas de audio incompletas en mesa**: los botones principales (`boton_iniciar_pedir`, `boton_plantarse`, `boton_lente`, `boton_desglose`, accesos de cabecera y franja de patrones) no se vinculan a `AudioCasino.vincular_boton`, y al plantarse o perder el intento no se disparan `&"decision"` ni `&"derrota"`.
- **Conteo y combinaciones planos fuera del desglose**: `respuesta_resultado.gd` solo anima el salto de cartas en `Punto exacto`; los demás patrones logrados (`Al filo`, `Racha`, `Ascenso`, `Mano larga`) no tienen pulso ni sonido de conteo ascendente (`&"conteo"` / `&"liquidar"`) ni etiqueta flotante del bono o aporte.
- **Cartas con entrada y revelación sobrias**: `carta_ui.gd` sube 15 px sin rotación/escala sutil de reparto, y la revelación de Máscaras gira sin un destello breve que ancle la vista en el valor recién descubierto.
- **Transiciones y ambiente estáticos**: los modales de mesa (`modal_mesa.gd`) aparecen sin fundido ni escala, y el tapete no comunica visualmente la tensión de última mano, riesgo de quiebra o cierre exitoso/fallido.

### Recomendaciones breves (en alcance I13: `mesa/`, `audio/`, `cartas/`)
1. Conectar los botones de la mesa a `AudioCasino`, reproducir `&"decision"` al plantarse, `&"derrota"` al perder, `&"conteo"`/`&"liquidar"` en la cuenta de puntos y tonos diferenciados al revelar Máscaras o cambiar umbral.
2. Animar combinaciones obtenidas en `franja_patrones.gd` y `respuesta_resultado.gd` (pulso en patrones aplicados, salto breve en cartas cuando hay patrón, pulso en `_puntos` y etiqueta flotante del aporte/bono), siempre respetando `movimiento_reducido`.
3. Añadir micro-rotación/escala al reparto y pulso de luz al voltear Máscaras en `carta_ui.gd`, más feedback táctil en botones de acción.
4. Añadir transición suave de apertura en `modal_mesa.gd` y un marco/viñeta ambiental reactivo sobre el tapete según tensión (última campanada, quiebra segura, victoria/derrota).

## 2. Tutorial y consejos en contexto (solo recomendación; fuera de alcance de edición)

### Hallazgos
- **Base sólida**: `Consejos` y `GloboConsejo` son concisos, no roban el foco y `Consultas.reglas_iniciales` presenta bien los cuatro palos antes de la primera mano con el Custodio.
- **Vacíos de cobertura**: no existen consejos contextuales para **Lente de Humo** (cuando el jugador ya tiene lentes y aparece una Máscara) ni para el botón **Ver desglose** tras la primera mano puntuada.
- **Colisión de prioridad en la primera mano**: si el reparto inicial trae una Máscara y una Llave, solo se muestra `"mascara"` y `"llave"` queda diferido a una mano posterior.
- **Desaparición abrupta**: el globo se oculta al instante en la siguiente acción; un jugador rápido puede perder `"quiebra"` o `"patron"` antes de leerlo.

### Recomendaciones breves (para el responsable de `casino/` y tutorial)
1. Agregar consejos `lente` (al tener `campana.lentes > 0` con Máscaras ocultas) y `desglose` (tras la primera mano resuelta con patrones).
2. Añadir un aviso discreto o breve periodo de gracia visual en `GloboConsejo` para consejos de resolución (`quiebra`, `patron`) y opción en el libro/menú para repasar consejos ya vistos.
3. Si se muestran varios conceptos en la primera mano, priorizar la pista de texto inferior para el segundo concepto sin solapar globos.

## 3. UX, reacciones contextualizadas y legibilidad

### Hallazgos
- **Reacciones sin diferenciación tonal**: `BocadilloCrupier` usa el mismo borde y fundido lineal para una broma neutra, una Quiebra o un Punto exacto, sin gesto de entrada contextual.
- **Jerarquía de riesgo en la lectura**: durante la decisión, `_explicacion` y `_lectura` mantienen color `MUTED`/`MARFIL` incluso con umbral exacto, margen crítico (`<= 2`) o quiebra segura (`minimo > umbral`).
- **Progreso y cierre**: la barra del boleto y `_titulo_estado` no refuerzan con color semántico la cercanía a la meta (`>= 85 %`), la victoria ni la derrota; la placa de modificador (`_insignia`) y `_efecto` en cartas compactas tienen bajo contraste relativo.

### Recomendaciones breves
1. Clasificar cada disparador en `ReaccionesCrupier.tono(id)` (`triunfo`, `tension`, `misterio`, `neutral`) y reflejarlo en borde/acento y entrada suave de `BocadilloCrupier` (estático en movimiento reducido).
2. Colorear semánticamente la lectura de riesgo (`_lectura`/`_explicacion`), el estado final (`_titulo_estado`) y la barra del boleto al acercarse o alcanzar la meta.
3. Reforzar contraste de `_insignia` y `_efecto` en `carta_ui.gd` usando el acento del palo y mayor claridad en estado activo/seleccionado.
