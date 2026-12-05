import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/auth/domain/auth_user.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_data.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_repository.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/domain/progression_repository.dart';
import 'package:solo_levelling/features/settings/presentation/settings_screen.dart';
import 'package:solo_levelling/shared/widgets/navigation/system_page_frame.dart';

void main() {
  testWidgets('opens the goal import page from settings', (tester) async {
    Widget wrapWithSystemNavigation(Widget child) => SystemPageFrame(
      character: null,
      selectedIndex: 0,
      onPrimarySelected: (_) {},
      onSecondarySelected: (_) {},
      onLogout: () async {},
      child: child,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: wrapWithSystemNavigation(
          SettingsScreen(
            user: const AuthUser(
              id: 'user-123',
              email: 'hunter@example.com',
              hasCharacter: true,
            ),
            repository: _SettingsDashboardRepository(),
            accessToken: 'access-token',
            onLogout: () async {},
            wrapWithSystemNavigation: wrapWithSystemNavigation,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SystemPageFrame), findsOneWidget);
    expect(find.byTooltip('Open menu'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Open menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('NAVIGATION'), findsOneWidget);
    final drawer = find.byType(Drawer);
    final dashboardItem = find.descendant(
      of: drawer,
      matching: find.text('Dashboard'),
    );
    expect(dashboardItem, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(dashboardItem);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(
      find.text('Import goals'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Import goals'));
    await tester.pumpAndSettle();

    expect(find.text('GOALS IMPORT'), findsOneWidget);
    expect(find.text('Instructions'), findsOneWidget);
    expect(find.byType(SystemPageFrame), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byTooltip('Open menu'), findsOneWidget);
  });

  testWidgets('returns to dashboard after a successful import', (tester) async {
    late BuildContext rootContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) {
            rootContext = context;
            return Scaffold(
              body: Column(
                children: [
                  const Text('DASHBOARD HOME'),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SettingsScreen(
                            user: const AuthUser(
                              id: 'user-123',
                              email: 'hunter@example.com',
                              hasCharacter: true,
                            ),
                            repository: _SettingsDashboardRepository(),
                            progressionRepository:
                                _SettingsProgressionRepository(),
                            accessToken: 'access-token',
                            onLogout: () async {},
                            onImportComplete: () {
                              Navigator.of(rootContext)
                                  .popUntil((route) => route.isFirst);
                            },
                          ),
                        ),
                      );
                    },
                    child: const Text('Open settings'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Import goals'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Import goals'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Imported Goal","skillName":"Focus"}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('GOAL ADDED'), findsOneWidget);
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();

    expect(find.text('DASHBOARD HOME'), findsOneWidget);
    expect(find.text('GOALS IMPORT'), findsNothing);
  });

  testWidgets('shows profile, character, and progression details', (
    tester,
  ) async {
    var didLogOut = false;
    final settingsPage = SettingsScreen(
      user: const AuthUser(
        id: 'user-123',
        email: 'hunter@example.com',
        hasCharacter: true,
      ),
      repository: _SettingsDashboardRepository(),
      accessToken: 'access-token',
      onLogout: () async {
        didLogOut = true;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute<void>(builder: (_) => settingsPage));
                },
                child: const Text('Open settings'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    expect(find.text('PLAYER PROFILE'), findsOneWidget);
    expect(find.text('hunter@example.com'), findsOneWidget);
    expect(find.text('USER ID'), findsNothing);
    expect(find.text('ACCOUNT'), findsNothing);
    expect(find.text('user-123'), findsNothing);
    expect(find.text('Sung'), findsOneWidget);
    expect(find.text('Shadow Monarch'), findsOneWidget);
    expect(find.text('LEVEL 8'), findsOneWidget);
    expect(find.text('NEXT LEVEL'), findsOneWidget);
    expect(find.text('3 / 100 XP'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('STRENGTH'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('STRENGTH'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Focus'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Focus'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sign out'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(didLogOut, isTrue);
    expect(find.text('Open settings'), findsOneWidget);
  });
}

class _SettingsDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardData> load(String accessToken) async => DashboardData(
    character: const DashboardCharacter(
      id: 'character-456',
      name: 'Sung',
      avatarId: 'avatar-01',
      avatarImagePath: null,
      title: 'Shadow Monarch',
      level: 8,
      totalXp: 53,
      currentLevelXp: 3,
      xpToNextLevel: 100,
      skillUnlockTokens: 2,
      stats: DashboardStats(
        strength: 4,
        intelligence: 5,
        vitality: 3,
        discipline: 6,
        perception: 2,
      ),
    ),
    statistics: const DashboardStatistics(
      completedQuestCount: 6,
      activeQuestCount: 2,
      acquiredSkillCount: 3,
      achievementCount: 1,
      completedGoalCount: 2,
      completedMilestoneCount: 4,
    ),
    activeQuests: const [],
    skills: const [
      DashboardSkill(
        id: 'focus',
        name: 'Focus',
        level: 2,
        currentLevelXp: 12,
        xpToNextLevel: 40,
      ),
    ],
    progressionOverview: const DashboardProgressionOverview(
      period: 'LAST_30_DAYS',
      characterXpEarned: 53,
      questsCompleted: 6,
      goalsCompleted: 2,
      milestonesCompleted: 4,
      xpTrend: [],
    ),
    recentActivity: const [],
  );
}

class _SettingsProgressionRepository implements ProgressionRepository {
  @override
  Future<ProgressionStructure> loadStructure(String accessToken) async =>
      const ProgressionStructure(goals: [], milestones: [], quests: []);

  @override
  Future<List<LibrarySkill>> loadSkillLibrary(String accessToken) async =>
      const [
        LibrarySkill(
          id: 'fitness',
          name: 'Fitness',
          description: 'Build physical health.',
        ),
      ];

  @override
  Future<void> createGoal(
    String accessToken, {
    required String title,
    required String description,
    String? primarySkillId,
    String? skillName,
    List<String> statContributions = const [],
    List<Map<String, Object?>> milestones = const [],
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
