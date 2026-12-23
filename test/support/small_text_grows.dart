import 'package:flutter/painting.dart';

/// Enlarges small text only, as Android has done since version 14.
class SmallTextGrows extends TextScaler {
  const SmallTextGrows();

  @override
  double scale(double fontSize) => fontSize < 30 ? fontSize * 1.5 : fontSize;

  @override
  double get textScaleFactor => 1.5;
}
