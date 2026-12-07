import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_repository.dart';

class AiTutorController extends ChangeNotifier {
  AiTutorController({
    required this.repository,
    required this.accountId,
    required this.isCurrent,
    Future<SharedPreferences> Function()? preferencesLoader,
    DateTime Function()? nowProvider,
    this.wordFocus,
    this.wordSurfaceKind,
    this.wordCefr,
    this.onQuotaChanged,
    Map<String, TutorChatResult>? wordExplainCache,
  }) : _preferencesLoader =
           preferencesLoader ?? SharedPreferences.getInstance,
       _nowProvider = nowProvider ?? (() => DateTime.now().toUtc()),
       _wordExplainCache = wordExplainCache ?? <String, TutorChatResult>{};

  static const int maxStoredSessions = 10;
  static const int maxStoredMessages = 24;
  static const int maxHistoryTurnsForApi = 6;
  static const int maxInputChars = 500;
  static const int maxSessionTitleChars = 48;
  static const int _maxWordExplainCacheEntries = 50;

  final AiTutorRepository repository;
  final String accountId;
  final bool Function() isCurrent;
  final Future<SharedPreferences> Function() _preferencesLoader;
  final DateTime Function() _nowProvider;
  final ({String word, String sentence})? wordFocus;
  final String? wordSurfaceKind;
  final String? wordCefr;
  final void Function(int remaining, int limit)? onQuotaChanged;
  final Map<String, TutorChatResult> _wordExplainCache;

  int get inputLimit => maxInputChars;

  void syncQuota({required int remaining, int? limit}) {
    if (!active) return;
    remainingDailyQuota = remaining;
    if (limit != null) {
      dailyLimit = limit;
    }
    notifyListeners();
  }

  AiTutorController focusOnWord({
    required String word,
    required String sentence,
    String? cefr,
    String? surfaceKind,
    void Function(int remaining, int limit)? onQuotaChanged,
  }) =>
      AiTutorController(
          repository: repository,
          accountId: accountId,
          isCurrent: () => active,
          nowProvider: _nowProvider,
          wordFocus: (word: word, sentence: sentence),
          wordSurfaceKind: surfaceKind,
          wordCefr: cefr ?? currentCefr,
          wordExplainCache: _wordExplainCache,
          onQuotaChanged: (remaining, limit) {
            syncQuota(remaining: remaining, limit: limit);
            onQuotaChanged?.call(remaining, limit);
          },
        )
        ..currentCefr = cefr ?? currentCefr
        ..remainingDailyQuota = remainingDailyQuota
        ..dailyLimit = dailyLimit;

  List<TutorChatSession> sessions = [];
  String? activeSessionId;
  List<TutorMessage> messages = [];
  List<TutorSuggestion> suggestions = _defaultSuggestions;
  String currentCefr = 'A1';
  int remainingDailyQuota = 20;
  int dailyLimit = 20;
  bool isSending = false;
  bool isLoadingSuggestions = false;
  String? errorMessage;

  bool bubbleEnabled = true;
  bool isDockedRight = true;
  bool isEdgeParked = false;
  double yFraction = 1.0;
  String? pendingPracticeSkill;
  bool pendingVocabExplain = false;
  bool pendingLessonRecommend = false;
  bool _disposed = false;
  bool _loadedPrefs = false;
  int _sessionSeq = 0;
  int _messageSeq = 0;

