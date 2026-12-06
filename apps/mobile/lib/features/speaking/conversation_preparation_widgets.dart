part of 'conversation_preparation.dart';

class ConversationStudyMaterials extends StatelessWidget {
  const ConversationStudyMaterials({
    super.key,
    required this.controller,
    required this.preparation,
    this.questions = const [],
    this.collapsible = true,
    this.tipsTitle = 'Mẹo luyện tập',
    this.situationVi,
    this.goalVi,
    this.goalEn,
  });

  final SpeakingController controller;
  final Json preparation;
  final List<dynamic> questions;
  final bool collapsible;
  final String tipsTitle;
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
            title: 'Tình huống & Mục tiêu',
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
                      const SizedBox(height: 4),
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
          const SizedBox(height: 12),
        ],
        if (vocabulary.isNotEmpty)
          LessonVocabularySection(
            title: 'Từ vựng gợi ý',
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
            title: 'Từ vựng gợi ý',
            icon: 'home-v2/imgVuesaxBulkBook',
            collapsible: collapsible,
            children: [
              learningBody(
                'Chưa có từ vựng gợi ý cho chủ đề này.',
                size: 14,
              ),
            ],
          ),
        const SizedBox(height: 12),
        _PreparationSection(
          collapsible: collapsible,
          title: 'Mẫu câu thông dụng',
          icon: 'speaking-prep/phrases',
          children: [
            if (phrases.isEmpty)
              learningBody(
                'Chưa có mẫu câu gợi ý cho chủ đề này.',
                size: 14,
              ),
            if (phrases.isNotEmpty)
              _PreparationList(
                listKey: const ValueKey('commonSentencesList'),
                caption: '${phrases.length} câu mẫu',
                itemCount: phrases.length,
                itemBuilder: (_, index) => _SentenceCard(phrases[index]),
              ),
          ],
        ),
        if (questions.isNotEmpty) ...[
          const SizedBox(height: 12),
          _PreparationSection(
            collapsible: collapsible,
            title: 'Câu hỏi có thể gặp',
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
                    const SizedBox(width: 12),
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
          const SizedBox(height: 12),
          _PreparationSection(
            collapsible: collapsible,
            title: 'Khi cần hỗ trợ',
            icon: 'speaking-prep/support',
            children: [for (final item in help) _Phrase(item)],
          ),
        ],
        if (tips.isNotEmpty) ...[
          const SizedBox(height: 12),
          _PreparationSection(
            collapsible: collapsible,
            title: tipsTitle,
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
                    const SizedBox(width: 10),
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
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                title: header,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in children)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: item,
                    ),
                ],
              ),
            ),
          )
        : FigmaCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                for (var i = 0; i < children.length; i++) ...[
                  SizedBox(height: i == 0 ? 12 : 16),
                  if (i > 0) ...[
                    const Divider(height: 1, color: AppColors.grey100),
                    const SizedBox(height: 12),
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
      const SizedBox(height: 10),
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
            padding: const EdgeInsets.only(right: 12),
            itemCount: widget.itemCount,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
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
    decoration: BoxDecoration(
      color: AppColors.grey0,
      border: Border.all(color: AppColors.grey100),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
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
      const SizedBox(height: 6),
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
      const SizedBox(height: 4),
      learningBody(item['meaningVi'].toString(), size: 14),
    ],
  );
}
