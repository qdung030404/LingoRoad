part of 'writing_evaluation_service.dart';

enum LevelEvaluationStatus {
  exceedsExpectations,
  meetsExpectations,
  needsImprovement,
}

class LevelEvaluation {
  const LevelEvaluation({
    required this.status,
    required this.summaryVi,
    required this.encouragementVi,
  });

  final LevelEvaluationStatus status;
  final String summaryVi;
  final String encouragementVi;

  String get labelVi {
    switch (status) {
      case LevelEvaluationStatus.exceedsExpectations:
        return AppLocalizations.current.tr(
          'learning.writing.models.exceeds_expectations',
        );
      case LevelEvaluationStatus.meetsExpectations:
        return AppLocalizations.current.tr(
          'learning.writing.models.meets_expectations',
        );
      case LevelEvaluationStatus.needsImprovement:
        return AppLocalizations.current.tr(
          'learning.writing.models.needs_improvement',
        );
    }
  }

  factory LevelEvaluation.fromJson(Map<String, dynamic> json) {
    final statusStr =
        (json['status']?.toString() ?? 'MEETS_EXPECTATIONS').toUpperCase();
    LevelEvaluationStatus parsedStatus;
    if (statusStr.contains('EXCEED')) {
      parsedStatus = LevelEvaluationStatus.exceedsExpectations;
    } else if (statusStr.contains('NEEDS') || statusStr.contains('IMPROVEMENT')) {
      parsedStatus = LevelEvaluationStatus.needsImprovement;
    } else {
      parsedStatus = LevelEvaluationStatus.meetsExpectations;
    }
    return LevelEvaluation(
      status: parsedStatus,
      summaryVi:
          json['summaryVi']?.toString() ?? json['summary_vi']?.toString() ?? '',
      encouragementVi:
          json['encouragementVi']?.toString() ??
          json['encouragement_vi']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'summaryVi': summaryVi,
    'encouragementVi': encouragementVi,
  };
}

enum GrammarStatus {
  mastered,
  attemptedWithErrors,
  notUsed,
}

class GrammarChecklistItem {
  const GrammarChecklistItem({
    required this.grammarPoint,
    required this.status,
    this.evidenceSentence = '',
    required this.feedbackVi,
  });

  final String grammarPoint;
  final GrammarStatus status;
  final String evidenceSentence;
  final String feedbackVi;

  String get statusLabelVi {
    switch (status) {
      case GrammarStatus.mastered:
        return AppLocalizations.current.tr(
          'learning.writing.models.grammar_mastered',
        );
      case GrammarStatus.attemptedWithErrors:
        return AppLocalizations.current.tr(
          'learning.writing.models.grammar_attempted_with_errors',
        );
      case GrammarStatus.notUsed:
        return AppLocalizations.current.tr(
          'learning.writing.models.grammar_not_used',
        );
    }
  }

  factory GrammarChecklistItem.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['status']?.toString() ?? 'NOT_USED').toUpperCase();
    GrammarStatus parsedStatus;
    if (statusStr.contains('MASTER')) {
      parsedStatus = GrammarStatus.mastered;
    } else if (statusStr.contains('ATTEMPT') || statusStr.contains('ERROR')) {
      parsedStatus = GrammarStatus.attemptedWithErrors;
    } else {
      parsedStatus = GrammarStatus.notUsed;
    }
    return GrammarChecklistItem(
      grammarPoint:
          json['grammarPoint']?.toString() ??
          json['grammar_point']?.toString() ??
          '',
      status: parsedStatus,
      evidenceSentence:
          json['evidenceSentence']?.toString() ??
          json['evidence_sentence']?.toString() ??
          '',
      feedbackVi:
          json['feedbackVi']?.toString() ??
          json['feedback_vi']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
    'grammarPoint': grammarPoint,
    'status': status.name,
    'evidenceSentence': evidenceSentence,
    'feedbackVi': feedbackVi,
  };
}

class WritingFeedbackItem {
  const WritingFeedbackItem({
    required this.originalSentence,
    required this.issueVi,
    required this.suggestion,
    this.explanationVi = '',
  });

  final String originalSentence;
  final String issueVi;
  final String suggestion;
  final String explanationVi;

