part of 'conversation_preparation.dart';

class ConversationStudyMaterials extends StatelessWidget {
  const ConversationStudyMaterials({
    super.key,
    required this.controller,
    required this.preparation,
    this.questions = const [],
    this.collapsible = true,
    this.tipsTitle,
    this.situationVi,
    this.goalVi,
    this.goalEn,
  });

  final SpeakingController controller;
  final Json preparation;
  final List<dynamic> questions;
  final bool collapsible;
  final String? tipsTitle;
  final String? situationVi;
  final String? goalVi;
  final String? goalEn;

  @override
  Widget build(BuildContext context) {
    final vocabulary = speakingItems(preparation['vocabulary']);
    final phrases = speakingItems(preparation['phrases']);
    final help = speakingItems(preparation['helpPhrases']);
    final tips = preparation['tips'] as List? ?? const [];
    final hasSituation =
        (situationVi != null && situationVi!.trim().isNotEmpty) ||
        (goalVi != null && goalVi!.trim().isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasSituation) ...[
          _PreparationSection(
            collapsible: collapsible,
            title: context.tr('speaking.prep.situationAndGoal'),
            icon: 'speaking-prep/questions',
            children: [
              if (situationVi != null && situationVi!.trim().isNotEmpty)
                learningBody(situationVi!.trim(), size: 14.5),
              if (goalVi != null && goalVi!.trim().isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goalVi!.trim(),
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: AppColors.grey900,
                        height: 1.4,
                      ),
                    ),
                    if (goalEn != null && goalEn!.trim().isNotEmpty) ...[
                      AppSpacing.gapH4,
                      Text(
                        goalEn!.trim(),
                        style: designText(
                          13.5,
                          color: AppColors.grey700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
          AppSpacing.gapH12,
        ],
        if (vocabulary.isNotEmpty)
          LessonVocabularySection(
            title: context.tr('speaking.prep.suggestedVocab'),
            source: 'speaking',
            collapsible: collapsible,
            controller: controller.vocabulary,
            items: [
              for (final item in vocabulary)
                {
                  ...item,
                  'meaning':
                      (item['meaningVi'] ?? item['meaning'] ?? '').toString(),
                },
            ],
          )
        else
          _PreparationSection(
            title: context.tr('speaking.prep.suggestedVocab'),
            icon: 'home-v2/imgVuesaxBulkBook',
            collapsible: collapsible,
            children: [
              learningBody(
                context.tr('speaking.prep.emptyVocab'),
                size: 14,
              ),
            ],
          ),
        AppSpacing.gapH12,
        _PreparationSection(
          collapsible: collapsible,
          title: context.tr('speaking.prep.commonSentences'),
          icon: 'speaking-prep/phrases',
          children: [
            if (phrases.isEmpty)
              learningBody(
                context.tr('speaking.prep.emptyPhrases'),
                size: 14,
              ),
            if (phrases.isNotEmpty)
              _PreparationList(
                listKey: const ValueKey('commonSentencesList'),
                caption: context.tr(
                  'speaking.prep.sampleCount',
                  args: <String, Object?>{'count': phrases.length},
                ),
                itemCount: phrases.length,
                itemBuilder: (_, index) => _SentenceCard(phrases[index]),
              ),
          ],
        ),
        if (questions.isNotEmpty) ...[
          AppSpacing.gapH12,
          _PreparationSection(
            collapsible: collapsible,
            title: context.tr('speaking.prep.possibleQuestions'),
            icon: 'speaking-prep/questions',
            children: [
              for (var i = 0; i < questions.length; i++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}.',
                      style: designText(
                        15,
                        color: AppColors.primary700,
                        weight: FontWeight.w600,
                      ),
                    ),
                    AppSpacing.gapW12,
                    Expanded(
                      child: ContextualLookupText.plain(
                        questions[i].toString(),
                        style: designText(15),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (help.isNotEmpty) ...[
          AppSpacing.gapH12,
          _PreparationSection(
            collapsible: collapsible,
            title: context.tr('speaking.prep.whenNeedHelp'),
            icon: 'speaking-prep/support',
            children: [for (final item in help) _Phrase(item)],
          ),
        ],
        if (tips.isNotEmpty) ...[
          AppSpacing.gapH12,
          _PreparationSection(
            collapsible: collapsible,
            title: tipsTitle ?? context.tr('speaking.prep.tipsTitle'),
            icon: 'speaking-prep/tips',
            children: [
              for (final tip in tips)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.primary700,
                    ),
                    AppSpacing.gapW10,
                    Expanded(
                      child: learningBody(tip.toString(), size: 14),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PreparationSection extends StatelessWidget {
  const _PreparationSection({
    required this.title,
    required this.icon,
    required this.children,
    this.collapsible = false,
  });
  final String title;
  final String icon;
  final List<Widget> children;
  final bool collapsible;

  @override
  Widget build(BuildContext context) {
    final header = PracticeSectionHeader(icon: icon, title: title);
    return collapsible
        ? FigmaCard(
            padding: AppSpacing.zero,
            child: Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: AppSpacing.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.s6,
                ),
                title: header,
                childrenPadding: AppSpacing.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in children)
                    Padding(
                      padding: AppSpacing.top12,
                      child: item,
                    ),
                ],
              ),
            ),
          )
        : FigmaCard(
            padding: AppSpacing.fromLTRB(
              AppSpacing.md,
              AppSpacing.s14,
              AppSpacing.md,
              AppSpacing.s14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                for (var i = 0; i < children.length; i++) ...[
                  AppSpacing.gapH(i == 0 ? AppSpacing.s12 : AppSpacing.md),
                  if (i > 0) ...[
                    const Divider(height: 1, color: AppColors.grey100),
                    AppSpacing.gapH12,
                  ],
                  children[i],
                ],
              ],
            ),
          );
  }
}

class _PreparationList extends StatefulWidget {
  const _PreparationList({
    required this.listKey,
    required this.caption,
    required this.itemCount,
    required this.itemBuilder,
  });

  final Key listKey;
  final String caption;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_PreparationList> createState() => _PreparationListState();
}

class _PreparationListState extends State<_PreparationList> {
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: PracticeCountBadge(widget.caption),
      ),
      AppSpacing.gapH10,
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 288),
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: ListView.separated(
            key: widget.listKey,
            controller: _scroll,
            primary: false,
            shrinkWrap: true,
            physics: const ClampingScrollPhysics(),
            padding: AppSpacing.only(right: AppSpacing.s12),
            itemCount: widget.itemCount,
            separatorBuilder: (_, _) => AppSpacing.gapH8,
            itemBuilder: widget.itemBuilder,
          ),
        ),
      ),
    ],
  );
}

class _PreparationListCard extends StatelessWidget {
  const _PreparationListCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.grey0,
      border: AppBorders.subtle,
      borderRadius: AppRadius.cardSm,
    ),
    child: Padding(
      padding: AppSpacing.all12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _SentenceCard extends StatelessWidget {
  const _SentenceCard(this.item);

  final Json item;

  @override
  Widget build(BuildContext context) => _PreparationListCard(
    children: [
      ContextualLookupText.plain(
        item['text'].toString(),
        style: designText(16, weight: FontWeight.w600, height: 1.45),
      ),
      AppSpacing.gapH6,
      Text(
        item['meaningVi'].toString(),
        style: designText(14, color: AppColors.grey800, height: 1.45),
      ),
    ],
  );
}

class _Phrase extends StatelessWidget {
  const _Phrase(this.item);
  final Json item;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ContextualLookupText.plain(
        item['text'].toString(),
        style: designText(15, weight: FontWeight.w500),
      ),
      AppSpacing.gapH4,
      learningBody(item['meaningVi'].toString(), size: 14),
    ],
  );
}
