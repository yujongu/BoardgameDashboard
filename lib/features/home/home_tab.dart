import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/models/play.dart';
import '../../shared/providers/providers.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_fonts.dart';
import '../../shared/widgets/profile_app_bar.dart';
import '../plays/play_detail_page.dart';
import '../plays/play_history_page.dart';
import '../../shared/widgets/pressable.dart';

class HomeTab extends ConsumerStatefulWidget {
  final String displayName;
  final VoidCallback onProfileTap;

  const HomeTab({
    super.key,
    required this.displayName,
    required this.onProfileTap,
  });

  @override
  ConsumerState<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<HomeTab> {
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final playsAsync = ref.watch(recentPlaysProvider);
    final libraryAsync = ref.watch(libraryProvider);
    // Co-op writes no library entry, so it needs its own lifetime counter.
    final coopPlays = ref.watch(coopPlayCountProvider).valueOrNull ?? 0;

    // Total lifetime *sessions*: competitive (sum of per-game playCount) plus
    // co-op. This counts everything the list below streams, so the two agree.
    // It is deliberately NOT the PLAYS stat above, which is competitive-only —
    // that is why this section is labelled "Recent Sessions" rather than
    // "Recent Plays": one number counts games won or lost, the other counts
    // times the group sat down.
    final competitivePlays = libraryAsync.valueOrNull?.fold<int>(
      0,
      (sum, e) => sum + e.playCount,
    );
    final totalSessions = competitivePlays == null
        ? null
        : competitivePlays + coopPlays;

    return CustomScrollView(
      slivers: [
        ProfileAppBar(
          displayName: widget.displayName,
          onProfileTap: widget.onProfileTap,
        ),

        // Stats summary derived from library totals
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: libraryAsync.when(
              loading: () => const _StatsShimmer(),
              error: (_, _) => const SizedBox.shrink(),
              data: (library) => StatsRow(library: library),
            ),
          ),
        ),

        // Most-played leaderboard (hidden until at least one game is logged)
        SliverToBoxAdapter(
          child: libraryAsync.maybeWhen(
            data: (library) => MostPlayedSection(library: library),
            orElse: () => const SizedBox.shrink(),
          ),
        ),

        // "Recent Sessions" section header — counts co-op too, unlike PLAYS.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: _SectionHeader(
              title: s.homeRecentSessions,
              subtitle: totalSessions != null
                  ? s.sessionsCount(totalSessions)
                  : null,
              onSeeAll: (totalSessions ?? 0) > 0
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PlayHistoryPage(),
                      ),
                    )
                  : null,
            ),
          ),
        ),

        // Plays list, loading, or error
        playsAsync.when(
          loading: () => SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(
                child: CircularProgressIndicator(color: context.colors.primary),
              ),
            ),
          ),
          error: (_, _) => SliverToBoxAdapter(
            child: _ErrorView(
              message: s.historyLoadFailed,
              onRetry: () => ref.invalidate(recentPlaysProvider),
            ),
          ),
          data: (plays) => plays.isEmpty
              ? const SliverToBoxAdapter(child: _EmptyPlaysView())
              : SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PlayCard(
                          play: plays[i],
                          onTap: () {
                            Navigator.of(context).push<bool>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    PlayDetailPage(initialData: plays[i]),
                              ),
                            );
                          },
                        ),
                      ),
                      childCount: plays.length,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

// ─── Stats row ────────────────────────────────────────────────────────────────

class StatsRow extends StatelessWidget {
  final List<LibraryEntry> library;

  const StatsRow({super.key, required this.library});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    // Every figure here is competitive-only, co-op sessions included in none of
    // them: a co-op session has no individual winner, so it cannot contribute to
    // wins or the win rate, and PLAYS is deliberately the count of competitive
    // games. Co-op sessions are surfaced by the "Recent Sessions" list below,
    // whose own count is separate for exactly that reason.
    final competitivePlays = library.fold(0, (sum, e) => sum + e.playCount);
    final totalWins = library.fold(0, (sum, e) => sum + e.winCount);
    final winRate = competitivePlays == 0
        ? 0
        : (totalWins * 100 / competitivePlays).round();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: context.colors.surfaceHigh,
        border: Border.all(color: context.colors.amberBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          _StatCell(value: '$competitivePlays', label: s.homeStatPlays),
          _Divider(),
          _StatCell(value: '$totalWins', label: s.homeStatWins),
          _Divider(),
          _StatCell(value: '$winRate%', label: s.homeStatWinRate),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final String label;

  const _StatCell({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              color: context.colors.primary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ).kr,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              color: context.colors.outline,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
            ).kr,
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: context.colors.amberBorder);
  }
}

