part of 'progress_dashboard.dart';

extension _ProgressDashboardActions on _ProgressDashboardState {
  void _openMilestoneDetail({
    required String cefr,
    required String startCefr,
    String? initialSkill,
    bool isMilestoneLocked = false,
    String? unlockRequirementCefr,
  }) {
    showCefrMilestoneDetailSheet(
      context: context,
      milestoneCefr: cefr,
      placementCefr: startCefr,
      learningController: widget.learning,
      grammarController: widget.grammarController,
      dailyController: widget.daily,
      vocabularyController: widget.vocabularyController,
      speakingController: widget.speakingController,
      writingService: widget.writingService,
      model: widget.model,
      onOpenVocabularyDeck: widget.onOpenVocabularyDeck,
      speakingPracticePageBuilder: widget.speakingPracticePageBuilder,
      initialSkill: initialSkill,
      isMilestoneLocked: isMilestoneLocked,
      unlockRequirementCefr: unlockRequirementCefr,
      onOpenLevelUp: cefr == startCefr ? widget.onOpenLevelUp : null,
      levelUpOverview: cefr == startCefr ? widget.levelUpOverview : null,
    );
  }

  void _handlePracticeSkill(
    String skillKey,
    String? skillCefr,
    String activeCefr,
    String startCefr,
  ) {
    if (widget.onOpenSkillPracticeWithLevel != null) {
      widget.onOpenSkillPracticeWithLevel!(skillKey, skillCefr);
      return;
    }
    if (widget.onOpenSkillPractice != null) {
      widget.onOpenSkillPractice!(skillKey);
      return;
    }
    if (skillKey == 'VOCABULARY' && widget.onReviewVocabulary != null) {
      widget.onReviewVocabulary!();
      return;
    }
    _openMilestoneDetail(
      cefr: skillCefr ?? activeCefr,
      startCefr: startCefr,
      initialSkill: skillKey,
    );
  }

  bool _isPlanItemCompleted(Json item) {
    if (item['completed'] == true) return true;
    final status = (item['status'] as String?)?.trim().toUpperCase();
    if (status == 'COMPLETED_TODAY' || status == 'COMPLETED') return true;
    final state = (item['state'] as String?)?.trim().toUpperCase();
    if (state == 'COMPLETED_TODAY' || state == 'COMPLETED') return true;
    return false;
  }

  String _suggestedSubtitle(String skillKey, {int? minutes, String? fallback}) {
    final skillName = progressSkillThemeFor(skillKey).fullName;
    if (minutes != null && minutes > 0) {
      return AppLocalizations.current.tr(
        'learning.progress.skillMinutes',
        args: <String, Object?>{'skill': skillName, 'minutes': minutes},
      );
    }
    if (fallback != null && fallback.trim().isNotEmpty) {
      return '$skillName · ${fallback.trim()}';
    }
    return skillName;
  }

  WritingPracticeItem? _resolveWritingItemForPlan({
    String? lessonId,
    String? externalId,
    String? rawTitle,
    String? hintCefr,
  }) {
    return WritingPracticeItem.resolveMatchingItem(
      itemId: lessonId,
      externalId: externalId,
      rawTitleOrPrompt: rawTitle,
      cefrLevel: hintCefr,
      candidates: _fetchedWritingItems,
    );
  }

