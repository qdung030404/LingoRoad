import 'dart:convert';
import 'dart:math';
import '../../core/api/api_client.dart';

Json vocabularyJson(dynamic value) => Map<String, dynamic>.from(value as Map);
List<Json> vocabularyItems(dynamic value) =>
    (value as List? ?? []).map(vocabularyJson).toList();
Json vocabularyCopy(Json value) =>
    vocabularyJson(jsonDecode(jsonEncode(value)));
String vocabularyCommandId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class VocabularyDeck {
  VocabularyDeck(this.json);
  final Json json;
  static const Set<String> systemDeckNames = {
    'Từ vựng Bài đọc',
    'Từ vựng Bài nghe',
    'Từ vựng Bài nói',
    'Từ vựng Ngữ pháp',
    'Từ vựng Luyện viết',
    'Từ vựng Trợ lý AI',
    'Từ đã lưu',
  };
  String get id => json['id'] as String;
  String get name => json['name'] as String;
  String? get systemKey => json['systemKey'] as String?;
  bool get isSystem =>
      (systemKey ?? '').isNotEmpty || systemDeckNames.contains(name.trim());
  String? get coverImageUrl => json['coverImageUrl'] as String?;
  bool get canEditCover => json['canEditCover'] == true;
  int get version => (json['version'] as num).toInt();
  int get totalWords => (json['totalWords'] as num? ?? 0).toInt();
  int get rememberedWords => (json['rememberedWords'] as num? ?? 0).toInt();
  int get needsReviewWords => (json['needsReviewWords'] as num? ?? 0).toInt();
  String? get activeAttemptId => json['activeAttemptId'] as String?;
}

class VocabularyWord {
  VocabularyWord(this.json);
  final Json json;
  String get id => json['id'] as String;
  String get english => json['english'] as String;
  String get meaning => json['meaning'] as String;
  int get version => (json['version'] as num? ?? 0).toInt();
  int get contentVersion => (json['contentVersion'] as num? ?? 1).toInt();
  String get learningState =>
      json['learningState'] as String? ?? 'NEEDS_REVIEW';
  String field(String name) => json[name] as String? ?? '';
  String get phonetic => field('phonetic');
  String get partOfSpeech =>
      field('partOfSpeech').isNotEmpty ? field('partOfSpeech') : field('part_of_speech');
  String get example => field('example');
  String get translation => field('translation');
  String? get imageUrl {
    final url = field('imageUrl').isNotEmpty ? field('imageUrl') : field('image_url');
    return url.isNotEmpty ? url : null;
  }
  String? get audioUrl {
    final url = field('audioUrl').isNotEmpty ? field('audioUrl') : field('audio_url');
    return url.isNotEmpty ? url : null;
  }
}

class VocabularyReviewItem {
  VocabularyReviewItem(this.json);
  final Json json;
  String get id => json['id'] as String;
  String get state => json['state'] as String;
  VocabularyWord get word => VocabularyWord(vocabularyJson(json['word']));
  String get draft => json['draft'] as String? ?? '';
  bool get checked => json['checkedAt'] != null;
  bool? get isCorrect => json['isCorrect'] as bool?;
  String? get checkedAnswer => json['checkedAnswer'] as String?;
  String? get rating => json['rating'] as String?;
}

class VocabularyReviewAttempt {
  VocabularyReviewAttempt(this.json);
  final Json json;
  String get id => json['id'] as String;
  String get deckId => json['deckId'] as String;
  String get deckName => (json['deckSnapshot'] as Map)['name'] as String;
  int get version => (json['version'] as num).toInt();
  String get phase => json['phase'] as String? ?? 'FRONT';
  String get status => json['status'] as String;
  bool get finished => status != 'IN_PROGRESS';
  late final List<VocabularyReviewItem> items =
      vocabularyItems(json['items']).map(VocabularyReviewItem.new).toList();
  late final Map<String, VocabularyReviewItem> itemMap = {
    for (final item in items) item.id: item,
  };
  List<String> get queue => (json['queue'] as List).cast<String>();
  VocabularyReviewItem? get current => json['currentItem'] is Map
      ? VocabularyReviewItem(vocabularyJson(json['currentItem']))
      : null;
  Json get counts => vocabularyJson(json['counts']);
  int count(String name) => (counts[name] as num? ?? 0).toInt();
}
