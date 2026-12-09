import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'practice_ai_explain_widgets.dart';

export '../ai_tutor/ai_tutor_overlay_host.dart'
    show AiTutorScreenContext, AiTutorScreenPolicy, AiTutorSurfacePolicy;
export 'practice_ai_explain_widgets.dart';

void previewMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<T?> previewPush<T>(
  BuildContext context,
  Widget page, {
  String? routeName,
}) {
  final inheritedScope = LookupScope.maybeUnlistenedOf(context);
  return Navigator.of(context).push<T>(
    MaterialPageRoute(
      settings: RouteSettings(name: routeName ?? page.runtimeType.toString()),
      builder: (_) => inheritedScope == null || page is LookupScope
          ? page
          : LookupScope.fromData(data: inheritedScope, child: page),
    ),
  );
}

class PreviewSurface extends StatelessWidget {
  const PreviewSurface({
    super.key,
    required this.child,
    this.showSampleLabel = true,
  });
  final Widget child;
  final bool showSampleLabel;

  @override
  Widget build(BuildContext context) => !showSampleLabel
      ? child
      : Stack(
          children: [
            child,
            Positioned(
              top: MediaQuery.paddingOf(context).top + 5,
              right: 16,
              child: IgnorePointer(
                child: Material(
                  color: AppColors.transparent,
                  child: Text(
                    context.tr('learning.widgets.sampleData'),
                    style: designText(10, color: AppColors.grey800),
                  ),
                ),
              ),
            ),
          ],
        );
}

class LearningCard extends StatelessWidget {
  const LearningCard({
    super.key,
    required this.children,
    this.gap = 16,
    this.onTap,
    this.onLongPress,
  });
  final List<Widget> children;
  final double gap;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  @override
  Widget build(BuildContext context) {
    final card = FigmaCard(
      padding: AppSpacing.sheetPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) AppSpacing.gapH(gap),
            children[i],
          ],
        ],
      ),
    );
    return onTap == null && onLongPress == null
        ? card
        : Semantics(
            button: true,
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              borderRadius: AppRadius.cardRadius,
              child: card,
            ),
          );
  }
}

class LearningPill extends StatelessWidget {
  const LearningPill(
    this.text, {
    super.key,
    this.selected = false,
    this.onTap,
    this.icon,
    this.color,
    this.fill,
    this.small = false,
  });
  final String text;
  final bool selected, small;
  final VoidCallback? onTap;
  final Widget? icon;
  final Color? color, fill;
  @override
  Widget build(BuildContext context) => Material(
    color: fill ?? (selected ? AppColors.primary25 : AppColors.white),
    shape: RoundedRectangleBorder(
      borderRadius: small ? AppRadius.tagRadius : AppRadius.buttonRadius,
      side: AppBorders.side(selected ? AppColors.primary500 : (fill ?? AppColors.grey200)),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: small ? AppRadius.tagRadius : AppRadius.buttonRadius,
      child: Padding(
        padding: AppSpacing.symmetric(horizontal: small ? 12 : 20, vertical: small ? 9 : 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[icon!, AppSpacing.gapW8],
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: designText(
                  14,
                  weight: FontWeight.w500,
                  color:
                      color ??
                      (selected ? AppColors.primary500 : AppColors.grey900),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class PreviewLevelBadge extends StatelessWidget {
  const PreviewLevelBadge({super.key, this.onTap, this.label = 'A1'});
  final VoidCallback? onTap;
  final String label;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: const BorderRadius.all(AppRadius.xsPoint),
    child: Container(
      height: 40,
      width: 40,
      padding: AppSpacing.horizontal10,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary25,
        border: AppBorders.primaryLight,
        borderRadius: const BorderRadius.all(AppRadius.xsPoint),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: designText(14, color: AppColors.primary500),
      ),
    ),
  );
}

Widget learningHeading(String value, {double size = 20}) =>
    Text(value, style: designHeading(size, height: size >= 28 ? 1 : 1.2));
Widget learningBody(String value, {double size = 16}) =>
    Text(value, style: designText(size, color: AppColors.grey800));

class PreviewToolbar extends StatelessWidget {
  const PreviewToolbar({
    super.key,
    required this.index,
    required this.total,
    this.onBack,
    required this.onNext,
    this.onGrid,
    this.nextLabel,
  });
  final int index, total;
  final VoidCallback? onBack, onNext, onGrid;
  final String? nextLabel;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 48,
        child: CustomAppButton(
          text: '',
          isSecondary: true,
          onPressed: onBack,
          borderRadius: AppRadius.tagRadius,
          icon: const FigmaAsset(
            'vocabulary-word/imgVuesaxLinearArrowLeft1',
            size: 20,
          ),
        ),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: CustomAppButton(
          text: '${index + 1}/$total',
          isSecondary: true,
          onPressed:
              onGrid ??
              () => previewMessage(
                context,
                context.tr(
                  'learning.widgets.questionOfTotal',
                  args: {'index': index + 1, 'total': total},
                ),
              ),
          borderRadius: AppRadius.tagRadius,
          icon: const FigmaAsset(
            'vocabulary-word/imgVuesaxBoldCategory',
            size: 20,
          ),
        ),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: CustomAppButton(
          key: const Key('previewNext'),
          text: nextLabel ?? context.tr('learning.widgets.next'),
          onPressed: onNext,
          borderRadius: AppRadius.tagRadius,
        ),
      ),
    ],
  );
}

class PreviewProgress extends StatelessWidget {
  const PreviewProgress({
    super.key,
    required this.index,
    required this.total,
    required this.label,
    this.sections = false,
  });
  final int index, total;
  final String label;
  final bool sections;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (sections)
        Row(
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: index / total,
                minHeight: 4,
                color: AppColors.primary500,
                backgroundColor: AppColors.grey200,
              ),
            ),
            AppSpacing.gapW12,
            Expanded(child: Container(height: 4, color: AppColors.grey200)),
          ],
        )
      else
        ClipRRect(
          borderRadius: AppRadius.pill,
          child: LinearProgressIndicator(
            value: (index + 1) / total,
            minHeight: 4,
            backgroundColor: AppColors.grey200,
            color: AppColors.primary500,
          ),
        ),
      AppSpacing.gapH12,
      Text(
        label,
        style: designText(
          16,
          weight: FontWeight.w500,
          color: AppColors.grey800,
          height: 1.5,
        ),
      ),
      AppSpacing.gapH12,
    ],
  );
}

