import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:board_game_dashboard/features/plays/participant_picker_sheet.dart';
import 'package:board_game_dashboard/l10n/app_localizations.dart';
import 'package:board_game_dashboard/shared/models/friend.dart';
import 'package:board_game_dashboard/shared/providers/friend_provider.dart';
import 'package:board_game_dashboard/shared/providers/repository_providers.dart';
import 'package:board_game_dashboard/shared/repositories/friend_repository.dart';
import 'package:board_game_dashboard/shared/theme/app_colors.dart';

class _Repo implements FriendRepository {
  @override
  Future<List<UserSearchResult>> searchUsers(String query) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Friends extends FriendListNotifier {
  @override
  Stream<List<FriendSummary>> build() => Stream.value(const []);
}

void main() {
  testWidgets('adding a guest in landscape keeps the keyboard up', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    addTearDown(tester.view.reset);
    final added = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          friendRepositoryProvider.overrideWithValue(_Repo()),
          friendListProvider.overrideWith(_Friends.new),
        ],
        child: MaterialApp(
          theme: buildDarkTheme(),
          localizationsDelegates: AppStrings.localizationsDelegates,
          supportedLocales: AppStrings.supportedLocales,
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: ParticipantPickerBottomSheet(
              onAdd: (name, _) => added.add(name),
              addedUserIds: const {},
              atMax: false,
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Zed');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    final guest = find.textContaining('Zed', findRichText: true).last;
    await tester.ensureVisible(guest);
    await tester.pump();
    await tester.tap(guest);
    await tester.pump();
    expect(added, ['Zed']);

    bool focused() => tester
        .state<EditableTextState>(find.byType(EditableText))
        .widget
        .focusNode
        .hasFocus;
    expect(focused(), isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(focused(), isTrue);
    expect(tester.takeException(), isNull);
  });
}
