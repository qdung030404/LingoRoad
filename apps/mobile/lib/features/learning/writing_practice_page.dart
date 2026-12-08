import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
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

const _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

const _writingFilterOptions = <(String id, String label)>[
  ('ALL', 'Tất cả dạng'),
  (WritingPracticeItem.categoryMessageNote, 'Tin nhắn & Ghi chú'),
  (WritingPracticeItem.categoryLetterEmail, 'Thư & Email'),
  (WritingPracticeItem.categoryStoryDiary, 'Nhật ký & Kể chuyện'),
  (WritingPracticeItem.categoryReviewArticle, 'Đánh giá & Blog'),
  (WritingPracticeItem.categoryReportProposal, 'Báo cáo & Đề xuất'),
  (WritingPracticeItem.categoryEssay, 'Bài luận'),
];

const _customCategoryOptions =
    <(String category, String skillCode, String label)>[
      (
        WritingPracticeItem.categoryMessageNote,
        'writing.message_postcard',
        'Tin nhắn & Ghi chú',
      ),
      (
        WritingPracticeItem.categoryLetterEmail,
        'writing.transactional_letter',
        'Thư & Email',
      ),
      (
        WritingPracticeItem.categoryStoryDiary,
        'writing.story_experience',
        'Nhật ký & Kể chuyện',
      ),
      (
        WritingPracticeItem.categoryReviewArticle,
        'writing.review_article',
        'Đánh giá & Blog',
      ),
      (
        WritingPracticeItem.categoryReportProposal,
        'writing.report_proposal',
        'Báo cáo & Đề xuất',
      ),
      (WritingPracticeItem.categoryEssay, 'writing.opinion_essay', 'Bài luận'),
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
    required this.realIndex,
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
  final int realIndex;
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

    final summary = ReconciledWritingTopicSummary(
      item: item,
      storageKey: storageKey,
      realIndex: realIndex,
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
      title: isCustom ? 'Đề viết tự chọn' : 'Bài luyện viết AI',
      prompt: 'Chủ đề luyện viết đã thực hiện trên thiết bị.',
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
class WritingPracticeSection extends StatefulWidget {
  const WritingPracticeSection({
    super.key,
    required this.model,
    this.evaluationService,
    this.cachedItems,
    this.onItemsLoaded,
    this.asSliver = false,
    this.showInlineHistory = true,
    this.externalHistoryTrigger,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;
  final List<WritingPracticeItem>? cachedItems;
  final ValueChanged<List<WritingPracticeItem>>? onItemsLoaded;
  final bool asSliver;
  final bool showInlineHistory;
  final ValueNotifier<int>? externalHistoryTrigger;

  @override
  State<WritingPracticeSection> createState() => _WritingPracticeSectionState();
}

class _WritingPracticeSectionState extends State<WritingPracticeSection> {
  bool isLoading = true;
  String? selectedLevel;
  String selectedQuestionType = 'ALL';
  List<WritingPracticeItem> items = WritingPracticeItem.defaultItems;
  final List<WritingPracticeItem> _customItems = [];
  int _visibleCount = kPracticePageSize;
  int _lastTotalVisible = 0;
  bool _loadMoreScheduled = false;
  ScrollPosition? _attachedScrollPosition;
  late final WritingEvaluationService service =
      widget.evaluationService ?? WritingEvaluationService();

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onModelChanged);
    widget.externalHistoryTrigger?.addListener(_onExternalHistoryTrigger);
    final initialCached = widget.cachedItems;
    if (initialCached != null) {
      items = _mergeWithCuratedItems(initialCached);
      if (widget.model.isRestored) {
        isLoading = false;
      } else {
        _restoreFromCache(initialCached);
      }
    } else {
      _loadItems();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachScrollPosition();
  }

  @override
  void didUpdateWidget(covariant WritingPracticeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != widget.model) {
      oldWidget.model.removeListener(_onModelChanged);
      widget.model.addListener(_onModelChanged);
    }
    if (oldWidget.externalHistoryTrigger != widget.externalHistoryTrigger) {
      oldWidget.externalHistoryTrigger?.removeListener(
        _onExternalHistoryTrigger,
      );
      widget.externalHistoryTrigger?.addListener(_onExternalHistoryTrigger);
    }
  }

  @override
  void dispose() {
    widget.externalHistoryTrigger?.removeListener(_onExternalHistoryTrigger);
    widget.model.removeListener(_onModelChanged);
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = null;
    super.dispose();
  }

  void _onExternalHistoryTrigger() {
    if (!mounted) return;
    unawaited(_openHistory());
  }

  void _onModelChanged() {
    if (mounted) setState(() {});
  }

  void _attachScrollPosition() {
    final next = Scrollable.maybeOf(context)?.position;
    if (identical(_attachedScrollPosition, next)) return;
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = next;
    _attachedScrollPosition?.addListener(_onScrollChanged);
  }

  void _onScrollChanged() {
    if (!mounted || _visibleCount >= _lastTotalVisible) return;
    final pos = _attachedScrollPosition;
    if (pos == null || !pos.hasPixels || !pos.hasContentDimensions) return;
    if (!pos.isScrollingNotifier.value || pos.pixels <= 0) return;
    if (pos.pixels < pos.maxScrollExtent - kPracticeLoadMoreScrollThreshold) {
      return;
    }
    _loadMore();
  }

  void _loadMore() {
    if (_loadMoreScheduled || _visibleCount >= _lastTotalVisible) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      _loadMoreScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadMoreScheduled = false;
        if (!mounted || _visibleCount >= _lastTotalVisible) return;
        setState(() {
          _visibleCount = math.min(
            _visibleCount + kPracticePageSize,
            _lastTotalVisible,
          );
        });
      });
      return;
    }
    setState(() {
      _visibleCount = math.min(
        _visibleCount + kPracticePageSize,
        _lastTotalVisible,
      );
    });
  }

  List<WritingPracticeItem> _mergeWithCuratedItems(
    List<WritingPracticeItem> fetched,
  ) => mergeWithCuratedWritingItems(fetched);

  Future<void> _restoreFromCache(List<WritingPracticeItem> cached) async {
    await widget.model.ensureRestored().catchError((Object _) {});
    if (mounted) {
      setState(() {
        items = _mergeWithCuratedItems(cached);
        isLoading = false;
      });
    }
  }

  Future<void> _loadItems() async {
    try {
      final results = await Future.wait<Object?>([
        widget.model.ensureRestored(),
        service.fetchWritingItems(),
      ]);
      final fetched = results[1] as List<WritingPracticeItem>;
      widget.onItemsLoaded?.call(fetched);
      if (mounted) {
        setState(() {
          items = _mergeWithCuratedItems(fetched);
          isLoading = false;
        });
      }
    } catch (_) {
      await widget.model.ensureRestored().catchError((Object _) {});
      if (mounted) {
        setState(() {
          items = _mergeWithCuratedItems(const []);
          isLoading = false;
        });
      }
    }
  }

  List<String> get _availableLevels {
    final levels = items
        .map((item) => item.cefrLevel.trim().toUpperCase())
        .where((level) => level.isNotEmpty)
        .toSet()
        .toList();
    levels.sort(_compareCefr);
    return levels;
  }

  int _realIndexOf(WritingPracticeItem item) {
    if (item.isCustomPrompt) {
      final customIdx = _customItems.indexOf(item);
      return math.max(2, items.length + (customIdx >= 0 ? customIdx : 0));
    }
    final idx = items.indexOf(item);
    return idx >= 0 ? idx : 0;
  }

  List<WritingPracticeItem> _filteredItems(String? effectiveLevel) {
    return items.where((item) {
      if (effectiveLevel != null &&
          item.cefrLevel.trim().toUpperCase() != effectiveLevel) {
        return false;
      }
      if (selectedQuestionType != 'ALL' &&
          item.resolvedCategory != selectedQuestionType) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openTask(WritingPracticeItem item, int realIndex) async {
    await widget.model.ensureRestored();
    if (!mounted) return;
    final levels = _availableLevels;
    final effectiveLevel = levels.contains(selectedLevel)
        ? selectedLevel
        : null;
    final filtered = _filteredItems(effectiveLevel);
    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: widget.model,
        item: item,
        itemIndex: realIndex,
        evaluationService: service,
        candidateItems: filtered.isNotEmpty ? filtered : items,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openHistory() async {
    await widget.model.ensureRestored();
    if (!mounted) return;
    await previewPush<void>(
      context,
      WritingHistoryPage(
        model: widget.model,
        items: [...items, ..._customItems],
        evaluationService: service,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openCustomPromptSheet(String? effectiveLevel) async {
    final initialLevel =
        effectiveLevel != null && _cefrOrder.contains(effectiveLevel)
        ? effectiveLevel
        : 'A1';
    final initialCategory =
        WritingPracticeItem.validCategories.contains(selectedQuestionType)
        ? selectedQuestionType
        : WritingPracticeItem.categoryLetterEmail;
    final created = await showModalBottomSheet<WritingPracticeItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.grey0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _CustomWritingPromptSheet(
        initialCefr: initialLevel,
        initialCategory: initialCategory,
      ),
    );
    if (created == null || !mounted) return;
    setState(() => _customItems.add(created));
    final realIndex = _realIndexOf(created);
    await _openTask(created, realIndex);
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final option in _writingFilterOptions)
            _buildFilterChip(option.$1, option.$2),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String id, String label) {
    final selected = selectedQuestionType == id;
    return ChoiceChip(
      key: ValueKey('writing-filter-$id'),
      label: Text(label),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: const StadiumBorder(),
      showCheckmark: false,
      backgroundColor: AppColors.grey0,
      selectedColor: AppColors.primary25,
      side: BorderSide(
        color: selected ? AppColors.primary500 : AppColors.grey200,
      ),
      labelStyle: designText(
        13,
        weight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? AppColors.primary700 : AppColors.grey800,
      ),
      selected: selected,
      onSelected: (isSelected) {
        if (isSelected) {
          setState(() {
            selectedQuestionType = id;
            _visibleCount = kPracticePageSize;
          });
        }
      },
    );
  }

  Widget _buildTaskCard(WritingPracticeItem item) {
    final realIndex = _realIndexOf(item);
    final progress = _writingItemProgress(widget.model, item, realIndex);
    final complete = progress.complete;
    final inProgress = progress.inProgress;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PracticeItemCard(
        inkKey: ValueKey('writing-item-${item.id}'),
        title: item.displayTitle,
        description: item.prompt,
        imageUrl: item.coverImageAsset,
        fallbackIcon: Icons.edit_note_rounded,
        status: complete
            ? PracticeItemStatus.complete
            : inProgress
            ? PracticeItemStatus.inProgress
            : PracticeItemStatus.notStarted,
        onTap: () => _openTask(item, realIndex),
        pills: [
          LearningPill(
            '${item.minWords}–${item.maxWords} từ',
            small: true,
            icon: const FigmaAsset(
              'practice/imgVuesaxOutlineNoteText',
              size: 18,
            ),
          ),
          LearningPill(
            item.cefrLevel,
            small: true,
            fill: AppColors.primary25,
            color: AppColors.primary700,
          ),
          if (complete)
            LearningPill(
              '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm',
              small: true,
              color: AppColors.grey800,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String? effectiveLevel) {
    final heading = effectiveLevel != null
        ? 'Chưa có đề viết phù hợp ở cấp độ $effectiveLevel'
        : 'Chưa có đề viết phù hợp với bộ lọc';
    const detail =
        'Thử đặt lại bộ lọc để xem toàn bộ ngân hàng đề hoặc tự tạo đề viết riêng bên dưới.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FigmaCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            learningHeading(heading, size: 16),
            const SizedBox(height: 6),
            learningBody(detail, size: 14),
            const SizedBox(height: 16),
            CustomAppButton(
              key: const ValueKey('writing-reset-filters'),
              text: 'Đặt lại bộ lọc',
              isSecondary: true,
              fontSize: 14,
              onPressed: () => setState(() {
                selectedLevel = null;
                selectedQuestionType = 'ALL';
                _visibleCount = kPracticePageSize;
              }),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final levels = _availableLevels;
    final effectiveLevel = levels.contains(selectedLevel)
        ? selectedLevel
        : null;
    final categoryMatchedItems = selectedQuestionType == 'ALL'
        ? items
        : items
              .where((item) => item.resolvedCategory == selectedQuestionType)
              .toList();
    final levelCounts = <String, int>{};
    for (final item in categoryMatchedItems) {
      final lvl = item.cefrLevel.trim().toUpperCase();
      if (lvl.isNotEmpty) {
        levelCounts[lvl] = (levelCounts[lvl] ?? 0) + 1;
      }
    }
    final visibleItems = _filteredItems(effectiveLevel);
    _lastTotalVisible = isLoading ? 0 : visibleItems.length;
    final displayedItems = !isLoading && visibleItems.length > _visibleCount
        ? visibleItems.take(_visibleCount).toList()
        : visibleItems;
    final hasMore = !isLoading && displayedItems.length < visibleItems.length;

    final topChildren = <Widget>[
      _WritingCustomPromptBanner(
        key: const ValueKey('writing-custom-prompt'),
        title: 'Tự tạo đề viết riêng',
        detail: 'Nhập chủ đề bất kỳ & nhận chấm điểm AI',
        onTap: () => _openCustomPromptSheet(effectiveLevel),
      ),
      const SizedBox(height: 14),
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          PracticeLevelDropdown(
            triggerKey: const ValueKey('writing-level-dropdown'),
            levels: levels,
            selected: effectiveLevel,
            counts: levelCounts,
            totalCount: categoryMatchedItems.length,
            onSelected: (value) => setState(() {
              selectedLevel = value;
              _visibleCount = kPracticePageSize;
            }),
          ),
          const SizedBox(width: 8),
          Container(
            width: 1,
            height: 22,
            color: AppColors.grey200,
          ),
          const SizedBox(width: 8),
          Expanded(child: _buildFilterChips()),
          if (widget.showInlineHistory) ...[
            const SizedBox(width: 8),
            PracticeFilterIconButton(
              key: const ValueKey('writing-history'),
              icon: Icons.history_rounded,
              tooltip: 'Lịch sử làm bài',
              onPressed: _openHistory,
            ),
          ],
        ],
      ),
      const SizedBox(height: 12),
      if (isLoading)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: CircularProgressIndicator(color: AppColors.primary500),
          ),
        )
      else if (visibleItems.isEmpty)
        _buildEmptyState(effectiveLevel),
    ];

    final bottomChildren = <Widget>[
      if (hasMore)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Center(
            child: TextButton(
              key: const ValueKey('writing-practice-load-more'),
              onPressed: _loadMore,
              child: Text(
                'Xem thêm (${visibleItems.length - displayedItems.length} đề)',
                style: designText(
                  14,
                  weight: FontWeight.w600,
                  color: AppColors.primary600,
                ),
              ),
            ),
          ),
        ),
    ];

    if (widget.asSliver) {
      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: topChildren,
            ),
          ),
          if (!isLoading && displayedItems.isNotEmpty)
            SliverList.builder(
              itemCount: displayedItems.length,
              itemBuilder: (context, index) =>
                  _buildTaskCard(displayedItems[index]),
            ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bottomChildren,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...topChildren,
        if (!isLoading && displayedItems.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: displayedItems.length,
            itemBuilder: (context, index) =>
                _buildTaskCard(displayedItems[index]),
          ),
        ...bottomChildren,
      ],
    );
  }
}

class _WritingCustomPromptBanner extends StatelessWidget {
  const _WritingCustomPromptBanner({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 360;

    return BotanicalPressScale(
      pressedScale: 0.975,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppRadius.cardRadius,
          gradient: const LinearGradient(
            begin: Alignment(-1.0, -0.5),
            end: Alignment(1.0, 0.8),
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF3FAF5),
              Color(0xFFE3F4EA),
            ],
            stops: [0.0, 0.56, 1.0],
          ),
          border: Border.all(color: const Color(0xFFB5DFC4)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F183A23),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: AppRadius.cardRadius,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.95, -0.80),
                        radius: 0.95,
                        colors: [Color(0x409DE8B8), Color(0x00EFF9F3)],
                      ),
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onTap,
                    splashColor: AppColors.primary100.withValues(alpha: 0.35),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 14 : 18,
                        vertical: compact ? 13 : 15,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: designHeading(
                                    compact ? 16 : 17.5,
                                    color: AppColors.primary900,
                                    height: 1.22,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  detail,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: designText(
                                    compact ? 12 : 12.5,
                                    color: const Color(0xFF4E6757),
                                    height: 1.32,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: compact ? 10 : 12),
                          if (compact)
                            Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: AppColors.primary600,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.primary600,
                                borderRadius: AppRadius.pill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Tạo đề',
                                    style: designText(
                                      12.5,
                                      weight: FontWeight.w700,
                                      color: Colors.white,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomWritingPromptSheet extends StatefulWidget {
  const _CustomWritingPromptSheet({
    required this.initialCefr,
    this.initialCategory = WritingPracticeItem.categoryLetterEmail,
  });

  final String initialCefr;
  final String initialCategory;

  @override
  State<_CustomWritingPromptSheet> createState() =>
      _CustomWritingPromptSheetState();
}

class _CustomWritingPromptSheetState extends State<_CustomWritingPromptSheet> {
  final _titleController = TextEditingController();
  final _promptController = TextEditingController();
  late String _category =
      WritingPracticeItem.validCategories.contains(widget.initialCategory)
      ? widget.initialCategory
      : WritingPracticeItem.categoryLetterEmail;
  late String _cefrLevel = _cefrOrder.contains(widget.initialCefr)
      ? widget.initialCefr
      : 'A1';
  String? _validationError;

  @override
  void dispose() {
    _titleController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  OutlineInputBorder _singleLineBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.inputRadius,
    borderSide: BorderSide(color: color, width: 1.5),
  );

  OutlineInputBorder _multilineBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.tagRadius,
    borderSide: BorderSide(color: color, width: 1.5),
  );

  (int minWords, int maxWords) _wordRangeFor(String level) => switch (level) {
    'A1' => (25, 45),
    'A2' => (45, 80),
    'B1' => (80, 140),
    'B2' => (150, 220),
    'C1' => (220, 270),
    _ => (260, 320),
  };

  String _skillCodeFor(String category) {
    for (final option in _customCategoryOptions) {
      if (option.$1 == category) return option.$2;
    }
    return 'writing.transactional_letter';
  }

  String _categoryLabelFor(String category) {
    for (final option in _customCategoryOptions) {
      if (option.$1 == category) return option.$3;
    }
    return 'Thư & Email';
  }

  void _fillSamplePrompt() {
    final (minW, maxW) = _wordRangeFor(_cefrLevel);
    final (sampleTitle, samplePrompt) = switch (_category) {
      WritingPracticeItem.categoryMessageNote => (
        'Lời nhắn rủ bạn đi chơi cuối tuần',
        'Write a short message ($minW-$maxW words) to your friend about meeting this Saturday: suggest an activity, give the time and place, and ask for a quick reply.',
      ),
      WritingPracticeItem.categoryLetterEmail => (
        'Email kể về cuối tuần của bạn',
        'Write an email ($minW-$maxW words) to your pen pal about your recent weekend: say where you went, who you were with, and what made it memorable.',
      ),
      WritingPracticeItem.categoryStoryDiary => (
        'Nhật ký một ngày đáng nhớ',
        'Write a short story or diary entry ($minW-$maxW words) about an unexpected moment that changed your week: describe the setting, what happened, and what you learned.',
      ),
      WritingPracticeItem.categoryReviewArticle => (
        'Đánh giá cuốn sách hoặc bộ phim yêu thích',
        'Write a review ($minW-$maxW words) of a book, film, or cafe you recently experienced: summarize what stands out, discuss pros and cons, and say who would enjoy it.',
      ),
      WritingPracticeItem.categoryReportProposal => (
        'Đề xuất cải thiện không gian học tập',
        'Write a proposal ($minW-$maxW words) suggesting two practical improvements to your study or work environment, explaining the current issues and expected benefits.',
      ),
      _ => (
        'Học trực tuyến hay học trực tiếp?',
        'Some people prefer studying online at home, while others learn better in a traditional classroom. Write an essay ($minW-$maxW words) discussing both views and giving your own opinion.',
      ),
    };

    setState(() {
      _titleController.text = sampleTitle;
      _promptController.text = samplePrompt;
      _validationError = null;
    });
  }

  void _submit() {
    final promptText = _promptController.text.trim();
    if (promptText.length < 15) {
      setState(() {
        _validationError = 'Vui lòng nhập nội dung đề bài ít nhất 15 ký tự.';
      });
      return;
    }

    final (minWords, maxWords) = _wordRangeFor(_cefrLevel);
    final rawTitle = _titleController.text.trim();
    final skillCode = _skillCodeFor(_category);
    final categoryLabel = _categoryLabelFor(_category).toLowerCase();

    final item = WritingPracticeItem(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      skillCode: skillCode,
      category: _category,
      cefrLevel: _cefrLevel,
      title: rawTitle.isNotEmpty ? rawTitle : null,
      prompt: promptText,
      isCustomPrompt: true,
      rubricCriteria: {
        'minWords': minWords,
        'maxWords': maxWords,
        'expectedPoints': const [
          'Clear opening',
          'Main details',
          'Natural closing',
        ],
        'targetGrammars': [
          'Chia thì động từ chính xác theo ngữ cảnh ($_cefrLevel)',
          'Liên từ kết nối ý mạch lạc (because, although, however)',
          'Giữ văn phong phù hợp thể loại $categoryLabel',
        ],
      },
    );
    Navigator.of(context).pop(item);
  }

  Widget _choiceButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Key? buttonKey,
  }) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.grey0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: BorderSide(
          color: selected ? AppColors.primary500 : AppColors.grey200,
        ),
      ),
      child: InkWell(
        key: buttonKey,
        borderRadius: AppRadius.tagRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.primary700 : AppColors.grey800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasError = _validationError != null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Tự tạo đề viết riêng', style: designHeading(20)),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Nhập chủ đề bất kỳ để luyện tập và nhận đánh giá 4 tiêu chí CEFR từ AI.',
              style: designText(13, color: AppColors.grey800, height: 1.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Chủ đề / Thể loại viết',
              style: designText(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Column(
              spacing: 8,
              children: [
                for (var i = 0; i < _customCategoryOptions.length; i += 2)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: _choiceButton(
                          buttonKey: ValueKey(
                            'custom-category-${_customCategoryOptions[i].$1}',
                          ),
                          label: _customCategoryOptions[i].$3,
                          selected: _category == _customCategoryOptions[i].$1,
                          onTap: () => setState(
                            () => _category = _customCategoryOptions[i].$1,
                          ),
                        ),
                      ),
                      Expanded(
                        child: i + 1 < _customCategoryOptions.length
                            ? _choiceButton(
                                buttonKey: ValueKey(
                                  'custom-category-${_customCategoryOptions[i + 1].$1}',
                                ),
                                label: _customCategoryOptions[i + 1].$3,
                                selected:
                                    _category ==
                                    _customCategoryOptions[i + 1].$1,
                                onTap: () => setState(
                                  () => _category =
                                      _customCategoryOptions[i + 1].$1,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Cấp độ mục tiêu (CEFR)',
              style: designText(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Column(
              spacing: 8,
              children: [
                for (var i = 0; i < _cefrOrder.length; i += 3)
                  Row(
                    spacing: 8,
                    children: [
                      for (
                        var j = i;
                        j < math.min(i + 3, _cefrOrder.length);
                        j++
                      )
                        Expanded(
                          child: _choiceButton(
                            buttonKey: ValueKey('custom-cefr-${_cefrOrder[j]}'),
                            label: _cefrOrder[j],
                            selected: _cefrLevel == _cefrOrder[j],
                            onTap: () =>
                                setState(() => _cefrLevel = _cefrOrder[j]),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Tên chủ đề ngắn (tùy chọn)',
              style: designText(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('customWritingTitleInput'),
              controller: _titleController,
              maxLines: 1,
              textCapitalization: TextCapitalization.sentences,
              style: designText(14.5),
              decoration: InputDecoration(
                hintText: 'Ví dụ: Email kể về cuối tuần của bạn',
                hintStyle: designText(14, color: AppColors.grey600),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: _singleLineBorder(AppColors.grey200),
                enabledBorder: _singleLineBorder(AppColors.grey200),
                focusedBorder: _singleLineBorder(AppColors.primary500),
                errorBorder: _singleLineBorder(AppColors.error100),
                focusedErrorBorder: _singleLineBorder(AppColors.error100),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Nội dung đề bài tiếng Anh',
                    style: designText(13, weight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  key: const ValueKey('custom-writing-sample-idea'),
                  onPressed: _fillSamplePrompt,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Điền gợi ý mẫu'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('customWritingPromptInput'),
              controller: _promptController,
              minLines: 4,
              maxLines: 6,
              textAlignVertical: TextAlignVertical.top,
              textCapitalization: TextCapitalization.sentences,
              style: designText(15, height: 1.5),
              onChanged: (_) {
                if (_validationError != null &&
                    _promptController.text.trim().length >= 15) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                hintText:
                    'Nhập yêu cầu đề bài tiếng Anh (tối thiểu 15 ký tự)...',
                hintStyle: designText(14, color: AppColors.grey600),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.all(16),
                border: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                enabledBorder: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                focusedBorder: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.primary500,
                ),
                errorBorder: _multilineBorder(AppColors.error100),
                focusedErrorBorder: _multilineBorder(AppColors.error100),
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 6),
              Text(
                _validationError!,
                style: designText(
                  13,
                  weight: FontWeight.w500,
                  color: AppColors.error200,
                ),
              ),
            ],
            const SizedBox(height: 16),
            CustomAppButton(
              key: const Key('startCustomWritingPrompt'),
              text: 'Bắt đầu viết đề này',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Màn hình lịch sử luyện viết (đồng bộ bố cục với LearningHistoryPage)
class WritingHistoryPage extends StatefulWidget {
  const WritingHistoryPage({
    super.key,
    required this.model,
    required this.items,
    this.evaluationService,
  });

  final PreviewModel model;
  final List<WritingPracticeItem> items;
  final WritingEvaluationService? evaluationService;

  @override
  State<WritingHistoryPage> createState() => _WritingHistoryPageState();
}

class _WritingHistoryPageState extends State<WritingHistoryPage> {
  late final WritingEvaluationService _service =
      widget.evaluationService ?? WritingEvaluationService();

  @override
  void initState() {
    super.initState();
    if (!widget.model.isRestored) {
      unawaited(widget.model.ensureRestored().catchError((Object _) {}));
    }
  }

  Future<void> _openEntry(
    WritingPracticeItem item,
    int realIndex,
    _WritingItemProgress progress,
  ) async {
    await widget.model.ensureRestored();
    if (!mounted) return;

    if (progress.complete && progress.eval != null) {
      WritingSubmissionRecord? pendingLoadRecord;
      final submissions = _collectTopicSubmissions(
        widget.model,
        _writingCandidateKeys(item),
      );
      final latestSubmission = submissions.isNotEmpty
          ? submissions.first
          : widget.model
                .getSubmissions(progress.storageKey, realIndex)
                .firstOrNull;
      final shouldRewrite = await previewPush<bool>(
        context,
        WritingEvaluationResultPage(
          result: latestSubmission?.evaluation ?? progress.eval!,
          prompt: item.prompt,
          essay: latestSubmission?.essay ?? '',
          item: item,
          model: widget.model,
          itemIndex: realIndex,
          attemptNumber: latestSubmission?.attemptNumber,
          onLoadEssayIntoEditor: (record) {
            pendingLoadRecord = record;
          },
        ),
      );
      if (pendingLoadRecord != null && mounted) {
        final loaded = pendingLoadRecord!;
        await widget.model.saveItemDraft(
          progress.storageKey,
          loaded.essay,
          realIndex,
        );
        if (!mounted) return;
        await previewPush<Object?>(
          context,
          WritingTaskPage(
            model: widget.model,
            item: item,
            itemIndex: realIndex,
            evaluationService: _service,
            candidateItems: widget.items,
            startInRewriteMode: true,
          ),
        );
      } else if (shouldRewrite == true && mounted) {
        await widget.model.clearEvaluation(progress.storageKey, realIndex);
        if (!mounted) return;
        await previewPush<Object?>(
          context,
          WritingTaskPage(
            model: widget.model,
            item: item,
            itemIndex: realIndex,
            evaluationService: _service,
            candidateItems: widget.items,
            startInRewriteMode: true,
          ),
        );
      }
      if (mounted) setState(() {});
      return;
    }

    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: widget.model,
        item: item,
        itemIndex: realIndex,
        evaluationService: _service,
        candidateItems: widget.items,
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final reconciled = reconcileWritingProgress(
          model: widget.model,
          knownItems: widget.items,
        );
        final entries =
            <
              (
                WritingPracticeItem item,
                int index,
                _WritingItemProgress progress,
              )
            >[
              for (final summary in reconciled.topics)
                (
                  summary.item,
                  summary.realIndex,
                  (
                    words: summary.words,
                    eval: summary.latestEvaluation,
                    effectiveScore: summary.effectiveScore10,
                    complete: summary.complete,
                    inProgress: summary.inProgress,
                    submissionCount: summary.submissions.length,
                    storageKey: summary.storageKey,
                  ),
                ),
            ];

        return FigmaPage(
          title: 'Lịch sử luyện viết',
          titleStyle: designHeading(18),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            children: [
              if (entries.isEmpty)
                learningBody('Chưa có lượt luyện viết nào trong lịch sử.')
              else
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildHistoryCard(entry.$1, entry.$2, entry.$3),
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryCard(
    WritingPracticeItem item,
    int realIndex,
    _WritingItemProgress progress,
  ) {
    final attemptsSuffix = progress.submissionCount > 1
        ? '  ·  ${progress.submissionCount} lần nộp'
        : '';
    final meta = progress.complete
        ? (progress.eval != null
              ? '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm  ·  ${progress.eval!.levelEvaluation.labelVi}  ·  ${item.cefrLevel}$attemptsSuffix'
              : '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm  ·  ${item.cefrLevel}$attemptsSuffix')
        : 'Bản nháp  ·  ${progress.words} từ  ·  ${item.cefrLevel}  ·  Tiếp tục';

    return Material(
      color: AppColors.grey5,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: const BorderSide(color: AppColors.grey100),
      ),
      child: InkWell(
        key: ValueKey('writing-history-item-${item.id}'),
        borderRadius: AppRadius.cardRadius,
        onTap: () => _openEntry(item, realIndex, progress),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.displayTitle, style: designHeading(18)),
                      const SizedBox(height: 6),
                      Text(
                        meta,
                        style: designText(12, color: AppColors.grey800),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 24,
                  color: AppColors.grey800,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Màn hình 1: Danh sách Đề bài Luyện Viết từ Ngân hàng Đề thi Database (Single-Task Selection)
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
      title: 'Đề Luyện Viết (CEFR)',
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.horizontal(context),
          vertical: AppSpacing.md,
        ),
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
