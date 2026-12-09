import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/history_controls.dart';
import '../../shared/practice_level_filter.dart';
import '../../shared/soft_botanical_header.dart' show BotanicalPressScale;
import 'learning_widgets.dart';
import 'practice_item_card.dart';
import 'preview_model.dart';
import 'writing_evaluation_result_page.dart';
import 'writing_evaluation_service.dart';
import 'writing_task_page.dart';

export 'writing_preview_page.dart';
export 'writing_review_page.dart';
export 'writing_task_page.dart';

part 'writing_practice_section.dart';
part 'writing_practice_sheets.dart';


const _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

const _writingFilterOptions = <(String id, String labelKey)>[
  ('ALL', 'learning.writing.practice.filter_all'),
  (
    WritingPracticeItem.categoryMessageNote,
    'learning.writing.practice.category_message_note',
  ),
  (
    WritingPracticeItem.categoryLetterEmail,
    'learning.writing.practice.category_letter_email',
  ),
  (
    WritingPracticeItem.categoryStoryDiary,
    'learning.writing.practice.category_story_diary',
  ),
  (
    WritingPracticeItem.categoryReviewArticle,
    'learning.writing.practice.category_review_article',
  ),
  (
    WritingPracticeItem.categoryReportProposal,
    'learning.writing.practice.category_report_proposal',
  ),
  (
    WritingPracticeItem.categoryEssay,
    'learning.writing.practice.category_essay',
  ),
];

const _customCategoryOptions =
    <(String category, String skillCode, String labelKey)>[
      (
        WritingPracticeItem.categoryMessageNote,
        'writing.message_postcard',
        'learning.writing.practice.category_message_note',
      ),
      (
        WritingPracticeItem.categoryLetterEmail,
        'writing.transactional_letter',
        'learning.writing.practice.category_letter_email',
      ),
      (
        WritingPracticeItem.categoryStoryDiary,
        'writing.story_experience',
        'learning.writing.practice.category_story_diary',
      ),
      (
        WritingPracticeItem.categoryReviewArticle,
        'writing.review_article',
        'learning.writing.practice.category_review_article',
      ),
      (
        WritingPracticeItem.categoryReportProposal,
        'writing.report_proposal',
        'learning.writing.practice.category_report_proposal',
      ),
      (
        WritingPracticeItem.categoryEssay,
        'writing.opinion_essay',
        'learning.writing.practice.category_essay',
      ),
    ];

int _compareCefr(String a, String b) {
  final ia = _cefrOrder.indexOf(a.trim().toUpperCase());
  final ib = _cefrOrder.indexOf(b.trim().toUpperCase());
  if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
  if (ia >= 0) return -1;
  if (ib >= 0) return 1;
  return a.compareTo(b);
}

/// Hợp nhất danh sách đề tải từ server với 22 đề chuẩn A1–C2 (tránh trùng theo
/// `externalId`, `id`, và `displayTitle`), sau đó sắp xếp ổn định theo A1 -> C2.
@visibleForTesting
List<WritingPracticeItem> mergeWithCuratedWritingItems(
  List<WritingPracticeItem> fetched,
) {
  final merged = <WritingPracticeItem>[];
  final seenIds = <String>{};
  final seenTitles = <String>{};

  void register(WritingPracticeItem item) {
    final normalizedId = item.id.trim().toLowerCase();
    if (normalizedId.isNotEmpty) seenIds.add(normalizedId);
    final normalizedExt = item.externalId?.trim().toLowerCase();
    if (normalizedExt != null && normalizedExt.isNotEmpty) {
      seenIds.add(normalizedExt);
    }
    final normalizedTitle = item.displayTitle.trim().toLowerCase();
    if (normalizedTitle.isNotEmpty) seenTitles.add(normalizedTitle);
  }

  for (final item in fetched) {
    merged.add(item);
    register(item);
  }

  for (final curated in WritingPracticeItem.defaultItems) {
    final curatedId = curated.id.trim().toLowerCase();
    final curatedExt = curated.externalId?.trim().toLowerCase();
    final curatedTitle = curated.displayTitle.trim().toLowerCase();
    final duplicate =
        seenIds.contains(curatedId) ||
        (curatedExt != null && seenIds.contains(curatedExt)) ||
        seenTitles.contains(curatedTitle);
    if (!duplicate) {
      merged.add(curated);
      register(curated);
    }
  }

  final indexed = merged.indexed.toList();
  indexed.sort((a, b) {
    final cmp = _compareCefr(a.$2.cefrLevel, b.$2.cefrLevel);
    return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
  });
  return [for (final entry in indexed) entry.$2];
}

