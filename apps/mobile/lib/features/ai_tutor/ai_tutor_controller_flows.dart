part of 'ai_tutor_controller.dart';

extension AiTutorControllerFlows on AiTutorController {
  void startNewChat() {
    if (isSending || !active) return;
    _localActiveSelectionSeq++;
    activeSessionId = null;
    messages = [];
    _resetTransientState();
    _notify();
    unawaited(_persistActiveSessionId());
  }

  void selectSession(String sessionId) {
    if (isSending || !active) return;
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    _localActiveSelectionSeq++;
    final selected = sessions[idx];
    activeSessionId = selected.id;
    messages = List<TutorMessage>.from(selected.messages);
    _resetTransientState();
    _notify();
    unawaited(_persistActiveSessionId());
  }

  Future<void> deleteSession(String sessionId) async {
    if (isSending || !active) return;
    final beforeLen = sessions.length;
    sessions = sessions.where((s) => s.id != sessionId).toList();
    if (sessions.length == beforeLen) return;

    _localSessionMutationSeq++;
    _localActiveSelectionSeq++;
    _locallyMutatedSessionIds.remove(sessionId);
    _locallyDeletedSessionIds.add(sessionId);
    if (activeSessionId == sessionId) {
      activeSessionId = null;
      messages = [];
      _resetTransientState();
    }
    _notify();
    await _persistSessions();
    final ext = _extendedRepo;
    if (ext != null) {
      unawaited(ext.deleteRemoteSession(sessionId).catchError((Object _) {}));
    }
  }

  Future<void> clearAllSessions() async {
    if (isSending || !active) return;
    if (wordFocus != null) {
      messages = [];
      _resetTransientState();
      _notify();
      return;
    }
    _localSessionMutationSeq++;
    _localActiveSelectionSeq++;
    _clearedSessionsDuringSync = true;
    _locallyMutatedSessionIds.clear();
    _locallyDeletedSessionIds.clear();
    sessions = [];
    activeSessionId = null;
    messages = [];
    _resetTransientState();
    _notify();
    try {
      final prefs = await _preferencesLoader();
      await prefs.remove(_prefsSessionsKey);
      await prefs.remove(_prefsActiveSessionKey);
      await prefs.remove(_prefsLegacyHistoryKey);
    } catch (_) {}
    final ext = _extendedRepo;
    if (ext != null) {
      unawaited(ext.clearRemoteSessions().catchError((Object _) {}));
    }
  }

  Future<void> clearHistory() => clearAllSessions();

  Future<bool> toggleBookmark(TutorMessage message) async {
    if (!active || message.isUser || message.isStreaming) return false;
    final key = message.id;
    final existingIdx = bookmarks.indexWhere((b) => b.messageKey == key);
    if (existingIdx >= 0) {
      final removed = bookmarks[existingIdx];
      _localBookmarkMutationSeq++;
      _locallyUpsertedBookmarkKeys.remove(key);
      _locallyDeletedBookmarkKeys.add(key);
      bookmarks = [
        ...bookmarks.sublist(0, existingIdx),
        ...bookmarks.sublist(existingIdx + 1),
      ];
      _notify();
      await _persistBookmarks();
      final ext = _extendedRepo;
      if (ext != null) {
        unawaited(
          ext.deleteRemoteBookmark(removed.messageKey).catchError((Object _) {}),
        );
      }
      return false;
    }

    final currentSessionTitle = activeSessionId == null
        ? ''
        : sessions
                  .cast<TutorChatSession?>()
                  .firstWhere(
                    (s) => s?.id == activeSessionId,
                    orElse: () => null,
                  )
                  ?.title ??
              '';
    final (cardType, cardSnapshot) = _extractBookmarkCardMeta(message);
    final noteText = _deriveBookmarkNoteText(message);
    final localItem = TutorBookmarkItem(
      id: 'bm_${_nowProvider().microsecondsSinceEpoch}',
      messageKey: key,
      sessionTitle: currentSessionTitle,
      noteText: noteText,
      cardType: cardType,
      cardSnapshot: cardSnapshot,
      createdAtUtc: _nowProvider().toUtc(),
    );
    _localBookmarkMutationSeq++;
    _locallyDeletedBookmarkKeys.remove(key);
    _locallyUpsertedBookmarkKeys.add(key);
    bookmarks = [localItem, ...bookmarks];
    _notify();
    await _persistBookmarks();

    final ext = _extendedRepo;
    if (ext != null) {
      try {
        final saved = await ext.upsertRemoteBookmark(
          messageKey: key,
          sessionTitle: currentSessionTitle,
          noteText: noteText,
          cardType: cardType,
          cardSnapshot: cardSnapshot,
        );
        if (active) {
          final idx = bookmarks.indexWhere((b) => b.messageKey == key);
          if (idx >= 0) {
            bookmarks = [
              ...bookmarks.sublist(0, idx),
              saved,
              ...bookmarks.sublist(idx + 1),
            ];
            await _persistBookmarks();
            _notify();
          }
        }
      } catch (_) {}
    }
    return true;
  }

