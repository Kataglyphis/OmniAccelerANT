import 'package:anthology/Pages/Footer/default_footer_config.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/Home/default_home_config.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_settings.dart';
import 'package:anthology/constants.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:anthology/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_header.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/app_target.dart';

final UserSettings _userSettings = UserSettings(
  socialMediaLinksConfig: const {},
  businessEmail: 'test@example.com',
  myQuotation: '',
  firstName: 'Jane',
  lastName: 'Doe',
  aboutMeFileDe: 'about_de.md',
  aboutMeFileEn: 'about_en.md',
  assetPathImgOfMe: 'me.jpg',
);

/// What the shell hands a page of [target]'s app, footer off.
AppAttributes pageAttributes({AppTarget target = AppTarget.desktop}) =>
    AppAttributes(
      footerConfig: DefaultFooterConfig(),
      homeConfig: DefaultHomeConfig(),
      appSettings: AppSettings(
        appNameDe: 'OmniAccelerANT',
        appNameEn: 'OmniAccelerANT',
        appTitleDe: 'OmniAccelerANT',
        appTitleEn: 'OmniAccelerANT',
        disableFooter: true,
      ),
      userSettings: _userSettings,
      screenConfigurations: OmniScreenConfigurations(target: target),
      railAnimation: CurvedAnimation(
        parent: kAlwaysCompleteAnimation,
        curve: Curves.linear,
      ),
      showMediumSizeLayout: false,
      showLargeSizeLayout: false,
      colorSelected: ColorSeed.baseColor,
      useLightMode: true,
    );

/// Pumps the page [build] makes from [target]'s attributes and a footer, in [locale], on a tall view.
Future<void> pumpImagePage(
  WidgetTester tester,
  Widget Function(AppAttributes appAttributes, Footer footer) build, {
  Locale locale = const Locale('en'),
  AppTarget target = AppTarget.desktop,
  Size size = const Size(1280, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final AppAttributes appAttributes = pageAttributes(target: target);
  await tester.pumpWidget(
    MaterialApp(
      builder: anthologyMaterialBuilder,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...anthologyLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: Scaffold(
        body: build(
          appAttributes,
          Footer(
            footerPagesConfigs: const [],
            userSettings: _userSettings,
            footerConfig: appAttributes.footerConfig,
          ),
        ),
      ),
    ),
  );
}

/// The photo page [build] makes leads to the live camera.
Future<void> expectCameraOpens(
  WidgetTester tester,
  Widget Function(AppAttributes appAttributes, Footer footer) build,
) async {
  final GoRouter router = GoRouter(
    initialLocation: imageDetectionRoute,
    routes: <RouteBase>[
      for (final String path in <String>[imageDetectionRoute, streamRoute])
        GoRoute(path: path, builder: (_, _) => const SizedBox.shrink()),
    ],
  );
  addTearDown(router.dispose);
  await pumpImagePage(
    tester,
    (AppAttributes appAttributes, Footer footer) => InheritedGoRouter(
      goRouter: router,
      child: build(appAttributes, footer),
    ),
  );
  await tester.tap(find.byKey(const Key('detection-camera')));
  expect(router.routeInformationProvider.value.uri.path, streamRoute);
}
