import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/exercise/exercise.dart';
import 'package:orb_pm/data/exercise/exercise_catalogue.dart';
import 'package:orb_pm/features/exercise/timed_guide_controller.dart';

void main() {
  late DateTime now;
  late TimedGuideController controller;
  late int finishedCalls;

  final breathing = ExerciseCatalogue.bundled.byId('one-minute-breathing')!;
  final steps = breathing.steps as TimedGuideSteps;

  void at(Duration elapsed) {
    now = DateTime(2026, 12, 2, 9).add(elapsed);
    controller.tick();
  }

  setUp(() {
    now = DateTime(2026, 12, 2, 9);
    finishedCalls = 0;
    controller = TimedGuideController(steps, now: () => now)
      ..addListener(() {
        if (controller.moment.isFinished) finishedCalls++;
      });
    addTearDown(controller.dispose);
    controller.start();
  });

  group('One-minute breathing content', () {
    test('its breaths last exactly the Exercise length, 1 minute', () {
      expect(steps.length, breathing.length);
      expect(steps.length, const Duration(minutes: 1));
    });

    test('a 3-second Get comfortable, then 6 breaths of 4 s in, 6 s out', () {
      expect(steps.leadIn!.words, 'Get comfortable');
      expect(steps.leadIn!.length, const Duration(seconds: 3));
      expect(steps.rounds, 6);
      expect(steps.segments, hasLength(12));
      for (var i = 0; i < 12; i += 2) {
        final breathIn = steps.segments[i];
        final breathOut = steps.segments[i + 1];
        expect(breathIn.words, 'Breathe in');
        expect(breathIn.length, const Duration(seconds: 4));
        expect(breathIn.circle, CircleCue.grow);
        expect(breathOut.words, 'Breathe out');
        expect(breathOut.length, const Duration(seconds: 6));
        expect(breathOut.circle, CircleCue.shrink);
        expect(breathIn.round, i ~/ 2 + 1);
        expect(breathOut.round, i ~/ 2 + 1);
      }
    });
  });

  group('segment timing', () {
    test('starts on the Get comfortable countdown, with 1:00 left', () {
      final m = controller.moment;
      expect(m.isLeadIn, isTrue);
      expect(m.segment.words, 'Get comfortable');
      expect(m.segmentSecondsLeft, 3);
      expect(m.secondsLeft, 60);
      expect(m.round, isNull);
      expect(m.isFinished, isFalse);
    });

    test('counts the lead-in down 3, 2, 1', () {
      at(const Duration(milliseconds: 500));
      expect(controller.moment.segmentSecondsLeft, 3);
      at(const Duration(milliseconds: 1500));
      expect(controller.moment.segmentSecondsLeft, 2);
      at(const Duration(milliseconds: 2999));
      expect(controller.moment.segmentSecondsLeft, 1);
      expect(controller.moment.isLeadIn, isTrue);
    });

    test('breathes in for 4 s, then out for 6 s, on breath 1', () {
      at(const Duration(seconds: 3));
      var m = controller.moment;
      expect(m.isLeadIn, isFalse);
      expect(m.segmentIndex, 0);
      expect(m.segment.words, 'Breathe in');
      expect(m.round, 1);
      expect(m.secondsLeft, 60);
      expect(m.progress, 0);

      at(const Duration(seconds: 5));
      m = controller.moment;
      expect(m.segment.words, 'Breathe in');
      expect(m.progress, closeTo(0.5, 1e-9));
      expect(m.secondsLeft, 58);

      at(const Duration(seconds: 7));
      m = controller.moment;
      expect(m.segmentIndex, 1);
      expect(m.segment.words, 'Breathe out');
      expect(m.round, 1);
      expect(m.secondsLeft, 56);
    });

    test('breath 2 starts 10 s after the lead-in', () {
      at(const Duration(seconds: 12, milliseconds: 999));
      expect(controller.moment.round, 1);
      at(const Duration(seconds: 13));
      expect(controller.moment.round, 2);
      expect(controller.moment.segment.words, 'Breathe in');
    });

    test('the last breath out ends at 0:00, 63 s after Start', () {
      at(const Duration(seconds: 57));
      var m = controller.moment;
      expect(m.round, 6);
      expect(m.segment.words, 'Breathe out');
      expect(m.secondsLeft, 6);

      at(const Duration(seconds: 62, milliseconds: 999));
      m = controller.moment;
      expect(m.isFinished, isFalse);
      expect(m.secondsLeft, 1);

      at(const Duration(seconds: 63));
      m = controller.moment;
      expect(m.isFinished, isTrue);
      expect(m.secondsLeft, 0);
    });

    test('reports finished once, even if ticked again', () {
      at(const Duration(seconds: 63));
      at(const Duration(seconds: 70));
      at(const Duration(seconds: 90));
      expect(finishedCalls, 1);
      expect(controller.moment.isFinished, isTrue);
    });

    test('a late tick after the end still finishes', () {
      at(const Duration(minutes: 5));
      expect(controller.moment.isFinished, isTrue);
      expect(finishedCalls, 1);
    });

    test('nothing moves before start', () {
      final idle = TimedGuideController(steps, now: () => now);
      addTearDown(idle.dispose);
      now = now.add(const Duration(minutes: 2));
      idle.tick();
      expect(idle.moment.isLeadIn, isTrue);
      expect(idle.moment.secondsLeft, 60);
      expect(idle.moment.isFinished, isFalse);
    });

    test('without a lead-in, the first segment starts at once', () {
      const plain = TimedGuideSteps(
        segments: [
          TimedSegment(words: 'Stretch', length: Duration(seconds: 2)),
          TimedSegment(words: 'Rest', length: Duration(seconds: 1)),
        ],
      );
      final c = TimedGuideController(plain, now: () => now)..start();
      addTearDown(c.dispose);
      expect(c.moment.isLeadIn, isFalse);
      expect(c.moment.segment.words, 'Stretch');
      expect(c.moment.round, isNull);
      now = now.add(const Duration(seconds: 2));
      c.tick();
      expect(c.moment.segment.words, 'Rest');
      now = now.add(const Duration(seconds: 1));
      c.tick();
      expect(c.moment.isFinished, isTrue);
    });
  });
}