  Future<void> removeBookmarkByKey(String messageKey) async {
    if (!active) return;
    _localBookmarkMutationSeq++;
    _locallyUpsertedBookmarkKeys.remove(messageKey);
    _locallyDeletedBookmarkKeys.add(messageKey);
    bookmarks = bookmarks.where((b) => b.messageKey != messageKey).toList();
    _notify();
    await _persistBookmarks();
    final ext = _extendedRepo;
    if (ext != null) {
      unawaited(ext.deleteRemoteBookmark(messageKey).catchError((Object _) {}));
    }
  }

  (String?, Json?) _extractBookmarkCardMeta(TutorMessage m) {
    if (m.vocabCard != null) return ('VOCAB', m.vocabCard!.toJson());
    if (m.translationCard != null) {
      return ('TRANSLATION', m.translationCard!.toJson());
    }
    if (m.deckDraftCard != null) return ('DECK', m.deckDraftCard!.toJson());
    if (m.clozeStoryCard != null) return ('STORY', m.clozeStoryCard!.toJson());
    if (m.roleplayCard != null) return ('ROLEPLAY', m.roleplayCard!.toJson());
    return (null, null);
  }

  String _deriveBookmarkNoteText(TutorMessage m) {
    if (m.text.trim().isNotEmpty) return m.text.trim();
    if (m.vocabCard != null) {
      return '${m.vocabCard!.word}: ${m.vocabCard!.meaningVi}';
    }
    if (m.translationCard != null) {
      return '${m.translationCard!.sourceText} → ${m.translationCard!.naturalEn}';
    }
    return 'Ghi chú Trợ lý AI';
  }

  void startVocabExplainFlow() {
    if (isSending || !active) return;
    _resetTransientState();
    pendingVocabExplain = true;
    _commitToActiveSession([
      ...messages,
      TutorMessage(
        id: _nextMessageId('u'),
        isUser: true,
        text: 'Giải thích từ vựng',
      ),
      TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text:
            'Bạn muốn mình giải thích từ tiếng Anh nào? Hãy gõ từ đó vào ô chat nhé.',
        promptStep: TutorPromptStep.askVocabWord,
      ),
    ]);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  void startDeckGenerateFlow() {
    if (isSending || !active) return;
    _resetTransientState();
    pendingDeckGenerate = true;
    _commitToActiveSession([
      ...messages,
      TutorMessage(
        id: _nextMessageId('u'),
        isUser: true,
        text: 'Tạo bộ từ chủ đề',
      ),
      TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text:
            'Bạn muốn tạo bộ từ vựng về chủ đề hoặc công việc gì? (Ví dụ: Du lịch sân bay, Phỏng vấn IT, Giao tiếp nhà hàng…)',
        promptStep: TutorPromptStep.askDeckTopic,
      ),
    ]);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  void startRoleplayFlow() {
    if (isSending || !active) return;
    _resetTransientState();
    _commitToActiveSession([
      ...messages,
      TutorMessage(
        id: _nextMessageId('u'),
        isUser: true,
        text: 'Roleplay nhắn tin',
      ),
      TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text:
            'Chọn nhanh một tình huống giao tiếp bên dưới hoặc tự nhắn tình huống bạn muốn đóng vai nhé!',
        promptStep: TutorPromptStep.chooseRoleplayScenario,
      ),
    ]);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  Future<void> selectRoleplayScenario(String scenarioCode, String label) async {
    if (isSending || !active) return;
    await sendMessage(
      'Bắt đầu luyện hội thoại nhắn tin tiếng Anh tình huống "$label" ($scenarioCode) ở trình độ $currentCefr. Bạn hãy đóng vai đối tác và mở lời câu đầu tiên nhé.',
      quickAction: 'TEXT_ROLEPLAY',
      displayOverride: label,
    );
  }

