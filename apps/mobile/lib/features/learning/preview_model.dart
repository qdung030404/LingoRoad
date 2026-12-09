import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/l10n/app_localizations.dart';
import 'writing_evaluation_service.dart';

/// Isolated, local preview data. Never writes assessment or account records.
class PreviewModel extends ChangeNotifier {
  PreviewModel({
    String? accountId,
    int initialDailyMinutes = 10,
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _prefix = accountId == null ? prefix : '${prefix}user.$accountId.',
       dailyMinutes = initialDailyMinutes,
       _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;
  static const prefix = 'lingoroad.uiPreview.';
  final String _prefix;
  final Future<SharedPreferences> Function() _preferencesLoader;
  int dailyMinutes;
  Set<String> focus = {'Đọc: Ngữ pháp', 'Nghe'};
  Set<String> completed = {};
  final drafts = ['', ''];
  final Map<String, String> itemDrafts = {};
  final Map<String, double> itemScores = {};
  final Map<String, WritingEvaluationResult> itemEvaluations = {};
  final Map<String, List<WritingSubmissionRecord>> itemSubmissions = {};
  final Set<String> hiddenWritingHistoryKeys = {};
  static const int _maxSubmissionsPerTopic = 20;
  SharedPreferences? _prefs;
  Future<void>? _restoring;
  bool _restored = false;
  bool _disposed = false;

  bool get isRestored => _restored;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> ensureRestored() {
    if (_restored) return Future.value();
    return _restoring ??= _restoreInternal();
  }

  Future<void> restore() {
    if (_restoring != null) return _restoring!;
    _restored = false;
    final future = _restoreInternal();
    _restoring = future;
    return future;
  }

  Future<void> _restoreInternal() async {
    try {
      final prefs = await _preferencesLoader();
      _prefs = prefs;
      dailyMinutes = prefs.getInt('${_prefix}minutes') ?? dailyMinutes;
      focus = (prefs.getStringList('${_prefix}focus') ?? focus.toList())
          .toSet();
      completed = (prefs.getStringList('${_prefix}completed') ?? []).toSet();
      hiddenWritingHistoryKeys
        ..clear()
        ..addAll(
          (prefs.getStringList('${_prefix}hidden_writing_history') ?? const [])
              .map((k) => k.trim())
              .where((k) => k.isNotEmpty),
        );
      for (var i = 0; i < 2; i++) {
        drafts[i] = prefs.getString('${_prefix}draft$i') ?? '';
      }
      final allKeys = prefs.getKeys();
      for (final k in allKeys) {
        if (k.startsWith('${_prefix}draft_')) {
          final itemId = k.replaceFirst('${_prefix}draft_', '');
          itemDrafts[itemId] = prefs.getString(k) ?? '';
        } else if (k.startsWith('${_prefix}score_')) {
          final itemId = k.replaceFirst('${_prefix}score_', '');
          itemScores[itemId] = prefs.getDouble(k) ?? 0.0;
        } else if (k.startsWith('${_prefix}eval_')) {
          final itemId = k.replaceFirst('${_prefix}eval_', '');
          final jsonStr = prefs.getString(k);
          if (jsonStr != null && jsonStr.isNotEmpty) {
            try {
              itemEvaluations[itemId] = WritingEvaluationResult.fromJson(
                jsonDecode(jsonStr) as Map<String, dynamic>,
              );
            } catch (_) {}
          }
        } else if (k.startsWith('${_prefix}subs_')) {
          final itemId = k.replaceFirst('${_prefix}subs_', '');
          final jsonStr = prefs.getString(k);
          if (jsonStr != null && jsonStr.isNotEmpty) {
            try {
              final decoded = jsonDecode(jsonStr);
              if (decoded is List) {
                final parsed = decoded
                    .whereType<Map>()
                    .map(
                      (m) => WritingSubmissionRecord.fromJson(
                        Map<String, dynamic>.from(m),
                      ),
                    )
                    .toList()
                  ..sort((a, b) => b.attemptNumber.compareTo(a.attemptNumber));
                if (parsed.isNotEmpty) {
                  itemSubmissions[itemId] = parsed;
                }
              }
            } catch (_) {}
          }
        }
      }
      _restored = true;
      notifyListeners();
    } finally {
      _restoring = null;
    }
  }

  WritingEvaluationResult? getEvaluation(String key) {
    if (itemEvaluations.containsKey(key)) {
      return itemEvaluations[key];
    }
    final score = itemScores[key];
    if (score != null && score > 0) {
      final safeScore = (score / 2.0).clamp(1.0, 5.0);
      final cefr = score >= 9.5
          ? 'C2'
          : score >= 8.5
          ? 'C1'
          : score > 6.5
          ? 'B2'
          : score >= 5.0
          ? 'B1'
          : score >= 3.0
          ? 'A2'
          : 'A1';
      final status = score >= 8.5
          ? LevelEvaluationStatus.exceedsExpectations
          : score >= 6.0
          ? LevelEvaluationStatus.meetsExpectations
          : LevelEvaluationStatus.needsImprovement;
      return WritingEvaluationResult(
        levelEvaluation: LevelEvaluation(
          status: status,
          summaryVi: AppLocalizations.current.tr(
            'learning.preview.evalSummary',
            args: <String, Object?>{'cefr': cefr},
          ),
          encouragementVi: AppLocalizations.current.tr(
            'learning.preview.evalEncouragement',
          ),
        ),
        scores: WritingScores(
          content: safeScore,
          communicativeAchievement: safeScore,
          organisation: safeScore,
          language: safeScore,
        ),
        scaledScore10: score,
        estimatedCefr: cefr,
        feedback: const [],
        overallCommentVi: AppLocalizations.current.tr(
          'learning.preview.evalOverallComment',
        ),
      );
    }
    return null;
  }

  bool isWritingHistoryHidden(Iterable<String> keys) {
    final normalized = keys
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList(growable: false);
    if (normalized.isEmpty) return false;
    return normalized.every(hiddenWritingHistoryKeys.contains);
  }

  Future<void> _unhideWritingKeys(Iterable<String> keys) async {
    var changed = false;
    for (final raw in keys) {
      final k = raw.trim();
      if (k.isNotEmpty && hiddenWritingHistoryKeys.remove(k)) {
        changed = true;
      }
    }
    if (changed) {
      await _prefs?.setStringList(
        '${_prefix}hidden_writing_history',
        hiddenWritingHistoryKeys.toList(),
      );
    }
  }

  Future<void> unhideWritingHistory(Iterable<String> keys) async {
    await ensureRestored();
    final before = hiddenWritingHistoryKeys.length;
    await _unhideWritingKeys(keys);
    if (hiddenWritingHistoryKeys.length != before) {
      notifyListeners();
    }
  }

  Future<void> hideWritingHistoryEntries(
    List<
      ({
        List<String> candidateKeys,
        bool completed,
        int? legacyDraftIndex,
      })
    >
    entries,
  ) async {
    await ensureRestored();
    if (entries.isEmpty) return;
    var hiddenChanged = false;
    final prefs = _prefs;
    for (final entry in entries) {
      final keys = entry.candidateKeys
          .map((k) => k.trim())
          .where((k) => k.isNotEmpty)
          .toSet();
      if (entry.completed) {
        for (final k in keys) {
          if (hiddenWritingHistoryKeys.add(k)) {
            hiddenChanged = true;
          }
        }
      } else {
        for (final k in keys) {
          itemDrafts.remove(k);
          await prefs?.remove('${_prefix}draft_$k');
        }
        final legacyIdx = entry.legacyDraftIndex;
        if (legacyIdx != null && legacyIdx >= 0 && legacyIdx < drafts.length) {
          drafts[legacyIdx] = '';
          await prefs?.remove('${_prefix}draft$legacyIdx');
        }
      }
    }
    if (hiddenChanged) {
      await prefs?.setStringList(
        '${_prefix}hidden_writing_history',
        hiddenWritingHistoryKeys.toList(),
      );
    }
    notifyListeners();
  }

  Future<void> saveEvaluation(
    String key,
    WritingEvaluationResult result,
  ) async {
    await ensureRestored();
    itemEvaluations[key] = result;
    await _prefs?.setString('${_prefix}eval_$key', jsonEncode(result.toJson()));
    await _unhideWritingKeys([key]);
    notifyListeners();
  }

  Future<void> clearEvaluation(String key, [int? fallbackIndex]) async {
    await ensureRestored();
    await _preserveLegacySubmission(key, fallbackIndex);
    itemEvaluations.remove(key);
    await _prefs?.remove('${_prefix}eval_$key');
    notifyListeners();
  }

  List<WritingSubmissionRecord> getSubmissions(
    String key, [
    int? fallbackIndex,
  ]) {
    final existing = itemSubmissions[key];
    if (existing != null && existing.isNotEmpty) {
      return List.unmodifiable(existing);
    }
    final legacy = _legacySubmission(key, fallbackIndex);
    return legacy == null ? const [] : List.unmodifiable([legacy]);
  }

  WritingSubmissionRecord? _legacySubmission(String key, int? fallbackIndex) {
    final evaluation = itemEvaluations[key];
    if (evaluation == null) return null;
    return WritingSubmissionRecord(
      id: '$key-legacy-1',
      attemptNumber: 1,
      submittedAt: DateTime.fromMillisecondsSinceEpoch(0),
      essay: getDraft(key, fallbackIndex),
      evaluation: evaluation,
    );
  }

  Future<void> _preserveLegacySubmission(String key, [int? fallbackIndex]) async {
    if (itemSubmissions[key]?.isNotEmpty ?? false) return;
    final legacy = _legacySubmission(key, fallbackIndex);
    if (legacy != null) await _persistSubmissions(key, [legacy]);
  }

  Future<void> _persistSubmissions(
    String key,
    List<WritingSubmissionRecord> submissions,
  ) async {
    itemSubmissions[key] = submissions;
    await _prefs?.setString(
      '${_prefix}subs_$key',
      jsonEncode(submissions.map((record) => record.toJson()).toList()),
    );
  }

  Future<WritingSubmissionRecord> addSubmission(
    String key, {
    required String essay,
    required WritingEvaluationResult evaluation,
    DateTime? submittedAt,
  }) async {
    await ensureRestored();
    final normalizedEssay = essay.trim();
    final current = List<WritingSubmissionRecord>.of(
      itemSubmissions[key] ?? const [],
    );
    if (current.isEmpty) {
      final legacy = _legacySubmission(key, null);
      if (legacy != null && legacy.essay.trim() != normalizedEssay) {
        current.add(legacy);
      }
    }

    var maxAttempt = 0;
    for (final entry in current) {
      if (entry.attemptNumber > maxAttempt) {
        maxAttempt = entry.attemptNumber;
      }
    }
    final nextAttempt = maxAttempt + 1;
    final timestamp = submittedAt ?? DateTime.now();
    final record = WritingSubmissionRecord(
      id: '$key-$nextAttempt-${timestamp.microsecondsSinceEpoch}',
      attemptNumber: nextAttempt,
      submittedAt: timestamp,
      essay: normalizedEssay,
      evaluation: evaluation,
    );

    current.insert(0, record);
    if (current.length > _maxSubmissionsPerTopic) {
      current.removeRange(_maxSubmissionsPerTopic, current.length);
    }

    await _persistSubmissions(key, current);
    await _unhideWritingKeys([key]);
    notifyListeners();
    return record;
  }

  double getScore(String key, [int? fallbackIndex]) {
    if (itemScores.containsKey(key)) {
      return itemScores[key]!;
    }
    if (fallbackIndex != null &&
        fallbackIndex >= 0 &&
        fallbackIndex < drafts.length) {
      final fallbackKey = '${_prefix}score$fallbackIndex';
      if (_prefs?.containsKey(fallbackKey) ?? false) {
        return _prefs!.getDouble(fallbackKey) ?? 0.0;
      }
    }
    return 0.0;
  }

  Future<void> saveScore(String key, double score, [int? fallbackIndex]) async {
    await ensureRestored();
    itemScores[key] = score;
    await _prefs?.setDouble('${_prefix}score_$key', score);
    if (fallbackIndex != null && fallbackIndex >= 0) {
      await _prefs?.setDouble('${_prefix}score$fallbackIndex', score);
    }
    await _unhideWritingKeys([key]);
    notifyListeners();
  }

  String getDraft(String key, [int? fallbackIndex]) {
    final savedDraft = itemDrafts[key];
    if (savedDraft != null) return savedDraft;
    if (fallbackIndex != null &&
        fallbackIndex >= 0 &&
        fallbackIndex < drafts.length) {
      return drafts[fallbackIndex];
    }
    return '';
  }

  Future<void> saveItemDraft(
    String key,
    String text, [
    int? fallbackIndex,
  ]) async {
    await ensureRestored();
    final legacySave = _preserveLegacySubmission(key, fallbackIndex);
    itemDrafts[key] = text;
    final hasFallback =
        fallbackIndex != null &&
        fallbackIndex >= 0 &&
        fallbackIndex < drafts.length;
    if (hasFallback) drafts[fallbackIndex] = text;

    final prefs = _prefs;
    await Future.wait([
      legacySave,
      if (prefs != null) ...[
        prefs.setString('${_prefix}draft_$key', text),
        if (hasFallback) prefs.setString('${_prefix}draft$fallbackIndex', text),
      ],
      if (text.trim().isNotEmpty) _unhideWritingKeys([key]),
    ]);
    notifyListeners();
  }

  void setDailyMinutes(int minutes) {
    if (dailyMinutes == minutes) return;
    dailyMinutes = minutes;
    notifyListeners();
  }

  Future<void> savePlan(int minutes, Set<String> skills) async {
    if (![5, 10, 20].contains(minutes) || skills.isEmpty) return;
    await ensureRestored();
    dailyMinutes = minutes;
    focus = Set.of(skills);
    await _prefs?.setInt('${_prefix}minutes', minutes);
    await _prefs?.setStringList('${_prefix}focus', skills.toList());
    notifyListeners();
  }

  Future<void> saveDraft(int index, String text) async {
    await ensureRestored();
    drafts[index] = text;
    await _prefs?.setString('${_prefix}draft$index', text);
    notifyListeners();
  }

  Future<void> finish(String lesson) async {
    await ensureRestored();
    completed.add(lesson);
    await _prefs?.setStringList('${_prefix}completed', completed.toList());
    notifyListeners();
  }
}

enum PracticeSkill { listening, reading, writing, speaking }

extension PracticeDetails on PracticeSkill {
  String get label => AppLocalizations.current.tr(
    const [
      'learning.preview.skillListeningLabel',
      'learning.preview.skillReadingLabel',
      'learning.preview.skillWritingLabel',
      'learning.preview.skillSpeakingLabel',
    ][index],
  );
  String get source =>
      ['listen-intro', 'read-intro', 'write-intro', 'speak-intro'][index];
  String get title => [
    'Greetings and Introductions',
    'Everyday Introductions',
    'Write About Yourself',
    'Introduce Yourself',
  ][index];
  String get description => AppLocalizations.current.tr(
    const [
      'learning.preview.skillListeningDesc',
      'learning.preview.skillReadingDesc',
      'learning.preview.skillWritingDesc',
      'learning.preview.skillSpeakingDesc',
    ][index],
  );
}

const sampleWriting = [
  'Dear Hotel Receptionist, My name is Nam and I stayed in room 302 last weekend. Unfortunately, I forgot my dark blue jacket in the closet. Could you please check with housekeeping and inform me how I can arrange to get it back? Thank you very much for your assistance.',
  'Nowadays, the debate between working remotely and working in an office has gained widespread attention. On the one hand, remote work offers flexibility and saves commuting time. On the other hand, office environments promote direct communication and team bonding. In my opinion, a hybrid model combining both approaches provides the optimal balance for modern workers.',
];
final _writtenWord = RegExp(r'[\p{L}\p{N}]', unicode: true);
final _wordToken = RegExp(r'\S+');

int wordCount(String value) => _wordToken
    .allMatches(value)
    .where((token) => _writtenWord.hasMatch(token[0]!))
    .length;
