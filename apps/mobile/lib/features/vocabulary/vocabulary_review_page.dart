import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:mobile/core/l10n/app_localizations.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_spacing.dart';
import 'package:mobile/core/theme/app_typography.dart';
import 'package:mobile/shared/app_button.dart';
import 'package:mobile/shared/contextual_lookup_text.dart';
import 'package:mobile/shared/figma_widgets.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/learning/learning_pages.dart' show LearningError;
import 'vocabulary_controller.dart';
import 'vocabulary_models.dart';
import 'vocabulary_review_controller.dart';
import 'vocabulary_tts_helper.dart';
import 'widgets/vocabulary_flashcard_deck.dart';
import 'widgets/vocabulary_review_bottom_bar.dart';
import 'widgets/vocabulary_review_sheet.dart';
import 'widgets/vocabulary_srs_rating_bar.dart';
import '../learning/learning_home_navigation.dart';

class VocabularyReviewPage extends StatefulWidget {
  const VocabularyReviewPage({
    super.key,
    required this.controller,
    required this.attemptId,
    this.initialAttempt,
    this.onReturnToVocabulary,
  });

  final VocabularyController controller;
  final String attemptId;
  final VocabularyReviewAttempt? initialAttempt;
  final VoidCallback? onReturnToVocabulary;

  @override
  State<VocabularyReviewPage> createState() => _VocabularyReviewPageState();
}

