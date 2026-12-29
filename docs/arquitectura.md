# Arquitectura

## Stack
- Flutter y Dart
- `home_widget` para pasar datos y refrescar el widget
- `image` para componer la imagen del widget y generar los sprites
- `workmanager` para actualizar en segundo plano en Android
- Open-Meteo para el clima y para buscar ciudades
- `http` para las peticiones y `path_provider` para la carpeta de guardado
- Textos en `lib/l10n/app_es.arb`; para traducir se añade otro archivo ARB
- Guardado local en JSON. Sin servidor ni cuentas

## Carpetas
```
lib/
  game/      reglas en Dart puro: modelos, balance, simulación, tienda
  weather/   cliente de Open-Meteo, caché y conversión a escenas
  storage/   guardar y cargar la partida, con número de versión
  widget/    resumen e imagen del huerto para el widget, y tarea en segundo plano
  ui/        huerto, tienda y ajustes
assets/sprites/
android/     proveedor nativo del widget en Kotlin
test/
```

## Simulación
`GameState advance(GameState state, List<HourlyWeather> hours)`

- No hay un reloj corriendo. Al abrir la app o en segundo plano se piden las horas pasadas desde la última simulación y se aplican en orden.
- Solo se simulan horas completas: `completedHours(hours, now)` descarta la hora en curso y el pronóstico antes de llamar a `advance`. Se guarda la última hora simulada, en UTC, para no contar ninguna dos veces.
- El resultado es el mismo avanzando 24 horas de golpe o de una en una. Debe haber un test de esto.
- Si faltan datos, no se avanza ni se inventa clima: se reintenta después. Con un hueco en medio, se avanza hasta el hueco.
- Sin conexión se puede jugar con el huerto atrasado. Cada planta guarda la hora en que se plantó (`sownAt`) y no crece con horas anteriores.
- Tras una ausencia larga se simulan como mucho los últimos 14 días.
- Si la hora del móvil va hacia atrás, no se hace nada.

## Clima
- Pronóstico: `https://api.open-meteo.com/v1/forecast` con `latitude`, `longitude`, `hourly=temperature_2m,precipitation,weather_code,is_day`, `past_days`, `forecast_days=2` y `timezone=UTC`.
- Ciudades: `https://geocoding-api.open-meteo.com/v1/search` con `name` y `language=es`.
- La v1 pide escribir la ciudad. Así no hace falta permiso de ubicación.
- La lluvia que da Open-Meteo es la de la hora anterior: la de las 10 a las 11 llega en el dato de las 11. El cliente la pasa a su hora.
- Caché hasta el cambio de hora en el reloj, así que nunca dura más de una hora. Sin conexión se enseña el último dato con su hora.
- Solo se simulan las horas que ya estaban completas al descargar el dato. Un pronóstico viejo nunca cuenta como clima real.
- Al cambiar de ciudad, primero se simula hasta ahora con la antigua. Si no se puede, no se cambia.

**Licencia, por confirmar antes de publicar:** el acceso gratuito de Open-Meteo está pensado para uso no comercial, con límite de llamadas y citando la fuente. Si la app lleva anuncios o es de pago, hay que revisar sus condiciones y seguramente contratar un plan. El cliente va detrás de una interfaz `WeatherSource` para poder cambiar de proveedor.

## Guardado
Un archivo `save.json` con número de versión: partida, ciudad y último clima. Se escribe en un temporal y se renombra, para que un cierre a medias no rompa nada. Si no se entiende, se aparta como `save.damaged-N.json` y nunca se borra.

## Widget de Android
Flutter no dibuja el widget en directo. La app guarda un resumen y Kotlin lo pinta:

`city`, `temperature`, `scene`, `is_day`, `ready_count`, `thirsty_count`, `frost_warning`, `updated_at` y la ruta de una imagen del huerto (`image`). Va todo junto en un JSON, para que el widget nunca mezcle datos de dos momentos.

- La app compone la imagen (fondo, parcelas y clima) a tamaño fijo y la guarda como PNG. El widget la enseña con la temperatura encima como texto nativo.
- La imagen (960×480) se compone en Dart puro con `image`, porque en segundo plano no hay pantalla con la que dibujar. Android la recorta por los lados, así que las parcelas van en el centro.
- Tamaño inicial: 4×2 celdas. Se puede ensanchar o estrechar.
- Tocar en cualquier sitio abre la app.
- Arriba van la temperatura, la ciudad y la hora del dato, y los iconos con cuántas plantas están listas o con sed, y el copo si se esperan heladas.
- La tarea en segundo plano **nunca guarda la partida**: calcula cómo está el huerto y solo actualiza el widget. Así no puede pisar lo que haga el jugador. Al abrir la app se simulan las mismas horas, con el mismo resultado.
- Sin conexión, el widget se queda con el último dato y su hora.
- Refresco: al salir de la app y cada hora aproximadamente. Android puede retrasarlo para ahorrar batería, así que no se promete puntualidad.
- Estado inicial, antes de elegir ciudad: «Toca para plantar tu huerto».

## iOS, más adelante
Widget en SwiftUI con WidgetKit, que lee el mismo resumen mediante un App Group. Hace falta un Mac con Xcode para compilarlo. El sistema decide cuándo refresca.
