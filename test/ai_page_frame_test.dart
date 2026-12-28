// The assistant's heading: which modes a build offers, and where each one leads; and the photo page's way to the camera.
@TestOn('vm')
library;

import 'package:anthology/app_attributes_scope.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart'
    show agentTabOffered;
import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_stage.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

import 'support/image_page_app.dart';

/// The assistant's pages reduced to their heading, in a router of their own.
GoRouter _router(String at, {bool agentOffered = true}) => GoRouter(
  initialLocation: at,
  routes: <RouteBase>[
    GoRoute(
      path: aiPlaygroundRoute,
      builder: (_, _) => ValueListenableBuilder<bool>(
        valueListenable: aiAgentShown,
        builder: (_, agent, _) => AiPageHeader(
          mode: agent ? AiMode.agent : AiMode.chat,
          agent: agentOffered,
        ),
      ),
    ),
    GoRoute(
      path: imageDetectionRoute,
      builder: (_, _) => const DetectionStage(
        hint: '',
        pickLabel: 'Pick',
        onPick: null,
        onExample: null,
      ),
    ),
    GoRoute(path: streamRoute, builder: (_, _) => const Text('camera page')),
    GoRoute(
      path: speechToTextRoute,
      builder: (_, _) => const AiPageHeader(mode: AiMode.speech),
    ),
  ],
);

/// Shows the page [at]; with a [target], under the attributes of its app.
Future<GoRouter> _pump(
  WidgetTester tester,
  String at, {
  AppTarget? target,
  bool agent = true,
}) async {
  final GoRouter router = _router(at, agentOffered: agent);
  addTearDown(router.dispose);
  addTearDown(() => aiAgentShown.value = false);
  await tester.pumpWidget(
    MaterialApp.router(
      key: UniqueKey(),
      builder: (context, child) {
        final Widget page = Scaffold(body: child);
        return anthologyMaterialBuilder(
          context,
          target == null
              ? page
              : AppAttributesScope(
                  attributes: pageAttributes(target: target),
                  child: page,
                ),
        );
      },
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

final Finder _switches = find.byKey(const ValueKey<String>('aiMode'));

SegmentedButton<AiMode> _switch(WidgetTester tester) =>
    tester.widget<SegmentedButton<AiMode>>(_switches);

List<AiMode> _offered(WidgetTester tester) => <AiMode>[
  for (final segment in _switch(tester).segments) segment.value,
];

AiMode _shown(WidgetTester tester) => _switch(tester).selected.single;

/// What the assistant's switch says for each build; empty where the chat stands alone and needs no switch.
const List<(AppTarget, TargetPlatform, bool, List<String>)>
_builds = <(AppTarget, TargetPlatform, bool, List<String>)>[
  (
    AppTarget.desktop,
    TargetPlatform.linux,
    true,
    <String>['Chat', 'Agent', 'Dictation'],
  ),
  (AppTarget.desktop, TargetPlatform.windows, true, <String>['Chat', 'Agent']),
  (AppTarget.web, TargetPlatform.linux, true, <String>['Chat', 'Agent']),
  (AppTarget.hosted, TargetPlatform.linux, true, <String>['Chat', 'Agent']),
  // The board routes no assistant page; under its attributes the heading must not invent dictation either.
  (AppTarget.board, TargetPlatform.linux, true, <String>['Chat', 'Agent']),
  (AppTarget.mobile, TargetPlatform.android, true, <String>['Chat', 'Agent']),
  // An APK without the chain GenAI runs no agent (TP-W2.4).
  (AppTarget.mobile, TargetPlatform.android, false, <String>[]),
];

void main() {
  testWidgets('Linux offers all three, and each leads to its page and back', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final GoRouter router = await _pump(tester, aiPlaygroundRoute);
    String at() => router.routerDelegate.currentConfiguration.uri.path;
    expect(_offered(tester), AiMode.values);
    expect(_shown(tester), AiMode.chat);

    await tester.tap(find.text('Dictation'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (speechToTextRoute, AiMode.speech));

    await tester.tap(find.text('Agent'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (aiPlaygroundRoute, AiMode.agent));

    await tester.tap(find.text('Dictation'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (speechToTextRoute, AiMode.speech));

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect((at(), _shown(tester)), (aiPlaygroundRoute, AiMode.chat));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('each build offers the modes it runs', (tester) async {
    for (final (target, platform, localText, modes) in _builds) {
      final String build = '${target.name} on ${platform.name}, $localText';
      debugDefaultTargetPlatformOverride = platform;
      await _pump(
        tester,
        aiPlaygroundRoute,
        target: target,
        agent: agentTabOffered(
          web: switch (target) {
            AppTarget.web || AppTarget.hosted || AppTarget.board => true,
            AppTarget.desktop || AppTarget.mobile => false,
          },
          platform: platform,
          localText: () => localText,
        ),
      );
      expect(
        <String>[
          for (final Text word in tester.widgetList<Text>(
            find.descendant(of: _switches, matching: find.byType(Text)),
          ))
            word.data!,
        ],
        modes,
        reason: build,
      );
      expect(find.text('Assistant'), findsOneWidget, reason: build);
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a screen reader hears the group as the heading of the page', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await _pump(tester, aiPlaygroundRoute);
    expect(
      tester.getSemantics(find.text('Assistant')),
      isSemantics(label: 'Assistant', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('from the photo page one button leads to the live camera', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await _pump(tester, imageDetectionRoute);
    await tester.tap(find.byKey(const Key('detection-camera')));
    await tester.pumpAndSettle();
    expect(find.text('camera page'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a phone keeps the words and drops the icons', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, aiPlaygroundRoute);
    expect(find.byIcon(AiMode.speech.icon), findsNothing);
    expect(find.text('Dictation'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(480, 640);
    await tester.pumpAndSettle();
    expect(find.byIcon(AiMode.speech.icon), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
