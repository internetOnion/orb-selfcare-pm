import 'package:flutter/material.dart';

import '../../data/exercise/need.dart';

/// The icon shown with each Need.
IconData needIcon(Need need) => switch (need) {
  Need.calmDown => Icons.air_rounded,
  Need.sleepBetter => Icons.bedtime_outlined,
  Need.move => Icons.directions_walk_rounded,
  Need.bePresent => Icons.spa_outlined,
  Need.connect => Icons.favorite_border_rounded,
  Need.grow => Icons.eco_outlined,
};
