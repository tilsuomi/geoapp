import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// Reads [message] out with VoiceOver or TalkBack; silent otherwise.
void announce(BuildContext context, String message) {
  SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context));
}

/// The key that submits a typed answer: Enter on a keyboard, Done on touch.
String submitKey(BuildContext context) => switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.android => 'Tap Done',
      _ => 'Press Enter',
    };