class _VocabularyReviewPageState extends State<VocabularyReviewPage>
    with WidgetsBindingObserver {
  late final review = VocabularyReviewController(owner: widget.controller);
  final CardSwiperController _swiperController = CardSwiperController();
  final GlobalKey<VocabularyFlashcardDeckState> _deckKey =
      GlobalKey<VocabularyFlashcardDeckState>();
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();
  Timer? _flipDebounceTimer;

  bool _isFront = true;
  bool _isPlayingAudio = false;
  bool _isFlipping = false;
  bool submitting = false;
  bool leaving = false;
  String? lastItem;
  String? _playingWordId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    review.addListener(changed);
    review.load(widget.attemptId, initialAttempt: widget.initialAttempt);
  }

  void changed() {
    if (!mounted) return;
    if (lastItem != review.attempt?.current?.id) {
      lastItem = review.attempt?.current?.id;
      _isFront = true;
      _playingWordId = null;
      if (_isPlayingAudio) {
        unawaited(_tts.stop());
        _isPlayingAudio = false;
      }
    }
    setState(() {});
    final attempt = review.attempt;
    if (attempt != null &&
        !attempt.finished &&
        attempt.queue.isEmpty &&
        !review.busy &&
        !review.isSyncing &&
        !review.hasUncommittedBatch &&
        !review.hasPendingSingleCommand &&
        !review.conflict &&
        review.error == null &&
        !submitting) {
      submitting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) {
          await review.submit();
          if (mounted) setState(() => submitting = false);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _playingWordId = null;
      if (_isPlayingAudio) {
        unawaited(_tts.stop());
        _isPlayingAudio = false;
      }
      unawaited(checkpoint());
    } else if (review.attempt != null && !review.busy && !review.isSyncing) {
      review.load(widget.attemptId);
    }
  }

  Future<void> checkpoint() async {
    try {
      await review.checkpoint();
    } catch (e) {
      if (mounted) previewMessage(context, widget.controller.message(e));
    }
  }

  Future<void> exit({bool toVocabulary = false, bool toHome = false}) async {
    if (leaving || review.busy) return;
    leaving = true;
    var saved = true;
    try {
      saved = await review.checkpoint();
    } catch (_) {
      saved = false;
    }
    if (!mounted) return;
    if (!saved) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.tr('vocabulary.review.unsyncedTitle')),
          content: Text(context.tr('vocabulary.review.unsyncedContent')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('vocabulary.review.stay')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('vocabulary.review.leave')),
            ),
          ],
        ),
      );
      if (leave != true) {
        leaving = false;
        return;
      }
    }
    if (!mounted) return;
    if (toHome) {
      LearningHomeNavigation.go(context);
      return;
    }
    if (toVocabulary && widget.onReturnToVocabulary != null) {
      widget.onReturnToVocabulary!();
      return;
    }
    Navigator.pop(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flipDebounceTimer?.cancel();
    review.removeListener(changed);
    review.dispose();
    _swiperController.dispose();
    _tts.dispose();
    super.dispose();
  }

  bool get disabled =>
      review.busy ||
      review.hasPendingSingleCommand ||
      review.conflict ||
      review.loading;

  Future<bool> action(Future<bool> Function() callback) async {
    FocusScope.of(context).unfocus();
    try {
      return await callback();
    } catch (e) {
      if (mounted) previewMessage(context, widget.controller.message(e));
      return false;
    }
  }

  Future<bool> _handleSwipedDirection(CardSwiperDirection direction) async {
    if (direction == CardSwiperDirection.left) {
      return await action(() => review.rate('EASY'));
    } else if (direction == CardSwiperDirection.right) {
      return await action(() => review.rate('HARD'));
    } else {
      return await action(() => review.rate('MEDIUM'));
    }
  }

  Future<void> _onPrimaryAction() async {
    if (disabled || review.attempt?.current == null || _isFlipping) return;
    if (_isFront) {
      _isFlipping = true;
      _deckKey.currentState?.toggleCurrentCard();
      setState(() => _isFront = false);
      _flipDebounceTimer?.cancel();
      _flipDebounceTimer = Timer(const Duration(milliseconds: 350), () {
        if (mounted) _isFlipping = false;
      });
    } else {
      // Khi đã ở mặt sau, bấm Tiếp theo mặc định giữ mức Trung bình (MEDIUM) theo chuẩn FSRS.
      // Vuốt lên (CardSwiperDirection.top) kích hoạt rate('MEDIUM')
      _swiperController.swipe(CardSwiperDirection.top);
    }
  }

  Future<void> _playCurrentWordAudio() async {
    final current = review.attempt?.current;
    if (current == null || _isPlayingAudio) return;
    final word = current.word.english;
    final wordId = current.word.id;
    _playingWordId = wordId;

    setState(() => _isPlayingAudio = true);
    try {
      final spoken = await _tts.speak(word);
      if (mounted && _playingWordId == wordId) {
        setState(() => _isPlayingAudio = false);
        if (!spoken) {
          previewMessage(context, VocabularyTtsHelper.unavailableMessage);
        }
      }
    } catch (e) {
      if (mounted && _playingWordId == wordId) {
        setState(() => _isPlayingAudio = false);
        previewMessage(
          context,
          context.tr(
            'vocabulary.tts.playError',
            args: <String, Object?>{'error': widget.controller.message(e)},
          ),
        );
      }
    }
  }

  Future<void> abandon() async {
    if (disabled) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('vocabulary.review.abandonTitle')),
        content: Text(context.tr('vocabulary.review.abandonContent')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('vocabulary.review.continueReview')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('vocabulary.review.finish')),
          ),
        ],
      ),
    );
    if (confirmed == true) await action(review.abandon);
  }

  @override
  Widget build(BuildContext context) {
    final attempt = review.attempt;
    return LookupScope(
      enabled: true,
      defaultSource: 'general',
      vocabulary: widget.controller,
      child: PopScope(
        canPop: leaving,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) exit();
        },
        child: FigmaPage(
        title: attempt?.deckName ?? context.tr('vocabulary.review.title'),
        leading: IconButton(
          key: const Key('vocabularySaveExit'),
          tooltip: context.tr('vocabulary.review.saveAndExitTooltip'),
          onPressed: review.busy ? null : exit,
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        trailing: attempt == null || attempt.finished
            ? null
            : PopupMenuButton<String>(
                enabled: !disabled,
                tooltip: context.tr('vocabulary.review.optionsTooltip'),
                onSelected: (val) {
                  if (val == 'skip') {
                    action(review.skip);
                  } else if (val == 'abandon') {
                    abandon();
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'skip',
                    child: Text(ctx.tr('vocabulary.review.skipWord')),
                  ),
                  PopupMenuItem(
                    value: 'abandon',
                    child: Text(ctx.tr('vocabulary.review.abandonSession')),
                  ),
                ],
              ),
        bottom: attempt == null
            ? null
            : attempt.finished
                ? completionActions()
                : VocabularyReviewBottomBar(
                    isFront: _isFront,
                    isPlayingAudio: _isPlayingAudio,
                    disabled: disabled || attempt.current == null,
                    onOpenDetails: () => showVocabularyReviewDetailsSheet(
                      context,
                      attempt,
                    ),
                    onPrimaryAction: _onPrimaryAction,
                    onPlayAudio: _playCurrentWordAudio,
                  ),
        child: attempt == null
            ? ListView(
                padding: AppSpacing.allMd,
                children: [
                  if (review.loading)
                    const Center(child: CircularProgressIndicator()),
                  if (review.error != null)
                    LearningError(
                      review.error!,
                      retry: () => review.load(widget.attemptId),
                    ),
                ],
              )
            : ListView(
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.horizontal(context),
                  vertical: AppSpacing.sm,
                ),
                children: [
                  if (review.error != null)
                    LearningError(
                      review.error!,
                      retry: () => review.unsynced
                          ? review.retryPending()
                          : review.load(widget.attemptId),
                    ),
                  if (review.conflict)
                    TextButton(
                      key: const Key('vocabularyResolveConflict'),
                      onPressed: review.busy ? null : review.resolveConflict,
                      child: Text(
                        context.tr('vocabulary.review.keepDraftReload'),
                      ),
                    ),
                  if (review.recoveredDraft != null &&
                      review.recoveredDraft!.isNotEmpty)
                    SelectableText(
                      context.tr(
                        'vocabulary.review.recoveredDraft',
                        args: <String, Object?>{
                          'draft': review.recoveredDraft,
                        },
                      ),
                    ),
                  if (review.busy) const LinearProgressIndicator(),

                  if (attempt.finished)
                    completion()
                  else if (attempt.current == null) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    if (review.error != null) ...[
                      Center(
                        child: Text(
                          context.tr('vocabulary.review.summarySyncFailed'),
                        ),
                      ),
                      AppSpacing.gapSm,
                      Center(
                        child: TextButton(
                          key: const Key('vocabularyRetryFinalSubmit'),
                          onPressed: () => action(review.submit),
                          child: Text(
                            context.tr('vocabulary.review.saveSummary'),
                          ),
                        ),
                      ),
                    ] else ...[
                      const Center(child: CircularProgressIndicator()),
                      AppSpacing.gapMd,
                      Center(
                        child: Text(
                          context.tr('vocabulary.review.savingSummary'),
                        ),
                      ),
                    ],
                  ] else ...[
                    // Tiến trình ôn tập
                    Padding(
                      padding: AppSpacing.symmetric(vertical: AppSpacing.xs),
                      child: Text(
                        context.tr(
                          'vocabulary.review.progressCount',
                          args: <String, Object?>{
                            'reviewed': attempt.count('reviewedCount'),
                            'total': attempt.count('totalCount'),
                          },
                        ),
                        style: designText(
                          AppTextSizes.base,
                          color: AppColors.grey600,
                        ),
                      ),
                    ),
                    AppSpacing.gapSm,

                    // Khung Flashcard với flutter_card_swiper + flip_card
                    VocabularyFlashcardDeck(
                      key: _deckKey,
                      attempt: attempt,
                      swiperController: _swiperController,
                      disabled: disabled,
                      onSwipedDirection: _handleSwipedDirection,
                      onFlipStateChanged: (isFront) {
                        setState(() => _isFront = isFront);
                      },
                    ),

                    AppSpacing.gapMd,

                    // 3 Nút Đánh giá SRS (Dễ / Trung bình / Khó)
                    VocabularySrsRatingBar(
                      enabled: !disabled,
                      selectedRating: review.selectedRating,
                      onRateEasy: () =>
                          _swiperController.swipe(CardSwiperDirection.left),
                      onRateMedium: () =>
                          _swiperController.swipe(CardSwiperDirection.top),
                      onRateHard: () =>
                          _swiperController.swipe(CardSwiperDirection.right),
                    ),

                    AppSpacing.gapMd,
                  ],
                ],
              ),
        ),
      ),
    );
  }

  Widget completion() {
    final attempt = review.attempt!;
    return LearningCard(
      key: const Key('vocabularyReviewComplete'),
      children: [
        learningHeading(
          attempt.status == 'ABANDONED'
              ? context.tr('vocabulary.review.stoppedTitle')
              : context.tr('vocabulary.review.completedTitle'),
          size: 28,
        ),
        Text(
          context.tr(
            'vocabulary.history.reviewedSkipped',
            args: <String, Object?>{
              'reviewed': attempt.count('reviewedCount'),
              'skipped': attempt.count('skippedCount'),
            },
          ),
          style: designText(18),
        ),
        Text(context.tr('vocabulary.review.srsSavedNote')),
        TextButton(
          onPressed: () => showVocabularyReviewDetailsSheet(context, attempt),
          child: Text(context.tr('vocabulary.review.viewWordDetails')),
        ),
      ],
    );
  }

  Widget completionActions() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ResultHomeButton(enabled: !disabled, onPressed: () => exit(toHome: true)),
          AppSpacing.gapH8,
          CustomAppButton(
            key: const Key('vocabularyReplay'),
            isSecondary: true,
            text: context.tr('vocabulary.review.reviewAgain'),
            onPressed: widget.controller.busy
                ? null
                : () async {
                    try {
                      final next = await widget.controller.startReview(
                        review.attempt!.deckId,
                        scope: 'ALL',
                      );
                      if (!mounted || !widget.controller.active) return;
                      if (next == null) {
                        previewMessage(
                          context,
                          context.tr('vocabulary.review.noWordsLeft'),
                        );
                        return;
                      }
                      await Navigator.of(context).pushReplacement<void, void>(
                        MaterialPageRoute(
                          builder: (_) => VocabularyReviewPage(
                            controller: widget.controller,
                            attemptId: next.id,
                            onReturnToVocabulary: widget.onReturnToVocabulary,
                          ),
                        ),
                      );
                    } catch (e) {
                      if (mounted) {
                        previewMessage(context, widget.controller.message(e));
                      }
                    }
                  },
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const Key('vocabularyReturnHome'),
            text: context.tr('vocabulary.review.returnToVocabulary'),
            isSecondary: true,
            onPressed: disabled ? null : () => exit(toVocabulary: true),
          ),
        ],
      );
}
