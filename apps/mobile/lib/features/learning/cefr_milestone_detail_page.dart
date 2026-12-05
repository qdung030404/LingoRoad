import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/api/api_client.dart' show Json;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/contextual_lookup_text.dart' show LookupScope;
import '../grammar/grammar_controller.dart';
import '../grammar/grammar_repository.dart';
import '../grammar/grammar_topic_detail_page.dart'
    show GrammarTopicDetailPage, showGrammarLockedDialog;
import '../level_up/level_up_milestone_banner.dart';
import '../level_up/level_up_models.dart';
import '../speaking/speaking_controller.dart';
import '../speaking/speaking_modes_page.dart';
import '../speaking/speaking_topic_catalogue.dart' show openSpeakingTopicFromPlan;
import '../vocabulary/curated_topic_detail_page.dart';
import '../vocabulary/vocabulary_controller.dart';
import 'daily_learning.dart';
import 'learning_controller.dart';
import 'learning_pages.dart' show LearningError, openLearningLesson;
import 'learning_repository.dart';
import 'learning_widgets.dart' show previewMessage, previewPush;
import 'preview_model.dart';
import 'progress_charts_widgets.dart'
    show ProgressPressScale, ProgressStaggerEntrance;
import 'speaking_practice_pages.dart' show SpeakingPreviewPage;
import 'writing_evaluation_service.dart';
import 'writing_task_page.dart';

