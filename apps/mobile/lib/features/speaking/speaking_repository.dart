import 'dart:math';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';

List<Json> speakingItems(dynamic value) => (value as List? ?? [])
    .map((item) => Map<String, dynamic>.from(item as Map))
    .toList();

bool speakingServiceUnavailable(String? code) => const {
  'azure_quota_exceeded',
  'azure_auth_failed',
  'azure_missing_config',
  'auth_failed',
  'missing_config',
  'speaking_disabled',
}.contains(code);

String speakingErrorMessage(String? code) => switch (code) {
  'azure_quota_exceeded' => AppLocalizations.current.tr(
    'speaking.repository.quotaExceeded',
  ),
  'azure_auth_failed' ||
  'auth_failed' ||
  'azure_missing_config' ||
  'missing_config' => AppLocalizations.current.tr(
    'speaking.repository.missingConfig',
  ),
  'speech_not_recognized' => AppLocalizations.current.tr(
    'speaking.repository.noSpeechRecognized',
  ),
  'audio_silent' => AppLocalizations.current.tr(
    'speaking.repository.audioSilent',
  ),
  'speaking_disabled' => AppLocalizations.current.tr(
    'speaking.repository.speakingDisabled',
  ),
  _ => AppLocalizations.current.tr('speaking.repository.gradingFailed'),
};

String speakingRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String speakingSentence(Json submission) {
  final snapshot = submission['promptSnapshot'];
  if (snapshot is String) return snapshot;
  if (snapshot is Map) return snapshot['text']?.toString() ?? '';
  return submission['text']?.toString() ?? '';
}

enum ConversationVoice { standard, ava, brian }

enum ConversationSpeechRate { normal, slow, fast }

enum ConversationTurnPause { normal, long }

class ConversationSettings {
  const ConversationSettings({
    this.voice = ConversationVoice.standard,
    this.speechRate = ConversationSpeechRate.normal,
    this.turnPause = ConversationTurnPause.normal,
  });

  final ConversationVoice voice;
  final ConversationSpeechRate speechRate;
  final ConversationTurnPause turnPause;

  Json toJson() => {
    'voice': voice.name,
    'speechRate': speechRate.name,
    'turnPause': turnPause.name,
  };
}

abstract class SpeakingRepository {
  Future<Json> conversationTopic(String id) =>
      throw UnsupportedError('Topic preparation unavailable');
  Future<Json> conversationSummary(String id) => conversation(id);
  Future<Json> conversationTranscript(String id) async => {
    'items': (await conversation(id))['turns'] ?? [],
  };
  Future<Json> assessConversationSegments(
    String id,
    String path,
    List<Json> segments,
  ) => assessConversation(id, audioPath: path);
  Future<Json> retryConversationContent(String id) =>
      throw UnsupportedError('Assessment unavailable');
  Future<Json> retryConversationPronunciation(
    String id,
    Uint8List wav,
    List<Json> segments,
  ) => throw UnsupportedError('Pronunciation retry unavailable');
  Future<Json> assessConversation(String id, {String? audioPath}) =>
      throw UnsupportedError('Assessment unavailable');
  Future<String> translateConversationTurn(String id, String itemId) =>
      throw UnsupportedError('Translation unavailable');
  Future<Uint8List> conversationSample(String id, String text) =>
      throw UnsupportedError('Sample speech unavailable');
  Future<Uint8List> speakingSample(String text) =>
      throw UnsupportedError('Sample speech unavailable');
  Future<Json> conversationTopics() async => {
    'enabled': false,
    'items': <Json>[],
  };
  Future<Json> roleplayScenarios() async => {
    'enabled': false,
    'items': <Json>[],
  };
  Future<Json> roleplayScenario(String id) => conversationTopic(id);
  Future<Json> createCustomRoleplay({
    required String prompt,
    String? learnerRole,
    String? aiRole,
    String cefrLevel = 'B1',
    String defaultVoice = 'ava',
  }) => throw UnsupportedError('Custom roleplay unavailable');
  Future<void> deleteCustomRoleplay(String id) =>
      throw UnsupportedError('Custom roleplay delete unavailable');
  Future<Json> conversations({String? cursor}) async => {'items': <Json>[]};
  Future<Json> conversationsForKind({String? cursor, String? kind}) =>
      conversations(cursor: cursor);
  Future<void> hideConversationHistory(List<String> ids) =>
      throw UnsupportedError('Conversation history unavailable');
  Future<Json> createConversation(
    String topicId,
    String requestId, {
    ConversationSettings? settings,
  }) => throw UnsupportedError('Conversation unavailable');
  Future<Json> chooseConversationHistory(String id, {required bool save}) =>
      throw UnsupportedError('Conversation history choice unavailable');
  Future<Json> conversation(String id) =>
      throw UnsupportedError('Conversation unavailable');
  Future<Json> finishConversation(String id) =>
      throw UnsupportedError('Conversation unavailable');
  Uri get conversationSocket =>
      throw UnsupportedError('Conversation unavailable');
  Future<Json> prompts();
  Future<Json> promptsForMode(String mode) => prompts();
  Future<Json> gameProgress() async => {'items': <Json>[]};
  Future<Json> historyForMode({String? cursor, String? mode}) =>
      history(cursor: cursor);
  Future<void> hideSpeakingHistory(List<String> ids) =>
      throw UnsupportedError('Speaking history unavailable');
  Future<Json> create(String promptId, String requestId);
  Future<Json> submission(String id);
  Future<Json> retrySubmissionContent(String id) =>
      throw UnsupportedError("Content retry unavailable");
  Future<Json> upload(String id, String path);
  Future<Json> history({String? cursor});
}

