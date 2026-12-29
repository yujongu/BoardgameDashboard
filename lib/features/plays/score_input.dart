import 'package:flutter/services.dart';

/// Keeps a score field to something [parseScore] can read, so a stray letter
/// or a paste cannot be dropped silently when the play is saved.
final scoreInputFormatter = TextInputFormatter.withFunction(
  (oldValue, newValue) =>
      RegExp(r'^-?\d*[.,]?\d*$').hasMatch(newValue.text) ? newValue : oldValue,
);

/// Reads a typed score, taking a decimal comma as well as a point. Null when
/// the field is empty or holds no digits yet. "1,250" is read as 1250.
double? parseScore(String text) {
  final score = text.trim();
  final grouped = RegExp(r'^-?[1-9]\d{0,2},\d{3}$').hasMatch(score);
  return double.tryParse(score.replaceAll(',', grouped ? '' : '.'));
}