  String? _resolvePlanItemCefr(Json item) {
    final explicit = (item['cefrLevel'] as String?)?.trim().toUpperCase();
    if (explicit != null && _cefrOrder.contains(explicit)) return explicit;
    final kind = (item['kind'] as String? ?? '').trim().toUpperCase();
    final rawLessonId =
        (item['lessonId'] as String?)?.trim() ??
        (item['id'] as String?)?.trim();
    final rawTitle = (item['title'] as String?)?.trim() ?? '';
    if (kind == 'WRITING') {
      final matched = _resolveWritingItemForPlan(
        lessonId: rawLessonId,
        externalId: (item['externalId'] as String?)?.trim(),
        rawTitle: rawTitle,
      );
      final matchedCefr = matched?.cefrLevel.trim().toUpperCase();
      if (matchedCefr != null && _cefrOrder.contains(matchedCefr)) {
        return matchedCefr;
      }
    }
    if (rawLessonId != null && rawLessonId.isNotEmpty) {
      final lessons = widget.learning?.lessons ?? const <LearningLesson>[];
      final matchedLesson = lessons
          .where((l) => l.id.trim() == rawLessonId)
          .firstOrNull;
      final matchedCefr = matchedLesson?.cefrLevel?.trim().toUpperCase();
      if (matchedCefr != null && _cefrOrder.contains(matchedCefr)) {
        return matchedCefr;
      }
    }
    return null;
  }

  ProgressSuggestedLesson _suggestedFromPlanItem(Json item, String level) {
    final kind = (item['kind'] as String? ?? 'READING').trim().toUpperCase();
    final skillKey = kind.isNotEmpty ? kind : 'READING';
    String title = (item['title'] as String?)?.trim() ?? '';
    final mins = (item['estimatedMinutes'] as num?)?.toInt();
    String? rawLessonId =
        (item['lessonId'] as String?)?.trim() ??
        (item['id'] as String?)?.trim();
    String? rawExternalId = (item['externalId'] as String?)?.trim();
    String? rawGrammarCode = (item['grammarTopicCode'] as String?)?.trim();

    if (skillKey == 'WRITING') {
      final matched = _resolveWritingItemForPlan(
        lessonId: rawLessonId,
        externalId: rawExternalId,
        rawTitle: title,
        hintCefr: level,
      );
      if (matched != null) {
        title = matched.displayTitle;
        if (rawLessonId == null || rawLessonId.isEmpty) {
          rawLessonId = matched.id;
        }
        final ext = matched.externalId?.trim();
        rawExternalId = (ext != null && ext.isNotEmpty) ? ext : matched.id;
      }
    } else if (rawLessonId != null && rawLessonId.isNotEmpty) {
      final lessons = widget.learning?.lessons ?? const <LearningLesson>[];
      final matchedLesson = lessons
          .where((l) => l.id.trim() == rawLessonId)
          .firstOrNull;
      if (matchedLesson != null) {
        if (matchedLesson.title.trim().isNotEmpty) {
          title = matchedLesson.title.trim();
        }
        final gc = matchedLesson.grammarTopicCode?.trim();
        if ((rawGrammarCode == null || rawGrammarCode.isEmpty) &&
            gc != null &&
            gc.isNotEmpty) {
          rawGrammarCode = gc;
        }
      }
    }

    return ProgressSuggestedLesson(
      title: title,
      subtitle: _suggestedSubtitle(skillKey, minutes: mins),
      skillKey: skillKey,
      cefrLevel: level,
      lessonId: rawLessonId != null && rawLessonId.isNotEmpty
          ? rawLessonId
          : null,
      externalId: rawExternalId != null && rawExternalId.isNotEmpty
          ? rawExternalId
          : null,
      grammarTopicCode: rawGrammarCode != null && rawGrammarCode.isNotEmpty
          ? rawGrammarCode
          : null,
    );
  }

  ProgressSuggestedLesson _suggestedFromLesson(
    LearningLesson lesson,
    String level,
  ) {
    final String kind = lesson.kind.trim().toUpperCase();
    final String skillKey = kind.isNotEmpty ? kind : 'READING';
    final int mins = lesson.minutes;
    final String id = lesson.id.trim();
    final String? grammarCode = lesson.grammarTopicCode?.trim();
    return ProgressSuggestedLesson(
      title: lesson.title.trim(),
      subtitle: _suggestedSubtitle(skillKey, minutes: mins > 0 ? mins : null),
      skillKey: skillKey,
      cefrLevel: level,
      lessonId: id.isNotEmpty ? id : null,
      grammarTopicCode: grammarCode != null && grammarCode.isNotEmpty
          ? grammarCode
          : null,
    );
  }

