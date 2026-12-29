import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import '../presentation/widgets/calculator_widgets.dart';

/// Grand total for one player: the sum of the six god-card scoring categories,
/// each entered as its final point value.
int concordiaTotal({
  required int vesta,
  required int jupiter,
  required int saturnus,
  required int mercurius,
  required int mars,
  required int minerva,
}) {
  return vesta + jupiter + saturnus + mercurius + mars + minerva;
}

/// Indices of the highest-scoring player(s); tied players share the win.
List<int> concordiaWinners(List<int> totals) {
  if (totals.isEmpty) return const [];
  final maxTotal = totals.reduce(math.max);
  return [
    for (var i = 0; i < totals.length; i++)
      if (totals[i] == maxTotal) i,
  ];
}

enum ConcordiaScoreCategory {
  vesta,
  jupiter,
  saturnus,
  mercurius,
  mars,
  minerva,
}

extension ConcordiaScoreCategoryL10n on ConcordiaScoreCategory {
  String label(AppStrings s) => switch (this) {
    ConcordiaScoreCategory.vesta => s.concVesta,
    ConcordiaScoreCategory.jupiter => s.concJupiter,
    ConcordiaScoreCategory.saturnus => s.concSaturnus,
    ConcordiaScoreCategory.mercurius => s.concMercurius,
    ConcordiaScoreCategory.mars => s.concMars,
    ConcordiaScoreCategory.minerva => s.concMinerva,
  };
}

const _kMinPlayers = 2;
const _kMaxPlayers = 5;

class ConcordiaCalculatorScreen extends StatefulWidget {
  const ConcordiaCalculatorScreen({super.key});

  @override
  State<ConcordiaCalculatorScreen> createState() =>
      _ConcordiaCalculatorScreenState();
}

class _ConcordiaCalculatorScreenState extends State<ConcordiaCalculatorScreen> {
  int _playerCount = 2;
  int _selected = 0;
  late final List<Map<ConcordiaScoreCategory, TextEditingController>> _players;

  @override
  void initState() {
    super.initState();
    _players = [
      for (var i = 0; i < _kMaxPlayers; i++)
        {
          for (final c in ConcordiaScoreCategory.values)
            c: TextEditingController(),
        },
    ];
    for (final player in _players) {
      for (final c in player.values) {
        c.addListener(_onChanged);
      }
    }
  }

  @override
  void dispose() {
    for (final player in _players) {
      for (final c in player.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _onChanged() => setState(() {});

  void _reset() {
    setState(() {
      for (final player in _players) {
        for (final c in player.values) {
          c.clear();
        }
      }
    });
  }

  int _valueOf(int player, ConcordiaScoreCategory c) =>
      int.tryParse(_players[player][c]!.text) ?? 0;

  int _totalOf(int player) => concordiaTotal(
    vesta: _valueOf(player, ConcordiaScoreCategory.vesta),
    jupiter: _valueOf(player, ConcordiaScoreCategory.jupiter),
    saturnus: _valueOf(player, ConcordiaScoreCategory.saturnus),
    mercurius: _valueOf(player, ConcordiaScoreCategory.mercurius),
    mars: _valueOf(player, ConcordiaScoreCategory.mars),
    minerva: _valueOf(player, ConcordiaScoreCategory.minerva),
  );

  String _winnerLabel(AppStrings s, List<int> totals) {
    final winners = concordiaWinners(totals);
    if (winners.length == 1) return s.calcPlayerWins(winners.first + 1);
    return s.calcTieMulti(winners.map((i) => 'P${i + 1}').join(' · '));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final totals = [for (var i = 0; i < _playerCount; i++) _totalOf(i)];

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.appBarBackground,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            icon: Icon(Icons.arrow_back, color: context.colors.primary),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        title: Text(
          s.concordiaTitle,
          style: GoogleFonts.newsreader(
            color: context.colors.primary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.italic,
            letterSpacing: 3,
          ).kr,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _reset,
              child: Text(
                s.calcReset,
                style: GoogleFonts.spaceGrotesk(
                  color: context.colors.outline,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ).kr,
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: context.colors.amberBorder),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectorChipRow(
                  label: s.calcPlayers,
                  labels: [
                    for (var n = _kMinPlayers; n <= _kMaxPlayers; n++) '$n',
                  ],
                  selectedIndex: _playerCount - _kMinPlayers,
                  onSelected: (i) => setState(() {
                    _playerCount = _kMinPlayers + i;
                    _selected = math.min(_selected, _playerCount - 1);
                  }),
                ),
                const SizedBox(height: 8),
                SelectorChipRow(
                  label: s.calcShowing,
                  labels: [
                    for (var i = 0; i < _playerCount; i++)
                      s.calcPlayerChip(i + 1, totals[i]),
                  ],
                  selectedIndex: _selected,
                  onSelected: (i) => setState(() => _selected = i),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final category in ConcordiaScoreCategory.values) ...[
                    ScoreInputRow(
                      label: category.label(s),
                      controller: _players[_selected][category]!,
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          CalculatorTotalsBar(
            total: totals[_selected],
            totalLabel: s.calcPlayerTotal(_selected + 1),
            resultLabel: _playerCount > 1 ? _winnerLabel(s, totals) : null,
          ),
        ],
      ),
    );
  }
}
