import 'condition.dart';

enum Scene { sunny, cloudy, rain, snow }

/// Scene for a WMO weather code. Day or night is a separate value.
Scene sceneFromWeatherCode(int code) => Condition.fromWeatherCode(code).scene;
