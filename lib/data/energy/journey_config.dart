import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Every Journey and Energy number, in one place, so tuning one is a
/// one-line change (spec #32, starting values from PMG6-86).
///
/// Energy is never a currency (ADR 0001): these numbers only say how much
/// self-care fills the way to the next Stop and how long a Trip takes.
@immutable
class JourneyConfig {
  const JourneyConfig({
    this.checkInEnergy = 10,
    this.habitTickEnergy = 5,
    this.habitTicksCountedPerDay = 5,
    this.exerciseEnergy = 10,
    this.exercisesCountedPerDay,
    this.energyPerStop = 40,
    this.tripLength = const Duration(hours: 2),
    this.debugTripLength = const Duration(minutes: 1),
  }) : assert(checkInEnergy >= 0),
       assert(habitTickEnergy >= 0),
       assert(exerciseEnergy >= 0);

  /// Earned by the first Check-in of a day. Editing it earns nothing.
  final int checkInEnergy;

  /// Earned by each Habit tick, up to [habitTicksCountedPerDay] a day.
  final int habitTickEnergy;

  /// How many Habit ticks a day earn Energy. Later ticks still count as
  /// done; they just add no Energy.
  final int habitTicksCountedPerDay;

  /// Earned by each finished Exercise. One closed early earns nothing.
  final int exerciseEnergy;

  /// How many finished Exercises a day earn Energy, or null for no limit.
  /// Open question for the numbers meeting (PMG6-86); no limit until then.
  final int? exercisesCountedPerDay;

  /// The Energy that fills the way from one Stop to the next.
  final int energyPerStop;

  /// How long a Trip to the next Stop takes, in real time.
  final Duration tripLength;

  /// [tripLength] while the hidden debug switch is on, for hand checks and
  /// the demo.
  final Duration debugTripLength;
}

/// The numbers the app ships with.
const journeyConfig = JourneyConfig();

/// The Journey and Energy numbers. Tests override it to try other values.
final journeyConfigProvider = Provider<JourneyConfig>((ref) => journeyConfig);
