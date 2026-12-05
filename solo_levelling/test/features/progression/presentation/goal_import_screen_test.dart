import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/app/theme/app_theme.dart';
import 'package:solo_levelling/features/progression/domain/progression_data.dart';
import 'package:solo_levelling/features/progression/domain/progression_repository.dart';
import 'package:solo_levelling/features/progression/presentation/goal_import_screen.dart';

void main() {
  testWidgets('imports pasted JSON through goal creation API', (tester) async {
    final repository = _RecordingProgressionRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: repository,
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Imported Goal","skillName":"Focus",'
      '"statContributions":["discipline"],"milestones":[{"title":"First milestone",'
      '"quests":[{"title":"First quest","difficulty":"NORMAL"}]}]}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.createdTitles, ['Imported Goal']);
    expect(repository.createdMilestones, hasLength(1));
    expect(repository.createdMilestones.single['title'], 'First milestone');
    final quests =
        repository.createdMilestones.single['quests'] as List<Object?>;
    expect(quests, hasLength(1));
    expect((quests.single as Map<String, Object?>)['title'], 'First quest');
    expect(find.text('NOTIFICATION'), findsOneWidget);
    expect(
      find.text('GOAL ADDED\n\nImported Goal\n\n1 MILESTONE\n1 QUEST'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();
  });

  testWidgets('system notification reports zero milestones and quests', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: _RecordingProgressionRepository(),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('goal-import-json')),
      '{"goals":[{"title":"Simple Goal","skillName":"Focus"}]}',
    );
    await tester.tap(find.byKey(const ValueKey('goal-import-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('GOAL ADDED\n\nSimple Goal\n\n0 MILESTONES\n0 QUESTS'),
      findsOneWidget,
    );
    await tester.tap(find.text('ACKNOWLEDGE'));
    await tester.pumpAndSettle();
  });

  testWidgets('instructions dialog shows the bundled sample', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GoalImportScreen(
          repository: _RecordingProgressionRepository(),
          accessToken: 'access-token',
        ),
      ),
    );

    await tester.tap(find.text('Instructions'));
    await tester.pumpAndSettle();

    expect(find.text('IMPORT INSTRUCTIONS'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('goal-import-instructions')),
      findsOneWidget,
    );
    final sample = tester.widget<SelectableText>(
      find.byKey(const ValueKey('goal-import-sample')),
    );
    expect(sample.data, contains('Build a Consistent Fitness Routine'));

    await tester.tap(find.text('Use sample'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('goal-import-json')))
          .controller!
          .text,
      contains('"Build a Consistent Fitness Routine"'),
    );
  });
}

class _RecordingProgressionRepository implements ProgressionRepository {
  final List<String> createdTitles = [];
  final List<Map<String, Object?>> createdMilestones = [];

  @override
  Future<ProgressionStructure> loadStructure(String accessToken) async =>
      const ProgressionStructure(goals: [], milestones: [], quests: []);

  @override
  Future<void> createGoal(
    String accessToken, {
    required String title,
    required String description,
    String? primarySkillId,
    String? skillName,
    List<String> statContributions = const [],
    List<Map<String, Object?>> milestones = const [],
  }) async {
    createdTitles.add(title);
    createdMilestones.addAll(milestones);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