typedef _WritingItemProgress = ({
  int words,
  WritingEvaluationResult? eval,
  double effectiveScore,
  bool complete,
  bool inProgress,
  int submissionCount,
  String storageKey,
});

/// Một lượt nộp bài luyện viết đã được chuẩn hóa điểm (`overallScore`).
class ReconciledWritingAttemptEntry {
  const ReconciledWritingAttemptEntry({
    required this.id,
    required this.topicKey,
    required this.title,
    required this.cefrLevel,
    required this.score10,
    required this.score100,
    required this.submittedAt,
    required this.attemptNumber,
  });

  final String id;
  final String topicKey;
  final String title;
  final String cefrLevel;
  final double score10;
  final int score100;
  final DateTime submittedAt;
  final int attemptNumber;
}

/// Trạng thái hợp nhất của 1 đề luyện viết (khử trùng `id` / `externalId` và
/// bao gồm cả các đề tự tạo lưu trong `PreviewModel`).
class ReconciledWritingTopicSummary {
  const ReconciledWritingTopicSummary({
    required this.item,
    required this.storageKey,
    required this.candidateKeys,
    required this.realIndex,
    this.legacyDraftIndex,
    required this.words,
    required this.latestEvaluation,
    required this.effectiveScore10,
    required this.score100,
    required this.complete,
    required this.inProgress,
    required this.submissions,
    required this.latestSubmittedAt,
  });

  final WritingPracticeItem item;
  final String storageKey;
  final List<String> candidateKeys;
  final int realIndex;
  final int? legacyDraftIndex;
  final int words;
  final WritingEvaluationResult? latestEvaluation;
  final double effectiveScore10;
  final int score100;
  final bool complete;
  final bool inProgress;
  final List<WritingSubmissionRecord> submissions;
  final DateTime? latestSubmittedAt;
}

/// Kết quả đối soát luyện viết dùng chung cho cả `WritingHistoryPage` và
/// `ProgressDashboard` nhằm đảm bảo số bài và điểm số luôn trùng khớp 100%.
class ReconciledWritingProgress {
  const ReconciledWritingProgress({
    required this.topics,
    required this.completedTopics,
    required this.attempts,
  });

  final List<ReconciledWritingTopicSummary> topics;
  final List<ReconciledWritingTopicSummary> completedTopics;
  final List<ReconciledWritingAttemptEntry> attempts;
}

List<String> _writingCandidateKeys(WritingPracticeItem item) {
  final keys = <String>[];
  final id = item.id.trim();
  if (id.isNotEmpty) keys.add(id);
  final ext = item.externalId?.trim();
  if (ext != null && ext.isNotEmpty && !keys.contains(ext)) {
    keys.add(ext);
  }
  return keys;
}

List<WritingSubmissionRecord> _collectTopicSubmissions(
  PreviewModel model,
  List<String> candidateKeys,
) {
  final seenIds = <String>{};
  final merged = <WritingSubmissionRecord>[];
  for (final key in candidateKeys) {
    final list = model.itemSubmissions[key];
    if (list == null || list.isEmpty) continue;
    for (final rec in list) {
      if (seenIds.add(rec.id)) {
        merged.add(rec);
      }
    }
  }
  merged.sort((a, b) {
    final cmpTime = b.submittedAt.compareTo(a.submittedAt);
    if (cmpTime != 0) return cmpTime;
    return b.attemptNumber.compareTo(a.attemptNumber);
  });
  return merged;
}

