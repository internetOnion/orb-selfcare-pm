import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/energy/energy_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  late DateTime now;

  ProviderContainer containerWith(List<Override> overrides) {
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => now), ...overrides],
    );
    addTearDown(container.dispose);
    // Keep the provider alive, as Home does.
    container.listen(energyTotalProvider, (_, _) {});
    return container;
  }

  /// The live Energy total, once drift and Riverpod have settled.
  Future<int> total(ProviderContainer container) async {
    await pumpEventQueue();
    return container.read(energyTotalProvider).requireValue;
  }

  Future<void> checkIn(ProviderContainer container, {int level = 3}) =>
      container.read(checkInRepositoryProvider).saveToday(level: level);

  setUp(() => now = DateTime(2026, 11, 18, 9, 30));

  test('a fresh install has no Energy', () async {
    final container = containerWith([overrideDatabase()]);

    expect(await total(container), 0);
  });

  test('the first Check-in of the day earns Check-in Energy', () async {
    final container = containerWith([overrideDatabase()]);

    await checkIn(container);

    expect(await total(container), journeyConfig.checkInEnergy);
  });

  test('editing today’s Check-in earns no more Energy', () async {
    final container = containerWith([overrideDatabase()]);
    await checkIn(container, level: 2);

    now = now.add(const Duration(hours: 3));
    await checkIn(container, level: 5);
    await container
        .read(checkInRepositoryProvider)
        .saveToday(level: 4, note: 'Better now', tagIds: {'work'});

    expect(await total(container), journeyConfig.checkInEnergy);
  });

  test('each day’s first Check-in earns, and the total adds up', () async {
    final container = containerWith([overrideDatabase()]);

    now = DateTime(2026, 11, 18, 23, 59);
    await checkIn(container);
    now = DateTime(2026, 11, 19, 0, 1);
    await checkIn(container);
    await checkIn(container, level: 4);
    now = DateTime(2026, 11, 21, 8);
    await checkIn(container);

    expect(await total(container), 3 * journeyConfig.checkInEnergy);
  });

  test('with Check-in Energy at 0, the Check-in still saves', () async {
    final container = containerWith([
      overrideDatabase(),
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(checkInEnergy: 0),
      ),
    ]);

    await checkIn(container, level: 4);

    expect(
      (await container.read(checkInRepositoryProvider).getToday())?.level,
      4,
    );
    expect(await total(container), 0);
  });

  test('Check-in Energy follows the config', () async {
    final container = containerWith([
      overrideDatabase(),
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(checkInEnergy: 7),
      ),
    ]);

    await checkIn(container);
    await checkIn(container);

    expect(await total(container), 7);
  });

  test('the total survives a reopened file-backed database', () async {
    final dir = await Directory.systemTemp.createTemp('orb_energy');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/orb.sqlite');

    final first = containerWith([overrideDatabase(fileDatabase(file))]);
    await checkIn(first);
    expect(await total(first), journeyConfig.checkInEnergy);
    first.dispose();

    // The app restarts later the same day: an edit still earns nothing.
    now = now.add(const Duration(hours: 2));
    final second = containerWith([overrideDatabase(fileDatabase(file))]);
    expect(await total(second), journeyConfig.checkInEnergy);
    await checkIn(second, level: 5);
    expect(await total(second), journeyConfig.checkInEnergy);
    second.dispose();

    // And the next day's first Check-in still earns.
    now = DateTime(2026, 11, 19, 9);
    final third = containerWith([overrideDatabase(fileDatabase(file))]);
    await checkIn(third);
    expect(await total(third), 2 * journeyConfig.checkInEnergy);
  });

  group('EnergyRepository', () {
    test('adding twice for the same source, id and day counts once', () async {
      final container = containerWith([overrideDatabase()]);
      final energy = container.read(energyRepositoryProvider);

      expect(
        await energy.add(EnergySource.exercise, 1, at: now),
        journeyConfig.exerciseEnergy,
      );
      expect(await energy.add(EnergySource.exercise, 1, at: now), 0);
      expect(
        await energy.add(EnergySource.exercise, 2, at: now),
        journeyConfig.exerciseEnergy,
      );

      expect(await total(container), 2 * journeyConfig.exerciseEnergy);
    });

    test(
      'removing a source’s row for a day takes back only that row',
      () async {
        final container = containerWith([overrideDatabase()]);
        final energy = container.read(energyRepositoryProvider);
        final tomorrow = now.add(const Duration(days: 1));
        await energy.add(EnergySource.exercise, 1, at: now);
        await energy.add(EnergySource.exercise, 1, at: tomorrow);
        await energy.add(EnergySource.exercise, 2, at: now);

        await energy.remove(EnergySource.exercise, 1, day: dayKey(now));

        expect(await total(container), 2 * journeyConfig.exerciseEnergy);
      },
    );
  });
}
