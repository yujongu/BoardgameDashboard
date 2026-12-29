import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:board_game_dashboard/l10n/app_localizations.dart';
import 'package:board_game_dashboard/shared/models/catalog_game.dart';
import 'package:board_game_dashboard/shared/providers/repository_providers.dart';
import 'package:board_game_dashboard/shared/repositories/game_catalog_repository.dart';
import 'package:board_game_dashboard/shared/theme/app_colors.dart';
import 'package:board_game_dashboard/shared/widgets/game_picker_sheet.dart';

class _Repo implements GameCatalogRepository {
  @override
  Future<List<CatalogGame>> fetchInitialGames() async => const [
    CatalogGame(gameId: 'a', name: 'Azul', minPlayers: 2, maxPlayers: 4),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final (size, keyboard) in [
    (const Size(914, 411), 210.0),
    (const Size(800, 360), 200.0),
  ]) {
    testWidgets('shows a result above the keyboard in landscape, $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [gameCatalogRepositoryProvider.overrideWithValue(_Repo())],
          child: MaterialApp(
            theme: buildDarkTheme(),
            localizationsDelegates: AppStrings.localizationsDelegates,
            supportedLocales: AppStrings.supportedLocales,
            home: Scaffold(
              resizeToAvoidBottomInset: false,
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => GamePickerSheet(onSelect: (_) {}),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Azul')).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
    });
  }
}
