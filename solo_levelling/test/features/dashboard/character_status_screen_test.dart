import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_data.dart';
import 'package:solo_levelling/features/dashboard/domain/dashboard_repository.dart';
import 'package:solo_levelling/features/dashboard/presentation/character_status_screen.dart';

void main() {
  testWidgets(
    'shows dashboard status and progression overview without acquired skills',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: CharacterStatusScreen(
              repository: _DashboardRepository(),
              accessToken: 'access-token',
              isActive: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PLAYER STATUS'), findsOneWidget);
      expect(find.text('NEXT LEVEL'), findsOneWidget);
      expect(find.text('PROGRESSION OVERVIEW'), findsOneWidget);
      expect(find.text('QUESTS DONE'), findsOneWidget);
      expect(find.text('ACQUIRED SKILLS'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('CHARACTER STATS'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CHARACTER STATS'), findsOneWidget);
    },
  );
}

class _DashboardRepository implements DashboardRepository {
  @override
  Future<DashboardData> load(String accessToken) async => const DashboardData(
    character: DashboardCharacter(
      id: 'character',
      name: 'Hunter',
      avatarId: 'default',
      avatarImagePath: null,
      title: 'Rookie',
      level: 2,
      totalXp: 120,
      currentLevelXp: 20,
      xpToNextLevel: 100,
      skillUnlockTokens: 1,
      stats: DashboardStats(),
    ),
    statistics: DashboardStatistics(
      completedQuestCount: 3,
      activeQuestCount: 2,
      acquiredSkillCount: 1,
      achievementCount: 0,
      completedGoalCount: 0,
      completedMilestoneCount: 1,
    ),
    activeQuests: [],
    skills: [],
    progressionOverview: DashboardProgressionOverview(
      period: '30D',
      characterXpEarned: 20,
      questsCompleted: 3,
      goalsCompleted: 0,
      milestonesCompleted: 1,
      xpTrend: [],
    ),
    recentActivity: [],
  );
}
