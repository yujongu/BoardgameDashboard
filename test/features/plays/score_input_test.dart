import 'package:flutter_test/flutter_test.dart';

import 'package:board_game_dashboard/features/plays/score_input.dart';

void main() {
  test('parseScore takes a decimal comma as well as a point', () {
    expect(parseScore(' 12 '), 12);
    expect(parseScore('1,5'), 1.5);
    expect(parseScore('1.5'), 1.5);
    expect(parseScore('1,250'), 1250);
    expect(parseScore('0,125'), 0.125);
    expect(parseScore('-3'), -3);
    expect(parseScore(''), isNull);
    expect(parseScore('-'), isNull);
  });

  test('the formatter keeps out what parseScore could not read', () {
    String type(String text) => scoreInputFormatter
        .formatEditUpdate(
          const TextEditingValue(text: '7'),
          TextEditingValue(text: text),
        )
        .text;
    expect(type('12,5'), '12,5');
    expect(type('-4'), '-4');
    expect(type(''), '');
    expect(type('7a'), '7');
    expect(type('1.2.3'), '7');
    expect(type('NaN'), '7');
  });
}
