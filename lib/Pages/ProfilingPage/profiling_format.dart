import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// How much larger than usual the reader's text is. Room for text grows by it: [TextScaler.scale] is made for font
/// sizes, and Android hardly enlarges large ones.
double textGrowth(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) / 14;

/// Words the page's figures in the app's language.
class ProfilingFormat {
  ProfilingFormat(String locale)
    : _whole = NumberFormat('#,##0', locale),
      _one = NumberFormat('#,##0.0', locale),
      _two = NumberFormat('#,##0.00', locale);

  final NumberFormat _whole;
  final NumberFormat _one;
  final NumberFormat _two;

  String whole(num value) => _whole.format(value);

  String one(num value) => _one.format(value);

  String two(num value) => _two.format(value);

  String percent(num value) => '${_one.format(value)} %';

  String memory(double mib) => '${_whole.format(mib)} MiB';

  /// A time that stands alone, in the unit that suits it.
  String time(double ms) => switch (ms) {
    >= 1000 => '${_one.format(ms / 1000)} s',
    > 0 && < 1 => '${(ms * 1000).round()} µs',
    _ => '${_one.format(ms)} ms',
  };

  /// A time among others: always in milliseconds, so that the longer one also looks longer.
  String millis(double ms) => '${_two.format(ms)} ms';
}