  static const List<TutorSuggestion> _defaultSuggestions = [
    TutorSuggestion(
      id: 'review_yesterday',
      label: 'Ôn bài hôm qua',
      prompt: 'Kiểm tra giúp mình bài đã học hôm trước hoặc từ vựng cần ôn.',
      quickAction: 'REVIEW_YESTERDAY',
    ),
    TutorSuggestion(
      id: 'lesson_recommend',
      label: 'Hôm nay nên học gì?',
      prompt: 'Hôm nay mình nên học bài nào phù hợp với trình độ hiện tại?',
      quickAction: 'LESSON_RECOMMEND',
    ),
    TutorSuggestion(
      id: 'vocab_explain',
      label: 'Giải thích từ vựng',
      prompt: 'Giải thích giúp mình một từ vựng hữu ích theo trình độ hiện tại.',
      quickAction: 'VOCAB_EXPLAIN',
    ),
    TutorSuggestion(
      id: 'practice_prompt',
      label: 'Tạo đề Viết / Nói',
      prompt: 'Tạo đề luyện Viết hoặc Nói phù hợp với trình độ hiện tại.',
      quickAction: 'PRACTICE_PROMPT',
    ),
  ];

  bool get active => !_disposed && isCurrent();

  String get _prefsEnabledKey => 'ai_tutor.bubble_enabled.$accountId';
  String get _prefsDockedRightKey => 'ai_tutor.docked_right.$accountId';
  String get _prefsEdgeParkedKey => 'ai_tutor.edge_parked.$accountId';
  String get _prefsYFractionKey => 'ai_tutor.y_fraction.$accountId';
  String get _prefsLegacyHistoryKey => 'ai_tutor.history.$accountId';
  String get _prefsSessionsKey => 'ai_tutor.sessions.$accountId';
  String get _prefsActiveSessionKey => 'ai_tutor.active_session.$accountId';

  @override
  void notifyListeners() {
    if (active) super.notifyListeners();
  }