  Future<void> explainLessonMistakes({
    required String attemptId,
    required String lessonTitle,
    required int wrongCount,
  }) async {
    if (isSending || !active) return;
    startNewChat();
    await sendMessage(
      'Giải thích giúp mình $wrongCount câu vừa làm sai trong bài "$lessonTitle" và tạo 3 câu luyện bù nhé.',
      quickAction: 'ERROR_REVIEW',
      displayOverride: 'Giải thích $wrongCount câu sai bài "$lessonTitle"',
      attemptId: attemptId,
    );
  }

  void startLessonRecommendFlow() {
    if (isSending || !active) return;
    _resetTransientState();
    pendingLessonRecommend = true;
    _commitToActiveSession([
      ...messages,
      TutorMessage(
        id: _nextMessageId('u'),
        isUser: true,
        text: 'Hôm nay nên học gì?',
      ),
      TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text:
            'Hôm nay bạn muốn tập trung vào kỹ năng nào? Chọn nhanh bên dưới hoặc nhắn chủ đề bạn muốn học nhé.',
        promptStep: TutorPromptStep.chooseLessonSkill,
      ),
    ]);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  Future<void> selectLessonSkill(String skillCode, String label) async {
    if (isSending || !active) return;
    pendingLessonRecommend = false;
    final prompt = skillCode == 'AUTO'
        ? 'Hãy chọn giúp mình 1 bài học phù hợp nhất cho hôm nay ở trình độ $currentCefr.'
        : 'Hôm nay mình muốn học kỹ năng $label ($skillCode). Hãy gợi ý 1 bài học phù hợp trình độ $currentCefr.';
    await sendMessage(
      prompt,
      quickAction: 'LESSON_RECOMMEND',
      displayOverride: label,
    );
  }

  void startPracticePromptFlow() {
    if (isSending || !active) return;
    _resetTransientState();
    _commitToActiveSession([
      ...messages,
      TutorMessage(
        id: _nextMessageId('u'),
        isUser: true,
        text: 'Tạo đề Viết / Nói',
      ),
      TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text: 'Bạn muốn tạo đề luyện kỹ năng nào?',
        promptStep: TutorPromptStep.chooseSkill,
      ),
    ]);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  void selectPracticeSkill(String skillCode, String label) {
    if (isSending || !active) return;
    pendingPracticeSkill = skillCode;
    _commitToActiveSession([
      ...messages,
      TutorMessage(id: _nextMessageId('u'), isUser: true, text: label),
      TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text:
            'Bạn muốn làm đề về chủ đề gì? Hãy nhắn chủ đề bạn muốn hoặc bấm "Chủ đề ngẫu nhiên" bên dưới nhé.',
        promptStep: TutorPromptStep.chooseTopic,
      ),
    ]);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  Future<void> submitRandomPracticeTopic() async {
    if (isSending || !active) return;
    final skill = pendingPracticeSkill ?? 'WRITING';
    await sendMessage(
      'Tạo 1 đề luyện $skill theo chủ đề ngẫu nhiên phù hợp trình độ $currentCefr.',
      quickAction: 'PRACTICE_PROMPT',
      displayOverride: 'Chủ đề ngẫu nhiên',
    );
  }

  Future<void> requestAiTranslationUpgrade(DictionaryAiHandoff handoff) async {
    if (isSending || !active) return;
    final src = handoff.sourceText.trim();
    final dst = handoff.targetText.trim();
    if (src.isEmpty) return;
    if (handoff.kind == DictionaryAiHandoffKind.explainWord) {
      await requestDeepWordExplain(src, meaningHint: dst);
      return;
    }
    final isViToEn = handoff.direction == DictionaryDirection.viToEn;
    final prompt = isViToEn
        ? 'Mình vừa dịch câu tiếng Việt "$src" sang tiếng Anh là "$dst". Hãy chấm, gợi ý cách nói tự nhiên chuẩn $currentCefr, câu nâng cấp hay hơn và giải thích ngắn gọn.'
        : 'Mình vừa dịch câu tiếng Anh "$src" sang tiếng Việt là "$dst". Hãy giải thích cấu trúc ngữ pháp nổi bật, sắc thái tự nhiên và gợi ý 1 cách diễn đạt tiếng Anh hay hơn ở trình độ $currentCefr.';
    final display = isViToEn
        ? 'Nhờ AI nâng cấp bản dịch: “${_clipSafe(src, 80)}”'
        : 'Nhờ AI giải thích câu: “${_clipSafe(src, 80)}”';
    await sendMessage(
      prompt,
      quickAction: 'TRANSLATE_DRILL',
      displayOverride: display,
      forceAi: true,
    );
  }