class ApiSpeakingRepository extends SpeakingRepository {
  ApiSpeakingRepository(this.api);
  final ApiClient api;
  Uint8List _decodeSampleAudio(Json response) {
    final encoded = response['audioBase64'];
    if (encoded is! String || encoded.isEmpty || encoded.length > 350000) {
      throw ApiFailure(
        AppLocalizations.current.tr('speaking.repository.sampleUnavailable'),
      );
    }
    return base64Decode(encoded);
  }

  @override
  Future<Uint8List> conversationSample(String id, String text) async {
    final response = await api.request(
      'POST',
      '/speaking/conversations/$id/assessment/sample',
      data: {'text': text},
    );
    return _decodeSampleAudio(response);
  }

  @override
  Future<Uint8List> speakingSample(String text) async {
    final response = await api.request(
      'POST',
      '/speaking/sample',
      data: {'text': text},
    );
    return _decodeSampleAudio(response);
  }

  @override
  Future<Json> conversationTopic(String id) =>
      api.request('GET', '/speaking/conversations/topics/$id');
  @override
  Future<Json> conversationSummary(String id) =>
      api.request('GET', '/speaking/conversations/$id/summary');
  @override
  Future<Json> conversationTranscript(String id) =>
      api.request('GET', '/speaking/conversations/$id/turns');
  @override
  Future<Json> retryConversationContent(String id) =>
      api.request('POST', '/speaking/conversations/$id/assessment/content');
  @override
  Future<Json> retryConversationPronunciation(
    String id,
    Uint8List wav,
    List<Json> segments,
  ) => api.multipartRequest(
    'PUT',
    '/speaking/conversations/$id/assessment/audio?retryPronunciation=true',
    factory: () async => FormData.fromMap({
      'file': MultipartFile.fromBytes(wav, filename: 'conversation.wav'),
      'segments': jsonEncode(segments),
    }),
  );
  @override
  Future<Json> assessConversationSegments(
    String id,
    String path,
    List<Json> segments,
  ) => api.multipartRequest(
    'PUT',
    '/speaking/conversations/$id/assessment/audio',
    factory: () async => FormData.fromMap({
      'file': await MultipartFile.fromFile(path, filename: 'conversation.wav'),
      'segments': jsonEncode(segments),
    }),
  );
  @override
  Future<Json> assessConversation(String id, {String? audioPath}) =>
      audioPath == null
      ? api.request('POST', '/speaking/conversations/$id/assessment')
      : api.multipartRequest(
          'PUT',
          '/speaking/conversations/$id/assessment/audio',
          factory: () async => FormData.fromMap({
            'file': await MultipartFile.fromFile(
              audioPath,
              filename: 'conversation.wav',
            ),
          }),
        );
  @override
  Future<String> translateConversationTurn(String id, String itemId) async {
    final result = await api.request(
      'POST',
      '/speaking/conversations/$id/turns/${Uri.encodeComponent(itemId)}/translation',
    );
    return result['translationVi'] as String;
  }

