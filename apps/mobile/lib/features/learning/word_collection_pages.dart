import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/soft_botanical_header.dart';
import '../vocabulary/vocabulary_word_card.dart';
import '../vocabulary/word_collection_widgets.dart';
import 'learning_widgets.dart';
import 'sample_audio.dart';
import 'srs_review_page.dart';
import 'word_library.dart';

class MyWordsTab extends StatefulWidget {
  const MyWordsTab({super.key, required this.library, this.onNavigate});
  final WordLibrary library;
  final ValueChanged<int>? onNavigate;
  @override
  State<MyWordsTab> createState() => _MyWordsTabState();
}

class _MyWordsTabState extends State<MyWordsTab> {
  final ScrollController _scroll = ScrollController();
  final _searchController = TextEditingController();
  String search = '';

  @override
  void dispose() {
    _scroll.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.library,
    builder: (context, _) {
      final decks = widget.library.decks
          .where(
            (d) => d.name.toLowerCase().contains(search.trim().toLowerCase()),
          )
          .toList();
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.grey25,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: AppColors.grey25,
          body: Stack(
            children: [
              SoftBotanicalBackdrop(scroll: _scroll),
              ListView(
                key: const PageStorageKey('preview-content-words'),
                controller: _scroll,
                primary: false,
                padding: EdgeInsets.fromLTRB(
                  16,
                  softBotanicalTopPadding(context),
                  16,
                  120,
                ),
                children: [
                  WordCollectionHeader(
                    addKey: const Key('addWordDeck'),
                    onAdd: () => _addDeck(context),
                  ),
                  const SizedBox(height: 14),
                  WordCollectionSearch(
                    fieldKey: const Key('wordDeckSearch'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => search = value),
                  ),
                  const SizedBox(height: 16),
                  if (decks.isEmpty)
                    WordCollectionEmpty(searching: search.trim().isNotEmpty),
                  for (final deck in decks) ...[
                    WordDeckCard(
                      deck: deck,
                      library: widget.library,
                      onTap: () => previewPush(
                        context,
                        WordListPage(
                          library: widget.library,
                          deckId: deck.id,
                          onNavigate: widget.onNavigate,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  Future<void> _addDeck(BuildContext context) async {
    var input = '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('learning.words.createDeckTitle')),
        content: TextField(
          onChanged: (value) => input = value,
          autofocus: true,
          maxLength: 60,
          decoration: InputDecoration(
            labelText: dialogContext.tr('learning.words.deckNameLabel'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.tr('learning.words.cancel')),
          ),
          TextButton(
            onPressed: () {
              if (input.trim().isNotEmpty) {
                Navigator.pop(dialogContext, input);
              }
            },
            child: Text(dialogContext.tr('learning.words.create')),
          ),
        ],
      ),
    );
    if (name != null) {
      try {
        await widget.library.addDeck(name);
      } catch (_) {
        if (context.mounted) {
          previewMessage(
            context,
            context.tr('learning.words.saveDeckFailed'),
          );
        }
      }
    }
  }
}

class WordStatistic extends StatelessWidget {
  const WordStatistic(this.label, this.value, this.icon, {super.key});
  final String label, value, icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.grey25,
      border: AppBorders.subtle,
      borderRadius: AppRadius.cardSm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FigmaAsset('home-v2/$icon', size: 18),
            AppSpacing.gapW5,
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: designText(
                    12,
                    weight: FontWeight.w500,
                    color: AppColors.grey700,
                  ),
                ),
              ),
            ),
          ],
        ),
        AppSpacing.gapH6,
        FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: designHeading(18).copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );
}

class WordDeckCard extends StatelessWidget {
  const WordDeckCard({
    super.key,
    required this.deck,
    required this.library,
    required this.onTap,
    this.compact = false,
  });
  final WordDeck deck;
  final WordLibrary library;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      final total = deck.words.length;
      final remembered = library.remembered(deck).clamp(0, total);
      final ratio = total > 0 ? (remembered / total).clamp(0.0, 1.0) : 0.0;
      return Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: AppBorders.side(AppColors.slate100),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.mint75,
                    borderRadius: AppRadius.cardCompactRadius,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.style_rounded,
                    size: 22,
                    color: AppColors.primary700,
                  ),
                ),
                AppSpacing.gapW12,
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
                          AppSpacing.gapW8,
                          Container(
                            padding: AppSpacing.symmetric(horizontal: 10, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: AppColors.mint90,
                              borderRadius: AppRadius.pill,
                            ),
                            child: Text(
                              context.tr('learning.words.continueLearning'),
                              style: designText(
                                12,
                                weight: FontWeight.w700,
                                color: AppColors.primary700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.gapH8,
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: AppRadius.pill,
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6.5,
                                backgroundColor: AppColors.slate75,
                                color: AppColors.emeraldMid,
                              ),
                            ),
                          ),
                          AppSpacing.gapW10,
                          Text(
                            context.tr(
                              'learning.words.rememberedOfTotal',
                              args: {'remembered': remembered, 'total': total},
                            ),
                            style:
                                designText(
                                  13,
                                  weight: FontWeight.w500,
                                  color: AppColors.grey700,
                                ).copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapW8,
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.slate400,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return WordCollectionTile(
      name: deck.name,
      total: deck.words.length,
      remembered: library.remembered(deck),
      due: library.due(deck).length,
      onTap: onTap,
    );
  }
}

