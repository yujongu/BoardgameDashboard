import 'package:flutter_test/flutter_test.dart';

import 'package:board_game_dashboard/shared/models/catalog_game.dart';
import 'package:board_game_dashboard/shared/providers/game_catalog_provider.dart';
import 'package:board_game_dashboard/shared/repositories/game_catalog_repository.dart';

class _FlakyRepo implements GameCatalogRepository {
  bool online = false;

  @override
  Future<List<CatalogGame>> fetchInitialGames() async =>
      online ? const [] : throw Exception('offline');

  @override
  Future<List<CatalogGame>> searchRemote(String query) async => const [
    CatalogGame(gameId: 'z', name: 'Zzzz Quest', minPlayers: 1, maxPlayers: 4),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Retry also finds a game outside the preloaded ones', () async {
    final repo = _FlakyRepo();
    final notifier = GameCatalogNotifier(repo);
    addTearDown(notifier.dispose);
    notifier.search('zzzz');
    await Future<void>.delayed(const Duration(milliseconds: 350));

    repo.online = true;
    notifier.reload();
    await Future<void>.delayed(Duration.zero);

    expect(notifier.state.games?.map((g) => g.gameId), ['z']);
    expect(notifier.state.error, isNull);
  });
}
