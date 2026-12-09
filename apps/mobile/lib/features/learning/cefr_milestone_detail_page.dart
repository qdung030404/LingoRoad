import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/api/api_client.dart' show Json;
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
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

part 'cefr_milestone_detail_data.dart';
part 'cefr_milestone_detail_tiles.dart';
part 'cefr_milestone_detail_widgets.dart';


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
  'A1' => AppLocalizations.current.tr('learning.cefr.subtitleA1'),
  'A2' => AppLocalizations.current.tr('learning.cefr.subtitleA2'),
  'B1' => AppLocalizations.current.tr('learning.cefr.subtitleB1'),
  'B2' => AppLocalizations.current.tr('learning.cefr.subtitleB2'),
  'C1' => AppLocalizations.current.tr('learning.cefr.subtitleC1'),
  'C2' => AppLocalizations.current.tr('learning.cefr.subtitleC2'),
  _ => AppLocalizations.current.tr('learning.cefr.subtitleDefault'),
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
    backgroundColor: AppColors.transparent,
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



  void _showLockedMilestoneMessage() {
    final String req = (widget.unlockRequirementCefr ?? '').trim();
    _showSheetMessage(
      AppLocalizations.current.tr(
        'learning.cefr.lockedMessage',
        args: <String, Object?>{
          'req': req.isNotEmpty
              ? req
              : AppLocalizations.current.tr('learning.cefr.currentMilestone'),
          'level': _normalizedCefr,
        },
      ),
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


  void _setState(VoidCallback fn) => setState(fn);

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
          context.tr('learning.cefr.skillListen'),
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
          context.tr('learning.cefr.skillRead'),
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
            ? context.tr(
                'learning.cefr.headerSubtitle',
                args: <String, Object?>{
                  'coreCount': coreCount,
                  'extendedCount': extendedCount,
                },
              )
            : _cefrSubtitle(_normalizedCefr);

        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: context.tr(
            'learning.cefr.milestoneLabel',
            args: <String, Object?>{'level': widget.milestoneCefr},
          ),
          child: Container(
            key: const Key('cefrMilestoneDetailSheet'),
            decoration: const BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.topXl,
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

}
