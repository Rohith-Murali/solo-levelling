import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/app.dart';
import 'package:solo_levelling/app/theme/app_colors.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/core/network/api_client.dart';
import 'package:solo_levelling/core/navigation/navigation_config.dart';
import 'package:solo_levelling/features/auth/application/auth_controller.dart';
import 'package:solo_levelling/features/auth/domain/auth_repository.dart';
import 'package:solo_levelling/features/auth/domain/auth_user.dart';
import 'package:solo_levelling/features/character/domain/character_options.dart';
import 'package:solo_levelling/features/character/domain/character_repository.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_data.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_repository.dart';
import 'package:solo_levelling/features/dashboard/presentation/dashboard_screen.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/domain/progression_repository.dart';
import 'package:solo_levelling/features/progression/presentation/goals_screen.dart';

void main() {
  test('primary destinations omit quests and preserve shell tab indices', () {
    expect(primaryDestinations.map((destination) => destination.label), [
      'Dashboard',
      'Goals',
      'Skills',
      'Character',
      'History',
    ]);
    expect(primaryDestinations.map((destination) => destination.tabIndex), [
      0,
      1,
      3,
      4,
      5,
    ]);
  });

  test('resolves API paths below the configured base URI', () async {
    final mockClient = MockClient((request) async {
      expect(request.url.path, '/api/auth/login');
      expect(request.method, 'POST');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(jsonDecode(request.body), {
        'email': 'hunter@example.com',
        'password': 'password123',
      });
      return http.Response(
        jsonEncode({
          'data': {'status': 'ok'},
        }),
        200,
      );
    });
    final apiClient = ApiClient(
      baseUri: Uri.parse('http://localhost:3000/api/'),
      client: mockClient,
    );

    await apiClient.postJson(
      'auth/login',
      body: {'email': 'hunter@example.com', 'password': 'password123'},
      bearerToken: 'access-token',
    );
    mockClient.close();
  });

  test('maps API error responses to ApiException', () async {
    final mockClient = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'error': {
            'code': 'INVALID_CREDENTIALS',
            'message': 'Invalid email or password.',
          },
        }),
        401,
      );
    });
    final apiClient = ApiClient(
      baseUri: Uri.parse('http://localhost:3000/api/'),
      client: mockClient,
    );

    await expectLater(
      apiClient.getJson('auth/me'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having((error) => error.code, 'code', 'INVALID_CREDENTIALS'),
      ),
    );
    mockClient.close();
  });

  testWidgets('renders login and opens registration', (tester) async {
    final controller = AuthController(_FakeAuthRepository());
    await tester.pumpWidget(
      SoloLevelingApp(
        authController: controller,
        characterRepository: _FakeCharacterRepository(),
        dashboardRepository: _FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SYSTEM ACCESS'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
      AppColors.background,
    );

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('register-confirm-password')),
      findsOneWidget,
    );
  });

  testWidgets('shows the system connection screen while restoring a session', (
    tester,
  ) async {
    final repository = _PendingRestoreAuthRepository();
    final controller = AuthController(repository);
    await tester.pumpWidget(
      SoloLevelingApp(
        authController: controller,
        characterRepository: _FakeCharacterRepository(),
        dashboardRepository: _FakeDashboardRepository(),
      ),
    );

    expect(find.text('Connecting to System'), findsOneWidget);
    expect(find.text('Establishing a secure connection...'), findsOneWidget);

    repository.completeRestore();
    await tester.pumpAndSettle();
    expect(find.text('SYSTEM ACCESS'), findsOneWidget);
  });

  testWidgets('shows a server-unavailable state and retries restoration', (
    tester,
  ) async {
    final repository = _UnavailableThenAvailableAuthRepository();
    final controller = AuthController(repository);
    await tester.pumpWidget(
      SoloLevelingApp(
        authController: controller,
        characterRepository: _FakeCharacterRepository(),
        dashboardRepository: _FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SERVER UNAVAILABLE'), findsOneWidget);
    expect(
      find.text(
        'Unable to connect to the server. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('SYSTEM ACCESS'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repository.restoreAttempts, 2);
    expect(find.text('SYSTEM ACCESS'), findsOneWidget);
    expect(find.text('SERVER UNAVAILABLE'), findsNothing);
  });

  testWidgets('new account completes character creation before dashboard', (
    tester,
  ) async {
    final repository = _FakeCharacterRepository();
    final controller = AuthController(_FakeAuthRepository());
    await tester.pumpWidget(
      SoloLevelingApp(
        authController: controller,
        characterRepository: repository,
        dashboardRepository: _FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'hunter@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'password123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirm-password')),
      'password123',
    );
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('CHARACTER INITIALIZATION'), findsOneWidget);
    expect(find.text('WELCOME, HUNTER'), findsNothing);

    await tester.tap(find.text('Initialize Character'));
    await tester.pumpAndSettle();
    final nameField = find.byKey(const ValueKey('character-name'));
    await tester.ensureVisible(nameField);
    await tester.enterText(nameField, 'Sung');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final focusSkill = find.text('Focus');
    await tester.ensureVisible(focusSkill);
    await tester.tap(focusSkill);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Review your character'), findsOneWidget);
    expect(find.text('Sung'), findsOneWidget);

    final createButton = find.text('Create Character');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(repository.createdName, 'Sung');
    expect(repository.createdAvatarId, 'avatar-01');
    expect(repository.createdSkillId, 'focus');
    expect(find.text('PLAYER STATUS'), findsOneWidget);
    expect(find.text('ACTIVE QUESTS'), findsOneWidget);
    expect(find.text('No active quests detected.'), findsOneWidget);
    final recentActivity = find.text('RECENT ACTIVITY');
    await tester.scrollUntilVisible(
      recentActivity,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(recentActivity, findsOneWidget);
  });

  testWidgets('returning account with a character opens dashboard directly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AuthController(_FakeAuthRepository());
    await tester.pumpWidget(
      SoloLevelingApp(
        authController: controller,
        characterRepository: _FakeCharacterRepository(),
        dashboardRepository: _FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'hunter@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('PLAYER STATUS'), findsOneWidget);
    expect(find.text('Shadow Initiate'), findsOneWidget);
    expect(find.text('Hunter'), findsNWidgets(2));
    expect(find.text('CHARACTER INITIALIZATION'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('primary navigation screens use the connected repositories', (
    tester,
  ) async {
    final progressionRepository = _FakeProgressionRepository();
    final controller = AuthController(_FakeAuthRepository());
    await tester.pumpWidget(
      SoloLevelingApp(
        authController: controller,
        characterRepository: _FakeCharacterRepository(),
        dashboardRepository: _FakeDashboardRepository(),
        progressionRepository: progressionRepository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'hunter@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Quests'), findsNothing);
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('GOALS'), findsOneWidget);
    expect(find.text('COMPLETED QUESTS'), findsNothing);

    await tester.tap(find.text('Skills'));
    await tester.pumpAndSettle();
    expect(find.text('SKILL LIBRARY'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);

    await tester.tap(find.text('Character'));
    await tester.pumpAndSettle();
    expect(find.text('CHARACTER STATUS'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('HISTORY & ANALYTICS'), findsOneWidget);
    expect(find.text('COMPLETED QUESTS'), findsNothing);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('long goal titles wrap at a smaller size on narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const title =
        'Build a sustainable weekly exercise habit and improve overall fitness';
    final progressionRepository = _FakeProgressionRepository()
      ..goals = const [
        ProgressionGoal(
          id: 'goal-1',
          title: title,
          description: '',
          primarySkillId: 'focus',
          milestoneIds: [],
          completed: false,
          status: 'ACTIVE',
        ),
      ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalsScreen(
          repository: progressionRepository,
          dashboardRepository: _FakeDashboardRepository(),
          accessToken: 'access-token',
          isActive: true,
          onDataChanged: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final titleWidget = tester.widget<Text>(find.text(title));
    expect(titleWidget.softWrap, isTrue);
    expect(titleWidget.style?.fontSize, lessThan(14));
    expect(tester.getSize(find.text(title)).height, greaterThan(14));
    expect(tester.takeException(), isNull);
  });

  testWidgets('edit dialogs use narrow side margins', (tester) async {
    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const goal = ProgressionGoal(
      id: 'goal-1',
      title: 'Goal to edit',
      description: '',
      primarySkillId: 'focus',
      milestoneIds: ['milestone-1'],
      completed: false,
      status: 'ACTIVE',
    );
    const milestone = ProgressionMilestone(
      id: 'milestone-1',
      title: 'Milestone title deliberately long to test the quest editor selector on narrow screens',
      description: '',
      questIds: ['quest-1'],
      completed: false,
    );
    const quest = ProgressionQuest(
      id: 'quest-1',
      title: 'Quest to edit',
      description: '',
      type: 'MAIN',
      difficulty: 'NORMAL',
      primarySkillId: null,
      characterXpReward: 10,
      goalId: 'goal-1',
      milestoneId: 'milestone-1',
      completed: false,
    );
    final progressionRepository = _FakeProgressionRepository()
      ..goals = const [goal]
      ..milestones = const [milestone]
      ..quests = const [quest];
    const narrowInset = EdgeInsets.symmetric(horizontal: 12, vertical: 24);

    void expectInsetFor(String title) {
      final dialog = find.ancestor(
        of: find.text(title),
        matching: find.byType(Dialog),
      );
      expect(tester.widget<Dialog>(dialog).insetPadding, narrowInset);
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalsScreen(
          repository: progressionRepository,
          dashboardRepository: _FakeDashboardRepository(),
          accessToken: 'access-token',
          isActive: true,
          onDataChanged: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit goal'));
    await tester.pumpAndSettle();
    expectInsetFor('EDIT GOAL');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(goal.title));
    await tester.pumpAndSettle();
    final editMilestone = find.byTooltip('Edit milestone');
    await tester.ensureVisible(editMilestone);
    await tester.pumpAndSettle();
    await tester.tap(editMilestone);
    await tester.pumpAndSettle();
    expectInsetFor('EDIT MILESTONE');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final questTitle = find.text(quest.title);
    await tester.ensureVisible(questTitle);
    await tester.pumpAndSettle();
    await tester.tap(questTitle);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit quest'));
    await tester.pumpAndSettle();
    expectInsetFor('EDIT QUEST');
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard quest details wrap long titles on narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const title =
        'Prepare the complete presentation and rehearse the final project demo';
    final progressionRepository = _FakeProgressionRepository()
      ..quests = const [
        ProgressionQuest(
          id: 'quest-1',
          title: title,
          description: 'Prepare and present the finished project.',
          type: 'SIDE',
          difficulty: 'HARD',
          primarySkillId: null,
          characterXpReward: 20,
          completed: false,
        ),
      ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: DashboardScreen(
          repository: _FakeDashboardRepository(),
          accessToken: 'access-token',
          onCharacterRequired: () {},
          progressionRepository: progressionRepository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(title).first);
    await tester.pumpAndSettle();

    expect(find.text('QUEST DETAILS'), findsOneWidget);
    expect(find.text(title), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('quest goal completion shows the earned XP notification', (
    tester,
  ) async {
    final dashboardRepository = _FakeDashboardRepository();
    final progressionRepository = _GoalCompletionProgressionRepository(
      dashboardRepository,
    );
    progressionRepository.goals = const [
      ProgressionGoal(
        id: 'goal-1',
        title: 'Finish portfolio',
        description: '',
        primarySkillId: '',
        milestoneIds: ['milestone-1'],
        completed: false,
        status: 'ACTIVE',
      ),
    ];
    progressionRepository.milestones = const [
      ProgressionMilestone(
        id: 'milestone-1',
        title: 'Portfolio ready',
        description: '',
        questIds: [],
        completed: true,
      ),
    ];
    var dashboardRefreshed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: GoalsScreen(
          repository: progressionRepository,
          dashboardRepository: dashboardRepository,
          accessToken: 'access-token',
          isActive: true,
          onDataChanged: () => dashboardRefreshed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish portfolio'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('ACTIVE GOALS'), findsOneWidget);

    await tester.tap(find.text('Finish portfolio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete goal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.textContaining('GOAL COMPLETED\n\nFinish portfolio\n+25 XP'),
      findsOneWidget,
    );
    expect(dashboardRefreshed, isFalse);

    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();

    expect(find.text('COMPLETED GOALS'), findsOneWidget);
    expect(find.text('Complete goal'), findsNothing);
    expect(dashboardRefreshed, isTrue);
  });

  testWidgets('quest completion from a goal shows the earned XP notification', (
    tester,
  ) async {
    final dashboardRepository = _FakeDashboardRepository();
    final progressionRepository = _GoalCompletionProgressionRepository(
      dashboardRepository,
    );
    progressionRepository.goals = const [
      ProgressionGoal(
        id: 'goal-1',
        title: 'Finish portfolio',
        description: '',
        primarySkillId: '',
        milestoneIds: [],
        completed: false,
        status: 'ACTIVE',
      ),
    ];
    progressionRepository.quests = const [
      ProgressionQuest(
        id: 'quest-1',
        title: 'Prepare demo',
        description: 'Create a working demo.',
        type: 'MAIN',
        difficulty: 'EASY',
        primarySkillId: null,
        characterXpReward: 15,
        goalId: 'goal-1',
        completed: false,
      ),
    ];
    var dashboardRefreshed = false;

    await tester.tap(find.text('Prepare demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete quest'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.textContaining('QUEST COMPLETED\n\nPrepare demo\n+15 XP'),
      findsOneWidget,
    );
    expect(dashboardRefreshed, isFalse);

    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();

    expect(dashboardRefreshed, isTrue);
  });

  testWidgets('quest screen shows milestone and quest unlock notifications', (
    tester,
  ) async {
    final dashboardRepository = _FakeDashboardRepository();
    final progressionRepository = _GoalCompletionProgressionRepository(
      dashboardRepository,
    );
    progressionRepository.goals = const [
      ProgressionGoal(
        id: 'goal-1',
        title: 'Finish portfolio',
        description: '',
        primarySkillId: '',
        milestoneIds: [],
        completed: false,
        status: 'ACTIVE',
      ),
    ];

    await tester.tap(find.text('Add milestone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ship first release');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.textContaining('MILESTONE UNLOCKED\n\nShip first release'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add quest'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Build the demo');
    await tester.enterText(find.byType(TextField).at(1), 'Show the workflow.');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.textContaining('QUEST UNLOCKED\n\nBuild the demo'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();
  });
}

class _FakeAuthRepository implements AuthRepository {
  @override
  String? get accessToken => 'access-token';

  @override
  Future<AuthUser?> restoreSession() async => null;

  @override
  Future<AuthUser> login(String email, String password) async {
    return AuthUser(id: 'test-user', email: email, hasCharacter: true);
  }

  @override
  Future<AuthUser> register(String email, String password) async {
    return AuthUser(id: 'test-user', email: email);
  }

  @override
  Future<void> logout() async {}
}

class _UnavailableThenAvailableAuthRepository extends _FakeAuthRepository {
  int restoreAttempts = 0;

  @override
  Future<AuthUser?> restoreSession() async {
    restoreAttempts++;
    if (restoreAttempts == 1) {
      throw const ApiException('Unable to reach the server.');
    }
    return null;
  }
}

class _PendingRestoreAuthRepository extends _FakeAuthRepository {
  final Completer<AuthUser?> _restoreCompleter = Completer<AuthUser?>();

  @override
  Future<AuthUser?> restoreSession() => _restoreCompleter.future;

  void completeRestore() => _restoreCompleter.complete(null);
}

class _FakeCharacterRepository implements CharacterRepository {
  String? createdName;
  String? createdAvatarId;
  String? createdSkillId;

  @override
  Future<CharacterOptions> getOptions(String accessToken) async {
    return const CharacterOptions(
      avatars: [
        CharacterAvatar(
          id: 'avatar-01',
          name: 'Avatar 1',
          imagePath: 'avatars/Avatar 1.png',
        ),
      ],
      startingSkills: [
        StartingSkill(
          id: 'programming',
          name: 'Programming',
          description: 'Build software.',
        ),
        StartingSkill(
          id: 'focus',
          name: 'Focus',
          description: 'Train attention.',
        ),
      ],
      initialProgression: InitialProgression(
        level: 1,
        xp: 0,
        skillUnlockTokens: 0,
        skillLevel: 1,
        skillXp: 0,
      ),
    );
  }

  @override
  Future<void> createCharacter({
    required String accessToken,
    required String name,
    required String avatarId,
    required String startingSkillId,
  }) async {
    createdName = name;
    createdAvatarId = avatarId;
    createdSkillId = startingSkillId;
  }
}

class _FakeDashboardRepository implements DashboardRepository {
  int totalXp = 0;

  @override
  Future<DashboardData> load(String accessToken) async {
    return DashboardData(
      character: DashboardCharacter(
        id: 'character-id',
        name: 'Hunter',
        avatarId: 'avatar-01',
        avatarImagePath: 'avatars/Avatar 1.png',
        title: 'Shadow Initiate',
        level: 1,
        totalXp: totalXp,
        currentLevelXp: 0,
        xpToNextLevel: 100,
        skillUnlockTokens: 0,
        stats: const DashboardStats(),
      ),
      statistics: DashboardStatistics(
        completedQuestCount: 0,
        activeQuestCount: 0,
        acquiredSkillCount: 1,
        achievementCount: 0,
        completedGoalCount: 0,
        completedMilestoneCount: 0,
      ),
      activeQuests: [],
      skills: [
        DashboardSkill(
          id: 'focus',
          name: 'Focus',
          level: 1,
          currentLevelXp: 0,
          xpToNextLevel: 100,
        ),
      ],
      progressionOverview: DashboardProgressionOverview(
        period: 'LAST_30_DAYS',
        characterXpEarned: null,
        questsCompleted: null,
        goalsCompleted: null,
        milestonesCompleted: null,
        xpTrend: [],
      ),
      recentActivity: [],
    );
  }
}

class _FakeProgressionRepository implements ProgressionRepository {
  List<ProgressionQuest> quests = const [];
  List<ProgressionGoal> goals = const [];
  List<ProgressionMilestone> milestones = const [];

  @override
  Future<List<ProgressionQuest>> loadQuests(String accessToken) async => quests;

  @override
  Future<ProgressionStructure> loadStructure(String accessToken) async =>
      ProgressionStructure(
        goals: goals,
        milestones: milestones,
        quests: quests,
      );

  @override
  Future<void> completeQuest(String accessToken, String questId) async {
    quests = quests
        .map(
          (quest) => quest.id == questId
              ? ProgressionQuest(
                  id: quest.id,
                  title: quest.title,
                  description: quest.description,
                  type: quest.type,
                  difficulty: quest.difficulty,
                  primarySkillId: quest.primarySkillId,
                  characterXpReward: quest.characterXpReward,
                  completed: true,
                )
              : quest,
        )
        .toList(growable: false);
  }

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
  Future<void> updateGoal(
    String accessToken, {
    required String goalId,
    required String title,
    required String description,
    String? primarySkillId,
    List<String> statContributions = const [],
  }) async {}

  @override
  Future<void> deleteGoal(String accessToken, String goalId) async {}

  @override
  Future<void> completeGoal(String accessToken, String goalId) async {}

  @override
  Future<void> completeMilestone(
    String accessToken,
    String goalId,
    String milestoneId,
  ) async {}

  @override
  Future<void> createMilestone(
    String accessToken, {
    required String goalId,
    required String title,
    required String description,
  }) async {}

  @override
  Future<void> updateMilestone(
    String accessToken, {
    required String goalId,
    required String milestoneId,
    required String title,
    required String description,
  }) async {}

  @override
  Future<void> deleteMilestone(
    String accessToken,
    String goalId,
    String milestoneId,
  ) async {}

  @override
  Future<void> createGoalQuest(
    String accessToken, {
    required String goalId,
    required String title,
    required String description,
    required String difficulty,
    String? milestoneId,
    List<String> statContributions = const [],
  }) async {}

  @override
  Future<void> updateGoalQuest(
    String accessToken, {
    required String goalId,
    required String questId,
    required String title,
    required String description,
    required String difficulty,
    String? milestoneId,
    List<String> statContributions = const [],
  }) async {}

  @override
  Future<void> deleteGoalQuest(
    String accessToken,
    String goalId,
    String questId,
  ) async {}

  @override
  Future<void> createSideQuest(
    String accessToken, {
    required String title,
    required String description,
    required String difficulty,
    String? primarySkillId,
    String? skillName,
    List<String> statContributions = const [],
  }) async {}

  @override
  Future<List<LibrarySkill>> loadSkillLibrary(
    String accessToken,
  ) async => const [
    LibrarySkill(id: 'focus', name: 'Focus', description: 'Train attention.'),
    LibrarySkill(
      id: 'fitness',
      name: 'Fitness',
      description: 'Build physical health.',
    ),
  ];

  @override
  Future<String> acquireSkill(
    String accessToken, {
    String? skillId,
    String? name,
    String? description,
    String? category,
  }) async => skillId ?? 'custom-skill';
}

class _GoalCompletionProgressionRepository extends _FakeProgressionRepository {
  _GoalCompletionProgressionRepository(this.dashboardRepository);

  final _FakeDashboardRepository dashboardRepository;

  @override
  Future<void> completeQuest(String accessToken, String questId) async {
    dashboardRepository.totalXp += 15;
    await super.completeQuest(accessToken, questId);
  }

  @override
  Future<void> completeGoal(String accessToken, String goalId) async {
    dashboardRepository.totalXp += 25;
    goals = goals
        .map(
          (goal) => goal.id == goalId
              ? ProgressionGoal(
                  id: goal.id,
                  title: goal.title,
                  description: goal.description,
                  primarySkillId: goal.primarySkillId,
                  statContributions: goal.statContributions,
                  milestoneIds: goal.milestoneIds,
                  completed: true,
                  status: 'COMPLETED',
                )
              : goal,
        )
        .toList(growable: false);
  }
}
