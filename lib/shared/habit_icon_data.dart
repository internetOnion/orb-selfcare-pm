import 'package:flutter/material.dart';

import '../data/habit/habit_icon.dart';

/// The Material icon drawn for each [HabitIcon] (#60). Its TalkBack name is
/// `HabitIconCopy.name`.
IconData habitIconData(HabitIcon icon) => switch (icon) {
  HabitIcon.sparkle => Icons.auto_awesome_outlined,
  HabitIcon.water => Icons.water_drop_outlined,
  HabitIcon.meal => Icons.restaurant_outlined,
  HabitIcon.tea => Icons.emoji_food_beverage_outlined,
  HabitIcon.cooking => Icons.soup_kitchen_outlined,
  HabitIcon.sun => Icons.wb_sunny_outlined,
  HabitIcon.moon => Icons.bedtime_outlined,
  HabitIcon.bed => Icons.bed_outlined,
  HabitIcon.shower => Icons.shower_outlined,
  HabitIcon.breath => Icons.air_rounded,
  HabitIcon.calmPose => Icons.self_improvement_rounded,
  HabitIcon.flower => Icons.spa_outlined,
  HabitIcon.leaf => Icons.eco_outlined,
  HabitIcon.park => Icons.park_outlined,
  HabitIcon.walk => Icons.directions_walk_rounded,
  HabitIcon.run => Icons.directions_run_rounded,
  HabitIcon.stretch => Icons.sports_gymnastics_rounded,
  HabitIcon.weights => Icons.fitness_center_rounded,
  HabitIcon.heart => Icons.favorite_border_rounded,
  HabitIcon.smile => Icons.sentiment_satisfied_alt_rounded,
  HabitIcon.kindness => Icons.volunteer_activism_outlined,
  HabitIcon.friends => Icons.people_outline_rounded,
  HabitIcon.family => Icons.family_restroom_rounded,
  HabitIcon.call => Icons.call_outlined,
  HabitIcon.message => Icons.chat_bubble_outline_rounded,
  HabitIcon.pet => Icons.pets_rounded,
  HabitIcon.book => Icons.menu_book_rounded,
  HabitIcon.study => Icons.school_outlined,
  HabitIcon.notes => Icons.edit_note_rounded,
  HabitIcon.idea => Icons.lightbulb_outline_rounded,
  HabitIcon.music => Icons.music_note_rounded,
  HabitIcon.art => Icons.palette_outlined,
  HabitIcon.tidy => Icons.cleaning_services_outlined,
  HabitIcon.checklist => Icons.checklist_rounded,
  HabitIcon.phoneAway => Icons.mobile_off_rounded,
  HabitIcon.star => Icons.star_outline_rounded,
};
