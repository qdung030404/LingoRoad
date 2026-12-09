import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/figma_widgets.dart';
import 'vocabulary_controller.dart';
import 'vocabulary_image_helper.dart';

class WordCardData {
  WordCardData({required this.id}) {
    englishController.addListener(_onEnglishChanged);
  }

  final String id;
  final TextEditingController englishController = TextEditingController();
  final TextEditingController meaningController = TextEditingController();
  final TextEditingController exampleController = TextEditingController();
  final FocusNode englishFocusNode = FocusNode();

  String? selectedPos;
  List<String> availablePos = [];
  Map<String, List<Map<String, String?>>> meaningsByPos = {};
  String? phonetic;
  String? imageUrl;

  List<Map<String, String>> suggestions = [];
  bool showSuggestions = false;
  bool isSearching = false;
  Timer? debounceTimer;
  VoidCallback? onStateChanged;

  void _onEnglishChanged() {
    onStateChanged?.call();
  }

  void dispose() {
    debounceTimer?.cancel();
    englishController.removeListener(_onEnglishChanged);
    englishController.dispose();
    meaningController.dispose();
    exampleController.dispose();
    englishFocusNode.dispose();
  }

  bool get isEmpty =>
      englishController.text.trim().isEmpty &&
      meaningController.text.trim().isEmpty &&
      exampleController.text.trim().isEmpty &&
      imageUrl == null;

  bool get isValid =>
      englishController.text.trim().isNotEmpty &&
      meaningController.text.trim().isNotEmpty;
}

class VocabularyBatchAddPage extends StatefulWidget {
  const VocabularyBatchAddPage({
    super.key,
    required this.controller,
    required this.deckId,
  });

  final VocabularyController controller;
  final String deckId;

  @override
  State<VocabularyBatchAddPage> createState() => _VocabularyBatchAddPageState();
}

class _VocabularyBatchAddPageState extends State<VocabularyBatchAddPage> {
  final List<WordCardData> _cards = [];
  final ScrollController _scrollController = ScrollController();
  bool _isSaving = false;
  WordCardData? _uploadingCard;

  bool get _imageActionsDisabled => _isSaving || _uploadingCard != null;
  int _cardIdCounter = 0;

  static List<String> get _fallbackPosList => [
    AppLocalizations.current.tr('vocabulary.pos.noun'),
    AppLocalizations.current.tr('vocabulary.pos.verb'),
    AppLocalizations.current.tr('vocabulary.pos.adjective'),
    AppLocalizations.current.tr('vocabulary.pos.adverb'),
    AppLocalizations.current.tr('vocabulary.pos.phrase'),
    AppLocalizations.current.tr('vocabulary.pos.vocabulary'),
  ];

  @override
  void initState() {
    super.initState();
    _addNewCard();
  }

  @override
  void dispose() {
    for (final card in _cards) {
      card.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _addNewCard({bool autoFocus = false}) {
    final card = WordCardData(id: 'card_${++_cardIdCounter}');
    card.onStateChanged = () {
      if (mounted) setState(() {});
    };
    _cards.add(card);
    setState(() {});

    if (autoFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 260,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
        card.englishFocusNode.requestFocus();
      });
    }
  }

  void _removeCard(WordCardData card) {
    if (_cards.length <= 1) return;
    setState(() {
      _cards.remove(card);
      card.dispose();
    });
  }

  void _onEnglishInputChanged(WordCardData card, String text) {
    card.debounceTimer?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      setState(() {
        card.suggestions = [];
        card.showSuggestions = false;
        card.isSearching = false;
      });
      return;
    }