/// Thu thập và đối soát toàn bộ dữ liệu luyện viết lưu trên thiết bị theo từng
/// đề bài chuẩn hóa (luôn dùng `evaluation.overallScore` thay vì `scaledScore10`).
ReconciledWritingProgress reconcileWritingProgress({
  required PreviewModel model,
  List<WritingPracticeItem> knownItems = const [],
  bool includeHidden = true,
}) {
  final mergedItems = mergeWithCuratedWritingItems(knownItems);
  final claimedKeys = <String>{};
  final topics = <ReconciledWritingTopicSummary>[];
  final completedTopics = <ReconciledWritingTopicSummary>[];
  final attempts = <ReconciledWritingAttemptEntry>[];

  void addTopic({
    required WritingPracticeItem item,
    required int realIndex,
    required List<String> candidateKeys,
    required int safeIndex,
    bool allowLegacyFallbackIndex = true,
  }) {
    for (final k in candidateKeys) {
      claimedKeys.add(k);
    }

    final submissions = _collectTopicSubmissions(model, candidateKeys);
    String storageKey = item.id;
    for (final k in candidateKeys) {
      if ((model.itemSubmissions[k]?.isNotEmpty ?? false) ||
          model.itemEvaluations.containsKey(k) ||
          (model.itemScores[k] ?? 0) > 0) {
        storageKey = k;
        break;
      }
    }

    WritingEvaluationResult? eval = submissions.firstOrNull?.evaluation;
    if (eval == null) {
      for (final k in candidateKeys) {
        final found = model.getEvaluation(k);
        if (found != null) {
          eval = found;
          break;
        }
      }
    }

    double rawScore = 0.0;
    for (final k in candidateKeys) {
      final s = model.getScore(
        k,
        allowLegacyFallbackIndex && k == item.id ? safeIndex : null,
      );
      if (s > 0) {
        rawScore = s;
        break;
      }
    }

    String draft = '';
    for (final k in candidateKeys) {
      final d = model.getDraft(
        k,
        allowLegacyFallbackIndex && k == item.id ? safeIndex : null,
      );
      if (d.trim().isNotEmpty) {
        draft = d;
        break;
      }
    }

    final words = wordCount(draft);
    final effectiveScore10 = eval?.overallScore ?? rawScore;
    final score100 = (effectiveScore10 * 10).round().clamp(0, 100);
    final complete = eval != null || effectiveScore10 > 0;
    final inProgress = !complete && words > 0;

    if (!complete && words <= 0) return;

    final allHistoryKeys = <String>{
      ...candidateKeys,
      storageKey,
    }.toList(growable: false);
    if (!includeHidden &&
        complete &&
        model.isWritingHistoryHidden(allHistoryKeys)) {
      return;
    }

    final summary = ReconciledWritingTopicSummary(
      item: item,
      storageKey: storageKey,
      candidateKeys: allHistoryKeys,
      realIndex: realIndex,
      legacyDraftIndex:
          allowLegacyFallbackIndex && safeIndex >= 0 && safeIndex < 2
          ? safeIndex
          : null,
      words: words,
      latestEvaluation: eval,
      effectiveScore10: effectiveScore10,
      score100: score100,
      complete: complete,
      inProgress: inProgress,
      submissions: submissions,
      latestSubmittedAt: submissions.firstOrNull?.submittedAt,
    );
    topics.add(summary);

    if (complete) {
      completedTopics.add(summary);
      if (submissions.isNotEmpty) {
        for (final sub in submissions) {
          final subScore10 = sub.evaluation.overallScore;
          attempts.add(
            ReconciledWritingAttemptEntry(
              id: sub.id,
              topicKey: storageKey,
              title: item.displayTitle,
              cefrLevel: item.cefrLevel,
              score10: subScore10,
              score100: (subScore10 * 10).round().clamp(0, 100),
              submittedAt: sub.submittedAt,
              attemptNumber: sub.attemptNumber,
            ),
          );
        }
      } else {
        attempts.add(
          ReconciledWritingAttemptEntry(
            id: '$storageKey-latest',
            topicKey: storageKey,
            title: item.displayTitle,
            cefrLevel: item.cefrLevel,
            score10: effectiveScore10,
            score100: score100,
            submittedAt: DateTime.fromMillisecondsSinceEpoch(0),
            attemptNumber: 1,
          ),
        );
      }
    }
  }

  final knownIdSet = <String>{
    for (final item in knownItems) ...[
      item.id.trim().toLowerCase(),
      if (item.externalId != null && item.externalId!.trim().isNotEmpty)
        item.externalId!.trim().toLowerCase(),
    ],
  };

  for (var i = 0; i < mergedItems.length; i++) {
    final item = mergedItems[i];
    final knownIdx = knownItems.indexOf(item);
    final safeIndex = item.isCustomPrompt
        ? math.max(2, i)
        : (knownIdx >= 0 ? knownIdx : i);
    final bool allowLegacy =
        !item.isCustomPrompt &&
        (knownItems.isEmpty ||
            knownIdx >= 0 ||
            knownIdSet.contains(item.id.trim().toLowerCase()));
    addTopic(
      item: item,
      realIndex: safeIndex,
      candidateKeys: _writingCandidateKeys(item),
      safeIndex: safeIndex,
      allowLegacyFallbackIndex: allowLegacy,
    );
  }

  final extraKeys = <String>{
    ...model.itemSubmissions.keys,
    ...model.itemEvaluations.keys,
    ...model.itemScores.keys,
  };
  var extraIdx = mergedItems.length;
  for (final rawKey in extraKeys) {
    final key = rawKey.trim();
    if (key.isEmpty || claimedKeys.contains(key)) continue;
    final subs =
        model.itemSubmissions[key] ?? const <WritingSubmissionRecord>[];
    final eval = subs.firstOrNull?.evaluation ?? model.getEvaluation(key);
    final rawScore = model.getScore(key);
    final draft = model.getDraft(key);
    final words = wordCount(draft);
    final effectiveScore10 = eval?.overallScore ?? rawScore;
    final complete = eval != null || effectiveScore10 > 0;
    final isCustom = key.startsWith('custom-');
    if (!complete && !(isCustom && words > 0)) continue;

    final cefr = (eval?.estimatedCefr.trim().isNotEmpty ?? false)
        ? eval!.estimatedCefr.trim().toUpperCase()
        : 'A1';
    final fallbackItem = WritingPracticeItem(
      id: key,
      skillCode: 'writing.custom',
      cefrLevel: _cefrOrder.contains(cefr) ? cefr : 'A1',
      title: isCustom
          ? AppLocalizations.current.tr(
              'learning.writing.practice.fallback_custom_title',
            )
          : AppLocalizations.current.tr(
              'learning.writing.practice.fallback_ai_title',
            ),
      prompt: AppLocalizations.current.tr(
        'learning.writing.practice.fallback_prompt_desc',
      ),
      isCustomPrompt: isCustom,
    );
    final safeIndex = math.max(2, extraIdx++);
    addTopic(
      item: fallbackItem,
      realIndex: safeIndex,
      candidateKeys: [key],
      safeIndex: safeIndex,
      allowLegacyFallbackIndex: false,
    );
  }

  attempts.sort((a, b) {
    final cmp = b.submittedAt.compareTo(a.submittedAt);
    if (cmp != 0) return cmp;
    return b.attemptNumber.compareTo(a.attemptNumber);
  });

  return ReconciledWritingProgress(
    topics: topics,
    completedTopics: completedTopics,
    attempts: attempts,
  );
}

