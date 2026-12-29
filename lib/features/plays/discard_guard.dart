import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_fonts.dart';

/// Asks before the back button or gesture throws away an unsaved form. On iOS
/// a filled form ignores the edge swipe instead; an untouched one follows it.
///
/// Leaving through `Navigator.pop` (a successful save) is not intercepted; the
/// form's own back arrow must use `maybePop` so that it is.
class DiscardGuard extends StatelessWidget {
  final bool Function() isDirty;

  /// The form's text fields: [isDirty] is read again when one changes.
  final List<Listenable> fields;

  /// True while a save is in flight, when leaving is ignored.
  final bool saving;
  final Widget child;

  const DiscardGuard({
    super.key,
    required this.isDirty,
    required this.fields,
    this.saving = false,
    required this.child,
  });

  Future<void> _onBack(BuildContext context) async {
    if (saving) return;
    final navigator = Navigator.of(context);
    if (await _confirm(context) == true) {
      if (navigator.mounted) navigator.pop();
    }
  }

  Future<bool?> _confirm(BuildContext context) {
    final s = AppStrings.of(context);
    TextStyle action(Color color) => GoogleFonts.spaceGrotesk(
      color: color,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.5,
    ).kr;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.colors.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text(
          s.discardTitle,
          style: GoogleFonts.newsreader(
            color: context.colors.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ).kr,
        ),
        content: Text(
          s.discardBody,
          style: GoogleFonts.spaceGrotesk(
            color: context.colors.outline,
            fontSize: 14,
          ).kr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              s.discardKeepEditing,
              style: action(context.colors.outline),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.discardConfirm, style: action(Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(fields),
      builder: (context, child) => PopScope(
        canPop: !saving && !isDirty(),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _onBack(context);
        },
        child: child!,
      ),
      child: child,
    );
  }
}
