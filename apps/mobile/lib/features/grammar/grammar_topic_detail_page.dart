import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/learning_detail_header.dart';
import '../learning/learning_controller.dart';
import '../learning/learning_pages.dart' show LearningError, openLearningLesson;
import '../learning/learning_widgets.dart'
    show AiTutorScreenPolicy, previewPush;
import 'grammar_controller.dart';
import 'grammar_detail_widgets.dart';
import 'grammar_repository.dart';

/// Displays a blocking dialog listing uncompleted prerequisite grammar topics
/// and returns the selected prerequisite to navigate to when confirmed.
Future<GrammarTreeNode?> showGrammarLockedDialog({
  required BuildContext context,
  required List<GrammarTreeNode> prerequisites,
}) {
  final String prereqNames = prerequisites
      .map((GrammarTreeNode p) => p.titleVi)
      .join(', ');
  return showDialog<GrammarTreeNode>(
    context: context,
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: AppColors.surfaceLight,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        child: Padding(
          padding: AppSpacing.dialogPadding,
          child: LayoutBuilder(
            builder: (BuildContext ctx, BoxConstraints constraints) {
              final bool stackActions = constraints.maxWidth < 280;
              final Widget cancelBtn = CustomAppButton(
                key: const ValueKey<String>('grammar-locked-cancel'),
                text: dialogContext.tr('common.actions.cancel'),
                isSecondary: true,
                fontSize: 14.5,
                onPressed: () => Navigator.of(dialogContext).pop(null),
              );
              final Widget learnBtn = CustomAppButton(
                key: const ValueKey<String>('grammar-locked-learn'),
                text: dialogContext.tr('grammar.detail.openPrerequisite'),
                fontSize: 14.5,
                onPressed: () =>
                    Navigator.of(dialogContext).pop(prerequisites.first),
              );

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    dialogContext.tr(
                      'grammar.detail.lockedPrompt',
                      args: <String, Object?>{'names': prereqNames},
                    ),
                    style: AppTextStyles.heading2,
                  ),
                  AppSpacing.gapLg,
                  if (stackActions)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[learnBtn, AppSpacing.gapSm, cancelBtn],
                    )
                  else
                    Row(
                      children: <Widget>[
                        Expanded(flex: 2, child: cancelBtn),
                        AppSpacing.gapSm,
                        Expanded(flex: 5, child: learnBtn),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

class GrammarCefrBadge extends StatelessWidget {
  const GrammarCefrBadge({super.key, required this.level});

  final String level;

  static (Color bg, Color fg) _palette(String level) => switch (level) {
    'A1' || 'A2' => (AppColors.primary50, AppColors.primary800),
    'B1' || 'B2' => (AppColors.warning0, AppColors.warning300),
    'C1' || 'C2' => (AppColors.error0, AppColors.error200),
    _ => (AppColors.grey50, AppColors.grey800),
  };

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = _palette(level);
    return Container(
      padding: AppSpacing.chipSmPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.tagRadius,
        border: AppBorders.solid(fg.withValues(alpha: 0.25)),
      ),
      child: Text(
        level,
        style: AppTextStyles.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class GrammarLearnerStatusBadge extends StatelessWidget {
  const GrammarLearnerStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (String label, Color bg, Color fg) = switch (status) {
      'COMPLETED' => (
        context.tr('grammar.detail.statusCompleted'),
        AppColors.success0,
        AppColors.success200,
      ),
      'IN_PROGRESS' => (
        context.tr('grammar.detail.statusInProgress'),
        AppColors.warning0,
        AppColors.warning300,
      ),
      'LOCKED' => (
        context.tr('grammar.detail.statusLocked'),
        AppColors.grey50,
        AppColors.grey700,
      ),
      _ => (
        context.tr('grammar.detail.statusReady'),
        AppColors.primary25,
        AppColors.primary700,
      ),
    };

    return Container(
      padding: AppSpacing.chipSmPadding,
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.tagRadius),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class GrammarTopicDetailPage extends StatefulWidget {
  const GrammarTopicDetailPage({
    super.key,
    required this.controller,
    required this.topicCode,
    required this.initialTitleVi,
    required this.initialCefrLevel,
    this.learningController,
    this.placementCefr,
    this.preferredLessonId,
  });

  final GrammarController controller;
  final String topicCode;
  final String initialTitleVi;
  final String initialCefrLevel;
  final LearningController? learningController;
  final String? placementCefr;
  final String? preferredLessonId;

  @override
  State<GrammarTopicDetailPage> createState() => _GrammarTopicDetailPageState();
}

class _GrammarTopicDetailPageState extends State<GrammarTopicDetailPage> {
  static final SystemUiOverlayStyle _lightOverlay = SystemUiOverlayStyle.light
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );
  static final SystemUiOverlayStyle _darkOverlay = SystemUiOverlayStyle.dark
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);
  GrammarTopicDetail? _detail;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _fetch();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _scrolled.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final bool next =
        _scrollController.hasClients && _scrollController.offset > 18;
    if (mounted && next != _scrolled.value) {
      _scrolled.value = next;
    }
  }

  Future<void> _fetch({bool force = false}) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final GrammarTopicDetail res = await widget.controller.loadTopicDetail(
        widget.topicCode,
        force: force,
      );
      if (!mounted) return;
      setState(() {
        _detail = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = widget.controller.formatError(e);
        _loading = false;
      });
    }
  }

  Future<void> _openRelatedTopic(GrammarRelatedTopic related) async {
    if (related.learnerStatus == 'LOCKED') {
      final GrammarTreeNode? node = widget.controller.findTopicByCode(
        related.code,
      );
      if (node != null) {
        final List<GrammarTreeNode> prereqs = widget.controller
            .uncompletedPrerequisites(
              node,
              minimumBlockingCefr: widget.placementCefr,
            );
        if (prereqs.isNotEmpty) {
          final GrammarTreeNode? target = await showGrammarLockedDialog(
            context: context,
            prerequisites: prereqs,
          );
          if (!mounted || target == null) return;
          previewPush<void>(
            context,
            GrammarTopicDetailPage(
              controller: widget.controller,
              topicCode: target.code,
              initialTitleVi: target.titleVi,
              initialCefrLevel: target.cefrLevel,
              learningController: widget.learningController,
              placementCefr: widget.placementCefr,
            ),
          );
          return;
        }
      }
    }
    previewPush<void>(
      context,
      GrammarTopicDetailPage(
        controller: widget.controller,
        topicCode: related.code,
        initialTitleVi: related.titleVi,
        initialCefrLevel: related.cefrLevel,
        learningController: widget.learningController,
        placementCefr: widget.placementCefr,
      ),
    );
  }

  Future<void> _openLesson(GrammarLinkedLesson lesson) async {
    final LearningController? learningCtrl = widget.learningController;
    if (learningCtrl == null) return;
    await openLearningLesson(
      context,
      learningCtrl,
      lessonId: lesson.id,
      skipStudy: true,
    );
    if (!mounted) return;
    await widget.controller.load(force: true);
    if (!mounted) return;
    await _fetch(force: true);
  }

  String _formulaBadgeLabel(GrammarFormula item) {
    if (item.labelVi.trim().isNotEmpty) return item.labelVi;
    return switch (item.form) {
      'AFFIRMATIVE' => context.tr('grammar.detail.formAffirmative'),
      'NEGATIVE' => context.tr('grammar.detail.formNegative'),
      'QUESTION' => context.tr('grammar.detail.formQuestion'),
      _ => context.tr('grammar.detail.formNote'),
    };
  }

  GrammarLinkedLesson? _primaryLesson(GrammarTopicDetail detail) {
    if (detail.lessons.isEmpty || widget.learningController == null) return null;
    for (final lesson in detail.lessons) {
      if (lesson.id == widget.preferredLessonId) return lesson;
    }
    return detail.lessons.first;
  }

  List<Widget> _buildContentSections(GrammarTopicDetail detail) {
    final List<Widget> sections = <Widget>[];

    if (detail.formulas.isNotEmpty) {
      sections.add(
        GrammarFormulasSection(
          cefrLevel: detail.cefrLevel,
          formulas: detail.formulas,
          labelBuilder: _formulaBadgeLabel,
          elevated: sections.isEmpty,
        ),
      );
    }
    if (detail.usageNotes.isNotEmpty) {
      sections.add(
        GrammarUsageSection(
          notes: detail.usageNotes,
          elevated: sections.isEmpty,
        ),
      );
    }
    if (detail.examples.isNotEmpty) {
      sections.add(
        GrammarExamplesSection(
          examples: detail.examples,
          elevated: sections.isEmpty,
        ),
      );
    }
    if (detail.prerequisites.isNotEmpty || detail.dependents.isNotEmpty) {
      sections.add(
        GrammarRelatedRoadmapSection(
          prerequisites: detail.prerequisites,
          dependents: detail.dependents,
          badgeBuilder: (String level) => GrammarCefrBadge(level: level),
          onTapTopic: _openRelatedTopic,
          elevated: sections.isEmpty,
        ),
      );
    }
    if (detail.lessons.length > 1 && widget.learningController != null) {
      sections.add(
        _buildExtraLessonsSection(
          detail.lessons.where((lesson) => lesson.id != _primaryLesson(detail)?.id).toList(),
          elevated: sections.isEmpty,
        ),
      );
    }

    return sections;
  }

  Widget _buildExtraLessonsSection(
    List<GrammarLinkedLesson> extraLessons, {
    bool elevated = false,
  }) {
    return GrammarDetailSectionCard(
      title: context.tr('grammar.detail.extraLessonsTitle'),
      icon: Icons.menu_book_rounded,
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < extraLessons.length; i++) ...<Widget>[
          if (i > 0) AppSpacing.gapSm,
          Material(
            color: AppColors.grey5,
            borderRadius: AppRadius.cardCompactRadius,
            child: InkWell(
              borderRadius: AppRadius.cardCompactRadius,
              onTap: () => _openLesson(extraLessons[i]),
              child: Container(
                padding: AppSpacing.allSm,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.cardCompactRadius,
                  border: AppBorders.hairline(),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        extraLessons[i].title,
                        style: AppTextStyles.bodyStrong,
                      ),
                    ),
                    AppSpacing.gapSm,
                    Text(
                      context.tr(
                        'grammar.detail.minutes',
                        args: <String, Object?>{
                          'minutes': extraLessons[i].estimatedMinutes,
                        },
                      ),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final GrammarTopicDetail? detail = _detail;
    final String rawTitle = (detail?.titleVi.trim().isNotEmpty ?? false)
        ? detail!.titleVi.trim()
        : (detail?.titleEn.trim().isNotEmpty ?? false)
        ? detail!.titleEn.trim()
        : widget.initialTitleVi.trim();
    final String topicTitle = rawTitle.isNotEmpty ? rawTitle : widget.topicCode;
    final bool hasPractice =
        detail != null &&
        detail.lessons.isNotEmpty &&
        widget.learningController != null;

    return AiTutorScreenPolicy(
      visible: true,
      bottomClearance: hasPractice ? 76 : 24,
      screenContext: (
        screenLabel: context.tr(
          'grammar.detail.tutorScreenLabel',
          args: <String, Object?>{'title': topicTitle},
        ),
        promptSuggestion: context.tr(
          'grammar.detail.tutorPromptSuggestion',
          args: <String, Object?>{'title': topicTitle},
        ),
      ),
      child: _buildDetailScaffold(context, detail),
    );
  }

  Widget _buildDetailScaffold(
    BuildContext context,
    GrammarTopicDetail? detail,
  ) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double horizontalPad = isNarrow ? 10 : AppSpacing.horizontal(context);
    final String cefrLevel = detail?.cefrLevel ?? widget.initialCefrLevel;

    if (_loading || _error != null || detail == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          backgroundColor: AppColors.surfaceLight,
          surfaceTintColor: AppColors.surfaceLight,
          elevation: 0,
          centerTitle: true,
          toolbarHeight: LearningDetailTopBar.toolbarHeightOf(context),
          title: Text(
            context.tr('grammar.detail.pageTitle'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LearningDetailTopBar.titleStyleOf(
              context,
              AppColors.grey900,
            ),
          ),
          actions: <Widget>[
            Padding(
              padding: AppSpacing.only(right: AppSpacing.md),
              child: GrammarCefrBadge(level: cefrLevel),
            ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary500),
                )
              : _error != null
              ? Padding(
                  padding: AppSpacing.all(horizontalPad),
                  child: LearningError(
                    _error!,
                    retry: () => _fetch(force: true),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      );
    }

    final double topChromeHeight =
        MediaQuery.paddingOf(context).top +
        LearningDetailTopBar.toolbarHeightOf(context);
    final bool canPop = Navigator.of(context).canPop();
    final List<Widget> sections = _buildContentSections(detail);
    final primaryLesson = _primaryLesson(detail);

    return LookupScope(
      defaultSource: 'grammar',
      cefr: detail.cefrLevel,
      child: ValueListenableBuilder<bool>(
        valueListenable: _scrolled,
        builder: (BuildContext context, bool isScrolled, Widget? child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isScrolled ? _darkOverlay : _lightOverlay,
          child: Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: <Widget>[
                Expanded(
                  child: Stack(
                    children: <Widget>[
                      child!,
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LearningDetailTopBar(
                          scrolled: isScrolled,
                          title: isScrolled && detail.titleVi.isNotEmpty
                              ? detail.titleVi
                              : context.tr('grammar.detail.pageTitle'),
                          badgeLabel: detail.cefrLevel,
                          badgeColors: GrammarCefrBadge._palette(
                            detail.cefrLevel,
                          ),
                          onBack: canPop
                              ? () => Navigator.of(context).maybePop()
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                if (primaryLesson != null)
                  GrammarPracticeDock(
                    lesson: primaryLesson,
                    horizontalPadding: horizontalPad,
                    onStart: () => _openLesson(primaryLesson),
                  ),
              ],
            ),
          ),
        );
      },
      child: ListView(
        controller: _scrollController,
        primary: false,
        padding: AppSpacing.only(bottom: AppSpacing.lg),
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ClipRect(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          bottom: sections.isEmpty ? 0 : -112,
                          child: GrammarHeroGradientBackdrop(
                            fadeHeight: sections.isEmpty ? 40 : 122,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(height: topChromeHeight),
                            GrammarHeroHeader(detail: detail),
                            SizedBox(height: sections.isEmpty ? 36 : 14),
                          ],
                        ),
                      ],
                    ),
                    if (sections.isNotEmpty)
                      Padding(
                        padding: AppSpacing.symmetric(horizontal: horizontalPad),
                        child: sections.first,
                      ),
                  ],
                ),
              ),
            ],
          ),
          for (int i = 1; i < sections.length; i++)
            Padding(
              padding: AppSpacing.fromLTRB(
                horizontalPad,
                AppSpacing.s10,
                horizontalPad,
                0,
              ),
              child: sections[i],
            ),
        ],
      ),
      ),
    );
  }
}
