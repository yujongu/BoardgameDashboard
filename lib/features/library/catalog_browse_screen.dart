import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/models/catalog_game.dart';
import '../../shared/providers/game_catalog_provider.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_fonts.dart';
import 'game_detail_page.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/app_search_field.dart';

/// Browse/search the full board-game catalog (not just games you've logged) and
/// open any game's detail page. Reuses [gameCatalogProvider] — the same hybrid
/// local+remote search that backs the play game-picker.
class CatalogBrowseScreen extends ConsumerStatefulWidget {
  const CatalogBrowseScreen({super.key});

  @override
  ConsumerState<CatalogBrowseScreen> createState() =>
      _CatalogBrowseScreenState();
}

class _CatalogBrowseScreenState extends ConsumerState<CatalogBrowseScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(gameCatalogProvider.notifier)
          .search(_searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openGame(CatalogGame game) {
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            GameDetailPage(gameId: game.gameId, gameName: game.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final catalog = ref.watch(gameCatalogProvider);
    // A landscape phone with the keyboard up: the title gives its room to the
    // first result.
    final tight =
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom <
        320;

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: tight
          ? null
          : AppBar(
              backgroundColor: context.colors.appBarBackground,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: context.colors.primary),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                s.catalogBrowseTitle,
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
      // The search box gives way as the list scrolls and returns on the way
      // back up: on a landscape phone it would take most of the room.
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverFloatingHeader(
              child: Container(
                color: context.colors.background,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: AppSearchField(
                  controller: _searchController,
                  hint: s.gamePickerSearchHint,
                  busy: catalog.remoteLoading,
                ),
              ),
            ),
            _buildBody(catalog),
          ],
        ),
      ),
    );
  }

  /// The sliver under the search box.
  Widget _buildBody(GameCatalogState catalog) {
    final s = AppStrings.of(context);
    if (catalog.loading && catalog.games == null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: CircularProgressIndicator(color: context.colors.primary),
        ),
      );
    }

    // Not `&& games == null`: a failed preload sets games to an empty list as
    // well as error, so that guard made this branch unreachable and a failure
    // rendered as the ordinary "no games found" empty state with no Retry.
    if (catalog.error != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  color: context.colors.outline,
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  s.gamePickerLoadFailed,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceGrotesk(
                    color: context.colors.outline,
                    fontSize: 12,
                  ).kr,
                ),
                const SizedBox(height: 16),
                Pressable(
                  minTarget: true,
                  onTap: () => ref.read(gameCatalogProvider.notifier).reload(),
                  child: Text(
                    s.commonRetry,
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
          ),
        ),
      );
    }

    final games = catalog.games ?? const [];
    if (games.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            s.gamePickerNoGames,
            style: GoogleFonts.newsreader(
              color: context.colors.onSurfaceVariant,
              fontSize: 16,
              fontStyle: FontStyle.italic,
            ).kr,
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      sliver: SliverList.builder(
        itemCount: games.length,
        itemBuilder: (_, i) =>
            _GameTile(game: games[i], onTap: () => _openGame(games[i])),
      ),
    );
  }
}

// ─── Game tile ────────────────────────────────────────────────────────────────

class _GameTile extends StatelessWidget {
  final CatalogGame game;
  final VoidCallback onTap;

  const _GameTile({required this.game, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final min = game.minPlayers;
    final max = game.maxPlayers;
    final range = (min != null && max != null)
        ? s.catalogPlayerRange(min, max)
        : null;

    return Pressable(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.name,
                    style: GoogleFonts.newsreader(
                      color: context.colors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ).kr,
                  ),
                  if (range != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      range,
                      style: GoogleFonts.spaceGrotesk(
                        color: context.colors.outline,
                        fontSize: 11,
                      ).kr,
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.colors.outline, size: 20),
          ],
        ),
      ),
    );
  }
}
