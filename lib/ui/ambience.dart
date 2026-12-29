import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Gentle movement for everything below it, at the slow pace of pixel art.
///
/// There is a single clock, that stops when the screen is covered, when the
/// app is hidden and when the phone asks for less movement.
class Ambience extends StatefulWidget {
  const Ambience({super.key, required this.child});

  final Widget child;

  /// Seconds since it started, in steps. It never changes if there is no
  /// movement.
  static ValueNotifier<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AmbienceScope>()!.time;

  @override
  State<Ambience> createState() => _AmbienceState();
}

class _AmbienceState extends State<Ambience>
    with SingleTickerProviderStateMixin {
  static const _framesPerSecond = 15;

  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _time.value =
        (elapsed.inMilliseconds * _framesPerSecond ~/ 1000) / _framesPerSecond,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isStill = MediaQuery.disableAnimationsOf(context);
    if (isStill && _ticker.isActive) {
      _ticker.stop();
      _time.value = 0;
    } else if (!isStill && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _AmbienceScope(time: _time, child: widget.child);
}

class _AmbienceScope extends InheritedWidget {
  const _AmbienceScope({required this.time, required super.child});

  final ValueNotifier<double> time;

  @override
  bool updateShouldNotify(_AmbienceScope oldWidget) => time != oldWidget.time;
}
