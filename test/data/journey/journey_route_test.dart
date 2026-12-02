import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/energy/energy_repository.dart';
import 'package:orb_pm/data/journey/journey_provider.dart';
import 'package:orb_pm/data/journey/journey_route.dart';

import '../../helpers/test_database.dart';

void main() {
  late DateTime now;

  ProviderContainer containerWith([List<Override> overrides = const []]) {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    // Keep the provider alive, as the Journey page does.
    container.listen(journeyRouteProvider, (_, _) {});
    return container;
  }

  /// The route, once drift and Riverpod have settled.
  Future<List<RouteStop>> route(ProviderContainer container) async {
    await pumpEventQueue();
    return container.read(journeyRouteProvider).requireValue;
  }

  Future<void> earn(ProviderContainer container, int runs) async {
    for (var run = 1; run <= runs; run++) {
      await container
          .read(energyRepositoryProvider)
          .add(EnergySource.exercise, run, at: now);
    }
  }

  ProviderContainer atStop(int index) => containerWith([
    journeyPositionProvider.overrideWithValue(
      JourneyPosition(stopIndex: index, energySpent: 0),
    ),
  ]);

  setUp(() => now = DateTime(2026, 11, 18, 9, 30));

  test('on first open: here at Wat Phnom, Royal Palace next, the rest '
      'ahead', () async {
    final stops = await route(containerWith());

    expect(stops.map((s) => s.stop.name), [
      'Wat Phnom',
      'Royal Palace',
      'National Museum',
      'Independence Monument',
    ]);
    expect(stops.map((s) => s.status), [
      RouteStopStatus.current,
      RouteStopStatus.next,
      RouteStopStatus.ahead,
      RouteStopStatus.ahead,
    ]);
    expect(stops[1].energyToGo, 40);
    expect(stops.where((s) => s.energyToGo != null), hasLength(1));
  });

  test('the Energy to go on the next Stop follows the total', () async {
    final container = containerWith();
    await container.read(checkInRepositoryProvider).saveToday(level: 4);
    await earn(container, 1);

    expect((await route(container))[1].energyToGo, 20);
  });

  test('with a full bar the next Stop has nothing to go', () async {
    final container = containerWith();
    await earn(container, 4);

    final stops = await route(container);
    expect(stops[1].status, RouteStopStatus.next);
    expect(stops[1].energyToGo, 0);
  });

  test('only reached Stops are reached', () async {
    final stops = await route(atStop(2));

    expect(stops.map((s) => s.status), [
      RouteStopStatus.visited,
      RouteStopStatus.visited,
      RouteStopStatus.current,
      RouteStopStatus.next,
    ]);
    expect(stops.map((s) => s.reached), [true, true, true, false]);
  });

  test('at the last Stop every Stop is reached and none is next', () async {
    final stops = await route(atStop(3));

    expect(stops.map((s) => s.status), [
      RouteStopStatus.visited,
      RouteStopStatus.visited,
      RouteStopStatus.visited,
      RouteStopStatus.current,
    ]);
    expect(stops.every((s) => s.energyToGo == null), isTrue);
  });
}
