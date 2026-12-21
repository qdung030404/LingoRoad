part of 'srs_review_page.dart';

extension _SrsReviewCards on _SrsReviewPageState {
  Widget _ratingTransition(Widget child) => AnimatedBuilder(
    animation: ratingMotion,
    child: child,
    builder: (context, child) {
      final progress = Curves.easeInOutCubic.transform(ratingMotion.value);
      return Opacity(
        key: const Key('ratingCardFade'),
        opacity: 1 - progress,
        child: Transform.translate(
          offset: Offset((enteringCard ? 1 : -1) * progress * 48, 0),
          child: child,
        ),
      );
    },
  );

  Widget _swipeFeedback(double width) {
    final skipWord = dragOffset < 0;
    final color = skipWord ? AppColors.error150 : AppColors.emeraldGreen600;
    final progress = (dragOffset.abs() / (width * .25)).clamp(0.0, 1.0);
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Opacity(
            key: const Key('flashcardSwipeFeedback'),
            opacity: progress,
            child: Container(
              padding: AppSpacing.all20,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                border: AppBorders.solid(color, width: 2),
                borderRadius: AppRadius.cardRadius,
              ),
              alignment: skipWord ? Alignment.topRight : Alignment.topLeft,
              child: Container(
                padding: AppSpacing.tileCompactPadding,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: .95),
                  border: AppBorders.solid(color, width: 2),
                  borderRadius: AppRadius.tagRadius,
                ),
                child: Text(
                  skipWord
                      ? context.tr('learning.srs.swipeSkip')
                      : context.tr('learning.srs.swipeLater'),
                  key: const Key('flashcardSwipeLabel'),
                  style: designText(18, weight: FontWeight.w600, color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreviewWord? get fixture => sampleWordDecks
      .expand((d) => d.words)
      .where((w) => w.id == word.id)
      .firstOrNull;
  String get phonetic {
    // Only recover known fixture metadata for older saved decks, not custom words.
    final part = word.partOfSpeech.isNotEmpty
        ? word.partOfSpeech
        : fixture?.partOfSpeech ?? '';
    return [word.phonetic, part].where((s) => s.isNotEmpty).join(' · ');
  }

  String get translation => word.translation.isNotEmpty
      ? word.translation
      : fixture?.example == word.example
      ? fixture?.translation ?? ''
      : '';

  Widget _frontCard() => Container(
    height: 400,
    padding: AppSpacing.allMd,
    decoration: BoxDecoration(
      color: AppColors.grey5,
      border: AppBorders.subtle,
      borderRadius: AppRadius.cardRadius,
      boxShadow: AppShadows.level1,
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          word.word,
          textAlign: TextAlign.center,
          style: designHeading(36, height: 1),
        ),
        if (phonetic.isNotEmpty) ...[
          AppSpacing.gapH8,
          Text(
            phonetic,
            textAlign: TextAlign.center,
            style: designText(
              18,
              weight: FontWeight.w500,
              color: AppColors.grey800,
            ),
          ),
        ],
        AppSpacing.gapH16,
        _audio(context),
      ],
    ),
  );

  Widget _meaningCard(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 400),
    child: Center(
      child: FigmaCard(
        padding: AppSpacing.allMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (word.word.toLowerCase() == 'mother') ...[
              ClipRRect(
                borderRadius: AppRadius.tagRadius,
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, bounds) => OverflowBox(
                      alignment: Alignment.topCenter,
                      maxHeight: 329,
                      child: FigmaAsset(
                        'vocabulary-word/imgImage59',
                        width: bounds.maxWidth,
                        height: 329,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              AppSpacing.gapH16,
            ],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(word.word, style: designHeading(36, height: 1)),
                      if (phonetic.isNotEmpty) ...[
                        AppSpacing.gapH8,
                        Text(
                          phonetic,
                          style: designText(
                            18,
                            weight: FontWeight.w500,
                            color: AppColors.grey800,
                          ),
                        ),
                      ],
                      AppSpacing.gapH8,
                      Text(
                        context.tr(
                          'learning.srs.definitionLabel',
                          args: {'meaning': word.meaning},
                        ),
                        style: designText(18, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapW8,
                _audio(context),
              ],
            ),
            if (word.example.isNotEmpty) ...[
              const Padding(
                padding: AppSpacing.vertical16,
                child: Divider(height: 1, color: AppColors.grey100),
              ),
              _example(),
              if (translation.isNotEmpty) ...[
                AppSpacing.gapH8,
                Text(
                  translation,
                  style: designText(
                    18,
                    weight: FontWeight.w500,
                    color: AppColors.grey800,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    ),
  );

  Widget _example() {
    final offset = word.example.toLowerCase().indexOf(word.word.toLowerCase());
    return Text.rich(
      TextSpan(
        style: designText(18, weight: FontWeight.w500),
        children: offset < 0
            ? [TextSpan(text: word.example)]
            : [
                TextSpan(
                  text: word.example.substring(0, offset + word.word.length),
                  style: AppTextStyles.custom(
                    color: AppColors.primary500,
                    decoration: TextDecoration.underline,
                  ),
                ),
                TextSpan(
                  text: word.example.substring(offset + word.word.length),
                ),
              ],
      ),
    );
  }

  Widget _audio(BuildContext context) {
    final key = word.word.toLowerCase();
    if (const [
      'mother',
      'father',
      'sister',
      'brother',
      'parents',
      'grandmother',
      'grandfather',
      'daughter',
      'son',
      'family',
    ].contains(key)) {
      return SampleAudio(
        key: ValueKey('review-audio-${word.id}-$stage'),
        asset: key,
        label: context.tr(
          'learning.srs.listenWord',
          args: {'word': word.word},
        ),
        dark: true,
      );
    }
    return IconButton(
      tooltip: context.tr(
        'learning.srs.listenWord',
        args: {'word': word.word},
      ),
      onPressed: () => previewMessage(
        context,
        context.tr('learning.srs.noSampleAudioForWord'),
      ),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.grey900,
        fixedSize: const Size(48, 48),
      ),
      icon: const FigmaAsset(
        'vocabulary-word/imgVuesaxLinearVolumeHigh',
        size: 20,
      ),
    );
  }

  Widget _difficultyChoices(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      for (final item in [
        (
          context.tr('learning.srs.difficultyEasy'),
          'remember',
          AppColors.emeraldForest,
          AppColors.success0,
          AppColors.emeraldMint280,
        ),
        (
          context.tr('learning.srs.difficultyMedium'),
          'hard',
          AppColors.amber600,
          AppColors.warning0,
          AppColors.amber130,
        ),
        (
          context.tr('learning.srs.difficultyHard'),
          'forgot',
          AppColors.error350,
          AppColors.error15,
          AppColors.error35,
        ),
      ])
        Semantics(
          selected: selectedRating == item.$2,
          child: OutlinedButton(
            key: Key('srs-${item.$2}'),
            onPressed: busy ? null : () => rateAndAdvance(item.$2, quick: true),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: AppSpacing.horizontal20,
              backgroundColor: selectedRating == item.$2 ? item.$3 : item.$4,
              disabledBackgroundColor: selectedRating == item.$2
                  ? item.$3
                  : item.$4,
              foregroundColor: item.$3,
              disabledForegroundColor: selectedRating == item.$2
                  ? AppColors.white
                  : item.$3,
              side: AppBorders.side(selectedRating == item.$2 ? item.$3 : item.$5, width: selectedRating == item.$2 ? 2 : 1),
            ),
            child: Text(
              item.$1,
              style: designText(
                14,
                weight: selectedRating == item.$2
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: selectedRating == item.$2 ? AppColors.white : item.$3,
              ),
            ),
          ),
        ),
    ],
  );

  Widget _recall(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FigmaCard(
        padding: AppSpacing.allMd,
        child: Row(
          children: [
            _audio(context),
            AppSpacing.gapW16,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (phonetic.isNotEmpty)
                    Text(
                      phonetic,
                      style: designText(
                        18,
                        weight: FontWeight.w500,
                        color: AppColors.grey800,
                      ),
                    ),
                  AppSpacing.gapH8,
                  Text(
                    context.tr(
                      'learning.srs.definitionLabel',
                      args: {'meaning': word.meaning},
                    ),
                    style: designText(18, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      AppSpacing.gapH32,
      Text(context.tr('learning.srs.rewriteWord'), style: designHeading(18)),
      AppSpacing.gapH24,
      TextField(
        key: const Key('wordRecallAnswer'),
        controller: answer,
        enabled: !busy,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        minLines: 4,
        maxLines: 4,
        style: designText(14),
        onChanged: (_) => updateState(() {
          checked = false;
          inputError = null;
        }),
        onSubmitted: (_) => next(),
        decoration: InputDecoration(
          hintText: context.tr('learning.srs.yourAnswerHint'),
          hintStyle: designText(14, color: AppColors.grey800),
          errorText: inputError,
          filled: true,
          fillColor: AppColors.grey50,
          contentPadding: AppSpacing.all12,
          enabledBorder: const OutlineInputBorder(
            borderRadius: AppRadius.tagRadius,
            borderSide: AppBorders.primarySide,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppRadius.tagRadius,
            borderSide: AppBorders.primarySide,
          ),
        ),
      ),
      if (checked) ...[
        AppSpacing.gapH16,
        Semantics(
          liveRegion: true,
          child: Text(
            correct
                ? context.tr('learning.srs.correctTitle')
                : context.tr(
                    'learning.srs.incorrectWithAnswer',
                    args: {'word': word.word},
                  ),
            style: designText(
              16,
              weight: FontWeight.w500,
              color: correct ? AppColors.primary600 : AppColors.error350,
            ),
          ),
        ),
      ],
    ],
  );

  Widget _toolbar(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 48,
        height: 48,
        child: OutlinedButton(
          key: const Key('wordPracticeBack'),
          onPressed: busy || (index == 0 && stage == 0) ? null : previous,
          style: OutlinedButton.styleFrom(
            padding: AppSpacing.zero,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.tagRadius,
            ),
            backgroundColor: AppColors.white,
          ),
          child: const FigmaAsset('intro/imgVuesaxLinearArrowLeft', size: 20),
        ),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: _action(
          context.tr('learning.srs.skipWordButton'),
          skip,
          secondary: true,
          key: const Key('skipPracticeWord'),
        ),
      ),
      AppSpacing.gapW8,
      Expanded(
        child: _action(
          context.tr('learning.srs.next'),
          next,
          key: const Key('wordPracticeNext'),
        ),
      ),
    ],
  );

  Widget _action(
    String text,
    VoidCallback onTap, {
    bool secondary = false,
    Key? key,
  }) => SizedBox(
    height: 48,
    child: FilledButton(
      key: key,
      onPressed: busy ? null : onTap,
      style: FilledButton.styleFrom(
        backgroundColor: secondary ? AppColors.white : AppColors.grey900,
        foregroundColor: secondary ? AppColors.grey900 : AppColors.white,
        padding: AppSpacing.horizontalSm,
        side: secondary ? AppBorders.outlineSide : null,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.tagRadius),
      ),
      child: Text(
        text,
        style: designText(
          18,
          weight: FontWeight.w500,
          color: secondary ? AppColors.grey900 : AppColors.white,
        ),
      ),
    ),
  );

  Widget _completion(BuildContext context) => ListView(
    padding: AppSpacing.allMd,
    children: [
      FigmaCard(
        key: const Key('wordReviewCompletion'),
        child: Column(
          children: [
            Text(
              deck.words.isEmpty
                  ? context.tr('learning.srs.emptyDeckTitle')
                  : context.tr('learning.srs.allReviewedTitle'),
              textAlign: TextAlign.center,
              style: designHeading(28, height: 1),
            ),
            AppSpacing.gapH12,
            Text(
              deck.words.isEmpty
                  ? context.tr('learning.srs.emptyDeckSubtitle')
                  : context.tr('learning.srs.allReviewedSubtitle'),
              textAlign: TextAlign.center,
              style: designText(
                18,
                weight: FontWeight.w500,
                color: AppColors.grey800,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _completionActions(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ResultHomeButton(enabled: !busy),
      AppSpacing.gapH8,
      CustomAppButton(
        key: const Key('replayWordDeck'),
        isSecondary: true,
        text: context.tr('learning.srs.replayDeck'),
        onPressed: busy || deck.words.isEmpty ? null : replay,
      ),
      AppSpacing.gapH16,
      CustomAppButton(
        key: const Key('returnToMyWords'),
        text: context.tr('learning.srs.returnToWords'),
        isSecondary: true,
        onPressed: busy ? null : returnToWords,
      ),
    ],
  );
}

