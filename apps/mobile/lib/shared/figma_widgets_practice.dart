part of 'figma_widgets.dart';

class KeyVocabularySection extends StatelessWidget {
  const KeyVocabularySection({
    super.key,
    required this.items,
    this.header,
    this.compact = false,
    this.savedWordKeysListenable,
    this.savingWordKeysListenable,
    this.onSaveWord,
    this.expandableListController,
  });

  final List<Map<String, dynamic>> items;
  final Widget? header;
  final bool compact;
  final ValueListenable<Set<String>>? savedWordKeysListenable;
  final ValueListenable<Set<String>>? savingWordKeysListenable;
  final Future<void> Function(Map<String, dynamic> word)? onSaveWord;
  final ScrollController? expandableListController;

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      ?savedWordKeysListenable,
      ?savingWordKeysListenable,
    ];
    if (listenables.isEmpty) return _buildList(context);
    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) => _buildList(context),
    );
  }

  Widget _buildList(BuildContext context) {
    final savedKeys = savedWordKeysListenable?.value ?? const <String>{};
    final savingKeys = savingWordKeysListenable?.value ?? const <String>{};
    final spacing = compact ? 8.0 : 10.0;
    final controller = expandableListController;
    final title = header;
    if (controller != null && title != null) {
      return FigmaCard(
        padding: AppSpacing.zero,
        child: Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            title: title,
            tilePadding: AppSpacing.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.s6,
            ),
            childrenPadding: AppSpacing.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            shape: const Border(),
            collapsedShape: const Border(),
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 288),
                child: Scrollbar(
                  controller: controller,
                  thumbVisibility: true,
                  interactive: true,
                  child: ListView.separated(
                    key: const ValueKey('suggestedVocabularyList'),
                    controller: controller,
                    primary: false,
                    shrinkWrap: true,
                    physics: const ClampingScrollPhysics(),
                    padding: AppSpacing.only(right: AppSpacing.s12),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => AppSpacing.gapH(spacing),
                    itemBuilder: (context, index) => _buildWordTile(
                      context,
                      items[index],
                      savedKeys,
                      savingKeys,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return FigmaCard(
      padding: header != null
          ? AppSpacing.fromLTRB(
              AppSpacing.md,
              compact ? AppSpacing.s14 : AppSpacing.md,
              AppSpacing.md,
              compact ? AppSpacing.s14 : AppSpacing.md,
            )
          : AppSpacing.allMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null) ...[
            header!,
            compact ? AppSpacing.gapH12 : AppSpacing.gapH14,
          ],
          for (final (index, item) in items.indexed) ...[
            if (index > 0) AppSpacing.gapH(spacing),
            _buildWordTile(context, item, savedKeys, savingKeys),
          ],
        ],
      ),
    );
  }

  Widget _buildWordTile(
    BuildContext context,
    Map<String, dynamic> item,
    Set<String> savedKeys,
    Set<String> savingKeys,
  ) {
    final id = item['id']?.toString() ?? '';
    final word = (item['word'] as String? ?? '').trim();
    final phonetic = (item['phonetic'] as String? ?? '').trim();
    final meaning = (item['meaning'] as String? ?? '').trim();
    final example = (item['example'] as String? ?? '').trim();
    final saveKey = readingWordSaveKey(word, meaning);
    final saved = savedKeys.contains(saveKey);
    final saving = savingKeys.contains(saveKey);

    return PracticeVocabularyCard(
      word: word,
      phonetic: phonetic,
      meaning: meaning,
      example: example,
      imageUrl: item['imageUrl'] as String?,
      compact: compact,
      highlighted: saved,
      trailing: onSaveWord == null
          ? null
          : _buildSaveWordButton(
              context,
              id: id,
              word: word,
              saved: saved,
              saving: saving,
              item: item,
            ),
    );
  }

  Widget _buildSaveWordButton(
    BuildContext context, {
    required String id,
    required String word,
    required bool saved,
    required bool saving,
    required Map<String, dynamic> item,
  }) {
    final key = ValueKey('reading-save-word-${id.isNotEmpty ? id : word}');
    const buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.pill);
    const buttonPadding = AppSpacing.pillPadding;
    if (saved) {
      return OutlinedButton.icon(
        key: key,
        onPressed: null,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.emeraldForest,
          disabledForegroundColor: AppColors.emeraldForest,
          side: AppBorders.primaryLightSide,
          backgroundColor: AppColors.primary25,
          padding: buttonPadding,
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: buttonShape,
        ),
        icon: const Icon(Icons.check_rounded, size: 15),
        label: Text(
          context.tr(L10nKeys.commonActionsSaved),
          style: designText(
            AppTextSizes.sm,
            weight: FontWeight.w600,
            color: AppColors.emeraldForest,
          ),
        ),
      );
    }
    return OutlinedButton.icon(
      key: key,
      onPressed: saving ? null : () => onSaveWord!(item),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary700,
        side: AppBorders.primaryLightSide,
        backgroundColor: AppColors.grey0,
        padding: buttonPadding,
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: buttonShape,
      ),
      icon: saving
          ? const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            )
          : const Icon(Icons.bookmark_add_outlined, size: 15),
      label: Text(
        saving
            ? context.tr(L10nKeys.commonActionsSaving)
            : context.tr(L10nKeys.commonActionsSave),
        style: designText(
          AppTextSizes.sm,
          weight: FontWeight.w600,
          color: AppColors.primary700,
        ),
      ),
    );
  }
}

