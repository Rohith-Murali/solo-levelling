import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_data.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_repository.dart';
import 'package:solo_levelling/features/dashboard/presentation/dashboard_screen.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/domain/progression_repository.dart';

void main() {
  testWidgets('keeps completed goals in a collapsed section', (tester) async {
    await _pumpDashboard(tester);

    await tester.ensureVisible(find.text('COMPLETED GOALS'));
    await tester.pumpAndSettle();

    final expansionTile = tester.widget<ExpansionTile>(
      find.byType(ExpansionTile),
    );
    expect(expansionTile.initiallyExpanded, isFalse);

    await tester.tap(find.text('COMPLETED GOALS'));
    await tester.pumpAndSettle();

    expect(find.text('Finished Goal'), findsOneWidget);
  });

  testWidgets('goal popup lists milestone status and quest completion', (
    tester,
  ) async {
    await _pumpDashboard(tester);

    final goalCard = find.byKey(
      const ValueKey<String>('goal-progress-active-goal'),
    );
    await tester.ensureVisible(goalCard);
    await tester.pumpAndSettle();
    await tester.tap(goalCard);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.text('No milestones have been added to this goal.'),
      findsNothing,
    );
    expect(find.text('Finished milestone'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('Active milestone'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('1/1 QUESTS COMPLETED'), findsOneWidget);
    expect(find.text('0/1 QUESTS COMPLETED'), findsOneWidget);
    expect(find.text('1 ACTIVE QUEST'), findsNothing);
  });
}

Future<void> _pumpDashboard(WidgetTester tester) async {
  const activeGoal = ProgressionGoal(
    id: 'active-goal',
    title: 'Active Goal',
    description: 'A goal in progress.',
    primarySkillId: 'focus',
    milestoneIds: ['finished-milestone', 'active-milestone'],
    completed: false,
    status: 'ACTIVE',
  );
  const finishedGoal = ProgressionGoal(
    id: 'finished-goal',
    title: 'Finished Goal',
    description: '',
    primarySkillId: 'focus',
    milestoneIds: ['finished-goal-milestone'],
    completed: true,
    status: 'COMPLETED',
  );
  const structure = ProgressionStructure(
    goals: [activeGoal, finishedGoal],
    milestones: [
      ProgressionMilestone(
        id: 'finished-milestone',
        title: 'Finished milestone',
        description: '',
        questIds: ['finished-quest'],
        completed: true,
      ),
      ProgressionMilestone(
        id: 'active-milestone',
        title: 'Active milestone',
        description: '',
        questIds: ['active-quest'],
        completed: false,
      ),
      ProgressionMilestone(
        id: 'finished-goal-milestone',
        title: 'Completed goal milestone',
        description: '',
        questIds: [],
        completed: true,
      ),
    ],
    quests: [
      ProgressionQuest(
        id: 'finished-quest',
        title: 'Finished quest',
        description: '',
        type: 'MAIN',
        difficulty: 'NORMAL',
        primarySkillId: null,
        characterXpReward: 0,
        goalId: 'active-goal',
        milestoneId: 'finished-milestone',
        completed: true,
      ),
      ProgressionQuest(
        id: 'active-quest',
        title: 'Active quest',
        description: '',
        type: 'MAIN',
        difficulty: 'NORMAL',
        primarySkillId: null,
        characterXpReward: 0,
        goalId: 'active-goal',
        milestoneId: 'active-milestone',
        completed: false,
      ),
    ],
  );

  const dashboardData = DashboardData(
    character: DashboardCharacter(
      id: 'character',
      name: 'Hunter',
      avatarId: 'default',
      avatarImagePath: null,
      title: 'Rookie',
      level: 1,
      totalXp: 0,
      currentLevelXp: 0,
      xpToNextLevel: 100,
      skillUnlockTokens: 0,
      stats: DashboardStats(),
    ),
    statistics: DashboardStatistics(
      completedQuestCount: 1,
      activeQuestCount: 1,
      acquiredSkillCount: 0,
      achievementCount: 0,
      completedGoalCount: 1,
      completedMilestoneCount: 2,
    ),
    activeQuests: [],
    skills: [],
    progressionOverview: DashboardProgressionOverview(
      period: '30D',
      characterXpEarned: 0,
      questsCompleted: 0,
      goalsCompleted: 0,
      milestonesCompleted: 0,
      xpTrend: [],
    ),
    recentActivity: [],
  );

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: DashboardScreen(
        repository: _DashboardRepository(dashboardData),
        progressionRepository: _ProgressionRepository(structure),
        accessToken: 'access-token',
        onCharacterRequired: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _DashboardRepository implements DashboardRepository {
  const _DashboardRepository(this.data);

  final DashboardData data;

  @override
  Future<DashboardData> load(String accessToken) async => data;
}

class _ProgressionRepository implements ProgressionRepository {
  const _ProgressionRepository(this.structure);

  final ProgressionStructure structure;

  @override
  Future<ProgressionStructure> loadStructure(String accessToken) async =>
      structure;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
