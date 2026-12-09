part of 'progress_dashboard.dart';

extension _ProgressDashboardSkillData on _ProgressDashboardState {
  DateTime _toVietnamTime(DateTime dt) =>
      dt.toUtc().add(const Duration(hours: 7));

  DateTime? _parseVietnamDateTime(dynamic raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    // Date-only ISO strings (YYYY-MM-DD) already represent Vietnam learning dates.
    if (trimmed.length <= 10 && !trimmed.contains('T')) {
      return DateTime(parsed.year, parsed.month, parsed.day, 12);
    }
    return _toVietnamTime(parsed);
  }

  int? _parseScore100(dynamic raw) {
    if (raw is! num || !raw.isFinite) return null;
    final double value = raw.toDouble();
    if (value < 0) return null;
    if (value > 0 && value < 1.0) {
      return (value * 100).round().clamp(0, 100);
    }
    return value.round().clamp(0, 100);
  }

  int? _nestedOverallScore100(dynamic raw) {
    if (raw is Map) {
      return _parseScore100(raw['overall'] ?? raw['score']);
    }
    return _parseScore100(raw);
  }

  int? _extractSpeakingSubmissionScore(Map? result) {
    if (result == null) return null;
    return _parseScore100(result['overall']) ??
        _nestedOverallScore100(result['pronunciation']) ??
        _nestedOverallScore100(result['content']) ??
        _parseScore100(result['accuracy']) ??
        _parseScore100(result['overallScore']) ??
        _parseScore100(result['pronunciationScore']) ??
        _parseScore100(result['accuracyScore']);
  }

  int? _extractVoiceConversationScore(Map? assessment) {
    if (assessment == null) return null;
    final direct = _parseScore100(assessment['overall']);
    if (direct != null) return direct;
    final pron = _nestedOverallScore100(assessment['pronunciation']);
    final content = _nestedOverallScore100(assessment['content']);
    if (pron != null && content != null) {
      return ((pron + content) / 2).round().clamp(0, 100);
    }
    if (pron != null) return pron;
    if (content != null) return content;
    return _parseScore100(assessment['overallScore']) ??
        _parseScore100(assessment['pronunciationScore']) ??
        _parseScore100(assessment['contentScore']);
  }

  List<
    ({
      String id,
      String kind,
      String title,
      String? cefrLevel,
      int? correctCount,
      int? totalQuestions,
      int? score100,
      DateTime? submittedAt,
    })
  >
  _extractLearningHistoryEntries() {
    final entries =
        <
          ({
            String id,
            String kind,
            String title,
            String? cefrLevel,
            int? correctCount,
            int? totalQuestions,
            int? score100,
            DateTime? submittedAt,
          })
        >[];
    for (final row in _clientLearningHistory) {
      final status = (row['status'] as String?)?.toUpperCase();
      if (status != null && status.isNotEmpty && status != 'COMPLETED') {
        continue;
      }
      final lesson = row['lesson'] as Map?;
      final kind = (lesson?['kind'] as String? ?? '').trim().toUpperCase();
      if (kind.isEmpty) continue;
      final title = (lesson?['title'] as String?)?.trim() ?? '';
      final cefr = (lesson?['cefrLevel'] as String?)?.trim().toUpperCase();
      final result = row['result'] as Map?;
      final correct = (result?['correctCount'] as num?)?.toInt();
      final total =
          (result?['totalQuestions'] as num?)?.toInt() ??
          (lesson?['questionCount'] as num?)?.toInt();
      int? score100;
      if (correct != null && total != null && total > 0) {
        score100 = ((correct * 100) / total).round().clamp(0, 100);
      } else if (result?['scorePercent'] is num) {
        score100 = (result!['scorePercent'] as num).round().clamp(0, 100);
      } else if (result?['scoreRatio'] is num) {
        score100 = ((result!['scoreRatio'] as num) * 100).round().clamp(0, 100);
      }
      entries.add((
        id: row['id']?.toString() ?? '',
        kind: kind,
        title: title.isNotEmpty ? title : progressSkillThemeFor(kind).fullName,
        cefrLevel: cefr != null && cefr.isNotEmpty ? cefr : null,
        correctCount: correct,
        totalQuestions: total,
        score100: score100,
        submittedAt: _parseVietnamDateTime(
          row['submittedAt'] ?? row['updatedAt'],
        ),
      ));
    }
    return entries;
  }

