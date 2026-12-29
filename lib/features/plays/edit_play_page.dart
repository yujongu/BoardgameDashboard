import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/models/play.dart';
import '../../shared/repositories/game_catalog_repository.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_fonts.dart';
import '../../shared/widgets/game_picker_sheet.dart';
import 'participant_picker_sheet.dart';
import '../../shared/widgets/pressable.dart';
import 'score_input.dart';
import 'discard_guard.dart';

// ─── Player entry (local state holder) ───────────────────────────────────────

class _PlayerEntry {
  _PlayerEntry({this.userId, double? score}) {
    if (score != null) scoreController.text = _formatScore(score);
  }

  final TextEditingController nameController = TextEditingController();
  final TextEditingController scoreController = TextEditingController();
  bool isWinner = false;
  final String? userId;

  double? get score => parseScore(scoreController.text);

  void dispose() {
    nameController.dispose();
    scoreController.dispose();
  }
}

/// Renders a score as an int when whole (12 not 12.0), else with its decimals.
String _formatScore(double score) => score == score.truncateToDouble()
    ? score.toInt().toString()
    : score.toString();

// ─── Screen ───────────────────────────────────────────────────────────────────

class EditPlayPage extends StatefulWidget {
  final PlayDetail detail;

  const EditPlayPage({super.key, required this.detail});

  @override
  State<EditPlayPage> createState() => _EditPlayPageState();
}

class _EditPlayPageState extends State<EditPlayPage> {
  late String _gameId;
  late String _gameName;
  late DateTime _playedAt;
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  final List<_PlayerEntry> _players = [];
  String? _currentUserId;

  /// The selected game's own maximum, resolved from the catalog.
  ///
  /// A play stores only gameId/gameName, so this is loaded asynchronously on
  /// open and refreshed from the CatalogGame when the game is switched. Stays
  /// null while loading, and for a play whose game is no longer in the catalog;
  /// [_effectiveMax] falls back to the platform ceiling in both cases.
  int? _gameMaxPlayers;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _gameId = widget.detail.gameId;
    _gameName = widget.detail.gameName;
    _playedAt = widget.detail.playedAt.toLocal();
    _locationController.text = widget.detail.location ?? '';
    _notesController.text = widget.detail.notes ?? '';

    for (final p in widget.detail.participants) {
      final entry = _PlayerEntry(userId: p.userId, score: p.score);
      entry.nameController.text = p.name;
      entry.isWinner = p.isWinner;
      entry.nameController.addListener(() => setState(() {}));
      _players.add(entry);
    }