  factory WritingFeedbackItem.fromJson(Map<String, dynamic> json) {
    return WritingFeedbackItem(
      originalSentence:
          json['originalSentence']?.toString() ??
          json['original_sentence']?.toString() ??
          json['sentence']?.toString() ??
          json['original']?.toString() ??
          '',
      issueVi:
          json['issueVi']?.toString() ??
          json['issue_vi']?.toString() ??
          json['issue']?.toString() ??
          json['error']?.toString() ??
          '',
      suggestion:
          json['suggestion']?.toString() ??
          json['correction']?.toString() ??
          json['suggested_sentence']?.toString() ??
          '',
      explanationVi:
          json['explanationVi']?.toString() ??
          json['explanation_vi']?.toString() ??
          json['explanation']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
    'originalSentence': originalSentence,
    'issueVi': issueVi,
    'suggestion': suggestion,
    'explanationVi': explanationVi,
  };
}

/// Tương thích ngược cho các màn hình cũ nếu cần
class WritingScores {
  const WritingScores({
    this.content = 4.0,
    this.communicativeAchievement = 4.0,
    this.organisation = 4.0,
    this.language = 4.0,
  });

  final double content;
  final double communicativeAchievement;
  final double organisation;
  final double language;

  factory WritingScores.fromJson(Map<String, dynamic> json) {
    return WritingScores(
      content: (json['content'] as num?)?.toDouble() ?? 4.0,
      communicativeAchievement:
          (json['communicativeAchievement'] as num?)?.toDouble() ?? 4.0,
      organisation: (json['organisation'] as num?)?.toDouble() ?? 4.0,
      language: (json['language'] as num?)?.toDouble() ?? 4.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'content': content,
    'communicativeAchievement': communicativeAchievement,
    'organisation': organisation,
    'language': language,
  };
}

class WritingEvaluationResult {
  const WritingEvaluationResult({
    required this.levelEvaluation,
    this.grammarChecklist = const [],
    this.improvementSteps = const [],
    this.feedback = const [],
    required this.overallCommentVi,
    this.scores = const WritingScores(),
    this.scaledScore10 = _missingLegacyScore,
    this.estimatedCefr = 'B1',
  });

  final LevelEvaluation levelEvaluation;
  final List<GrammarChecklistItem> grammarChecklist;
  final List<String> improvementSteps;
  final List<WritingFeedbackItem> feedback;
  final String overallCommentVi;

  // Thuộc tính tương thích ngược cho hệ thống lưu trữ cũ
  final WritingScores scores;
  final double scaledScore10;
  final String estimatedCefr;

  static const double _missingLegacyScore = 7.5;

  double get overallScore {
    // Older qualitative results stored 7.5 even when the API sent no score.
    if (scaledScore10 != _missingLegacyScore &&
        scaledScore10 >= 0 &&
        scaledScore10 <= 10) {
      return scaledScore10;
    }
    switch (levelEvaluation.status) {
      case LevelEvaluationStatus.exceedsExpectations:
        return 9.0;
      case LevelEvaluationStatus.meetsExpectations:
        return 7.5;
      case LevelEvaluationStatus.needsImprovement:
        return 5.0;
    }
  }

