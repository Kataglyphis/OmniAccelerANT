@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:anthology/Widgets/skill_chip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AboutMePage/skill_projects.dart';

Set<String> _skills(String language) {
  final Map<String, dynamic> groups = jsonDecode(
    File('third_party/Kataglyphis/profile/skills/$language.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  return <String>{
    for (final dynamic group in groups.values)
      for (final dynamic skill in group as List<dynamic>)
        '$skill'.split(' (').first,
  };
}

void main() {
  for (final String language in <String>['de', 'en', 'fr']) {
    test('every linked skill is in the $language profile', () {
      expect(
        kSkillRepositories.keys.toSet().difference(_skills(language)),
        isEmpty,
      );
    });
  }

  test('a remark in brackets does not hide the projects', () {
    expect(
      skillProjects('Linux (mainly Debian)').map((SkillProject p) => p.name),
      <String>['ANTfrastructure'],
    );
    expect(skillProjects('Chainsaw'), isEmpty);
  });

  testWidgets('a skill opens its project on GitHub', (
    WidgetTester tester,
  ) async {
    final List<String> opened = <String>[];
    const MethodChannel launcher = MethodChannel(
      'plugins.flutter.io/url_launcher',
    );
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(launcher, (MethodCall call) async {
      if (call.method == 'launch') {
        opened.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SkillChip('Rust', projects: skillProjects('Rust')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Rust'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OxidANT'));
    await tester.pumpAndSettle();
    expect(opened, <String>['https://github.com/Kataglyphis/OxidANT']);
  });
}
