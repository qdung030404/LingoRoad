part of 'ai_tutor_controller.dart';

final RegExp _simpleEnglishWordRe = RegExp(
    r"^[A-Za-z][A-Za-z'-]{1,35}(?:\s+[A-Za-z][A-Za-z'-]{1,20})?$",
  );

const int _maxWordExplainCacheEntries = 50;

extension AiTutorControllerPersistence on AiTutorController {
  bool _isSimpleSingleWordQuery(String text) {
    final clean = text.trim();
    if (clean.isEmpty || looksLikeSentenceQuery(clean)) return false;
    if (hasVietnameseDiacritics(clean)) return false;
    return _simpleEnglishWordRe.hasMatch(clean);
  }

  TutorVocabCard _vocabCardFromDictionaryDetail(DictionaryWordDetail detail) {
    final meaningVi = detail.senses
        .take(3)
        .map((s) => s.definition.trim())
        .where((s) => s.isNotEmpty)
        .join('; ');
    DictionarySense? exampleSense;
    for (final s in detail.senses) {
      if (s.exampleEn.trim().isNotEmpty) {
        exampleSense = s;
        break;
      }
    }
    return TutorVocabCard(
      word: detail.word,
      phonetic: detail.phonetic,
      partOfSpeech: detail.partOfSpeech,
      cefr: currentCefr,
      meaningVi: meaningVi.isNotEmpty
          ? meaningVi
          : AppLocalizations.current.tr('ai_tutor.offline.seeDictionaryDetail'),
      exampleEn: exampleSense?.exampleEn.trim() ?? '',
      exampleVi: exampleSense?.exampleVi.trim() ?? '',
    );
  }

  Future<TutorChatResult> _enrichResultWithOfflineDictionary(
    TutorChatResult result,
  ) async {
    final dict = offlineDictionary;
    if (dict == null || !dict.isInstalled) return result;

    TutorVocabCard? nextVocab = result.vocabCard;
    if (nextVocab != null &&
        (nextVocab.phonetic.trim().isEmpty ||
            nextVocab.partOfSpeech.trim().isEmpty)) {
      final detail = await dict.lookupWord(nextVocab.word, recordHistory: false);
      if (detail != null) {
        nextVocab = nextVocab.copyWith(
          phonetic: nextVocab.phonetic.trim().isNotEmpty
              ? nextVocab.phonetic
              : detail.phonetic,
          partOfSpeech: nextVocab.partOfSpeech.trim().isNotEmpty
              ? nextVocab.partOfSpeech
              : detail.partOfSpeech,
        );
      }
    }

    TutorDeckDraftCard? nextDeck = result.deckDraftCard;
    if (nextDeck != null && nextDeck.words.isNotEmpty) {
      var mutated = false;
      final enrichedWords = <TutorVocabCard>[];
      for (final w in nextDeck.words) {
        if (w.phonetic.trim().isEmpty || w.partOfSpeech.trim().isEmpty) {
          final detail = await dict.lookupWord(w.word, recordHistory: false);
          if (detail != null &&
              (detail.phonetic.trim().isNotEmpty ||
                  detail.partOfSpeech.trim().isNotEmpty)) {
            mutated = true;
            enrichedWords.add(
              w.copyWith(
                phonetic: w.phonetic.trim().isNotEmpty
                    ? w.phonetic
                    : detail.phonetic,
                partOfSpeech: w.partOfSpeech.trim().isNotEmpty
                    ? w.partOfSpeech
                    : detail.partOfSpeech,
              ),
            );
            continue;
          }
        }
        enrichedWords.add(w);
      }
      if (mutated) {
        nextDeck = TutorDeckDraftCard(
          deckName: nextDeck.deckName,
          cefr: nextDeck.cefr,
          words: enrichedWords,
        );
      }
    }

    if (identical(nextVocab, result.vocabCard) &&
        identical(nextDeck, result.deckDraftCard)) {
      return result;
    }

    return TutorChatResult(
      status: result.status,
      replyVi: result.replyVi,
      remainingDailyQuota: result.remainingDailyQuota,
      vocabCard: nextVocab,
      lessonCard: result.lessonCard,
      miniQuiz: result.miniQuiz,
      miniQuizzes: result.miniQuizzes,
      practicePromptCard: result.practicePromptCard,
      deckDraftCard: nextDeck,
      scheduleActionCard: result.scheduleActionCard,
      clozeStoryCard: result.clozeStoryCard,
      translationCard: result.translationCard,
      roleplayCard: result.roleplayCard,
    );
  }