class PracticeAnswerTile extends StatelessWidget {
  const PracticeAnswerTile({
    super.key,
    required this.index,
    required this.text,
    this.selected = false,
    this.correct = false,
    this.wrong = false,
    this.showSelectionCheck = true,
    this.label,
    this.onTap,
  });

  final int index;
  final String text;
  final bool selected, correct, wrong, showSelectionCheck;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tone = wrong
        ? AppColors.amber600
        : correct
        ? AppColors.emeraldForest
        : selected
        ? AppColors.primary500
        : AppColors.grey900;
    final borderColor = wrong
        ? AppColors.amber400
        : correct
        ? AppColors.emeraldVibrant
        : selected
        ? AppColors.primary500
        : AppColors.grey100;
    final fillColor = wrong
        ? AppColors.warning0
        : correct
        ? AppColors.primary25
        : selected
        ? AppColors.grey0
        : AppColors.grey5;
    final circleFill = wrong
        ? AppColors.amber130
        : correct
        ? AppColors.primary100
        : selected
        ? AppColors.primary25
        : AppColors.grey25;
    final circleBorder = wrong
        ? AppColors.amber400
        : correct
        ? AppColors.emeraldVibrant
        : selected
        ? AppColors.primary100
        : AppColors.grey100;
    final letter = String.fromCharCode(65 + index);
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadius.buttonRadius,
      side: AppBorders.side(borderColor),
    );
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: context.tr(
        L10nKeys.commonSharedAnswerLabel,
        args: <String, Object?>{'letter': letter},
      ),
      child: Material(
        shape: shape,
        color: fillColor,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: AppSpacing.fromLTRB(
                AppSpacing.s10,
                AppSpacing.s9,
                AppSpacing.md,
                AppSpacing.s9,
              ),
              child: Row(
                children: [
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 42,
                      minHeight: 42,
                    ),
                    padding: AppSpacing.allXs,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: circleFill,
                      border: AppBorders.solid(circleBorder),
                    ),
                    child: Text(
                      letter,
                      style: designHeading(AppTextSizes.title, color: tone),
                    ),
                  ),
                  AppSpacing.gapW10,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ContextualLookupText.plain(
                          text,
                          style: designText(
                            AppTextSizes.lg,
                            weight: FontWeight.w500,
                            color: tone,
                            height: 1.35,
                          ),
                        ),
                        if (label != null)
                          Text(
                            label!,
                            style: designText(
                              AppTextSizes.sm,
                              color: tone,
                              weight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (correct || wrong) ...[
                    AppSpacing.gapW8,
                    FigmaAsset(
                      wrong
                          ? 'review/imgVuesaxLinearInfoCircle'
                          : 'review/imgVuesaxLinearTickCircle',
                      size: 20,
                    ),
                  ] else if (showSelectionCheck && selected) ...[
                    AppSpacing.gapW8,
                    const FigmaAsset('listening/imgCheck', size: 20),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.index,
    required this.text,
    this.selected = false,
    this.onTap,
    this.correct,
    this.chosen = false,
    this.showSelectionCheck = true,
    this.compact = false,
  });
  final int index;
  final String text;
  final bool selected, chosen;
  final bool showSelectionCheck, compact;
  final bool? correct;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    if (compact) {
      return PracticeAnswerTile(
        index: index,
        text: text,
        selected: selected,
        correct: correct == true,
        wrong: correct == false && chosen,
        showSelectionCheck: showSelectionCheck,
        label: correct == true
            ? context.tr(L10nKeys.commonSharedCorrect)
            : correct == false && chosen
            ? context.tr(L10nKeys.commonSharedWrong)
            : null,
        onTap: onTap,
      );
    }
    final tone = correct == true
        ? AppColors.emeraldForest
        : correct == false && chosen
        ? AppColors.amber600
        : selected
        ? AppColors.primary500
        : AppColors.grey900;
    final border = correct == true
        ? AppColors.emeraldVibrant
        : correct == false && chosen
        ? AppColors.amber400
        : selected
        ? AppColors.primary500
        : AppColors.grey100;
    final fill = correct == true
        ? AppColors.primary25
        : correct == false && chosen
        ? AppColors.warning0
        : selected
        ? AppColors.white
        : AppColors.grey5;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          side: AppBorders.side(border),
          borderRadius: AppRadius.buttonRadius,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.buttonRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: AppSpacing.fromLTRB(
                AppSpacing.s12,
                AppSpacing.s12,
                correct == null ? AppSpacing.s12 : AppSpacing.lg,
                AppSpacing.s12,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: correct == false && chosen
                          ? AppColors.amber130
                          : correct == true
                          ? AppColors.primary100
                          : selected
                          ? AppColors.primary25
                          : AppColors.grey25,
                      border: AppBorders.solid(
                        correct == false && chosen
                            ? AppColors.amber400
                            : correct == true
                            ? AppColors.emeraldVibrant
                            : selected
                            ? AppColors.primary100
                            : AppColors.grey100,
                      ),
                    ),
                    child: Text(
                      String.fromCharCode(65 + index),
                      style: designText(
                        AppTextSizes.headline,
                        weight: FontWeight.w600,
                        color: tone,
                      ),
                    ),
                  ),
                  AppSpacing.gapW8,
                  Expanded(
                    child: ContextualLookupText.plain(
                      text,
                      style: designText(
                        AppTextSizes.xl,
                        weight: FontWeight.w500,
                        color: tone,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (showSelectionCheck && selected && correct == null)
                    const Padding(
                      padding: AppSpacing.left8,
                      child: FigmaAsset('reading/imgCheck'),
                    ),
                  if (correct != null && (chosen || correct == true))
                    Padding(
                      padding: AppSpacing.left8,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FigmaAsset(
                            correct == true
                                ? 'review/imgVuesaxLinearTickCircle'
                                : 'review/imgVuesaxLinearInfoCircle',
                            size: 20,
                          ),
                          AppSpacing.gapW8,
                          Text(
                            correct == true
                                ? context.tr(L10nKeys.commonSharedCorrectAnswer)
                                : context.tr(L10nKeys.commonSharedYourChoice),
                            style: designText(AppTextSizes.xl, color: tone),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionProgress extends StatelessWidget {
  const SectionProgress({super.key, required this.index});
  final int index;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var part = 0; part < 2; part++) ...[
        if (part != 0) AppSpacing.gapW12,
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadius.pill,
            child: LinearProgressIndicator(
              minHeight: 4,
              value: ((index - part * 5) / 5).clamp(0, 1),
              color: AppColors.primary500,
              backgroundColor: AppColors.grey200,
              semanticsLabel: part == 0
                  ? context.tr(L10nKeys.commonSharedReadingProgress)
                  : context.tr(L10nKeys.commonSharedListeningProgress),
            ),
          ),
        ),
      ],
    ],
  );
}

