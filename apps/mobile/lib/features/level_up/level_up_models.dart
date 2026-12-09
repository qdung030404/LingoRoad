import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';

const List<String> cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

int cefrLevelRank(String? level) {
  if (level == null) return -1;
  return cefrOrder.indexOf(level.trim().toUpperCase());
}

String? nextCefrTier(String? current) {
  final idx = cefrLevelRank(current ?? 'A1');
  if (idx < 0 || idx >= cefrOrder.length - 1) return null;
  return cefrOrder[idx + 1];
}

String formatVietnamDateTime(DateTime? utc) {
  if (utc == null) return '—';
  final vn = utc.toUtc().add(const Duration(hours: 7));
  final day = vn.day.toString().padLeft(2, '0');
  final month = vn.month.toString().padLeft(2, '0');
  final year = vn.year.toString();
  final hour = vn.hour.toString().padLeft(2, '0');
  final minute = vn.minute.toString().padLeft(2, '0');
  return '$day/$month/$year $hour:$minute';
}

String skillDisplayTitle(String skill) => switch (skill.toUpperCase()) {
  'READING' => AppLocalizations.current.tr('level_up.skills.reading'),
  'LISTENING' => AppLocalizations.current.tr('level_up.skills.listening'),
  'SPEAKING' => AppLocalizations.current.tr('level_up.skills.speaking'),
  'WRITING' => AppLocalizations.current.tr('level_up.skills.writing'),
  _ => skill,
};

String skillFormatSummary(String skill) => switch (skill.toUpperCase()) {
  'READING' => AppLocalizations.current.tr('level_up.formats.reading'),
  'LISTENING' => AppLocalizations.current.tr('level_up.formats.listening'),
  'SPEAKING' => AppLocalizations.current.tr('level_up.formats.speaking'),
  'WRITING' => AppLocalizations.current.tr('level_up.formats.writing'),
  _ => '',
};

String sessionStatusDisplayLabel(String status) =>
    switch (status.toUpperCase()) {
      'PASSED' => AppLocalizations.current.tr('level_up.statuses.passed'),
      'FAILED' => AppLocalizations.current.tr('level_up.statuses.failed'),
      'EXPIRED' => AppLocalizations.current.tr('level_up.statuses.expired'),
      'ABANDONED' => AppLocalizations.current.tr('level_up.statuses.abandoned'),
      'AWAITING_RETRY' => AppLocalizations.current.tr(
        'level_up.statuses.awaitingRetry',
      ),
      'IN_PROGRESS' => AppLocalizations.current.tr(
        'level_up.statuses.inProgress',
      ),
      _ => status,
    };

String formatStageScore(double? score) {
  if (score == null) return '—';
  final rounded1 = (score * 10).round() / 10;
  if (rounded1 == rounded1.truncateToDouble()) {
    return rounded1.toInt().toString();
  }
  return rounded1.toStringAsFixed(1);
}

DateTime? _parseIsoDate(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  final text = raw.toString().trim();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text);
}

class LevelUpMilestoneProgress {
  const LevelUpMilestoneProgress({
    required this.cefrLevel,
    required this.completedLessons,
    required this.totalLessons,
    required this.ratio,
    required this.isReady,
  });

  final String cefrLevel;
  final int completedLessons;
  final int totalLessons;
  final double ratio;
  final bool isReady;

  int get percent => (ratio * 100).clamp(0, 100).round();

  factory LevelUpMilestoneProgress.fromJson(Json json) {
    return LevelUpMilestoneProgress(
      cefrLevel: (json['cefrLevel'] ?? 'A1').toString(),
      completedLessons: (json['completedLessons'] as num?)?.toInt() ?? 0,
      totalLessons: (json['totalLessons'] as num?)?.toInt() ?? 0,
      ratio: (json['ratio'] as num?)?.toDouble() ?? 0,
      isReady: json['isReady'] == true,
    );
  }
}

