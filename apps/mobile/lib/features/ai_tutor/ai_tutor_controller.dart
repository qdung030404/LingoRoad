import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../dictionary/offline_dictionary_models.dart';
import '../dictionary/offline_sentence_translator.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_repository.dart';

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
    final recentChip = TutorSuggestion(
      id: 'recent_lookup_drill',
      label: 'Ôn ${sample.length} từ vừa tra',
      prompt:
          'Tạo giúp mình 1 đoạn truyện ngắn điền từ để ôn các từ mình vừa tra từ điển gần đây: ${sample.join(', ')}.',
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
  List<TutorSuggestion> suggestions = _defaultSuggestions;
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

  static const List<TutorSuggestion> _defaultSuggestions = [
    TutorSuggestion(
      id: 'review_yesterday',
      label: 'Ôn bài hôm qua',
      prompt: 'Kiểm tra giúp mình bài đã học hôm trước hoặc từ vựng cần ôn.',
      quickAction: 'REVIEW_YESTERDAY',
    ),
    TutorSuggestion(
      id: 'fsrs_story_drill',
      label: 'Ôn từ hay quên (Truyện ngắn)',
      prompt:
          'Tạo giúp mình 1 đoạn truyện ngắn điền từ từ những từ vựng mình hay quên hoặc cần ôn tập.',
      quickAction: 'FSRS_STORY_DRILL',
    ),
    TutorSuggestion(
      id: 'deck_generate',
      label: 'Tạo bộ từ chủ đề',
      prompt: 'Tạo giúp mình một bộ từ vựng theo chủ đề phù hợp trình độ.',
      quickAction: 'DECK_GENERATE',
    ),
    TutorSuggestion(
      id: 'translate_drill',
      label: 'Luyện dịch câu',
      prompt: 'Cho mình 1 câu tiếng Việt sát thực tế để mình luyện dịch sang tiếng Anh.',
      quickAction: 'TRANSLATE_DRILL',
    ),
    TutorSuggestion(
      id: 'text_roleplay',
      label: 'Roleplay nhắn tin',
      prompt: 'Luyện hội thoại nhắn tin tiếng Anh theo tình huống thực tế.',
      quickAction: 'TEXT_ROLEPLAY',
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
      final digestMsg = TutorMessage(
        id: 'd_${digest.weekKey}',
        isUser: false,
        text: 'Tổng kết học tập tuần ${digest.weekKey} của bạn đã sẵn sàng!',
        weeklyDigestCard: digest,
      );
      final digestSession = TutorChatSession(
        id: sessionId,
        title: 'Tổng kết tuần ${digest.weekKey}',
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

  void startNewChat() {
    if (isSending || !active) return;
    _localActiveSelectionSeq++;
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
    _localActiveSelectionSeq++;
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

    _localSessionMutationSeq++;
    _localActiveSelectionSeq++;
    _locallyMutatedSessionIds.remove(sessionId);
    _locallyDeletedSessionIds.add(sessionId);
    if (activeSessionId == sessionId) {
      activeSessionId = null;
      messages = [];
      _resetTransientState();
    }
    notifyListeners();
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
      notifyListeners();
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
    notifyListeners();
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
      notifyListeners();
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
    notifyListeners();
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
            notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
          text:
              'Đã tra nhanh “${detail.word}” từ gói Từ điển ngoại tuyến (0 lượt AI). Bấm bên dưới nếu bạn muốn AI phân tích sâu cách dùng & từ đồng nghĩa nhé.',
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
            : 'Không thể kết nối Trợ lý AI. Vui lòng thử lại.';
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

  static final RegExp _simpleEnglishWordRe = RegExp(
    r"^[A-Za-z][A-Za-z'-]{1,35}(?:\s+[A-Za-z][A-Za-z'-]{1,20})?$",
  );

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
      meaningVi: meaningVi.isNotEmpty ? meaningVi : 'Xem chi tiết từ điển',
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

    final reasonPrefix = isQuotaExhausted
        ? 'Bạn đã dùng hết lượt AI hôm nay — chuyển sang Trợ lý ngoại tuyến (0 lượt AI):'
        : 'Hiện chưa có kết nối máy chủ — chuyển sang Trợ lý ngoại tuyến (0 lượt AI):';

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
          text: '$reasonPrefix\nĐã tra nhanh từ “${detail.word}”.',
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
                  ? 'Việt → Anh'
                  : 'Anh → Việt';
          return TutorMessage(
            id: _nextMessageId('a'),
            isUser: false,
            isOfflineAnswer: true,
            text:
                '$reasonPrefix\nBản dịch ($dirLabel): ${translated.translatedText}',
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
    notifyListeners();
    unawaited(_persistAndSyncActiveSession());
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
    if (input.length <= maxStoredMessages) return input;
    return input.sublist(input.length - maxStoredMessages);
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