  Future<void> initialize() async {
    if (_loadedPrefs || !active || wordFocus != null) return;
    _loadedPrefs = true;
    try {
      final prefs = await _preferencesLoader();
      if (!active) return;
      bubbleEnabled = prefs.getBool(_prefsEnabledKey) ?? true;
      isDockedRight = prefs.getBool(_prefsDockedRightKey) ?? true;
      isEdgeParked = prefs.getBool(_prefsEdgeParkedKey) ?? false;
      yFraction = (prefs.getDouble(_prefsYFractionKey) ?? 1.0).clamp(
        0.12,
        1.0,
      );

      final rawSessions = prefs.getString(_prefsSessionsKey);
      if (rawSessions != null && rawSessions.isNotEmpty) {
        final decoded = jsonDecode(rawSessions);
        if (decoded is List) {
          sessions = _normalizeSessions(
            decoded
                .whereType<Map>()
                .map(
                  (e) => TutorChatSession.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList(),
          );
        }
      } else {
        // Migrate legacy single-thread history into the first session
        final rawLegacy = prefs.getString(_prefsLegacyHistoryKey);
        if (rawLegacy != null && rawLegacy.isNotEmpty) {
          final decoded = jsonDecode(rawLegacy);
          if (decoded is List) {
            final legacyMessages = _trimStored(
              decoded
                  .whereType<Map>()
                  .map(
                    (e) => TutorMessage.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList(),
            );
            if (legacyMessages.isNotEmpty) {
              final now = _nowProvider().toUtc();
              final migrated = TutorChatSession(
                id: _nextSessionId(now),
                title: _deriveTitle(legacyMessages),
                createdAtUtc: now,
                updatedAtUtc: now,
                messages: legacyMessages,
              );
              sessions = [migrated];
              activeSessionId = migrated.id;
              messages = List<TutorMessage>.from(migrated.messages);
              await _persistSessions();
              await prefs.remove(_prefsLegacyHistoryKey);
            }
          }
        }
      }

      if (sessions.isNotEmpty && activeSessionId == null) {
        final savedActiveId = prefs.getString(_prefsActiveSessionKey);
        final matched = savedActiveId == null
            ? null
            : sessions.cast<TutorChatSession?>().firstWhere(
                (s) => s?.id == savedActiveId,
                orElse: () => null,
              );
        final initialSession = matched ?? sessions.first;
        activeSessionId = initialSession.id;
        messages = List<TutorMessage>.from(initialSession.messages);
      }

      notifyListeners();
    } catch (_) {
      // Ignore storage read errors and keep defaults
    }
  }

  Future<void> loadSuggestions() async {
    if (!active || isLoadingSuggestions) return;
    isLoadingSuggestions = true;
    notifyListeners();
    try {
      final result = await repository.fetchSuggestions();
      if (!active) return;
      currentCefr = result.currentCefr;
      remainingDailyQuota = result.remainingDailyQuota;
      dailyLimit = result.dailyLimit;
      if (result.suggestions.isNotEmpty) {
        suggestions = result.suggestions;
      }
    } catch (_) {
      // Keep default quick suggestions if network is unavailable
    } finally {
      if (active) {
        isLoadingSuggestions = false;
        notifyListeners();
      }
    }
  }

  void startNewChat() {
    if (isSending || !active) return;
    activeSessionId = null;
    messages = [];
    _resetTransientState();
    notifyListeners();
    unawaited(_persistActiveSessionId());
  }

  void selectSession(String sessionId) {
    if (isSending || !active) return;
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final selected = sessions[idx];
    activeSessionId = selected.id;
    messages = List<TutorMessage>.from(selected.messages);
    _resetTransientState();
    notifyListeners();
    unawaited(_persistActiveSessionId());
  }

  Future<void> deleteSession(String sessionId) async {
    if (isSending || !active) return;
    final beforeLen = sessions.length;
    sessions = sessions.where((s) => s.id != sessionId).toList();
    if (sessions.length == beforeLen) return;

    if (activeSessionId == sessionId) {
      activeSessionId = null;
      messages = [];
      _resetTransientState();
    }
    notifyListeners();
    await _persistSessions();
  }

  Future<void> clearAllSessions() async {
    if (isSending || !active) return;
    if (wordFocus != null) {
      messages = [];
      _resetTransientState();
      notifyListeners();
      return;
    }
    sessions = [];
    activeSessionId = null;
    messages = [];
    _resetTransientState();
    notifyListeners();
    try {
      final prefs = await _preferencesLoader();
      await prefs.remove(_prefsSessionsKey);
      await prefs.remove(_prefsActiveSessionKey);
      await prefs.remove(_prefsLegacyHistoryKey);
    } catch (_) {}
  }

  Future<void> clearHistory() => clearAllSessions();

  void startVocabExplainFlow() {
    if (isSending || !active) return;
    pendingPracticeSkill = null;
    pendingLessonRecommend = false;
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
    notifyListeners();
    unawaited(_persistSessions());
  }

  void startLessonRecommendFlow() {
    if (isSending || !active) return;
    pendingPracticeSkill = null;
    pendingVocabExplain = false;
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
    notifyListeners();
    unawaited(_persistSessions());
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
    pendingPracticeSkill = null;
    pendingVocabExplain = false;
    pendingLessonRecommend = false;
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
    notifyListeners();
    unawaited(_persistSessions());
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
    notifyListeners();
    unawaited(_persistSessions());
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

  Future<void> sendMessage(
    String rawText, {
    String? quickAction,
    String? displayOverride,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty || isSending || !active) return;

    final selectedSkill = pendingPracticeSkill;
    final wasVocab = pendingVocabExplain;
    final wasLesson = pendingLessonRecommend;
    pendingPracticeSkill = null;
    pendingVocabExplain = false;
    pendingLessonRecommend = false;

    String? effectiveAction = quickAction;
    String apiMessage = text;

    final focus = wordFocus;
    if (focus != null) {
      effectiveAction = quickAction;
      apiMessage = text;
    } else if (quickAction == null) {
      if (selectedSkill != null) {
        effectiveAction = 'PRACTICE_PROMPT';
        apiMessage =
            'Tạo 1 đề luyện $selectedSkill về chủ đề: $text (trình độ $currentCefr).';
      } else if (wasVocab) {
        effectiveAction = 'VOCAB_EXPLAIN';
        apiMessage =
            'Giải thích giúp mình từ "$text" kèm phiên âm, nghĩa tiếng Việt và ví dụ phù hợp trình độ $currentCefr.';
      } else if (wasLesson) {
        effectiveAction = 'LESSON_RECOMMEND';
        apiMessage =
            'Hôm nay mình muốn học về: $text. Hãy gợi ý bài học phù hợp nhất trình độ $currentCefr.';
      }
    }

    final displaySource = (displayOverride ?? text).trim();
    final clippedDisplay = _clipSafe(
      displaySource,
      displayOverride == null ? inputLimit : maxInputChars,
    );
    final clippedApi = _clipSafe(apiMessage, maxInputChars);

    errorMessage = null;
    final historyForApi = messages
        .where(
          (m) =>
              (m.text.trim().isNotEmpty || m.evaluationCard != null) &&
              m.promptStep == TutorPromptStep.none,
        )
        .toList()
        .reversed
        .take(maxHistoryTurnsForApi)
        .toList()
        .reversed
        .map(
          (m) => <String, String>{
            'role': m.isUser ? 'user' : 'assistant',
            'content': _historyContentForMessage(m),
          },
        )
        .toList();

    final userMsg = TutorMessage(
      id: _nextMessageId('u'),
      isUser: true,
      text: clippedDisplay,
    );
    final String? sendingSessionId = focus == null
        ? _commitToActiveSession([...messages, userMsg])
        : null;
    if (focus != null) {
      messages = _trimStored([...messages, userMsg]);
    }
    isSending = true;
    notifyListeners();
    if (focus == null) {
      unawaited(_persistSessions());
    }

    final wordContext = focus == null
        ? null
        : <String, dynamic>{
            'selectedText': _clipSafe(focus.word.trim(), 80),
            if (focus.sentence.trim().isNotEmpty)
              'sentence': _clipSafe(focus.sentence.trim(), 600),
            if (wordSurfaceKind != null && wordSurfaceKind!.trim().isNotEmpty)
              'surfaceKind': wordSurfaceKind!.trim(),
            if ((wordCefr ?? currentCefr).trim().isNotEmpty)
              'cefr': (wordCefr ?? currentCefr).trim(),
          };
    final cacheKey = focus != null && historyForApi.isEmpty
        ? '${focus.word.trim().toLowerCase()}|${focus.sentence.trim()}|${effectiveAction ?? ''}|$clippedApi'
        : null;

    try {
      TutorChatResult? cachedResult;
      if (cacheKey != null) {
        cachedResult = _wordExplainCache.remove(cacheKey);
        if (cachedResult != null) {
          _wordExplainCache[cacheKey] = cachedResult;
        }
      }
      final result =
          cachedResult ??
          await repository.sendMessage(
            message: clippedApi,
            quickAction: effectiveAction,
            history: historyForApi,
            wordContext: wordContext,
          );
      if (!active) return;
      if (cacheKey != null && cachedResult == null && result.status == 'ok') {
        if (_wordExplainCache.length >= _maxWordExplainCacheEntries) {
          _wordExplainCache.remove(_wordExplainCache.keys.first);
        }
        _wordExplainCache[cacheKey] = result;
      }
      if (cachedResult == null && result.remainingDailyQuota != null) {
        remainingDailyQuota = result.remainingDailyQuota!;
        onQuotaChanged?.call(remainingDailyQuota, dailyLimit);
      }
      final botMsg = TutorMessage(
        id: _nextMessageId('a'),
        isUser: false,
        text: result.replyVi,
        isRefused: result.status == 'refused',
        vocabCard: result.vocabCard,
        lessonCard: focus == null ? result.lessonCard : null,
        miniQuiz: focus == null ? result.miniQuiz : null,
        miniQuizzes: focus == null ? result.miniQuizzes : const [],
        practicePromptCard: focus == null ? result.practicePromptCard : null,
      );
      if (sendingSessionId != null) {
        _appendMessageToSession(sendingSessionId, botMsg);
        unawaited(_persistSessions());
      } else {
        messages = _trimStored([...messages, botMsg]);
      }
    } catch (e) {
      if (!active) return;
      errorMessage = e is ApiFailure
          ? e.message
          : 'Không thể kết nối Trợ lý AI. Vui lòng thử lại.';
    } finally {
      if (active) {
        isSending = false;
        notifyListeners();
      }
    }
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
    notifyListeners();
    unawaited(_persistSessions());
  }

  void answerMiniQuiz(String messageId, int questionIndex, int optionIndex) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    if (target.quizAnswers.containsKey(questionIndex)) return;
    final nextAnswers = Map<int, int>.from(target.quizAnswers)
      ..[questionIndex] = optionIndex;
    final updated = [
      ...messages.sublist(0, idx),
      target.copyWith(
        selectedQuizOption: questionIndex == 0
            ? optionIndex
            : target.selectedQuizOption,
        quizAnswers: nextAnswers,
      ),
      ...messages.sublist(idx + 1),
    ];
    _updateActiveSessionMessagesInPlace(updated);
    notifyListeners();
    unawaited(_persistSessions());
  }

  void nextMiniQuiz(String messageId) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    final total = target.effectiveQuizzes.length;
    if (target.currentQuizIndex + 1 >= total) return;
    final updated = [
      ...messages.sublist(0, idx),
      target.copyWith(currentQuizIndex: target.currentQuizIndex + 1),
      ...messages.sublist(idx + 1),
    ];
    _updateActiveSessionMessagesInPlace(updated);
    notifyListeners();
    unawaited(_persistSessions());
  }

  void markVocabSaved(String messageId, String deckName) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final updated = [
      ...messages.sublist(0, idx),
      messages[idx].copyWith(savedDeckName: deckName),
      ...messages.sublist(idx + 1),
    ];
    _updateActiveSessionMessagesInPlace(updated);
    notifyListeners();
    unawaited(_persistSessions());
  }

