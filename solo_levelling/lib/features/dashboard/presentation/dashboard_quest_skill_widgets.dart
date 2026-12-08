part of 'dashboard_screen.dart';

class _GoalQuestSections extends StatelessWidget {
  const _GoalQuestSections({
    required this.quests,
    required this.goals,
    required this.milestones,
    required this.skills,
    required this.onQuestComplete,
  });

  final List<ProgressionQuest> quests;
  final List<ProgressionGoal> goals;
  final List<ProgressionMilestone> milestones;
  final List<DashboardSkill> skills;
  final Future<void> Function(String questId) onQuestComplete;

  @override
  Widget build(BuildContext context) {
    final sortedGoals = sortProgressionItems(
      items: goals.where((goal) => !goal.completed).toList(growable: false),
      order: ProgressionSortOrder.oldestFirst,
      titleOf: (goal) => goal.title,
      createdAtOf: (goal) => goal.createdAt,
    );
    final milestonesById = {
      for (final milestone in milestones) milestone.id: milestone,
    };
    final questsById = {for (final quest in quests) quest.id: quest};
    String? skillName(ProgressionQuest quest) => skills
        .where((skill) => skill.id == quest.primarySkillId)
        .firstOrNull
        ?.name;

    final goalSections =
        <
          ({
            ProgressionGoal goal,
            ProgressionMilestone milestone,
            List<ProgressionQuest> quests,
          })
        >[];
    for (final goal in sortedGoals) {
      for (final milestoneId in goal.milestoneIds) {
        final milestone = milestonesById[milestoneId];
        if (milestone == null) continue;

        // The API appends quest IDs, so this keeps oldest quests first.
        final activeQuests = milestone.questIds
            .map((questId) => questsById[questId])
            .whereType<ProgressionQuest>()
            .where((quest) => !quest.completed)
            .toList(growable: false);
        if (activeQuests.isEmpty) continue;

        goalSections.add((
          goal: goal,
          milestone: milestone,
          quests: activeQuests.take(3).toList(growable: false),
        ));
        break;
      }
    }

    Widget goalSection(
      ProgressionGoal goal,
      ProgressionMilestone milestone,
      List<ProgressionQuest> activeQuests,
    ) {
      return _DashboardSection(
        key: ValueKey<String>('goal-quests-${goal.id}'),
        title: goal.title,
        trailing: '',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              milestone.title,
              style: const TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            for (final quest in activeQuests) ...[
              _QuestCard(
                quest: quest,
                reward: quest.characterXpReward,
                skillName: skillName(quest),
                onQuestComplete: onQuestComplete,
                showActions: false,
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => HolographicDialog(
                    title: 'Quest details',
                    insetPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 24,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                    child: _QuestCard(
                      quest: quest,
                      reward: quest.characterXpReward,
                      skillName: skillName(quest),
                      onQuestComplete: (questId) async {
                        Navigator.pop(context);
                        await onQuestComplete(questId);
                      },
                    ),
                  ),
                ),
              ),
              if (quest != activeQuests.last) const SizedBox(height: 10),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < goalSections.length; index++) ...[
          goalSection(
            goalSections[index].goal,
            goalSections[index].milestone,
            goalSections[index].quests,
          ),
          if (index != goalSections.length - 1) const SizedBox(height: 22),
        ],
      ],
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.quest,
    required this.reward,
    required this.skillName,
    required this.onQuestComplete,
    this.showActions = true,
    this.onTap,
  });

  final ProgressionQuest quest;
  final int reward;
  final String? skillName;
  final Future<void> Function(String questId) onQuestComplete;
  final bool showActions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.45),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xAA12345A), Color(0x66050B18)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryGlow),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGlow.withValues(alpha: .16),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              if (quest.completed) const _CompletedQuestBadge(),
              Text(
                quest.title,
                softWrap: true,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontSize: 14),
              ),
            ],
          ),
          if (onTap == null) ...[
            const SizedBox(height: 3),
            Text(
              quest.description.isEmpty ? 'No description.' : quest.description,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 3),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _RewardLabel(icon: Icons.bolt, text: '+$reward XP'),
              if (skillName != null)
                _RewardLabel(icon: Icons.auto_awesome, text: skillName!),
              Text(
                quest.difficulty,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          if (showActions && !quest.completed) ...[
            const SizedBox(height: 10),
            SlideToComplete(onComplete: () => onQuestComplete(quest.id)),
          ],
        ],
      ),
    );
    return onTap == null
        ? card
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: card,
          );
  }
}

class _CompletedQuestBadge extends StatelessWidget {
  const _CompletedQuestBadge();

  @override
  Widget build(BuildContext context) => const Tooltip(
    message: 'Completed',
    child: Icon(
      Icons.check_circle,
      color: AppColors.accent,
      size: 16,
      semanticLabel: 'Completed',
    ),
  );
}
