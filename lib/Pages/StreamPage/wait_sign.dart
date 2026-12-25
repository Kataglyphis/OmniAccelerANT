import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// A turning ring that becomes a still hourglass after [turnsFor]: a ring redraws the page 60 times a second, and a
/// phone that waits for a camera all night should not run warm.
class WaitSign extends StatefulWidget {
  const WaitSign({super.key, this.turnsFor = const Duration(seconds: 20)});

  final Duration turnsFor;

  @override
  State<WaitSign> createState() => _WaitSignState();
}

class _WaitSignState extends State<WaitSign> {
  bool _still = false;
  late final Timer _timer = Timer(
    widget.turnsFor,
    () => setState(() => _still = true),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 32,
    child: _still
        ? const Icon(Icons.hourglass_empty, size: 32)
        : const CircularProgressIndicator(strokeWidth: 3),
  );
}
