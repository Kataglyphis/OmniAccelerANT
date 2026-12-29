import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:anthology/Pages/AboutMePage/about_me_layout.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Sqlite/sqlite3_healthcheck_widget.dart';
import 'package:anthology/Widgets/skill_table.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/user_settings.dart';
import 'package:omni_accelerant/Pages/AboutMePage/blog_link.dart';
import 'package:omni_accelerant/Pages/AboutMePage/skill_projects.dart';
import 'package:omni_accelerant/Pages/AboutMePage/version_section.dart';
import 'package:omni_accelerant/src/boot/rust_core.dart';
import 'package:omni_accelerant/src/developer_demos.dart';
import 'package:omni_accelerant/src/db/sqlite3_storage.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';
import 'package:omni_accelerant/src/rust/api/simple.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

/// Who runs this app: the portrait, the contact and the blog beside the skills, which link to projects, and the Rust and SQLite demos for developers.
class AboutMePage extends StatelessWidget {
  const AboutMePage({
    super.key,
    required this.appAttributes,
    required this.footer,
    required this.check,
  });

  final AppAttributes appAttributes;
  final Footer footer;
  final UpdateCheck check;

  @override
  Widget build(BuildContext context) {
    final UserSettings user = appAttributes.userSettings;
    return AboutMeLayout(
      appAttributes: appAttributes,
      footer: footer,
      links: const <Widget>[BlogLink()],
      facts: <Widget>[
        if (!kIsWeb) VersionSection(check: check, errors: errorFile),
        SkillTable(
          aboutMeFile: user.aboutMeFileFor(Localizations.localeOf(context)),
          userSettings: user,
          projectsOf: skillProjects,
        ),
        if (developerDemos) ...<Widget>[
          Text(
            rustCoreAvailable
                ? 'Action: Call Rust `greet("Tom")`\nResult: `${greet(name: "Tom")}`'
                : 'Action: Call Rust `greet("Tom")`\nResult: the Rust core did not load in this browser',
          ),
          const Sqlite3HealthcheckWidget(check: runOmniSqliteHealthcheck),
        ],
      ],
    );
  }
}
