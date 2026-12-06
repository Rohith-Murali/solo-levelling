import 'dart:convert';

class GoalImportFormatException implements Exception {
  const GoalImportFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GoalImportPlan {
  const GoalImportPlan({required this.goals});

  final List<GoalImportGoal> goals;

  int get milestoneCount =>
      goals.fold(0, (total, goal) => total + goal.milestones.length);

  int get questCount => goals.fold(
    0,
    (total, goal) =>
        total +
        goal.milestones.fold(
          0,
          (milestoneTotal, milestone) =>
              milestoneTotal + milestone.quests.length,
        ),
  );
}

class GoalImportGoal {
  const GoalImportGoal({
    required this.title,
    required this.description,
    required this.primarySkillId,
    required this.skillName,
    required this.statContributions,
    required this.milestones,
  });

  final String title;
  final String description;
  final String? primarySkillId;
  final String? skillName;
  final List<String> statContributions;
  final List<GoalImportMilestone> milestones;

  List<Map<String, Object?>> toMilestonePayload() =>
      milestones.map((milestone) => milestone.toPayload()).toList();
}

class GoalImportMilestone {
  const GoalImportMilestone({
    required this.title,
    required this.description,
    required this.quests,
  });

  final String title;
  final String? description;
  final List<GoalImportQuest> quests;

  Map<String, Object?> toPayload() => {
    'title': title,
    if (description != null) 'description': description,
    'quests': quests.map((quest) => quest.toPayload()).toList(),
  };
}

class GoalImportQuest {
  const GoalImportQuest({
    required this.title,
    required this.description,
    required this.difficulty,
    required this.requiredForCompletion,
    required this.statContributions,
  });

  final String title;
  final String? description;
  final String? difficulty;
  final bool? requiredForCompletion;
  final List<String>? statContributions;

  Map<String, Object?> toPayload() => {
    'title': title,
    if (description != null) 'description': description,
    if (difficulty != null) 'difficulty': difficulty,
    if (requiredForCompletion != null)
      'requiredForCompletion': requiredForCompletion,
    if (statContributions != null) 'statContributions': statContributions,
  };
}

abstract final class GoalImportParser {
  static const maximumInputBytes = 1024 * 1024;
  static const _goalKeys = {
    'title',
    'description',
    'primarySkillId',
    'skillName',
    'statContributions',
    'milestones',
  };
  static const _milestoneKeys = {'title', 'description', 'quests'};
  static const _questKeys = {
    'title',
    'description',
    'difficulty',
    'requiredForCompletion',
    'statContributions',
  };
  static const _validStats = {
    'strength',
    'intelligence',
    'vitality',
    'discipline',
    'perception',
  };
  static const _validDifficulties = {
    'EASY',
    'NORMAL',
    'MEDIUM',
    'HARD',
    'EPIC',
  };

