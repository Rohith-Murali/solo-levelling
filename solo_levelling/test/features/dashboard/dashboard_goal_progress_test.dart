import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_data.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_repository.dart';
import 'package:solo_levelling/features/dashboard/presentation/dashboard_screen.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/domain/progression_repository.dart';

void main() {
  testWidgets(
    'shows three oldest quests from each goal first milestone in goal sections',
    (tester) async {
      await _pumpDashboard(tester, progressionStructure: _goalQuestStructure());

      expect(find.text('ACTIVE QUESTS'), findsNothing);
      expect(find.text('First goal oldest quest 1'), findsOneWidget);
      expect(find.text('First goal oldest quest 2'), findsOneWidget);
      expect(find.text('First goal oldest quest 3'), findsOneWidget);
      expect(find.text('First goal oldest quest 4'), findsNothing);
      expect(find.text('Later milestone quest'), findsNothing);
      expect(find.text('Second goal first quest'), findsOneWidget);
      expect(find.text('ACTIVE'), findsNothing);

      final olderGoalSection = find.byKey(
        const ValueKey<String>('goal-quests-older-goal'),
      );
      final newerGoalSection = find.byKey(
        const ValueKey<String>('goal-quests-newer-goal'),
      );
      expect(olderGoalSection, findsOneWidget);
      expect(newerGoalSection, findsOneWidget);
      expect(
        tester.getTopLeft(olderGoalSection).dy,
        lessThan(tester.getTopLeft(newerGoalSection).dy),
      );
      expect(
        tester.getTopLeft(find.text('First goal oldest quest 1')).dy,
        lessThan(tester.getTopLeft(find.text('First goal oldest quest 2')).dy),
      );
      expect(
        tester.getTopLeft(find.text('First goal oldest quest 2')).dy,
        lessThan(tester.getTopLeft(find.text('First goal oldest quest 3')).dy),
      );

      final firstQuest = find.text('First goal oldest quest 1');
      await tester.ensureVisible(firstQuest);
      await tester.pumpAndSettle();
      await tester.tap(firstQuest);
      await tester.pumpAndSettle();
      expect(find.text('QUEST DETAILS'), findsOneWidget);
      expect(find.text('ACTIVE'), findsNothing);
      expect(find.text('COMPLETED'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('slide-to-complete-slider')),
        findsOneWidget,
      );
      expect(find.text('Complete quest'), findsNothing);
    },
  );

  testWidgets('dashboard quest details leaves narrow side margins', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      progressionStructure: _goalQuestStructure(),
      viewportSize: const Size(320, 800),
    );

    final quest = find.text('First goal oldest quest 1');
    await tester.ensureVisible(quest);
    await tester.pumpAndSettle();
    await tester.tap(quest);
    await tester.pumpAndSettle();

    final popupSurface = find.descendant(
      of: find.byType(Dialog),
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.constraints?.maxWidth == 620,
      ),
    );
    final popupWidth = tester.getSize(popupSurface).width;
    expect(popupWidth, greaterThan(288));
    expect(popupWidth, lessThan(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses the next milestone and hides completed or inactive goals', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      progressionStructure: _goalQuestFallbackStructure(),
    );

    expect(find.text('FIRST MILESTONE'), findsNothing);
    expect(find.text('Fallback next milestone quest'), findsOneWidget);
    expect(find.text('Fallback first milestone quest'), findsNothing);
    expect(find.text('Completed goal active quest'), findsNothing);
    expect(find.text('Inactive goal completed quest'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('goal-quests-completed-goal')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('goal-quests-inactive-goal')),
      findsNothing,
    );
  });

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

    expect(
      find.descendant(
        of: find.byType(ExpansionTile),
        matching: find.text('Finished Goal'),
      ),
      findsOneWidget,
    );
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
    Finder popupText(String text) =>
        find.descendant(of: find.byType(Dialog), matching: find.text(text));

    expect(
      popupText('No milestones have been added to this goal.'),
      findsNothing,
    );
    expect(popupText('Finished milestone'), findsOneWidget);
    expect(popupText('COMPLETED'), findsOneWidget);
    expect(popupText('Active milestone'), findsOneWidget);
    expect(popupText('ACTIVE'), findsOneWidget);
    expect(popupText('1/1 QUESTS COMPLETED'), findsOneWidget);
    expect(popupText('0/1 QUESTS COMPLETED'), findsOneWidget);
    expect(find.text('1 ACTIVE QUEST'), findsNothing);
  });
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  ProgressionStructure? progressionStructure,
  Size viewportSize = const Size(1000, 2400),
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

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
  const defaultStructure = ProgressionStructure(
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
        progressionRepository: _ProgressionRepository(
          progressionStructure ?? defaultStructure,
        ),
        accessToken: 'access-token',
        onCharacterRequired: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

ProgressionStructure _goalQuestStructure() {
  final newerGoal = ProgressionGoal(
    id: 'newer-goal',
    title: 'Newer Goal',
    description: '',
    primarySkillId: 'focus',
    milestoneIds: ['newer-first-milestone'],
    completed: false,
    status: 'ACTIVE',
    createdAt: DateTime(2026),
  );
  final olderGoal = ProgressionGoal(
    id: 'older-goal',
    title: 'Older Goal',
    description: '',
    primarySkillId: 'focus',
    milestoneIds: ['older-first-milestone', 'older-later-milestone'],
    completed: false,
    status: 'ACTIVE',
    createdAt: DateTime(2025),
  );

  ProgressionQuest quest(String id, String title, String milestoneId) =>
      ProgressionQuest(
        id: id,
        title: title,
        description: '',
        type: 'MAIN',
        difficulty: 'NORMAL',
        primarySkillId: null,
        characterXpReward: 0,
        goalId: milestoneId == 'newer-first-milestone'
            ? 'newer-goal'
            : 'older-goal',
        milestoneId: milestoneId,
        completed: false,
      );

  return ProgressionStructure(
    goals: [newerGoal, olderGoal],
    milestones: const [
      ProgressionMilestone(
        id: 'older-first-milestone',
        title: 'Older goal first milestone',
        description: '',
        questIds: [
          'older-quest-1',
          'older-quest-2',
          'older-quest-3',
          'older-quest-4',
        ],
        completed: false,
      ),
      ProgressionMilestone(
        id: 'older-later-milestone',
        title: 'Older goal later milestone',
        description: '',
        questIds: ['later-milestone-quest'],
        completed: false,
      ),
      ProgressionMilestone(
        id: 'newer-first-milestone',
        title: 'Newer goal first milestone',
        description: '',
        questIds: ['newer-goal-quest'],
        completed: false,
      ),
    ],
    quests: [
      quest(
        'older-quest-4',
        'First goal oldest quest 4',
        'older-first-milestone',
      ),
      quest(
        'older-quest-3',
        'First goal oldest quest 3',
        'older-first-milestone',
      ),
      quest(
        'older-quest-2',
        'First goal oldest quest 2',
        'older-first-milestone',
      ),
      quest(
        'older-quest-1',
        'First goal oldest quest 1',
        'older-first-milestone',
      ),
      quest(
        'later-milestone-quest',
        'Later milestone quest',
        'older-later-milestone',
      ),
      quest(
        'newer-goal-quest',
        'Second goal first quest',
        'newer-first-milestone',
      ),
    ],
  );
}

ProgressionStructure _goalQuestFallbackStructure() {
  final fallbackGoal = ProgressionGoal(
    id: 'fallback-goal',
    title: 'Fallback Goal',
    description: '',
    primarySkillId: 'focus',
    milestoneIds: ['fallback-first-milestone', 'fallback-next-milestone'],
    completed: false,
    status: 'ACTIVE',
    createdAt: DateTime(2025),
  );
  final completedGoal = ProgressionGoal(
    id: 'completed-goal',
    title: 'Completed Goal',
    description: '',
    primarySkillId: 'focus',
    milestoneIds: ['completed-goal-milestone'],
    completed: true,
    status: 'COMPLETED',
    createdAt: DateTime(2024),
  );
  final inactiveGoal = ProgressionGoal(
    id: 'inactive-goal',
    title: 'Inactive Goal',
    description: '',
    primarySkillId: 'focus',
    milestoneIds: ['inactive-goal-milestone'],
    completed: false,
    status: 'ACTIVE',
    createdAt: DateTime(2026),
  );
  ProgressionQuest quest(
    String id,
    String title,
    String goalId,
    String milestoneId, {
    bool completed = false,
  }) => ProgressionQuest(
    id: id,
    title: title,
    description: '',
    type: 'MAIN',
    difficulty: 'NORMAL',
    primarySkillId: null,
    characterXpReward: 0,
    goalId: goalId,
    milestoneId: milestoneId,
    completed: completed,
  );

  return ProgressionStructure(
    goals: [fallbackGoal, completedGoal, inactiveGoal],
    milestones: const [
      ProgressionMilestone(
        id: 'fallback-first-milestone',
        title: 'Fallback first milestone',
        description: '',
        questIds: ['fallback-first-quest'],
        completed: false,
      ),
      ProgressionMilestone(
        id: 'fallback-next-milestone',
        title: 'Fallback next milestone',
        description: '',
        questIds: ['fallback-next-quest'],
        completed: false,
      ),
      ProgressionMilestone(
        id: 'completed-goal-milestone',
        title: 'Completed goal milestone',
        description: '',
        questIds: ['completed-goal-quest'],
        completed: false,
      ),
      ProgressionMilestone(
        id: 'inactive-goal-milestone',
        title: 'Inactive goal milestone',
        description: '',
        questIds: ['inactive-goal-quest'],
        completed: false,
      ),
    ],
    quests: [
      quest(
        'fallback-first-quest',
        'Fallback first milestone quest',
        'fallback-goal',
        'fallback-first-milestone',
        completed: true,
      ),
      quest(
        'fallback-next-quest',
        'Fallback next milestone quest',
        'fallback-goal',
        'fallback-next-milestone',
      ),
      quest(
        'completed-goal-quest',
        'Completed goal active quest',
        'completed-goal',
        'completed-goal-milestone',
      ),
      quest(
        'inactive-goal-quest',
        'Inactive goal completed quest',
        'inactive-goal',
        'inactive-goal-milestone',
        completed: true,
      ),
    ],
  );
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
