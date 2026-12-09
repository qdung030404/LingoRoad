import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../auth/session_controller.dart';
import '../common.dart';
import 'audio_controls.dart';
import 'placement_controller.dart';
import 'placement_result_pages.dart';

export 'placement_result_pages.dart';

class PlacementHome extends StatefulWidget {
  const PlacementHome({super.key, required this.session});
  final SessionController session;
  @override
  State<PlacementHome> createState() => _PlacementHomeState();
}

class _PlacementHomeState extends State<PlacementHome> {
  bool busy = false;
  String? error;
  Future<void> begin() async {
    setState(() {
      busy = true;
      error = null;
    });
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionPage(session: widget.session),
      ),
    );
    try {
      await widget.session.refreshPlacement();
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final resume = widget.session.placement['status'] == 'IN_PROGRESS';
    return LookupScope.disabled(
      child: FigmaPage(
      title: context.tr('placement.home.title'),
      headerHeight: 42,
      trailing: profileAction(context, widget.session),
      bottom: CustomAppButton(
        text: context.tr(
          resume
              ? 'placement.home.resumeButton'
              : 'placement.home.startButton',
        ),
        onPressed: begin,
        isLoading: busy,
      ),
      child: ListView(
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        children: [
          Text(
            context.tr(
              resume
                  ? 'placement.home.resumeHeadline'
                  : 'placement.home.startHeadline',
            ),
            style: designHeading(AppTextSizes.hero, height: 1),
          ),
          AppSpacing.gapH24,
          FigmaCard(
            padding: AppSpacing.all12,
            child: Column(
              children: [
                _introLine(
                  'intro/imgVuesaxBulkTimer',
                  resume
                      ? context.tr(
                          'placement.home.resumeProgress',
                          args: <String, Object?>{
                            'count': widget.session.placement['currentIndex'] ?? 0,
                          },
                        )
                      : context.tr('placement.home.estimatedDuration'),
                ),
                AppSpacing.gapH12,
                _introLine(
                  'intro/imgVuesaxBulkTask',
                  context.tr('placement.home.twoParts'),
                ),
              ],
            ),
          ),
          AppSpacing.gapH24,
          for (final entry in [
            (
              'intro/imgVuesaxBulkSetting5',
              context.tr('placement.home.feature1Title'),
              context.tr('placement.home.feature1Subtitle'),
            ),
            (
              'intro/imgVuesaxBulkTask1',
              context.tr('placement.home.feature2Title'),
              context.tr('placement.home.feature2Subtitle'),
            ),
            (
              'intro/imgChart',
              context.tr('placement.home.feature3Title'),
              context.tr('placement.home.feature3Subtitle'),
            ),
          ])
            Padding(
              padding: AppSpacing.only(
                left: AppSpacing.sm,
                right: AppSpacing.md,
                bottom: AppSpacing.lg,
              ),
              child: Row(
                children: [
                  FigmaAsset(entry.$1, size: 20),
                  AppSpacing.gapW12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.$2,
                          style: designText(
                            AppTextSizes.base,
                            weight: FontWeight.w500,
                          ),
                        ),
                        AppSpacing.gapH4,
                        Text(
                          entry.$3,
                          style: designText(
                            AppTextSizes.sm,
                            color: AppColors.grey800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (error != null) ErrorNotice(error!),
        ],
      ),
      ),
    );
  }

  Widget _introLine(String icon, String text) => Row(
    children: [
      Container(
        padding: AppSpacing.all12,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          shape: BoxShape.circle,
        ),
        child: FigmaAsset(icon, size: 20),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: Text(
          text,
          style: designText(AppTextSizes.xl, weight: FontWeight.w500),
        ),
      ),
    ],
  );
}

class QuestionPage extends StatefulWidget {
  const QuestionPage({super.key, required this.session});
  final SessionController session;
  @override
  State<QuestionPage> createState() => _QuestionPageState();
}

class _QuestionPageState extends State<QuestionPage> {
  late final controller = PlacementController(widget.session.api);
  bool listeningReady = false, audioVisible = true;
  @override
  void initState() {
    super.initState();
    controller.start();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => audioVisible = false);
    await controller.submit();
    if (!mounted) return;
    if (controller.result != null) {
      widget.session.acceptPlacementResult(
        controller.sessionId!,
        controller.result!,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultPage(
            session: widget.session,
            sessionId: controller.sessionId!,
            initialResult: controller.result,
          ),
        ),
      );
    } else {
      setState(() => audioVisible = true);
    }
  }

  Future<void> review() async {
    setState(() => audioVisible = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewPage(
          session: widget.session,
          sessionId: controller.sessionId!,
          initialIndex: (controller.item?['index'] as int? ?? 1) - 1,
        ),
      ),
    );
    if (mounted) setState(() => audioVisible = true);
  }

  @override
  Widget build(BuildContext context) => LookupScope.disabled(
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
      final item = controller.item;
      if (item == null) {
        return FigmaPage(
          title: context.tr('placement.home.title'),
          child: controller.busy
              ? const Center(child: CircularProgressIndicator())
              : PageBody(
                  children: [
                    ErrorNotice(
                      controller.error ??
                          context.tr('placement.errors.loadTestFailed'),
                      onRetry: controller.start,
                    ),
                  ],
                ),
        );
      }
      final listening = item['skill'] == 'LISTENING';
      if (listening && !listeningReady) {
        return FigmaPage(
          title: context.tr('placement.question.partListening'),
          bottom: CustomAppButton(
            text: context.tr('placement.question.startListening'),
            onPressed: () => setState(() => listeningReady = true),
          ),
          child: Padding(
            padding: AppSpacing.allMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionProgress(index: 5),
                AppSpacing.gapH32,
                Text(
                  context.tr('placement.question.listeningReadyHeadline'),
                  style: designHeading(AppTextSizes.hero, height: 1),
                ),
                AppSpacing.gapH24,
                FigmaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'placement.question.listeningReadySubtitle',
                        ),
                        style: designText(
                          AppTextSizes.xl,
                          weight: FontWeight.w500,
                        ),
                      ),
                      AppSpacing.gapH12,
                      Text(
                        context.tr('placement.question.listeningReadyHint'),
                        style: designText(
                          AppTextSizes.base,
                          color: AppColors.grey800,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
      final index = item['index'] as int;
      final sectionIndex = item['sectionIndex'] as int? ?? index % 5;
      final options = (item['options'] as List).cast<String>();
      return FigmaPage(
        title: context.tr(
          listening
              ? 'placement.question.partListening'
              : 'placement.question.partReading',
        ),
        trailing: IconButton(
          tooltip: context.tr('placement.question.instructionsTooltip'),
          icon: FigmaAsset(
            listening
                ? 'listening/imgVuesaxLinearFlag'
                : 'reading/imgVuesaxLinearMessageQuestion',
          ),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (sheetContext) => Padding(
              padding: AppSpacing.allLg,
              child: Text(
                sheetContext.tr('placement.question.instructionsBody'),
              ),
            ),
          ),
        ),
        bottom: QuestionToolbar(
          progress: '${sectionIndex + 1}/5',
          onReview: review,
          canReview: index > 0 && !controller.busy,
          label: context.tr(
            index == controller.totalItems - 1
                ? 'placement.question.submit'
                : 'placement.question.next',
          ),
          onNext: controller.selected == null ? null : submit,
          busy: controller.busy,
        ),
        child: ListView(
          key: ValueKey(item['id']),
          padding: AppSpacing.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          children: [
            SectionProgress(index: index),
            AppSpacing.gapH12,
            Semantics(
              label: context.tr(
                'placement.question.numberSemantic',
                args: <String, Object?>{
                  'current': index + 1,
                  'total': controller.totalItems,
                },
              ),
              child: Text(
                context.tr(
                  'placement.question.sectionNumber',
                  args: <String, Object?>{'current': sectionIndex + 1},
                ),
                key: const Key('questionNumber'),
                style: designText(
                  AppTextSizes.xl,
                  weight: FontWeight.w500,
                  color: AppColors.grey800,
                  height: 1.5,
                ),
              ),
            ),
            AppSpacing.gapH12,
            if (item['passage'] is String &&
                (item['passage'] as String).isNotEmpty)
              PassageCard(passage: item['passage'] as String),
            if (listening && audioVisible && item['mediaUrl'] != null)
              AudioControls(
                key: ValueKey(item['id']),
                url: Uri.parse(
                  widget.session.api.config.apiBaseUrl,
                ).resolve(item['mediaUrl'] as String).toString(),
              ),
            AppSpacing.gapH32,
            Text(
              item['prompt'] as String,
              style: designText(
                AppTextSizes.title,
                weight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            AppSpacing.gapH24,
            for (var i = 0; i < options.length; i++)
              Padding(
                padding: AppSpacing.bottom12,
                child: AnswerOption(
                  key: ValueKey('option-$i'),
                  index: i,
                  text: options[i],
                  selected: controller.selected == i,
                  onTap: controller.busy ? null : () => controller.select(i),
                ),
              ),
            if (controller.error != null) ErrorNotice(controller.error!),
          ],
        ),
      );
      },
    ),
  );
}

class QuestionToolbar extends StatelessWidget {
  const QuestionToolbar({
    super.key,
    required this.progress,
    required this.onReview,
    required this.canReview,
    required this.label,
    this.onNext,
    this.busy = false,
  });
  final String progress, label;
  final VoidCallback onReview;
  final VoidCallback? onNext;
  final bool canReview, busy;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 48,
        child: CustomAppButton(
          text: '',
          isSecondary: true,
          borderRadius: AppRadius.tagRadius,
          icon: const FigmaAsset('reading/imgVuesaxLinearArrowLeft1', size: 20),
          onPressed: canReview ? onReview : null,
        ),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: CustomAppButton(
          text: progress,
          isSecondary: true,
          borderRadius: AppRadius.tagRadius,
          icon: const FigmaAsset('reading/imgVuesaxBoldCategory', size: 20),
          onPressed: busy ? null : onReview,
        ),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: CustomAppButton(
          key: const Key('submitAnswer'),
          text: label,
          borderRadius: AppRadius.tagRadius,
          fontSize: AppTextSizes.title,
          onPressed: onNext,
          isLoading: busy,
        ),
      ),
    ],
  );
}
