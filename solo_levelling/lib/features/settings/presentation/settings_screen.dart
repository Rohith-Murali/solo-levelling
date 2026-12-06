import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_user.dart';
import '../../dashboard/domain/dashboard_data.dart';
import '../../dashboard/domain/dashboard_repository.dart';
import '../../progression/domain/progression_repository.dart';
import '../../progression/presentation/goal_import_screen.dart';
import '../../../shared/widgets/navigation/system_page_app_bar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.user,
    required this.repository,
    required this.accessToken,
    required this.onLogout,
    this.progressionRepository,
    this.onImportComplete,
    this.wrapWithSystemNavigation,
    super.key,
  });

  final AuthUser user;
  final DashboardRepository repository;
  final String? accessToken;
  final Future<void> Function() onLogout;
  final ProgressionRepository? progressionRepository;
  final VoidCallback? onImportComplete;
  final Widget Function(Widget child)? wrapWithSystemNavigation;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  DashboardData? _dashboard;
  String? _errorMessage;
  bool _isLoading = true;
  bool _isSigningOut = false;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await widget.onLogout();
      if (mounted) await Navigator.of(context).maybePop();
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  Future<void> _openGoalImport() {
    final importScreen = GoalImportScreen(
      repository: widget.progressionRepository,
      dashboardRepository: widget.repository,
      accessToken: widget.accessToken,
      onImported: widget.onImportComplete ?? _loadDashboard,
    );
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            widget.wrapWithSystemNavigation?.call(importScreen) ?? importScreen,
      ),
    );
  }

  Future<void> _loadDashboard() async {
    final token = widget.accessToken;
    if (token == null) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Your session expired. Please sign in again.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final dashboard = await widget.repository.load(token);
      if (!mounted) return;
      setState(() => _dashboard = dashboard);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (error, stackTrace) {
      AppLogger.unexpected('settings-dashboard-load', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Character data could not be loaded. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = _dashboard;
    final character = dashboard?.character;
    final characterProgress = character == null || character.xpToNextLevel <= 0
        ? 0.0
        : (character.currentLevelXp / character.xpToNextLevel)
              .clamp(0.0, 1.0)
              .toDouble();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const SystemPageAppBar(title: 'Settings'),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          children: [
            _ProfileCard(email: widget.user.email),
            if (_isLoading && dashboard == null) ...[
              const SizedBox(height: 16),
              const _SettingsStatus(
                message: 'Synchronizing character status…',
                showProgress: true,
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              _SettingsStatus(message: _errorMessage!, onRetry: _loadDashboard),
            ],
            if (character != null) ...[
              const SizedBox(height: 22),
              _SettingsHeading(title: 'CHARACTER STATUS'),
              const SizedBox(height: 10),
              _CharacterSummaryCard(
                character: character,
                progress: characterProgress,
              ),
              const SizedBox(height: 20),
              _SettingsHeading(title: 'CHARACTER STATS'),
              const SizedBox(height: 10),
              _CharacterStatsGrid(stats: character.stats),
              const SizedBox(height: 20),
              _SettingsHeading(title: 'ACQUIRED SKILLS'),
              const SizedBox(height: 10),
              if (dashboard!.skills.isEmpty)
                const Text(
                  'No acquired skills are available.',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else
                for (final skill in dashboard.skills) ...[
                  _SkillProgressCard(skill: skill),
                  if (skill != dashboard.skills.last) const SizedBox(height: 8),
                ],
            ],
            if (dashboard != null) ...[
              const SizedBox(height: 20),
              _SettingsHeading(title: 'PROGRESSION'),
              const SizedBox(height: 10),
              _ProgressionStatsGrid(statistics: dashboard.statistics),
            ],
            const SizedBox(height: 20),
            _SettingsHeading(title: 'DATA MANAGEMENT'),
            const SizedBox(height: 10),
            _ImportGoalsCard(onTap: _openGoalImport),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _isSigningOut ? null : _signOut,
              icon: _isSigningOut
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout),
              label: Text(_isSigningOut ? 'Signing out…' : 'Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImportGoalsCard extends StatelessWidget {
  const _ImportGoalsCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            Icon(Icons.file_upload_outlined, color: AppColors.accent),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Import goals',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Add goals, milestones, and quests from JSON.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    ),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: AppColors.surfaceElevated,
          child: Icon(Icons.alternate_email, color: AppColors.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PLAYER PROFILE',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 5),
              SelectableText(
                email,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SettingsHeading extends StatelessWidget {
  const _SettingsHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: AppColors.accent, letterSpacing: 1),
  );
}

class _CharacterSummaryCard extends StatelessWidget {
  const _CharacterSummaryCard({
    required this.character,
    required this.progress,
  });

  final DashboardCharacter character;
  final double progress;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.surfaceElevated, AppColors.surface],
      ),
      border: Border.all(color: AppColors.accent.withValues(alpha: .65)),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryGlow.withValues(alpha: .12),
          blurRadius: 22,
          spreadRadius: 1,
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _CharacterAvatar(path: character.avatarImagePath),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    character.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'LEVEL ${character.level}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        character.title,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: Text(
                'NEXT LEVEL',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Text(
              '${character.currentLevelXp} / ${character.xpToNextLevel} XP',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.background,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '${(character.xpToNextLevel - character.currentLevelXp).clamp(0, character.xpToNextLevel)} XP TO NEXT LEVEL',
          textAlign: TextAlign.right,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _CharacterMetric(
              label: 'LIFETIME XP',
              value: '${character.totalXp}',
            ),
            _CharacterMetric(
              label: 'SKILL TOKENS',
              value: '${character.skillUnlockTokens}',
            ),
          ],
        ),
      ],
    ),
  );
}

