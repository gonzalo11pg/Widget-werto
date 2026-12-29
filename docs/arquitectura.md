# Arquitectura

## Stack
- Flutter y Dart
- `home_widget` para pasar datos y refrescar el widget
- `image` para componer la imagen del widget y generar los sprites
- `audioplayers` para los sonidos y `flutter_local_notifications` para el aviso de helada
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
  widget/    resumen e imágenes para el widget, y tarea en segundo plano
  notice/    aviso de helada
  sound/     sonidos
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
- Si faltan datos, se espera y se reintenta después. Con un hueco en medio, se avanza hasta el hueco. Si a las 6 horas la hora perdida sigue sin llegar, se da por igual a la siguiente conocida pero sin lluvia: si no, una sola hora congelaría el huerto hasta 14 días.
- Sin conexión se puede jugar con el huerto atrasado. Cada planta guarda la hora en que se plantó (`sownAt`) y no crece con horas anteriores.
- Tras una ausencia larga se simulan como mucho los últimos 14 días.
- Si la hora del móvil va hacia atrás, no se hace nada.

## Clima
- Pronóstico: `https://api.open-meteo.com/v1/forecast` con `latitude`, `longitude`, `hourly=temperature_2m,precipitation,weather_code,is_day`, `past_days`, `forecast_days=2` y `timezone=UTC`.
- Ciudades: `https://geocoding-api.open-meteo.com/v1/search` con `name` y `language=es`.
- La v1 pide escribir la ciudad. Así no hace falta permiso de ubicación.
- La lluvia que da Open-Meteo es la de la hora anterior: la de las 10 a las 11 llega en el dato de las 11. El cliente la pasa a su hora.
- Se pide siempre al menos un día pasado, para saber la máxima y la mínima del día entero, que se ven en la app junto a las 24 horas siguientes.
- Caché hasta el cambio de hora en el reloj, así que nunca dura más de una hora. Sin conexión se enseña el último dato con su hora. Si hay conexión pero el servicio falla o rechaza la petición, se dice eso, para no culpar a la conexión del jugador.
- Solo se simulan las horas que ya estaban completas al descargar el dato. Un pronóstico viejo nunca cuenta como clima real.
- Al cambiar de ciudad, primero se simula hasta ahora con la antigua. Si no se puede, no se cambia.

**Licencia:** la app es gratis, sin anuncios ni compras, así que usa el acceso gratuito de Open-Meteo, que es solo para uso no comercial. Sus [condiciones](https://open-meteo.com/en/terms) piden menos de 10.000 llamadas al día, 5.000 por hora y 600 por minuto, y citar la fuente (CC BY 4.0), que se hace en Ajustes. Si algún día la app ganara dinero, habría que contratar un plan. El cliente va detrás de una interfaz `WeatherSource` para poder cambiar de proveedor.

## Guardado
Un archivo `save.json` con número de versión: partida, ciudad y último clima. Se escribe en un temporal y se renombra, para que un cierre a medias no rompa nada. Si no se entiende, se aparta como `save.damaged-N.json` y nunca se borra. El último clima que consigue la tarea en segundo plano va aparte, en `weather.json`; la app lo usa al abrir si es más nuevo que el suyo. Los ajustes van en `settings.json`; si se dañan, vuelven a los iniciales.

## Widget de Android
Flutter no dibuja el widget en directo. La app deja un resumen y dos imágenes, y Kotlin los junta para el tamaño que tenga el widget.

**Resumen**, todo en un JSON para no mezclar datos de dos momentos: `city`, `temperature`, `condition`, `is_day`, `ready_count`, `thirsty_count`, `frost_warning`, `has_greenhouse`, `updated_at` y las rutas `scene_image` y `garden_image`. Si cambia de forma, cambia la clave con la que se guarda (`summary_v2`).

**Imágenes**, compuestas en Dart puro con `image`, porque en segundo plano no hay pantalla con la que dibujar:
- El paisaje, con el cielo y las nubes.
- El huerto, con todas las parcelas en fila sobre fondo transparente.

**Tamaños.** El tiempo es lo primero y el huerto ocupa como mucho el 38 % de abajo. Empieza en 4×2 celdas y se puede cambiar a cualquier tamaño desde 2×1 (`GardenWidget.kt` y `WidgetPicture.kt`):
- Una fila: icono, temperatura, estado del cielo y avisos. Sin huerto.
- Estrecho: temperatura grande, estado del cielo, avisos y huerto en una o más filas.
- Ancho: los avisos pasan a la derecha.

El widget enseña solo el tiempo de ahora. La previsión por horas y la máxima y la mínima están en la app, para no cargarlo.

Los píxeles del dibujo se amplían siempre por números enteros. Los textos van en dp, no en sp, porque el widget no puede crecer con la letra.

- Tocar en cualquier sitio abre la app.
- La tarea en segundo plano **nunca guarda la partida**: calcula cómo está el huerto y solo actualiza el widget y, si está activado, manda el aviso de helada. Así no puede pisar lo que haga el jugador. Al abrir la app se simulan las mismas horas, con el mismo resultado.
- Sin conexión, el widget sigue con la previsión guardada, hora a hora, y enseña cuándo se obtuvo. Las plantas no crecen con ella. Cuando la previsión se acaba, se queda como estaba.
- Refresco: al salir de la app y cada hora aproximadamente. Android puede retrasarlo para ahorrar batería, así que no se promete puntualidad.
- Estado inicial, antes de elegir ciudad: «Toca para plantar tu huerto».

## iOS, más adelante
Widget en SwiftUI con WidgetKit, que lee el mismo resumen mediante un App Group. Hace falta un Mac con Xcode para compilarlo. El sistema decide cuándo refresca.
