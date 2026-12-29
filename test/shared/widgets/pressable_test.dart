import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:board_game_dashboard/shared/widgets/pressable.dart';

void main() {
  testWidgets('is a labelled button with a 44pt target that dims when held', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: Pressable(
            onTap: () => taps++,
            selected: true,
            minTarget: true,
            child: const Text('RETRY', style: TextStyle(fontSize: 10)),
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(Pressable)),
      matchesSemantics(
        label: 'RETRY',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    final box = tester.getSize(find.byType(Pressable));
    expect(box.height, greaterThanOrEqualTo(44));
    expect(box.width, greaterThanOrEqualTo(44));

    final press = await tester.startGesture(
      tester.getTopLeft(find.byType(Pressable)) + const Offset(2, 2),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      0.6,
    );
    await press.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });
}