  @override
  Future<Json> conversationTopics() =>
      api.request('GET', '/speaking/conversations/topics');
  @override
  Future<Json> roleplayScenarios() =>
      api.request('GET', '/speaking/conversations/roleplays');
  @override
  Future<Json> roleplayScenario(String id) =>
      api.request('GET', '/speaking/conversations/roleplays/$id');
  @override
  Future<Json> createCustomRoleplay({
    required String prompt,
    String? learnerRole,
    String? aiRole,
    String cefrLevel = 'B1',
    String defaultVoice = 'ava',
  }) => api.request(
    'POST',
    '/speaking/conversations/roleplays/custom',
    data: {
      'prompt': prompt,
      if (learnerRole != null && learnerRole.trim().isNotEmpty)
        'learnerRole': learnerRole.trim(),
      if (aiRole != null && aiRole.trim().isNotEmpty) 'aiRole': aiRole.trim(),
      'cefrLevel': cefrLevel,
      'defaultVoice': defaultVoice,
    },
  );
  @override
  Future<void> deleteCustomRoleplay(String id) async {
    await api.request(
      'POST',
      '/speaking/conversations/roleplays/custom/$id/delete',
    );
  }
  @override
  Future<Json> conversations({String? cursor}) => api.request(
    'GET',
    '/speaking/conversations${cursor == null ? '' : '?cursor=$cursor'}',
  );
  @override
  Future<Json> conversationsForKind({String? cursor, String? kind}) {
    final query = Uri(
      queryParameters: {'cursor': ?cursor, 'kind': ?kind},
    ).query;
    return api.request(
      'GET',
      '/speaking/conversations${query.isEmpty ? '' : '?$query'}',
    );
  }
  @override
  Future<void> hideConversationHistory(List<String> ids) async {
    await api.request(
      'POST',
      '/speaking/conversations/history/hide',
      data: {'ids': ids},
    );
  }

  @override
  Future<Json> createConversation(
    String topicId,
    String requestId, {
    ConversationSettings? settings,
  }) => api.request(
    'POST',
    '/speaking/conversations',
    data: {
      'topicId': topicId,
      'clientRequestId': requestId,
      'deferHistory': true,
      if (settings != null) ...settings.toJson(),
    },
  );
  @override
  Future<Json> chooseConversationHistory(String id, {required bool save}) =>
      api.request(
        'PUT',
        '/speaking/conversations/$id/history',
        data: {'save': save},
      );
  @override
  Future<Json> conversation(String id) =>
      api.request('GET', '/speaking/conversations/$id');
  @override
  Future<Json> finishConversation(String id) =>
      api.request('POST', '/speaking/conversations/$id/finish');
  @override
  Uri get conversationSocket {
    final base = Uri.parse(api.config.apiBaseUrl);
    return base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: '/speaking/conversations/connect',
      query: null,
      fragment: null,
    );
  }

  @override
  Future<Json> prompts() => api.request('GET', '/speaking/prompts');
  @override
  Future<Json> promptsForMode(String mode) => api.request(
    'GET',
    '/speaking/prompts?mode=${Uri.encodeQueryComponent(mode)}',
  );
  @override
  Future<Json> gameProgress() => api.request('GET', '/speaking/game/progress');
  @override
  Future<Json> historyForMode({String? cursor, String? mode}) {
    final query = Uri(
      queryParameters: {'cursor': ?cursor, 'mode': ?mode},
    ).query;
    return api.request(
      'GET',
      '/speaking/history${query.isEmpty ? '' : '?$query'}',
    );
  }

  @override
  Future<void> hideSpeakingHistory(List<String> ids) async {
    await api.request('POST', '/speaking/history/hide', data: {'ids': ids});
  }

  @override
  Future<Json> create(String promptId, String requestId) => api.request(
    'POST',
    '/speaking/submissions',
    data: {'promptId': promptId, 'clientRequestId': requestId},
  );
  @override
  Future<Json> retrySubmissionContent(String id) =>
      api.request('POST', '/speaking/submissions/$id/content');
  @override
  Future<Json> submission(String id) =>
      api.request('GET', '/speaking/submissions/$id');
  @override
  Future<Json> upload(String id, String path) => api.multipartRequest(
    'PUT',
    '/speaking/submissions/$id/audio',
    factory: () async => FormData.fromMap({
      'file': await MultipartFile.fromFile(
        path,
        filename: 'recording.wav',
        contentType: DioMediaType('audio', 'wav'),
      ),
    }),
  );
  @override
  Future<Json> history({String? cursor}) => api.request(
    'GET',
    '/speaking/history${cursor == null ? '' : '?cursor=${Uri.encodeQueryComponent(cursor)}'}',
  );
}