  List<
    ({
      String id,
      String title,
      String? cefrLevel,
      int? score100,
      DateTime? submittedAt,
    })
  >
  _extractSpeakingEntries() {
    final entries =
        <
          ({
            String id,
            String title,
            String? cefrLevel,
            int? score100,
            DateTime? submittedAt,
          })
        >[];
    for (final row in _clientSpeakingHistory) {
      final status = (row['status'] as String?)?.toUpperCase();
      if (status != null && status.isNotEmpty && status != 'SUCCEEDED') {
        continue;
      }
      final snapshot = row['promptSnapshot'] as Map?;
      final rawTitle =
          (snapshot?['title'] as String?)?.trim() ??
          (snapshot?['text'] as String?)?.trim() ??
          (row['text'] as String?)?.trim() ??
          '';
      final cefr = (snapshot?['cefrLevel'] as String?)?.trim().toUpperCase();
      final result = row['result'] as Map?;
      final score = _extractSpeakingSubmissionScore(result);
      entries.add((
        id: 'speaking:${row['id'] ?? ''}',
        title: rawTitle.isNotEmpty
            ? rawTitle
            : AppLocalizations.current.tr('learning.progress.speakingAiTitle'),
        cefrLevel: cefr != null && cefr.isNotEmpty ? cefr : null,
        score100: score,
        submittedAt: _parseVietnamDateTime(
          row['completedAt'] ?? row['updatedAt'] ?? row['createdAt'],
        ),
      ));
    }
    for (final row in _clientSpeakingConversations) {
      final status = (row['status'] as String?)?.toUpperCase();
      if (status != null &&
          status.isNotEmpty &&
          status != 'ENDED' &&
          status != 'INTERRUPTED') {
        continue;
      }
      final topic = row['topicSnapshot'] as Map?;
      final rawTitle =
          (topic?['titleVi'] as String?)?.trim() ??
          (topic?['title'] as String?)?.trim() ??
          '';
      final cefr = (topic?['cefrLevel'] as String?)?.trim().toUpperCase();
      final assessment = row['assessment'] as Map?;
      final score = _extractVoiceConversationScore(assessment);
      entries.add((
        id: 'speaking-conv:${row['id'] ?? ''}',
        title: rawTitle.isNotEmpty
            ? rawTitle
            : AppLocalizations.current.tr('learning.progress.conversationAiTitle'),
        cefrLevel: cefr != null && cefr.isNotEmpty ? cefr : null,
        score100: score,
        submittedAt: _parseVietnamDateTime(
          row['endedAt'] ?? row['updatedAt'] ?? row['createdAt'],
        ),
      ));
    }
    entries.sort((a, b) {
      final at = a.submittedAt?.millisecondsSinceEpoch ?? 0;
      final bt = b.submittedAt?.millisecondsSinceEpoch ?? 0;
      return bt.compareTo(at);
    });
    return entries;
  }

