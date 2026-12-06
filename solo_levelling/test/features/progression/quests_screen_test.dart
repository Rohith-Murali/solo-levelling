import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/presentation/quests_screen.dart';

void main() {
  testWidgets('quest details fit narrow screens without horizontal overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const questTitle = 'Prepare the final project demo';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: QuestsScreen(
          goal: const ProgressionGoal(
            id: 'goal-1',
            title: 'Goal',
            description: '',
            primarySkillId: '',
            milestoneIds: [],
            completed: false,
            status: 'ACTIVE',
          ),
          milestones: const [],
          quests: const [
            ProgressionQuest(
              id: 'quest-1',
              title: questTitle,
              description: 'Prepare and present the finished project.',
              type: 'MAIN',
              difficulty: 'HARD',
              primarySkillId: null,
              characterXpReward: 20,
              completed: false,
            ),
          ],
          onEditMilestone: (_) {},
          onDeleteMilestone: (_) {},
          onAddMilestone: () {},
          onAddQuest: () {},
          onEditQuest: (_) {},
          onDeleteQuest: (_) {},
          onCompleteQuest: (_) async {},
          onCompleteMilestone: (_) async {},
          onCompleteGoal: () async {},
          onRefresh: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(questTitle));
    await tester.pumpAndSettle();

    expect(find.text('QUEST DETAILS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