class LevelUpPublicMcqQuestion {
  const LevelUpPublicMcqQuestion({
    required this.id,
    required this.index,
    required this.totalItems,
    required this.skill,
    required this.type,
    required this.prompt,
    this.passage,
    required this.options,
    this.mediaUrl,
  });

  final String id;
  final int index;
  final int totalItems;
  final String skill;
  final String type;
  final String prompt;
  final String? passage;
  final List<String> options;
  final String? mediaUrl;

  factory LevelUpPublicMcqQuestion.fromJson(Json json) {
    final rawOptions = json['options'];
    return LevelUpPublicMcqQuestion(
      id: (json['id'] ?? '').toString(),
      index: (json['index'] as num?)?.toInt() ?? 0,
      totalItems: (json['totalItems'] as num?)?.toInt() ?? 10,
      skill: (json['skill'] ?? 'READING').toString(),
      type: (json['type'] ?? 'MULTIPLE_CHOICE').toString(),
      prompt: (json['prompt'] ?? '').toString(),
      passage: json['passage']?.toString(),
      options: rawOptions is List
          ? rawOptions.map((e) => e.toString()).toList()
          : const <String>[],
      mediaUrl: json['mediaUrl']?.toString(),
    );
  }
}

class LevelUpPublicSpeakingPrompt {
  const LevelUpPublicSpeakingPrompt({
    required this.promptId,
    required this.code,
    required this.title,
    required this.text,
    required this.hints,
    required this.maxDurationSeconds,
  });

  final String promptId;
  final String code;
  final String title;
  final String text;
  final List<String> hints;
  final int maxDurationSeconds;