    card.debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => card.isSearching = true);
      try {
        final list = await widget.controller.suggestWords(query);
        if (!mounted) return;
        setState(() {
          card.suggestions = list;
          card.showSuggestions = list.isNotEmpty;
          card.isSearching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => card.isSearching = false);
      }
    });
  }

  Future<void> _selectSuggestion(WordCardData card, String word) async {
    card.debounceTimer?.cancel();
    card.englishController.text = word;
    setState(() {
      card.showSuggestions = false;
      card.suggestions = [];
      card.isSearching = true;
    });

    try {
      final lookup = await widget.controller.lookupWord(word);
      if (!mounted) return;
      if (lookup != null) {
        card.phonetic = lookup['phonetic'] as String? ?? '';
        final available =
            (lookup['availablePos'] as List?)
                ?.map((e) => e.toString())
                .where((s) => s.isNotEmpty)
                .toList() ??
            [];
        card.availablePos = available.isEmpty ? _fallbackPosList : available;

        // Group definitions by part of speech
        final rawByPos = lookup['meaningsByPos'] as Map? ?? {};
        card.meaningsByPos = rawByPos.map((key, value) {
          final items =
              (value as List?)?.map((item) {
                final map = item as Map? ?? {};
                return {
                  'definition': map['definition'] as String? ?? '',
                  'example': map['example'] as String?,
                };
              }).toList() ??
              [];
          return MapEntry(key.toString(), items);
        });

        // Set initial POS and fill definition
        final initialPos = card.availablePos.first;
        card.selectedPos = initialPos;

        final defs = card.meaningsByPos[initialPos];
        if (defs != null && defs.isNotEmpty) {
          card.meaningController.text = defs.first['definition'] ?? '';
          card.exampleController.text = defs.first['example'] ?? '';
        } else {
          final meanings = lookup['meanings'] as List?;
          if (meanings != null && meanings.isNotEmpty) {
            final first = meanings.first as Map? ?? {};
            card.meaningController.text = first['definition'] as String? ?? '';
            card.exampleController.text = first['example'] as String? ?? '';
          }
        }
      }
    } finally {
      if (mounted) setState(() => card.isSearching = false);
    }
  }

  void _onPosChanged(WordCardData card, String? newPos) {
    if (newPos == null) return;
    setState(() {
      card.selectedPos = newPos;
      final defs = card.meaningsByPos[newPos];
      if (defs != null && defs.isNotEmpty) {
        card.meaningController.text = defs.first['definition'] ?? '';
        card.exampleController.text = defs.first['example'] ?? '';
      }
    });
  }

  Future<void> _pickImage(WordCardData card) async {
    if (_imageActionsDisabled) return;
    setState(() => _uploadingCard = card);
    final result = await VocabularyImageHelper.pickImageFromGallery(
      context: context,
      controller: widget.controller,
    );

    if (!mounted) return;
    setState(() {
      if (result != null) card.imageUrl = result;
      _uploadingCard = null;
    });
  }

  Future<void> _saveAll() async {
    if (_imageActionsDisabled) return;
    final validCards = _cards.where((c) => !c.isEmpty).toList();
    if (validCards.isEmpty) {
      showAppFeedback(
        context,
        context.tr('vocabulary.batchAdd.enterAtLeastOne'),
      );
      return;
    }

    final invalidCard = validCards.where((c) => !c.isValid).firstOrNull;
    if (invalidCard != null) {
      showAppFeedback(
        context,
        context.tr('vocabulary.batchAdd.fillAllCards'),
      );
      invalidCard.englishFocusNode.requestFocus();
      return;
    }

    // Kiểm tra trùng lặp trong nội bộ batch
    final seenKeys = <String>{};
    for (final c in validCards) {
      final eng = c.englishController.text.trim().toLowerCase();
      final pos = (c.selectedPos ?? '').trim().toLowerCase();
      final key = '$eng:::$pos';
      if (seenKeys.contains(key)) {
        showAppFeedback(
          context,
          context.tr(
            'vocabulary.batchAdd.duplicateWord',
            args: <String, Object?>{
              'word': eng,
              'pos': pos.isNotEmpty ? ' ($pos)' : '',
            },
          ),
        );
        c.englishFocusNode.requestFocus();
        return;
      }
      seenKeys.add(key);
    }

    setState(() => _isSaving = true);
    final wordsPayload = validCards.map((c) {
      return <String, dynamic>{
        'english': c.englishController.text.trim(),
        'meaning': c.meaningController.text.trim(),
        'phonetic': c.phonetic ?? '',
        'partOfSpeech': (c.selectedPos ?? 'Từ vựng').trim(),
        'example': c.exampleController.text.trim(),
        if (c.imageUrl != null) 'imageUrl': c.imageUrl,
      };
    }).toList();

    try {
      final result = await widget.controller.createBatchWords(
        widget.deckId,
        wordsPayload,
      );
      if (!mounted) return;
      final count = (result['words'] as List?)?.length ?? validCards.length;
      if (count == 0) {
        showAppFeedback(context, context.tr('vocabulary.batchAdd.allExist'));
        return;
      }
      final skipped = validCards.length - count;
      showAppFeedback(
        context,
        skipped > 0
            ? context.tr(
                'vocabulary.batchAdd.savedWithSkipped',
                args: <String, Object?>{'count': count, 'skipped': skipped},
              )
            : context.tr(
                'vocabulary.batchAdd.savedSuccess',
                args: <String, Object?>{'count': count},
              ),
        icon: Icons.check_circle_outline_rounded,
        success: true,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        showAppFeedback(
          context,
          widget.controller.message(e),
          icon: Icons.error_outline_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final validCount = _cards.where((c) => c.isValid).length;
    final saveLabel = validCount > 0
        ? context.tr(
            'vocabulary.batchAdd.saveWordsCount',
            args: <String, Object?>{'count': validCount},
          )
        : context.tr('vocabulary.batchAdd.saveWords');

    return FigmaPage(
      title: context.tr('vocabulary.deckDetail.addWord'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, size: 20),
        tooltip: context.tr('common.actions.back'),
        onPressed: () => Navigator.pop(context),
      ),
      trailing: Container(
        margin: AppSpacing.only(right: AppSpacing.sm),
        decoration: const BoxDecoration(
          color: AppColors.white,
          shape: BoxShape.circle,
          border: AppBorders.outline,
        ),
        child: IconButton(
          icon: const Icon(Icons.add, size: 20, color: AppColors.grey900),
          tooltip: context.tr('vocabulary.batchAdd.addCardTooltip'),
          onPressed: _isSaving ? null : () => _addNewCard(autoFocus: true),
        ),
      ),
      bottom: Container(
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: AppShadows.single(
            color: AppColors.blackAlpha10,
            offset: const Offset(0, -4),
            blurRadius: 12,
          ),
        ),
        child: CustomAppButton(
          text: saveLabel,
          isLoading: _isSaving,
          onPressed: _imageActionsDisabled ? null : _saveAll,
        ),
      ),
      child: ListView.builder(
        controller: _scrollController,
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xl * 2,
        ),
        itemCount: _cards.length + 1,
        itemBuilder: (context, index) {
          if (index == _cards.length) {
            return _buildAddCardButton();
          }
          final card = _cards[index];
          return _buildWordCard(card, index);
        },
      ),
    );
  }

  Widget _buildAddCardButton() {
    return Padding(
      padding: AppSpacing.only(top: AppSpacing.sm, bottom: AppSpacing.xl),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: AppSpacing.symmetric(vertical: AppSpacing.s14),
          side: AppBorders.side(AppColors.grey300, width: 1.2),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
          backgroundColor: AppColors.white,
        ),
        onPressed: _isSaving ? null : () => _addNewCard(autoFocus: true),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_circle_outline, size: 20, color: AppColors.primary700),
            AppSpacing.gapW8,
            Text(
              context.tr('vocabulary.batchAdd.addNextWord'),
              style: designText(
                AppTextSizes.lg,
                weight: FontWeight.w600,
                color: AppColors.primary700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWordCard(WordCardData card, int index) {
    return Container(
      margin: AppSpacing.bottom16,
      padding: AppSpacing.allMd,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(AppColors.slate110),
        boxShadow: AppShadows.single(
          color: AppColors.blackAlpha06,
          offset: const Offset(0, 2),
          blurRadius: 8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr(
                  'vocabulary.batchAdd.wordIndex',
                  args: <String, Object?>{'index': index + 1},
                ),
                style: designText(
                  AppTextSizes.base,
                  weight: FontWeight.w600,
                  color: AppColors.grey500,
                ),
              ),
              if (_cards.length > 1)
                IconButton(
                  tooltip: context.tr('vocabulary.batchAdd.removeCardTooltip'),
                  padding: AppSpacing.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.close, size: 20, color: AppColors.grey500),
                  onPressed: _imageActionsDisabled ? null : () => _removeCard(card),
                ),
            ],
          ),
          AppSpacing.gapH8,

          // Từ tiếng anh
          _buildFieldLabel(
            context.tr('vocabulary.batchAdd.englishLabelRequired'),
          ),
          TextField(
            focusNode: card.englishFocusNode,
            controller: card.englishController,
            enabled: !_isSaving,
            style: designText(AppTextSizes.lg),
            decoration: InputDecoration(
              hintText: context.tr('vocabulary.batchAdd.englishHint'),
              contentPadding: AppSpacing.cardCompactSymPadding,
              border: const OutlineInputBorder(borderRadius: AppRadius.inputRadius),
              suffixIcon: card.isSearching
                  ? const Padding(
                      padding: AppSpacing.all12,
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : (card.englishController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => card.englishController.clear(),
                        )
                      : null),
            ),
            onChanged: (text) => _onEnglishInputChanged(card, text),
            textInputAction: TextInputAction.search,
            onSubmitted: (text) {
              final q = text.trim();
              if (q.isNotEmpty) _selectSuggestion(card, q);
            },
          ),

          // Gợi ý từ (Suggestions list)
          if (card.showSuggestions && card.suggestions.isNotEmpty)
            _buildSuggestionsList(card),

          AppSpacing.gapH16,

          // Nghĩa tiếng việt
          _buildFieldLabel(
            context.tr('vocabulary.batchAdd.meaningLabelRequired'),
          ),
          TextField(
            controller: card.meaningController,
            enabled: !_isSaving,
            minLines: 1,
            maxLines: 3,
            style: designText(AppTextSizes.lg),
            decoration: InputDecoration(
              hintText: context.tr('vocabulary.batchAdd.meaningHint'),
              contentPadding: AppSpacing.cardCompactSymPadding,
              border: const OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
              ),
            ),
          ),
          AppSpacing.gapH16,

          // Ví dụ (không bắt buộc)
          _buildFieldLabel(
            context.tr('vocabulary.batchAdd.exampleLabelOptional'),
          ),
          TextField(
            controller: card.exampleController,
            enabled: !_isSaving,
            minLines: 1,
            maxLines: 3,
            style: designText(AppTextSizes.lg),
            decoration: InputDecoration(
              hintText: context.tr('vocabulary.batchAdd.exampleHint'),
              contentPadding: AppSpacing.cardCompactSymPadding,
              border: const OutlineInputBorder(
                borderRadius: AppRadius.inputRadius,
              ),
            ),
          ),
          AppSpacing.gapH16,

          // Loại từ
          _buildFieldLabel(context.tr('vocabulary.batchAdd.posLabel')),
          _buildPosDropdown(card),

          AppSpacing.gapH16,

          // Ảnh (không bắt buộc)
          _buildFieldLabel(
            context.tr('vocabulary.batchAdd.imageLabelOptional'),
          ),
          _buildImagePickerArea(card),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: AppSpacing.bottom6,
      child: Text(
        label,
        style: designText(
          AppTextSizes.mdSm,
          weight: FontWeight.w500,
          color: AppColors.grey700,
        ),
      ),
    );
  }

  Widget _buildSuggestionsList(WordCardData card) {
    return Container(
      margin: AppSpacing.top4,
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.smRadius,
        border: AppBorders.outline,
        boxShadow: AppShadows.modalSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final suggestion in card.suggestions)
            InkWell(
              onTap: () => _selectSuggestion(card, suggestion['word'] ?? ''),
              child: Padding(
                padding: AppSpacing.tileCompactPadding,
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 16, color: AppColors.grey500),
                    AppSpacing.gapW8,
                    Expanded(
                      child: Text(
                        suggestion['word'] ?? '',
                        style: designText(
                          AppTextSizes.base,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (suggestion['pos'] != null && suggestion['pos']!.isNotEmpty)
                      Container(
                        padding: AppSpacing.pillXsPadding,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.xsRadius,
                          border: AppBorders.primarySoft,
                        ),
                        child: Text(
                          suggestion['pos']!,
                          style: designText(
                            AppTextSizes.sm,
                            weight: FontWeight.w500,
                            color: AppColors.primary700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPosDropdown(WordCardData card) {
    final posOptions = card.availablePos.isNotEmpty ? card.availablePos : _fallbackPosList;
    final currentPos = card.selectedPos ?? posOptions.first;

    return Container(
      padding: AppSpacing.horizontal14,
      decoration: BoxDecoration(
        borderRadius: AppRadius.inputRadius,
        border: AppBorders.solid(AppColors.grey300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: posOptions.contains(currentPos) ? currentPos : posOptions.first,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.grey700),
          style: designText(AppTextSizes.lg),
          items: posOptions.map((pos) {
            return DropdownMenuItem<String>(
              value: pos,
              child: Text(pos),
            );
          }).toList(),
          onChanged: _isSaving ? null : (newPos) => _onPosChanged(card, newPos),
        ),
      ),
    );
  }

  Widget _buildImagePickerArea(WordCardData card) {
    return VocabularyImageField(
      imageUrl: card.imageUrl,
      semanticLabel: context.tr('vocabulary.image.wordIllustrationSemantic'),
      isUploading: identical(_uploadingCard, card),
      onChoose: _imageActionsDisabled ? null : () => _pickImage(card),
      onRemove: _imageActionsDisabled
          ? null
          : () => setState(() => card.imageUrl = null),
    );
  }
}
