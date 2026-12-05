import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../../dashboard/domain/dashboard_repository.dart';
import '../../notifications/notification_service.dart';
import '../domain/goal_import_parser.dart';
import '../domain/progression_data.dart';
import '../domain/progression_repository.dart';

class GoalImportScreen extends StatefulWidget {
  const GoalImportScreen({
    required this.repository,
    required this.dashboardRepository,
    required this.accessToken,
    this.onImported,
    super.key,
  });

  final ProgressionRepository? repository;
  final DashboardRepository dashboardRepository;
  final String? accessToken;
  final VoidCallback? onImported;

  @override
  State<GoalImportScreen> createState() => _GoalImportScreenState();
}

class _GoalImportScreenState extends State<GoalImportScreen> {
  final _jsonController = TextEditingController();
  bool _isPickingFile = false;
  bool _isImporting = false;
  String? _selectedFileName;
  String? _errorMessage;

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _pickJsonFile() async {
    if (_isPickingFile || _isImporting) return;
    setState(() {
      _isPickingFile = true;
      _errorMessage = null;
    });

    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Select a goals JSON file',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (!mounted || file == null) return;
      if (!file.name.toLowerCase().endsWith('.json')) {
        throw const GoalImportFormatException(
          'Choose a file with the .json extension.',
        );
      }

      final size = await file.length();
      if (size == null) {
        throw const GoalImportFormatException(
          'The selected file size could not be read.',
        );
      }
      if (size > GoalImportParser.maximumInputBytes) {
        throw const GoalImportFormatException(
          'The import must be smaller than 1 MB.',
        );
      }

      final contents = utf8.decode(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _jsonController.text = contents;
        _selectedFileName = file.name;
      });
    } on GoalImportFormatException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'The selected file is not valid UTF-8: ${error.message}',
      );
    } catch (error, stackTrace) {
      AppLogger.unexpected('goal-import-file-picker', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _errorMessage = 'The selected file could not be opened. Try pasting its JSON instead.';
      });
    } finally {
      if (mounted) setState(() => _isPickingFile = false);
    }
  }

  Future<void> _showInstructions() async {
    String sample;
    try {
      sample = await rootBundle.loadString('assets/samples/sampleimport.json');
    } catch (error, stackTrace) {
      AppLogger.unexpected('goal-import-sample-load', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _errorMessage = 'The sample import file could not be loaded.';
      });
      return;
    }
    if (!mounted) return;

    final dialogHeight = (MediaQuery.sizeOf(context).height * .82)
        .clamp(200.0, 560.0)
        .toDouble();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: SizedBox(
          width: 680,
          height: dialogHeight,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'IMPORT INSTRUCTIONS',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close instructions',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    child: const Text(
                      '1. Paste JSON below or choose a .json file.\n'
                      '2. Use a top-level "goals" array. Each goal can include milestones, and each milestone can include quests.\n'
                      '3. Every goal needs a title and exactly one of skillName or primarySkillId. Every milestone and quest needs a title.\n'
                      '4. Optional statContributions use strength, intelligence, vitality, discipline, or perception. Quest difficulty can be EASY, NORMAL, MEDIUM, HARD, or EPIC.',
                      key: ValueKey('goal-import-instructions'),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        key: const ValueKey('goal-import-sample'),
                        sample,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontFamily: 'monospace',
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Close'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        _jsonController.text = sample;
                        setState(() {
                          _selectedFileName = null;
                          _errorMessage = null;
                        });
                        Navigator.pop(dialogContext);
                      },
                      icon: const Icon(Icons.playlist_add),
                      label: const Text('Use sample'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _importGoals() async {
    if (_isImporting) return;
    setState(() {
      _errorMessage = null;
    });

    final plan = _parseInput();
    if (plan == null) return;
    final repository = widget.repository;
    if (repository == null) {
      setState(() {
        _errorMessage = 'Goal import is unavailable in this session.';
      });
      return;
    }
    final token = widget.accessToken;
    if (token == null) {
      setState(() {
        _errorMessage = 'Your session expired. Please sign in again.';
      });
      return;
    }

    setState(() => _isImporting = true);
    var importedGoals = 0;
    try {
      final unlockedSkillIds = <String, String>{};
      final librarySkills = <String, LibrarySkill>{};
      var tokensRemaining = 0;
      if (plan.goals.any((goal) => goal.skillName != null)) {
        final dashboard = await widget.dashboardRepository.load(token);
        tokensRemaining = dashboard.character.skillUnlockTokens;
        for (final skill in dashboard.skills) {
          unlockedSkillIds[skill.name.trim().toLowerCase()] = skill.id;
        }
        for (final skill in await repository.loadSkillLibrary(token)) {
          librarySkills.putIfAbsent(
            skill.name.trim().toLowerCase(),
            () => skill,
          );
        }
      }

      Future<String?> resolveSkillId(GoalImportGoal goal) async {
        final skillName = goal.skillName;
        if (skillName == null) return goal.primarySkillId;
        final normalizedName = skillName.trim().toLowerCase();
        final unlockedId = unlockedSkillIds[normalizedName];
        if (unlockedId != null) return unlockedId;

        if (tokensRemaining < 1) {
          await NotificationService.showSkillUnlockUnavailable(
            context,
            skillName,
          );
          throw const ApiException(
            'A skill unlock token is required to continue this import.',
          );
        }

        final librarySkill = librarySkills[normalizedName];
        late final String skillId;
        if (librarySkill != null) {
          skillId = await repository.acquireSkill(
            token,
            skillId: librarySkill.id,
          );
        } else {
          final confirmed = await _confirmCreateSkill(skillName);
          if (!mounted || !confirmed) return null;
          skillId = await repository.acquireSkill(
            token,
            name: skillName,
            description: 'Created while importing a goal.',
            category: 'PERSONAL',
          );
        }

        tokensRemaining--;
        unlockedSkillIds[normalizedName] = skillId;
        if (!mounted) return null;
        await NotificationService.showSkillUnlocked(context, skillName);
        return skillId;
      }

      for (final goal in plan.goals) {
        final skillId = await resolveSkillId(goal);
        if (!mounted) return;
        if (skillId == null) {
          setState(() {
            _errorMessage = _partialImportMessage(
              importedGoals,
              plan.goals.length,
              'Import cancelled.',
            );
          });
          return;
        }
        await repository.createGoal(
          token,
          title: goal.title,
          description: goal.description,
          primarySkillId: skillId,
          statContributions: goal.statContributions,
          milestones: goal.toMilestonePayload(),
        );
        if (!mounted) return;
        importedGoals++;
        final questCount = goal.milestones.fold<int>(
          0,
          (total, milestone) => total + milestone.quests.length,
        );
        await NotificationService.showGoalImported(
          context,
          title: goal.title,
          milestoneCount: goal.milestones.length,
          questCount: questCount,
        );
        if (!mounted) return;
      }

      setState(() {
        _jsonController.clear();
        _selectedFileName = null;
      });
      widget.onImported?.call();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _partialImportMessage(
          importedGoals,
          plan.goals.length,
          error.message,
        );
      });
    } catch (error, stackTrace) {
      AppLogger.unexpected('goal-import-submit', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _errorMessage = _partialImportMessage(
          importedGoals,
          plan.goals.length,
          'An unexpected error occurred. Please try again.',
        );
      });
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<bool> _confirmCreateSkill(String skillName) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Create missing skill?'),
            content: Text(
              '"$skillName" is not in the skill library. Create it using '
              'one skill unlock token and continue importing?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel import'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Create skill'),
              ),
            ],
          ),
        ) ??
        false;
  }

  GoalImportPlan? _parseInput() {
    try {
      return GoalImportParser.parse(_jsonController.text);
    } on GoalImportFormatException catch (error) {
      setState(() => _errorMessage = error.message);
      return null;
    }
  }

  String _partialImportMessage(int imported, int total, String reason) {
    if (imported == 0) {
      return 'No goals were imported. $reason';
    }
    return 'Imported $imported of $total goals. Those goals are saved; '
        'the remaining goals were not imported. $reason';
  }

  @override
  Widget build(BuildContext context) {
    final repositoryAvailable = widget.repository != null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Import goals'),
        backgroundColor: AppColors.surface,
        shape: Border(
          bottom: BorderSide(color: AppColors.accent.withValues(alpha: .45)),
        ),
        actions: [
          TextButton.icon(
            onPressed: _isImporting ? null : _showInstructions,
            icon: const Icon(Icons.help_outline),
            label: const Text('Instructions'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.surface,
              AppColors.background,
              AppColors.background,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          children: [
            _HolographicPanel(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryGlow.withValues(alpha: .38),
                          AppColors.surfaceElevated,
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: .7),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryGlow.withValues(alpha: .24),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.cloud_upload_outlined,
                      color: AppColors.accent,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SYSTEM DATA UPLINK',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'GOALS IMPORT',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .8,
                              ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Transmit goals with their milestones and quests.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _HolographicPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.data_object,
                        color: AppColors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text(
                          'JSON CONTENT',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .8,
                          ),
                        ),
                      ),
                      Text(
                        '1 MB MAX',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                          letterSpacing: .8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('goal-import-json'),
                    controller: _jsonController,
                    minLines: 10,
                    maxLines: 16,
                    maxLength: GoalImportParser.maximumInputBytes,
                    keyboardType: TextInputType.multiline,
                    textAlignVertical: TextAlignVertical.top,
                    onChanged: (_) {
                      if (_selectedFileName != null) {
                        setState(() => _selectedFileName = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Paste JSON with a top-level "goals" array…',
                      hintStyle: const TextStyle(color: AppColors.textMuted),
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: AppColors.background.withValues(alpha: .72),
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.accent,
                          width: 1.4,
                        ),
                      ),
                      counterStyle: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  if (_selectedFileName != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.accent,
                          size: 16,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'FILE READY  $_selectedFileName',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isPickingFile || _isImporting
                            ? null
                            : _pickJsonFile,
                        icon: _isPickingFile
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.upload_file),
                        label: Text(
                          _isPickingFile ? 'Opening file…' : 'Choose JSON file',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.accent,
                          side: BorderSide(
                            color: AppColors.accent.withValues(alpha: .55),
                          ),
                          minimumSize: const Size(0, 50),
                        ),
                      ),
                      ElevatedButton.icon(
                        key: const ValueKey('goal-import-submit'),
                        onPressed: _isImporting || !repositoryAvailable
                            ? null
                            : _importGoals,
                        icon: _isImporting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.bolt),
                        label: Text(
                          _isImporting ? 'Transmitting…' : 'Import goals',
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 50),
                          elevation: 3,
                          shadowColor: AppColors.primaryGlow.withValues(
                            alpha: .35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_isImporting) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(
                      minHeight: 2,
                      color: AppColors.accent,
                      backgroundColor: AppColors.background,
                    ),
                  ],
                  if (!repositoryAvailable) ...[
                    const SizedBox(height: 10),
                    const _ImportMessage(
                      message: 'Goal import is unavailable in this session.',
                      isError: true,
                    ),
                  ],
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 10),
                    _ImportMessage(message: _errorMessage!, isError: true),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.textMuted,
                  size: 17,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Goals imported from this file are created as active goals.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HolographicPanel extends StatelessWidget {
  const _HolographicPanel({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.surfaceElevated.withValues(alpha: .88),
          AppColors.surface,
          AppColors.background.withValues(alpha: .96),
        ],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.accent.withValues(alpha: .48)),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryGlow.withValues(alpha: .12),
          blurRadius: 22,
          spreadRadius: 1,
        ),
      ],
    ),
    child: child,
  );
}

class _ImportMessage extends StatelessWidget {
  const _ImportMessage({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: isError ? Colors.redAccent : AppColors.accent),
    ),
    child: Text(
      message,
      style: TextStyle(color: isError ? Colors.redAccent : AppColors.accent),
    ),
  );
}