class _StatsShimmer extends StatelessWidget {
  const _StatsShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: context.colors.surfaceHigh,
        border: Border.all(color: context.colors.amberBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

// ─── Most-played leaderboard ──────────────────────────────────────────────────

/// Top games by play count, each with a bar sized relative to the most-played
/// game. Sourced from the already-watched library data (no extra read). Public
/// so it can be unit-tested in isolation with sample [LibraryEntry] data.
class MostPlayedSection extends StatelessWidget {
  final List<LibraryEntry> library;

  const MostPlayedSection({super.key, required this.library});

  @override
  Widget build(BuildContext context) {
    final ranked = library.where((e) => e.playCount > 0).toList()
      ..sort((a, b) => b.playCount.compareTo(a.playCount));
    final top = ranked.take(5).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    final maxPlays = top.first.playCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        children: [
          _SectionHeader(title: AppStrings.of(context).homeMostPlayed),
          const SizedBox(height: 12),
          for (final e in top)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LeaderboardRow(entry: e, maxPlays: maxPlays),
            ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final LibraryEntry entry;
  final int maxPlays;

  const _LeaderboardRow({required this.entry, required this.maxPlays});

  @override
  Widget build(BuildContext context) {
    final frac = maxPlays == 0 ? 0.0 : entry.playCount / maxPlays;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.gameName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.newsreader(
                  color: context.colors.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ).kr,
              ),
              const SizedBox(height: 6),
              // Relative play-volume bar (mirrors library_tab's win-rate bar).
              Container(
                height: 3,
                decoration: BoxDecoration(
                  color: context.colors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: stateMotion(context) * 2,
                    curve: Curves.easeOut,
                    widthFactor: frac.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.colors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Text(
          '${entry.playCount}',
          style: GoogleFonts.spaceGrotesk(
            color: context.colors.primary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ).kr,
        ),
      ],
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  const _SectionHeader({required this.title, this.subtitle, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              title,
              style: GoogleFonts.newsreader(
                color: context.colors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ).kr,
            ),
            if (onSeeAll != null)
              Pressable(
                onTap: onSeeAll,
                minTarget: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (subtitle != null)
                      Text(
                        subtitle!.toUpperCase(),
                        style: GoogleFonts.spaceGrotesk(
                          color: context.colors.outline,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.5,
                        ).kr,
                      ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: context.colors.primary,
                      size: 18,
                    ),
                  ],
                ),
              )
            else if (subtitle != null)
              Text(
                subtitle!.toUpperCase(),
                style: GoogleFonts.spaceGrotesk(
                  color: context.colors.outline,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.5,
                ).kr,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(height: 1, color: context.colors.amberBorder),
      ],
    );
  }
}

// ─── Play card ────────────────────────────────────────────────────────────────

class _PlayCard extends StatelessWidget {
  final PlaySummary play;
  final VoidCallback onTap;

  const _PlayCard({required this.play, required this.onTap});

  static String _formatDate(DateTime dt) {
    const months = [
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
    return '${months[dt.month - 1]} ${dt.day}';
  }

  @override
  Widget build(BuildContext context) {
    final local = play.playedAt.toLocal();
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: context.colors.surfaceHigh,
          border: Border.all(color: context.colors.amberBorder),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border.all(color: context.colors.outlineVariant),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Icon(
                Icons.casino_outlined,
                color: context.colors.outline,
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    play.gameName,
                    style: GoogleFonts.newsreader(
                      color: context.colors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ).kr,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    AppStrings.of(context).playersCount(play.participantCount),
                    style: GoogleFonts.spaceGrotesk(
                      color: context.colors.outline,
                      fontSize: 11,
                      letterSpacing: 0.3,
                    ).kr,
                  ),
                ],
              ),
            ),
            Text(
              _formatDate(local),
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.outline,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ).kr,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty / error states ─────────────────────────────────────────────────────

class _EmptyPlaysView extends StatelessWidget {
  const _EmptyPlaysView();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.casino_outlined,
            color: context.colors.primary.withAlpha(80),
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            s.homeEmptyTitle,
            style: GoogleFonts.newsreader(
              color: context.colors.onSurfaceVariant,
              fontSize: 18,
              fontStyle: FontStyle.italic,
            ).kr,
          ),
          const SizedBox(height: 6),
          Text(
            s.homeEmptySubtitle,
            style: GoogleFonts.spaceGrotesk(
              color: context.colors.outline,
              fontSize: 12,
            ).kr,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: context.colors.outline, size: 40),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.spaceGrotesk(
              color: context.colors.outline,
              fontSize: 12,
            ).kr,
          ),
          const SizedBox(height: 20),
          Pressable(
            minTarget: true,
            onTap: onRetry,
            child: Text(
              AppStrings.of(context).commonRetry,
              style: GoogleFonts.spaceGrotesk(
                color: context.colors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ).kr,
            ),
          ),
        ],
      ),
    );
  }
}