  factory LevelUpPublicSpeakingPrompt.fromJson(Json json) {
    final rawHints = json['hints'];
    return LevelUpPublicSpeakingPrompt(
      promptId: (json['promptId'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      hints: rawHints is List
          ? rawHints.map((e) => e.toString()).toList()
          : const <String>[],
      maxDurationSeconds: (json['maxDurationSeconds'] as num?)?.toInt() ?? 60,
    );
  }
}

class LevelUpPublicWritingPrompt {
  const LevelUpPublicWritingPrompt({
    required this.itemId,
    required this.title,
    required this.prompt,
    required this.targetGrammars,
    required this.wordCountMin,
    required this.wordCountMax,
  });

  final String itemId;
  final String title;
  final String prompt;
  final List<String> targetGrammars;
  final int wordCountMin;
  final int wordCountMax;

  factory LevelUpPublicWritingPrompt.fromJson(Json json) {
    final rawGrammars = json['targetGrammars'];
    return LevelUpPublicWritingPrompt(
      itemId: (json['itemId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      prompt: (json['prompt'] ?? '').toString(),
      targetGrammars: rawGrammars is List
          ? rawGrammars.map((e) => e.toString()).toList()
          : const <String>[],
      wordCountMin: (json['wordCountMin'] as num?)?.toInt() ?? 50,
      wordCountMax: (json['wordCountMax'] as num?)?.toInt() ?? 200,
    );
  }
}

class LevelUpStage {
  const LevelUpStage({
    required this.id,
    required this.skill,
    required this.status,
    required this.attemptsUsed,
    required this.maxAttempts,
    required this.canRetry,
    this.score,
    this.passed,
    required this.passThreshold,
    required this.floorThreshold,
    this.timeLimitSeconds,
    this.startedAt,
    this.expiresAt,
    this.completedAt,
    this.currentQuestion,
    this.answeredCount,
    this.totalQuestions,
    this.speakingPrompt,
    required this.speakingProcessing,
    this.writingPrompt,
    this.resultSummary,
  });

  final String id;
  final String skill;
  final String status;
  final int attemptsUsed;
  final int maxAttempts;
  final bool canRetry;
  final double? score;
  final bool? passed;
  final int passThreshold;
  final int floorThreshold;
  final int? timeLimitSeconds;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final DateTime? completedAt;
  final LevelUpPublicMcqQuestion? currentQuestion;
  final int? answeredCount;
  final int? totalQuestions;
  final LevelUpPublicSpeakingPrompt? speakingPrompt;
  final bool speakingProcessing;
  final LevelUpPublicWritingPrompt? writingPrompt;
  final Json? resultSummary;

  bool get isCompleted => status == 'PASSED' || status == 'FAILED';
  bool get isBelowFloor =>
      score != null && score! < floorThreshold.toDouble();

  factory LevelUpStage.fromJson(Json json) {
    return LevelUpStage(
      id: (json['id'] ?? '').toString(),
      skill: (json['skill'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      attemptsUsed: (json['attemptsUsed'] as num?)?.toInt() ?? 0,
      maxAttempts: (json['maxAttempts'] as num?)?.toInt() ?? 2,
      canRetry: json['canRetry'] == true,
      score: (json['score'] as num?)?.toDouble(),
      passed: json['passed'] as bool?,
      passThreshold: (json['passThreshold'] as num?)?.toInt() ?? 70,
      floorThreshold: (json['floorThreshold'] as num?)?.toInt() ?? 55,
      timeLimitSeconds: (json['timeLimitSeconds'] as num?)?.toInt(),
      startedAt: _parseIsoDate(json['startedAt']),
      expiresAt: _parseIsoDate(json['expiresAt']),
      completedAt: _parseIsoDate(json['completedAt']),
      currentQuestion: json['currentQuestion'] is Map
          ? LevelUpPublicMcqQuestion.fromJson(
              Map<String, dynamic>.from(json['currentQuestion'] as Map),
            )
          : null,
      answeredCount: (json['answeredCount'] as num?)?.toInt(),
      totalQuestions: (json['totalQuestions'] as num?)?.toInt(),
      speakingPrompt: json['speakingPrompt'] is Map
          ? LevelUpPublicSpeakingPrompt.fromJson(
              Map<String, dynamic>.from(json['speakingPrompt'] as Map),
            )
          : null,
      speakingProcessing: json['speakingProcessing'] == true,
      writingPrompt: json['writingPrompt'] is Map
          ? LevelUpPublicWritingPrompt.fromJson(
              Map<String, dynamic>.from(json['writingPrompt'] as Map),
            )
          : null,
      resultSummary: json['resultSummary'] is Map
          ? Map<String, dynamic>.from(json['resultSummary'] as Map)
          : null,
    );
  }
}

class LevelUpSession {
  const LevelUpSession({
    required this.id,
    required this.fromCefr,
    required this.toCefr,
    required this.triggerType,
    required this.status,
    this.overallScore,
    required this.passThreshold,
    this.cooldownUntil,
    required this.startedAt,
    required this.expiresAt,
    this.completedAt,
    required this.stages,
  });

  final String id;
  final String fromCefr;
  final String toCefr;
  final String triggerType;
  final String status;
  final double? overallScore;
  final int passThreshold;
  final DateTime? cooldownUntil;
  final DateTime startedAt;
  final DateTime expiresAt;
  final DateTime? completedAt;
  final List<LevelUpStage> stages;

  bool get isActive => status == 'IN_PROGRESS' || status == 'AWAITING_RETRY';
  int get completedStagesCount => stages.where((s) => s.isCompleted).length;

  LevelUpStage? stageFor(String skill) {
    for (final stage in stages) {
      if (stage.skill == skill) return stage;
    }
    return null;
  }

  factory LevelUpSession.fromJson(Json json) {
    final rawStages = json['stages'];
    return LevelUpSession(
      id: (json['id'] ?? '').toString(),
      fromCefr: (json['fromCefr'] ?? 'A1').toString(),
      toCefr: (json['toCefr'] ?? 'A2').toString(),
      triggerType: (json['triggerType'] ?? 'FAST_TRACK').toString(),
      status: (json['status'] ?? 'IN_PROGRESS').toString(),
      overallScore: (json['overallScore'] as num?)?.toDouble(),
      passThreshold: (json['passThreshold'] as num?)?.toInt() ?? 70,
      cooldownUntil: _parseIsoDate(json['cooldownUntil']),
      startedAt: _parseIsoDate(json['startedAt']) ?? DateTime.now().toUtc(),
      expiresAt:
          _parseIsoDate(json['expiresAt']) ??
          DateTime.now().toUtc().add(const Duration(days: 7)),
      completedAt: _parseIsoDate(json['completedAt']),
      stages: rawStages is List
          ? rawStages
                .whereType<Map>()
                .map(
                  (e) => LevelUpStage.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const <LevelUpStage>[],
    );
  }
}

class LevelUpOverview {
  const LevelUpOverview({
    required this.currentCefr,
    this.currentCefrSource,
    this.nextCefr,
    required this.targetCefr,
    this.milestoneProgress,
    required this.eligible,
    required this.reasonCode,
    this.recommendedTriggerType,
    this.cooldownUntil,
    required this.cooldownWaived,
    this.activeSession,
    this.latestCompletedSession,
  });

  final String currentCefr;
  final String? currentCefrSource;
  final String? nextCefr;
  final String targetCefr;
  final LevelUpMilestoneProgress? milestoneProgress;
  final bool eligible;
  final String reasonCode;
  final String? recommendedTriggerType;
  final DateTime? cooldownUntil;
  final bool cooldownWaived;
  final LevelUpSession? activeSession;
  final LevelUpSession? latestCompletedSession;

  factory LevelUpOverview.fromJson(Json json) {
    return LevelUpOverview(
      currentCefr: (json['currentCefr'] ?? 'A1').toString(),
      currentCefrSource: json['currentCefrSource']?.toString(),
      nextCefr: json['nextCefr']?.toString(),
      targetCefr: (json['targetCefr'] ?? 'B1').toString(),
      milestoneProgress: json['milestoneProgress'] is Map
          ? LevelUpMilestoneProgress.fromJson(
              Map<String, dynamic>.from(json['milestoneProgress'] as Map),
            )
          : null,
      eligible: json['eligible'] == true,
      reasonCode: (json['reasonCode'] ?? 'FAST_TRACK_AVAILABLE').toString(),
      recommendedTriggerType: json['recommendedTriggerType']?.toString(),
      cooldownUntil: _parseIsoDate(json['cooldownUntil']),
      cooldownWaived: json['cooldownWaived'] == true,
      activeSession: json['activeSession'] is Map
          ? LevelUpSession.fromJson(
              Map<String, dynamic>.from(json['activeSession'] as Map),
            )
          : null,
      latestCompletedSession: json['latestCompletedSession'] is Map
          ? LevelUpSession.fromJson(
              Map<String, dynamic>.from(json['latestCompletedSession'] as Map),
            )
          : null,
    );
  }
}

class LevelUpBannerInfo {
  const LevelUpBannerInfo({
    required this.status,
    this.sessionId,
    required this.fromCefr,
    required this.toCefr,
    this.completedStages,
    this.totalStages,
    this.completedLessons,
    this.totalLessons,
  });

  final String status;
  final String? sessionId;
  final String fromCefr;
  final String toCefr;
  final int? completedStages;
  final int? totalStages;
  final int? completedLessons;
  final int? totalLessons;

  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isMilestoneReady => status == 'MILESTONE_READY';

  factory LevelUpBannerInfo.fromJson(Json json) {
    return LevelUpBannerInfo(
      status: (json['status'] ?? '').toString(),
      sessionId: json['sessionId']?.toString(),
      fromCefr: (json['fromCefr'] ?? 'A1').toString(),
      toCefr: (json['toCefr'] ?? 'A2').toString(),
      completedStages: (json['completedStages'] as num?)?.toInt(),
      totalStages: (json['totalStages'] as num?)?.toInt(),
      completedLessons: (json['completedLessons'] as num?)?.toInt(),
      totalLessons: (json['totalLessons'] as num?)?.toInt(),
    );
  }
}
