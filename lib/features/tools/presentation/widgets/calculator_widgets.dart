import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_fonts.dart';
import '../../../../shared/widgets/pressable.dart';

/// Accepts an optional leading minus followed by digits, and nothing else.
/// The numeric keyboard alone does not keep letters out — a hardware keyboard
/// or a paste reaches the field, and `int.tryParse` then silently scores 0.
class _SignedIntegerFormatter extends TextInputFormatter {
  static final _allowed = RegExp(r'^-?\d*$');

  const _SignedIntegerFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _allowed.hasMatch(newValue.text) ? newValue : oldValue;
}

/// Horizontal row of selectable chips with a leading caption label.
class SelectorChipRow extends StatelessWidget {
  final String label;
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const SelectorChipRow({
    super.key,
    required this.label,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              color: context.colors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ).kr,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  _Chip(
                    label: labels[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: selected,
      minTarget: true,
      child: AnimatedContainer(
        duration: stateMotion(context),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? context.colors.surfaceHigh : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? context.colors.primary
                : context.colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.spaceGrotesk(
            color: selected
                ? context.colors.primary
                : context.colors.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ).kr,
        ),
      ),
    );
  }
}

/// Label + numeric entry field row, matching the 7 Wonders Duel styling.
class ScoreInputRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool signed;

  const ScoreInputRow({
    super.key,
    required this.label,
    required this.controller,
    this.signed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 6,
          child: Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              color: context.colors.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ).kr,
          ),
        ),
        Expanded(
          flex: 3,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.numberWithOptions(
              decimal: false,
              signed: signed,
            ),
            inputFormatters: [
              if (signed)
                const _SignedIntegerFormatter()
              else
                FilteringTextInputFormatter.digitsOnly,
            ],
            textAlign: TextAlign.center,
            style: GoogleFonts.newsreader(
              color: context.colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ).kr,
            decoration: InputDecoration(
              isDense: true,
              hintText: '0',
              hintStyle: GoogleFonts.newsreader(
                color: context.colors.outline,
                fontSize: 18,
              ).kr,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 8,
              ),
              filled: true,
              fillColor: context.colors.surfaceHigh,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: context.colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: context.colors.primary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom bar with the selected player's total and an optional result line.
class CalculatorTotalsBar extends StatelessWidget {
  final int total;
  final String totalLabel;
  final String? resultLabel;

  const CalculatorTotalsBar({
    super.key,
    required this.total,
    required this.totalLabel,
    this.resultLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: context.colors.appBarBackground,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                totalLabel,
                style: GoogleFonts.spaceGrotesk(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ).kr,
              ),
              Text(
                total.toString(),
                style: GoogleFonts.newsreader(
                  color: context.colors.primary,
                  fontSize: 38,
                  fontWeight: FontWeight.w600,
                ).kr,
              ),
            ],
          ),
          if (resultLabel != null) ...[
            const SizedBox(height: 6),
            Text(
              resultLabel!,
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ).kr,
            ),
          ],
        ],
      ),
    );
  }
}
