import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../shared/figma_widgets.dart';
import 'dictionary_theme.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';
part 'dictionary_word_detail_view.dart';

class DictionaryEmptyWelcomeView extends StatelessWidget {
  const DictionaryEmptyWelcomeView({
    super.key,
    required this.history,
    required this.onOpenTranslateMode,
    required this.onTapHistory,
    required this.onDeleteHistory,
    required this.onClearHistory,
  });

  final List<String> history;
  final VoidCallback onOpenTranslateMode;
  final ValueChanged<String> onTapHistory;
  final ValueChanged<String> onDeleteHistory;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.grey0,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DictionaryPalette.petrolBorder),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: DictionaryPalette.petrolIconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 18,
                      color: DictionaryPalette.petrolInk,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tra 126.000+ từ & dịch cả câu ngoại tuyến',
                      style: designText(
                        14,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Gõ từ tiếng Anh, tiếng Việt có/không dấu để xem IPA & ví dụ, hoặc chuyển sang tab Dịch câu để dịch nguyên đoạn.',
                style: designText(
                  12.5,
                  color: AppColors.grey700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onOpenTranslateMode,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: DictionaryPalette.petrolBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: DictionaryPalette.petrolBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.translate_rounded,
                        size: 17,
                        color: DictionaryPalette.petrolInk,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Muốn dịch cả câu dài? Mở chế độ Dịch câu',
                          style: designText(
                            12.5,
                            weight: FontWeight.w600,
                            color: DictionaryPalette.petrolInk,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: DictionaryPalette.petrolInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (history.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tra gần đây',
                style: designText(
                  13,
                  weight: FontWeight.w700,
                  color: AppColors.grey700,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: DictionaryPalette.petrolInk,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onClearHistory,
                child: const Text('Xóa tất cả'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in history)
                InputChip(
                  label: Text(
                    w,
                    style: designText(
                      13,
                      weight: FontWeight.w500,
                      color: AppColors.grey900,
                    ),
                  ),
                  backgroundColor: AppColors.grey0,
                  side: const BorderSide(color: AppColors.grey200),
                  shape: const StadiumBorder(),
                  onPressed: () => onTapHistory(w),
                  onDeleted: () => onDeleteHistory(w),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class DictionaryInlineSentenceBanner extends StatelessWidget {
  const DictionaryInlineSentenceBanner({
    super.key,
    required this.inlineResult,
    required this.onOpenTranslateTab,
  });

  final SentenceTranslationResult? inlineResult;
  final VoidCallback onOpenTranslateTab;

  @override
  Widget build(BuildContext context) {
    final inline = inlineResult;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DictionaryPalette.petrolBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DictionaryPalette.petrolBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.translate_rounded,
                size: 16,
                color: DictionaryPalette.petrolInk,
              ),
              const SizedBox(width: 6),
              Text(
                'Bản dịch cả câu (ngoại tuyến)',
                style: designText(
                  12,
                  weight: FontWeight.w700,
                  color: DictionaryPalette.petrolInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (inline != null && inline.translatedText.isNotEmpty) ...[
            Text(
              inline.translatedText,
              style: designText(
                15,
                weight: FontWeight.w600,
                color: AppColors.grey900,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 8),
          ],
          InkWell(
            borderRadius: AppRadius.pill,
            onTap: onOpenTranslateTab,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    inline != null
                        ? 'Mở chế độ Dịch câu & tách từ vựng'
                        : 'Dịch cả câu này ngoại tuyến',
                    style: designText(
                      12.5,
                      weight: FontWeight.w700,
                      color: DictionaryPalette.petrol,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: DictionaryPalette.petrol,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DictionaryWordHitCard extends StatelessWidget {
  const DictionaryWordHitCard({
    super.key,
    required this.hit,
    required this.speakingWord,
    required this.onTap,
    required this.onSpeak,
  });

  final DictionarySearchHit hit;
  final String? speakingWord;
  final VoidCallback onTap;
  final Future<void> Function(String word) onSpeak;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.grey0,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.grey100),
            boxShadow: AppShadows.level1,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          hit.word,
                          style: designText(
                            16,
                            weight: FontWeight.w700,
                            color: AppColors.grey900,
                          ),
                        ),
                        if (hit.phonetic.isNotEmpty)
                          Text(
                            hit.phonetic,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.5,
                              color: AppColors.grey600,
                            ),
                          ),
                        if (hit.partOfSpeech.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: DictionaryPalette.petrolIconBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              hit.partOfSpeech,
                              style: designText(
                                11,
                                weight: FontWeight.w600,
                                color: DictionaryPalette.petrolInk,
                              ),
                            ),
                          ),
                        if (hit.matchDirection == DictionaryDirection.viToEn)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: DictionaryPalette.petrol,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Việt → Anh',
                              style: designText(
                                10.5,
                                weight: FontWeight.w700,
                                color: AppColors.grey0,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (hit.lemma != null && hit.lemma!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Từ gốc: ${hit.lemma}',
                        style: designText(
                          12,
                          weight: FontWeight.w600,
                          color: DictionaryPalette.petrolInk,
                        ),
                      ),
                    ],
                    if (hit.shortMeaning.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        hit.shortMeaning,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: designText(
                          13.5,
                          color: AppColors.grey800,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Nghe phát âm',
                onPressed: speakingWord != null
                    ? null
                    : () => unawaited(onSpeak(hit.word)),
                icon: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: DictionaryPalette.petrolBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    speakingWord == hit.word
                        ? Icons.volume_up_rounded
                        : Icons.volume_up_outlined,
                    size: 18,
                    color: DictionaryPalette.petrolInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DictionarySlidingModeSwitcher extends StatelessWidget {
  const DictionarySlidingModeSwitcher({
    super.key,
    required this.isTranslate,
    required this.duration,
    required this.onSelectLookup,
    required this.onSelectTranslate,
  });

  final bool isTranslate;
  final Duration duration;
  final VoidCallback onSelectLookup;
  final VoidCallback onSelectTranslate;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: AppRadius.pill,
        border: Border.all(color: AppColors.grey100),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                left: isTranslate ? halfWidth : 0,
                top: 0,
                bottom: 0,
                width: halfWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DictionaryPalette.petrol,
                    borderRadius: AppRadius.pill,
                    boxShadow: [
                      BoxShadow(
                        color: DictionaryPalette.petrol.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _segmentLabel(
                      key: const Key('dictModeLookupTab'),
                      icon: Icons.search_rounded,
                      label: 'Tra từ',
                      selected: !isTranslate,
                      onTap: onSelectLookup,
                    ),
                  ),
                  Expanded(
                    child: _segmentLabel(
                      key: const Key('dictModeTranslateTab'),
                      icon: Icons.translate_rounded,
                      label: 'Dịch câu',
                      selected: isTranslate,
                      onTap: onSelectTranslate,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _segmentLabel({
    required Key key,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        key: key,
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.grey0 : AppColors.grey700,
              ),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: duration,
                curve: Curves.easeOutCubic,
                style: designText(
                  13,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.grey0 : AppColors.grey700,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DictionaryAnimatedKeepAliveDeck extends StatefulWidget {
  const DictionaryAnimatedKeepAliveDeck({
    super.key,
    required this.activeIndex,
    required this.duration,
    required this.children,
  });

  final int activeIndex;
  final Duration duration;
  final List<Widget> children;

  @override
  State<DictionaryAnimatedKeepAliveDeck> createState() =>
      _DictionaryAnimatedKeepAliveDeckState();
}

class _DictionaryAnimatedKeepAliveDeckState
    extends State<DictionaryAnimatedKeepAliveDeck> {
  final Set<int> _visibleIndices = <int>{};

  @override
  void initState() {
    super.initState();
    _visibleIndices.add(widget.activeIndex);
  }

  @override
  void didUpdateWidget(covariant DictionaryAnimatedKeepAliveDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      _visibleIndices.add(widget.activeIndex);
      if (widget.duration == Duration.zero) {
        _visibleIndices
          ..clear()
          ..add(widget.activeIndex);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _buildPane(i, widget.children[i]),
      ],
    );
  }

  Widget _buildPane(int index, Widget child) {
    final isActive = index == widget.activeIndex;
    final offstage = !isActive && !_visibleIndices.contains(index);
    final Offset hiddenOffset = switch (index) {
      0 => const Offset(-0.04, 0),
      1 => const Offset(0.04, 0),
      _ => const Offset(0, 0.03),
    };
    return Offstage(
      offstage: offstage,
      child: IgnorePointer(
        ignoring: !isActive,
        child: AnimatedOpacity(
          duration: widget.duration,
          curve: Curves.easeOutCubic,
          opacity: isActive ? 1.0 : 0.0,
          onEnd: () {
            if (!isActive && mounted && _visibleIndices.remove(index)) {
              setState(() {});
            }
          },
          child: AnimatedSlide(
            duration: widget.duration,
            curve: Curves.easeOutCubic,
            offset: isActive ? Offset.zero : hiddenOffset,
            child: TickerMode(enabled: isActive, child: child),
          ),
        ),
      ),
    );
  }
}
