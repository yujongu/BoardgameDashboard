import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:board_game_dashboard/features/friends/friends_screen.dart';
import 'package:board_game_dashboard/l10n/app_localizations.dart';
import 'package:board_game_dashboard/shared/models/friend.dart';
import 'package:board_game_dashboard/shared/models/friend_request.dart';
import 'package:board_game_dashboard/shared/providers/repository_providers.dart';
import 'package:board_game_dashboard/shared/repositories/friend_repository.dart';
import 'package:board_game_dashboard/shared/theme/app_colors.dart';

class _OfflineSearchRepo implements FriendRepository {
  @override
  Stream<List<FriendSummary>> watchMyFriends() => Stream.value(const []);

  @override
  Future<List<FriendRequestSummary>> getIncomingRequests() async => const [];

  @override
  Future<List<FriendRequestSummary>> getOutgoingRequests() async => const [];

  @override
  Future<List<UserSearchResult>> searchUsers(String query) async =>
      throw Exception('offline');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('a failed search says so instead of "no users found"', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          friendRepositoryProvider.overrideWithValue(_OfflineSearchRepo()),
        ],
        child: MaterialApp(
          theme: buildDarkTheme(),
          localizationsDelegates: AppStrings.localizationsDelegates,
          supportedLocales: AppStrings.supportedLocales,
          home: const FriendsScreen(embedded: true),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'joe');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Search failed. Check your connection.'), findsOneWidget);
  });
}
