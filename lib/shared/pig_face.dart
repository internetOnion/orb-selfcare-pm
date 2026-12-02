import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme/tokens.dart';
import 'pig_pose.dart';

export 'pig_pose.dart' show PigPose;

/// The Pig D pose to show for [done] of [total] Habits today.
///
/// - Nothing ticked yet: [PigPose.curious]
/// - Some ticked: [PigPose.joyful]
/// - Everything ticked: [PigPose.cheering]
PigPose pigPoseForProgress({required int done, required int total}) {
  if (total > 0 && done >= total) return PigPose.cheering;
  if (done == 0) return PigPose.curious;
  return PigPose.joyful;
}

/// The soft background colour behind the face for a pose.
Color pigFaceTint(PigPose pose) => switch (pose) {
  PigPose.cheering || PigPose.joyful => Mood.excited.color,
  PigPose.curious => Mood.sleepy.color,
  _ => OrbColors.mist,
};

/// Just Pig D's face: the full-body pose SVG, zoomed in and cropped to a
/// circle, on a soft tinted background. Pops in with a bounce when the pose
/// changes. Decorative only, so it is hidden from TalkBack.
///
/// If the crop sits too high or low for your art, tune [zoom] (bigger zooms
/// in more) and [alignment] (which part of the SVG stays visible, for example
/// `Alignment(0, -0.6)` to move the crop down a little).
class PigFace extends StatelessWidget {
  const PigFace({
    super.key,
    required this.pose,
    this.size = 44,
    this.zoom = 1.7,
    this.alignment = Alignment.topCenter,
  });

  final PigPose pose;
  final double size;
  final double zoom;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final inner = size * zoom;
    return ExcludeSemantics(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.elasticOut,
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Container(
          key: ValueKey(pose),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: pigFaceTint(pose),
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: OverflowBox(
              alignment: alignment,
              minWidth: 0,
              minHeight: 0,
              maxWidth: inner,
              maxHeight: inner,
              child: SvgPicture.asset(
                pose.asset,
                width: inner,
                height: inner,
              ),
            ),
          ),
        ),
      ),
    );
  }
}