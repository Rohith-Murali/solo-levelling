part of 'dashboard_screen.dart';

class _ActiveQuestsSection extends StatelessWidget {
  const _ActiveQuestsSection({
    required this.quests,
    required this.goals,
    required this.skills,
    required this.onQuestComplete,
  });

  final List<ProgressionQuest> quests;
  final List<ProgressionGoal> goals;
  final List<DashboardSkill> skills;
  final Future<void> Function(String questId) onQuestComplete;

  @override
  Widget build(BuildContext context) {
    final activeQuests = quests
        .where((quest) => !quest.completed)
        .toList(growable: false);
    final goalSections = <({String title, List<ProgressionQuest> quests})>[
      for (final goal in goals)
        if (activeQuests.any((quest) => quest.goalId == goal.id))
          (
            title: goal.title,
            quests: activeQuests
                .where((q) => q.goalId == goal.id)
                .take(2)
                .toList(growable: false),
          ),
    ];
    final unassigned = activeQuests
        .where((q) => q.goalId == null)
        .take(2)
        .toList(growable: false);
    String? skillName(ProgressionQuest quest) => skills
        .where((skill) => skill.id == quest.primarySkillId)
        .firstOrNull
        ?.name;
    Widget questColumn(String title, List<ProgressionQuest> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.accent,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const _EmptySectionMessage(
            icon: Icons.assignment_outlined,
            title: 'No quests detected.',
            detail: 'Create a quest to begin.',
          )
        else
          for (final quest in items) ...[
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
                    showActions: true,
                  ),
                ),
              ),
            ),
            if (quest != items.last) const SizedBox(height: 10),
          ],
      ],
    );
    return _DashboardSection(
      title: 'ACTIVE QUESTS',
      trailing: '${activeQuests.length} active',
      child: activeQuests.isEmpty
          ? Column(
              children: [
                const _EmptySectionMessage(
                  icon: Icons.assignment_outlined,
                  title: 'No active quests detected.',
                  detail: 'Create a goal or side quest to begin.',
                ),
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final sections =
                    [
                          ...goalSections,
                          if (unassigned.isNotEmpty)
                            (title: 'SIDE QUESTS', quests: unassigned),
                        ]
                        .map(
                          (section) =>
                              questColumn(section.title, section.quests),
                        )
                        .toList();
                if (sections.isEmpty) return questColumn('QUESTS', const []);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < sections.length; index++) ...[
                      sections[index],
                      if (index != sections.length - 1)
                        const SizedBox(height: 18),
                    ],
                  ],
                );
              },
            ),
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
    final type = quest.type == 'MAIN' ? 'MAIN QUEST' : 'SIDE QUEST';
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
          Row(
            children: [
              Text(
                type,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                quest.title,
                softWrap: true,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              Text(
                quest.completed ? 'COMPLETED' : 'ACTIVE',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _RewardLabel(icon: Icons.bolt, text: '+$reward XP'),
              if (skillName != null)
                _RewardLabel(icon: Icons.auto_awesome, text: skillName!),
            ],
          ),
          const SizedBox(height: 4),
          if (showActions && !quest.completed)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => onQuestComplete(quest.id),
                child: const Text('Complete quest'),
              ),
            ),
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
