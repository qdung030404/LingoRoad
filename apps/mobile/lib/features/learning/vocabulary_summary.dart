import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import 'progress_charts_widgets.dart';
import 'word_library.dart';

class VocabularySummary extends StatelessWidget {
  const VocabularySummary({
    super.key,
    this.library,
    this.totalWords,
    this.rememberedWords,
    this.reviewedWords,
    this.learningWords,
    this.dueWords,
    this.realData = false,
    required this.onReview,
    required this.onWords,
    this.decks,
  });

  final WordLibrary? library;
  final int? totalWords, rememberedWords, reviewedWords, learningWords, dueWords;
  final bool realData;
  final VoidCallback onReview, onWords;
  final Widget? decks;

  @override
  Widget build(BuildContext context) {
    final int rawTotal = totalWords ?? library?.totalWords ?? 0;
    final int rawRemembered = rememberedWords ?? library?.rememberedWords ?? 0;
    final int total = math.max(rawTotal, rawRemembered);
    final int mastered = rawRemembered.clamp(0, total);
    final int reviewed = (reviewedWords ?? 0).clamp(0, total);
    final int rawLearning = learningWords ?? math.max(0, reviewed - mastered);
    final int learning = rawLearning.clamp(0, math.max(0, total - mastered));
    final int due = (dueWords ?? (total - mastered - learning)).clamp(
      0,
      math.max(0, total - mastered - learning),
    );
    return ProgressVocabSrsCard(
      cardKey: const Key('homeVocabularySummary'),
      title: context.tr('learning.vocab.myWords'),
      onHeaderTap: onWords,
      legendKeyPrefix: 'homeVocabDonut_',
      totalCountKey: const Key('homeTotalWords'),
      masteredCountKey: const Key('homeRememberedWords'),
      dueCountKey: const Key('homeDueWords'),
      actionButtonKey: const Key('homeReviewWords'),
      zeroDueActionLabel: context.tr('learning.vocab.reviewAgainAction'),
      emptyActionLabel: context.tr('learning.vocab.reviewAction'),
      disableActionWhenEmpty: true,
      actionInHeader: true,
      data: ProgressVocabSrs(
        totalWords: total,
        mastered: mastered,
        learning: learning,
        due: due,
        reviewedWords: reviewed,
      ),
      onReviewVocabulary: onReview,
      bottomSection: decks,
    );
  }
}
