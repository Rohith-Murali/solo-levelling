part of 'dashboard_screen.dart';

class DashboardProgressionOverviewSection extends StatelessWidget {
  const DashboardProgressionOverviewSection({
    required this.statistics,
    required this.overview,
    super.key,
  });

  final DashboardStatistics statistics;
  final DashboardProgressionOverview overview;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      ('QUESTS DONE', '${statistics.completedQuestCount}', Icons.task_alt),
      ('GOALS DONE', '${statistics.completedGoalCount}', Icons.flag_outlined),
      (
        'MILESTONES',
        '${statistics.completedMilestoneCount}',
        Icons.emoji_events_outlined,
      ),
      ('ACHIEVEMENTS', '${statistics.achievementCount}', Icons.stars_outlined),
    ];

    return _DashboardSection(
      title: 'PROGRESSION OVERVIEW',
      trailing: '30 DAYS',
      child: Column(
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: metrics.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.2,
            ),
            itemBuilder: (context, index) {
              final metric = metrics[index];
              return _StatisticCard(
                label: metric.$1,
                value: metric.$2,
                icon: metric.$3,
              );
            },
          ),
          const SizedBox(height: 12),
          if (overview.xpTrend.isEmpty)
            const _EmptySectionMessage(
              icon: Icons.show_chart,
              title: 'No progression history available yet.',
              detail: 'XP trends will appear after progression events are recorded.',
            )
          else
            _XpTrendChart(points: overview.xpTrend),
        ],
      ),
    );
  }
}

class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalProgressSection extends StatelessWidget {
  const _GoalProgressSection({
    required this.goals,
    required this.milestones,
    required this.quests,
  });

  final List<ProgressionGoal> goals;
  final List<ProgressionMilestone> milestones;
  final List<ProgressionQuest> quests;

