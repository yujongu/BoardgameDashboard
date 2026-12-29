import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_fonts.dart';
import 'participant_list_section.dart';
import 'participant_picker_controller.dart';
import '../../shared/widgets/app_search_field.dart';

class ParticipantPickerBottomSheet extends ConsumerStatefulWidget {
  final void Function(String name, String? userId) onAdd;

  /// User ids already in the play, passed down to mark them "Added".
  final Set<String> addedUserIds;

  /// True when the play is already at the game's maximum player count.
  final bool atMax;

  const ParticipantPickerBottomSheet({
    super.key,
    required this.onAdd,
    required this.addedUserIds,
    required this.atMax,
  });

  @override
  ConsumerState<ParticipantPickerBottomSheet> createState() =>
      _ParticipantPickerBottomSheetState();
}

class _ParticipantPickerBottomSheetState
    extends ConsumerState<ParticipantPickerBottomSheet> {
  final _searchController = TextEditingController();
  String? _addedGuestName;
  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(participantPickerProvider.notifier)
          .setQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onAdd(String name, String? userId) {
    widget.onAdd(name, userId);
    if (userId == null) {
      _searchController.clear();
      _resetTimer?.cancel();
      setState(() => _addedGuestName = name);
      _resetTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _addedGuestName = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final atMax = widget.atMax;

    final height = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // A landscape phone with the keyboard up: the list matters more than a title.
    final tight = height - keyboard < 320;

    return SizedBox(
      height: height * (tight ? 0.95 : 0.85),
      child: Container(
        // The sheet keeps its place while the keyboard is up, so the list has
        // to end above it: "Add guest" is its last row.
        padding: EdgeInsets.only(bottom: keyboard),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Column(
          children: [
            if (!tight) _handle(),
            // Also where an added guest is confirmed.
            if (!tight || _addedGuestName != null) _sheetTitle(),
            if (!tight) Container(height: 1, color: context.colors.amberBorder),
            Padding(
              // Keeps focus when the title above comes and goes.
              key: const ValueKey('search'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: AppSearchField(
                controller: _searchController,
                hint: AppStrings.of(context).participantSearchHint,
              ),
            ),
            if (atMax)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Text(
                  AppStrings.of(context).participantMaxReached,
                  style: GoogleFonts.spaceGrotesk(
                    color: context.colors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ).kr,
                ),
              ),
            Expanded(
              child: ParticipantListSection(
                onAdd: _onAdd,
                addedUserIds: widget.addedUserIds,
                atMax: atMax,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _handle() => Container(
    margin: const EdgeInsets.only(top: 12, bottom: 4),
    width: 40,
    height: 4,
    decoration: BoxDecoration(
      color: context.colors.outlineVariant,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _sheetTitle() {
    final s = AppStrings.of(context);
    final guestName = _addedGuestName;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        guestName != null
            ? s.participantGuestAdded(guestName)
            : s.participantAddTitle,
        style: GoogleFonts.spaceGrotesk(
          color: guestName != null
              ? context.colors.primary
              : context.colors.outline,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
        ).kr,
      ),
    );
  }
}