  factory WritingEvaluationResult.fromJson(Map<String, dynamic> json) {
    final rawLevel =
        (json['levelEvaluation'] ??
                json['level_evaluation'] ??
                json['levelAdaptiveAssessment'] ??
                json['level_adaptive_assessment'])
            as Map? ??
        {};
    final rawGrammar =
        (json['grammarChecklist'] ??
                json['grammar_checklist'] ??
                json['targetGrammarChecklist'] ??
                json['target_grammar_checklist'])
            as List<dynamic>? ??
        [];
    final rawSteps =
        (json['improvementSteps'] ?? json['improvement_steps'])
            as List<dynamic>? ??
        [];
    final rawFeedback =
        (json['feedback'] ??
                json['sentenceFeedback'] ??
                json['sentence_feedback'] ??
                json['sentenceLevelFeedback'] ??
                json['sentence_level_feedback'])
            as List<dynamic>? ??
        [];

    LevelEvaluation levelEval;
    if (rawLevel.isNotEmpty) {
      levelEval = LevelEvaluation.fromJson(Map<String, dynamic>.from(rawLevel));
    } else {
      // Fallback nếu server trả định dạng cũ
      final score = (json['scaledScore10'] as num?)?.toDouble() ?? 7.0;
      final cefr = json['estimatedCefr']?.toString() ?? 'B1';
      final status = score >= 8.5
          ? LevelEvaluationStatus.exceedsExpectations
          : score >= 6.0
          ? LevelEvaluationStatus.meetsExpectations
          : LevelEvaluationStatus.needsImprovement;
      levelEval = LevelEvaluation(
        status: status,
        summaryVi: AppLocalizations.current.tr(
          'learning.writing.models.fallback_summary',
          args: {'cefr': cefr},
        ),
        encouragementVi: AppLocalizations.current.tr(
          'learning.writing.models.fallback_encouragement',
        ),
      );
    }

    return WritingEvaluationResult(
      levelEvaluation: levelEval,
      grammarChecklist: rawGrammar
          .whereType<Map>()
          .map(
            (m) => GrammarChecklistItem.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList(),
      improvementSteps: rawSteps.map((e) => e.toString()).toList(),
      feedback: rawFeedback
          .whereType<Map>()
          .map(
            (m) => WritingFeedbackItem.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList(),
      overallCommentVi:
          json['overallCommentVi']?.toString() ??
          json['overall_comment_vi']?.toString() ??
          '',
      scores: json['scores'] is Map<String, dynamic>
          ? WritingScores.fromJson(json['scores'] as Map<String, dynamic>)
          : const WritingScores(),
      scaledScore10: (json['scaledScore10'] as num?)?.toDouble() ?? _missingLegacyScore,
      estimatedCefr: json['estimatedCefr']?.toString() ?? 'B1',
    );
  }

  Map<String, dynamic> toJson() => {
    'levelEvaluation': levelEvaluation.toJson(),
    'grammarChecklist': grammarChecklist.map((g) => g.toJson()).toList(),
    'improvementSteps': improvementSteps,
    'feedback': feedback.map((f) => f.toJson()).toList(),
    'overallCommentVi': overallCommentVi,
    'scores': scores.toJson(),
    'scaledScore10': scaledScore10,
    'estimatedCefr': estimatedCefr,
  };
}

class WritingSubmissionRecord {
  const WritingSubmissionRecord({
    required this.id,
    required this.attemptNumber,
    required this.submittedAt,
    required this.essay,
    required this.evaluation,
  });

  final String id;
  final int attemptNumber;
  final DateTime submittedAt;
  final String essay;
  final WritingEvaluationResult evaluation;

  static int _parseAttemptNumber(Object? raw) {
    if (raw is int) return raw > 0 ? raw : 1;
    if (raw is num) {
      final value = raw.toInt();
      return value > 0 ? value : 1;
    }
    final parsed = int.tryParse(raw?.toString().trim() ?? '');
    if (parsed != null && parsed > 0) return parsed;
    return 1;
  }

  static DateTime _parseSubmittedAt(Object? raw) {
    if (raw is DateTime) return raw;
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is num) {
      return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    }
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
    final parsedIso = DateTime.tryParse(text);
    if (parsedIso != null) return parsedIso;
    final parsedMillis = int.tryParse(text);
    if (parsedMillis != null) {
      return DateTime.fromMillisecondsSinceEpoch(parsedMillis);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  factory WritingSubmissionRecord.fromJson(Map<String, dynamic> json) {
    final attemptNumber = _parseAttemptNumber(
      json['attemptNumber'] ?? json['attempt_number'] ?? json['attemptNo'],
    );
    final submittedAt = _parseSubmittedAt(
      json['submittedAt'] ?? json['submitted_at'],
    );
    final rawEvaluation = json['evaluation'];
    final evalMap = rawEvaluation is Map<String, dynamic>
        ? rawEvaluation
        : (rawEvaluation is Map
              ? Map<String, dynamic>.from(rawEvaluation)
              : <String, dynamic>{});
    final rawId = json['id']?.toString().trim() ?? '';
    return WritingSubmissionRecord(
      id: rawId.isNotEmpty
          ? rawId
          : 'sub-$attemptNumber-${submittedAt.millisecondsSinceEpoch}',
      attemptNumber: attemptNumber,
      submittedAt: submittedAt,
      essay: json['essay']?.toString() ?? '',
      evaluation: WritingEvaluationResult.fromJson(evalMap),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'attemptNumber': attemptNumber,
    'submittedAt': submittedAt.toIso8601String(),
    'essay': essay,
    'evaluation': evaluation.toJson(),
  };
}

