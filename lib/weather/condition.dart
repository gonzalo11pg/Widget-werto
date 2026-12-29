import 'scene.dart';

/// What the sky does, in more detail than the scenes of the game.
enum Condition {
  clear(Scene.sunny),
  partlyCloudy(Scene.cloudy),
  cloudy(Scene.cloudy),
  fog(Scene.cloudy),
  rain(Scene.rain),
  snow(Scene.snow),
  storm(Scene.rain);

  const Condition(this.scene);

  /// For a WMO weather code, as sent by Open-Meteo. Unknown codes are shown as
  /// cloudy.
  factory Condition.fromWeatherCode(int code) => switch (code) {
    0 || 1 => clear, // clear, mainly clear
    2 => partlyCloudy,
    45 || 48 => fog,
    >= 51 && <= 67 => rain, // drizzle and rain
    >= 71 && <= 77 => snow,
    >= 80 && <= 82 => rain, // showers
    85 || 86 => snow, // snow showers
    >= 95 && <= 99 => storm,
    _ => cloudy,
  };

  final Scene scene;
}
