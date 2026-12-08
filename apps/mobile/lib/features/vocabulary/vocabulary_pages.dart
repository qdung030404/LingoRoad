import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_detail_header.dart';
import '../../shared/learning_media_image.dart';
import '../dictionary/dictionary_download_dialog.dart';
import '../dictionary/dictionary_floating_bubble.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../dictionary/offline_dictionary_models.dart';
import '../learning/learning_widgets.dart';
import '../learning/learning_pages.dart' show LearningError;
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
      return const FigmaPage(
        title: 'Ôn từ vựng',
        child: Center(child: CircularProgressIndicator()),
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
      previewMessage(context, 'Bộ từ chưa có từ để ôn.');
      if (controller.stale) await controller.refresh();
      return;
    }
    final all = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Không còn từ cần ôn'),
        content: const Text('Bạn có thể ôn lại tất cả từ trong bộ này.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Đóng'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ôn tất cả'),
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
            learningHeading('Từ của tôi', size: 24),
            if (controller.loading)
              const Center(child: CircularProgressIndicator()),
            if (controller.error != null)
              LearningError(controller.error!, retry: controller.refresh),
          ],
        );
      }
      final totals = vocabularyJson(data['totals']);
      return Column(
        children: [
          if (controller.stale)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Dữ liệu đã lưu · chưa đồng bộ'),
            ),
          if (controller.error != null)
            LearningError(controller.error!, retry: controller.refresh),
          VocabularySummary(
            totalWords: (totals['totalWords'] as num).toInt(),
            rememberedWords: (totals['rememberedWords'] as num).toInt(),
            realData: true,
            onWords: onWords,
            onReview: () => review(context),
            decks: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Bộ từ gần đây',
                          style: designHeading(18),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onWords,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text(
                            'Xem tất cả →',
                            style: designText(
                              14.5,
                              weight: FontWeight.w700,
                              color: const Color(0xFF1E713B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (vocabularyItems(data['decks']).isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Chưa có bộ từ nào',
                            style: designText(
                              15,
                              weight: FontWeight.w700,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Bấm Xem tất cả để tạo bộ từ đầu tiên của bạn.',
                            textAlign: TextAlign.center,
                            style: designText(
                              13.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final (idx, row)
                      in vocabularyItems(data['decks']).take(3).indexed) ...[
                    if (idx > 0) const SizedBox(height: 10),
                    _CompactHomeVocabularyDeckRow(
                      deck: VocabularyDeck(row),
                      onTap: () => onDeck(row['id'] as String),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _CompactHomeVocabularyDeckRow extends StatelessWidget {
  const _CompactHomeVocabularyDeckRow({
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

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE6ECF2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('home-vocabulary-deck-${deck.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              if (deck.coverImageUrl case final String cover)
                LearningMediaImage(
                  imageUrl: cover,
                  width: 44,
                  height: 44,
                  borderRadius: BorderRadius.circular(13),
                  fallbackIcon: Icons.style_rounded,
                  cacheWidth: 144,
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF8F2),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.style_rounded,
                    size: 22,
                    color: Color(0xFF1E713B),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            deck.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(16.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECF9F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Đang học',
                              style: designText(
                                12,
                                weight: FontWeight.w700,
                                color: const Color(0xFF1E713B),
                              ),
                            ),
                          )
                        else if (due > 0)
                          Text(
                            '$due cần ôn',
                            style: designText(
                              13,
                              weight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          )
                        else if (total > 0)
                          Text(
                            'Đã thuộc ✓',
                            style: designText(
                              13,
                              weight: FontWeight.w700,
                              color: const Color(0xFF1E713B),
                            ),
                          )
                        else
                          Text(
                            '0 từ',
                            style: designText(
                              13,
                              weight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6.5,
                              backgroundColor: const Color(0xFFEAEFF5),
                              color: const Color(0xFF48A860),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$remembered/$total từ',
                          style: designText(
                            13,
                            weight: FontWeight.w500,
                            color: const Color(0xFF657482),
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
          const Text('Đang xem dữ liệu đã lưu · chưa đồng bộ'),
        if (controller.pending != null)
          LearningCard(
            children: [
              Text(controller.error ?? 'Có thao tác đang chờ xác nhận.'),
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
                child: const Text('Thử lại thao tác đang chờ'),
              ),
              if (controller.conflict)
                TextButton(
                  onPressed: controller.busy
                      ? null
                      : () async {
                          await controller.resolveConflict();
                          onResolved?.call();
                        },
                  child: const Text('Bỏ thao tác cũ và tải dữ liệu mới'),
                ),
            ],
          ),
      ],
    ),
  );
}
