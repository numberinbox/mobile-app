import 'package:flutter/widgets.dart';

/// Branding for the launch and sign-in routes when a host embeds Mail.
class EntryBranding extends InheritedWidget {
  const EntryBranding({
    super.key,
    required this.markAsset,
    required this.wordmarkAsset,
    required this.actionGradient,
    required super.child,
  });

  final String markAsset;
  final String wordmarkAsset;
  final Gradient actionGradient;

  static EntryBranding? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EntryBranding>();

  @override
  bool updateShouldNotify(EntryBranding oldWidget) =>
      markAsset != oldWidget.markAsset ||
      wordmarkAsset != oldWidget.wordmarkAsset ||
      actionGradient != oldWidget.actionGradient;
}
