part of 'progress_dashboard.dart';

extension _ProgressDashboardTrendData on _ProgressDashboardState {
  Map<String, List<ProgressTrendPoint>> _resolveTrendBySkill(
    Json? ext,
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
    List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    ReconciledWritingProgress reconciledWriting,
  ) {
    if (_isSample) {
      String qFrac(int done, int total) => AppLocalizations.current.tr(
        'learning.progress.questionsFraction',
        args: <String, Object?>{'done': done, 'total': total},
      );
      String wFrac(int done, int total) => AppLocalizations.current.tr(
        'learning.progress.wordsFraction',
        args: <String, Object?>{'done': done, 'total': total},
      );
      final String mon = AppLocalizations.current.tr('learning.progress.weekdayMon');
      final String tue = AppLocalizations.current.tr('learning.progress.weekdayTue');
      final String wed = AppLocalizations.current.tr('learning.progress.weekdayWed');
      final String thu = AppLocalizations.current.tr('learning.progress.weekdayThu');
      final String fri = AppLocalizations.current.tr('learning.progress.weekdayFri');
      final String sat = AppLocalizations.current.tr('learning.progress.weekdaySat');
      final String sun = AppLocalizations.current.tr('learning.progress.weekdaySun');
      return {
        'READING': [
          ProgressTrendPoint(
            id: 's-r1',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendR1'),
            score: 76,
            rawDisplay: qFrac(15, 20),
            dateShort: '14/11',
            weekdayLabel: sat,
          ),
          ProgressTrendPoint(
            id: 's-r2',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendR2'),
            score: 80,
            rawDisplay: qFrac(16, 20),
            dateShort: '20/11',
            weekdayLabel: fri,
          ),
          ProgressTrendPoint(
            id: 's-r3',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendR3'),
            score: 82,
            rawDisplay: qFrac(16, 20),
            dateShort: '26/11',
            weekdayLabel: thu,
          ),
          ProgressTrendPoint(
            id: 's-r4',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendR4'),
            score: 85,
            rawDisplay: qFrac(17, 20),
            dateShort: '01/12',
            weekdayLabel: tue,
          ),
          ProgressTrendPoint(
            id: 's-r5',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendR5'),
            score: 88,
            rawDisplay: qFrac(9, 10),
            dateShort: '03/12',
            weekdayLabel: thu,
          ),
        ],
        'GRAMMAR': [
          ProgressTrendPoint(
            id: 's-g1',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendG1'),
            score: 72,
            rawDisplay: qFrac(7, 10),
            dateShort: '16/11',
            weekdayLabel: mon,
          ),
          ProgressTrendPoint(
            id: 's-g2',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendG2'),
            score: 76,
            rawDisplay: qFrac(8, 10),
            dateShort: '22/11',
            weekdayLabel: sun,
          ),
          ProgressTrendPoint(
            id: 's-g3',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendG3'),
            score: 78,
            rawDisplay: qFrac(8, 10),
            dateShort: '28/11',
            weekdayLabel: sat,
          ),
          ProgressTrendPoint(
            id: 's-g4',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendG4'),
            score: 84,
            rawDisplay: qFrac(10, 12),
            dateShort: '02/12',
            weekdayLabel: wed,
          ),
        ],
        'LISTENING': [
          ProgressTrendPoint(
            id: 's-l1',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendL1'),
            score: 62,
            rawDisplay: qFrac(6, 10),
            dateShort: '15/11',
            weekdayLabel: sun,
          ),
          ProgressTrendPoint(
            id: 's-l2',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendL2'),
            score: 65,
            rawDisplay: qFrac(13, 20),
            dateShort: '21/11',
            weekdayLabel: sat,
          ),
          ProgressTrendPoint(
            id: 's-l3',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendL3'),
            score: 74,
            rawDisplay: qFrac(7, 10),
            dateShort: '27/11',
            weekdayLabel: fri,
          ),
        ],
        'VOCABULARY': [
          ProgressTrendPoint(
            id: 's-v1',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendV1'),
            score: 60,
            rawDisplay: wFrac(6, 10),
            dateShort: '18/11',
            weekdayLabel: wed,
          ),
          ProgressTrendPoint(
            id: 's-v2',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendV2'),
            score: 75,
            rawDisplay: wFrac(9, 12),
            dateShort: '25/11',
            weekdayLabel: wed,
          ),
          ProgressTrendPoint(
            id: 's-v3',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendV3'),
            score: 85,
            rawDisplay: wFrac(17, 20),
            dateShort: '02/12',
            weekdayLabel: wed,
          ),
        ],
        'WRITING': [
          ProgressTrendPoint(
            id: 's-w1',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendW1'),
            score: 70,
            rawDisplay: '7.0/10 AI',
            dateShort: '13/11',
            weekdayLabel: fri,
          ),
          ProgressTrendPoint(
            id: 's-w2',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendW2'),
            score: 74,
            rawDisplay: '7.4/10 AI',
            dateShort: '19/11',
            weekdayLabel: thu,
          ),
          ProgressTrendPoint(
            id: 's-w3',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendW3'),
            score: 82,
            rawDisplay: '8.2/10 AI',
            dateShort: '30/11',
            weekdayLabel: mon,
          ),
        ],
        'SPEAKING': [
          ProgressTrendPoint(
            id: 's-s1',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendS1'),
            score: 68,
            rawDisplay: '6.8/10 AI',
            dateShort: '12/11',
            weekdayLabel: thu,
          ),
          ProgressTrendPoint(
            id: 's-s2',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendS2'),
            score: 73,
            rawDisplay: '7.3/10 AI',
            dateShort: '24/11',
            weekdayLabel: tue,
          ),
          ProgressTrendPoint(
            id: 's-s3',
            title: AppLocalizations.current.tr('learning.progress.sampleTrendS3'),
            score: 76,
            rawDisplay: '7.6/10 AI',
            dateShort: '29/11',
            weekdayLabel: sun,
          ),
        ],
      };
    }

    final rawMap = ext?['trendBySkill'] as Map?;
    final result = <String, List<ProgressTrendPoint>>{};
    if (rawMap != null) {
      for (final key in const [
        'READING',
        'GRAMMAR',
        'LISTENING',
        'VOCABULARY',
        'WRITING',
        'SPEAKING',
      ]) {
        final rows = learningItems(rawMap[key]);
        result[key] = [
          for (final row in rows)
            () {
              final rawDate = row['date'] as String? ?? '';
              final dt = DateTime.tryParse(rawDate);
              return ProgressTrendPoint(
                id: row['id']?.toString() ?? '',
                title: (row['title'] as String?)?.trim().isNotEmpty == true
                    ? (row['title'] as String).trim()
                    : progressSkillThemeFor(key).fullName,
                score: ((row['score'] as num?)?.round() ?? 0).clamp(0, 100),
                rawDisplay: (row['rawDisplay'] as String?)?.trim() ?? '',
                dateShort: dt != null ? _shortDate(dt) : rawDate,
                weekdayLabel: dt != null ? _weekdayOf(dt) : '',
                cefrLevel: row['cefrLevel'] as String?,
              );
            }(),
        ];
      }
    }

    // Fallback trends for Reading / Grammar / Listening / Vocabulary from /learning/history
    for (final kind in const [
      'READING',
      'GRAMMAR',
      'LISTENING',
      'VOCABULARY',
    ]) {
      if ((result[kind] ?? const []).isNotEmpty) continue;
      final matched = learningEntries
          .where((e) => e.kind == kind && e.score100 != null)
          .take(6)
          .toList()
          .reversed
          .toList();
      if (matched.isNotEmpty) {
        result[kind] = [
          for (final m in matched)
            ProgressTrendPoint(
              id: m.id,
              title: m.title,
              score: m.score100!,
              rawDisplay: (m.correctCount != null && m.totalQuestions != null)
                  ? AppLocalizations.current.tr(
                      'learning.progress.questionsFraction',
                      args: <String, Object?>{
                        'done': m.correctCount,
                        'total': m.totalQuestions,
                      },
                    )
                  : '',
              dateShort: m.submittedAt != null
                  ? _shortDate(m.submittedAt!)
                  : '',
              weekdayLabel: m.submittedAt != null
                  ? _weekdayOf(m.submittedAt!)
                  : '',
              cefrLevel: m.cefrLevel,
            ),
        ];
      }
    }

    // Fallback trend for Vocabulary from recentActivities if trendBySkill lacked VOCABULARY
    if ((result['VOCABULARY'] ?? const []).isEmpty) {
      final vocabRows = learningItems(ext?['recentActivities'])
          .where(
            (r) =>
                (r['skillKey'] as String? ?? '').trim().toUpperCase() ==
                'VOCABULARY',
          )
          .toList(growable: false);
      final parsedVocab = <ProgressTrendPoint>[];
      for (final row in vocabRows) {
        final scoreText = (row['scoreText'] as String? ?? '').trim();
        int? score100;
        String rawDisplay = '';
        final frac = RegExp(r'^(\d+)\s*/\s*(\d+)$').firstMatch(scoreText);
        final pct = RegExp(r'^(\d+)%$').firstMatch(scoreText);
        if (frac != null) {
          final done = int.tryParse(frac.group(1)!) ?? 0;
          final total = int.tryParse(frac.group(2)!) ?? 0;
          if (total > 0) {
            score100 = ((done * 100) / total).round().clamp(0, 100);
            rawDisplay = AppLocalizations.current.tr(
              'learning.progress.wordsFraction',
              args: <String, Object?>{'done': done, 'total': total},
            );
          }
        } else if (pct != null) {
          score100 = (int.tryParse(pct.group(1)!) ?? 0).clamp(0, 100);
          rawDisplay = '$score100%';
        }
        if (score100 == null) continue;
        final rawDate = row['date'] as String? ?? '';
        final dt =
            _parseVietnamDateTime(row['submittedAt'] ?? rawDate) ??
            DateTime.tryParse(rawDate);
        parsedVocab.add(
          ProgressTrendPoint(
            id: row['id']?.toString() ?? '',
            title: (row['title'] as String?)?.trim().isNotEmpty == true
                ? (row['title'] as String).trim()
                : AppLocalizations.current.tr('learning.progress.vocabReviewFallback'),
            score: score100,
            rawDisplay: rawDisplay,
            dateShort: dt != null ? _shortDate(dt) : rawDate,
            weekdayLabel: dt != null ? _weekdayOf(dt) : '',
            cefrLevel: row['cefrLevel'] as String?,
          ),
        );
        if (parsedVocab.length >= 6) break;
      }
      if (parsedVocab.isNotEmpty) {
        result['VOCABULARY'] = parsedVocab.reversed.toList(growable: false);
      }
    }

    // Fallback trend for Speaking
    if ((result['SPEAKING'] ?? const []).isEmpty) {
      final matched = speakingEntries
          .where((e) => e.score100 != null)
          .take(6)
          .toList()
          .reversed
          .toList();
      if (matched.isNotEmpty) {
        result['SPEAKING'] = [
          for (final s in matched)
            ProgressTrendPoint(
              id: s.id,
              title: s.title,
              score: s.score100!,
              rawDisplay: '${s.score100}% AI',
              dateShort: s.submittedAt != null
                  ? _shortDate(s.submittedAt!)
                  : '',
              weekdayLabel: s.submittedAt != null
                  ? _weekdayOf(s.submittedAt!)
                  : '',
              cefrLevel: s.cefrLevel,
            ),
        ];
      }
    }

    // Reconciled local Writing trend using `overallScore` & real topic titles
    if ((result['WRITING'] ?? const []).isEmpty &&
        reconciledWriting.attempts.isNotEmpty) {
      final chronological = reconciledWriting.attempts
          .take(6)
          .toList()
          .reversed;
      result['WRITING'] = [
        for (final a in chronological)
          () {
            final hasRealDate = a.submittedAt.millisecondsSinceEpoch > 0;
            final dt = hasRealDate ? _toVietnamTime(a.submittedAt) : null;
            return ProgressTrendPoint(
              id: a.id,
              title: a.title,
              score: a.score100,
              rawDisplay: '${a.score10.toStringAsFixed(1)}/10 AI',
              dateShort: dt != null
                  ? _shortDate(dt)
                  : AppLocalizations.current.tr('learning.progress.recently'),
              weekdayLabel: dt != null ? _weekdayOf(dt) : '',
              cefrLevel: a.cefrLevel,
            );
          }(),
      ];
    }

    return result;
  }