class _CharacterAvatar extends StatelessWidget {
  const _CharacterAvatar({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      width: 68,
      height: 68,
      child: path == null
          ? const ColoredBox(
              color: AppColors.surfaceElevated,
              child: Icon(Icons.person, color: AppColors.accent, size: 32),
            )
          : Image.asset(
              path!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AppColors.surfaceElevated,
                child: Icon(Icons.person, color: AppColors.accent, size: 32),
              ),
            ),
    ),
  );
}

class _CharacterMetric extends StatelessWidget {
  const _CharacterMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 112),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.background.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            letterSpacing: .6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.accent,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _CharacterStatsGrid extends StatelessWidget {
  const _CharacterStatsGrid({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final attributes = <(String, int)>[
      ('STRENGTH', stats.strength),
      ('INTELLIGENCE', stats.intelligence),
      ('VITALITY', stats.vitality),
      ('DISCIPLINE', stats.discipline),
      ('PERCEPTION', stats.perception),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, value) in attributes)
          _CharacterMetric(label: label, value: '$value'),
      ],
    );
  }
}

class _ProgressionStatsGrid extends StatelessWidget {
  const _ProgressionStatsGrid({required this.statistics});

  final DashboardStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final metrics = <(String, int)>[
      ('ACTIVE QUESTS', statistics.activeQuestCount),
      ('QUESTS CLEARED', statistics.completedQuestCount),
      ('COMPLETED GOALS', statistics.completedGoalCount),
      ('MILESTONES', statistics.completedMilestoneCount),
      ('SKILLS', statistics.acquiredSkillCount),
      ('ACHIEVEMENTS', statistics.achievementCount),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, value) in metrics)
          _CharacterMetric(label: label, value: '$value'),
      ],
    );
  }
}

class _SkillProgressCard extends StatelessWidget {
  const _SkillProgressCard({required this.skill});

  final DashboardSkill skill;

  @override
  Widget build(BuildContext context) {
    final progress = skill.xpToNextLevel <= 0
        ? 0.0
        : (skill.currentLevelXp / skill.xpToNextLevel)
              .clamp(0.0, 1.0)
              .toDouble();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(skill.name)),
              Text(
                'LV ${skill.level}',
                style: const TextStyle(color: AppColors.accent),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            color: AppColors.primaryGlow,
            backgroundColor: AppColors.background,
            minHeight: 4,
          ),
          const SizedBox(height: 5),
          Text(
            '${skill.currentLevelXp} / ${skill.xpToNextLevel} Skill XP',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsStatus extends StatelessWidget {
  const _SettingsStatus({
    required this.message,
    this.showProgress = false,
    this.onRetry,
  });

  final String message;
  final bool showProgress;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showProgress) ...[
          const LinearProgressIndicator(
            minHeight: 2,
            color: AppColors.accent,
            backgroundColor: AppColors.background,
          ),
          const SizedBox(height: 10),
        ],
        Text(message, style: const TextStyle(color: AppColors.textSecondary)),
        if (onRetry != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: onRetry, child: const Text('Retry')),
          ),
      ],
    ),
  );
}
