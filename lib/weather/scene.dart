enum Scene { sunny, cloudy, rain, snow }

/// Scene for a WMO weather code, as sent by Open-Meteo. Day or night is a
/// separate value. Unknown codes are shown as cloudy.
Scene sceneFromWeatherCode(int code) => switch (code) {
  0 || 1 => Scene.sunny, // clear, mainly clear
  >= 51 && <= 67 => Scene.rain, // drizzle and rain
  >= 71 && <= 77 => Scene.snow,
  >= 80 && <= 82 => Scene.rain, // showers
  85 || 86 => Scene.snow, // snow showers
  >= 95 && <= 99 => Scene.rain, // thunderstorm
  _ => Scene.cloudy, // clouds and fog
};
