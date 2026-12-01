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
  }) : _preferencesLoader =
           preferencesLoader ?? SharedPreferences.getInstance;

  static const int maxStoredMessages = 24;
  static const int maxHistoryTurnsForApi = 6;
  static const int maxInputChars = 500;

  final AiTutorRepository repository;
  final String accountId;
  final bool Function() isCurrent;
  final Future<SharedPreferences> Function() _preferencesLoader;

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
  double yFraction = 0.72;
  String? pendingPracticeSkill;
  bool pendingVocabExplain = false;
  bool pendingLessonRecommend = false;
  bool _disposed = false;
  bool _loadedPrefs = false;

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
  String get _prefsYFractionKey => 'ai_tutor.y_fraction.$accountId';
  String get _prefsHistoryKey => 'ai_tutor.history.$accountId';

  @override
  void notifyListeners() {
    if (active) super.notifyListeners();
  }

  Future<void> initialize() async {
    if (_loadedPrefs || !active) return;
    _loadedPrefs = true;
    try {
      final prefs = await _preferencesLoader();
      if (!active) return;
      bubbleEnabled = prefs.getBool(_prefsEnabledKey) ?? true;
      isDockedRight = prefs.getBool(_prefsDockedRightKey) ?? true;
      yFraction = (prefs.getDouble(_prefsYFractionKey) ?? 0.72).clamp(
        0.12,
        0.88,
      );
      final rawHistory = prefs.getString(_prefsHistoryKey);
      if (rawHistory != null && rawHistory.isNotEmpty) {
        final decoded = jsonDecode(rawHistory);
        if (decoded is List) {
          messages = decoded
              .whereType<Map>()
              .map(
                (e) => TutorMessage.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
        }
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

  void startVocabExplainFlow() {
    if (isSending || !active) return;
    pendingPracticeSkill = null;
    pendingLessonRecommend = false;
    pendingVocabExplain = true;
    final ts = DateTime.now().microsecondsSinceEpoch;
    messages = _trimStored([
      ...messages,
      TutorMessage(id: 'u_$ts', isUser: true, text: 'Giải thích từ vựng'),
      TutorMessage(
        id: 'a_${ts + 1}',
        isUser: false,
        text:
            'Bạn muốn mình giải thích từ tiếng Anh nào? Hãy gõ từ đó vào ô chat nhé.',
        promptStep: TutorPromptStep.askVocabWord,
      ),
    ]);
    notifyListeners();
    unawaited(_persistHistory());
  }

  void startLessonRecommendFlow() {
    if (isSending || !active) return;
    pendingPracticeSkill = null;
    pendingVocabExplain = false;
    pendingLessonRecommend = true;
    final ts = DateTime.now().microsecondsSinceEpoch;
    messages = _trimStored([
      ...messages,
      TutorMessage(id: 'u_$ts', isUser: true, text: 'Hôm nay nên học gì?'),
      TutorMessage(
        id: 'a_${ts + 1}',
        isUser: false,
        text:
            'Hôm nay bạn muốn tập trung vào kỹ năng nào? Chọn nhanh bên dưới hoặc nhắn chủ đề bạn muốn học nhé.',
        promptStep: TutorPromptStep.chooseLessonSkill,
      ),
    ]);
    notifyListeners();
    unawaited(_persistHistory());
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
    final ts = DateTime.now().microsecondsSinceEpoch;
    messages = _trimStored([
      ...messages,
      TutorMessage(id: 'u_$ts', isUser: true, text: 'Tạo đề Viết / Nói'),
      TutorMessage(
        id: 'a_${ts + 1}',
        isUser: false,
        text: 'Bạn muốn tạo đề luyện kỹ năng nào?',
        promptStep: TutorPromptStep.chooseSkill,
      ),
    ]);
    notifyListeners();
    unawaited(_persistHistory());
  }

  void selectPracticeSkill(String skillCode, String label) {
    if (isSending || !active) return;
    pendingPracticeSkill = skillCode;
    final ts = DateTime.now().microsecondsSinceEpoch;
    messages = _trimStored([
      ...messages,
      TutorMessage(id: 'u_$ts', isUser: true, text: label),
      TutorMessage(
        id: 'a_${ts + 1}',
        isUser: false,
        text:
            'Bạn muốn làm đề về chủ đề gì? Hãy nhắn chủ đề bạn muốn hoặc bấm "Chủ đề ngẫu nhiên" bên dưới nhé.',
        promptStep: TutorPromptStep.chooseTopic,
      ),
    ]);
    notifyListeners();
    unawaited(_persistHistory());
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

    if (quickAction == null) {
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
    final clippedDisplay = _clipSafe(displaySource, maxInputChars);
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
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      isUser: true,
      text: clippedDisplay,
    );
    messages = _trimStored([...messages, userMsg]);
    isSending = true;
    notifyListeners();
    unawaited(_persistHistory());

    try {
      final result = await repository.sendMessage(
        message: clippedApi,
        quickAction: effectiveAction,
        history: historyForApi,
      );
      if (!active) return;
      if (result.remainingDailyQuota != null) {
        remainingDailyQuota = result.remainingDailyQuota!;
      }
      final botMsg = TutorMessage(
        id: 'a_${DateTime.now().microsecondsSinceEpoch}',
        isUser: false,
        text: result.replyVi,
        isRefused: result.status == 'refused',
        vocabCard: result.vocabCard,
        lessonCard: result.lessonCard,
        miniQuiz: result.miniQuiz,
        miniQuizzes: result.miniQuizzes,
        practicePromptCard: result.practicePromptCard,
      );
      messages = _trimStored([...messages, botMsg]);
      unawaited(_persistHistory());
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
    final ts = DateTime.now().microsecondsSinceEpoch;
    messages = _trimStored([
      ...messages,
      TutorMessage(
        id: 'e_$ts',
        isUser: false,
        text:
            'Mình đã nhận kết quả bài ${card.skill == 'WRITING' ? 'Viết' : 'Đọc phát âm'} của bạn. Bạn có thể bấm nút bên dưới hoặc hỏi thêm về các lỗi cần sửa nhé!',
        evaluationCard: card,
      ),
    ]);
    notifyListeners();
    unawaited(_persistHistory());
  }

  void answerMiniQuiz(String messageId, int questionIndex, int optionIndex) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    if (target.quizAnswers.containsKey(questionIndex)) return;
    final nextAnswers = Map<int, int>.from(target.quizAnswers)
      ..[questionIndex] = optionIndex;
    messages = [
      ...messages.sublist(0, idx),
      target.copyWith(
        selectedQuizOption: questionIndex == 0
            ? optionIndex
            : target.selectedQuizOption,
        quizAnswers: nextAnswers,
      ),
      ...messages.sublist(idx + 1),
    ];
    notifyListeners();
    unawaited(_persistHistory());
  }

  void nextMiniQuiz(String messageId) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    final target = messages[idx];
    final total = target.effectiveQuizzes.length;
    if (target.currentQuizIndex + 1 >= total) return;
    messages = [
      ...messages.sublist(0, idx),
      target.copyWith(currentQuizIndex: target.currentQuizIndex + 1),
      ...messages.sublist(idx + 1),
    ];
    notifyListeners();
    unawaited(_persistHistory());
  }

  void markVocabSaved(String messageId, String deckName) {
    if (!active) return;
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    messages = [
      ...messages.sublist(0, idx),
      messages[idx].copyWith(savedDeckName: deckName),
      ...messages.sublist(idx + 1),
    ];
    notifyListeners();
    unawaited(_persistHistory());
  }

  Future<void> clearHistory() async {
    messages = [];
    pendingPracticeSkill = null;
    pendingVocabExplain = false;
    pendingLessonRecommend = false;
    errorMessage = null;
    notifyListeners();
    try {
      final prefs = await _preferencesLoader();
      await prefs.remove(_prefsHistoryKey);
    } catch (_) {}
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
  }) async {
    isDockedRight = dockedRight;
    this.yFraction = yFraction.clamp(0.12, 0.88);
    notifyListeners();
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_prefsDockedRightKey, isDockedRight);
      await prefs.setDouble(_prefsYFractionKey, this.yFraction);
    } catch (_) {}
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

  Future<void> _persistHistory() async {
    try {
      final prefs = await _preferencesLoader();
      final encoded = jsonEncode(messages.map((m) => m.toJson()).toList());
      await prefs.setString(_prefsHistoryKey, encoded);
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