  static GoalImportPlan parse(String source) {
    if (source.length > maximumInputBytes ||
        utf8.encode(source).length > maximumInputBytes) {
      throw const GoalImportFormatException(
        'The import must be smaller than 1 MB.',
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw GoalImportFormatException('Invalid JSON: ${error.message}');
    }

    final root = _readObject(decoded, r'$');
    _checkKeys(root, const {'goals'}, r'$');
    final goalsValue = root['goals'];
    if (goalsValue is! List || goalsValue.isEmpty) {
      throw const GoalImportFormatException(
        r'$.goals must be a non-empty array.',
      );
    }

    return GoalImportPlan(
      goals: List<GoalImportGoal>.generate(
        goalsValue.length,
        (index) => _readGoal(goalsValue[index], '\$.goals[$index]'),
        growable: false,
      ),
    );
  }

  static GoalImportGoal _readGoal(Object? value, String path) {
    final json = _readObject(value, path);
    _checkKeys(json, _goalKeys, path);
    final primarySkillId = _optionalString(
      json,
      'primarySkillId',
      path,
      maxLength: 64,
      mustNotBeEmpty: true,
    );
    final skillName = _optionalString(
      json,
      'skillName',
      path,
      maxLength: 80,
      mustNotBeEmpty: true,
    );
    if ((primarySkillId == null) == (skillName == null)) {
      throw GoalImportFormatException(
        '$path must include exactly one of primarySkillId or skillName.',
      );
    }

    return GoalImportGoal(
      title: _requiredString(json, 'title', path, maxLength: 120),
      description:
          _optionalString(json, 'description', path, maxLength: 1000) ?? '',
      primarySkillId: primarySkillId,
      skillName: skillName,
      statContributions:
          _readStats(json, 'statContributions', path) ?? const [],
      milestones: _readList(
        json,
        'milestones',
        path,
        maxLength: 20,
        readItem: _readMilestone,
      ),
    );
  }

  static GoalImportMilestone _readMilestone(Object? value, String path) {
    final json = _readObject(value, path);
    _checkKeys(json, _milestoneKeys, path);
    return GoalImportMilestone(
      title: _requiredString(json, 'title', path, maxLength: 120),
      description: _optionalString(json, 'description', path, maxLength: 1000),
      quests: _readList(
        json,
        'quests',
        path,
        maxLength: 50,
        readItem: _readQuest,
      ),
    );
  }

  static GoalImportQuest _readQuest(Object? value, String path) {
    final json = _readObject(value, path);
    _checkKeys(json, _questKeys, path);
    final difficulty = _optionalString(
      json,
      'difficulty',
      path,
      maxLength: 16,
      mustNotBeEmpty: true,
    );
    if (difficulty != null && !_validDifficulties.contains(difficulty)) {
      throw GoalImportFormatException(
        '$path.difficulty must be one of ${_validDifficulties.join(', ')}.',
      );
    }
    final requiredForCompletion = json['requiredForCompletion'];
    if (json.containsKey('requiredForCompletion') &&
        requiredForCompletion is! bool) {
      throw GoalImportFormatException(
        '$path.requiredForCompletion must be a boolean.',
      );
    }
    return GoalImportQuest(
      title: _requiredString(json, 'title', path, maxLength: 120),
      description: _optionalString(json, 'description', path, maxLength: 1000),
      difficulty: difficulty,
      requiredForCompletion: requiredForCompletion as bool?,
      statContributions: _readStats(json, 'statContributions', path),
    );
  }

  static List<T> _readList<T>(
    Map<String, dynamic> json,
    String key,
    String path, {
    required int maxLength,
    required T Function(Object?, String) readItem,
  }) {
    if (!json.containsKey(key)) return const [];
    final value = json[key];
    if (value is! List) {
      throw GoalImportFormatException('$path.$key must be an array.');
    }
    if (value.length > maxLength) {
      throw GoalImportFormatException(
        '$path.$key cannot contain more than $maxLength items.',
      );
    }
    return List<T>.generate(
      value.length,
      (index) => readItem(value[index], '$path.$key[$index]'),
      growable: false,
    );
  }

  static List<String>? _readStats(
    Map<String, dynamic> json,
    String key,
    String path,
  ) {
    if (!json.containsKey(key)) return null;
    final value = json[key];
    if (value is! List || value.isEmpty || value.length > 2) {
      throw GoalImportFormatException(
        '$path.$key must contain one or two stat names.',
      );
    }
    final stats = <String>[];
    for (var index = 0; index < value.length; index++) {
      final stat = value[index];
      if (stat is! String || !_validStats.contains(stat)) {
        throw GoalImportFormatException(
          '$path.$key[$index] must be one of ${_validStats.join(', ')}.',
        );
      }
      stats.add(stat);
    }
    return stats;
  }

  static String _requiredString(
    Map<String, dynamic> json,
    String key,
    String path, {
    required int maxLength,
  }) {
    if (!json.containsKey(key)) {
      throw GoalImportFormatException('$path.$key is required.');
    }
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw GoalImportFormatException('$path.$key must be a non-empty string.');
    }
    final trimmed = value.trim();
    if (trimmed.length > maxLength) {
      throw GoalImportFormatException(
        '$path.$key cannot be longer than $maxLength characters.',
      );
    }
    return trimmed;
  }

  static String? _optionalString(
    Map<String, dynamic> json,
    String key,
    String path, {
    required int maxLength,
    bool mustNotBeEmpty = false,
  }) {
    if (!json.containsKey(key)) return null;
    final value = json[key];
    if (value is! String) {
      throw GoalImportFormatException('$path.$key must be a string.');
    }
    final trimmed = value.trim();
    if (mustNotBeEmpty && trimmed.isEmpty) {
      throw GoalImportFormatException('$path.$key cannot be empty.');
    }
    if (trimmed.length > maxLength) {
      throw GoalImportFormatException(
        '$path.$key cannot be longer than $maxLength characters.',
      );
    }
    return trimmed;
  }

  static Map<String, dynamic> _readObject(Object? value, String path) {
    if (value is! Map<String, dynamic>) {
      throw GoalImportFormatException('$path must be a JSON object.');
    }
    return value;
  }

  static void _checkKeys(
    Map<String, dynamic> json,
    Set<String> allowedKeys,
    String path,
  ) {
    for (final key in json.keys) {
      if (!allowedKeys.contains(key)) {
        throw GoalImportFormatException(
          '$path contains unsupported field "$key".',
        );
      }
    }
  }
}