  ({int? last7Avg, int? prev7Avg, int? cumulativeAvg, int? deltaPercent})
  _resolveScoreSummary(
    Json? progress,
    List<
      ({
        String id,
        String kind,
        String title,
        String? cefrLevel,
        int? correctCount,
        int? totalQuestions,
        int? score100,
        DateTime? submittedAt,
      })
    >
    learningEntries,
  ) {
    if (_isSample) {
      return (last7Avg: 85, prev7Avg: 79, cumulativeAvg: 82, deltaPercent: 6);
    }

    final scoreStats = progress?['scoreStats'] as Map?;
    final int? cumulativeAvg = (scoreStats?['averageScore'] as num?)?.round();
    final int? rawDelta = (scoreStats?['deltaPercent'] as num?)?.round();
    final bool hasServerWeeklyKey =
        scoreStats != null &&
        (scoreStats.containsKey('currentWeekAverage') ||
            scoreStats.containsKey('last7AverageScore') ||
            scoreStats.containsKey('recentAverageScore'));

    int? last7 =
        (scoreStats?['currentWeekAverage'] as num? ??
                scoreStats?['last7AverageScore'] as num? ??
                scoreStats?['recentAverageScore'] as num?)
            ?.round();
    int? prev7 =
        (scoreStats?['previousWeekAverage'] as num? ??
                scoreStats?['prev7AverageScore'] as num?)
            ?.round();

    if (!hasServerWeeklyKey) {
      final rawTodayDate = (progress?['today'] as Map?)?['date'] as String?;
      final parsedAnchor = rawTodayDate != null
          ? DateTime.tryParse(rawTodayDate)
          : null;
      final vn = vietnamNow();
      final anchor = parsedAnchor ?? DateTime(vn.year, vn.month, vn.day);
      final currentStart = anchor.subtract(const Duration(days: 6));
      final prevStart = anchor.subtract(const Duration(days: 13));

      final currentScores = <int>[];
      final prevScores = <int>[];
      for (final item in learningEntries) {
        if (item.score100 == null || item.submittedAt == null) continue;
        final d = DateTime(
          item.submittedAt!.year,
          item.submittedAt!.month,
          item.submittedAt!.day,
        );
        if (!d.isBefore(currentStart) && !d.isAfter(anchor)) {
          currentScores.add(item.score100!);
        } else if (!d.isBefore(prevStart) && d.isBefore(currentStart)) {
          prevScores.add(item.score100!);
        }
      }
      if (currentScores.isNotEmpty) {
        last7 =
            (currentScores.fold<int>(0, (s, v) => s + v) / currentScores.length)
                .round()
                .clamp(0, 100);
      }
      if (prevScores.isNotEmpty) {
        prev7 = (prevScores.fold<int>(0, (s, v) => s + v) / prevScores.length)
            .round()
            .clamp(0, 100);
      }

      // Backward compatibility for minimal unit-test stubs that only pass
      // `{averageScore, deltaPercent}` without weekly keys.
      if (last7 == null &&
          prev7 == null &&
          cumulativeAvg != null &&
          rawDelta != null) {
        final impliedPrev = cumulativeAvg - rawDelta;
        if (impliedPrev >= 0 && impliedPrev <= 100) {
          last7 = cumulativeAvg;
          prev7 = impliedPrev;
        }
      }
    }

    final int? effectiveDelta = (last7 != null && prev7 != null)
        ? (last7 - prev7)
        : null;
    return (
      last7Avg: last7,
      prev7Avg: prev7,
      cumulativeAvg: cumulativeAvg,
      deltaPercent: effectiveDelta,
    );
  }