  Map<String, ProgressSuggestedLesson> _resolveSuggestedByCefr(
    String activeCefr,
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    if (_isSample) {
      final sampleDefaults = <String, ProgressSuggestedLesson>{
        'A1': ProgressSuggestedLesson(
          title: AppLocalizations.current.tr('learning.progress.sampleSuggestedA1Title'),
          subtitle: AppLocalizations.current.tr(
            'learning.progress.skillMinutes',
            args: <String, Object?>{
              'skill': AppLocalizations.current.tr('learning.progress.skillFullGrammar'),
              'minutes': 8,
            },
          ),
          skillKey: 'GRAMMAR',
          cefrLevel: 'A1',
        ),
        'A2': ProgressSuggestedLesson(
          title: AppLocalizations.current.tr('learning.progress.sampleSuggestedA2Title'),
          subtitle: AppLocalizations.current.tr(
            'learning.progress.skillMinutes',
            args: <String, Object?>{
              'skill': AppLocalizations.current.tr('learning.progress.skillFullGrammar'),
              'minutes': 10,
            },
          ),
          skillKey: 'GRAMMAR',
          cefrLevel: 'A2',
        ),
        'B1': ProgressSuggestedLesson(
          title: AppLocalizations.current.tr('learning.progress.sampleSuggestedB1Title'),
          subtitle: AppLocalizations.current.tr(
            'learning.progress.skillMinutes',
            args: <String, Object?>{
              'skill': AppLocalizations.current.tr('learning.progress.skillFullListening'),
              'minutes': 8,
            },
          ),
          skillKey: 'LISTENING',
          cefrLevel: 'B1',
        ),
        'B2': ProgressSuggestedLesson(
          title: AppLocalizations.current.tr('learning.progress.sampleSuggestedB2Title'),
          subtitle: AppLocalizations.current.tr(
            'learning.progress.skillMinutes',
            args: <String, Object?>{
              'skill': AppLocalizations.current.tr('learning.progress.skillFullWriting'),
              'minutes': 12,
            },
          ),
          skillKey: 'WRITING',
          cefrLevel: 'B2',
        ),
        'C1': ProgressSuggestedLesson(
          title: AppLocalizations.current.tr('learning.progress.sampleSuggestedC1Title'),
          subtitle: AppLocalizations.current.tr(
            'learning.progress.skillMinutes',
            args: <String, Object?>{
              'skill': AppLocalizations.current.tr('learning.progress.skillFullReading'),
              'minutes': 12,
            },
          ),
          skillKey: 'READING',
          cefrLevel: 'C1',
        ),
        'C2': ProgressSuggestedLesson(
          title: AppLocalizations.current.tr('learning.progress.sampleSuggestedC2Title'),
          subtitle: AppLocalizations.current.tr(
            'learning.progress.skillMinutes',
            args: <String, Object?>{
              'skill': AppLocalizations.current.tr('learning.progress.skillFullReading'),
              'minutes': 15,
            },
          ),
          skillKey: 'READING',
          cefrLevel: 'C2',
        ),
      };
      final out = <String, ProgressSuggestedLesson>{};
      for (final m in milestones) {
        final bool completed =
            m.status == 'COMPLETED' ||
            (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);
        if (completed ||
            _isMilestoneLocked(m.cefrLevel, milestones, startRank)) {
          continue;
        }
        final level = m.cefrLevel.trim().toUpperCase();
        final entry = sampleDefaults[level];
        if (entry != null) {
          out[level] = entry;
        }
      }
      return out;
    }

    final normalizedActive = activeCefr.trim().toUpperCase();
    final planItems = learningItems(widget.daily?.plan?['items'])
        .where(
          (item) =>
              !_isPlanItemCompleted(item) &&
              ((item['title'] as String?)?.trim().isNotEmpty ?? false),
        )
        .toList(growable: false);
    final continueLesson = widget.learning?.continueLesson;
    final bool hasContinueLesson =
        continueLesson != null &&
        continueLesson.state != 'COMPLETED' &&
        continueLesson.title.trim().isNotEmpty;
    final lessons = widget.learning?.lessons ?? const [];

    final out = <String, ProgressSuggestedLesson>{};
    for (final m in milestones) {
      final bool completed =
          m.status == 'COMPLETED' ||
          (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);
      if (completed || _isMilestoneLocked(m.cefrLevel, milestones, startRank)) {
        continue;
      }
      final level = m.cefrLevel.trim().toUpperCase();
      final bool isActive = level == normalizedActive;
      ProgressSuggestedLesson? picked;

      // 1) Daily plan items (uncompleted, matching resolved cefrLevel or fallback for activeCefr)
      for (final item in planItems) {
        final itemCefr = _resolvePlanItemCefr(item);
        if (itemCefr == level) {
          picked = _suggestedFromPlanItem(item, level);
          break;
        }
      }
      if (picked == null && isActive && planItems.isNotEmpty) {
        final unlevelled = planItems.where((item) {
          final itemCefr = _resolvePlanItemCefr(item);
          return itemCefr == null || itemCefr.isEmpty;
        }).firstOrNull;
        picked = _suggestedFromPlanItem(unlevelled ?? planItems.first, level);
      }

      // 2) Continue lesson matching level (or unlevelled for activeCefr)
      if (picked == null && hasContinueLesson) {
        final clCefr = continueLesson.cefrLevel?.trim().toUpperCase();
        if (clCefr == level ||
            (isActive && (clCefr == null || clCefr.isEmpty))) {
          picked = _suggestedFromLesson(continueLesson, level);
        }
      }

      // 3) Grammar topics for level (prefer IN_PROGRESS, then AVAILABLE)
      if (picked == null && widget.grammarController != null) {
        final topics = widget.grammarController!.topicsForLevel(level);
        final inProgress = topics
            .where((t) => t.learnerStatus == 'IN_PROGRESS')
            .firstOrNull;
        final available = topics
            .where((t) => t.learnerStatus == 'AVAILABLE')
            .firstOrNull;
        final topic = inProgress ?? available;
        if (topic != null) {
          final title = topic.titleVi.trim().isNotEmpty
              ? topic.titleVi.trim()
              : topic.titleEn.trim();
          if (title.isNotEmpty) {
            final sub = topic.lessonCount > 0
                ? '${AppLocalizations.current.tr('learning.progress.skillFullGrammar')} · ${AppLocalizations.current.tr('learning.progress.lessonsCount', args: <String, Object?>{'count': topic.lessonCount})}'
                : '${AppLocalizations.current.tr('learning.progress.skillFullGrammar')} · $level';
            picked = ProgressSuggestedLesson(
              title: title,
              subtitle: sub,
              skillKey: 'GRAMMAR',
              cefrLevel: level,
              grammarTopicCode: topic.code.trim().isNotEmpty
                  ? topic.code.trim()
                  : null,
            );
          }
        }
      }

      // 4) Learning catalogue lessons for level (prefer IN_PROGRESS, else != COMPLETED)
      if (picked == null && lessons.isNotEmpty) {
        final matching = lessons.where((l) {
          final lCefr = l.cefrLevel?.trim().toUpperCase();
          return lCefr == level &&
              l.state != 'COMPLETED' &&
              l.title.trim().isNotEmpty;
        });
        final preferred =
            matching.where((l) => l.state == 'IN_PROGRESS').firstOrNull ??
            matching.firstOrNull;
        if (preferred != null) {
          picked = _suggestedFromLesson(preferred, level);
        }
      }

      // 5) Final fallback for activeCefr: continueLesson if still unset
      if (picked == null && isActive && hasContinueLesson) {
        picked = _suggestedFromLesson(continueLesson, level);
      }

      if (picked != null) {
        out[level] = picked;
      }
    }
    return out;
  }

}