class WordListPage extends StatelessWidget {
  const WordListPage({
    super.key,
    required this.library,
    required this.deckId,
    this.onNavigate,
  });
  final WordLibrary library;
  final String deckId;
  final ValueChanged<int>? onNavigate;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: library,
    builder: (context, _) {
      final deck = library.decks.firstWhere((d) => d.id == deckId);
      return PreviewSurface(
        child: FigmaPage(
          titleStyle: designHeading(18),
          title: '',
          trailing: IconButton(
            key: const Key('wordListMore'),
            tooltip: context.tr('learning.words.addWordTooltip'),
            icon: const FigmaAsset('word-list/imgVuesaxOutlineMore'),
            onPressed: () => _addWord(context),
          ),
          bottom: CustomAppButton(
            key: const Key('practiceWordDeck'),
            text: context.tr('learning.words.practice'),
            onPressed: deck.words.isEmpty
                ? null
                : () => previewPush(
                    context,
                    SrsReviewPage(
                      library: library,
                      deckId: deckId,
                      onNavigate: onNavigate,
                    ),
                  ),
          ),
          child: ListView(
            padding: AppSpacing.allMd,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: learningHeading(deck.name, size: 32)),
                  AppSpacing.gapW8,
                  Text.rich(
                    TextSpan(
                      style: designText(16, weight: FontWeight.w500),
                      children: [
                        TextSpan(
                          text: context.tr('learning.words.listHasPrefix'),
                        ),
                        TextSpan(
                          text: '${deck.words.length}',
                          style: AppTextStyles.custom(
                            color: AppColors.primary600,
                          ),
                        ),
                        TextSpan(
                          text: context.tr('learning.words.listHasSuffix'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH24,
              if (deck.words.isEmpty)
                Padding(
                  padding: AppSpacing.vertical48,
                  child: Column(
                    children: [
                      learningBody(context.tr('learning.words.emptyDeck')),
                      AppSpacing.gapH12,
                      TextButton(
                        onPressed: () => _addWord(context),
                        child: Text(context.tr('learning.words.addFirstWord')),
                      ),
                    ],
                  ),
                ),
              for (final word in deck.words) ...[
                _WordCard(word: word),
                AppSpacing.gapH12,
              ],
            ],
          ),
        ),
      );
    },
  );

  Future<void> _addWord(BuildContext context) async {
    var english = '', meaning = '';
    final form = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('learning.words.addWordTitle')),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  onChanged: (value) => english = value,
                  autofocus: true,
                  maxLength: 60,
                  decoration: InputDecoration(
                    labelText: dialogContext.tr(
                      'learning.words.englishWordLabel',
                    ),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? dialogContext.tr('learning.words.enterEnglishWord')
                      : null,
                ),
                AppSpacing.gapH12,
                TextFormField(
                  onChanged: (value) => meaning = value,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: dialogContext.tr(
                      'learning.words.vietnameseMeaningLabel',
                    ),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? dialogContext.tr(
                          'learning.words.enterVietnameseMeaning',
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.tr('learning.words.cancel')),
          ),
          TextButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(dialogContext.tr('learning.words.save')),
          ),
        ],
      ),
    );
    if (result == true) {
      try {
        await library.addWord(deckId, english, meaning);
      } catch (_) {
        if (context.mounted) {
          previewMessage(
            context,
            context.tr('learning.words.saveWordFailed'),
          );
        }
      }
    }
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({required this.word});
  final PreviewWord word;
  @override
  Widget build(BuildContext context) {
    final audioKey = word.word.toLowerCase();
    final hasAudio = [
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
    ].contains(audioKey);

    return VocabularyWordCard(
      english: word.word,
      phonetic: word.phonetic,
      partOfSpeech: context.tr('learning.words.partOfSpeechNoun'),
      meaning: word.meaning,
      example: word.example,
      topAction: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.tagRadius,
        ),
        child: const Center(
          child: FigmaAsset('word-list/imgVuesaxOutlineMore', size: 18),
        ),
      ),
      onPlayAudio: () {
        if (hasAudio) {
          previewPush(
            context,
            SampleAudio(
              key: ValueKey(word.id),
              asset: audioKey,
              dark: true,
              label: context.tr(
                'learning.words.listenWord',
                args: {'word': word.word},
              ),
            ),
          );
        } else {
          previewMessage(
            context,
            context.tr('learning.words.noSampleAudioForWord'),
          );
        }
      },
    );
  }
}
