import 'package:material_ui/material_ui.dart';

/// The page's three colours for data, in the order in which a chart uses them.
typedef ProfilingColors = ({Color first, Color second, Color third});

/// Categorical blue, orange and aqua, checked for colour-blind separation on both card surfaces.
ProfilingColors profilingColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? (
        first: const Color(0xFF338CED),
        second: const Color(0xFFE76624),
        third: const Color(0xFF00A888),
      )
    : (
        first: const Color(0xFF257DE0),
        second: const Color(0xFFF47230),
        third: const Color(0xFF00B894),
      );