    _loadGameLimits();
  }

  Future<void> _loadGameLimits() async {
    final gameId = _gameId;
    try {
      final game = await GameCatalogRepository.instance.fetchGameById(gameId);
      // The page can be popped, or another game picked, while the read is in
      // flight.
      if (!mounted || _gameId != gameId) return;
      setState(() => _gameMaxPlayers = game?.maxPlayers);
    } catch (_) {
      // Offline: the platform ceiling stands in for the game's own maximum.
    }
  }

  @override
  void dispose() {
    _locationController.dispose();
    _notesController.dispose();
    for (final p in _players) {
      p.dispose();
    }
    super.dispose();
  }

  /// The game's own maximum, clamped to the platform ceiling the server
  /// enforces. Falls back to the ceiling alone while the catalog read is in
  /// flight or when the game is not in the catalog.
  int get _effectiveMax => math.min(
    _gameMaxPlayers ?? kMaxParticipantsPerPlay,
    kMaxParticipantsPerPlay,
  );

  /// True when the play holds more players than the game allows.
  ///
  /// Reachable two ways: switching to a game with a smaller maximum, and
  /// opening a play that already exceeded it (older plays predate this check).
  /// Participants are deliberately not pruned automatically — same reasoning as
  /// Add Play, silently deleting a user's players is worse than blocking save.
  bool get _aboveMax => _players.length > _effectiveMax;

  bool get _canSave =>
      _players.isNotEmpty &&
      !_aboveMax &&
      _players.any((p) => p.nameController.text.trim().isNotEmpty) &&
      _hasWinner;

  bool get _hasWinner => _players.any(
    (p) => p.isWinner && p.nameController.text.trim().isNotEmpty,
  );

  bool _isDirty() {
    final d = widget.detail;
    final before = d.participants;
    if (_gameId != d.gameId ||
        _playedAt != d.playedAt.toLocal() ||
        _locationController.text != (d.location ?? '') ||
        _notesController.text != (d.notes ?? '') ||
        _players.length != before.length) {
      return true;
    }
    for (var i = 0; i < before.length; i++) {
      final p = _players[i];
      if (p.userId != before[i].userId ||
          p.nameController.text != before[i].name ||
          p.isWinner != before[i].isWinner ||
          p.score != before[i].score) {
        return true;
      }
    }
    return false;
  }

  Future<void> _showGamePicker() async {
    // Else the keyboard comes back over the form when the sheet closes.
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GamePickerSheet(
        onSelect: (game) {
          setState(() {
            _gameId = game.gameId;
            _gameName = game.name;
            // The picker hands over a full CatalogGame, so the new limits are
            // already here — no second catalog read needed.
            _gameMaxPlayers = game.maxPlayers;
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _pickDate() async {
    // Else the keyboard comes back over the form when the sheet closes.
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _playedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: context.colors.primary,
            onPrimary: context.colors.onPrimary,
            surface: context.colors.surface,
            onSurface: context.colors.onSurface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _playedAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _playedAt.hour,
          _playedAt.minute,
          _playedAt.second,
          _playedAt.millisecond,
          _playedAt.microsecond,
        );
      });
    }
  }

  Future<void> _showParticipantPicker() async {
    // Else the keyboard comes back over the form when the sheet closes.
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // StatefulBuilder so the sheet re-renders as players are added while it
      // is open; the parent's setState alone does not rebuild a route's sheet.
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => ParticipantPickerBottomSheet(
          onAdd: (name, userId) {
            final entry = _PlayerEntry(userId: userId);
            entry.nameController.text = name;
            entry.nameController.addListener(() => setState(() {}));
            setState(() => _players.add(entry));
            setSheetState(() {});
          },
          // Marks players already in the play so they cannot be added twice.
          addedUserIds: _players
              .where((p) => p.userId != null)
              .map((p) => p.userId!)
              .toSet(),
          atMax: _players.length >= _effectiveMax,
        ),
      ),
    );
  }

  void _removePlayer(int index) {
    setState(() {
      _players[index].dispose();
      _players.removeAt(index);
    });
  }

  void _save() {
    final participants = _players
        .where((p) => p.nameController.text.trim().isNotEmpty)
        .map(
          (p) => ParticipantInput(
            userId: p.userId,
            name: p.nameController.text.trim(),
            isWinner: p.isWinner,
            score: p.score,
          ),
        )
        .toList();

    if (participants.isEmpty) return;
    if (!participants.any((p) => p.isWinner)) return;
    if (_aboveMax) return;

    final location = _locationController.text.trim();
    final notes = _notesController.text.trim();
    Navigator.of(context).pop(
      UpdatePlayInput(
        playId: widget.detail.playId,
        gameId: _gameId,
        gameName: _gameName,
        playedAt: _playedAt,
        participants: participants,
        location: location.isNotEmpty ? location : null,
        notes: notes.isNotEmpty ? notes : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    // A landscape phone with the keyboard up: Save scrolls with the form, or
    // it would leave the fields no room.
    final tight =
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom <
        320;
    final saveBar = _SaveBar(
      enabled: _canSave,
      loading: false,
      onTap: _save,
      label: _aboveMax
          ? s.maxPlayersExceeded(_players.length - _effectiveMax, _effectiveMax)
          : !_hasWinner
          ? s.addPlayPickWinner
          : null,
    );
    return DiscardGuard(
      isDirty: _isDirty,
      fields: [
        _locationController,
        _notesController,
        for (final p in _players) p.scoreController,
      ],
      child: Scaffold(
        backgroundColor: context.colors.background,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: context.colors.appBarBackground,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.colors.primary),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            s.editPlayTitle,
            style: GoogleFonts.newsreader(
              color: context.colors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              fontStyle: FontStyle.italic,
              letterSpacing: 3,
            ).kr,
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: context.colors.amberBorder),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionLabel(s.addPlaySectionGame),
                    const SizedBox(height: 8),
                    _GamePicker(gameName: _gameName, onTap: _showGamePicker),
                    const SizedBox(height: 24),
                    _SectionLabel(s.addPlaySectionSession),
                    const SizedBox(height: 8),
                    _DateRow(date: _playedAt, onTap: _pickDate),
                    const SizedBox(height: 10),
                    _StyledField(
                      controller: _locationController,
                      hint: s.addPlayLocationHint,
                      icon: Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 10),
                    _StyledField(
                      controller: _notesController,
                      hint: s.addPlayNotesHint,
                      icon: Icons.notes_outlined,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),
                    _SectionLabel(s.addPlayPlayers),
                    const SizedBox(height: 8),
                    ..._players.asMap().entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _PlayerRow(
                          entry: e.value,
                          readOnly:
                              e.value.userId != null &&
                              e.value.userId == _currentUserId,
                          canRemove: e.value.userId != _currentUserId,
                          onToggleWinner: () => setState(
                            () => e.value.isWinner = !e.value.isWinner,
                          ),
                          onRemove: () => _removePlayer(e.key),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _AddPlayerButton(onTap: _showParticipantPicker),
                    const SizedBox(height: 32),
                    if (tight) saveBar,
                  ],
                ),
              ),
            ),
            if (!tight) saveBar,
          ],
        ),
      ),
    );
  }
}

// ─── Form sub-widgets ─────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: GoogleFonts.spaceGrotesk(
            color: context.colors.outline,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
          ).kr,
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: context.colors.amberBorder),
      ],
    );
  }
}

