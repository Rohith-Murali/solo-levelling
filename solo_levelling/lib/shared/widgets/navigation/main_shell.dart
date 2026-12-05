import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../features/auth/domain/auth_user.dart';
import '../../../features/dashboard/domain/dashboard_data.dart';
import '../../../features/dashboard/domain/dashboard_repository.dart';
import '../../../features/dashboard/presentation/character_status_screen.dart';
import '../../../features/dashboard/presentation/dashboard_screen.dart';
import '../../../features/dashboard/presentation/activity_log_screen.dart';
import '../../../features/dashboard/presentation/character_titles_screen.dart';
import '../../../features/settings/presentation/settings_screen.dart';
import '../../../features/progression/presentation/goals_screen.dart';
import '../../../features/progression/presentation/skill_library_screen.dart';
import '../../../features/progression/domain/progression_repository.dart';
import 'system_page_frame.dart';
import 'system_page_app_bar.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    required this.user,
    required this.repository,
    required this.accessTokenProvider,
    required this.onLogout,
    required this.onCharacterRequired,
    this.progressionRepository,
    super.key,
  });

  final AuthUser user;
  final DashboardRepository repository;
  final String? Function() accessTokenProvider;
  final Future<void> Function() onLogout;
  final VoidCallback onCharacterRequired;
  final ProgressionRepository? progressionRepository;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  int _dashboardRevision = 0;
  final Set<int> _visitedTabs = <int>{0};
  DashboardCharacter? _character;

  void _select(int index) {
    if (index < 0 || index > 4 || index == _selectedIndex) return;

    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });
  }

  void _refreshDashboard() {
    setState(() => _dashboardRevision++);
  }

  void _returnToDashboard() {
    if (!mounted) return;
    setState(() {
      _selectedIndex = 0;
      _visitedTabs.add(0);
      _dashboardRevision++;
    });
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _selectFromSecondary(int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _select(index);
  }

  void _showSecondaryFromSecondary(String label) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _showSecondary(label);
  }

  Widget _withSystemNavigation(Widget child) => SystemPageFrame(
    character: _character,
    selectedIndex: _selectedIndex,
    onPrimarySelected: _selectFromSecondary,
    onSecondarySelected: _showSecondaryFromSecondary,
    onLogout: widget.onLogout,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final accessToken = widget.accessTokenProvider();

    return SystemPageFrame(
      character: _character,
      selectedIndex: _selectedIndex,
      onPrimarySelected: _select,
      onSecondarySelected: _showSecondary,
      onLogout: widget.onLogout,
      child: IndexedStack(
        index: _selectedIndex,
        children: [
          if (_visitedTabs.contains(0))
            DashboardScreen(
              key: ValueKey<int>(_dashboardRevision),
              repository: widget.repository,
              accessToken: accessToken,
              onCharacterRequired: widget.onCharacterRequired,
              onViewActivity: () => _select(4),
              onProgressionChanged: _refreshDashboard,
              progressionRepository: widget.progressionRepository,
              onCharacterLoaded: (character) {
                if (!mounted) return;
                setState(() => _character = character);
              },
            )
          else
            const SizedBox.shrink(),

          if (_visitedTabs.contains(1))
            GoalsScreen(
              repository: widget.progressionRepository,
              dashboardRepository: widget.repository,
              accessToken: accessToken,
              isActive: _selectedIndex == 1,
              onDataChanged: _refreshDashboard,
            )
          else
            const SizedBox.shrink(),

          if (_visitedTabs.contains(2))
            SkillLibraryScreen(
              dashboardRepository: widget.repository,
              progressionRepository: widget.progressionRepository,
              accessToken: accessToken,
              isActive: _selectedIndex == 2,
              onDataChanged: _refreshDashboard,
            )
          else
            const SizedBox.shrink(),

          if (_visitedTabs.contains(3))
            CharacterStatusScreen(
              repository: widget.repository,
              accessToken: accessToken,
              isActive: _selectedIndex == 3,
            )
          else
            const SizedBox.shrink(),

          if (_visitedTabs.contains(4))
            ActivityLogScreen(
              repository: widget.repository,
              accessToken: accessToken,
              isActive: _selectedIndex == 4,
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }

  void _showSecondary(String label) {
    if (label == 'Character Titles') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _withSystemNavigation(
            CharacterTitlesScreen(
              repository: widget.repository,
              accessToken: widget.accessTokenProvider(),
            ),
          ),
        ),
      );
      return;
    }

    if (label == 'Settings') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _withSystemNavigation(
            SettingsScreen(
              user: widget.user,
              repository: widget.repository,
              progressionRepository: widget.progressionRepository,
              accessToken: widget.accessTokenProvider(),
              onLogout: widget.onLogout,
              onImportComplete: _returnToDashboard,
              wrapWithSystemNavigation: _withSystemNavigation,
            ),
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _withSystemNavigation(_SystemInfoPage(title: label)),
      ),
    );
  }
}

class _SystemInfoPage extends StatelessWidget {
  const _SystemInfoPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: SystemPageAppBar(title: title),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title),
            const SizedBox(height: 10),
            const Text(
              'This system module is not connected yet.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
