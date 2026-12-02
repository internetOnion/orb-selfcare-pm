import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, per Exercise id, whether its "why it helps" text has been
/// shown, with shared_preferences (#43).
///
/// UI code should watch [whyItHelpsOpensByItselfProvider] instead.
class WhyItHelpsRepository {
  WhyItHelpsRepository({Future<SharedPreferences>? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _prefs;

  static String _seenKey(String exerciseId) =>
      'exercise.whyItHelpsSeen.$exerciseId';

  /// Whether the "why it helps" text of [exerciseId] is shown for the first
  /// time now. Returns true once per Exercise, then false: it marks the text
  /// as seen.
  Future<bool> takeFirstView(String exerciseId) async {
    final prefs = await _prefs;
    final key = _seenKey(exerciseId);
    if (prefs.getBool(key) ?? false) return false;
    await prefs.setBool(key, true);
    return true;
  }
}

final whyItHelpsRepositoryProvider = Provider<WhyItHelpsRepository>(
  (ref) => WhyItHelpsRepository(),
);

/// Whether an Exercise's intro opens its "why it helps" text by itself on
/// this visit: true the first time the intro is shown, false after that,
/// when the text sits behind the info button.
///
/// It is decided once per visit and kept while the intro watches it, so the
/// text stays open for the whole first visit.
final whyItHelpsOpensByItselfProvider = FutureProvider.autoDispose
    .family<bool, String>(
      (ref, exerciseId) =>
          ref.read(whyItHelpsRepositoryProvider).takeFirstView(exerciseId),
    );
