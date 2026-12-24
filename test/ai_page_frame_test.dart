// The AI pages' heading: which modes a build offers, and where each one leads.
@TestOn('vm')
library;

import 'package:anthology/material_compatibility.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_stage.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The AI pages reduced to their heading, in a router of their own.
GoRouter _router(String at) => GoRouter(
  initialLocation: at,
  routes: <RouteBase>[
    GoRoute(
      path: aiPlaygroundRoute,
      builder: (_, _) => ValueListenableBuilder<bool>(
        valueListenable: aiAgentShown,
        builder: (_, agent, _) =>
            AiPageHeader(mode: agent ? AiMode.agent : AiMode.chat),
      ),
    ),
    GoRoute(
      path: imageDetectionRoute,
      builder: (_, _) => const Column(
        children: <Widget>[
          AiPageHeader(mode: AiMode.images),
          DetectionStage(
            hint: '',
            pickLabel: 'Pick',
            onPick: null,
            onExample: null,
          ),
        ],
      ),
    ),
    GoRoute(path: streamRoute, builder: (_, _) => const Text('camera page')),
    GoRoute(
      path: speechToTextRoute,
      builder: (_, _) => const AiPageHeader(mode: AiMode.speech),
    ),
  ],
);

Future<GoRouter> _pump(WidgetTester tester, String at) async {
  final GoRouter router = _router(at);
  addTearDown(router.dispose);
  addTearDown(() => aiAgentShown.value = false);
  await tester.pumpWidget(
    MaterialApp.router(
      builder: (context, child) =>
          anthologyMaterialBuilder(context, Scaffold(body: child)),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...anthologyLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      routerConfig: router,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

SegmentedButton<AiMode> _switch(WidgetTester tester) =>
    tester.widget<SegmentedButton<AiMode>>(
      find.byKey(const ValueKey<String>('aiMode')),
    );

List<AiMode> _offered(WidgetTester tester) => <AiMode>[
  for (final segment in _switch(tester).segments) segment.value,
];

AiMode _shown(WidgetTester tester) => _switch(tester).selected.single;

void main() {
  testWidgets('Linux offers all four, and each leads to its page and back', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final GoRouter router = await _pump(tester, aiPlaygroundRoute);
    String at() => router.routerDelegate.currentConfiguration.uri.path;
    expect(_offered(tester), AiMode.values);
    expect(_shown(tester), AiMode.chat);

    await tester.tap(find.text('Images'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (imageDetectionRoute, AiMode.images));

    await tester.tap(find.text('Agent'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (aiPlaygroundRoute, AiMode.agent));

    await tester.tap(find.text('Speech'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (speechToTextRoute, AiMode.speech));

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (aiPlaygroundRoute, AiMode.chat));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('from the Images page one button leads to the live camera', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await _pump(tester, imageDetectionRoute);
    await tester.tap(find.byKey(const Key('detection-camera')));
    await tester.pumpAndSettle();
    expect(find.text('camera page'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'Android detects in pictures and has no speech, so only Images joins',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await _pump(tester, aiPlaygroundRoute);
      expect(_offered(tester), <AiMode>[
        AiMode.chat,
        AiMode.agent,
        AiMode.images,
      ]);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('a phone keeps the words and drops the icons', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, aiPlaygroundRoute);
    expect(find.byIcon(Icons.image_search), findsNothing);
    expect(find.text('Images'), findsOneWidget);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}
