import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/actions.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/game/simulation.dart';

import 'helpers.dart';

/// The plot after a single hour.
Plot afterOneHour(
  Plot plot, {
  double temperature = 10,
  double precipitation = 0,
  bool hasGreenhouse = false,
}) => advance(garden(plots: [plot], hasGreenhouse: hasGreenhouse), [
  hourAt(0, temperature: temperature, precipitation: precipitation),
]).plots.single;

void main() {
  group('moisture', () {
    double after(double moisture, {double temperature = 10, double rain = 0}) =>
        afterOneHour(
          Plot(moisture: moisture),
          temperature: temperature,
          precipitation: rain,
        ).moisture;

    test('drops 1 point per hour up to 10 °C', () {
      expect(after(50, temperature: 10), 49);
      expect(after(50, temperature: -5), 49);
    });

    test('drops 0.1 more for each degree above 10 °C', () {
      expect(after(50, temperature: 30), closeTo(47, 1e-9));
    });

    test('rises 10 points per mm of rain', () {
      expect(after(50, rain: 2), closeTo(69, 1e-9));
    });

    test('stays between 0 and 100', () {
      expect(after(0.5, temperature: 35), 0);
      expect(after(95, rain: 20), 100);
    });

    test('is the same under plastic or a greenhouse, rain included', () {
      const bare = Plot(moisture: 40);
      const covered = Plot(moisture: 40, hasPlastic: true);
      for (final rain in [0.0, 1.5]) {
        final expected = after(40, temperature: 25, rain: rain);
        expect(
          afterOneHour(covered, temperature: 25, precipitation: rain).moisture,
          expected,
        );
        expect(
          afterOneHour(
            bare,
            temperature: 25,
            precipitation: rain,
            hasGreenhouse: true,
          ).moisture,
          expected,
        );
      }
    });
  });

  group('growth', () {
    double after(
      double temperature, {
      Crop crop = Crop.tomato,
      double moisture = 80,
      double rain = 0,
      bool plastic = false,
      bool greenhouse = false,
    }) => afterOneHour(
      Plot(crop: crop, moisture: moisture, hasPlastic: plastic),
      temperature: temperature,
      precipitation: rain,
      hasGreenhouse: greenhouse,
    ).growth;

    test('is full inside the ideal range of each crop, ends included', () {
      for (final crop in Crop.values) {
        final spec = crop.spec;
        expect(after(spec.idealMin, crop: crop), 1, reason: crop.name);
        expect(after(spec.idealMax, crop: crop), 1, reason: crop.name);
        expect(after(spec.idealMin - 0.1, crop: crop), 0.5, reason: crop.name);
        expect(after(spec.idealMax + 0.1, crop: crop), 0.5, reason: crop.name);
      }
    });

    test('stops at 0 °C or less: the plant sleeps', () {
      expect(after(0.1), 0.5);
      expect(after(0), 0);
      expect(after(-15), 0);
    });

    test('is a quarter below 20 of moisture', () {
      expect(after(20, moisture: 22), 1); // ends the hour at exactly 20
      expect(after(20, moisture: 21), 0.25);
    });

    test('multiplies both factors', () {
      expect(after(10, moisture: 10), 0.125);
    });

    test('uses the moisture updated during that hour', () {
      expect(after(20, moisture: 5, rain: 3), 1);
    });

    test('plastic adds 5 °C', () {
      expect(after(-5, plastic: true), 0);
      expect(after(-4.9, plastic: true), 0.5);
      expect(after(10, plastic: true), 1);
    });

    test('the greenhouse adds 8 °C and does not add up with plastic', () {
      for (final plastic in [false, true]) {
        expect(after(-8, greenhouse: true, plastic: plastic), 0);
        expect(after(-7.9, greenhouse: true, plastic: plastic), 0.5);
        expect(after(7, greenhouse: true, plastic: plastic), 1);
      }
    });

    test('a cover never slows a plant down', () {
      // 18 °C is ideal for lettuce, but 23 °C and 26 °C are not.
      expect(after(18, crop: Crop.lettuce, plastic: true), 1);
      expect(after(18, crop: Crop.lettuce, greenhouse: true), 1);
      for (final crop in Crop.values) {
        for (var t = -20.0; t <= 45; t += 0.5) {
          final bare = after(t, crop: crop);
          final reason = '${crop.name} at $t °C';
          expect(
            after(t, crop: crop, plastic: true),
            greaterThanOrEqualTo(bare),
            reason: reason,
          );
          expect(
            after(t, crop: crop, greenhouse: true),
            greaterThanOrEqualTo(bare),
            reason: reason,
          );
        }
      }
    });

    test('a crop matures in the hours of its table and then waits', () {
      for (final crop in Crop.values) {
        final hours = crop.spec.hoursToMature.toInt();
        final weather = steadyHours(hours, temperature: 18, precipitation: 1);
        final sown = garden(plots: [Plot(crop: crop)]);

        final almost = advance(sown, weather.sublist(0, hours - 1));
        expect(almost.plots.single.isMature, isFalse, reason: crop.name);

        final ready = advance(sown, weather);
        expect(ready.plots.single.isMature, isTrue, reason: crop.name);

        final later = advance(
          ready,
          steadyHours(200, from: hours, temperature: -10),
        );
        expect(later.plots.single.isMature, isTrue, reason: crop.name);
        expect(later.plots.single.growth, crop.spec.hoursToMature);
      }
    });

    test('nothing grows in an empty plot', () {
      expect(afterOneHour(const Plot(), temperature: 20).growth, 0);
    });
  });

  test('a plant does not grow with hours from before it was sown', () {
    // No connection for 30 hours, and planted in the 24th.
    final sownAt = start.add(const Duration(hours: 24));
    final state = garden(
      plots: [Plot(crop: Crop.tomato, sownAt: sownAt)],
    );
    final weather = steadyHours(30, temperature: 20, precipitation: 1);
    expect(advance(state, weather.sublist(0, 24)).plots.single.growth, 0);
    expect(advance(state, weather).plots.single.growth, 6);
    expect(advance(state, weather).plots.single.moisture, 100);
  });

  group('advance', () {
    // Changing weather, so that the order of the hours matters.
    final day = [
      for (var i = 0; i < 24; i++)
        hourAt(
          i,
          temperature: -6 + i * 1.7,
          precipitation: i % 7 == 0 ? 1.3 : 0,
        ),
    ];
    final sown = garden(
      plots: [
        for (final crop in Crop.values) Plot(crop: crop, moisture: 25),
        const Plot(crop: Crop.tomato, hasPlastic: true),
        const Plot(),
      ],
    );

    test('24 hours at once are the same as one by one', () {
      final oneByOne = day.fold(sown, (state, hour) => advance(state, [hour]));
      expect(advance(sown, day), oneByOne);
      expect(oneByOne, isNot(sown));
    });

    test('does not depend on the order of the list', () {
      expect(advance(sown, day.reversed.toList()), advance(sown, day));
    });

    test('never counts an hour twice', () {
      final once = advance(sown, day);
      expect(once.lastSimulatedHour, day.last.time);
      expect(advance(once, day), once);
      expect(advance(sown, [...day, ...day]), once);
    });

    test('overlapping data only adds the new hours', () {
      final half = advance(sown, day.sublist(0, 12));
      expect(advance(half, day), advance(sown, day));
    });

    test('does nothing with no data', () {
      expect(advance(sown, []), sown);
    });

    test('does nothing if the clock goes back', () {
      expect(advance(sown, steadyHours(5, from: -10)), sown);
    });

    test('waits if the next hour is missing', () {
      expect(advance(sown, day.sublist(1, 6)), sown);
    });

    test('stops at a gap and goes on once it is filled', () {
      final withGap = day.sublist(0, 16)..removeAt(10);
      final stopped = advance(sown, withGap);
      expect(stopped, advance(sown, day.sublist(0, 10)));
      expect(advance(stopped, day), advance(sown, day));
    });

    test('an hour that never comes does not freeze the garden', () {
      // As if it had been like the next one, but dry.
      final rainy = steadyHours(24, temperature: 20, precipitation: 1);
      final filled = [...rainy]..[10] = hourAt(10, temperature: 20);
      final withGap = [...rainy]..removeAt(10);
      final all = advance(sown, withGap);
      expect(all, advance(sown, filled));
      expect(all.lastSimulatedHour, rainy.last.time);

      // The same, asking every hour.
      var hourly = sown;
      for (var i = 1; i <= withGap.length; i++) {
        hourly = advance(hourly, withGap.sublist(0, i));
      }
      expect(hourly, all);
      expect(advance(sown, rainy.sublist(8)), isNot(sown));
    });

    test('after a long absence only the last 14 days count', () {
      const total = 20 * 24;
      const kept = 14 * 24;
      final all = [
        // Growth in these first days must not count.
        ...steadyHours(total - kept, temperature: 20, precipitation: 1),
        ...steadyHours(kept, from: total - kept, temperature: -5),
      ];
      final result = advance(sown, all);
      expect(result.plots.first.growth, 0);
      expect(result.lastSimulatedHour, all.last.time);
      // The weather service may have sent just those 14 days.
      expect(advance(sown, all.sublist(total - kept)), result);
    });

    test('exactly 14 days count in full', () {
      final weather = [
        hourAt(0, temperature: 20),
        ...steadyHours(14 * 24 - 1, from: 1, temperature: -5),
      ];
      final result = advance(
        garden(plots: const [Plot(crop: Crop.tomato)]),
        weather,
      );
      expect(result.plots.single.growth, 1);
    });
  });

  test('completedHours leaves out the hour in progress and the forecast', () {
    final hours = steadyHours(4);
    List<HourlyWeather> at(Duration elapsed) =>
        completedHours(hours, start.add(elapsed));
    expect(at(const Duration(minutes: 59)), isEmpty);
    expect(at(const Duration(hours: 1)), hours.sublist(0, 1));
    expect(at(const Duration(hours: 2, minutes: 30)), hours.sublist(0, 2));
  });

  test('only growing plants sleep in the cold or feel thirst', () {
    bool sleeps(Plot plot, double temperature, {bool greenhouse = false}) =>
        isPlantAsleep(plot, temperature, hasGreenhouse: greenhouse);
    const growing = Plot(crop: Crop.lettuce, moisture: 19);
    const mature = Plot(crop: Crop.lettuce, growth: 24, moisture: 0);
    expect(sleeps(growing, 0), isTrue);
    expect(sleeps(growing, 0.1), isFalse);
    expect(sleeps(growing.copyWith(hasPlastic: true), -4), isFalse);
    expect(sleeps(growing, -8, greenhouse: true), isTrue);
    expect(sleeps(growing, -7, greenhouse: true), isFalse);
    expect(sleeps(mature, -20), isFalse);
    expect(sleeps(const Plot(), -20), isFalse);

    expect(growing.isThirsty, isTrue);
    expect(growing.copyWith(moisture: 20).isThirsty, isFalse);
    expect(mature.isThirsty, isFalse);
    expect(const Plot(moisture: 0).isThirsty, isFalse);
  });

  test('the notice of frost waits for the evening and names a crop', () {
    Crop? crop(int localHour, int frostIn, [List<Plot>? plots]) =>
        cropToCoverTonight(
          garden(
            plots:
                plots ??
                const [
                  Plot(crop: Crop.lettuce, hasPlastic: true),
                  Plot(crop: Crop.pumpkin, growth: 120),
                  Plot(crop: Crop.tomato),
                ],
          ),
          [hourAt(0), hourAt(frostIn, temperature: 0)],
          now: start,
          localHour: localHour,
        );
    expect(crop(17, 5), isNull);
    expect(crop(18, 5), Crop.tomato);
    expect(crop(23, 14), Crop.tomato);
    expect(crop(18, 15), isNull, reason: 'that is not tonight');
    expect(crop(18, 5, const [Plot()]), isNull);
  });

  group('time to mature', () {
    Duration? left(
      Plot plot,
      List<HourlyWeather> hours, {
      DateTime? now,
      bool hasGreenhouse = false,
    }) => timeToMature(
      garden(plots: [plot], hasGreenhouse: hasGreenhouse),
      0,
      hours,
      now: now ?? start,
    );
    const lettuce = Plot(crop: Crop.lettuce, moisture: 0);
    const tomato = Plot(crop: Crop.tomato);

    test('is what the plant needs if it is watered', () {
      final hours = steadyHours(30, temperature: 20);
      expect(left(lettuce, hours), const Duration(hours: 24));
      expect(
        left(lettuce, hours, now: start.add(const Duration(minutes: 30))),
        const Duration(hours: 23, minutes: 30),
      );
      final cold = steadyHours(30, temperature: 2);
      expect(left(lettuce, cold), const Duration(hours: 48));
      expect(left(const Plot(), hours), isNull);
      expect(left(lettuce, const []), isNull);
    });

    test('matches the real simulation', () {
      final hours = [
        for (var i = 0; i < 48; i++) hourAt(i, temperature: i % 24 - 4.0),
      ];
      final time = left(lettuce, hours)!.inHours;
      GameState after(int count) {
        var state = garden(plots: const [lettuce]);
        for (final hour in hours.take(count)) {
          state = advance(water(state, 0).state, [hour]);
        }
        return state;
      }

      expect(after(time).plots.single.isMature, isTrue);
      expect(after(time - 1).plots.single.isMature, isFalse);
    });

    test('takes the days after the forecast as the last one', () {
      final hours = [
        ...steadyHours(24, temperature: -10),
        ...steadyHours(24, from: 24, temperature: 20),
      ];
      expect(left(tomato, hours), const Duration(hours: 24 + 72));
    });

    test('is unknown while the cold does not let it grow', () {
      final frozen = steadyHours(30, temperature: -6);
      expect(left(tomato, frozen), isNull);
      expect(
        left(tomato, frozen, hasGreenhouse: true),
        const Duration(hours: 144),
      );
    });
  });

  group('frost warning', () {
    const tomato = Plot(crop: Crop.tomato);
    final now = start.add(const Duration(minutes: 30));
    bool warns(GameState state, List<HourlyWeather> forecast) =>
        frostWarning(state, forecast, now: now);

    test('shows up with 0 °C or less and unprotected plants', () {
      final state = garden(plots: const [tomato]);
      expect(warns(state, [hourAt(5, temperature: 0)]), isTrue);
      expect(warns(state, [hourAt(5, temperature: 0.1)]), isFalse);
      expect(warns(state, []), isFalse);
    });

    test('says nothing of a frost too strong for plastic', () {
      final state = garden(plots: const [tomato]);
      final strong = hourAt(5, temperature: -5);
      expect(warns(state, [strong]), isFalse);
      expect(warns(state, [hourAt(5, temperature: -4.9)]), isTrue);
      expect(warns(state, [strong, hourAt(9, temperature: -1)]), isTrue);
    });

    test('only looks at the next 24 hours', () {
      final state = garden(plots: const [tomato]);
      expect(warns(state, [hourAt(-1, temperature: -3)]), isFalse);
      expect(warns(state, [hourAt(23, temperature: -3)]), isTrue);
      expect(warns(state, [hourAt(24, temperature: -3)]), isFalse);
    });

    test('does not show up if there is nothing to protect', () {
      final frost = [hourAt(5, temperature: -3)];
      const mature = Plot(crop: Crop.lettuce, growth: 24);
      expect(warns(garden(plots: const [mature]), frost), isFalse);
      const covered = Plot(crop: Crop.tomato, hasPlastic: true);
      expect(warns(garden(plots: const [Plot()]), frost), isFalse);
      expect(warns(garden(plots: const [covered]), frost), isFalse);
      expect(warns(garden(plots: const [covered, tomato]), frost), isTrue);
      expect(
        warns(garden(plots: const [tomato], hasGreenhouse: true), frost),
        isFalse,
      );
    });
  });
}
