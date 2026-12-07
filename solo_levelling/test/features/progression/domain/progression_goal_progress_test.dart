import 'package:flutter_test/flutter_test.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';

void main() {
  const goal = ProgressionGoal(
    id: 'goal-1',
    title: 'Build a portfolio',
    description: '',
    primarySkillId: 'programming',
    milestoneIds: ['milestone-1', 'milestone-2'],
    completed: false,
    status: 'ACTIVE',
  );

  ProgressionMilestone milestone(String id, bool completed) =>
      ProgressionMilestone(
        id: id,
        title: id,
        description: '',
        questIds: const [],
        completed: completed,
      );

  ProgressionQuest quest(String id, {required bool completed}) =>
      ProgressionQuest(
        id: id,
        title: id,
        description: '',
        type: 'MAIN',
        difficulty: 'NORMAL',
        primarySkillId: null,
        characterXpReward: 0,
        goalId: goal.id,
        completed: completed,
      );

  test('combines completed milestones and quests for goal progress', () {
    final progress = ProgressionGoalProgress.forGoal(
      goal: goal,
      milestones: [
        milestone('milestone-1', true),
        milestone('milestone-2', false),
        milestone('other-goal-milestone', true),
      ],
      quests: [
        quest('quest-1', completed: true),
        quest('quest-2', completed: false),
        const ProgressionQuest(
          id: 'unassigned-quest',
          title: 'Unassigned',
          description: '',
          type: 'SIDE',
          difficulty: 'NORMAL',
          primarySkillId: null,
          characterXpReward: 0,
          completed: true,
        ),
      ],
    );

    expect(progress.completedMilestones, 1);
    expect(progress.totalMilestones, 2);
    expect(progress.completedQuests, 1);
    expect(progress.totalQuests, 2);
    expect(progress.percentage, 50);
  });

  test('recalculates when new milestones and quests are added', () {
    final initial = ProgressionGoalProgress.forGoal(
      goal: goal,
      milestones: [milestone('milestone-1', true)],
      quests: [quest('quest-1', completed: true)],
    );
    final updated = ProgressionGoalProgress.forGoal(
      goal: goal,
      milestones: [
        milestone('milestone-1', true),
        milestone('milestone-2', false),
      ],
      quests: [
        quest('quest-1', completed: true),
        quest('quest-2', completed: false),
      ],
    );

    expect(initial.percentage, 100);
    expect(updated.percentage, 50);
    expect(updated.totalItems, 4);
  });

  test('does not infer milestone completion from completed quests', () {
    final progress = ProgressionGoalProgress.forGoal(
      goal: goal,
      milestones: [milestone('milestone-1', false)],
      quests: [
        const ProgressionQuest(
          id: 'quest-1',
          title: 'Complete portfolio draft',
          description: '',
          type: 'MAIN',
          difficulty: 'NORMAL',
          primarySkillId: null,
          characterXpReward: 0,
          goalId: 'goal-1',
          milestoneId: 'milestone-1',
          completed: true,
        ),
      ],
    );

    expect(progress.completedMilestones, 0);
    expect(progress.completedQuests, 1);
    expect(progress.percentage, 50);
  });

  test('reports zero progress when a goal has no tracked items', () {
    final progress = ProgressionGoalProgress.forGoal(
      goal: goal,
      milestones: const [],
      quests: const [],
    );

    expect(progress.fraction, 0);
    expect(progress.percentage, 0);
  });
}
