import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/exercise/why_it_helps.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const breathing = 'one-minute-breathing';
  const stretch = 'desk-stretch';

  /// One visit to an Exercise's intro: a fresh container, as a new screen
  /// (or a restart) reads the stored flags again.
  Future<bool> opensByItself(String id) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container.read(whyItHelpsOpensByItselfProvider(id).future);
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('opens by itself the first time an intro is shown', () async {
    expect(await opensByItself(breathing), isTrue);
  });

  test('stays behind the info button on later visits', () async {
    await opensByItself(breathing);

    expect(await opensByItself(breathing), isFalse);
    expect(await opensByItself(breathing), isFalse);
  });

  test('is remembered per Exercise', () async {
    await opensByItself(breathing);

    expect(await opensByItself(stretch), isTrue);
    expect(await opensByItself(stretch), isFalse);
  });

  test('stays open for the whole first visit', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final sub = container.listen(
      whyItHelpsOpensByItselfProvider(breathing),
      (_, _) {},
    );
    await container.read(whyItHelpsOpensByItselfProvider(breathing).future);

    // Reading it again while the intro is still on screen does not close it.
    expect(
      await container.read(whyItHelpsOpensByItselfProvider(breathing).future),
      isTrue,
    );
    sub.close();
  });

  test('closing the intro and opening it again keeps it closed', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = whyItHelpsOpensByItselfProvider(breathing);

    final first = container.listen(provider, (_, _) {});
    expect(await container.read(provider.future), isTrue);

    // Leaving the intro: nothing watches the provider, so it is disposed.
    first.close();
    await container.pump();

    final second = container.listen(provider, (_, _) {});
    expect(await container.read(provider.future), isFalse);
    second.close();
  });

  test('a seen flag from before a restart is kept', () async {
    SharedPreferences.setMockInitialValues({
      'exercise.whyItHelpsSeen.$breathing': true,
    });

    expect(await opensByItself(breathing), isFalse);
    expect(await opensByItself(stretch), isTrue);
  });
}