class _GamePicker extends StatelessWidget {
  final String gameName;
  final VoidCallback onTap;

  const _GamePicker({required this.gameName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: context.colors.surfaceHigh,
          border: Border.all(color: context.colors.amberBorder),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Icon(
              Icons.casino_outlined,
              color: context.colors.outline,
              size: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                gameName,
                style: GoogleFonts.newsreader(
                  color: context.colors.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ).kr,
              ),
            ),
            Icon(Icons.chevron_right, color: context.colors.outline, size: 20),
          ],
        ),
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DateRow({required this.date, required this.onTap});

  static String _fmt(DateTime d) {
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${m[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: context.colors.surfaceHigh,
          border: Border.all(color: context.colors.amberBorder),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              color: context.colors.outline,
              size: 16,
            ),
            const SizedBox(width: 12),
            Text(
              _fmt(date),
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.onSurface,
                fontSize: 14,
              ).kr,
            ),
            const Spacer(),
            Icon(Icons.chevron_right, color: context.colors.outline, size: 20),
          ],
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final _PlayerEntry entry;
  final bool readOnly;
  final bool canRemove;
  final VoidCallback onToggleWinner;
  final VoidCallback onRemove;

  const _PlayerRow({
    required this.entry,
    required this.onToggleWinner,
    required this.onRemove,
    this.readOnly = false,
    this.canRemove = true,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: stateMotion(context),
      constraints: const BoxConstraints(minHeight: 50),
      decoration: BoxDecoration(
        color: context.colors.surfaceHigh,
        border: Border.all(
          color: entry.isWinner
              ? context.colors.primary.withAlpha(120)
              : context.colors.amberBorder,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: entry.nameController,
              readOnly: readOnly,
              enableInteractiveSelection: !readOnly,
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.onSurface,
                fontSize: 14,
              ).kr,
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: AppStrings.of(context).addPlayPlayerNameHint,
                hintStyle: GoogleFonts.spaceGrotesk(
                  color: context.colors.outline,
                  fontSize: 14,
                ).kr,
              ),
            ),
          ),
          _ScoreField(controller: entry.scoreController),
          IconButton(
            onPressed: onToggleWinner,
            tooltip: AppStrings.of(context).playerWinner,
            isSelected: entry.isWinner,
            constraints: const BoxConstraints.tightFor(width: 44, height: 48),
            padding: EdgeInsets.zero,
            style: const ButtonStyle(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(
              Icons.emoji_events_outlined,
              color: context.colors.outline,
              size: 20,
            ),
            selectedIcon: Icon(
              Icons.emoji_events,
              color: context.colors.primary,
              size: 20,
            ),
          ),
          if (canRemove)
            IconButton(
              onPressed: onRemove,
              tooltip: AppStrings.of(context).playerRemove,
              constraints: const BoxConstraints.tightFor(width: 44, height: 48),
              padding: EdgeInsets.zero,
              style: const ButtonStyle(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(Icons.close, color: context.colors.outline, size: 18),
            )
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }
}

class _StyledField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final int maxLines;

  const _StyledField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.colors.surfaceHigh,
        border: Border.all(color: context.colors.amberBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 15),
            child: Icon(icon, color: context.colors.outline, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.onSurface,
                fontSize: 14,
              ).kr,
              decoration: InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                hintText: hint,
                hintStyle: GoogleFonts.spaceGrotesk(
                  color: context.colors.outline,
                  fontSize: 14,
                ).kr,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreField extends StatelessWidget {
  final TextEditingController controller;

  const _ScoreField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      child: TextField(
        controller: controller,
        inputFormatters: [scoreInputFormatter],
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        textAlign: TextAlign.center,
        style: GoogleFonts.spaceGrotesk(
          color: context.colors.onSurface,
          fontSize: 14,
        ).kr,
        decoration: InputDecoration(
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: AppStrings.of(context).scoreHint,
          hintStyle: GoogleFonts.spaceGrotesk(
            color: context.colors.outline,
            fontSize: 14,
          ).kr,
        ),
      ),
    );
  }
}

class _AddPlayerButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddPlayerButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          border: Border.all(color: context.colors.outlineVariant),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: context.colors.outline, size: 16),
            const SizedBox(width: 6),
            Text(
              AppStrings.of(context).editPlayAddPlayer,
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.outline,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
              ).kr,
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  /// Overrides the default "Save changes" caption. Used to say *why* saving is
  /// blocked, so an over-capacity play does not just grey out silently.
  final String? label;

  const _SaveBar({
    required this.enabled,
    required this.loading,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Pressable(
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: stateMotion(context),
            height: 52,
            decoration: BoxDecoration(
              color: enabled
                  ? context.colors.primary
                  : context.colors.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.colors.onPrimary,
                      ),
                    )
                  : Text(
                      label ?? AppStrings.of(context).editPlaySaveChanges,
                      style: GoogleFonts.spaceGrotesk(
                        color: enabled
                            ? context.colors.onPrimary
                            : context.colors.outline,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ).kr,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
