part of 'progress_dashboard.dart';

extension _ProgressDashboardCalendarData on _ProgressDashboardState {
  String _pad2(int n) => n < 10 ? '0$n' : '$n';

  String _isoDate(DateTime dt) =>
      '${dt.year}-${_pad2(dt.month)}-${_pad2(dt.day)}';

  String _shortDate(DateTime dt) => '${_pad2(dt.day)}/${_pad2(dt.month)}';

  String _weekdayOf(DateTime dt) =>
      _weekdayLabels[(dt.weekday - 1).clamp(0, 6)];

  String _resolveTargetCefr(String activeCefr, Json? progress) {
    final explicit = widget.targetCefr?.trim().toUpperCase();
    if (explicit != null && _cefrOrder.contains(explicit)) return explicit;
    final fromProgress = (progress?['targetCefr'] as String?)
        ?.trim()
        .toUpperCase();
    if (fromProgress != null && _cefrOrder.contains(fromProgress)) {
      return fromProgress;
    }
    final idx = _cefrOrder.indexOf(activeCefr.toUpperCase());
    if (idx >= 0 && idx + 1 < _cefrOrder.length) return _cefrOrder[idx + 1];
    return activeCefr;
  }

  int _targetScoreFor(String targetCefr) => switch (targetCefr.toUpperCase()) {
    'A1' || 'A2' => 75,
    'B1' || 'B2' => 80,
    _ => 90,
  };

