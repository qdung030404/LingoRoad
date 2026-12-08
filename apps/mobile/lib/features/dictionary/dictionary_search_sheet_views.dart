part of 'dictionary_search_sheet.dart';

extension _OfflineDictionarySheetViews on _OfflineDictionarySheetState {
  Widget _dirPill(
    String label,
    DictionaryDirection dir,
    Key key,
    Duration duration,
  ) {
    final selected = _direction == dir;
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        key: key,
        customBorder: const StadiumBorder(),
        onTap: () => _changeDirection(dir),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: ShapeDecoration(
            color: selected ? DictionaryPalette.petrol : AppColors.grey0,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected ? DictionaryPalette.petrol : AppColors.grey200,
              ),
            ),
          ),
          child: Text(
            label,
            style: designText(
              12.5,
              weight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.grey0 : AppColors.grey800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBody() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      return ListenableBuilder(
        key: const ValueKey('dictEmptyHome'),
        listenable: widget.controller,
        builder: (context, _) => DictionaryEmptyWelcomeView(
          history: widget.controller.recentWords,
          onOpenTranslateMode: () =>
              _switchMode(_DictionarySheetMode.translate),
          onTapHistory: (w) {
            _searchController.text = w;
            unawaited(_openWordDetail(w));
          },
          onDeleteHistory: (w) =>
              unawaited(widget.controller.removeHistoryItem(w)),
          onClearHistory: widget.controller.clearHistory,
        ),
      );
    }

    if (_searching) {
      return const Center(
        key: ValueKey('dictSearching'),
        child: CircularProgressIndicator(color: DictionaryPalette.petrol),
      );
    }

    final isSentence = looksLikeSentenceQuery(query);
    if (_hits.isEmpty && !isSentence) {
      return Center(
        key: const ValueKey('dictNoResult'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: DictionaryPalette.petrolIconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.search_off_rounded,
                  size: 26,
                  color: DictionaryPalette.petrolInk,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Không tìm thấy “$query” trong từ điển đơn.',
                textAlign: TextAlign.center,
                style: designText(
                  14.5,
                  weight: FontWeight.w600,
                  color: AppColors.grey900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Thử kiểm tra chính tả hoặc chuyển sang Dịch câu để dịch cụm từ này.',
                textAlign: TextAlign.center,
                style: designText(13, color: AppColors.grey600),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: DictionaryPalette.petrol,
                  foregroundColor: AppColors.grey0,
                  elevation: 0,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _switchMode(
                  _DictionarySheetMode.translate,
                  seedText: query,
                ),
                icon: const Icon(Icons.translate_rounded, size: 17),
                label: const Text('Dịch cụm từ này'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      key: const ValueKey('dictSearchResults'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (isSentence)
          DictionaryInlineSentenceBanner(
            inlineResult: _inlineSentenceResult,
            onOpenTranslateTab: () => _switchMode(
              _DictionarySheetMode.translate,
              seedText: query,
            ),
          ),
        for (var i = 0; i < _hits.length; i++) ...[
          if (i > 0 || isSentence) const SizedBox(height: 8),
          DictionaryWordHitCard(
            hit: _hits[i],
            speakingWord: _speakingWord,
            onTap: () => unawaited(_openWordDetail(_hits[i].word)),
            onSpeak: _speak,
          ),
        ],
      ],
    );
  }

  Widget _buildDetailView(DictionaryWordDetail detail) {
    final senses = detail.sensesForPos(_selectedPos);
    final canSave = widget.vocabulary != null && widget.vocabulary!.active;
    final firstPos = senses.isNotEmpty ? senses.first.pos : detail.partOfSpeech;
    final saveKey = '${detail.word.toLowerCase()}::${firstPos.toLowerCase()}';
    return DictionaryWordDetailView(
      key: ValueKey('dictDetail_${detail.word}'),
      detail: detail,
      selectedPos: _selectedPos,
      onSelectPos: (pos) => _setState(() => _selectedPos = pos),
      returnToTranslate: _returnToTranslateOnBack,
      onBack: () => _setState(() {
        final backToTranslate = _returnToTranslateOnBack;
        _detail = null;
        _returnToTranslateOnBack = false;
        _saveFeedback = null;
        if (backToTranslate) {
          _mode = _DictionarySheetMode.translate;
        }
      }),
      speakingWord: _speakingWord,
      onSpeak: _speak,
      canSave: canSave,
      saving: _saving,
      savedDeckName: _savedDeckByKey[saveKey],
      saveFeedback: _saveFeedback,
      onSave: () => unawaited(_saveCurrentWord(detail)),
      onAskAiWord: !widget.canAskAi
          ? null
          : () {
              final primaryMeaning = senses.isNotEmpty
                  ? senses.first.definition
                  : '';
              Navigator.of(context).pop(
                DictionaryAiHandoff.explainWord(
                  word: detail.word,
                  meaningVi: primaryMeaning,
                  phonetic: detail.phonetic,
                ),
              );
            },
    );
  }
}