  Future<TutorMessage?> _tryBuildOfflineFallback(
    String userText, {
    required Object error,
    required bool allowOfflineFallback,
  }) async {
    final dict = offlineDictionary;
    if (!allowOfflineFallback || dict == null) return null;

    final isQuotaExhausted = error is ApiFailure && error.status == 429;
    final isNetworkOrServerDown =
        error is! ApiFailure || error.status == null || error.status! >= 502;
    if (!isQuotaExhausted && !isNetworkOrServerDown) return null;

    final l10n = AppLocalizations.current;
    final reasonPrefix = isQuotaExhausted
        ? l10n.tr('ai_tutor.offline.fallbackQuotaExhausted')
        : l10n.tr('ai_tutor.offline.fallbackServerDown');

    if (!looksLikeSentenceQuery(userText) && dict.isInstalled) {
      var detail = await dict.lookupWord(userText);
      if (detail == null) {
        final hits = await dict.search(
          userText,
          direction: DictionaryDirection.auto,
          limit: 1,
        );
        if (hits.isNotEmpty) {
          detail = await dict.lookupWord(hits.first.word);
        }
      }
      if (detail != null && detail.senses.isNotEmpty) {
        return TutorMessage(
          id: _nextMessageId('a'),
          isUser: false,
          isOfflineAnswer: true,
          deepAiFollowUpWord: isQuotaExhausted ? null : detail.word,
          text: l10n.tr(
            'ai_tutor.offline.fallbackLookupWord',
            args: {'reason': reasonPrefix, 'word': detail.word},
          ),
          vocabCard: _vocabCardFromDictionaryDetail(detail),
        );
      }
    }

    if (dict.sentenceModelReady) {
      try {
        final translated = await dict.translateSentence(
          userText,
          direction: DictionaryDirection.auto,
        );
        if (translated.translatedText.trim().isNotEmpty) {
          final dirLabel =
              translated.resolvedDirection == DictionaryDirection.viToEn
                  ? l10n.tr('ai_tutor.offline.dirViToEn')
                  : l10n.tr('ai_tutor.offline.dirEnToVi');
          return TutorMessage(
            id: _nextMessageId('a'),
            isUser: false,
            isOfflineAnswer: true,
            text: l10n.tr(
              'ai_tutor.offline.fallbackTranslation',
              args: {
                'reason': reasonPrefix,
                'direction': dirLabel,
                'text': translated.translatedText,
              },
            ),
          );
        }
      } catch (_) {}
    }
    return null;
  }