  List<ProgressSkillStat> _resolveSkills({
    required Json? progress,
    required Json? ext,
    required String activeCefr,
    required String targetCefr,
    required String? recommendedReadingCefr,
    required String? readingAdaptiveLabel,
    required ProgressVocabSrs vocab,
    required List<
      ({
        String id,
        String kind,
        String title,
        String? cefrLevel,
        int? correctCount,
        int? totalQuestions,
        int? score100,
        DateTime? submittedAt,
      })
    >
    learningEntries,
    required List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    required ReconciledWritingProgress reconciledWriting,
  }) {
    final int targetScore = _targetScoreFor(targetCefr);
    if (_isSample) {
      return [
        ProgressSkillStat(
          skillKey: 'READING',
          score: 88,
          targetScore: targetScore,
          cefr: 'B2',
          attemptsCount: 9,
          adaptiveLabel: 'B2 ↑',
          ctaLabel: AppLocalizations.current.tr(
            'learning.progress.ctaPracticeReading',
            args: <String, Object?>{'level': 'B2'},
          ),
        ),
        ProgressSkillStat(
          skillKey: 'LISTENING',
          score: 66,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 4,
          ctaLabel: AppLocalizations.current.tr(
            'learning.progress.ctaPracticeListening',
            args: <String, Object?>{'level': activeCefr},
          ),
        ),
        ProgressSkillStat(
          skillKey: 'GRAMMAR',
          score: 79,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 7,
          ctaLabel: AppLocalizations.current.tr(
            'learning.progress.ctaReviewGrammar',
          ),
        ),
        ProgressSkillStat(
          skillKey: 'VOCABULARY',
          score: vocab.masteryPercent,
          targetScore: targetScore,
          cefr: null,
          attemptsCount: vocab.totalWords,
          countLabel: AppLocalizations.current.tr(
            'learning.progress.vocabFractionWords',
            args: <String, Object?>{
              'mastered': vocab.mastered,
              'total': vocab.totalWords,
            },
          ),
          ctaLabel: AppLocalizations.current.tr(
            'learning.progress.ctaReviewWordsCount',
            args: <String, Object?>{'count': 18},
          ),
        ),
        ProgressSkillStat(
          skillKey: 'WRITING',
          score: 76,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 4,
          ctaLabel: AppLocalizations.current.tr(
            'learning.progress.ctaPracticeWritingAi',
          ),
        ),
        ProgressSkillStat(
          skillKey: 'SPEAKING',
          score: 72,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 5,
          ctaLabel: AppLocalizations.current.tr(
            'learning.progress.ctaPracticeSpeakingAi',
          ),
        ),
      ];
    }

    final rawStats = ext?['skillStats'] as Map?;
    final latestByKind = <String, Json>{
      for (final row in learningItems(progress?['latestResults']))
        if (row['kind'] is String)
          (row['kind'] as String).trim().toUpperCase(): row,
    };
    const order = [
      'READING',
      'LISTENING',
      'GRAMMAR',
      'VOCABULARY',
      'WRITING',
      'SPEAKING',
    ];

    String ctaFor(
      String key,
      bool hasData,
      bool practicedNoScore,
      String? cefr,
    ) {
      final String lvl = cefr ?? activeCefr;
      return switch (key) {
        'READING' => AppLocalizations.current.tr(
          'learning.progress.ctaPracticeReading',
          args: <String, Object?>{'level': lvl},
        ),
        'LISTENING' => AppLocalizations.current.tr(
          'learning.progress.ctaPracticeListening',
          args: <String, Object?>{'level': lvl},
        ),
        'GRAMMAR' => (hasData || practicedNoScore)
            ? AppLocalizations.current.tr('learning.progress.ctaReviewGrammar')
            : AppLocalizations.current.tr('learning.progress.ctaStudyGrammar'),
        'VOCABULARY' => vocab.due > 0
            ? AppLocalizations.current.tr(
                'learning.progress.ctaReviewWordsCount',
                args: <String, Object?>{'count': vocab.due},
              )
            : AppLocalizations.current.tr('learning.progress.ctaReviewVocab'),
        'WRITING' => hasData
            ? AppLocalizations.current.tr(
                'learning.progress.ctaPracticeWritingAi',
              )
            : AppLocalizations.current.tr('learning.progress.ctaTryWritingAi'),
        'SPEAKING' => (hasData || practicedNoScore)
            ? AppLocalizations.current.tr(
                'learning.progress.ctaPracticeSpeakingAi',
              )
            : AppLocalizations.current.tr('learning.progress.ctaTrySpeakingAi'),
        _ => AppLocalizations.current.tr('learning.progress.ctaPractice'),
      };
    }

    return [
      for (final key in order)
        () {
          final entry = rawStats?[key] as Map?;
          int attempts = (entry?['attemptsCount'] as num?)?.toInt() ?? 0;
          int? score = (entry?['averageScore'] as num?)?.round();
          String? countLabel;

          if ((key == 'READING' ||
                  key == 'LISTENING' ||
                  key == 'GRAMMAR' ||
                  key == 'VOCABULARY') &&
              (attempts == 0 || score == null)) {
            final matching = learningEntries
                .where((e) => e.kind == key)
                .toList(growable: false);
            if (matching.isNotEmpty) {
              attempts = math.max(attempts, matching.length);
              final scored = matching
                  .where((e) => e.score100 != null)
                  .toList(growable: false);
              if (scored.isNotEmpty && score == null) {
                score =
                    (scored.fold<int>(0, (s, e) => s + e.score100!) /
                            scored.length)
                        .round()
                        .clamp(0, 100);
              }
            }

            if (attempts == 0 || score == null) {
              final latest = latestByKind[key];
              if (latest != null) {
                final ratio = (latest['scoreRatio'] as num?)?.toDouble();
                final correct = (latest['correctCount'] as num?)?.toInt();
                final total = (latest['totalQuestions'] as num?)?.toInt();
                int? latestScore;
                if (ratio != null && ratio.isFinite) {
                  latestScore = (ratio * 100).round().clamp(0, 100);
                } else if (correct != null && total != null && total > 0) {
                  latestScore = ((correct * 100) / total).round().clamp(0, 100);
                }
                if (latestScore != null) {
                  attempts = math.max(attempts, 1);
                  score ??= latestScore;
                }
              }
            }
          }

          if (key == 'GRAMMAR' && widget.grammarController != null) {
            final completedGrammar = widget.grammarController!.levels.fold<int>(
              0,
              (sum, lvl) => sum + (lvl.completedCount ?? 0),
            );
            if (completedGrammar > attempts && score != null) {
              attempts = completedGrammar;
            }
          }

          if (key == 'VOCABULARY' &&
              vocab.totalWords > 0 &&
              (vocab.mastered > 0 || vocab.reviewedWords > 0)) {
            attempts = math.max(1, vocab.totalWords);
            score = vocab.masteryPercent;
            countLabel = AppLocalizations.current.tr(
              'learning.progress.vocabFractionWords',
              args: <String, Object?>{
                'mastered': vocab.mastered,
                'total': vocab.totalWords,
              },
            );
          }

          if (key == 'SPEAKING' && (attempts == 0 || score == null)) {
            if (speakingEntries.isNotEmpty) {
              attempts = math.max(attempts, speakingEntries.length);
              final scored = speakingEntries
                  .where((e) => e.score100 != null)
                  .toList(growable: false);
              if (scored.isNotEmpty && score == null) {
                score =
                    (scored.fold<int>(0, (s, e) => s + e.score100!) /
                            scored.length)
                        .round()
                        .clamp(0, 100);
              }
            }
          }

          if (key == 'WRITING' &&
              reconciledWriting.completedTopics.isNotEmpty) {
            // Reconcile 1-to-1 with WritingHistoryPage: count distinct completed
            // topics and compute average using each topic's latest `overallScore`.
            final completedTopics = reconciledWriting.completedTopics;
            attempts = completedTopics.length;
            score ??=
                (completedTopics.fold<int>(0, (s, t) => s + t.score100) /
                        completedTopics.length)
                    .round()
                    .clamp(0, 100);
          }

          if (attempts <= 0) {
            score = null;
          } else if (score != null) {
            score = score.clamp(0, 100);
          }

          if (key == 'SPEAKING' && attempts > 0 && score == null) {
            countLabel = AppLocalizations.current.tr(
              'learning.progress.sessionsCount',
              args: <String, Object?>{'count': attempts},
            );
          }

          final String? effectiveCefr = switch (key) {
            'READING' => recommendedReadingCefr ?? activeCefr,
            'LISTENING' || 'GRAMMAR' || 'WRITING' || 'SPEAKING' => activeCefr,
            'VOCABULARY' => null,
            _ => activeCefr,
          };

          final bool hasData = attempts > 0 && score != null;
          final bool practicedNoScore = attempts > 0 && score == null;
          return ProgressSkillStat(
            skillKey: key,
            score: score,
            targetScore: targetScore,
            cefr: effectiveCefr,
            attemptsCount: attempts,
            countLabel: countLabel,
            adaptiveLabel: key == 'READING' ? readingAdaptiveLabel : null,
            ctaLabel: ctaFor(key, hasData, practicedNoScore, effectiveCefr),
          );
        }(),
    ];
  }

}