_WritingItemProgress _writingItemProgress(
  PreviewModel model,
  WritingPracticeItem item,
  int realIndex,
) {
  final safeIndex = item.isCustomPrompt
      ? math.max(2, realIndex)
      : (realIndex >= 0 ? realIndex : 0);
  final candidateKeys = _writingCandidateKeys(item);
  final submissions = _collectTopicSubmissions(model, candidateKeys);
  String storageKey = item.id;
  for (final k in candidateKeys) {
    if ((model.itemSubmissions[k]?.isNotEmpty ?? false) ||
        model.itemEvaluations.containsKey(k) ||
        (model.itemScores[k] ?? 0) > 0) {
      storageKey = k;
      break;
    }
  }
  String draft = '';
  for (final k in candidateKeys) {
    final d = model.getDraft(k, k == item.id ? safeIndex : null);
    if (d.trim().isNotEmpty) {
      draft = d;
      break;
    }
  }
  final words = wordCount(draft);
  WritingEvaluationResult? eval = submissions.firstOrNull?.evaluation;
  if (eval == null) {
    for (final k in candidateKeys) {
      final found = model.getEvaluation(k);
      if (found != null) {
        eval = found;
        break;
      }
    }
  }
  double rawScore = 0.0;
  for (final k in candidateKeys) {
    final s = model.getScore(k, k == item.id ? safeIndex : null);
    if (s > 0) {
      rawScore = s;
      break;
    }
  }
  final effectiveScore = eval?.overallScore ?? rawScore;
  final complete = eval != null || effectiveScore > 0;
  final inProgress = !complete && words > 0;
  return (
    words: words,
    eval: eval,
    effectiveScore: effectiveScore,
    complete: complete,
    inProgress: inProgress,
    submissionCount: submissions.length,
    storageKey: storageKey,
  );
}

/// Component: Danh sách Đề bài Luyện Viết từ Ngân hàng Đề thi Database (Single-Task Selection)
/// Dùng được cả ở trang độc lập lẫn nhúng trực tiếp trong Tab Luyện tập

class WritingPracticeListPage extends StatelessWidget {
  const WritingPracticeListPage({
    super.key,
    required this.model,
    this.evaluationService,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;

  @override
  Widget build(BuildContext context) => PreviewSurface(
    showSampleLabel: false,
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.writing.practice.list_page_title'),
      child: ListView(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.horizontal(context), vertical: AppSpacing.md),
        children: [
          WritingPracticeSection(
            model: model,
            evaluationService: evaluationService,
          ),
        ],
      ),
    ),
  );
}