  void _finalizeBotResult({
    required TutorChatResult result,
    required bool cachedResult,
    required String? cacheKey,
    required String? sendingSessionId,
    String? existingBotMessageId,
  }) {
    final focus = wordFocus;
    if (cacheKey != null && !cachedResult && result.status == 'ok') {
      if (_wordExplainCache.length >= _maxWordExplainCacheEntries) {
        _wordExplainCache.remove(_wordExplainCache.keys.first);
      }
      _wordExplainCache[cacheKey] = result;
    }
    if (!cachedResult && result.remainingDailyQuota != null) {
      remainingDailyQuota = result.remainingDailyQuota!;
      onQuotaChanged?.call(remainingDailyQuota, dailyLimit);
    }
    final botMsg = TutorMessage(
      id: existingBotMessageId ?? _nextMessageId('a'),
      isUser: false,
      text: result.replyVi,
      isRefused: result.status == 'refused',
      isStreaming: false,
      vocabCard: result.vocabCard,
      lessonCard: focus == null ? result.lessonCard : null,
      miniQuiz: focus == null ? result.miniQuiz : null,
      miniQuizzes: focus == null ? result.miniQuizzes : const [],
      practicePromptCard: focus == null ? result.practicePromptCard : null,
      deckDraftCard: focus == null ? result.deckDraftCard : null,
      scheduleActionCard: focus == null ? result.scheduleActionCard : null,
      clozeStoryCard: focus == null ? result.clozeStoryCard : null,
      translationCard: focus == null ? result.translationCard : null,
      roleplayCard: focus == null ? result.roleplayCard : null,
    );
    if (existingBotMessageId != null) {
      _replaceMessageInSession(sendingSessionId, existingBotMessageId, botMsg);
      if (sendingSessionId != null) {
        unawaited(_persistAndSyncSessionById(sendingSessionId));
      }
    } else if (sendingSessionId != null) {
      _appendMessageToSession(sendingSessionId, botMsg);
      unawaited(_persistAndSyncSessionById(sendingSessionId));
    } else {
      messages = _trimStored([...messages, botMsg]);
    }
  }


