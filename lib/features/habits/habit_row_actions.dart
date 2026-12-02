import 'package:flutter/material.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit.dart';
import '../../shared/copy.dart';

/// Asks the user before archiving (deleting) [habit] (PMG6-80).
///
/// Returns `true` if the user confirms deletion, `false` otherwise.
Future<bool> confirmDeleteHabit(BuildContext context, Habit habit) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: OrbColors.surface,
      title: const Text(HabitSetupCopy.deleteTitle),
      content: Text(HabitSetupCopy.deleteBody(habit.title)),
      actions: [
        TextButton(
          key: const ValueKey('habit-delete-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(HabitSetupCopy.cancel),
        ),
        TextButton(
          key: const ValueKey('habit-delete-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: OrbColors.error),
          child: const Text(HabitSetupCopy.deleteConfirm),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Asks "Discard changes?" when leaving the setup screen with unsaved edits
/// (PMG6-80).
///
/// Returns `true` if the user wants to discard and leave.
Future<bool> confirmDiscardHabitChanges(BuildContext context) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: OrbColors.surface,
      title: const Text(HabitSetupCopy.discardTitle),
      content: const Text(HabitSetupCopy.discardBody),
      actions: [
        TextButton(
          key: const ValueKey('habit-discard-keep'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(HabitSetupCopy.keepEditing),
        ),
        TextButton(
          key: const ValueKey('habit-discard-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: OrbColors.error),
          child: const Text(HabitSetupCopy.discardConfirm),
        ),
      ],
    ),
  );
  return discard ?? false;
}

/// Optional row menu for a Habit row (PMG6-80): offers Edit and Delete.
///
/// Long-pressing a Habit row can either jump directly to edit via
/// `HabitRoutes.openEdit` or show this sheet.
Future<void> showHabitRowMenu(
  BuildContext context, {
  required Habit habit,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) async {
  final text = Theme.of(context).textTheme;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: OrbColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(OrbRadii.xl)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbSpacing.screen,
          OrbSpacing.lg,
          OrbSpacing.screen,
          OrbSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              habit.title,
              style: text.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: OrbSpacing.md),
            const Divider(),
            _MenuRow(
              key: const ValueKey('habit-menu-edit'),
              icon: Icons.edit_outlined,
              label: HabitSetupCopy.editAction,
              color: OrbColors.ink,
              onTap: () {
                Navigator.of(sheetContext).pop();
                onEdit();
              },
            ),
            const Divider(),
            _MenuRow(
              key: const ValueKey('habit-menu-delete'),
              icon: Icons.delete_outline_rounded,
              label: HabitSetupCopy.deleteAction,
              color: OrbColors.error,
              onTap: () {
                Navigator.of(sheetContext).pop();
                onDelete();
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(OrbRadii.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: OrbSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: OrbSpacing.md),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