const List<String> _cefrLevels = <String>['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

const Map<String, String> _curatedTopicSlugCefr = <String, String>{
  'food': 'A1',
  'shopping': 'A1',
  'travel': 'A2',
  'sports': 'A2',
  'work': 'B1',
  'health': 'B1',
  'transportation': 'B1',
  'technology': 'B2',
  'education': 'B2',
  'entertainment': 'B2',
  'business': 'C1',
  'environment': 'C1',
};

const Map<String, String> _speakingCodeCefr = <String, String>{
  'topic-1': 'A1',
  'topic-2': 'A1',
  'topic-3': 'A1',
  'picture-1': 'A1',
  'read-aloud-1': 'A1',
  'read-aloud-2': 'A1',
  'read-aloud-3': 'A1',
  'topic-4': 'A2',
  'topic-5': 'A2',
  'topic-6': 'A2',
  'picture-2': 'A2',
  'read-aloud-4': 'A2',
  'read-aloud-5': 'A2',
  'topic-7': 'B1',
  'topic-8': 'B1',
  'picture-3': 'B1',
  'picture-5': 'B1',
  'read-aloud-6': 'B1',
  'topic-9': 'B2',
  'topic-10': 'B2',
  'picture-4': 'B2',
  'picture-7': 'B2',
  'topic-11': 'C1',
  'topic-12': 'C1',
  'picture-6': 'C1',
  'picture-8': 'C1',
  'read-aloud-7': 'C2',
  'read-aloud-8': 'C2',
  'read-aloud-9': 'C2',
};

enum _MilestoneFilter {
  grammar,
  vocabulary,
  listening,
  speaking,
  reading,
  writing,
}

enum _MilestoneStatusTone { positive, active, muted, neutral }

class _StatusPillSpec {
  const _StatusPillSpec(this.label, this.tone);

  final String label;
  final _MilestoneStatusTone tone;
}

class _SkillVisual {
  const _SkillVisual({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
}

const Map<_MilestoneFilter, _SkillVisual> _skillVisuals =
    <_MilestoneFilter, _SkillVisual>{
      _MilestoneFilter.grammar: _SkillVisual(
        icon: Icons.menu_book_outlined,
        iconBg: AppColors.primary25,
        iconFg: AppColors.primary700,
      ),
      _MilestoneFilter.vocabulary: _SkillVisual(
        icon: Icons.style_outlined,
        iconBg: AppColors.grey50,
        iconFg: AppColors.grey900,
      ),
      _MilestoneFilter.listening: _SkillVisual(
        icon: Icons.headphones_outlined,
        iconBg: AppColors.primary25,
        iconFg: AppColors.primary700,
      ),
      _MilestoneFilter.speaking: _SkillVisual(
        icon: Icons.mic_none_rounded,
        iconBg: AppColors.grey50,
        iconFg: AppColors.grey900,
      ),
      _MilestoneFilter.reading: _SkillVisual(
        icon: Icons.article_outlined,
        iconBg: AppColors.primary25,
        iconFg: AppColors.primary700,
      ),
      _MilestoneFilter.writing: _SkillVisual(
        icon: Icons.edit_outlined,
        iconBg: AppColors.grey50,
        iconFg: AppColors.grey900,
      ),
    };

class _SpeakingMilestoneItem {
  const _SpeakingMilestoneItem({
    required this.id,
    required this.code,
    required this.mode,
    required this.cefrLevel,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final String code;
  final String mode;
  final String cefrLevel;
  final String title;
  final String subtitle;
}

class _CompletionSnapshot {
  const _CompletionSnapshot({
    required this.grammarStatuses,
    required this.grammarCompleted,
    required this.lessonStates,
    required this.summaryCompleted,
    required this.dailyTotalsCompleted,
  });

  final Map<String, String?> grammarStatuses;
  final int? grammarCompleted;
  final Map<String, String> lessonStates;
  final int? summaryCompleted;
  final int? dailyTotalsCompleted;

  bool hasChangedComparedTo(_CompletionSnapshot other) =>
      grammarCompleted != other.grammarCompleted ||
      summaryCompleted != other.summaryCompleted ||
      dailyTotalsCompleted != other.dailyTotalsCompleted ||
      !mapEquals(grammarStatuses, other.grammarStatuses) ||
      !mapEquals(lessonStates, other.lessonStates);
}

String? _normalizeValidCefr(String? raw) {
  final String normalized = raw?.trim().toUpperCase() ?? '';
  return _cefrLevels.contains(normalized) ? normalized : null;
}

int _compareCefr(String a, String b) {
  final int ia = _cefrLevels.indexOf(a.trim().toUpperCase());
  final int ib = _cefrLevels.indexOf(b.trim().toUpperCase());
  if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
  if (ia >= 0) return -1;
  if (ib >= 0) return 1;
  return a.compareTo(b);
}

List<WritingPracticeItem> _mergeWithCuratedWritingItems(
  List<WritingPracticeItem> fetched,
) {
  final List<WritingPracticeItem> merged = <WritingPracticeItem>[];
  final Set<String> seenIds = <String>{};
  final Set<String> seenTitles = <String>{};

  void register(WritingPracticeItem item) {
    final String id = item.id.trim().toLowerCase();
    if (id.isNotEmpty) seenIds.add(id);
    final String? ext = item.externalId?.trim().toLowerCase();
    if (ext != null && ext.isNotEmpty) seenIds.add(ext);
    final String title = item.displayTitle.trim().toLowerCase();
    if (title.isNotEmpty) seenTitles.add(title);
  }

  for (final WritingPracticeItem item in fetched) {
    merged.add(item);
    register(item);
  }
  for (final WritingPracticeItem curated in WritingPracticeItem.defaultItems) {
    final String id = curated.id.trim().toLowerCase();
    final String? ext = curated.externalId?.trim().toLowerCase();
    final String title = curated.displayTitle.trim().toLowerCase();
    final bool duplicate =
        seenIds.contains(id) ||
        (ext != null && seenIds.contains(ext)) ||
        seenTitles.contains(title);
    if (!duplicate) {
      merged.add(curated);
      register(curated);
    }
  }

  final List<(int, WritingPracticeItem)> indexed = merged.indexed.toList()
    ..sort((a, b) {
      final int cmp = _compareCefr(a.$2.cefrLevel, b.$2.cefrLevel);
      return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
    });
  return <WritingPracticeItem>[for (final entry in indexed) entry.$2];
}

String _resolveCuratedTopicCefr(Map<String, dynamic> topic, int index) {
  final String? explicit = _normalizeValidCefr(topic['cefrLevel']?.toString());
  if (explicit != null) return explicit;
  final String slug = (topic['slug']?.toString() ?? '').trim().toLowerCase();
  final String? bySlug = _curatedTopicSlugCefr[slug];
  if (bySlug != null) return bySlug;
  final int order =
      (topic['displayOrder'] as num?)?.toInt() ??
      int.tryParse(topic['displayOrder']?.toString() ?? '') ??
      (index + 1);
  final int bucket = ((order - 1) ~/ 2).clamp(0, _cefrLevels.length - 1);
  return _cefrLevels[bucket];
}

String _resolveSpeakingCefr(Json item) {
  final String? explicit = _normalizeValidCefr(item['cefrLevel']?.toString());
  if (explicit != null) return explicit;
  final String code = (item['code']?.toString() ?? '').trim().toLowerCase();
  final String? byCode = _speakingCodeCefr[code];
  if (byCode != null) return byCode;
  final int difficulty = (item['difficulty'] as num?)?.toInt() ?? 2;
  return switch (difficulty) {
    1 => 'A1',
    3 => 'B2',
    _ => 'B1',
  };
}

String _cefrSubtitle(String cefr) => switch (cefr) {
  'A1' => 'Sơ cấp · Nền tảng',
  'A2' => 'Sơ trung cấp · Giao tiếp cơ bản',
  'B1' => 'Trung cấp · Độc lập',
  'B2' => 'Trung cao cấp · Tự tin',
  'C1' => 'Cao cấp · Thành thạo',
  'C2' => 'Tinh thông · Học thuật',
  _ => 'Lộ trình 6 kỹ năng',
};

/// Opens the CEFR milestone detail view as a modal bottom sheet covering all 6
/// skills (Grammar, Vocabulary, Listening, Speaking, Reading, Writing).
Future<void> showCefrMilestoneDetailSheet({
  required BuildContext context,
  required String milestoneCefr,
  String? placementCefr,
  LearningController? learningController,
  GrammarController? grammarController,
  DailyLearningController? dailyController,
  VocabularyController? vocabularyController,
  SpeakingController? speakingController,
  WritingEvaluationService? writingService,
  PreviewModel? model,
  ValueChanged<String>? onOpenVocabularyDeck,
  Widget Function()? speakingPracticePageBuilder,
  String? initialSkill,
  String? initialNotice,
  bool isMilestoneLocked = false,
  String? unlockRequirementCefr,
  VoidCallback? onOpenLevelUp,
  LevelUpOverview? levelUpOverview,
}) {
  final inheritedScope = LookupScope.maybeUnlistenedOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      final Widget sheet = FractionallySizedBox(
        heightFactor: 0.86,
        alignment: Alignment.bottomCenter,
        child: CefrMilestoneDetailPage(
          milestoneCefr: milestoneCefr,
          placementCefr: placementCefr,
          learningController: learningController,
          grammarController: grammarController,
          dailyController: dailyController,
          vocabularyController: vocabularyController,
          speakingController: speakingController,
          writingService: writingService,
          model: model,
          onOpenVocabularyDeck: onOpenVocabularyDeck,
          speakingPracticePageBuilder: speakingPracticePageBuilder,
          initialSkill: initialSkill,
          initialNotice: initialNotice,
          isMilestoneLocked: isMilestoneLocked,
          unlockRequirementCefr: unlockRequirementCefr,
          onOpenLevelUp: onOpenLevelUp,
          levelUpOverview: levelUpOverview,
        ),
      );
      return inheritedScope == null
          ? sheet
          : LookupScope.fromData(data: inheritedScope, child: sheet);
    },
  );
}

/// Detailed CEFR milestone bottom sheet covering all 6 skills (Grammar,
/// Vocabulary, Listening, Speaking, Reading, Writing) with a 2-way synced
/// horizontal chip bar and swipeable [PageView].
class CefrMilestoneDetailPage extends StatefulWidget {
  const CefrMilestoneDetailPage({
    super.key,
    required this.milestoneCefr,
    this.placementCefr,
    this.learningController,
    this.grammarController,
    this.dailyController,
    this.vocabularyController,
    this.speakingController,
    this.writingService,
    this.model,
    this.onOpenVocabularyDeck,
    this.speakingPracticePageBuilder,
    this.initialSkill,
    this.initialNotice,
    this.isMilestoneLocked = false,
    this.unlockRequirementCefr,
    this.onOpenLevelUp,
    this.levelUpOverview,
  });

  final String milestoneCefr;
  final String? placementCefr;
  final LearningController? learningController;
  final GrammarController? grammarController;
  final DailyLearningController? dailyController;
  final VocabularyController? vocabularyController;
  final SpeakingController? speakingController;
  final WritingEvaluationService? writingService;
  final PreviewModel? model;
  final ValueChanged<String>? onOpenVocabularyDeck;
  final Widget Function()? speakingPracticePageBuilder;
  final String? initialSkill;
  final String? initialNotice;
  final bool isMilestoneLocked;
  final String? unlockRequirementCefr;
  final VoidCallback? onOpenLevelUp;
  final LevelUpOverview? levelUpOverview;

  @override
  State<CefrMilestoneDetailPage> createState() =>
      _CefrMilestoneDetailPageState();
}

class _CefrMilestoneDetailPageState extends State<CefrMilestoneDetailPage> {
  static _MilestoneFilter _parseInitialSkill(String? raw) =>
      switch (raw?.trim().toUpperCase()) {
        'VOCABULARY' => _MilestoneFilter.vocabulary,
        'LISTENING' => _MilestoneFilter.listening,
        'SPEAKING' => _MilestoneFilter.speaking,
        'READING' => _MilestoneFilter.reading,
        'WRITING' => _MilestoneFilter.writing,
        _ => _MilestoneFilter.grammar,
      };

  late _MilestoneFilter _filter;
  late final PageController _pageController;
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final Map<_MilestoneFilter, GlobalKey> _chipKeys =
      <_MilestoneFilter, GlobalKey>{
        for (final _MilestoneFilter f in _MilestoneFilter.values)
          f: GlobalKey(),
      };

  int _epoch = 0;
  int? _programmaticTargetPage;
  PreviewModel? _fallbackModel;

  List<_SpeakingMilestoneItem> _speakingItems = const <_SpeakingMilestoneItem>[];
  Set<String> _practicedSpeakingIds = const <String>{};
  bool _speakingLoading = false;

  List<WritingPracticeItem> _allWritingItems = const <WritingPracticeItem>[];
  bool _writingLoading = false;

  String get _normalizedCefr => widget.milestoneCefr.trim().toUpperCase();

  bool get _isSample =>
      widget.learningController == null &&
      widget.grammarController == null &&
      widget.vocabularyController == null &&
      widget.speakingController == null &&
      widget.writingService == null;

  void _showSheetMessage(String text) {
    final ScaffoldMessengerState? messenger = _messengerKey.currentState;
    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
      return;
    }
    previewMessage(context, text);
  }

  static const _StatusPillSpec _lockedMilestonePill = _StatusPillSpec(
    'Chưa mở khóa',
    _MilestoneStatusTone.muted,
  );

  void _showLockedMilestoneMessage() {
    final String req = (widget.unlockRequirementCefr ?? '').trim();
    _showSheetMessage(
      'Hoàn thành mốc ${req.isNotEmpty ? req : 'hiện tại'} trước để mở khóa mốc $_normalizedCefr.',
    );
  }

  @override
  void initState() {
    super.initState();
    _filter = _parseInitialSkill(widget.initialSkill);
    _pageController = PageController(initialPage: _filter.index);
    if (_filter != _MilestoneFilter.grammar) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollChipIntoView(_filter);
      });
    }
    final String? notice = widget.initialNotice?.trim();
    if (notice != null && notice.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showSheetMessage(notice);
      });
    }
    _loadInitial();
  }

  @override
  void didUpdateWidget(covariant CefrMilestoneDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.milestoneCefr != widget.milestoneCefr ||
        oldWidget.speakingController != widget.speakingController ||
        oldWidget.writingService != widget.writingService ||
        oldWidget.vocabularyController != widget.vocabularyController) {
      _loadInitial();
    }
  }

  @override
  void dispose() {
    _epoch++;
    _pageController.dispose();
    _fallbackModel?.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final int epoch = ++_epoch;

    final SpeakingController? sc = widget.speakingController;
    if (sc != null) {
      _speakingLoading = true;
    } else {
      _speakingItems = const <_SpeakingMilestoneItem>[];
      _practicedSpeakingIds = const <String>{};
      _speakingLoading = false;
    }

    final WritingEvaluationService? ws = widget.writingService;
    if (ws != null) {
      _writingLoading = true;
    } else if (!_isSample && widget.model != null) {
      _allWritingItems = _mergeWithCuratedWritingItems(const []);
      _writingLoading = false;
    } else {
      _allWritingItems = const <WritingPracticeItem>[];
      _writingLoading = false;
    }

    await Future<void>.value();
    if (!mounted || epoch != _epoch) return;

    final List<Future<void>> tasks = <Future<void>>[];

    final GrammarController? gc = widget.grammarController;
    if (gc != null) {
      tasks.add(gc.load().catchError((Object _) {}));
    }

    final LearningController? lc = widget.learningController;
    if (lc != null) {
      tasks.add(lc.loadCatalogue().catchError((Object _) {}));
    }

    final VocabularyController? vc = widget.vocabularyController;
    if (vc != null && vc.curatedTopics.isEmpty) {
      tasks.add(
        vc.fetchCuratedTopics().then<void>((_) {}).catchError((Object _) {}),
      );
    }

    if (sc != null) {
      tasks.add(_loadSpeakingCatalogue(sc, epoch));
    }

    if (ws != null) {
      tasks.add(_loadWritingItems(ws, epoch));
    }

    final PreviewModel? model = widget.model;
    if (model != null && !model.isRestored) {
      tasks.add(model.ensureRestored().catchError((Object _) {}));
    }

    if (tasks.isEmpty) return;
    await Future.wait<void>(tasks);
    if (!mounted || epoch != _epoch) return;
    setState(() {});
  }

  Future<void> _loadSpeakingCatalogue(SpeakingController sc, int epoch) async {
    _speakingLoading = true;
    if (mounted && epoch == _epoch) setState(() {});

    Future<Json> safeCall(Future<Json> Function() fn) async {
      try {
        return await fn();
      } catch (_) {
        return const <String, dynamic>{};
      }
    }

    final List<Json> results = await Future.wait<Json>(<Future<Json>>[
      safeCall(sc.repository.conversationTopics),
      safeCall(() => sc.repository.promptsForMode('PICTURE_DESCRIPTION')),
      safeCall(() => sc.repository.promptsForMode('READ_ALOUD')),
      safeCall(sc.repository.history),
      safeCall(sc.repository.conversations),
    ]);

    if (!mounted || epoch != _epoch) return;

    final List<_SpeakingMilestoneItem> merged = <_SpeakingMilestoneItem>[];
    final Set<String> seenKeys = <String>{};

    void collect(dynamic rawItems, String mode) {
      if (rawItems is! List) return;
      for (final dynamic entry in rawItems) {
        if (entry is! Map) continue;
        final Json map = Map<String, dynamic>.from(entry);
        final String id = map['id']?.toString().trim() ?? '';
        final String code = map['code']?.toString().trim() ?? '';
        final String dedupKey = '${mode}_${id.isNotEmpty ? id : code}';
        if (dedupKey == '${mode}_' || seenKeys.contains(dedupKey)) continue;
        seenKeys.add(dedupKey);
        merged.add(
          _SpeakingMilestoneItem(
            id: id,
            code: code,
            mode: mode,
            cefrLevel: _resolveSpeakingCefr(map),
            title: _speakingTitle(map, mode),
            subtitle: _speakingSubtitle(mode),
          ),
        );
      }
    }

    collect(results[0]['items'], 'TOPIC');
    collect(results[1]['items'], 'PICTURE_DESCRIPTION');
    collect(results[2]['items'], 'READ_ALOUD');

    final Set<String> practiced = _extractPracticedSpeakingIds(
      results[3]['items'],
      results[4]['items'],
    );

    setState(() {
      _speakingItems = merged;
      _practicedSpeakingIds = practiced;
      _speakingLoading = false;
    });
  }

  Future<void> _refreshSpeakingHistory() async {
    final SpeakingController? sc = widget.speakingController;
    if (sc == null || !mounted) return;
    final int epoch = _epoch;

    Future<Json> safeCall(Future<Json> Function() fn) async {
      try {
        return await fn();
      } catch (_) {
        return const <String, dynamic>{};
      }
    }

    final List<Json> results = await Future.wait<Json>(<Future<Json>>[
      safeCall(sc.repository.history),
      safeCall(sc.repository.conversations),
    ]);
    if (!mounted || epoch != _epoch) return;
    final Set<String> next = _extractPracticedSpeakingIds(
      results[0]['items'],
      results[1]['items'],
    );
    final bool changed =
        next.length != _practicedSpeakingIds.length ||
        !next.containsAll(_practicedSpeakingIds);
    setState(() => _practicedSpeakingIds = next);
    if (changed) {
      widget.dailyController?.invalidateDetails();
      if (widget.dailyController != null) {
        unawaited(
          widget.dailyController!.loadDetails().catchError((Object _) {}),
        );
      }
    }
  }

  static Set<String> _extractPracticedSpeakingIds(
    dynamic historyItems,
    dynamic conversationItems,
  ) {
    final Set<String> ids = <String>{};
    if (historyItems is List) {
      for (final dynamic entry in historyItems) {
        if (entry is! Map) continue;
        final String? status = entry['status']?.toString().toUpperCase();
        if (status != null && status.isNotEmpty && status != 'SUCCEEDED') {
          continue;
        }
        for (final dynamic candidate in <dynamic>[
          entry['promptId'],
          entry['code'],
          if (entry['prompt'] is Map) (entry['prompt'] as Map)['id'],
          if (entry['prompt'] is Map) (entry['prompt'] as Map)['code'],
        ]) {
          final String value = candidate?.toString().trim() ?? '';
          if (value.isNotEmpty) ids.add(value);
        }
      }
    }
    if (conversationItems is List) {
      for (final dynamic entry in conversationItems) {
        if (entry is! Map) continue;
        final String? status = entry['status']?.toString().toUpperCase();
        if (status != null &&
            status.isNotEmpty &&
            status != 'ENDED' &&
            status != 'INTERRUPTED') {
          continue;
        }
        final String topicId = entry['topicId']?.toString().trim() ?? '';
        if (topicId.isNotEmpty) ids.add(topicId);
      }
    }
    return ids;
  }

  static String _speakingTitle(Json item, String mode) {
    final String title = item['title']?.toString().trim() ?? '';
    final String text = item['text']?.toString().trim() ?? '';
    if (mode == 'READ_ALOUD') {
      if (text.isNotEmpty) return text;
      if (title.isNotEmpty) return title;
      return 'Luyện phát âm câu mẫu';
    }
    if (title.isNotEmpty) return title;
    if (text.isNotEmpty) return text;
    return mode == 'PICTURE_DESCRIPTION'
        ? 'Miêu tả bức tranh'
        : 'Chủ đề hội thoại';
  }

  static String _speakingSubtitle(String mode) => switch (mode) {
    'TOPIC' => 'Hội thoại AI',
    'PICTURE_DESCRIPTION' => 'Miêu tả tranh · 60 giây',
    'READ_ALOUD' => 'Luyện phát âm',
    _ => 'Luyện nói AI',
  };

  Future<void> _loadWritingItems(WritingEvaluationService ws, int epoch) async {
    _writingLoading = true;
    if (mounted && epoch == _epoch) setState(() {});
    try {
      final List<WritingPracticeItem> fetched = await ws.fetchWritingItems();
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _allWritingItems = _mergeWithCuratedWritingItems(fetched);
        _writingLoading = false;
      });
    } catch (_) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _allWritingItems = _mergeWithCuratedWritingItems(const []);
        _writingLoading = false;
      });
    }
  }

  List<GrammarTreeNode> _grammarTopics() =>
      widget.grammarController?.topicsForLevel(_normalizedCefr) ??
      const <GrammarTreeNode>[];

  List<LearningLesson> _objectiveLessons(String kind) =>
      (widget.learningController?.lessons ?? const <LearningLesson>[])
          .where(
            (LearningLesson l) =>
                l.kind == kind &&
                (l.cefrLevel?.trim().toUpperCase() ?? '') == _normalizedCefr,
          )
          .toList();

  List<Map<String, dynamic>> _curatedVocabTopics() {
    final VocabularyController? vc = widget.vocabularyController;
    if (vc == null) return const <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> matched = <Map<String, dynamic>>[];
    for (int i = 0; i < vc.curatedTopics.length; i++) {
      final Map<String, dynamic> topic = vc.curatedTopics[i];
      if (_resolveCuratedTopicCefr(topic, i) == _normalizedCefr) {
        matched.add(topic);
      }
    }
    return matched;
  }

  List<_SpeakingMilestoneItem> _speakingItemsForLevel() => _speakingItems
      .where((_SpeakingMilestoneItem item) => item.cefrLevel == _normalizedCefr)
      .toList();

  List<WritingPracticeItem> _writingPracticeItemsForLevel() => _allWritingItems
      .where(
        (WritingPracticeItem item) =>
            item.cefrLevel.trim().toUpperCase() == _normalizedCefr,
      )
      .toList();

  bool _isSpeakingPracticed(_SpeakingMilestoneItem item) =>
      (item.id.isNotEmpty && _practicedSpeakingIds.contains(item.id)) ||
      (item.code.isNotEmpty && _practicedSpeakingIds.contains(item.code));

  _StatusPillSpec _writingItemStatus(
    WritingPracticeItem item,
    int globalIndex,
  ) {
    final PreviewModel? model = widget.model ?? _fallbackModel;
    if (model == null) {
      return const _StatusPillSpec('Sẵn sàng', _MilestoneStatusTone.neutral);
    }
    final int? fallbackIdx = globalIndex >= 0 ? globalIndex : null;
    final String? extId = item.externalId?.trim();
    final WritingEvaluationResult? eval =
        model.itemSubmissions[item.id]?.firstOrNull?.evaluation ??
        model.getEvaluation(item.id) ??
        (extId != null && extId.isNotEmpty
            ? (model.itemSubmissions[extId]?.firstOrNull?.evaluation ??
                  model.getEvaluation(extId))
            : null);
    final double score = model.getScore(item.id, fallbackIdx);
    if (eval != null || score > 0) {
      return const _StatusPillSpec('Đã chấm', _MilestoneStatusTone.positive);
    }
    final String draft = model.getDraft(item.id, fallbackIdx);
    final String extDraft = (extId != null && extId.isNotEmpty)
        ? model.getDraft(extId)
        : '';
    if (draft.trim().isNotEmpty || extDraft.trim().isNotEmpty) {
      return const _StatusPillSpec('Đang viết', _MilestoneStatusTone.active);
    }
    return const _StatusPillSpec('Sẵn sàng', _MilestoneStatusTone.neutral);
  }

  static _StatusPillSpec _grammarStatus(String? status) => switch (status) {
    'COMPLETED' => const _StatusPillSpec(
      'Đã xong',
      _MilestoneStatusTone.positive,
    ),
    'IN_PROGRESS' => const _StatusPillSpec(
      'Đang học',
      _MilestoneStatusTone.active,
    ),
    'LOCKED' => const _StatusPillSpec(
      'Cần bài trước',
      _MilestoneStatusTone.muted,
    ),
    _ => const _StatusPillSpec('Sẵn sàng', _MilestoneStatusTone.neutral),
  };

  static _StatusPillSpec _lessonStatus(String state) => switch (state) {
    'COMPLETED' => const _StatusPillSpec(
      'Đã xong',
      _MilestoneStatusTone.positive,
    ),
    'IN_PROGRESS' => const _StatusPillSpec(
      'Đang học',
      _MilestoneStatusTone.active,
    ),
    _ => const _StatusPillSpec('Sẵn sàng', _MilestoneStatusTone.neutral),
  };

  _CompletionSnapshot _captureSnapshot() {
    final List<GrammarTreeNode> topics = _grammarTopics();
    final List<LearningLesson> allObjective = <LearningLesson>[
      ..._objectiveLessons('VOCABULARY'),
      ..._objectiveLessons('LISTENING'),
      ..._objectiveLessons('SPEAKING'),
      ..._objectiveLessons('READING'),
      ..._objectiveLessons('WRITING'),
    ];
    return _CompletionSnapshot(
      grammarStatuses: <String, String?>{
        for (final GrammarTreeNode t in topics) t.code: t.learnerStatus,
      },
      grammarCompleted: widget.grammarController?.completedCountForLevel(
        _normalizedCefr,
      ),
      lessonStates: <String, String>{
        for (final LearningLesson l in allObjective) l.id: l.state,
      },
      summaryCompleted:
          (widget.learningController?.summary['completedLessonCount'] as num?)
              ?.toInt(),
      dailyTotalsCompleted:
          (widget.dailyController?.progress?['totals']?['completedLessonCount']
                  as num?)
              ?.toInt(),
    );
  }

  Future<void> _syncIfCompletionChanged(_CompletionSnapshot before) async {
    if (!mounted) return;
    final LearningController? lc = widget.learningController;
    if (lc != null && !lc.catalogueLoaded && lc.usesHomeApi) {
      await lc.loadCatalogue();
      if (!mounted) return;
    }
    if (!before.hasChangedComparedTo(_captureSnapshot())) return;
    widget.dailyController?.invalidateDetails();
    final List<Future<void>> tasks = <Future<void>>[
      if (widget.dailyController != null) widget.dailyController!.loadDetails(),
      if (lc != null) lc.refresh(),
      if (widget.grammarController != null)
        widget.grammarController!.load(force: true),
    ];
    if (tasks.isNotEmpty) await Future.wait<void>(tasks);
    if (mounted) setState(() {});
  }

  Future<void> _openGrammarTopic(GrammarTreeNode topic) async {
    final GrammarController? ctrl = widget.grammarController;
    if (ctrl == null) return;
    final _CompletionSnapshot snapshot = _captureSnapshot();
    GrammarTreeNode target = topic;
    if (topic.learnerStatus == 'LOCKED') {
      final List<GrammarTreeNode> prereqs = ctrl.uncompletedPrerequisites(
        topic,
        minimumBlockingCefr: widget.placementCefr,
      );
      if (prereqs.isNotEmpty) {
        final GrammarTreeNode? chosen = await showGrammarLockedDialog(
          context: context,
          prerequisites: prereqs,
        );
        if (!mounted || chosen == null) return;
        target = chosen;
      }
    }
    await previewPush<void>(
      context,
      GrammarTopicDetailPage(
        controller: ctrl,
        topicCode: target.code,
        initialTitleVi: target.titleVi,
        initialCefrLevel: target.cefrLevel,
        learningController: widget.learningController,
        placementCefr: widget.placementCefr,
      ),
    );
    await _syncIfCompletionChanged(snapshot);
  }

  Future<void> _openObjectiveLesson(LearningLesson lesson) async {
    final LearningController? lc = widget.learningController;
    if (lc == null) return;
    final _CompletionSnapshot snapshot = _captureSnapshot();
    await openLearningLesson(context, lc, lessonId: lesson.id);
    await _syncIfCompletionChanged(snapshot);
  }

  Future<void> _openCuratedTopic(Map<String, dynamic> topic) async {
    final VocabularyController? vc = widget.vocabularyController;
    if (vc == null) return;
    final String topicId = topic['id']?.toString() ?? '';
    final bool wasCloned = vc.getClonedDeckId(topicId) != null;
    await previewPush<void>(
      context,
      ScaffoldMessenger(
        child: CuratedTopicDetailPage(
          controller: vc,
          topic: topic,
          onOpenDeck: widget.onOpenVocabularyDeck,
        ),
      ),
    );
    if (!mounted) return;
    final bool isCloned = vc.getClonedDeckId(topicId) != null;
    if (isCloned != wasCloned) {
      widget.dailyController?.invalidateDetails();
    }
    setState(() {});
  }

  Future<void> _openSpeakingItem(_SpeakingMilestoneItem item) async {
    final SpeakingController? sc = widget.speakingController;
    if (sc == null) return;
    final PreviewModel effectiveModel =
        widget.model ?? (_fallbackModel ??= PreviewModel());
    final Widget Function() practicePage =
        widget.speakingPracticePageBuilder ??
        () => SpeakingPreviewPage(model: effectiveModel, speaking: sc);

    if (item.mode == 'TOPIC' && item.id.isNotEmpty) {
      await openSpeakingTopicFromPlan(
        context,
        controller: sc,
        topicId: item.id,
        practicePage: practicePage,
      );
    } else {
      await previewPush<void>(
        context,
        SpeakingModesPage(
          controller: sc,
          practicePage: practicePage,
          initialMode: item.mode,
        ),
      );
    }
    if (!mounted) return;
    await _refreshSpeakingHistory();
  }

  Future<void> _openWritingItem(
    WritingPracticeItem item,
    int globalIdx,
    List<WritingPracticeItem> levelItems,
  ) async {
    final PreviewModel effectiveModel =
        widget.model ?? (_fallbackModel ??= PreviewModel());
    await effectiveModel.ensureRestored().catchError((Object _) {});
    if (!mounted) return;
    final int beforeSubmissions = effectiveModel
        .getSubmissions(item.id, globalIdx >= 0 ? globalIdx : 0)
        .length;
    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: effectiveModel,
        item: item,
        itemIndex: globalIdx >= 0 ? globalIdx : 0,
        evaluationService: widget.writingService,
        candidateItems: levelItems.isNotEmpty ? levelItems : _allWritingItems,
      ),
    );
    if (!mounted) return;
    final int afterSubmissions = effectiveModel
        .getSubmissions(item.id, globalIdx >= 0 ? globalIdx : 0)
        .length;
    if (afterSubmissions != beforeSubmissions) {
      widget.dailyController?.invalidateDetails();
      if (widget.dailyController != null) {
        unawaited(
          widget.dailyController!.loadDetails().catchError((Object _) {}),
        );
      }
    }
    setState(() {});
  }

  void _selectFilter(_MilestoneFilter target) {
    if (_filter == target) return;
    final int pageIndex = target.index;
    setState(() => _filter = target);
    _scrollChipIntoView(target);
    if (!_pageController.hasClients) return;
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      _programmaticTargetPage = null;
      _pageController.jumpToPage(pageIndex);
      return;
    }
    _programmaticTargetPage = pageIndex;
    unawaited(
      _pageController
          .animateToPage(
            pageIndex,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (_programmaticTargetPage == pageIndex) {
              _programmaticTargetPage = null;
            }
          }),
    );
  }

  void _onPageChanged(int index) {
    if (index < 0 || index >= _MilestoneFilter.values.length) return;
    final int? target = _programmaticTargetPage;
    if (target != null && index != target) return;
    if (target == index) _programmaticTargetPage = null;
    final _MilestoneFilter next = _MilestoneFilter.values[index];
    if (next == _filter) return;
    setState(() => _filter = next);
    _scrollChipIntoView(next);
  }

  void _scrollChipIntoView(_MilestoneFilter filter) {
    final BuildContext? chipContext = _chipKeys[filter]?.currentContext;
    if (chipContext == null || !mounted) return;
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    unawaited(
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        duration: disableAnim
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  List<(String, String, String, bool)> _sampleItems(_MilestoneFilter skill) {
    final String lvl = widget.milestoneCefr;
    return switch (skill) {
      _MilestoneFilter.grammar => <(String, String, String, bool)>[
        ('g1', 'Cấu trúc trọng tâm $lvl · Phần 1', 'Grammar Focus $lvl', lvl == 'A1'),
        ('g2', 'Cấu trúc trọng tâm $lvl · Phần 2', 'Sentence Patterns $lvl', false),
      ],
      _MilestoneFilter.vocabulary => <(String, String, String, bool)>[
        ('v1', 'Từ vựng cốt lõi $lvl', '20 từ vựng', lvl == 'A1'),
        ('v2', 'Cụm từ giao tiếp $lvl', '16 từ vựng', false),
      ],
      _MilestoneFilter.listening => <(String, String, String, bool)>[
        ('l1', 'Nghe hiểu ngữ cảnh $lvl', 'Nghe · 8 phút', false),
      ],
      _MilestoneFilter.speaking => <(String, String, String, bool)>[
        ('s1', 'Hội thoại chủ đề $lvl', 'Hội thoại AI', false),
        ('s2', 'Luyện phát âm câu mẫu $lvl', 'Luyện phát âm', false),
      ],
      _MilestoneFilter.reading => <(String, String, String, bool)>[
        ('r1', 'Đọc hiểu đoạn văn $lvl', 'Đọc · 9 phút', lvl == 'A1'),
      ],
      _MilestoneFilter.writing => <(String, String, String, bool)>[
        ('w1', 'Bài viết thực hành $lvl', 'Email · 80–120 từ', false),
      ],
    };
  }

  List<Widget> _sampleTiles(BuildContext context, _MilestoneFilter skill) {
    final _SkillVisual visual = _skillVisuals[skill]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final (String code, String title, String sub, bool done)
          in _sampleItems(skill))
        _MilestoneItemTile(
          tileKey: Key('milestoneSample_$code'),
          visual: visual,
          title: title,
          subtitle: sub,
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : (done
                    ? const _StatusPillSpec(
                        'Đã xong',
                        _MilestoneStatusTone.positive,
                      )
                    : const _StatusPillSpec(
                        'Sẵn sàng',
                        _MilestoneStatusTone.neutral,
                      )),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _showSheetMessage(
                  'Nội dung minh họa cho mốc ${widget.milestoneCefr}.',
                ),
        ),
    ];
  }

  List<Widget> _buildGrammarTiles(
    BuildContext context,
    List<GrammarTreeNode> topics,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.grammar);
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.grammar]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final GrammarTreeNode t in topics)
        _MilestoneItemTile(
          tileKey: Key('milestoneGrammar_${t.code}'),
          visual: visual,
          title: t.titleVi,
          subtitle: t.titleEn.trim().isNotEmpty
              ? t.titleEn.trim()
              : 'Ngữ pháp · ${t.cefrLevel}',
          status: milestoneLocked
              ? _lockedMilestonePill
              : _grammarStatus(t.learnerStatus),
          locked: milestoneLocked || t.learnerStatus == 'LOCKED',
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openGrammarTopic(t),
        ),
    ];
  }

  List<Widget> _buildVocabularyTiles(
    BuildContext context,
    List<LearningLesson> lessons,
    List<Map<String, dynamic>> topics,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.vocabulary);
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.vocabulary]!;
    final VocabularyController? vc = widget.vocabularyController;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final LearningLesson l in lessons)
        _MilestoneItemTile(
          tileKey: Key('milestoneLesson_${l.id}'),
          visual: visual,
          title: l.title,
          subtitle: l.minutes > 0
              ? 'Từ vựng · ${l.minutes} phút'
              : (l.description.trim().isNotEmpty
                    ? l.description.trim()
                    : 'Bài từ vựng'),
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : _lessonStatus(l.state),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openObjectiveLesson(l),
        ),
      for (final Map<String, dynamic> topic in topics)
        Builder(
          builder: (_) {
            final String id = topic['id']?.toString() ?? '';
            final String slug = topic['slug']?.toString() ?? '';
            final String titleVi = topic['titleVi']?.toString().trim() ?? '';
            final String titleEn = topic['titleEn']?.toString().trim() ?? '';
            final int totalWords =
                (topic['totalWords'] as num?)?.toInt() ??
                int.tryParse(topic['totalWords']?.toString() ?? '') ??
                0;
            final bool saved = vc != null && vc.getClonedDeckId(id) != null;
            return _MilestoneItemTile(
              tileKey: Key(
                'milestoneVocabTopic_${slug.isNotEmpty ? slug : id}',
              ),
              visual: visual,
              title: titleVi.isNotEmpty
                  ? titleVi
                  : (titleEn.isNotEmpty ? titleEn : 'Chủ đề từ vựng'),
              subtitle: totalWords > 0
                  ? '$totalWords từ vựng'
                  : (titleEn.isNotEmpty ? titleEn : 'Chủ đề từ vựng'),
              locked: milestoneLocked,
              status: milestoneLocked
                  ? _lockedMilestonePill
                  : (saved
                        ? const _StatusPillSpec(
                            'Đã lưu',
                            _MilestoneStatusTone.positive,
                          )
                        : const _StatusPillSpec(
                            'Sẵn sàng',
                            _MilestoneStatusTone.neutral,
                          )),
              onTap: milestoneLocked
                  ? _showLockedMilestoneMessage
                  : () => _openCuratedTopic(topic),
            );
          },
        ),
    ];
  }

  List<Widget> _buildObjectiveLessonTiles(
    BuildContext context,
    List<LearningLesson> lessons,
    _MilestoneFilter skill,
    String skillPrefix,
  ) {
    if (_isSample) return _sampleTiles(context, skill);
    final _SkillVisual visual = _skillVisuals[skill]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final LearningLesson l in lessons)
        _MilestoneItemTile(
          tileKey: Key('milestoneLesson_${l.id}'),
          visual: visual,
          title: l.title,
          subtitle: l.minutes > 0
              ? '$skillPrefix · ${l.minutes} phút'
              : (l.description.trim().isNotEmpty
                    ? l.description.trim()
                    : skillPrefix),
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : _lessonStatus(l.state),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openObjectiveLesson(l),
        ),
    ];
  }

  List<Widget> _buildSpeakingTiles(
    BuildContext context,
    List<_SpeakingMilestoneItem> speakingItems,
    List<LearningLesson> fallbackLessons,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.speaking);
    if (widget.speakingController == null) {
      return _buildObjectiveLessonTiles(
        context,
        fallbackLessons,
        _MilestoneFilter.speaking,
        'Nói',
      );
    }
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.speaking]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final _SpeakingMilestoneItem item in speakingItems)
        _MilestoneItemTile(
          tileKey: Key(
            'milestoneSpeaking_${item.code.isNotEmpty ? item.code : item.id}',
          ),
          visual: visual,
          title: item.title,
          subtitle: item.subtitle,
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : (_isSpeakingPracticed(item)
                    ? const _StatusPillSpec(
                        'Đã luyện',
                        _MilestoneStatusTone.positive,
                      )
                    : const _StatusPillSpec(
                        'Sẵn sàng',
                        _MilestoneStatusTone.neutral,
                      )),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openSpeakingItem(item),
        ),
    ];
  }

  List<Widget> _buildWritingTiles(
    BuildContext context,
    List<WritingPracticeItem> writingItems,
    List<LearningLesson> fallbackLessons,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.writing);
    final bool useFallbackLessons =
        widget.writingService == null && fallbackLessons.isNotEmpty;
    if (useFallbackLessons) {
      return _buildObjectiveLessonTiles(
        context,
        fallbackLessons,
        _MilestoneFilter.writing,
        'Viết',
      );
    }
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.writing]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final WritingPracticeItem item in writingItems)
        Builder(
          builder: (_) {
            final int globalIdx = _allWritingItems.indexWhere(
              (WritingPracticeItem e) => e.id == item.id,
            );
            return _MilestoneItemTile(
              tileKey: Key('milestoneWriting_${item.id}'),
              visual: visual,
              title: item.displayTitle,
              subtitle:
                  '${item.taskPillLabel} · ${item.minWords}–${item.maxWords} từ',
              locked: milestoneLocked,
              status: milestoneLocked
                  ? _lockedMilestonePill
                  : _writingItemStatus(item, globalIdx),
              onTap: milestoneLocked
                  ? _showLockedMilestoneMessage
                  : () => _openWritingItem(item, globalIdx, writingItems),
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<Listenable> listenables = <Listenable>[
      if (widget.grammarController != null) widget.grammarController!,
      if (widget.learningController != null) widget.learningController!,
      if (widget.vocabularyController != null) widget.vocabularyController!,
      if (widget.speakingController != null) widget.speakingController!,
      if (widget.model != null) widget.model!,
    ];
    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (BuildContext context, _) {
        final GrammarController? gc = widget.grammarController;
        final LearningController? lc = widget.learningController;
        final VocabularyController? vc = widget.vocabularyController;

        final List<GrammarTreeNode> grammarTopics = _grammarTopics();
        final List<LearningLesson> vocabLessons = _objectiveLessons(
          'VOCABULARY',
        );
        final List<Map<String, dynamic>> curatedTopics = _curatedVocabTopics();
        final List<LearningLesson> listeningLessons = _objectiveLessons(
          'LISTENING',
        );
        final List<_SpeakingMilestoneItem> speakingItems =
            _speakingItemsForLevel();
        final List<LearningLesson> speakingLessons = _objectiveLessons(
          'SPEAKING',
        );
        final List<LearningLesson> readingLessons = _objectiveLessons(
          'READING',
        );
        final List<WritingPracticeItem> writingItems =
            _writingPracticeItemsForLevel();
        final List<LearningLesson> writingLessons = _objectiveLessons(
          'WRITING',
        );

        final List<Widget> grammarTiles = _buildGrammarTiles(
          context,
          grammarTopics,
        );
        final List<Widget> vocabularyTiles = _buildVocabularyTiles(
          context,
          vocabLessons,
          curatedTopics,
        );
        final List<Widget> listeningTiles = _buildObjectiveLessonTiles(
          context,
          listeningLessons,
          _MilestoneFilter.listening,
          'Nghe',
        );
        final List<Widget> speakingTiles = _buildSpeakingTiles(
          context,
          speakingItems,
          speakingLessons,
        );
        final List<Widget> readingTiles = _buildObjectiveLessonTiles(
          context,
          readingLessons,
          _MilestoneFilter.reading,
          'Đọc',
        );
        final List<Widget> writingTiles = _buildWritingTiles(
          context,
          writingItems,
          writingLessons,
        );

        final int grammarCount = grammarTiles.length;
        final int vocabularyCount = vocabularyTiles.length;
        final int listeningCount = listeningTiles.length;
        final int speakingCount = speakingTiles.length;
        final int readingCount = readingTiles.length;
        final int writingCount = writingTiles.length;
        final int coreCount = grammarCount + listeningCount + readingCount;
        final int completedCoreCount = _isSample
            ? 0
            : grammarTopics.where((t) => t.learnerStatus == 'COMPLETED').length +
                listeningLessons.where((l) => l.state == 'COMPLETED').length +
                readingLessons.where((l) => l.state == 'COMPLETED').length;
        final int extendedCount =
            vocabularyCount + speakingCount + writingCount;
        final int totalCount = coreCount + extendedCount;

        final bool waitingGrammar = gc != null && gc.loading && !gc.loaded;
        final bool waitingLearning =
            lc != null && lc.catalogueLoading && !lc.catalogueLoaded;
        final bool waitingVocab =
            vc != null && vc.loadingCuratedTopics && vc.curatedTopics.isEmpty;
        final bool isInitialLoading =
            !_isSample &&
            (waitingGrammar ||
                waitingLearning ||
                waitingVocab ||
                _speakingLoading ||
                _writingLoading) &&
            totalCount == 0;

        final String headerSubtitle =
            !isInitialLoading && extendedCount > 0 && coreCount > 0
            ? '$coreCount bài giáo trình + $extendedCount mục Từ vựng · Nói · Viết AI'
            : _cefrSubtitle(_normalizedCefr);

        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: 'Mốc ${widget.milestoneCefr}',
          child: Container(
            key: const Key('cefrMilestoneDetailSheet'),
            decoration: const BoxDecoration(
              color: AppColors.grey25,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            clipBehavior: Clip.antiAlias,
            child: ScaffoldMessenger(
              key: _messengerKey,
              child: Scaffold(
                backgroundColor: AppColors.grey25,
                body: _buildBody(
                  context,
                  headerSubtitle: headerSubtitle,
                  gc: gc,
                  lc: lc,
                  grammarTiles: grammarTiles,
                  vocabularyTiles: vocabularyTiles,
                  listeningTiles: listeningTiles,
                  speakingTiles: speakingTiles,
                  readingTiles: readingTiles,
                  writingTiles: writingTiles,
                  waitingGrammar: waitingGrammar,
                  waitingLearning: waitingLearning,
                  waitingVocab: waitingVocab,
                  isInitialLoading: isInitialLoading,
                  completedCoreCount: completedCoreCount,
                  totalCoreCount: coreCount,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required String headerSubtitle,
    required GrammarController? gc,
    required LearningController? lc,
    required List<Widget> grammarTiles,
    required List<Widget> vocabularyTiles,
    required List<Widget> listeningTiles,
    required List<Widget> speakingTiles,
    required List<Widget> readingTiles,
    required List<Widget> writingTiles,
    required bool waitingGrammar,
    required bool waitingLearning,
    required bool waitingVocab,
    required bool isInitialLoading,
    required int completedCoreCount,
    required int totalCoreCount,
  }) {
    final int grammarCount = grammarTiles.length;
    final int vocabularyCount = vocabularyTiles.length;
    final int listeningCount = listeningTiles.length;
    final int speakingCount = speakingTiles.length;
    final int readingCount = readingTiles.length;
    final int writingCount = writingTiles.length;

    final double hPad = MediaQuery.sizeOf(context).width < 360 ? 12.0 : 16.0;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final bool showLevelUpBanner =
        !_isSample &&
        widget.onOpenLevelUp != null &&
        widget.milestoneCefr == (widget.placementCefr ?? widget.milestoneCefr) &&
        widget.milestoneCefr != 'C2';
    final List<(_MilestoneFilter, Key, String)> tabs =
        <(_MilestoneFilter, Key, String)>[
          (
            _MilestoneFilter.grammar,
            const Key('milestoneFilterGrammar'),
            'Ngữ pháp ($grammarCount)',
          ),
          (
            _MilestoneFilter.vocabulary,
            const Key('milestoneFilterVocabulary'),
            'Từ vựng ($vocabularyCount)',
          ),
          (
            _MilestoneFilter.listening,
            const Key('milestoneFilterListening'),
            'Nghe ($listeningCount)',
          ),
          (
            _MilestoneFilter.speaking,
            const Key('milestoneFilterSpeaking'),
            'Nói ($speakingCount)',
          ),
          (
            _MilestoneFilter.reading,
            const Key('milestoneFilterReading'),
            'Đọc ($readingCount)',
          ),
          (
            _MilestoneFilter.writing,
            const Key('milestoneFilterWriting'),
            'Viết ($writingCount)',
          ),
        ];

    final List<_SkillSectionData> sections = <_SkillSectionData>[
      _SkillSectionData(
        filter: _MilestoneFilter.grammar,
        title: 'Ngữ pháp',
        emptyMessage:
            'Chưa có chủ điểm ngữ pháp ở mốc ${widget.milestoneCefr}.',
        tiles: grammarTiles,
        loading: waitingGrammar,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.vocabulary,
        title: 'Từ vựng',
        emptyMessage: 'Chưa có chủ đề từ vựng ở mốc ${widget.milestoneCefr}.',
        tiles: vocabularyTiles,
        loading: waitingVocab,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.listening,
        title: 'Nghe',
        emptyMessage: 'Chưa có bài nghe ở mốc ${widget.milestoneCefr}.',
        tiles: listeningTiles,
        loading: waitingLearning,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.speaking,
        title: 'Nói',
        emptyMessage: 'Chưa có bài nói ở mốc ${widget.milestoneCefr}.',
        tiles: speakingTiles,
        loading: _speakingLoading,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.reading,
        title: 'Đọc',
        emptyMessage: 'Chưa có bài đọc ở mốc ${widget.milestoneCefr}.',
        tiles: readingTiles,
        loading: waitingLearning,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.writing,
        title: 'Viết',
        emptyMessage: 'Chưa có bài viết ở mốc ${widget.milestoneCefr}.',
        tiles: writingTiles,
        loading: _writingLoading,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          decoration: const BoxDecoration(
            color: AppColors.grey0,
            border: Border(bottom: BorderSide(color: AppColors.grey100)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD6DF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.flag_rounded,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  'Mốc ${widget.milestoneCefr}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.heading2.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.grey900,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _CefrMilestoneBadge(level: _normalizedCefr),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            headerSubtitle,
                            key: const Key('milestoneScopeSubtitle'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 12,
                              color: AppColors.grey800,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Semantics(
                      button: true,
                      label: 'Đóng chi tiết mốc',
                      child: Material(
                        color: AppColors.grey50,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          key: const Key('milestoneSheetClose'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: AppColors.grey900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 12),
                child: Row(
                  children: <Widget>[
                    for (final (
                          int idx,
                          (_MilestoneFilter f, Key k, String label),
                        )
                        in tabs.indexed) ...<Widget>[
                      if (idx > 0) const SizedBox(width: 8),
                      KeyedSubtree(
                        key: _chipKeys[f],
                        child: _FilterChipButton(
                          key: k,
                          label: label,
                          selected: _filter == f,
                          onTap: () => _selectFilter(f),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.isMilestoneLocked)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
            child: Container(
              key: const Key('milestoneLockedBanner'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.grey50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: AppColors.grey800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mốc $_normalizedCefr đang khóa · Hoàn thành mốc ${(widget.unlockRequirementCefr ?? '').trim().isNotEmpty ? widget.unlockRequirementCefr!.trim() : 'hiện tại'} trước để mở khóa làm bài.',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.grey800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (showLevelUpBanner && !widget.isMilestoneLocked)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
            child: LevelUpMilestoneBanner(
              milestoneCefr: widget.milestoneCefr,
              completedCount: completedCoreCount,
              totalCount: totalCoreCount,
              overview: widget.levelUpOverview,
              onOpenHub: widget.onOpenLevelUp!,
            ),
          ),
        if (gc?.error != null)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
            child: LearningError(
              gc!.error!,
              retry: () => gc.load(force: true),
            ),
          ),
        if (lc?.catalogueError != null)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
            child: LearningError(lc!.catalogueError!, retry: lc.loadCatalogue),
          ),
        Expanded(
          child: NotificationListener<ScrollStartNotification>(
            onNotification: (ScrollStartNotification notification) {
              if (notification.dragDetails != null) {
                _programmaticTargetPage = null;
              }
              return false;
            },
            child: PageView(
              key: const Key('milestoneSkillPager'),
              controller: _pageController,
              onPageChanged: _onPageChanged,
              children: <Widget>[
                for (final _SkillSectionData section in sections)
                  isInitialLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary700,
                          ),
                        )
                      : _buildSingleSkillPage(
                          hPad: hPad,
                          bottomPadding: 24 + bottomInset,
                          section: section,
                        ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSingleSkillPage({
    required double hPad,
    required double bottomPadding,
    required _SkillSectionData section,
  }) {
    if (section.loading && section.tiles.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary700),
      );
    }
    if (section.tiles.isEmpty) {
      return ListView(
        key: PageStorageKey<String>('milestone-page-${section.filter.name}'),
        padding: EdgeInsets.fromLTRB(hPad, 14, hPad, bottomPadding),
        children: <Widget>[
          _EmptySkillCard(
            visual: _skillVisuals[section.filter]!,
            message: section.emptyMessage,
          ),
        ],
      );
    }
    return ListView.separated(
      key: PageStorageKey<String>('milestone-page-${section.filter.name}'),
      padding: EdgeInsets.fromLTRB(hPad, 14, hPad, bottomPadding),
      itemCount: section.tiles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, int index) {
        final Widget tile = section.tiles[index];
        if (index >= 8) return tile;
        return ProgressStaggerEntrance(
          index: index,
          duration: const Duration(milliseconds: 240),
          slideDy: 0.04,
          child: tile,
        );
      },
    );
  }
}

class _SkillSectionData {
  const _SkillSectionData({
    required this.filter,
    required this.title,
    required this.emptyMessage,
    required this.tiles,
    required this.loading,
  });

  final _MilestoneFilter filter;
  final String title;
  final String emptyMessage;
  final List<Widget> tiles;
  final bool loading;
}

class _CefrMilestoneBadge extends StatelessWidget {
  const _CefrMilestoneBadge({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primary25,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.primary50),
    ),
    child: Text(
      level,
      style: AppTextStyles.caption.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.primary700,
        height: 1.2,
      ),
    ),
  );
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableAnim
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary700 : AppColors.grey25,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.primary700 : AppColors.grey100,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.grey0 : AppColors.grey900,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySkillCard extends StatelessWidget {
  const _EmptySkillCard({required this.visual, required this.message});

  final _SkillVisual visual;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.grey0,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.grey100),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.grey50,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(visual.icon, size: 18, color: AppColors.grey700),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.body.copyWith(
              fontSize: 13.5,
              color: AppColors.grey800,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MilestoneItemTile extends StatelessWidget {
  const _MilestoneItemTile({
    required this.tileKey,
    required this.visual,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onTap,
    this.locked = false,
  });

  final Key tileKey;
  final _SkillVisual visual;
  final String title;
  final String subtitle;
  final _StatusPillSpec status;
  final bool locked;
  final VoidCallback onTap;

  (Color bg, Color border, Color fg) _pillColors() => switch (status.tone) {
    _MilestoneStatusTone.positive => (
      AppColors.primary25,
      AppColors.primary50,
      AppColors.primary700,
    ),
    _MilestoneStatusTone.active => (
      AppColors.warning0,
      AppColors.warning25,
      const Color(0xFF9A5500),
    ),
    _MilestoneStatusTone.muted => (
      AppColors.grey50,
      AppColors.grey100,
      AppColors.grey800,
    ),
    _MilestoneStatusTone.neutral => (
      AppColors.grey25,
      AppColors.grey100,
      AppColors.grey800,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (Color pillBg, Color pillBorder, Color pillFg) = _pillColors();
    return ProgressPressScale(
      pressedScale: 0.985,
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.grey0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.grey100),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: tileKey,
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: locked ? AppColors.grey50 : visual.iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    visual.icon,
                    size: 19,
                    color: locked ? AppColors.grey700 : visual.iconFg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey900,
                          height: 1.3,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: AppColors.grey800,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 104),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: pillBorder),
                    ),
                    child: Text(
                      status.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: pillFg,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  locked
                      ? Icons.lock_outline_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.grey600,
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