  Future<void> requestDeepWordExplain(
    String word, {
    String? meaningHint,
  }) async {
    final clean = word.trim();
    if (clean.isEmpty || isSending || !active) return;
    final hintPart = meaningHint != null && meaningHint.trim().isNotEmpty
        ? ' (nghĩa cơ bản: ${meaningHint.trim()})'
        : '';
    await sendMessage(
      'Phân tích sâu từ "$clean"$hintPart ở trình độ $currentCefr: cách dùng thực tế, cụm từ đi kèm (collocations), phân biệt với 2 từ đồng nghĩa gần nhất và ví dụ tự nhiên.',
      quickAction: 'VOCAB_EXPLAIN',
      displayOverride: 'Phân tích sâu từ “$clean” bằng AI',
      forceAi: true,
    );
  }


  void recordEvaluationSummary(TutorEvaluationSummaryCard card) {
    if (!active) return;
    _commitToActiveSession(
      [
        ...messages,
        TutorMessage(
          id: _nextMessageId('e'),
          isUser: false,
          text:
              'Mình đã nhận kết quả bài ${card.skill == 'WRITING' ? 'Viết' : 'Đọc phát âm'} của bạn. Bạn có thể bấm nút bên dưới hoặc hỏi thêm về các lỗi cần sửa nhé!',
          evaluationCard: card,
        ),
      ],
      fallbackTitle: card.title,
    );
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  void answerMiniQuiz(String messageId, int questionIndex, int optionIndex) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    if (target.quizAnswers.containsKey(questionIndex)) return;
    final nextAnswers = Map<int, int>.from(target.quizAnswers)
      ..[questionIndex] = optionIndex;
    _mutateMessageAt(
      idx,
      target.copyWith(
        selectedQuizOption: questionIndex == 0
            ? optionIndex
            : target.selectedQuizOption,
        quizAnswers: nextAnswers,
      ),
    );
  }

  void nextMiniQuiz(String messageId) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    final total = target.effectiveQuizzes.length;
    if (target.currentQuizIndex + 1 >= total) return;
    _mutateMessageAt(
      idx,
      target.copyWith(currentQuizIndex: target.currentQuizIndex + 1),
    );
  }

  void answerClozeBlank(String messageId, int blankIndex, int optionIndex) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    if (target.clozeAnswers.containsKey(blankIndex)) return;
    final next = Map<int, int>.from(target.clozeAnswers)
      ..[blankIndex] = optionIndex;
    _mutateMessageAt(idx, target.copyWith(clozeAnswers: next));
  }

  void toggleDeckDraftWord(String messageId, int wordIndex) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    if (target.actionApplied || target.savedDeckName != null) return;
    final next = Set<int>.from(target.excludedDraftWordIndices);
    if (!next.remove(wordIndex)) {
      next.add(wordIndex);
    }
    _mutateMessageAt(idx, target.copyWith(excludedDraftWordIndices: next));
  }

  void markActionCardApplied(String messageId, {String? savedDeckName}) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    _mutateMessageAt(
      idx,
      savedDeckName != null
          ? messages[idx].copyWith(savedDeckName: savedDeckName)
          : messages[idx].copyWith(actionApplied: true),
    );
  }

  void markVocabSaved(String messageId, String deckName) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    _mutateMessageAt(idx, messages[idx].copyWith(savedDeckName: deckName));
  }

  void _mutateMessageAt(int idx, TutorMessage nextMsg) {
    final updated = [
      ...messages.sublist(0, idx),
      nextMsg,
      ...messages.sublist(idx + 1),
    ];
    _updateActiveSessionMessagesInPlace(updated);
    _notify();
    unawaited(_persistAndSyncActiveSession());
  }

  Future<void> setBubbleEnabled(bool enabled) async {
    if (bubbleEnabled == enabled) return;
    bubbleEnabled = enabled;
    _notify();
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_prefsEnabledKey, enabled);
    } catch (_) {}
  }

}