  Future<void> setBubbleEnabled(bool enabled) async {
    if (bubbleEnabled == enabled) return;
    bubbleEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_prefsEnabledKey, enabled);
    } catch (_) {}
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
    notifyListeners();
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
    sessions = _normalizeSessions([
      updated,
      ...sessions.where((s) => s.id != sessionId),
    ]);
    if (activeSessionId == sessionId) {
      messages = trimmed;
    }
  }

  void _updateActiveSessionMessagesInPlace(List<TutorMessage> updated) {
    messages = updated;
    if (wordFocus != null || activeSessionId == null) return;
    final idx = sessions.indexWhere((s) => s.id == activeSessionId);
    if (idx < 0) return;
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
    if (valid.length <= maxStoredSessions) return valid;
    return valid.sublist(0, maxStoredSessions);
  }

  String _deriveTitle(
    List<TutorMessage> msgs, {
    String? fallbackTitle,
  }) {
    for (final m in msgs) {
      if (m.isUser && m.text.trim().isNotEmpty) {
        final singleLine = m.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        return _clipSafe(singleLine, maxSessionTitleChars);
      }
    }
    if (fallbackTitle != null && fallbackTitle.trim().isNotEmpty) {
      return _clipSafe(fallbackTitle.trim(), maxSessionTitleChars);
    }
    for (final m in msgs) {
      if (m.text.trim().isNotEmpty) {
        final singleLine = m.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        return _clipSafe(singleLine, maxSessionTitleChars);
      }
    }
    return 'Đoạn chat mới';
  }

  String _historyContentForMessage(TutorMessage m) {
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
    if (input.length <= maxStoredMessages) return input;
    return input.sublist(input.length - maxStoredMessages);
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

  @override
  void dispose() {
    _disposed = true;
    if (wordFocus == null) {
      _wordExplainCache.clear();
    }
    super.dispose();
  }
}
