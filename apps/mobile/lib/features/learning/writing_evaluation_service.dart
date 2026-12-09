import 'package:firebase_core/firebase_core.dart' show Firebase;
import '../../core/api/api_client.dart';
import '../../core/auth/auth_identity.dart';
import '../../core/auth/firebase_identity.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';

part 'writing_evaluation_models.dart';
part 'writing_practice_item.dart';
part 'writing_practice_default_items.dart';


/// Tách chuỗi ngữ pháp dạng "Tên chủ điểm tiếng Việt (Công thức / ví dụ tiếng Anh)"
/// thành (title, formula). Nếu không có ngoặc đóng cân bằng ở cuối hoặc phần trước
/// vẫn còn dấu ngoặc rời rạc thì trả về (trimmed, null).
(String title, String? formula) splitWritingGrammarPoint(String raw) {
  final trimmed = raw.trim();
  if (!trimmed.endsWith(')')) {
    return (trimmed, null);
  }
  var depth = 0;
  var openIdx = -1;
  for (var i = trimmed.length - 1; i >= 0; i--) {
    final ch = trimmed[i];
    if (ch == ')') {
      depth++;
    } else if (ch == '(') {
      depth--;
      if (depth == 0) {
        openIdx = i;
        break;
      }
    }
  }
  if (openIdx <= 0 || trimmed[openIdx - 1] != ' ') {
    return (trimmed, null);
  }
  final title = trimmed.substring(0, openIdx).trim();
  final formula = trimmed.substring(openIdx + 1, trimmed.length - 1).trim();
  if (title.isEmpty ||
      formula.isEmpty ||
      title.contains('(') ||
      title.contains(')')) {
    return (trimmed, null);
  }
  return (title, formula);
}


class _ExistingFirebaseIdentity implements AuthIdentity {
  final FirebaseIdentity _delegate = FirebaseIdentity();

  @override
  Future<void> initialize() =>
      Firebase.apps.isEmpty ? Future<void>.value() : _delegate.initialize();

  @override
  bool get signedIn => Firebase.apps.isNotEmpty && _delegate.signedIn;

  @override
  Stream<String?> get userChanges => Firebase.apps.isEmpty
      ? const Stream<String?>.empty()
      : _delegate.userChanges;

  @override
  Future<String?> idToken({bool forceRefresh = false}) => Firebase.apps.isEmpty
      ? Future<String?>.value(null)
      : _delegate.idToken(forceRefresh: forceRefresh);

  @override
  Future<void> authenticate({
    required String email,
    required String password,
    String? name,
  }) => _delegate.authenticate(email: email, password: password, name: name);

  @override
  Future<void> signInWithGoogle() => _delegate.signInWithGoogle();

  @override
  Future<void> resetPassword(String email) => _delegate.resetPassword(email);

  @override
  Future<void> signOut() =>
      Firebase.apps.isEmpty ? Future<void>.value() : _delegate.signOut();
}

class WritingEvaluationService {
  WritingEvaluationService({ApiClient? client})
    : _client = client ?? _defaultClient;

  static final ApiClient _defaultClient = ApiClient(
    config: AppConfig(),
    store: SecureTokenStore(),
    identity: _ExistingFirebaseIdentity(),
  );

  static final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  final ApiClient _client;

  /// Lấy danh sách đề bài viết thực tế từ Ngân hàng đề trong Database
  Future<List<WritingPracticeItem>> fetchWritingItems({
    String? cefrLevel,
  }) async {
    final query = cefrLevel != null ? '?cefrLevel=$cefrLevel' : '';
    final response = await _client.request(
      'GET',
      '/api/v1/assessment/writing/items$query',
      auth: true,
    );
    final rawList = response['items'] as List<dynamic>? ?? [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(WritingPracticeItem.fromJson)
        .toList();
  }

  /// Gửi bài viết sang backend NestJS để AI đánh giá sư phạm theo trình độ và checklist ngữ pháp
  Future<WritingEvaluationResult> evaluateWriting({
    required String taskType,
    required String taskPrompt,
    required String essay,
    String? targetCefr,
    String? itemId,
    List<String>? targetGrammars,
    String? learnerLevel,
  }) async {
    final validItemId = itemId != null && _uuidRegex.hasMatch(itemId.trim())
        ? itemId.trim()
        : null;
    final data = <String, dynamic>{
      'taskType': taskType,
      'taskPrompt': taskPrompt,
      'essay': essay,
      'targetCefr': ?targetCefr,
      'itemId': ?validItemId,
      'targetGrammars': ?targetGrammars,
      'learnerLevel': ?learnerLevel,
    };

    final response = await _client.request(
      'POST',
      '/api/v1/assessment/writing/evaluate',
      data: data,
      auth: true,
      receiveTimeout: const Duration(seconds: 90),
    );

    return WritingEvaluationResult.fromJson(response);
  }
}