DateTime vietnamNow([DateTime? now]) =>
    (now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));

const String learningHomeRouteName = 'learning-home';

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.zero,
    this.radius,
    this.clipBehavior = Clip.none,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry? radius;
  final Clip clipBehavior;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: clipBehavior,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: radius ?? AppRadius.dialogRadius,
      border: AppBorders.subtle,
      boxShadow: AppShadows.level1,
    ),
    child: child,
  );
}

class LearningGradientBackdrop extends StatelessWidget {
  const LearningGradientBackdrop({
    super.key,
    required this.scroll,
    this.scrollKey,
    this.extendedHero = false,
  });
  final ScrollController scroll;
  final Key? scrollKey;
  final bool extendedHero;

  @override
  Widget build(BuildContext context) {
    final double backdropHeight = extendedHero ? 520 : 460;
    final List<double> stops = extendedHero
        ? const [0.0, 0.25, 0.50, 0.66, 0.78, 0.88, 0.95, 1.0]
        : const [0.0, 0.22, 0.40, 0.55, 0.70, 0.83, 0.93, 1.0];
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: backdropHeight,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: scroll,
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [
                        AppColors.emeraldDeep700,
                        AppColors.emeraldDeep500,
                        AppColors.emeraldDeep300,
                        AppColors.emeraldSoft520,
                        AppColors.emeraldMint340,
                        AppColors.mint195,
                        AppColors.mint100,
                        AppColors.grey25,
                      ],
                      stops: stops,
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.74, -0.82),
                      radius: 0.75,
                      colors: [
                        AppColors.heroGlowMint21,
                        AppColors.heroGlowMint00,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          builder: (context, child) => Transform.translate(
            key: scrollKey,
            offset: Offset(0, scroll.hasClients ? -scroll.offset : 0),
            child: child,
          ),
        ),
      ),
    );
  }
}

