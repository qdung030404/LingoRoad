import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';
import 'lesson_pages.dart';
import 'preview_model.dart';

Widget learningSegments(
  List<String> labels,
  int selected,
  ValueChanged<int> onChange, {
  List<String>? icons,
}) {
  final bool slideSelection = labels.length >= 2;
  final BorderRadius pillRadius =
      icons == null ? AppRadius.buttonRadius : AppRadius.tagRadius;
  final Row buttons = Row(
    children: [
      for (var i = 0; i < labels.length; i++)
        Expanded(
          child: InkWell(
            onTap: () => onChange(i),
            borderRadius: pillRadius,
            child: Container(
              padding: AppSpacing.symmetric(vertical: icons == null ? 11.5 : 8),
              decoration: slideSelection
                  ? null
                  : BoxDecoration(
                      color: selected == i ? AppColors.white : AppColors.transparent,
                      borderRadius: pillRadius,
                      boxShadow: selected == i ? AppShadows.level1 : null,
                    ),
              child: Column(
                children: [
                  if (icons != null) ...[
                    FigmaAsset('practice/${icons[i]}', size: 20),
                    AppSpacing.gapH8,
                  ],
                  Text(
                    labels[i],
                    style: designText(
                      14,
                      weight: FontWeight.w500,
                      color: selected == i
                          ? AppColors.grey900
                          : AppColors.grey800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
  return Container(
    padding: AppSpacing.allXs,
    decoration: BoxDecoration(
      color: AppColors.grey50,
      borderRadius: icons == null ? AppRadius.buttonRadius : AppRadius.cardSm,
    ),
    child: slideSelection
        ? Stack(
            children: <Widget>[
              Positioned.fill(
                child: Builder(
                  builder: (context) => AnimatedAlign(
                    alignment: Alignment(
                      labels.length == 1
                          ? 0
                          : -1 + 2 * selected / (labels.length - 1),
                      0,
                    ),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    child: FractionallySizedBox(
                      widthFactor: 1 / labels.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: pillRadius,
                          boxShadow: AppShadows.level1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Material(type: MaterialType.transparency, child: buttons),
            ],
          )
        : buttons,
  );
}

String _focusLabel(BuildContext context, String key) => switch (key) {
  'Đọc: Ngữ pháp' => context.tr('learning.weekly.focusReadingGrammar'),
  'Nghe' => context.tr('learning.weekly.focusListening'),
  'Nói' => context.tr('learning.weekly.focusSpeaking'),
  'Viết' => context.tr('learning.weekly.focusWriting'),
  _ => key,
};

Widget learningCatalogCard(
  String title,
  String description,
  int index,
  VoidCallback onTap, {
  String source = 'practice',
}) => LearningCard(
  gap: 16,
  onTap: onTap,
  children: [
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        learningHeading(title),
        AppSpacing.gapH8,
        learningBody(description),
      ],
    ),
    Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LearningPill(
                index == 0
                    ? AppLocalizations.current.tr(
                        'learning.weekly.statusCompleted',
                      )
                    : index == 1
                    ? AppLocalizations.current.tr(
                        'learning.weekly.statusInProgress',
                      )
                    : AppLocalizations.current.tr(
                        'learning.weekly.statusNotStarted',
                      ),
                small: true,
                fill: index == 0
                    ? AppColors.primary25
                    : index == 1
                    ? AppColors.warning0
                    : AppColors.white,
                color: index == 0
                    ? AppColors.heroGradientStart
                    : index == 1
                    ? AppColors.amber550
                    : AppColors.grey900,
              ),
              LearningPill(
                AppLocalizations.current.tr(
                  'learning.weekly.durationMinutes',
                  args: <String, Object?>{
                    'minutes': index == 0
                        ? 8
                        : index == 1
                        ? 5
                        : 10,
                  },
                ),
                small: true,
                icon: FigmaAsset('$source/imgVuesaxLinearTimer', size: 20),
              ),
            ],
          ),
        ),
        AppSpacing.gapW8,
        FigmaAsset(
          '$source/imgFrame${index == 0
              ? 74
              : index == 1
              ? 75
              : 76}',
          size: 40,
        ),
      ],
    ),
  ],
);

// Retain visited tab elements and their scroll positions while PageView prepares
// the adjacent viewport. Navigation changes rebuild only the bottom bar.
class RetainedTab extends StatefulWidget {
  const RetainedTab({super.key, required this.child});
  final Widget child;

  @override
  State<RetainedTab> createState() => _RetainedTabState();
}

class _RetainedTabState extends State<RetainedTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class WeeklyPlanPage extends StatelessWidget {
  const WeeklyPlanPage({super.key, required this.model});
  final PreviewModel model;
  @override
  Widget build(BuildContext context) => AiTutorScreenPolicy(
    bottomClearance: 172,
    child: AnimatedBuilder(
      animation: model,
    builder: (context, _) => PreviewSurface(
      child: FigmaPage(
        titleStyle: designHeading(18),
        title: '',
        headerHeight: 42,
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomAppButton(
              text: context.tr('learning.weekly.startLearning'),
              onPressed: () =>
                  previewPush(context, VocabularyLessonPage(model: model)),
            ),
            AppSpacing.gapH16,
            CustomAppButton(
              text: context.tr('learning.weekly.adjustPlan'),
              isSecondary: true,
              onPressed: () =>
                  previewPush(context, AdjustPlanPage(model: model)),
            ),
          ],
        ),
        child: ListView(
          padding: AppSpacing.fromLTRB(16, 16, 16, 8),
          children: [
            learningHeading(
              context.tr('learning.weekly.firstWeekTitle'),
              size: 28,
            ),
            AppSpacing.gapH16,
            learningBody(context.tr('learning.weekly.planIntro')),
            AppSpacing.gapH24,
            LearningCard(
              children: [
                learningHeading(context.tr('learning.weekly.thisWeekFocus')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: model.focus
                      .map((s) => LearningPill(_focusLabel(context, s)))
                      .toList(),
                ),
              ],
            ),
            AppSpacing.gapH12,
            LearningCard(
              children: [
                learningHeading(context.tr('learning.weekly.dailyStudyTime')),
                _planRow(
                  'plan/imgVuesaxBulkTimer',
                  context.tr(
                    'learning.weekly.minutesPerDay',
                    args: <String, Object?>{'minutes': model.dailyMinutes},
                  ),
                  context.tr('learning.weekly.shortSessionsHint'),
                ),
              ],
            ),
            AppSpacing.gapH12,
            LearningCard(
              children: [
                learningHeading(context.tr('learning.weekly.startTodayTitle')),
                _planRow(
                  'plan/imgTaskSquare',
                  context.tr('learning.weekly.warmupSessionTitle'),
                  context.tr('learning.weekly.warmupSessionSubtitle'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    ),
  );
  Widget _planRow(String icon, String title, String subtitle) => Row(
    children: [
      Container(
        padding: AppSpacing.all12,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          shape: BoxShape.circle,
        ),
        child: FigmaAsset(icon, size: 20),
      ),
      AppSpacing.gapW12,
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: designText(14, weight: FontWeight.w500)),
            AppSpacing.gapH4,
            learningBody(subtitle, size: 12),
          ],
        ),
      ),
    ],
  );
}

class AdjustPlanPage extends StatefulWidget {
  const AdjustPlanPage({super.key, required this.model});
  final PreviewModel model;
  @override
  State<AdjustPlanPage> createState() => _AdjustPlanPageState();
}

class _AdjustPlanPageState extends State<AdjustPlanPage> {
  late int minutes = widget.model.dailyMinutes;
  late Set<String> focus = Set.of(widget.model.focus);
  Future<void> save() async {
    await widget.model.savePlan(minutes, focus);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AiTutorScreenPolicy(
    bottomClearance: 172,
    child: PreviewSurface(
      child: FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.weekly.adjustPlan'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomAppButton(
            text: context.tr('learning.weekly.startLearning'),
            onPressed: focus.isEmpty
                ? null
                : () async {
                    await widget.model.savePlan(minutes, focus);
                    if (context.mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute<void>(
                          settings: const RouteSettings(
                            name: 'VocabularyLessonPage',
                          ),
                          builder: (_) =>
                              VocabularyLessonPage(model: widget.model),
                        ),
                      );
                    }
                  },
          ),
          AppSpacing.gapH16,
          CustomAppButton(
            text: context.tr('learning.weekly.savePlan'),
            isSecondary: true,
            onPressed: focus.isEmpty ? null : save,
          ),
        ],
      ),
      child: ListView(
        padding: AppSpacing.fromLTRB(16, 16, 16, 8),
        children: [
          LearningCard(
            children: [
              learningHeading(context.tr('learning.weekly.skillsToFocus')),
              learningBody(
                context.tr('learning.weekly.planIntro'),
                size: 14,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in ['Đọc: Ngữ pháp', 'Nghe', 'Nói', 'Viết'])
                    LearningPill(
                      _focusLabel(context, s),
                      selected: focus.contains(s),
                      onTap: () => setState(
                        () =>
                            focus.contains(s) ? focus.remove(s) : focus.add(s),
                      ),
                    ),
                ],
              ),
              if (focus.isEmpty)
                Text(context.tr('learning.weekly.selectAtLeastOneSkill')),
            ],
          ),
          AppSpacing.gapH12,
          LearningCard(
            children: [
              learningHeading(context.tr('learning.weekly.dailyStudyTime')),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in [5, 10, 20])
                    LearningPill(
                      context.tr(
                        'learning.weekly.durationMinutes',
                        args: <String, Object?>{'minutes': n},
                      ),
                      selected: minutes == n,
                      onTap: () => setState(() => minutes = n),
                    ),
                ],
              ),
            ],
          ),
          AppSpacing.gapH12,
          Container(
            padding: AppSpacing.allMd,
            decoration: BoxDecoration(
              color: AppColors.warning0,
              border: AppBorders.solid(AppColors.amber550),
              borderRadius: AppRadius.cardRadius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FigmaAsset('adjust/imgVuesaxOutlineInfoCircle', size: 28),
                AppSpacing.gapW12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('learning.weekly.noteTitle'),
                        style: designText(16, color: AppColors.amber550),
                      ),
                      AppSpacing.gapH8,
                      Text(
                        context.tr('learning.weekly.noteBody'),
                        style: designText(14, color: AppColors.amber550),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    ),
  );
}