  Widget _initialAvatarCircle(String initial) => Container(
    width: 48,
    height: 48,
    decoration: const BoxDecoration(
      color: ProgressPalette.emerald50,
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: Text(
      initial,
      style: designHeading(
        19,
        color: ProgressPalette.emerald700,
      ).copyWith(fontWeight: FontWeight.w700),
    ),
  );

  Widget _buildHeaderAvatar() {
    final trimmed = widget.avatarUrl?.trim() ?? '';
    final name = widget.displayName.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'L';
    final avatarCacheWidth =
        (48 *
                (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0).clamp(
                  1.0,
                  3.0,
                ))
            .round();
    return Container(
      width: 52,
      height: 52,
      padding: AppSpacing.all2,
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        boxShadow: AppShadows.single(
          color: AppColors.emeraldMist18,
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ),
      child: ClipOval(
        child: trimmed.isNotEmpty
            ? Image.network(
                trimmed,
                width: 48,
                height: 48,
                cacheWidth: avatarCacheWidth,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initialAvatarCircle(initial),
              )
            : _initialAvatarCircle(initial),
      ),
    );
  }

  List<CefrMilestoneEntry> _withComputedStatuses(
    List<(String level, int completed, int total)> buckets,
    int startRank,
  ) {
    final bool hasLessonsAtOrAboveStart = [
      for (int i = startRank; i < buckets.length; i++) i,
    ].any((i) => buckets[i].$3 > 0);
    bool chainUnlocked = true;
    final out = <CefrMilestoneEntry>[];

    for (int i = 0; i < buckets.length; i++) {
      final (level, rawCompleted, total) = buckets[i];
      if (i < startRank) {
        final String status = total > 0 && rawCompleted >= total
            ? 'COMPLETED'
            : 'UPCOMING';
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: rawCompleted,
            totalLessons: total,
            status: status,
          ),
        );
        continue;
      }

      if (!chainUnlocked) {
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: 0,
            totalLessons: total,
            status: 'UPCOMING',
          ),
        );
        continue;
      }

      if (total > 0) {
        if (rawCompleted >= total) {
          out.add(
            CefrMilestoneEntry(
              cefrLevel: level,
              completedLessonCount: rawCompleted,
              totalLessons: total,
              status: 'COMPLETED',
            ),
          );
        } else {
          chainUnlocked = false;
          out.add(
            CefrMilestoneEntry(
              cefrLevel: level,
              completedLessonCount: rawCompleted,
              totalLessons: total,
              status: 'IN_PROGRESS',
            ),
          );
        }
      } else if (!hasLessonsAtOrAboveStart && i == startRank) {
        chainUnlocked = false;
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: 0,
            totalLessons: 0,
            status: 'IN_PROGRESS',
          ),
        );
      } else {
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: 0,
            totalLessons: 0,
            status: 'UPCOMING',
          ),
        );
      }
    }
    return out;
  }

  List<CefrMilestoneEntry> _resolveMilestones(Json? progress, int startRank) {
    if (_isSample) {
      return _withComputedStatuses(const [
        ('A1', 3, 12),
        ('A2', 0, 14),
        ('B1', 0, 18),
        ('B2', 0, 13),
        ('C1', 0, 7),
        ('C2', 0, 4),
      ], startRank);
    }
    final List<Json> rawMilestones = learningItems(progress?['milestones']);
    if (rawMilestones.isNotEmpty) {
      final Map<String, Json> byLevel = {
        for (final m in rawMilestones)
          if (m['cefrLevel'] is String) m['cefrLevel'] as String: m,
      };
      return _withComputedStatuses([
        for (final level in _cefrOrder)
          (
            level,
            (byLevel[level]?['completedLessonCount'] as num?)?.toInt() ?? 0,
            (byLevel[level]?['totalLessons'] as num?)?.toInt() ?? 0,
          ),
      ], startRank);
    }
    final List<Json> units = learningItems(progress?['units']);
    final Map<String, int> totals = {for (final l in _cefrOrder) l: 0};
    final Map<String, int> completed = {for (final l in _cefrOrder) l: 0};
    final String fallbackLevel = _cefrOrder[startRank.clamp(0, 5)];
    for (final unit in units) {
      final String? rawLevel = unit['cefrLevel'] as String?;
      final String level = _cefrOrder.contains(rawLevel)
          ? rawLevel!
          : fallbackLevel;
      totals[level] =
          totals[level]! + ((unit['totalLessons'] as num?)?.toInt() ?? 0);
      completed[level] =
          completed[level]! +
          ((unit['completedLessonCount'] as num?)?.toInt() ?? 0);
    }
    return _withComputedStatuses([
      for (final level in _cefrOrder)
        (level, completed[level]!, totals[level]!),
    ], startRank);
  }

  int? _firstIncompleteMilestoneRank(
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    for (final m in milestones) {
      final int rank = GrammarController.cefrRank(m.cefrLevel);
      if (rank < startRank) continue;
      final bool completed =
          m.status == 'COMPLETED' ||
          (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);
      if (m.status == 'IN_PROGRESS' || (m.totalLessons > 0 && !completed)) {
        return rank;
      }
    }
    return null;
  }

  bool _isMilestoneLocked(
    String cefr,
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    final int? firstIncomplete = _firstIncompleteMilestoneRank(
      milestones,
      startRank,
    );
    if (firstIncomplete == null) return false;
    final int rank = GrammarController.cefrRank(cefr);
    return rank > firstIncomplete;
  }

  CefrMilestoneEntry _resolveActiveMilestone(
    List<CefrMilestoneEntry> all,
    int startRank,
  ) {
    final List<CefrMilestoneEntry> fromStart = all
        .where((m) => GrammarController.cefrRank(m.cefrLevel) >= startRank)
        .toList();
    for (final m in fromStart) {
      if (m.totalLessons > 0 && m.completedLessonCount < m.totalLessons) {
        return m;
      }
    }
    final List<CefrMilestoneEntry> populatedFromStart = fromStart
        .where((m) => m.totalLessons > 0)
        .toList();
    if (populatedFromStart.isNotEmpty) {
      return populatedFromStart.last;
    }
    return fromStart.isNotEmpty ? fromStart.first : all.first;
  }

  int _defaultGoalMinutes(Json? progress) {
    final today = progress?['today'] as Map?;
    final prefs = widget.daily?.preferences;
    return ((today?['dailyGoalMinutes'] ??
                    today?['goalMinutes'] ??
                    prefs?['dailyGoalMinutes'] ??
                    prefs?['dailyTargetMinutes'])
                as num?)
            ?.toInt() ??
        15;
  }

  Map<String, int> _resolveKnownActivitiesByDate(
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
    if (_isSample) return const <String, int>{};

    final counts = <String, int>{};
    final seenIds = <String>{};
    final seenSignatures = <String>{};

    void record(String id, String skillKey, String title, DateTime? dt) {
      if (dt == null) return;
      final dateKey = _isoDate(dt);
      final dateShort = _shortDate(dt);
      final idKey = id.trim();
      final sigKey =
          '${skillKey.toUpperCase()}|${title.trim().toLowerCase()}|$dateShort';
      if (idKey.isNotEmpty && seenIds.contains(idKey)) return;
      if (seenSignatures.contains(sigKey)) return;
      if (idKey.isNotEmpty) seenIds.add(idKey);
      seenSignatures.add(sigKey);
      counts[dateKey] = (counts[dateKey] ?? 0) + 1;
    }

    for (final row in learningItems(ext?['recentActivities'])) {
      final rawDate = row['date'] as String? ?? '';
      final rawSubmitted = row['submittedAt'] as String?;
      final dt =
          _parseVietnamDateTime(rawSubmitted ?? rawDate) ??
          DateTime.tryParse(rawDate);
      final key = (row['skillKey'] as String? ?? 'READING').toUpperCase();
      final title = (row['title'] as String?)?.trim().isNotEmpty == true
          ? (row['title'] as String).trim()
          : progressSkillThemeFor(key).fullName;
      record(row['id']?.toString() ?? '', key, title, dt);
    }

    for (final e in learningEntries) {
      record(e.id, e.kind, e.title, e.submittedAt);
    }

    for (final s in speakingEntries) {
      record(s.id, 'SPEAKING', s.title, s.submittedAt);
    }

    for (final a in reconciledWriting.attempts) {
      final hasRealDate = a.submittedAt.millisecondsSinceEpoch > 0;
      final dt = hasRealDate ? _toVietnamTime(a.submittedAt) : null;
      record('writing:${a.id}', 'WRITING', a.title, dt);
    }

    return counts;
  }

  ({
    List<ProgressDayEntry> days28,
    int leadingSpacers,
    int trailingSpacers,
    int activeDays28,
    int trackedDays28,
    String? firstTrackedDateShort,
  })
  _resolveDays28(
    Json? progress,
    Json? ext,
    Map<String, int> knownActivitiesByDate,
  ) {
    final int fallbackGoal = _defaultGoalMinutes(progress);

    ({
      List<ProgressDayEntry> days28,
      int leadingSpacers,
      int trailingSpacers,
      int activeDays28,
      int trackedDays28,
      String? firstTrackedDateShort,
    })
    summarize(List<ProgressDayEntry> cells, DateTime firstDate) {
      final lead = firstDate.weekday - 1;
      final rem = (lead + cells.length) % 7;
      final trail = rem == 0 ? 0 : 7 - rem;
      final activeCount = cells
          .where((c) => c.hasActivity || c.minutes > 0)
          .length;
      final trackedCount = cells
          .where((c) => c.measured || c.hasActivity || c.minutes > 0)
          .length;
      String? firstTrackedDateShort;
      for (final c in cells) {
        if (c.measured || c.hasActivity || c.minutes > 0) {
          firstTrackedDateShort = c.dateShort;
          break;
        }
      }
      return (
        days28: cells,
        leadingSpacers: lead,
        trailingSpacers: trail,
        activeDays28: activeCount,
        trackedDays28: trackedCount,
        firstTrackedDateShort: firstTrackedDateShort,
      );
    }

    if (_isSample) {
      final today = vietnamNow();
      final DateTime anchor = DateTime(today.year, today.month, today.day);
      const sampleMins = [
        18,
        0,
        22,
        0,
        12,
        20,
        0,
        15,
        20,
        0,
        18,
        25,
        16,
        0,
        16,
        0,
        18,
        20,
        24,
        22,
        18,
        18,
        22,
        12,
        25,
        11,
        32,
        18,
      ];
      const sampleLessons = [
        2,
        0,
        2,
        0,
        1,
        1,
        0,
        1,
        2,
        0,
        2,
        2,
        2,
        0,
        1,
        0,
        2,
        2,
        2,
        2,
        2,
        2,
        2,
        1,
        3,
        1,
        3,
        2,
      ];
      final cells = <ProgressDayEntry>[];
      for (var i = 0; i < 28; i++) {
        final dt = anchor.subtract(Duration(days: 27 - i));
        final mins = sampleMins[i];
        cells.add(
          ProgressDayEntry(
            date: _isoDate(dt),
            weekdayLabel: _weekdayOf(dt),
            dateShort: _shortDate(dt),
            dayNum: dt.day,
            minutes: mins,
            goalMinutes: 15,
            goalMet: mins >= 15,
            lessons: sampleLessons[i],
            measured: true,
            hasActivity: mins > 0,
            isToday: i == 27,
          ),
        );
      }
      final firstDate = anchor.subtract(const Duration(days: 27));
      return summarize(cells, firstDate);
    }

    final rawExtDays = learningItems(ext?['days28']);
    if (rawExtDays.isNotEmpty) {
      final cells = <ProgressDayEntry>[];
      DateTime? firstDate;
      for (var i = 0; i < rawExtDays.length; i++) {
        final d = rawExtDays[i];
        final rawDate = d['date'] as String? ?? '';
        final dt =
            DateTime.tryParse(rawDate) ??
            vietnamNow().subtract(Duration(days: rawExtDays.length - 1 - i));
        firstDate ??= dt;
        final key = _isoDate(dt);
        final secs = (d['activeSeconds'] as num?)?.toInt() ?? 0;
        final mins = secs > 0 ? math.max(1, (secs / 60).round()) : 0;
        final goal = (d['dailyGoalMinutes'] as num?)?.toInt() ?? fallbackGoal;
        final lessons = (d['completedLessonCount'] as num?)?.toInt() ?? 0;
        final int extraCount = knownActivitiesByDate[key] ?? 0;
        final int effectiveLessons = math.max(lessons, extraCount);
        final measured = d['timeMeasured'] != false;
        final goalMet =
            d['goalMet'] == true || (measured && mins >= goal && mins > 0);
        final hasActivity =
            d['hasActivity'] == true ||
            mins > 0 ||
            secs > 0 ||
            effectiveLessons > 0 ||
            goalMet;
        cells.add(
          ProgressDayEntry(
            date: rawDate.isNotEmpty ? rawDate : key,
            weekdayLabel: _weekdayOf(dt),
            dateShort: _shortDate(dt),
            dayNum: dt.day,
            minutes: mins,
            goalMinutes: goal,
            goalMet: goalMet,
            lessons: effectiveLessons,
            measured: measured,
            hasActivity: hasActivity,
            isToday: i == rawExtDays.length - 1,
            activeSeconds: secs,
          ),
        );
      }
      return summarize(cells, firstDate ?? vietnamNow());
    }

    // Fallback: build 28 days anchored at progress['today']['date'] or vietnamNow()
    final rawTodayDate = (progress?['today'] as Map?)?['date'] as String?;
    final parsedAnchor = rawTodayDate != null
        ? DateTime.tryParse(rawTodayDate)
        : null;
    final vn = vietnamNow();
    final anchor = parsedAnchor ?? DateTime(vn.year, vn.month, vn.day);
    final rawLegacyDays = learningItems(progress?['days']);
    final Map<String, Json> byDate = {
      for (final d in rawLegacyDays)
        if (d['date'] is String) d['date'] as String: d,
    };
    String? earliestMeasured;
    for (final d in rawLegacyDays) {
      final date = d['date'] as String?;
      if (date == null) continue;
      if (d['timeMeasured'] == true) {
        if (earliestMeasured == null || date.compareTo(earliestMeasured) < 0) {
          earliestMeasured = date;
        }
      }
    }

    final cells = <ProgressDayEntry>[];
    for (var i = 0; i < 28; i++) {
      final dt = anchor.subtract(Duration(days: 27 - i));
      final key = _isoDate(dt);
      final row = byDate[key];
      final secs = (row?['activeSeconds'] as num?)?.toInt() ?? 0;
      final explicitMins = (row?['activeMinutes'] as num?)?.toInt();
      final mins = explicitMins != null && explicitMins > 0
          ? explicitMins
          : (secs > 0 ? math.max(1, (secs / 60).round()) : (explicitMins ?? 0));
      final goal =
          (row?['dailyGoalMinutes'] as num? ?? row?['goalMinutes'] as num?)
              ?.toInt() ??
          fallbackGoal;
      final lessons = (row?['completedLessonCount'] as num?)?.toInt() ?? 0;
      final int extraCount = knownActivitiesByDate[key] ?? 0;
      final int effectiveLessons = math.max(lessons, extraCount);
      final bool measured = row != null
          ? row['timeMeasured'] != false
          : (earliestMeasured != null && key.compareTo(earliestMeasured) >= 0);
      final bool goalMet =
          row?['goalMet'] == true ||
          row?['metGoal'] == true ||
          (measured && mins >= goal && mins > 0);
      final bool hasActivity =
          mins > 0 || secs > 0 || effectiveLessons > 0 || goalMet;
      cells.add(
        ProgressDayEntry(
          date: key,
          weekdayLabel: _weekdayOf(dt),
          dateShort: _shortDate(dt),
          dayNum: dt.day,
          minutes: mins,
          goalMinutes: goal,
          goalMet: goalMet,
          lessons: effectiveLessons,
          measured: measured,
          hasActivity: hasActivity,
          isToday: i == 27,
          activeSeconds: secs,
        ),
      );
    }
    final firstDate = anchor.subtract(const Duration(days: 27));
    return summarize(cells, firstDate);
  }

  String _formatCycleLabel(String startIso, String endIso, bool isLast) {
    if (isLast) return AppLocalizations.current.tr('learning.progress.last7Days');
    final s = DateTime.tryParse(startIso);
    final e = DateTime.tryParse(endIso);
    if (s == null || e == null) return endIso;
    if (s.month == e.month) {
      return '${_pad2(s.day)}–${_pad2(e.day)}/${_pad2(e.month)}';
    }
    return '${_pad2(s.day)}/${_pad2(s.month)}–${_pad2(e.day)}/${_pad2(e.month)}';
  }

  List<ProgressCycleEntry> _resolveWeeks4(
    List<ProgressDayEntry> days28,
    Json? ext,
  ) {
    final rawWeeks = learningItems(ext?['weeks4']);
    if (!_isSample && rawWeeks.isNotEmpty) {
      return [
        for (var i = 0; i < rawWeeks.length; i++)
          () {
            final w = rawWeeks[i];
            final startDate = w['startDate'] as String? ?? '';
            final endDate = w['endDate'] as String? ?? '';
            final secs = (w['activeSeconds'] as num?)?.toInt() ?? 0;
            final mins = secs > 0 ? math.max(1, (secs / 60).round()) : 0;
            final isLast = i == rawWeeks.length - 1;
            return ProgressCycleEntry(
              key: w['key'] as String? ?? 'W${i + 1}',
              label: _formatCycleLabel(startDate, endDate, isLast),
              rangeLabel: '$startDate–$endDate',
              minutes: mins,
              goalMinutes: (w['goalMinutes'] as num?)?.toInt() ?? 105,
              activeDays: (w['activeDays'] as num?)?.toInt() ?? 0,
              lessons: (w['completedLessonCount'] as num?)?.toInt() ?? 0,
              avgPerDay:
                  (w['avgMinutesPerDay'] as num?)?.toInt() ?? (mins ~/ 7),
            );
          }(),
      ];
    }

    // Group 28 days into 4 consecutive 7-day cycles
    final out = <ProgressCycleEntry>[];
    for (var w = 0; w < 4; w++) {
      final start = w * 7;
      if (start >= days28.length) break;
      final slice = days28.sublist(start, math.min(start + 7, days28.length));
      final mins = slice.fold<int>(0, (s, d) => s + d.minutes);
      final lessons = slice.fold<int>(0, (s, d) => s + d.lessons);
      final activeDays = slice
          .where((d) => d.hasActivity || d.minutes > 0)
          .length;
      final goalPerDay = slice.isNotEmpty ? slice.last.goalMinutes : 15;
      final isLast = w == 3;
      out.add(
        ProgressCycleEntry(
          key: 'W${w + 1}',
          label: _formatCycleLabel(slice.first.date, slice.last.date, isLast),
          rangeLabel: '${slice.first.dateShort}–${slice.last.dateShort}',
          minutes: mins,
          goalMinutes: goalPerDay * 7,
          activeDays: activeDays,
          lessons: lessons,
          avgPerDay: (mins / 7).round(),
        ),
      );
    }
    return out;
  }

  int _resolveAvgMinutes(
    Json? progress,
    List<ProgressDayEntry> days7,
    List<ProgressCycleEntry> weeks4,
  ) {
    if (_isSample) return 20;
    final totals = progress?['totals'] as Map?;
    if (totals?['averageStudyMinutes'] case final num m) return m.toInt();
    if (weeks4.isNotEmpty && weeks4.last.avgPerDay > 0) {
      return weeks4.last.avgPerDay;
    }
    final measured = days7.where((d) => d.measured).toList();
    if (measured.isEmpty) return 0;
    final sum = measured.fold<int>(0, (s, d) => s + d.minutes);
    return (sum / measured.length).round();
  }

  String? _recommendedReadingLabel(Json? reading) {
    if (reading == null) return null;
    final cefr = (reading['cefrLevel'] as String?)?.trim();
    if (cefr == null || cefr.isEmpty) return null;
    String arrow = '';
    if (reading['source'] == 'ADAPTIVE') {
      final previous = reading['previousCefr'] as String?;
      final rawAt = reading['changedAt'] as String?;
      if (previous != null && rawAt != null) {
        final changedAt = DateTime.tryParse(rawAt);
        if (changedAt != null &&
            DateTime.now().difference(changedAt).inDays.abs() <= 7) {
          final cIdx = _cefrOrder.indexOf(cefr);
          final pIdx = _cefrOrder.indexOf(previous);
          if (cIdx >= 0 && pIdx >= 0 && cIdx != pIdx) {
            arrow = cIdx > pIdx ? ' ↑' : ' ↓';
          }
        }
      }
    }
    return '$cefr$arrow';
  }

  ProgressVocabSrs _resolveVocabSrs() {
    if (_isSample) {
      return const ProgressVocabSrs(
        totalWords: 142,
        mastered: 86,
        learning: 38,
        due: 18,
        reviewedWords: 124,
        reviewedLast7: 54,
      );
    }
    final totals = widget.vocabularyController?.summary?['totals'] as Map?;
    final int rawTotal = (totals?['totalWords'] as num?)?.toInt() ?? 0;
    final int rawRemembered =
        (totals?['rememberedWords'] as num?)?.toInt() ?? 0;
    final int total = math.max(rawTotal, rawRemembered);
    final int mastered = rawRemembered.clamp(0, total);
    final int reviewed = (totals?['reviewedWords'] as num?)?.toInt() ?? 0;
    final int rawLearning =
        (totals?['learningWords'] as num?)?.toInt() ??
        math.max(0, reviewed - mastered);
    final int learning = rawLearning.clamp(0, math.max(0, total - mastered));
    final int due =
        ((totals?['dueWords'] as num?)?.toInt() ??
                (total - mastered - learning))
            .clamp(0, math.max(0, total - mastered - learning));
    return ProgressVocabSrs(
      totalWords: total,
      mastered: mastered,
      learning: learning,
      due: due,
      reviewedWords: reviewed,
    );
  }

}
