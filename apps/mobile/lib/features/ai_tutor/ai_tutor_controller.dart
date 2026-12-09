import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../dictionary/offline_dictionary_models.dart';
import '../dictionary/offline_sentence_translator.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_repository.dart';

part 'ai_tutor_controller_flows.dart';
part 'ai_tutor_controller_persistence.dart';

const int _kLargeJsonComputeThreshold = 16 * 1024;

Object? _decodeJsonPayload(String raw) => jsonDecode(raw);

Future<Object?> _decodeJsonMaybeOffMainThread(String raw) async {
  if (raw.length > _kLargeJsonComputeThreshold &&
      !kIsWeb &&
      !Platform.environment.containsKey('FLUTTER_TEST')) {
    return compute(_decodeJsonPayload, raw);
  }
  return jsonDecode(raw);
}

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
    this.offlineDictionary,
    Map<String, TutorChatResult>? wordExplainCache,
  }) : _preferencesLoader =
           preferencesLoader ?? SharedPreferences.getInstance,
       _nowProvider = nowProvider ?? (() => DateTime.now().toUtc()),
       _wordExplainCache = wordExplainCache ?? <String, TutorChatResult>{} {
    if (wordFocus == null) {
      offlineDictionary?.addListener(_handleOfflineDictionaryChanged);
    }
  }

  static const int maxStoredSessions = 30;
  static const int maxStoredMessages = 24;
  static const int maxHistoryTurnsForApi = 6;
  static const int maxInputChars = 500;
  static const int maxSessionTitleChars = 48;


  final AiTutorRepository repository;
  final String accountId;
  final bool Function() isCurrent;
  final Future<SharedPreferences> Function() _preferencesLoader;
  final DateTime Function() _nowProvider;
  final ({String word, String sentence})? wordFocus;
  final String? wordSurfaceKind;
  final String? wordCefr;
  final void Function(int remaining, int limit)? onQuotaChanged;
  final OfflineDictionaryController? offlineDictionary;
  final Map<String, TutorChatResult> _wordExplainCache;
  List<String> _lastRecentLookupSnapshot = const <String>[];

  void _handleOfflineDictionaryChanged() {
    if (!active) return;
    final next = recentDictionaryLookupWords;
    if (!listEquals(_lastRecentLookupSnapshot, next)) {
      _lastRecentLookupSnapshot = next;
      notifyListeners();
    }
  }

  List<String> get recentDictionaryLookupWords {
    final dict = offlineDictionary;
    if (dict == null || dict.recentWords.isEmpty) return const <String>[];
    final seen = <String>{};
    final out = <String>[];
    for (final raw in dict.recentWords) {
      final clean = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (clean.length < 2 || clean.length > 50) continue;
      if (!RegExp(r'[A-Za-z]').hasMatch(clean)) continue;
      if (seen.add(clean.toLowerCase())) {
        out.add(clean);
        if (out.length >= 8) break;
      }
    }
    return out;
  }

  List<TutorSuggestion> get effectiveSuggestions {
    if (wordFocus != null) return suggestions;
    final recent = recentDictionaryLookupWords;
    if (recent.length < 2) return suggestions;
    final sample = recent.take(5).toList();
    final l10n = AppLocalizations.current;
    final recentChip = TutorSuggestion(
      id: 'recent_lookup_drill',
      label: l10n.tr(
        'ai_tutor.suggestions.recentLookupLabel',
        args: {'count': sample.length},
      ),
      prompt: l10n.tr(
        'ai_tutor.suggestions.recentLookupPrompt',
        args: {'words': sample.join(', ')},
      ),
      quickAction: 'FSRS_STORY_DRILL',
    );
    return [recentChip, ...suggestions.where((s) => s.id != recentChip.id)];
  }

  bool get isRoleplayTurn {
    final prevBot = messages.reversed
        .cast<TutorMessage?>()
        .firstWhere((m) => m != null && !m.isUser, orElse: () => null);
    return prevBot?.roleplayCard != null;
  }

  int get inputLimit => maxInputChars;

  AiTutorSyncAndStreamRepository? get _extendedRepo =>
      repository is AiTutorSyncAndStreamRepository
          ? repository as AiTutorSyncAndStreamRepository
          : null;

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
          offlineDictionary: offlineDictionary,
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
  List<TutorBookmarkItem> bookmarks = [];
  String? activeSessionId;
  List<TutorMessage> messages = [];
  List<TutorSuggestion> suggestions = _buildDefaultSuggestions();
  String currentCefr = 'A1';
  int remainingDailyQuota = 30;
  int dailyLimit = 30;
  bool isSending = false;
  bool isStreamingReply = false;
  bool isLoadingSuggestions = false;
  String? errorMessage;

  bool bubbleEnabled = true;
  bool isDockedRight = true;
  bool isEdgeParked = false;
  double yFraction = 1.0;
  String? pendingPracticeSkill;
  bool pendingVocabExplain = false;
  bool pendingLessonRecommend = false;
  bool pendingDeckGenerate = false;
  bool _disposed = false;
  bool _loadedPrefs = false;
  bool _checkedWeeklyDigest = false;
  bool _remoteSynced = false;
  Future<void>? _inFlightRemoteSync;
  int _localSessionMutationSeq = 0;
  int _localActiveSelectionSeq = 0;
  int _localBookmarkMutationSeq = 0;
  bool _clearedSessionsDuringSync = false;
  final Set<String> _locallyMutatedSessionIds = <String>{};
  final Set<String> _locallyDeletedSessionIds = <String>{};
  final Set<String> _locallyUpsertedBookmarkKeys = <String>{};
  final Set<String> _locallyDeletedBookmarkKeys = <String>{};
  int _sessionSeq = 0;
  int _messageSeq = 0;

  static List<TutorSuggestion> _buildDefaultSuggestions() {
    final l10n = AppLocalizations.current;
    return [
      TutorSuggestion(
        id: 'review_yesterday',
        label: l10n.tr('ai_tutor.suggestions.reviewYesterdayLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.reviewYesterdayPrompt'),
        quickAction: 'REVIEW_YESTERDAY',
      ),
      TutorSuggestion(
        id: 'fsrs_story_drill',
        label: l10n.tr('ai_tutor.suggestions.fsrsStoryLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.fsrsStoryPrompt'),
        quickAction: 'FSRS_STORY_DRILL',
      ),
      TutorSuggestion(
        id: 'deck_generate',
        label: l10n.tr('ai_tutor.suggestions.deckGenerateLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.deckGeneratePrompt'),
        quickAction: 'DECK_GENERATE',
      ),
      TutorSuggestion(
        id: 'translate_drill',
        label: l10n.tr('ai_tutor.suggestions.translateDrillLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.translateDrillPrompt'),
        quickAction: 'TRANSLATE_DRILL',
      ),
      TutorSuggestion(
        id: 'text_roleplay',
        label: l10n.tr('ai_tutor.suggestions.textRoleplayLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.textRoleplayPrompt'),
        quickAction: 'TEXT_ROLEPLAY',
      ),
      TutorSuggestion(
        id: 'lesson_recommend',
        label: l10n.tr('ai_tutor.suggestions.lessonRecommendLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.lessonRecommendPrompt'),
        quickAction: 'LESSON_RECOMMEND',
      ),
      TutorSuggestion(
        id: 'vocab_explain',
        label: l10n.tr('ai_tutor.suggestions.vocabExplainLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.vocabExplainPrompt'),
        quickAction: 'VOCAB_EXPLAIN',
      ),
      TutorSuggestion(
        id: 'practice_prompt',
        label: l10n.tr('ai_tutor.suggestions.practicePromptLabel'),
        prompt: l10n.tr('ai_tutor.suggestions.practicePromptPrompt'),
        quickAction: 'PRACTICE_PROMPT',
      ),
    ];
  }

  bool get active => !_disposed && isCurrent();

  String get _prefsEnabledKey => 'ai_tutor.bubble_enabled.$accountId';
  String get _prefsDockedRightKey => 'ai_tutor.docked_right.$accountId';
  String get _prefsEdgeParkedKey => 'ai_tutor.edge_parked.$accountId';
  String get _prefsYFractionKey => 'ai_tutor.y_fraction.$accountId';
  String get _prefsLegacyHistoryKey => 'ai_tutor.history.$accountId';
  String get _prefsSessionsKey => 'ai_tutor.sessions.$accountId';
  String get _prefsBookmarksKey => 'ai_tutor.bookmarks.$accountId';
  String get _prefsActiveSessionKey => 'ai_tutor.active_session.$accountId';
  String get _prefsLastDigestWeekKey => 'ai_tutor.last_digest_week.$accountId';

  bool isBookmarked(String messageKey) =>
      bookmarks.any((b) => b.messageKey == messageKey);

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

      final rawBookmarks = prefs.getString(_prefsBookmarksKey);
      if (rawBookmarks != null && rawBookmarks.isNotEmpty) {
        final decodedBm = await _decodeJsonMaybeOffMainThread(rawBookmarks);
        if (!active) return;
        if (decodedBm is List) {
          bookmarks = decodedBm
              .whereType<Map>()
              .map(
                (e) =>
                    TutorBookmarkItem.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
        }
      }

      final rawSessions = prefs.getString(_prefsSessionsKey);
      if (rawSessions != null && rawSessions.isNotEmpty) {
        final decoded = await _decodeJsonMaybeOffMainThread(rawSessions);
        if (!active) return;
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
        final rawLegacy = prefs.getString(_prefsLegacyHistoryKey);
        if (rawLegacy != null && rawLegacy.isNotEmpty) {
          final decoded = await _decodeJsonMaybeOffMainThread(rawLegacy);
          if (!active) return;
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

  static String computeIsoWeekKey(DateTime now) {
    final vn = now.toUtc().add(const Duration(hours: 7));
    final utcDate = DateTime.utc(vn.year, vn.month, vn.day);
    final dayNum = utcDate.weekday;
    final thursday = utcDate.add(Duration(days: 4 - dayNum));
    final yearStart = DateTime.utc(thursday.year, 1, 1);
    final weekNo = ((thursday.difference(yearStart).inDays + 1) / 7).ceil();
    return '${thursday.year}-W${weekNo.toString().padLeft(2, '0')}';
  }

  Future<void> ensureRemoteSynced() {
    final ext = _extendedRepo;
    if (ext == null || _remoteSynced || !active || wordFocus != null) {
      return Future<void>.value();
    }
    final pending = _inFlightRemoteSync;
    if (pending != null) return pending;
    final task = _syncRemoteStateOnInit();
    _inFlightRemoteSync = task;
    return task.whenComplete(() {
      if (identical(_inFlightRemoteSync, task)) {
        _inFlightRemoteSync = null;
      }
    });
  }

  Future<void> _syncRemoteStateOnInit() async {
    final ext = _extendedRepo;
    if (ext == null || !active || wordFocus != null) return;
    final sessionSeqAtStart = _localSessionMutationSeq;
    final activeSeqAtStart = _localActiveSelectionSeq;
    final bookmarkSeqAtStart = _localBookmarkMutationSeq;
    final initialSessions = List<TutorChatSession>.from(sessions);
    _clearedSessionsDuringSync = false;
    try {
      final results = await Future.wait<Object>([
        initialSessions.isNotEmpty
            ? ext.syncRemoteSessions(initialSessions)
            : ext.fetchRemoteSessions(),
        ext.fetchRemoteBookmarks(),
      ]);
      if (!active) return;

      final remoteSessions = results[0] as List<TutorChatSession>;
      final remoteBookmarks = results[1] as List<TutorBookmarkItem>;
      _remoteSynced = true;

      // Merge bookmarks non-destructively so local add/remove while sync is in
      // flight is never overwritten by a stale remote snapshot.
      final bookmarksMutatedDuringSync =
          _localBookmarkMutationSeq != bookmarkSeqAtStart;
      final mergedBookmarksByKey = <String, TutorBookmarkItem>{};
      for (final item in remoteBookmarks) {
        if (_locallyDeletedBookmarkKeys.contains(item.messageKey)) continue;
        mergedBookmarksByKey[item.messageKey] = item;
      }
      if (bookmarksMutatedDuringSync ||
          _locallyUpsertedBookmarkKeys.isNotEmpty) {
        for (final local in bookmarks) {
          if (_locallyDeletedBookmarkKeys.contains(local.messageKey)) continue;
          if (_locallyUpsertedBookmarkKeys.contains(local.messageKey) ||
              !mergedBookmarksByKey.containsKey(local.messageKey)) {
            mergedBookmarksByKey[local.messageKey] = local;
          }
        }
      }
      bookmarks = mergedBookmarksByKey.values.toList()
        ..sort((a, b) => b.createdAtUtc.compareTo(a.createdAtUtc));
      await _persistBookmarks();

      // Merge sessions non-destructively so chats created, edited, deleted, or
      // cleared while sync is in flight are preserved.
      final sessionsMutatedDuringSync =
          _localSessionMutationSeq != sessionSeqAtStart;
      final activeChangedDuringSync =
          _localActiveSelectionSeq != activeSeqAtStart;
      final clearedDuringSync = _clearedSessionsDuringSync;

      if (!clearedDuringSync && remoteSessions.isNotEmpty) {
        final mergedById = <String, TutorChatSession>{};
        for (final remote in remoteSessions) {
          if (_locallyDeletedSessionIds.contains(remote.id)) continue;
          mergedById[remote.id] = remote;
        }
        if (sessionsMutatedDuringSync || _locallyMutatedSessionIds.isNotEmpty) {
          for (final local in sessions) {
            if (_locallyDeletedSessionIds.contains(local.id)) continue;
            final existing = mergedById[local.id];
            if (existing == null ||
                _locallyMutatedSessionIds.contains(local.id) ||
                local.updatedAtUtc.isAfter(existing.updatedAtUtc) ||
                local.messages.length > existing.messages.length) {
              mergedById[local.id] = local;
            }
          }
        }
        sessions = _normalizeSessions(mergedById.values.toList());
        if (!isSending &&
            !activeChangedDuringSync &&
            !sessionsMutatedDuringSync) {
          if (activeSessionId == null &&
              messages.isEmpty &&
              sessions.isNotEmpty) {
            activeSessionId = sessions.first.id;
            messages = List<TutorMessage>.from(sessions.first.messages);
          } else if (activeSessionId != null) {
            final idx = sessions.indexWhere((s) => s.id == activeSessionId);
            if (idx >= 0) {
              messages = List<TutorMessage>.from(sessions[idx].messages);
            }
          }
        }
        await _persistSessions();

        if (sessionsMutatedDuringSync && sessions.isNotEmpty) {
          unawaited(
            ext
                .syncRemoteSessions(sessions)
                .catchError((Object _) => sessions),
          );
        }
      }
      notifyListeners();
    } catch (_) {
      // Offline / network errors preserve local SWR cache
    }
  }

  Future<void> checkWeeklyDigestOnLaunch() async {
    final ext = _extendedRepo;
    if (ext == null || _checkedWeeklyDigest || !active || wordFocus != null) {
      return;
    }
    _checkedWeeklyDigest = true;
    try {
      final prefs = await _preferencesLoader();
      if (!active) return;
      final expectedWeekKey = computeIsoWeekKey(_nowProvider());
      final seenWeek = prefs.getString(_prefsLastDigestWeekKey);
      if (seenWeek == expectedWeekKey) return;

      final digest = await ext.fetchWeeklyDigest();
      if (!active || digest.weekKey.isEmpty) return;

      if (seenWeek == digest.weekKey) return;
      if (digest.totalMinutes <= 0 &&
          digest.completedLessons <= 0 &&
          !digest.isNew) {
        return;
      }
      await prefs.setString(_prefsLastDigestWeekKey, digest.weekKey);

      final sessionId = 'digest_${digest.weekKey}';
      if (sessions.any((s) => s.id == sessionId)) return;

      final now = _nowProvider().toUtc();
      final l10n = AppLocalizations.current;
      final digestMsg = TutorMessage(
        id: 'd_${digest.weekKey}',
        isUser: false,
        text: l10n.tr(
          'ai_tutor.digest.readyMessage',
          args: {'weekKey': digest.weekKey},
        ),
        weeklyDigestCard: digest,
      );
      final digestSession = TutorChatSession(
        id: sessionId,
        title: l10n.tr(
          'ai_tutor.digest.sessionTitle',
          args: {'weekKey': digest.weekKey},
        ),
        createdAtUtc: now,
        updatedAtUtc: now,
        messages: [digestMsg],
      );
      sessions = _normalizeSessions([digestSession, ...sessions]);
      _localSessionMutationSeq++;
      _locallyMutatedSessionIds.add(digestSession.id);
      _locallyDeletedSessionIds.remove(digestSession.id);
      if (!isSending && messages.isEmpty) {
        activeSessionId = digestSession.id;
        messages = [digestMsg];
        _localActiveSelectionSeq++;
      }
      notifyListeners();
      await _persistSessions();
    } catch (_) {}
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


  void _notify() => notifyListeners();

  Future<void> sendMessage(
    String rawText, {
    String? quickAction,
    String? displayOverride,
    String? attemptId,
    bool forceAi = false,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty || isSending || !active) return;

    final selectedSkill = pendingPracticeSkill;
    final wasVocab = pendingVocabExplain;
    final wasLesson = pendingLessonRecommend;
    final wasDeck = pendingDeckGenerate;
    _resetTransientState();

    // Offline-First: single English word lookup in VOCAB_EXPLAIN flow uses SQLite FTS5 (0 quota)
    if (wordFocus == null &&
        !forceAi &&
        (wasVocab || quickAction == 'VOCAB_EXPLAIN') &&
        _isSimpleSingleWordQuery(text) &&
        offlineDictionary != null &&
        offlineDictionary!.isInstalled) {
      final detail = await offlineDictionary!.lookupWord(text);
      if (!active) return;
      if (detail != null && detail.senses.isNotEmpty) {
        final userMsg = TutorMessage(
          id: _nextMessageId('u'),
          isUser: true,
          text: _clipSafe((displayOverride ?? text).trim(), inputLimit),
        );
        final botMsg = TutorMessage(
          id: _nextMessageId('a'),
          isUser: false,
          isOfflineAnswer: true,
          deepAiFollowUpWord: detail.word,
          text: AppLocalizations.current.tr(
            'ai_tutor.offline.quickLookupReply',
            args: {'word': detail.word},
          ),
          vocabCard: _vocabCardFromDictionaryDetail(detail),
        );
        _commitToActiveSession([...messages, userMsg, botMsg]);
        notifyListeners();
        unawaited(_persistAndSyncActiveSession());
        return;
      }
    }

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
      } else if (wasDeck) {
        effectiveAction = 'DECK_GENERATE';
        apiMessage =
            'Tạo giúp mình bộ 10 từ vựng tiếng Anh chủ đề "$text" phù hợp trình độ $currentCefr kèm nghĩa và câu ví dụ.';
      } else {
        // Carry forward interactive multi-turn Translation or Roleplay mode cleanly!
        final prevBot = messages.reversed
            .cast<TutorMessage?>()
            .firstWhere((m) => m != null && !m.isUser, orElse: () => null);
        if (prevBot?.roleplayCard != null) {
          effectiveAction = 'TEXT_ROLEPLAY';
        } else if (prevBot?.translationCard != null) {
          effectiveAction = 'TRANSLATE_DRILL';
        }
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
              (m.text.trim().isNotEmpty ||
                  m.evaluationCard != null ||
                  m.roleplayCard != null ||
                  m.translationCard != null) &&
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
    isStreamingReply = false;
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

      final recentLookups = focus == null ? recentDictionaryLookupWords : null;
      final extRepo = _extendedRepo;
      if (cachedResult == null && extRepo != null) {
        final streamedOk = await _tryStreamReply(
          extRepo: extRepo,
          clippedApi: clippedApi,
          effectiveAction: effectiveAction,
          historyForApi: historyForApi,
          wordContext: wordContext,
          attemptId: attemptId,
          recentLookupWords: recentLookups,
          sendingSessionId: sendingSessionId,
          cacheKey: cacheKey,
        );
        if (streamedOk) return;
      }

      final rawResult =
          cachedResult ??
          (extRepo != null
              ? await extRepo.sendMessageWithOptions(
                  message: clippedApi,
                  quickAction: effectiveAction,
                  history: historyForApi,
                  wordContext: wordContext,
                  attemptId: attemptId,
                  recentLookupWords: recentLookups,
                )
              : await repository.sendMessage(
                  message: clippedApi,
                  quickAction: effectiveAction,
                  history: historyForApi,
                  wordContext: wordContext,
                ));
      if (!active) return;
      final result = await _enrichResultWithOfflineDictionary(rawResult);
      if (!active) return;
      _finalizeBotResult(
        result: result,
        cachedResult: cachedResult != null,
        cacheKey: cacheKey,
        sendingSessionId: sendingSessionId,
      );
    } catch (e) {
      if (!active) return;
      final fallbackMsg = await _tryBuildOfflineFallback(
        text,
        error: e,
        allowOfflineFallback: !forceAi && focus == null,
      );
      if (!active) return;
      if (fallbackMsg != null) {
        errorMessage = null;
        if (sendingSessionId != null) {
          _appendMessageToSession(sendingSessionId, fallbackMsg);
          unawaited(_persistAndSyncSessionById(sendingSessionId));
        } else {
          messages = _trimStored([...messages, fallbackMsg]);
        }
      } else {
        errorMessage = e is ApiFailure
            ? e.message
            : AppLocalizations.current.tr('ai_tutor.errors.connectFailed');
      }
    } finally {
      if (active) {
        isSending = false;
        isStreamingReply = false;
        notifyListeners();
      }
    }
  }

  Future<bool> _tryStreamReply({
    required AiTutorSyncAndStreamRepository extRepo,
    required String clippedApi,
    required String? effectiveAction,
    required List<Map<String, String>> historyForApi,
    required Map<String, dynamic>? wordContext,
    required String? attemptId,
    required List<String>? recentLookupWords,
    required String? sendingSessionId,
    required String? cacheKey,
  }) async {
    final streamMsgId = _nextMessageId('a');
    var hasEmittedAnyDelta = false;
    var accumulated = '';
    TutorChatResult? finalResult;

    try {
      await for (final event in extRepo.streamMessage(
        message: clippedApi,
        quickAction: effectiveAction,
        history: historyForApi,
        wordContext: wordContext,
        attemptId: attemptId,
        recentLookupWords: recentLookupWords,
      )) {
        if (!active) return true;
        if (event.isDelta) {
          accumulated += event.delta!;
          final draftBot = TutorMessage(
            id: streamMsgId,
            isUser: false,
            text: accumulated,
            isStreaming: true,
          );
          if (!hasEmittedAnyDelta) {
            hasEmittedAnyDelta = true;
            isStreamingReply = true;
            if (sendingSessionId != null) {
              _appendMessageToSession(sendingSessionId, draftBot);
            } else {
              messages = _trimStored([...messages, draftBot]);
            }
          } else {
            _replaceMessageInSession(sendingSessionId, streamMsgId, draftBot);
          }
          notifyListeners();
        } else if (event.finalResult != null) {
          finalResult = event.finalResult!;
        }
      }
    } on ApiFailure catch (e) {
      // Rate-limit / quota / auth errors must surface immediately without double-calling chat
      if (e.status != null && e.status! >= 400 && e.status! < 500) {
        rethrow;
      }
      if (!hasEmittedAnyDelta) return false;
      rethrow;
    } catch (_) {
      if (!hasEmittedAnyDelta) return false;
      rethrow;
    }

    if (finalResult == null) {
      return false;
    }

    final enriched = await _enrichResultWithOfflineDictionary(finalResult);
    if (!active) return true;

    _finalizeBotResult(
      result: enriched,
      cachedResult: false,
      cacheKey: cacheKey,
      sendingSessionId: sendingSessionId,
      existingBotMessageId: hasEmittedAnyDelta ? streamMsgId : null,
    );
    return true;
  }


  @override
  void dispose() {
    _disposed = true;
    if (wordFocus == null) {
      offlineDictionary?.removeListener(_handleOfflineDictionaryChanged);
      _wordExplainCache.clear();
    }
    super.dispose();
  }
}
