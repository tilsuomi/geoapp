import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';

/// Asks before a destructive step. True only when [action] was chosen.
Future<bool> confirm(BuildContext context, {required String title, required String message, required String action}) async {
  final p = Palette.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.panel)),
      title: Text(title, style: TextStyles.title2.copyWith(color: p.label)),
      content: Text(message, style: TextStyles.body.copyWith(color: p.secondaryLabel)),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel', style: TextStyles.callout.copyWith(color: p.accent)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action, style: TextStyles.callout.copyWith(color: p.wrong, fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );
  return ok ?? false;
}
