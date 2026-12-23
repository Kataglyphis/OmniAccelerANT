import 'package:anthology/Url/browser_helper.dart';
import 'package:anthology/Url/external_link_config.dart';
import 'package:anthology/Widgets/skill_chip.dart';

/// The Kataglyphis repositories that show a skill in use, by the skill's name without the remark in brackets.
const Map<String, List<String>> kSkillRepositories = <String, List<String>>{
  'C++': <String>['BeschleunigerBallett', 'AccelerANTgine', 'OmniAccelerANT'],
  'Python': <String>['OrchestrANT', 'ANTfrastructure', 'DocumANTation'],
  'C': <String>['ANTfrastructure', 'AccelerANTgine'],
  'GLSL': <String>['jotrockenmitlocken'],
  'Dart': <String>['OmniAccelerANT', 'ANThology', 'jotrockenmitlocken'],
  'Rust': <String>['OxidANT', 'OmniAccelerANT', 'BeschleunigerBallett'],
  'JavaScript': <String>['OmniAccelerANT', 'ANTfrastructure'],
  'Bash/Shell': <String>['ANTfrastructure', 'OmniAccelerANT', 'AccelerANTgine'],
  'PowerShell': <String>['ANTfrastructure', 'OmniAccelerANT', 'AccelerANTgine'],
  'LaTeX': <String>['DocumANTation'],
  'HTML': <String>['DocumANTation', 'jotrockenmitlocken'],
  'CSS': <String>['DocumANTation', 'jotrockenmitlocken'],
  'Markdown': <String>['DocumANTation'],
  'SQLite': <String>['ANThology', 'OmniAccelerANT', 'OrchestrANT'],
  'Windows': <String>['ANTfrastructure', 'OmniAccelerANT'],
  'Linux': <String>['ANTfrastructure'],
  'NumPy': <String>['OrchestrANT', 'ModelANT'],
  'Flutter': <String>['OmniAccelerANT', 'ANThology', 'jotrockenmitlocken'],
  'Torch/PyTorch': <String>['OrchestrANT', 'ModelANT'],
  'Matplotlib': <String>['OrchestrANT'],
  'Vulkan': <String>['BeschleunigerBallett'],
  'Docker': <String>['ANTfrastructure'],
  'Raspberry Pi': <String>['OmniAccelerANT'],
};

/// The projects behind [skill] as the profile writes it: "Linux (mainly Debian)" is Linux.
List<SkillProject> skillProjects(String skill) => <SkillProject>[
  for (final String repository
      in kSkillRepositories[skill.split(' (').first] ?? const <String>[])
    SkillProject(
      name: repository,
      onOpen: () => BrowserHelper.launchInBrowser(
        ExternalLinkConfig(
          host: 'github.com',
          path: '/Kataglyphis/$repository',
        ),
      ),
    ),
];
