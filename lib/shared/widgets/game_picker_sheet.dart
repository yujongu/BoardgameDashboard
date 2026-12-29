import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../models/catalog_game.dart';
import '../providers/game_catalog_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';
import 'pressable.dart';
import 'app_search_field.dart';

class GamePickerSheet extends ConsumerStatefulWidget {
  final void Function(CatalogGame game) onSelect;

  const GamePickerSheet({super.key, required this.onSelect});

  @override
  ConsumerState<GamePickerSheet> createState() => _GamePickerSheetState();
}

class _GamePickerSheetState extends ConsumerState<GamePickerSheet> {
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

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final catalog = ref.watch(gameCatalogProvider);

    final height = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    // A landscape phone with the keyboard up: results matter more than a title.
    final tight = height - keyboard < 320;

    return SizedBox(
      // Taller where the keyboard would leave little room for results.
      height: max(height * 0.7, min(height * 0.95, keyboard + 320)),
      child: Container(
        // Keeps the last results above the keyboard.
        padding: EdgeInsets.only(bottom: keyboard),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Column(
          children: [
            if (!tight) ...[
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.gamePickerTitle,
                  style: GoogleFonts.spaceGrotesk(
                    color: context.colors.outline,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ).kr,
                ),
              ),
              Container(height: 1, color: context.colors.amberBorder),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: AppSearchField(
                controller: _searchController,
                hint: s.gamePickerSearchHint,
                busy: catalog.remoteLoading,
              ),
            ),
            Expanded(child: _buildBody(catalog)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(GameCatalogState catalog) {
    final s = AppStrings.of(context);
    if (catalog.loading && catalog.games == null) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.primary),
      );
    }

    // See catalog_browse_screen.dart: `games` is non-null after a failed
    // preload, so gating on it hid this branch entirely.
    if (catalog.error != null) {
      return Center(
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
      );
    }

    final games = catalog.games ?? const [];
    if (games.isEmpty) {
      return Center(
        child: Text(
          s.gamePickerNoGames,
          style: GoogleFonts.newsreader(
            color: context.colors.onSurfaceVariant,
            fontSize: 16,
            fontStyle: FontStyle.italic,
          ).kr,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: games.length,
      itemBuilder: (_, i) =>
          _GameTile(game: games[i], onTap: () => widget.onSelect(games[i])),
    );
  }
}

class _GameTile extends StatelessWidget {
  final CatalogGame game;
  final VoidCallback onTap;

  const _GameTile({required this.game, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
        child: Text(
          game.name,
          style: GoogleFonts.newsreader(
            color: context.colors.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ).kr,
        ),
      ),
    );
  }
}