bool hasVisualImageOptions(List<Map<String, dynamic>> options) =>
    options.length == 4 &&
    options.every(
      (option) => (option['imageUrl'] as String?)?.trim().isNotEmpty == true,
    );

/// 2x2 visual MCQ option grid rendered inside vertical scrolling lists without
/// triggering GridView unbounded viewport height errors.
class PracticeImageAnswerGrid extends StatelessWidget {
  const PracticeImageAnswerGrid({
    super.key,
    required this.options,
    required this.checked,
    this.selectedOptionId,
    this.correctOptionId,
    this.onSelect,
    this.keyPrefix = 'learning-option-',
    this.showReviewLabels = false,
  });

  final List<Map<String, dynamic>> options;
  final bool checked;
  final String? selectedOptionId;
  final String? correctOptionId;
  final ValueChanged<String>? onSelect;
  final String keyPrefix;
  final bool showReviewLabels;

  @override
  Widget build(BuildContext context) {
    final rows = <List<int>>[
      [for (var i = 0; i < math.min(2, options.length); i++) i],
      if (options.length > 2)
        [for (var i = 2; i < math.min(4, options.length); i++) i],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (rowIndex, row) in rows.indexed) ...[
          if (rowIndex > 0) AppSpacing.gapH10,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (colIndex, optIndex) in row.indexed) ...[
                  if (colIndex > 0) AppSpacing.gapW10,
                  Expanded(
                    child: _buildOptionCard(
                      context,
                      optIndex,
                      options[optIndex],
                    ),
                  ),
                ],
                if (row.length == 1) const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOptionCard(
    BuildContext context,
    int index,
    Map<String, dynamic> option,
  ) {
    final optionId = option['id'] as String;
    final text = option['text'] as String? ?? '';
    final imageUrl = option['imageUrl'] as String?;
    final selected = selectedOptionId == optionId;
    final correct = checked && correctOptionId == optionId;
    final wrong = checked && selected && correctOptionId != optionId;
    final letter = String.fromCharCode(65 + index);
    final label = showReviewLabels
        ? switch ((correct, selected)) {
            (true, true) => context.tr(
              L10nKeys.commonSharedCorrectAndYourChoice,
            ),
            (true, false) => context.tr(L10nKeys.commonSharedCorrectBadge),
            (false, true) => context.tr(L10nKeys.commonSharedYourChoice),
            _ => null,
          }
        : correct
        ? context.tr(L10nKeys.commonSharedCorrect)
        : wrong
        ? context.tr(L10nKeys.commonSharedWrong)
        : null;

    final borderColor = wrong
        ? AppColors.amber400
        : correct
        ? AppColors.emeraldVibrant
        : selected
        ? AppColors.primary500
        : AppColors.grey100;
    final fillColor = wrong
        ? AppColors.warning0
        : correct
        ? AppColors.primary25
        : selected
        ? AppColors.grey0
        : AppColors.grey5;
    final badgeFill = wrong
        ? AppColors.amber130
        : correct
        ? AppColors.primary100
        : selected
        ? AppColors.primary25
        : AppColors.grey25;
    final tone = wrong
        ? AppColors.amber600
        : correct
        ? AppColors.emeraldForest
        : selected
        ? AppColors.primary600
        : AppColors.grey900;

    return Semantics(
      button: onSelect != null,
      selected: selected,
      label: context.tr(
        L10nKeys.commonSharedAnswerSemantic,
        args: <String, Object?>{'letter': letter, 'text': text},
      ),
      child: Material(
        color: fillColor,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: AppBorders.side(
            borderColor,
            width: selected || correct ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('$keyPrefix$optionId'),
          onTap: onSelect == null ? null : () => onSelect!(optionId),
          child: Padding(
            padding: AppSpacing.all10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.cardSm,
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: LearningMediaImage(
                          imageUrl: imageUrl,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          semanticLabel: text,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: badgeFill,
                          border: AppBorders.solid(borderColor),
                        ),
                        child: Text(
                          letter,
                          style: designText(
                            AppTextSizes.sm,
                            weight: FontWeight.w700,
                            color: tone,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH8,
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    AppTextSizes.base,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.3,
                  ),
                ),
                if (label != null) ...[
                  AppSpacing.gapH4,
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      AppTextSizes.sm,
                      weight: FontWeight.w600,
                      color: tone,
                      height: 1.25,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