  @override
  Widget build(BuildContext context) {
    final activeGoals = goals.where((goal) => !goal.completed).toList();
    final completedGoals = goals.where((goal) => goal.completed).toList();

    Widget goalCard(ProgressionGoal goal) => _GoalProgressCard(
      goal: goal,
      progress: ProgressionGoalProgress.forGoal(
        goal: goal,
        milestones: milestones,
        quests: quests,
      ),
      onTap: () => _showGoalMilestones(context, goal, milestones, quests),
    );

    return _DashboardSection(
      title: 'GOAL PROGRESS',
      trailing: '${goals.length} GOALS',
      child: goals.isEmpty
          ? const _EmptySectionMessage(
              icon: Icons.flag_outlined,
              title: 'No goals available.',
              detail: 'Create a goal to track its milestones and quests.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (activeGoals.isNotEmpty) ...[
                  const _GoalGroupLabel('ACTIVE GOALS'),
                  for (var index = 0; index < activeGoals.length; index++) ...[
                    goalCard(activeGoals[index]),
                    if (index != activeGoals.length - 1)
                      const SizedBox(height: 10),
                  ],
                ],
                if (completedGoals.isNotEmpty) ...[
                  if (activeGoals.isNotEmpty) const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          initiallyExpanded: false,
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            10,
                            0,
                            10,
                            10,
                          ),
                          collapsedIconColor: AppColors.accent,
                          iconColor: AppColors.accent,
                          title: Row(
                            children: [
                              const Text(
                                'COMPLETED GOALS',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '(${completedGoals.length})',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          children: [
                            for (
                              var index = 0;
                              index < completedGoals.length;
                              index++
                            ) ...[
                              goalCard(completedGoals[index]),
                              if (index != completedGoals.length - 1)
                                const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _GoalProgressCard extends StatelessWidget {
  const _GoalProgressCard({
    required this.goal,
    required this.progress,
    required this.onTap,
  });

  final ProgressionGoal goal;
  final ProgressionGoalProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      key: ValueKey<String>('goal-progress-${goal.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xAA12345A), Color(0x66050B18)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primaryGlow),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGlow.withValues(alpha: .14),
              blurRadius: 14,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.flag_outlined,
                  color: AppColors.accent,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    goal.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${progress.percentage}%',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (goal.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                goal.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.fraction,
                minHeight: 6,
                backgroundColor: AppColors.background,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  '${progress.completedMilestones}/${progress.totalMilestones} MILESTONES',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${progress.completedQuests}/${progress.totalQuests} QUESTS',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (goal.completed)
                  const Text(
                    'COMPLETED',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _GoalGroupLabel extends StatelessWidget {
  const _GoalGroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.accent,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    ),
  );
}

void _showGoalMilestones(
  BuildContext context,
  ProgressionGoal goal,
  List<ProgressionMilestone> milestones,
  List<ProgressionQuest> quests,
) {
  final milestonesById = {
    for (final milestone in milestones) milestone.id: milestone,
  };
  final goalMilestones = goal.milestoneIds
      .map((id) => milestonesById[id])
      .whereType<ProgressionMilestone>();

  showDialog<void>(
    context: context,
    builder: (dialogContext) => HolographicDialog(
      title: goal.title,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (goal.description.isNotEmpty) ...[
            Text(
              goal.description,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
          ],
          const Text(
            'MILESTONES',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          if (goalMilestones.isEmpty)
            const Text(
              'No milestones have been added to this goal.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            for (final milestone in goalMilestones)
              _buildMilestoneCard(milestone, quests),
        ],
      ),
    ),
  );
}

Widget _buildMilestoneCard(
  ProgressionMilestone milestone,
  List<ProgressionQuest> quests,
) {
  final milestoneQuests = quests
      .where(
        (quest) =>
            quest.milestoneId == milestone.id ||
            milestone.questIds.contains(quest.id),
      )
      .toList(growable: false);

  return _GoalMilestoneStatusCard(
    milestone: milestone,
    completedQuestCount: milestoneQuests
        .where((quest) => quest.completed)
        .length,
    totalQuestCount: milestoneQuests.length,
  );
}

class _GoalMilestoneStatusCard extends StatelessWidget {
  const _GoalMilestoneStatusCard({
    required this.milestone,
    required this.completedQuestCount,
    required this.totalQuestCount,
  });

  final ProgressionMilestone milestone;
  final int completedQuestCount;
  final int totalQuestCount;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.background.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                milestone.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              milestone.completed ? 'COMPLETED' : 'ACTIVE',
              style: TextStyle(
                color: milestone.completed
                    ? AppColors.accent
                    : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: .5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          '$completedQuestCount/$totalQuestCount QUESTS COMPLETED',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _XpTrendChart extends StatelessWidget {
  const _XpTrendChart({required this.points});

  final List<DashboardXpPoint> points;

  @override
  Widget build(BuildContext context) {
    final highest = points.fold<int>(
      0,
      (maximum, point) => point.xp > maximum ? point.xp : maximum,
    );
    return Container(
      height: 128,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in points)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: highest == 0
                              ? 0
                              : (point.xp / highest).clamp(0.08, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primaryGlow,
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.18,
                                  ),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      point.date.length >= 10
                          ? point.date.substring(5, 10)
                          : point.date,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardSection extends StatelessWidget {
  const _DashboardSection({
    required this.title,
    required this.trailing,
    required this.child,
    super.key,
  });

  final String title;
  final String trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _AnimatedSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                trailing,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: .88),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.surfaceElevated, AppColors.surface],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primaryGlow.withValues(alpha: .52),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryGlow.withValues(alpha: .11),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _EmptySectionMessage extends StatelessWidget {
  const _EmptySectionMessage({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Icon(icon, color: AppColors.textMuted, size: 24),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardLabel extends StatelessWidget {
  const _RewardLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.accent, size: 15),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _DashboardErrorState extends StatelessWidget {
  const _DashboardErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AuthPanel(
      child: Column(
        children: [
          const Icon(Icons.wifi_off, color: AppColors.textSecondary, size: 32),
          const SizedBox(height: 12),
          const Text(
            'STATUS UNAVAILABLE',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
