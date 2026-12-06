import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solo_levelling/features/progression/domain/goal_import_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'parses the bundled sample and preserves inherited quest stats',
    () async {
      final sample = await rootBundle.loadString(
        'assets/samples/sampleimport.json',
      );

      final plan = GoalImportParser.parse(sample);

      expect(plan.goals, hasLength(1));
      expect(plan.milestoneCount, 2);
      expect(plan.questCount, 4);
      expect(plan.goals.first.statContributions, ['vitality', 'discipline']);
      final firstQuest =
          plan.goals.first.toMilestonePayload().first['quests']
              as List<Map<String, Object?>>;
      expect(firstQuest.first.containsKey('statContributions'), isFalse);
    },
  );

  test('rejects goal objects without exactly one associated skill', () {
    expect(
      () => GoalImportParser.parse(
        '{"goals":[{"title":"Goal","milestones":[]}]}',
      ),
      throwsA(isA<GoalImportFormatException>()),
    );
    expect(
      () => GoalImportParser.parse(
        '{"goals":[{"title":"Goal","skillName":"Skill",'
        '"primarySkillId":"skill-id"}]}',
      ),
      throwsA(isA<GoalImportFormatException>()),
    );
  });

  test('rejects unsupported fields and invalid quest difficulty', () {
    expect(
      () => GoalImportParser.parse(
        '{"goals":[{"title":"Goal","skillName":"Skill","unexpected":true}]}',
      ),
      throwsA(isA<GoalImportFormatException>()),
    );
    expect(
      () => GoalImportParser.parse(
        '{"goals":[{"title":"Goal","skillName":"Skill","milestones":['
        '{"title":"Milestone","quests":[{"title":"Quest","difficulty":"EXTREME"}]}'
        ']}]}',
      ),
      throwsA(isA<GoalImportFormatException>()),
    );
  });
}