  Map<String, CefrMilestoneSkillBreakdown> _resolveMilestoneSkillCounts(
    Json? ext,
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    if (_isSample) {
      return const {
        'A1': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 1, total: 5),
          listening: CefrSkillCount(done: 1, total: 3),
          reading: CefrSkillCount(done: 1, total: 4),
        ),
        'A2': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 6),
          listening: CefrSkillCount(done: 0, total: 4),
          reading: CefrSkillCount(done: 0, total: 4),
        ),
        'B1': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 7),
          listening: CefrSkillCount(done: 0, total: 5),
          reading: CefrSkillCount(done: 0, total: 6),
        ),
        'B2': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 5),
          listening: CefrSkillCount(done: 0, total: 4),
          reading: CefrSkillCount(done: 0, total: 4),
        ),
        'C1': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 3),
          listening: CefrSkillCount(done: 0, total: 2),
          reading: CefrSkillCount(done: 0, total: 2),
        ),
        'C2': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 2),
          listening: CefrSkillCount(done: 0, total: 1),
          reading: CefrSkillCount(done: 0, total: 1),
        ),
      };
    }

    final raw = ext?['milestoneSkillCounts'] as Map?;
    if (raw == null || raw.isEmpty) return const {};
    final out = <String, CefrMilestoneSkillBreakdown>{};
    for (final level in _cefrOrder) {
      final bucket = raw[level] as Map?;
      if (bucket == null) continue;
      final bool locked = _isMilestoneLocked(level, milestones, startRank);
      CefrSkillCount readSkill(String k) {
        final m = bucket[k] as Map?;
        return CefrSkillCount(
          done: locked ? 0 : ((m?['done'] as num?)?.toInt() ?? 0),
          total: (m?['total'] as num?)?.toInt() ?? 0,
        );
      }

      out[level] = CefrMilestoneSkillBreakdown(
        grammar: readSkill('GRAMMAR'),
        listening: readSkill('LISTENING'),
        reading: readSkill('READING'),
      );
    }
    return out;
  }

  List<ProgressActivityItem> _resolveRecentActivities(
    Json? progress,
    Json? ext,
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
    List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    ReconciledWritingProgress reconciledWriting,
  ) {
    if (_isSample) {
      return [
        ProgressActivityItem(
          id: 'sample-1',
          skillKey: 'READING',
          title: AppLocalizations.current.tr('learning.progress.sampleAct1'),
          dateShort: '03/12',
          scoreText: '88%',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-2',
          skillKey: 'VOCABULARY',
          title: AppLocalizations.current.tr('learning.progress.sampleAct2'),
          dateShort: '03/12',
          scoreText: '14/15',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-3',
          skillKey: 'GRAMMAR',
          title: AppLocalizations.current.tr('learning.progress.sampleAct3'),
          dateShort: '02/12',
          scoreText: '84%',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-4',
          skillKey: 'WRITING',
          title: AppLocalizations.current.tr('learning.progress.sampleTrendW3'),
          dateShort: '30/11',
          scoreText: '8.2',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-5',
          skillKey: 'SPEAKING',
          title: AppLocalizations.current.tr('learning.progress.sampleTrendS3'),
          dateShort: '29/11',
          scoreText: '76%',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-6',
          skillKey: 'LISTENING',
          title: AppLocalizations.current.tr('learning.progress.sampleAct6'),
          dateShort: '27/11',
          scoreText: '74%',
          cefrLevel: 'A1',
        ),
      ];
    }

    final merged = <({int sortMs, int order, ProgressActivityItem item})>[];
    final seenIds = <String>{};
    final seenSignatures = <String>{};
    var orderCounter = 0;

    void addCandidate(ProgressActivityItem item, DateTime? sortDt) {
      final idKey = item.id.trim();
      final sigKey =
          '${item.skillKey.toUpperCase()}|${item.title.trim().toLowerCase()}|${item.dateShort.trim()}';
      if (idKey.isNotEmpty && seenIds.contains(idKey)) return;
      if (seenSignatures.contains(sigKey)) return;
      if (idKey.isNotEmpty) seenIds.add(idKey);
      seenSignatures.add(sigKey);
      merged.add((
        sortMs: sortDt?.millisecondsSinceEpoch ?? 0,
        order: orderCounter++,
        item: item,
      ));
    }

    final extRows = learningItems(ext?['recentActivities']);
    for (final row in extRows) {
      final rawDate = row['date'] as String? ?? '';
      final rawSubmitted = row['submittedAt'] as String?;
      final dt = _parseVietnamDateTime(rawSubmitted ?? rawDate);
      final dateOnly = DateTime.tryParse(rawDate);
      final key = (row['skillKey'] as String? ?? 'READING').toUpperCase();
      addCandidate(
        ProgressActivityItem(
          id: row['id']?.toString() ?? '',
          skillKey: key,
          title: (row['title'] as String?)?.trim().isNotEmpty == true
              ? (row['title'] as String).trim()
              : progressSkillThemeFor(key).fullName,
          dateShort: dateOnly != null
              ? _shortDate(dateOnly)
              : (dt != null ? _shortDate(dt) : rawDate),
          scoreText: (row['scoreText'] as String?)?.trim() ?? '',
          cefrLevel: (row['cefrLevel'] as String?)?.trim(),
          timestamp: dt,
        ),
        dt,
      );
    }

    // Client fallback: /learning/history completed lessons (Reading/Listening/Grammar/Vocab)
    for (final e in learningEntries) {
      final scoreText =
          (e.correctCount != null &&
              e.totalQuestions != null &&
              e.totalQuestions! > 0)
          ? '${e.correctCount}/${e.totalQuestions}'
          : (e.score100 != null
                ? '${e.score100}%'
                : AppLocalizations.current.tr('learning.progress.completed'));
      addCandidate(
        ProgressActivityItem(
          id: e.id,
          skillKey: e.kind,
          title: e.title,
          dateShort: e.submittedAt != null ? _shortDate(e.submittedAt!) : '',
          scoreText: scoreText,
          cefrLevel: e.cefrLevel,
          timestamp: e.submittedAt,
        ),
        e.submittedAt,
      );
    }

    // Immediate fallback from GET /learning/progress['latestResults'] before /learning/history arrives
    for (final row in learningItems(progress?['latestResults'])) {
      final kind = (row['kind'] as String? ?? '').trim().toUpperCase();
      if (kind.isEmpty) continue;
      final dt = _parseVietnamDateTime(row['submittedAt']);
      final correct = (row['correctCount'] as num?)?.toInt();
      final total = (row['totalQuestions'] as num?)?.toInt();
      final ratio = (row['scoreRatio'] as num?)?.toDouble();
      final scoreText = (correct != null && total != null && total > 0)
          ? '$correct/$total'
          : (ratio != null ? '${(ratio * 100).round().clamp(0, 100)}%' : '');
      final rawTitle = (row['lessonTitle'] as String?)?.trim() ?? '';
      addCandidate(
        ProgressActivityItem(
          id: 'latest-$kind',
          skillKey: kind,
          title: rawTitle.isNotEmpty
              ? rawTitle
              : progressSkillThemeFor(kind).fullName,
          dateShort: dt != null ? _shortDate(dt) : '',
          scoreText: scoreText,
          timestamp: dt,
        ),
        dt,
      );
    }

    // Client fallback: Speaking history & conversations
    for (final s in speakingEntries) {
      addCandidate(
        ProgressActivityItem(
          id: s.id,
          skillKey: 'SPEAKING',
          title: s.title,
          dateShort: s.submittedAt != null ? _shortDate(s.submittedAt!) : '',
          scoreText: s.score100 != null
              ? '${s.score100}%'
              : AppLocalizations.current.tr('learning.progress.completed'),
          cefrLevel: s.cefrLevel,
          timestamp: s.submittedAt,
        ),
        s.submittedAt,
      );
    }

    // Local reconciled Writing submissions (with real overallScore & Vietnamese titles)
    for (final a in reconciledWriting.attempts) {
      final hasRealDate = a.submittedAt.millisecondsSinceEpoch > 0;
      final dt = hasRealDate ? _toVietnamTime(a.submittedAt) : null;
      addCandidate(
        ProgressActivityItem(
          id: 'writing:${a.id}',
          skillKey: 'WRITING',
          title: a.title,
          dateShort: dt != null
              ? _shortDate(dt)
              : AppLocalizations.current.tr('learning.progress.recently'),
          scoreText: '${a.score10.toStringAsFixed(1)}/10',
          cefrLevel: a.cefrLevel,
          timestamp: dt,
        ),
        dt,
      );
    }

    if (extRows.isEmpty || merged.length > extRows.length) {
      merged.sort((a, b) {
        final cmp = b.sortMs.compareTo(a.sortMs);
        return cmp != 0 ? cmp : a.order.compareTo(b.order);
      });
    }
    return [for (final entry in merged) entry.item];
  }

}
