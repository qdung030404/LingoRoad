part of 'ai_tutor_sheet.dart';

extension _AiTutorSheetActions on _AiTutorSheetContentState {
  Future<void> _handleSaveVocab(String messageId, TutorVocabCard card) async {
    final wordActions = widget.wordSaveActions;
    if (wordActions != null) {
      if (_savingContextWord) return;
      _setState(() {
        _savingContextWord = true;
        _contextSaveError = null;
      });
      try {
        final name = await wordActions.save(card);
        if (mounted) widget.controller.markVocabSaved(messageId, name);
      } catch (error) {
        if (mounted) {
          _contextSaveError =
              widget.vocabularyController?.message(error) ??
              'Không lưu được từ. Hãy thử lại.';
        }
      } finally {
        if (mounted) _setState(() => _savingContextWord = false);
      }
      return;
    }

    final vocab = widget.vocabularyController;
    if (vocab == null) {
      _showToast('Vui lòng đăng nhập để lưu từ vựng.');
      return;
    }

    try {
      await vocab.loadDecks();
    } catch (_) {
      // Proceed with cached decks if refresh fails
    }
    if (!mounted) return;

    final selectedDeck = await showDialog<VocabularyDeck>(
      context: context,
      builder: (_) => AiTutorPickOrCreateDeckDialog(
        vocabulary: vocab,
        onError: _showToast,
      ),
    );
    if (selectedDeck == null || !mounted) return;

    try {
      await vocab.createWord(selectedDeck.id, {
        'english': card.word,
        'meaning': card.meaningVi,
        'partOfSpeech': card.partOfSpeech,
        'example': card.exampleEn,
        if (card.phonetic.isNotEmpty) 'phonetic': card.phonetic,
        if (card.exampleVi.isNotEmpty) 'translation': card.exampleVi,
        'acceptedAnswers': <String>[],
      });
      widget.controller.markVocabSaved(messageId, selectedDeck.name);
      if (!mounted) return;
      _showToast('Đã lưu "${card.word}" vào bộ "${selectedDeck.name}".');
    } catch (e) {
      if (!mounted) return;
      _showToast(vocab.message(e));
    }
  }

  Future<void> _handleSaveDraftDeck(
    String messageId,
    String deckName,
    List<TutorVocabCard> words,
  ) async {
    final vocab = widget.vocabularyController;
    if (vocab == null) {
      _showToast('Vui lòng đăng nhập để lưu bộ từ vựng.');
      return;
    }
    if (_savingDeckDraftIds.contains(messageId) || words.isEmpty) return;
    _setState(() => _savingDeckDraftIds.add(messageId));
    try {
      final created = await vocab.createDeck(deckName);
      final deckMap = created['deck'];
      final deckId =
          (created['id'] ?? (deckMap is Map ? deckMap['id'] : null))
              ?.toString() ??
          '';
      if (deckId.isEmpty) {
        throw const FormatException('Không tạo được mã bộ từ vựng.');
      }
      await vocab.createBatchWords(deckId, [
        for (final w in words)
          <String, dynamic>{
            'english': w.word,
            'meaning': w.meaningVi,
            if (w.phonetic.isNotEmpty) 'phonetic': w.phonetic,
            if (w.partOfSpeech.isNotEmpty) 'partOfSpeech': w.partOfSpeech,
            if (w.exampleEn.isNotEmpty) 'example': w.exampleEn,
            if (w.exampleVi.isNotEmpty) 'translation': w.exampleVi,
            'acceptedAnswers': <String>[],
          },
      ]);
      unawaited(vocab.loadDecks().catchError((Object _) => <String, dynamic>{}));
      unawaited(vocab.refresh(force: true).catchError((Object _) {}));
      if (!mounted) return;
      widget.controller.markActionCardApplied(
        messageId,
        savedDeckName: deckName,
      );
      _showToast('Đã lưu ${words.length} từ vào bộ "$deckName".');
    } catch (e) {
      if (mounted) _showToast(vocab.message(e));
    } finally {
      if (mounted) _setState(() => _savingDeckDraftIds.remove(messageId));
    }
  }

  Future<void> _handleApplySchedule(
    String messageId,
    TutorScheduleActionCard card,
  ) async {
    final handler = widget.onApplyScheduleAction;
    if (handler == null || _applyingScheduleIds.contains(messageId)) return;
    _setState(() => _applyingScheduleIds.add(messageId));
    try {
      await handler(card);
      if (!mounted) return;
      widget.controller.markActionCardApplied(messageId);
      _showToast('Đã cập nhật mục tiêu & lịch nhắc học.');
    } catch (e) {
      if (mounted) {
        _showToast(
          e is Exception
              ? e.toString().replaceFirst('Exception: ', '')
              : 'Không thể cập nhật lịch học. Hãy thử lại.',
        );
      }
    } finally {
      if (mounted) _setState(() => _applyingScheduleIds.remove(messageId));
    }
  }

  void _showToast(String msg) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
        ),
      );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.cefr,
    this.focusedWord,
    required this.remainingQuota,
    required this.dailyLimit,
    required this.isSending,
    this.onNewChat,
    this.onOpenHistory,
    required this.onClose,
  });

  final String cefr;
  final String? focusedWord;
  final int remainingQuota;
  final int dailyLimit;
  final bool isSending;
  final VoidCallback? onNewChat;
  final VoidCallback? onOpenHistory;
  final VoidCallback onClose;

  Color get _quotaColor {
    if (remainingQuota <= 0) return AppColors.error200;
    if (remainingQuota <= 5) return AppColors.warning300;
    return AppColors.grey700;
  }

  @override
  Widget build(BuildContext context) {
    final isWordChat = focusedWord != null && focusedWord!.trim().isNotEmpty;
    final actionColor = isSending ? AppColors.grey400 : AppColors.grey800;
    return Padding(
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.s6,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          const AiTutorBrandAvatar(size: 38, showOnlineDot: true),
          AppSpacing.gapW10,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isWordChat ? 'Giải thích “$focusedWord”' : 'Trợ lý LingoRoad',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designHeading(17, color: AppColors.grey900),
                ),
                AppSpacing.gapH2,
                Text(
                  'Trình độ $cefr · Còn $remainingQuota/$dailyLimit lượt hôm nay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12,
                    weight:
                        remainingQuota <= 5 ? FontWeight.w600 : FontWeight.w400,
                    color: _quotaColor,
                  ),
                ),
              ],
            ),
          ),
          if (onNewChat != null)
            IconButton(
              key: const Key('aiTutorHeaderNewChat'),
              tooltip: 'Đoạn chat mới',
              visualDensity: VisualDensity.compact,
              onPressed: isSending ? null : onNewChat,
              icon: Icon(Icons.edit_note_rounded, size: 22, color: actionColor),
            ),
          if (onOpenHistory != null)
            IconButton(
              tooltip: 'Lịch sử hội thoại',
              visualDensity: VisualDensity.compact,
              onPressed: isSending ? null : onOpenHistory,
              icon: Icon(Icons.history_rounded, size: 21, color: actionColor),
            ),
          IconButton(
            tooltip: 'Đóng',
            visualDensity: VisualDensity.compact,
            onPressed: onClose,
            icon: const Icon(
              Icons.close_rounded,
              size: 21,
              color: AppColors.grey700,
            ),
          ),
        ],
      ),
    );
  }
}
