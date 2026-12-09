import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_detail_header.dart';
import '../../shared/learning_media_image.dart';
import '../../shared/soft_botanical_header.dart';
import '../dictionary/dictionary_download_dialog.dart';
import '../dictionary/dictionary_floating_bubble.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../dictionary/offline_dictionary_models.dart';
import '../learning/learning_widgets.dart';
import '../learning/learning_pages.dart' show LearningError;
import '../learning/progress_charts_widgets.dart' show ProgressPalette;
import '../learning/reading_word_lookup_sheet.dart';
import '../learning/vocabulary_summary.dart';
import 'curated_topic_detail_widgets.dart';
import 'curated_vocabulary_photos.dart';
import 'vocabulary_batch_add_page.dart';
import 'vocabulary_controller.dart';
import 'vocabulary_deck_detail_widgets.dart';
import 'vocabulary_image_helper.dart';
import 'vocabulary_models.dart';
import 'vocabulary_review_page.dart';
import 'vocabulary_tts_helper.dart';
import 'vocabulary_word_card.dart';
import 'vocabulary_word_edit_dialog.dart';
import 'word_collection_widgets.dart';

part 'vocabulary_words_tab.dart';
part 'vocabulary_page_dialogs.dart';


part 'vocabulary_deck_and_history_pages.dart';
part 'vocabulary_history_page.dart';

sealed class _ReviewLaunchOutcome {
  const _ReviewLaunchOutcome();
}

class _ReviewLaunchEmpty extends _ReviewLaunchOutcome {
  const _ReviewLaunchEmpty();
}

class _ReviewLaunchFailed extends _ReviewLaunchOutcome {
  const _ReviewLaunchFailed(this.error);
  final Object error;
}

class _VocabularyReviewLauncherPage extends StatefulWidget {
  const _VocabularyReviewLauncherPage({
    required this.controller,
    required this.loader,
    this.onReturnToVocabulary,
  });

  final VocabularyController controller;
  final Future<VocabularyReviewAttempt?> Function() loader;
  final VoidCallback? onReturnToVocabulary;

  @override
  State<_VocabularyReviewLauncherPage> createState() =>
      _VocabularyReviewLauncherPageState();
}

class _VocabularyReviewLauncherPageState
    extends State<_VocabularyReviewLauncherPage> {
  VocabularyReviewAttempt? _attempt;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    try {
      final attempt = await widget.loader();
      if (!mounted) return;
      if (!widget.controller.active || attempt == null) {
        Navigator.of(context).pop(const _ReviewLaunchEmpty());
        return;
      }
      setState(() {
        _attempt = attempt;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(_ReviewLaunchFailed(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _attempt == null) {
      return FigmaPage(
        title: context.tr('vocabulary.review.title'),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    return VocabularyReviewPage(
      controller: widget.controller,
      attemptId: _attempt!.id,
      initialAttempt: _attempt,
      onReturnToVocabulary: widget.onReturnToVocabulary,
    );
  }
}

Future<void> openVocabularyReview(
  BuildContext context,
  VocabularyController controller,
  String deckId, {
  String scope = 'NEEDS_REVIEW',
  VoidCallback? onReturnToVocabulary,
}) async {
  final beforeMutation = controller.mutationVersion;
  final beforeSummary = controller.summaryRefreshVersion;
  final outcome = await previewPush<_ReviewLaunchOutcome>(
    context,
    _VocabularyReviewLauncherPage(
      controller: controller,
      loader: () => controller.startReview(deckId, scope: scope),
      onReturnToVocabulary: onReturnToVocabulary,
    ),
  );
  if (!context.mounted || !controller.active) return;
  if (outcome is _ReviewLaunchFailed) {
    previewMessage(context, controller.message(outcome.error));
    return;
  }
  if (outcome is _ReviewLaunchEmpty) {
    if (scope == 'ALL') {
      previewMessage(context, context.tr('vocabulary.review.emptyAllDeck'));
      if (controller.stale) await controller.refresh();
      return;
    }
    final all = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('vocabulary.review.noMoreToReviewTitle')),
        content: Text(context.tr('vocabulary.review.noMoreToReviewContent')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('common.actions.close')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('vocabulary.review.reviewAll')),
          ),
        ],
      ),
    );
    if (all == true && context.mounted) {
      await openVocabularyReview(
        context,
        controller,
        deckId,
        scope: 'ALL',
        onReturnToVocabulary: onReturnToVocabulary,
      );
    }
    return;
  }
  if (controller.active &&
      (controller.mutationVersion != beforeMutation ||
          controller.summaryRefreshVersion != beforeSummary ||
          controller.stale)) {
    await controller.refresh();
  }
}