class LevelCupBadge extends StatelessWidget {
  const LevelCupBadge({super.key, required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.pill,
    child: Container(
      padding: AppSpacing.tileSmPadding,
      decoration: BoxDecoration(
        color: AppColors.primary25,
        borderRadius: AppRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FigmaAsset('home-v3/cup', size: 22),
          AppSpacing.gapW4,
          Text(
            label,
            style: designText(
              18,
              weight: FontWeight.w600,
              color: AppColors.primary600,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Strips redundant AI heading labels (e.g. `**Giải thích:**`) and converts
/// Markdown list prefixes into clean bullets before rendering.
class _FeedbackStatusPill extends StatelessWidget {
  const _FeedbackStatusPill({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
  });

  final String label;
  final Color backgroundColor, borderColor, textColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: AppRadius.pill,
      border: AppBorders.solid(borderColor),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: textColor),
        AppSpacing.gapW5,
        Text(
          label,
          style: designText(12, weight: FontWeight.w600, color: textColor),
        ),
      ],
    ),
  );
}

/// Synchronized question review card used in lesson completion and history detail screens.
class LearningResultQuestionCard extends StatelessWidget {
  const LearningResultQuestionCard({
    super.key,
    required this.index,
    required this.prompt,
    required this.options,
    required this.answer,
  });

  final int index;
  final String prompt;
  final List<Map<String, dynamic>> options;
  final Map<String, dynamic>? answer;

  @override
  Widget build(BuildContext context) {
    final checked = answer?['checked'] == true;
    final isCorrect = answer?['isCorrect'] == true;
    final explanation = (answer?['explanation'] as String? ?? '').trim();
    final evidence = (answer?['evidence'] as String? ?? '').trim();

    return Container(
      width: double.infinity,
      padding: AppSpacing.allMd,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(!checked
              ? AppColors.grey100
              : isCorrect
              ? AppColors.primary200
              : AppColors.error25),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: AppSpacing.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.pill,
                  border: AppBorders.outline,
                ),
                child: Text(
                  context.tr(
                    'learning.widgets.questionNumber',
                    args: {'number': index + 1},
                  ),
                  style: designText(
                    12,
                    weight: FontWeight.w600,
                    color: AppColors.grey800,
                  ),
                ),
              ),
              const Spacer(),
              if (checked)
                _FeedbackStatusPill(
                  label: isCorrect
                      ? context.tr('learning.widgets.statusCorrect')
                      : context.tr('learning.widgets.statusIncorrect'),
                  backgroundColor: isCorrect
                      ? AppColors.primary25
                      : AppColors.error0,
                  borderColor: isCorrect
                      ? AppColors.primary200
                      : AppColors.error25,
                  textColor: isCorrect
                      ? AppColors.primary700
                      : AppColors.error200,
                  icon: isCorrect
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                )
              else
                _FeedbackStatusPill(
                  label: context.tr('learning.widgets.statusUnanswered'),
                  backgroundColor: AppColors.grey50,
                  borderColor: AppColors.grey200,
                  textColor: AppColors.grey600,
                  icon: Icons.help_outline_rounded,
                ),
            ],
          ),
          AppSpacing.gapH10,
          ContextualLookupText.plain(
            prompt,
            style: designText(
              16,
              weight: FontWeight.w600,
              color: AppColors.grey900,
              height: 1.4,
            ),
          ),
          AppSpacing.gapH12,
          if (hasVisualImageOptions(options))
            PracticeImageAnswerGrid(
              options: options,
              checked: checked,
              selectedOptionId: answer?['optionId'] as String?,
              correctOptionId: answer?['correctOptionId'] as String?,
              keyPrefix: 'result-q$index-option-',
              showReviewLabels: true,
            )
          else
            for (final (optIndex, option) in options.indexed) ...[
              if (optIndex > 0) AppSpacing.gapH8,
              _ReviewOptionRow(
                letter: String.fromCharCode(65 + optIndex),
                text: option['text'] as String,
                chosen: option['id'] == answer?['optionId'],
                correct: checked && option['id'] == answer?['correctOptionId'],
              ),
            ],
          if (explanation.isNotEmpty) ...[
            AppSpacing.gapH12,
            ReadingFormattedText(
              explanation,
              style: designText(14, color: AppColors.grey800, height: 1.5),
            ),
          ],
          if (evidence.isNotEmpty) ...[
            AppSpacing.gapH12,
            ReadingEvidenceQuote(evidence),
          ],
        ],
      ),
    );
  }
}

class _ReviewOptionRow extends StatelessWidget {
  const _ReviewOptionRow({
    required this.letter,
    required this.text,
    required this.chosen,
    required this.correct,
  });

  final String letter;
  final String text;
  final bool chosen;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final wrongChoice = chosen && !correct;
    final bg = correct
        ? AppColors.primary25
        : wrongChoice
        ? AppColors.error0
        : AppColors.grey5;
    final border = correct
        ? AppColors.primary200
        : wrongChoice
        ? AppColors.error25
        : AppColors.grey100;
    final tone = correct
        ? AppColors.primary800
        : wrongChoice
        ? AppColors.error200
        : AppColors.grey800;

    return Container(
      width: double.infinity,
      padding: AppSpacing.tilePadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(border),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              border: AppBorders.solid(border),
            ),
            child: Text(
              letter,
              style: designText(12, weight: FontWeight.w600, color: tone),
            ),
          ),
          AppSpacing.gapW10,
          Expanded(
            child: ContextualLookupText.plain(
              text,
              style: designText(
                14,
                weight: (correct || chosen) ? FontWeight.w500 : FontWeight.w400,
                color: tone,
                height: 1.35,
              ),
            ),
          ),
          if (correct || wrongChoice) ...[
            AppSpacing.gapW8,
            Text(
              correct
                  ? context.tr('learning.widgets.correctOptionTag')
                  : context.tr('learning.widgets.chosenOptionTag'),
              style: designText(12, weight: FontWeight.w600, color: tone),
            ),
          ],
        ],
      ),
    );
  }
}
