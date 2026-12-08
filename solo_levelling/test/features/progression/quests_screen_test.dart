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
    expect(find.text('ACTIVE'), findsNothing);
    expect(
      tester.getTopLeft(find.text('FILTER')).dy,
      tester.getTopLeft(find.text('SORT MILESTONES')).dy,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('milestone-sort-order')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Newest first'), findsOneWidget);
    await tester.tap(find.text('Oldest first').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text(questTitle));
    await tester.pumpAndSettle();

    expect(find.text('QUEST DETAILS'), findsOneWidget);
    final popupSurface = find.descendant(
      of: find.byType(Dialog),
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.constraints?.maxWidth == 620,
      ),
    );
    final popupWidth = tester.getSize(popupSurface).width;
    expect(popupWidth, greaterThan(288));
    expect(popupWidth, lessThan(320));
    final editButton = find.byTooltip('Edit quest');
    final deleteButton = find.byTooltip('Delete quest');
    final closeButton = find.text('Close');
    expect(
      tester.getCenter(editButton).dx,
      lessThan(tester.getCenter(deleteButton).dx),
    );
    expect(
      tester.getCenter(deleteButton).dx,
      lessThan(tester.getCenter(closeButton).dx),
    );
    expect(
      (tester.getCenter(deleteButton).dy - tester.getCenter(closeButton).dy)
          .abs(),
      lessThan(8),
    );
    expect(
      find.byKey(const ValueKey<String>('slide-to-complete-slider')),
      findsOneWidget,
    );
    expect(
      tester
          .getCenter(
            find.byKey(const ValueKey<String>('slide-to-complete-slider')),
          )
          .dy,
      lessThan(tester.getCenter(deleteButton).dy),
    );
    expect(find.text('Complete quest'), findsNothing);
    expect(find.text('ACTIVE'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'shows a completion badge instead of a text label in quest details',
    (tester) async {
      const completedTitle = 'Clear all pending tasks';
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
                id: 'completed-quest',
                title: completedTitle,
                description: 'Finish all pending work.',
                type: 'SIDE',
                difficulty: 'NORMAL',
                primarySkillId: null,
                characterXpReward: 10,
                completed: true,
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

      await tester.tap(find.byType(DropdownButton<QuestFilter>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completed').last);
      await tester.pumpAndSettle();

      expect(find.text(completedTitle), findsOneWidget);
      expect(find.text('COMPLETED'), findsNothing);
      expect(find.byTooltip('Completed'), findsOneWidget);

      await tester.tap(find.text(completedTitle));
      await tester.pumpAndSettle();

      expect(find.text('QUEST DETAILS'), findsOneWidget);
      expect(find.text('COMPLETED'), findsNothing);
      expect(find.byTooltip('Completed'), findsNWidgets(2));
    },
  );

  testWidgets('shows slide controls for milestone and goal completion', (
    tester,
  ) async {
    const goal = ProgressionGoal(
      id: 'goal-1',
      title: 'Goal',
      description: '',
      primarySkillId: '',
      milestoneIds: ['milestone-1'],
      completed: false,
      status: 'ACTIVE',
    );
    const quest = ProgressionQuest(
      id: 'quest-1',
      title: 'Finished task',
      description: '',
      type: 'MAIN',
      difficulty: 'NORMAL',
      primarySkillId: null,
      characterXpReward: 10,
      goalId: 'goal-1',
      milestoneId: 'milestone-1',
      completed: true,
    );
    const milestone = ProgressionMilestone(
      id: 'milestone-1',
      title: 'Milestone',
      description: '',
      questIds: ['quest-1'],
      completed: false,
    );

    await tester.pumpWidget(
      _buildQuestsScreen(
        goal: goal,
        milestones: const [milestone],
        quests: const [quest],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Complete milestone'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('slide-to-complete-slider')),
      findsOneWidget,
    );
    expect(
      tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('slide-to-complete-slider')),
          )
          .dy,
      greaterThan(tester.getTopLeft(find.byTooltip('Delete milestone')).dy),
    );

    await tester.pumpWidget(
      _buildQuestsScreen(
        goal: goal,
        milestones: const [
          ProgressionMilestone(
            id: 'milestone-1',
            title: 'Milestone',
            description: '',
            questIds: ['quest-1'],
            completed: true,
          ),
        ],
        quests: const [quest],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Complete goal'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('slide-to-complete-slider')),
      findsOneWidget,
    );
  });
}

Widget _buildQuestsScreen({
  required ProgressionGoal goal,
  required List<ProgressionMilestone> milestones,
  required List<ProgressionQuest> quests,
}) => MaterialApp(
  theme: AppTheme.dark,
  home: QuestsScreen(
    goal: goal,
    milestones: milestones,
    quests: quests,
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
);
