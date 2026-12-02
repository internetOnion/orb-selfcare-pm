/// The fixed set of icons a Habit can have (#60).
///
/// The [name]s are stable ids, stored in the database: never rename one.
/// New icons can be added at any time; an id the app no longer knows reads
/// as [HabitIcon.fallback]. The Material icon for each lives in
/// `habitIconData` (`lib/shared/habit_icon_data.dart`) and its TalkBack name
/// in `HabitIconCopy.name`.
///
/// Shown in this order in the icon picker.
enum HabitIcon {
  sparkle,
  water,
  meal,
  tea,
  cooking,
  sun,
  moon,
  bed,
  alarm,
  shower,
  breath,
  calmPose,
  eye,
  flower,
  leaf,
  park,
  walk,
  stairs,
  run,
  stretch,
  weights,
  heart,
  smile,
  kindness,
  friends,
  family,
  call,
  message,
  pet,
  book,
  study,
  notes,
  idea,
  music,
  art,
  tidy,
  checklist,
  savings,
  phoneAway,
  star;

  /// The icon shown for a Habit made before icons existed, or whose stored
  /// id is unknown.
  static const fallback = HabitIcon.sparkle;

  /// The icon with id [name], or [fallback] if [name] is null or unknown.
  static HabitIcon fromId(String? name) => _byName[name] ?? HabitIcon.fallback;

  static final _byName = HabitIcon.values.asNameMap();
}
