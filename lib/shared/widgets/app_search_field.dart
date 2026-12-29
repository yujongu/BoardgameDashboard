import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// The app's bordered search box, with a clear button once there is text.
class AppSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;

  /// Shows a small spinner in place of the clear button.
  final bool busy;

  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon = Icons.search,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: context.colors.surfaceHigh,
        border: Border.all(color: context.colors.amberBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(icon, color: context.colors.outline, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.onSurface,
                fontSize: 14,
              ).kr,
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: hint,
                hintStyle: GoogleFonts.spaceGrotesk(
                  color: context.colors.outline,
                  fontSize: 14,
                ).kr,
              ),
            ),
          ),
          if (busy)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: context.colors.outline,
                ),
              ),
            )
          else
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox(width: 12)
                  : IconButton(
                      onPressed: controller.clear,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).clearButtonTooltip,
                      icon: Icon(
                        Icons.close,
                        color: context.colors.outline,
                        size: 18,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
