# Huerto (nombre provisional)

App de móvil con widget: un huerto cozy en pixel art que crece según el tiempo real de la ubicación que elija el jugador. El widget enseña el tiempo y el estado del huerto en una sola imagen; al tocarlo se abre el juego.

## Lee antes de programar
- `docs/diseno.md`: reglas del juego y números
- `docs/arquitectura.md`: stack, carpetas, datos y widget
- `docs/arte.md`: estilo y lista de sprites
- `docs/roadmap.md`: fases. Trabaja solo en la primera fase sin terminar

## Decisiones cerradas
- App normal con widget nativo. Flutter para la app; la parte del widget se escribe en cada sistema.
- Primero Android. iOS después, sin tomar decisiones que lo impidan.
- Juego relajado: **ninguna planta muere nunca** y no hay castigos por no entrar.
- Estética cozy en pixel art.

## Reglas de trabajo
- La lógica del juego (`lib/game/`) es Dart puro: sin Flutter, sin red y sin `DateTime.now()`. La hora y el clima entran como parámetros.
- Los números de equilibrio viven solo en `lib/game/balance.dart`.
- Cada regla de `docs/diseno.md` tiene su test.
- Antes de dar algo por terminado: `flutter analyze` y `flutter test` sin errores.
- Textos de la app en español, preparados para traducir. Código en inglés.
- Consulta la versión actual de cada paquete en pub.dev; no la pongas de memoria.
- Si cambia una regla, actualiza el documento en el mismo commit.
- Al cerrar una fase, márcala en el roadmap y pide que se pruebe en un móvil real.
- No hacen falta agentes especializados: el proyecto es pequeño y las piezas dependen unas de otras.
