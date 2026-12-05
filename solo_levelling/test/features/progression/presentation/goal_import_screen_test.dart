import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_data.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_repository.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/domain/progression_repository.dart';
import 'package:solo_levelling/features/progression/presentation/goal_import_screen.dart';

void main() {
  testWidgets('imports pasted JSON through goal creation API', (tester) async {
    final repository = _RecordingProgressionRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: repository,
          dashboardRepository: _RecordingDashboardRepository(),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Imported Goal","skillName":"Focus",'
      '"statContributions":["discipline"],"milestones":[{"title":"First milestone",'
      '"quests":[{"title":"First quest","difficulty":"NORMAL"}]}]}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.createdTitles, ['Imported Goal']);
    expect(repository.createdSkillIds, ['focus']);
    expect(repository.acquiredSkillIds, isEmpty);
    expect(repository.createdMilestones, hasLength(1));
    expect(repository.createdMilestones.single['title'], 'First milestone');
    final quests =
        repository.createdMilestones.single['quests'] as List<Object?>;
    expect(quests, hasLength(1));
    expect((quests.single as Map<String, Object?>)['title'], 'First quest');
    expect(find.text('NOTIFICATION'), findsOneWidget);
    expect(
      find.text('GOAL ADDED\n\nImported Goal\n\n1 MILESTONE\n1 QUEST'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();
  });

  testWidgets('system notification reports zero milestones and quests', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: _RecordingProgressionRepository(),
          dashboardRepository: _RecordingDashboardRepository(),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Simple Goal","skillName":"Focus"}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('GOAL ADDED\n\nSimple Goal\n\n0 MILESTONES\n0 QUESTS'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();
  });

  testWidgets('instructions dialog shows the bundled sample', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: _RecordingProgressionRepository(),
          dashboardRepository: _RecordingDashboardRepository(),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.tap(find.text('Instructions'));
    await tester.pumpAndSettle();

    expect(find.text('IMPORT INSTRUCTIONS'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('goal-import-instructions')),
      findsOneWidget,
    );
    final sample = tester.widget<SelectableText>(
      find.byKey(const ValueKey('goal-import-sample')),
    );
    expect(sample.data, contains('Build a Consistent Fitness Routine'));

    await tester.tap(find.text('Use sample'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('goal-import-json')))
          .controller!
          .text,
      contains('"Build a Consistent Fitness Routine"'),
    );
  });

  testWidgets('unlocks a matching library skill before importing', (
    tester,
  ) async {
    final progressionRepository = _RecordingProgressionRepository()
      ..librarySkills = const [
        LibrarySkill(
          id: 'fitness',
          name: 'Fitness',
          description: 'Build physical health.',
        ),
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: progressionRepository,
          dashboardRepository: _RecordingDashboardRepository(
            skillUnlockTokens: 1,
            skills: const [],
          ),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Fitness goal","skillName":"Fitness"}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();

    expect(find.text('NEW SKILL UNLOCKED\n\nFitness'), findsOneWidget);
    expect(progressionRepository.acquiredSkillIds, ['fitness']);
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(progressionRepository.createdSkillIds, ['fitness']);
    expect(
      find.text('GOAL ADDED\n\nFitness goal\n\n0 MILESTONES\n0 QUESTS'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pump();
  });

  testWidgets('reuses an existing leveled custom skill by name', (
    tester,
  ) async {
    final progressionRepository = _RecordingProgressionRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: progressionRepository,
          dashboardRepository: _RecordingDashboardRepository(
            skillUnlockTokens: 0,
            skills: const [
              DashboardSkill(
                id: 'custom-running',
                name: 'Running',
                level: 4,
                currentLevelXp: 18,
                totalXp: 318,
                xpToNextLevel: 100,
              ),
            ],
          ),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Build endurance","skillName":" running "}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(progressionRepository.createdSkillIds, ['custom-running']);
    expect(progressionRepository.acquiredSkillIds, isEmpty);
    expect(progressionRepository.acquiredSkillNames, isEmpty);
    expect(find.text('Create missing skill?'), findsNothing);
    expect(find.text('SKILL NOT UNLOCKED'), findsNothing);
    expect(
      find.text('GOAL ADDED\n\nBuild endurance\n\n0 MILESTONES\n0 QUESTS'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pump();
  });

  testWidgets('confirms and creates a custom skill absent from the library', (
    tester,
  ) async {
    final progressionRepository = _RecordingProgressionRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: progressionRepository,
          dashboardRepository: _RecordingDashboardRepository(
            skillUnlockTokens: 1,
            skills: const [],
          ),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Yoga goal","skillName":"Yoga"}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();

    expect(find.text('Create missing skill?'), findsOneWidget);
    await tester.tap(find.text('Create skill'));
    await tester.pump();

    expect(progressionRepository.acquiredSkillNames, ['Yoga']);
    expect(find.text('NEW SKILL UNLOCKED\n\nYoga'), findsOneWidget);
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(progressionRepository.createdSkillIds, ['custom-yoga']);
    expect(
      find.text('GOAL ADDED\n\nYoga goal\n\n0 MILESTONES\n0 QUESTS'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pump();
  });

  testWidgets('blocks an unavailable skill when no unlock token remains', (
    tester,
  ) async {
    final progressionRepository = _RecordingProgressionRepository()
      ..librarySkills = const [
        LibrarySkill(
          id: 'fitness',
          name: 'Fitness',
          description: 'Build physical health.',
        ),
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: progressionRepository,
          dashboardRepository: _RecordingDashboardRepository(
            skillUnlockTokens: 0,
            skills: const [],
          ),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Fitness goal","skillName":"Fitness"}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();

    expect(
      find.text(
        'SKILL NOT UNLOCKED\n\nFitness\n\n'
        'One skill unlock token is required to continue.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pump();

    expect(progressionRepository.acquiredSkillIds, isEmpty);
    expect(progressionRepository.createdTitles, isEmpty);
    expect(
      find.text(
        'No goals were imported. A skill unlock token is required to continue this import.',
      ),
      findsOneWidget,
    );
  });
}

class _RecordingProgressionRepository implements ProgressionRepository {
  final List<String> createdTitles = [];
  final List<String?> createdSkillIds = [];
  final List<Map<String, Object?>> createdMilestones = [];
  final List<String> acquiredSkillIds = [];
  final List<String> acquiredSkillNames = [];
  List<LibrarySkill> librarySkills = const [
    LibrarySkill(id: 'focus', name: 'Focus', description: 'Train attention.'),
  ];

  @override
  Future<ProgressionStructure> loadStructure(String accessToken) async =>
      const ProgressionStructure(goals: [], milestones: [], quests: []);

  @override
  Future<void> createGoal(
    String accessToken, {
    required String title,
    required String description,
    String? primarySkillId,
    String? skillName,
    List<String> statContributions = const [],
    List<Map<String, Object?>> milestones = const [],
  }) async {
    createdTitles.add(title);
    createdSkillIds.add(primarySkillId);
    createdMilestones.addAll(milestones);
  }

  @override
  Future<List<LibrarySkill>> loadSkillLibrary(String accessToken) async =>
      librarySkills;

  @override
  Future<String> acquireSkill(
    String accessToken, {
    String? skillId,
    String? name,
    String? description,
    String? category,
  }) async {
    if (skillId != null) acquiredSkillIds.add(skillId);
    if (name != null) acquiredSkillNames.add(name);
    return skillId ?? 'custom-${name!.toLowerCase()}';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingDashboardRepository implements DashboardRepository {
  const _RecordingDashboardRepository({
    this.skillUnlockTokens = 0,
    this.skills = const [
      DashboardSkill(
        id: 'focus',
        name: 'Focus',
        level: 1,
        currentLevelXp: 0,
        xpToNextLevel: 100,
      ),
    ],
  });

  final int skillUnlockTokens;
  final List<DashboardSkill> skills;

  @override
  Future<DashboardData> load(String accessToken) async => DashboardData(
    character: DashboardCharacter(
      id: 'character-id',
      name: 'Hunter',
      avatarId: 'avatar-01',
      avatarImagePath: null,
      title: 'Shadow Initiate',
      level: 1,
      totalXp: 0,
      currentLevelXp: 0,
      xpToNextLevel: 100,
      skillUnlockTokens: skillUnlockTokens,
      stats: const DashboardStats(),
    ),
    statistics: DashboardStatistics(
      completedQuestCount: 0,
      activeQuestCount: 0,
      acquiredSkillCount: skills.length,
      achievementCount: 0,
      completedGoalCount: 0,
      completedMilestoneCount: 0,
    ),
    activeQuests: const [],
    skills: skills,
    progressionOverview: DashboardProgressionOverview(
      period: 'LAST_30_DAYS',
      characterXpEarned: null,
      questsCompleted: null,
      goalsCompleted: null,
      milestonesCompleted: null,
      xpTrend: const [],
    ),
    recentActivity: const [],
  );
}