Future<void> openActiveVocabularyReview(
  BuildContext context,
  VocabularyController controller, {
  required VoidCallback onNoActiveReview,
  VoidCallback? onReturnToVocabulary,
}) async {
  final beforeMutation = controller.mutationVersion;
  final beforeSummary = controller.summaryRefreshVersion;
  final outcome = await previewPush<_ReviewLaunchOutcome>(
    context,
    _VocabularyReviewLauncherPage(
      controller: controller,
      loader: controller.findActiveReview,
      onReturnToVocabulary: onReturnToVocabulary,
    ),
  );
  if (!controller.active || !context.mounted) return;
  if (outcome is _ReviewLaunchFailed) {
    previewMessage(context, controller.message(outcome.error));
    return;
  }
  if (outcome is _ReviewLaunchEmpty) {
    onNoActiveReview();
    return;
  }
  if (controller.active &&
      (controller.mutationVersion != beforeMutation ||
          controller.summaryRefreshVersion != beforeSummary ||
          controller.stale)) {
    await controller.refresh();
  }
}

class VocabularyHomeSection extends StatelessWidget {
  const VocabularyHomeSection({
    super.key,
    required this.controller,
    required this.onWords,
    required this.onDeck,
    required this.onReview,
  });
  final VocabularyController controller;
  final VoidCallback onWords, onReview;
  final ValueChanged<String> onDeck;
  Future<void> review(BuildContext context) => openActiveVocabularyReview(
    context,
    controller,
    onNoActiveReview: onReview,
    onReturnToVocabulary: onWords,
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final data = controller.summary;
      if (data == null) {
        return LearningCard(
          children: [
            learningHeading(context.tr('vocabulary.collection.title'), size: 24),
            if (controller.loading)
              const Center(child: CircularProgressIndicator()),
            if (controller.error != null)
              LearningError(controller.error!, retry: controller.refresh),
          ],
        );
      }
      final totals = vocabularyJson(data['totals']);
      final recentDecks = vocabularyItems(data['decks']).take(6).toList();
      return Column(
        children: [
          if (controller.stale)
            Padding(
              padding: AppSpacing.bottom8,
              child: Text(context.tr('vocabulary.home.staleOffline')),
            ),
          if (controller.error != null)
            LearningError(controller.error!, retry: controller.refresh),
          VocabularySummary(
            totalWords: (totals['totalWords'] as num).toInt(),
            rememberedWords: (totals['rememberedWords'] as num).toInt(),
            reviewedWords: (totals['reviewedWords'] as num?)?.toInt(),
            learningWords: (totals['learningWords'] as num?)?.toInt(),
            dueWords: (totals['dueWords'] as num?)?.toInt(),
            realData: true,
            onWords: onWords,
            onReview: () => review(context),
            decks: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: AppSpacing.fromLTRB(15, 12, 15, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('vocabulary.home.recentDecks'),
                          style: designHeading(
                            14.5,
                            color: ProgressPalette.ink,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      InkWell(
                        borderRadius: AppRadius.tagRadius,
                        onTap: onWords,
                        child: Padding(
                          padding: AppSpacing.symmetric(
                            horizontal: AppSpacing.s6,
                            vertical: AppSpacing.xs,
                          ),
                          child: Text(
                            context.tr('vocabulary.home.viewAllArrow'),
                            style: designText(
                              12.5,
                              weight: FontWeight.w700,
                              color: AppColors.primary700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (recentDecks.isEmpty)
                  Padding(
                    padding: AppSpacing.fromLTRB(15, 0, 15, 14),
                    child: Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.slate20,
                        borderRadius: AppRadius.mdRadius,
                        border: AppBorders.solid(AppColors.slate115),
                      ),
                      child: Column(
                        children: [
                          Text(
                            context.tr('vocabulary.home.emptyDecksTitle'),
                            style: designText(
                              AppTextSizes.lg,
                              weight: FontWeight.w700,
                              color: AppColors.slate700,
                            ),
                          ),
                          AppSpacing.gapH4,
                          Text(
                            context.tr('vocabulary.home.emptyDecksSubtitle'),
                            textAlign: TextAlign.center,
                            style: designText(
                              AppTextSizes.md,
                              color: AppColors.slate500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: AppSpacing.fromLTRB(15, 0, 15, 14),
                    child: ClipRRect(
                      borderRadius: AppRadius.mdRadius,
                      child: SizedBox(
                        height: 72,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.zero,
                          itemCount: recentDecks.length,
                          separatorBuilder: (_, _) => AppSpacing.gapW10,
                          itemBuilder: (context, idx) {
                            final row = recentDecks[idx];
                            return _HomeRecentDeckCard(
                              deck: VocabularyDeck(row),
                              onTap: () => onDeck(row['id'] as String),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _HomeRecentDeckCard extends StatelessWidget {
  const _HomeRecentDeckCard({
    required this.deck,
    required this.onTap,
  });

  final VocabularyDeck deck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = deck.totalWords;
    final remembered = deck.rememberedWords.clamp(0, total);
    final due = deck.needsReviewWords;
    final ratio = total > 0 ? (remembered / total).clamp(0.0, 1.0) : 0.0;
    final isActive = deck.activeAttemptId != null;

    final (
      Color accentColor,
      Color ringColor,
      Color softBg,
      Color trackBg,
      String statusText,
    ) = isActive
        ? (
            ProgressPalette.petrolInk,
            ProgressPalette.petrol,
            ProgressPalette.petrolBg,
            ProgressPalette.petrolBorder,
            'Đang học',
          )
        : due > 0
        ? (
            ProgressPalette.amberInk,
            ProgressPalette.amberBright,
            ProgressPalette.amberBg,
            ProgressPalette.amberBorder,
            '$due cần ôn',
          )
        : total > 0
        ? (
            ProgressPalette.emerald700,
            ProgressPalette.emerald700,
            ProgressPalette.emerald25,
            ProgressPalette.emerald200,
            'Đã thuộc',
          )
        : (
            ProgressPalette.inkSecondary,
            ProgressPalette.slate200,
            ProgressPalette.slate50,
            ProgressPalette.slate200,
            'Chưa có từ',
          );

    return SizedBox(
      width: 192,
      child: Material(
        color: ProgressPalette.slate25,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdRadius,
          side: AppBorders.side(ProgressPalette.slate100),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('home-vocabulary-deck-${deck.id}'),
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.symmetric(horizontal: 11, vertical: 10),
            child: Row(
              children: [
                if (deck.coverImageUrl case final String cover)
                  LearningMediaImage(
                    imageUrl: cover,
                    width: 40,
                    height: 40,
                    borderRadius: AppRadius.smRadius,
                    fallbackIcon: Icons.style_rounded,
                    cacheWidth: 128,
                  )
                else
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _MiniDeckProgressRingPainter(
                              fraction: ratio,
                              trackColor: trackBg,
                              activeColor: ringColor,
                              fillColor: softBg,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.style_rounded,
                          size: 17,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ),
                AppSpacing.gapW10,
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deck.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designHeading(
                          13.5,
                          color: ProgressPalette.ink,
                          height: 1.2,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      AppSpacing.gapH4,
                      Row(
                        children: [
                          Container(
                            width: 6.5,
                            height: 6.5,
                            decoration: BoxDecoration(
                              color: ringColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          AppSpacing.gapW5,
                          Flexible(
                            child: Text(
                              statusText,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                11.5,
                                weight: FontWeight.w700,
                                color: accentColor,
                                height: 1.15,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          if (total > 0) ...[
                            Text(
                              ' · $remembered/$total',
                              maxLines: 1,
                              softWrap: false,
                              style: designText(
                                11.5,
                                weight: FontWeight.w600,
                                color: ProgressPalette.inkTertiary,
                                height: 1.15,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniDeckProgressRingPainter extends CustomPainter {
  const _MiniDeckProgressRingPainter({
    required this.fraction,
    required this.trackColor,
    required this.activeColor,
    required this.fillColor,
  });

  final double fraction;
  final Color trackColor;
  final Color activeColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 2.6;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    canvas.drawCircle(center, radius, Paint()..color = fillColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor.withValues(alpha: 0.72),
    );

    final double clamped = fraction.clamp(0.0, 1.0);
    if (clamped > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * clamped,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..color = activeColor,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniDeckProgressRingPainter old) =>
      old.fraction != fraction ||
      old.trackColor != trackColor ||
      old.activeColor != activeColor ||
      old.fillColor != fillColor;
}

class VocabularyDeckCard extends StatelessWidget {
  const VocabularyDeckCard({
    super.key,
    required this.deck,
    required this.onTap,
    this.cover,
  });

  final VocabularyDeck deck;
  final VoidCallback onTap;
  final String? cover;

  @override
  Widget build(BuildContext context) => WordCollectionTile(
    key: ValueKey('vocabulary-deck-${deck.id}'),
    name: deck.name,
    total: deck.totalWords,
    remembered: deck.rememberedWords,
    due: deck.needsReviewWords,
    inProgress: deck.activeAttemptId != null,
    cover: cover,
    onTap: onTap,
  );
}

class VocabularyPendingNotice extends StatelessWidget {
  const VocabularyPendingNotice({
    super.key,
    required this.controller,
    this.onResolved,
  });
  final VocabularyController controller;
  final VoidCallback? onResolved;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      children: [
        if (controller.stale)
          Text(context.tr('vocabulary.pending.staleBanner')),
        if (controller.pending != null)
          LearningCard(
            children: [
              Text(
                controller.error ??
                    context.tr('vocabulary.pending.pendingAction'),
              ),
              TextButton(
                onPressed: controller.busy
                    ? null
                    : () async {
                        try {
                          final result = await controller.retryPending();
                          if (!context.mounted || !controller.active) return;
                          onResolved?.call();
                          if (result['attempt'] is Map) {
                            await previewPush(
                              context,
                              VocabularyReviewPage(
                                controller: controller,
                                attemptId:
                                    (result['attempt'] as Map)['id'] as String,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            previewMessage(context, controller.message(e));
                          }
                        }
                      },
                child: Text(context.tr('vocabulary.pending.retryPending')),
              ),
              if (controller.conflict)
                TextButton(
                  onPressed: controller.busy
                      ? null
                      : () async {
                          await controller.resolveConflict();
                          onResolved?.call();
                        },
                  child: Text(context.tr('vocabulary.pending.discardAndReload')),
                ),
            ],
          ),
      ],
    ),
  );
}