  Future<void> updateBubblePosition({
    required bool dockedRight,
    required double yFraction,
    bool? edgeParked,
  }) async {
    isDockedRight = dockedRight;
    this.yFraction = yFraction.clamp(0.12, 1.0);
    if (edgeParked != null) {
      isEdgeParked = edgeParked;
    }
    _notify();
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_prefsDockedRightKey, isDockedRight);
      await prefs.setDouble(_prefsYFractionKey, this.yFraction);
      if (edgeParked != null) {
        await prefs.setBool(_prefsEdgeParkedKey, isEdgeParked);
      }
    } catch (_) {}
  }

  void _resetTransientState() {
    pendingPracticeSkill = null;
    pendingVocabExplain = false;
    pendingLessonRecommend = false;
    pendingDeckGenerate = false;
    errorMessage = null;
  }

  String _nextSessionId(DateTime nowUtc) =>
      's_${nowUtc.microsecondsSinceEpoch}_${_sessionSeq++}';

  String _nextMessageId(String prefix) =>
      '${prefix}_${_nowProvider().microsecondsSinceEpoch}_${_messageSeq++}';

  String _commitToActiveSession(
    List<TutorMessage> nextMessages, {
    String? fallbackTitle,
  }) {
    final trimmed = _trimStored(nextMessages);
    if (wordFocus != null) {
      messages = trimmed;
      return '';
    }
    final now = _nowProvider().toUtc();
    messages = trimmed;

    final existingIdx = activeSessionId == null
        ? -1
        : sessions.indexWhere((s) => s.id == activeSessionId);

    if (existingIdx < 0) {
      final newId = _nextSessionId(now);
      final newSession = TutorChatSession(
        id: newId,
        title: _deriveTitle(trimmed, fallbackTitle: fallbackTitle),
        createdAtUtc: now,
        updatedAtUtc: now,
        messages: trimmed,
      );
      activeSessionId = newId;
      _localSessionMutationSeq++;
      _localActiveSelectionSeq++;
      _locallyMutatedSessionIds.add(newId);
      _locallyDeletedSessionIds.remove(newId);
      sessions = _normalizeSessions([newSession, ...sessions]);
      return newId;
    }

    final current = sessions[existingIdx];
    final updatedSession = current.copyWith(
      title: current.title.trim().isEmpty
          ? _deriveTitle(trimmed, fallbackTitle: fallbackTitle)
          : current.title,
      updatedAtUtc: now,
      messages: trimmed,
    );
    final nextList = [
      updatedSession,
      ...sessions.where((s) => s.id != current.id),
    ];
    _localSessionMutationSeq++;
    _localActiveSelectionSeq++;
    _locallyMutatedSessionIds.add(current.id);
    _locallyDeletedSessionIds.remove(current.id);
    sessions = _normalizeSessions(nextList);
    return current.id;
  }

  void _appendMessageToSession(String sessionId, TutorMessage msg) {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final target = sessions[idx];
    final trimmed = _trimStored([...target.messages, msg]);
    final now = _nowProvider().toUtc();
    final updated = target.copyWith(
      updatedAtUtc: now,
      messages: trimmed,
    );
    _localSessionMutationSeq++;
    _locallyMutatedSessionIds.add(sessionId);
    _locallyDeletedSessionIds.remove(sessionId);
    sessions = _normalizeSessions([
      updated,
      ...sessions.where((s) => s.id != sessionId),
    ]);
    if (activeSessionId == sessionId) {
      messages = trimmed;
    }
  }

  void _replaceMessageInSession(
    String? sessionId,
    String messageId,
    TutorMessage replacement,
  ) {
    if (sessionId == null) {
      final mIdx = messages.indexWhere((m) => m.id == messageId);
      if (mIdx >= 0) {
        messages = [
          ...messages.sublist(0, mIdx),
          replacement,
          ...messages.sublist(mIdx + 1),
        ];
      }
      return;
    }
    final sIdx = sessions.indexWhere((s) => s.id == sessionId);
    if (sIdx < 0) return;
    final target = sessions[sIdx];
    final mIdx = target.messages.indexWhere((m) => m.id == messageId);
    final nextMsgs = mIdx >= 0
        ? [
            ...target.messages.sublist(0, mIdx),
            replacement,
            ...target.messages.sublist(mIdx + 1),
          ]
        : _trimStored([...target.messages, replacement]);
    final updated = target.copyWith(
      updatedAtUtc: _nowProvider().toUtc(),
      messages: nextMsgs,
    );
    _localSessionMutationSeq++;
    _locallyMutatedSessionIds.add(sessionId);
    _locallyDeletedSessionIds.remove(sessionId);
    sessions = [
      ...sessions.sublist(0, sIdx),
      updated,
      ...sessions.sublist(sIdx + 1),
    ];
    if (activeSessionId == sessionId) {
      messages = nextMsgs;
    }
  }

  void _updateActiveSessionMessagesInPlace(List<TutorMessage> updated) {
    messages = updated;
    if (wordFocus != null || activeSessionId == null) return;
    final idx = sessions.indexWhere((s) => s.id == activeSessionId);
    if (idx < 0) return;
    _localSessionMutationSeq++;
    _locallyMutatedSessionIds.add(activeSessionId!);
    _locallyDeletedSessionIds.remove(activeSessionId!);
    sessions = [
      ...sessions.sublist(0, idx),
      sessions[idx].copyWith(messages: updated),
      ...sessions.sublist(idx + 1),
    ];
  }

  List<TutorChatSession> _normalizeSessions(List<TutorChatSession> input) {
    final valid = input
        .where((s) => s.id.trim().isNotEmpty && s.messages.isNotEmpty)
        .toList();
    valid.sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
    if (valid.length <= AiTutorController.maxStoredSessions) return valid;
    return valid.sublist(0, AiTutorController.maxStoredSessions);
  }

  String _deriveTitle(
    List<TutorMessage> msgs, {
    String? fallbackTitle,
  }) {
    for (final m in msgs) {
      if (m.isUser && m.text.trim().isNotEmpty) {
        final singleLine = m.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        return _clipSafe(singleLine, AiTutorController.maxSessionTitleChars);
      }
    }
    if (fallbackTitle != null && fallbackTitle.trim().isNotEmpty) {
      return _clipSafe(fallbackTitle.trim(), AiTutorController.maxSessionTitleChars);
    }
    for (final m in msgs) {
      if (m.text.trim().isNotEmpty) {
        final singleLine = m.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        return _clipSafe(singleLine, AiTutorController.maxSessionTitleChars);
      }
    }
    return AppLocalizations.current.tr('ai_tutor.history.newChat');
  }

  String _historyContentForMessage(TutorMessage m) {
    if (m.roleplayCard != null) {
      final rp = m.roleplayCard!;
      return _clipSafe(
        '[Roleplay ${rp.scenarioTitle} - ${rp.aiRole}]: "${rp.aiReplyEn}"',
        800,
      );
    }
    if (m.translationCard != null) {
      final tr = m.translationCard!;
      final next = tr.nextSourceText.trim().isNotEmpty
          ? tr.nextSourceText.trim()
          : tr.sourceText.trim();
      return _clipSafe('[Câu cần dịch sang tiếng Anh]: "$next"', 800);
    }
    final eval = m.evaluationCard;
    if (eval == null) {
      return _clipSafe(m.text, 550);
    }
    final parts = <String>[
      'Kết quả ${eval.skill} (${eval.title} - ${eval.scoreLabel}): ${eval.summaryVi}',
      if (eval.submittedText != null && eval.submittedText!.trim().isNotEmpty)
        'Bài viết của học viên: "${eval.submittedText!.trim()}"',
      if (eval.detailedErrors.isNotEmpty)
        'Các lỗi cụ thể: ${eval.detailedErrors.join(' | ')}'
      else if (eval.highlights.isNotEmpty)
        'Ghi chú: ${eval.highlights.join(' | ')}',
    ];
    return _clipSafe(parts.join('\n'), 1500);
  }

  String _clipSafe(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    var end = maxLength;
    if (end > 0) {
      final lastUnit = value.codeUnitAt(end - 1);
      if (lastUnit >= 0xD800 && lastUnit <= 0xDBFF) {
        end -= 1;
      }
    }
    return value.substring(0, end);
  }

  List<TutorMessage> _trimStored(List<TutorMessage> input) {
    if (input.length <= AiTutorController.maxStoredMessages) return input;
    return input.sublist(input.length - AiTutorController.maxStoredMessages);
  }

  Future<void> _persistAndSyncActiveSession() async {
    await _persistSessions();
    if (activeSessionId != null) {
      await _syncSingleSessionToRemote(activeSessionId!);
    }
  }

  Future<void> _persistAndSyncSessionById(String sessionId) async {
    await _persistSessions();
    await _syncSingleSessionToRemote(sessionId);
  }

  Future<void> _syncSingleSessionToRemote(String sessionId) async {
    final ext = _extendedRepo;
    if (ext == null || !active || wordFocus != null) return;
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    try {
      await ext.syncRemoteSessions([sessions[idx]]);
    } catch (_) {}
  }

  Future<void> _persistSessions() async {
    if (wordFocus != null) return;
    try {
      final prefs = await _preferencesLoader();
      final encoded = jsonEncode(sessions.map((s) => s.toJson()).toList());
      await prefs.setString(_prefsSessionsKey, encoded);
      if (activeSessionId != null) {
        await prefs.setString(_prefsActiveSessionKey, activeSessionId!);
      } else {
        await prefs.remove(_prefsActiveSessionKey);
      }
    } catch (_) {}
  }

  Future<void> _persistBookmarks() async {
    if (wordFocus != null) return;
    try {
      final prefs = await _preferencesLoader();
      final encoded = jsonEncode(bookmarks.map((b) => b.toJson()).toList());
      await prefs.setString(_prefsBookmarksKey, encoded);
    } catch (_) {}
  }

  Future<void> _persistActiveSessionId() async {
    if (wordFocus != null) return;
    try {
      final prefs = await _preferencesLoader();
      if (activeSessionId != null) {
        await prefs.setString(_prefsActiveSessionKey, activeSessionId!);
      } else {
        await prefs.remove(_prefsActiveSessionKey);
      }
    } catch (_) {}
  }
}
