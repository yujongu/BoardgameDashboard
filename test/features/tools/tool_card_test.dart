import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:board_game_dashboard/features/tools/presentation/widgets/tool_card.dart';
import 'package:board_game_dashboard/features/tools/registry/game_tools_registry.dart';
import 'package:board_game_dashboard/l10n/app_localizations.dart';
import 'package:board_game_dashboard/shared/theme/app_colors.dart';

void main() {
  /// Opens and closes a tool, returning each orientation request.
  Future<List<Object?>> openAndClose(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final requests = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        requests.add(call.arguments);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final tool = toolsForGame('azul-2017').single;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkTheme(),
        localizationsDelegates: AppStrings.localizationsDelegates,
        supportedLocales: AppStrings.supportedLocales,
        home: Scaffold(body: ToolCard(tool: tool)),
      ),
    );
    await tester.tap(find.byType(ToolCard));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ToolCard), findsOneWidget);
    return requests;
  }

  testWidgets('a phone holds calculators upright, then lets go', (
    tester,
  ) async {
    expect(await openAndClose(tester, const Size(800, 360)), [
      ['DeviceOrientation.portraitUp'],
      <Object?>[],
    ]);
  });

  testWidgets('a tablet is left alone', (tester) async {
    expect(await openAndClose(tester, const Size(1280, 800)), isEmpty);
  });
}
