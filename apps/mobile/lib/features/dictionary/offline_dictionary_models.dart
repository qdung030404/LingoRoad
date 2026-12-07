enum DictionaryPackState {
  notInstalled,
  checking,
  downloading,
  verifying,
  extracting,
  ready,
  error,
}

enum DictionaryDirection {
  auto,
  enToVi,
  viToEn,
}

enum DictionaryAiHandoffKind { upgradeTranslation, explainWord }

class DictionaryAiHandoff {
  const DictionaryAiHandoff.upgradeTranslation({
    required this.sourceText,
    required String translatedText,
    required this.direction,
  }) : kind = DictionaryAiHandoffKind.upgradeTranslation,
       targetText = translatedText,
       phonetic = '';

  const DictionaryAiHandoff.explainWord({
    required String word,
    required String meaningVi,
    this.phonetic = '',
  }) : kind = DictionaryAiHandoffKind.explainWord,
       sourceText = word,
       targetText = meaningVi,
       direction = DictionaryDirection.enToVi;

  final DictionaryAiHandoffKind kind;
  final String sourceText;
  final String targetText;
  final String phonetic;
  final DictionaryDirection direction;
}

class DictionaryPackManifest {
  const DictionaryPackManifest({
    required this.version,
    required this.schemaVersion,
    required this.filename,
    required this.downloadUrl,
    required this.compressedBytes,
    required this.uncompressedBytes,
    required this.sha256,
    required this.wordCount,
    required this.meaningCount,
    required this.aliasCount,
    required this.builtAt,
  });

  final String version;
  final int schemaVersion;
  final String filename;
  final String downloadUrl;
  final int compressedBytes;
  final int uncompressedBytes;
  final String sha256;
  final int wordCount;
  final int meaningCount;
  final int aliasCount;
  final String builtAt;

  factory DictionaryPackManifest.fromJson(Map<String, dynamic> json) {
    return DictionaryPackManifest(
      version: json['version']?.toString().trim() ?? 'v1',
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      filename: json['filename']?.toString().trim() ?? '',
      downloadUrl: json['downloadUrl']?.toString().trim() ?? '',
      compressedBytes: (json['compressedBytes'] as num?)?.toInt() ?? 0,
      uncompressedBytes: (json['uncompressedBytes'] as num?)?.toInt() ?? 0,
      sha256: json['sha256']?.toString().trim().toLowerCase() ?? '',
      wordCount: (json['wordCount'] as num?)?.toInt() ?? 0,
      meaningCount: (json['meaningCount'] as num?)?.toInt() ?? 0,
      aliasCount: (json['aliasCount'] as num?)?.toInt() ?? 0,
      builtAt: json['builtAt']?.toString().trim() ?? '',
    );
  }
}

class DictionarySearchHit {
  const DictionarySearchHit({
    required this.word,
    required this.phonetic,
    required this.partOfSpeech,
    required this.shortMeaning,
    required this.matchDirection,
    this.lemma,
    this.matchedDefinition,
  });

  final String word;
  final String? lemma;
  final String phonetic;
  final String partOfSpeech;
  final String shortMeaning;
  final DictionaryDirection matchDirection;
  final String? matchedDefinition;

  Map<String, Object?> toWireMap() => {
    'word': word,
    'lemma': lemma,
    'phonetic': phonetic,
    'partOfSpeech': partOfSpeech,
    'shortMeaning': shortMeaning,
    'matchDirection': matchDirection.name,
    'matchedDefinition': matchedDefinition,
  };

  factory DictionarySearchHit.fromWireMap(Map<Object?, Object?> map) {
    final dirName = map['matchDirection']?.toString();
    final dir = dirName == DictionaryDirection.viToEn.name
        ? DictionaryDirection.viToEn
        : DictionaryDirection.enToVi;
    return DictionarySearchHit(
      word: map['word']?.toString() ?? '',
      lemma: map['lemma']?.toString(),
      phonetic: map['phonetic']?.toString() ?? '',
      partOfSpeech: map['partOfSpeech']?.toString() ?? 'Từ vựng',
      shortMeaning: map['shortMeaning']?.toString() ?? '',
      matchDirection: dir,
      matchedDefinition: map['matchedDefinition']?.toString(),
    );
  }
}

class DictionarySense {
  const DictionarySense({
    required this.pos,
    required this.definition,
    this.exampleEn = '',
    this.exampleVi = '',
  });

  final String pos;
  final String definition;
  final String exampleEn;
  final String exampleVi;

  Map<String, Object?> toWireMap() => {
    'pos': pos,
    'definition': definition,
    'exampleEn': exampleEn,
    'exampleVi': exampleVi,
  };

  factory DictionarySense.fromWireMap(Map<Object?, Object?> map) {
    return DictionarySense(
      pos: map['pos']?.toString() ?? 'Từ vựng',
      definition: map['definition']?.toString() ?? '',
      exampleEn: map['exampleEn']?.toString() ?? '',
      exampleVi: map['exampleVi']?.toString() ?? '',
    );
  }
}

class DictionaryWordDetail {
  const DictionaryWordDetail({
    required this.word,
    required this.phonetic,
    required this.partOfSpeech,
    required this.senses,
    required this.availablePos,
    required this.source,
    this.lemma,
  });

  final String word;
  final String? lemma;
  final String phonetic;
  final String partOfSpeech;
  final List<DictionarySense> senses;
  final List<String> availablePos;
  final String source;

  bool get isWiktionaryAttribution =>
      source == 'wiktionary' || source == 'merged';

  List<DictionarySense> sensesForPos(String? pos) {
    if (pos == null || pos.isEmpty) return senses;
    final filtered = senses.where((s) => s.pos == pos).toList();
    return filtered.isNotEmpty ? filtered : senses;
  }

  /// Xuất đúng cấu trúc JSON của `/vocabulary/lookup` để tái sử dụng cho sheet tra ngữ cảnh.
  Map<String, dynamic> toLookupJson() {
    final meaningsByPos = <String, List<Map<String, dynamic>>>{};
    for (final sense in senses) {
      final key = sense.pos.isEmpty ? 'Từ vựng' : sense.pos;
      (meaningsByPos[key] ??= <Map<String, dynamic>>[]).add({
        'definition': sense.definition,
        'example': sense.exampleEn.isEmpty ? null : sense.exampleEn,
      });
    }
    return {
      'word': word,
      if (lemma != null && lemma!.isNotEmpty) 'lemma': lemma,
      'phonetic': phonetic,
      'partOfSpeech': partOfSpeech,
      'meanings': senses
          .map(
            (s) => {
              'pos': s.pos,
              'definition': s.definition,
              if (s.exampleEn.isNotEmpty) 'example': s.exampleEn,
              if (s.exampleVi.isNotEmpty) 'translation': s.exampleVi,
            },
          )
          .toList(),
      'meaningsByPos': meaningsByPos,
      'availablePos': availablePos,
      'audioUrl': '',
      'source': isWiktionaryAttribution ? 'wiktionary' : 'offline',
    };
  }

  Map<String, Object?> toWireMap() => {
    'word': word,
    'lemma': lemma,
    'phonetic': phonetic,
    'partOfSpeech': partOfSpeech,
    'source': source,
    'availablePos': availablePos,
    'senses': senses.map((s) => s.toWireMap()).toList(),
  };

  factory DictionaryWordDetail.fromWireMap(Map<Object?, Object?> map) {
    final rawSenses = (map['senses'] as List? ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(DictionarySense.fromWireMap)
        .toList();
    final rawPos = (map['availablePos'] as List? ?? const [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    return DictionaryWordDetail(
      word: map['word']?.toString() ?? '',
      lemma: map['lemma']?.toString(),
      phonetic: map['phonetic']?.toString() ?? '',
      partOfSpeech: map['partOfSpeech']?.toString() ?? 'Từ vựng',
      senses: rawSenses,
      availablePos: rawPos,
      source: map['source']?.toString() ?? 'sqlite',
    );
  }
}

const Map<String, String> _vietnameseFoldMap = {
  'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
  'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
  'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
  'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
  'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
  'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
  'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
  'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
  'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
  'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
  'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
  'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
  'đ': 'd',
};

final RegExp _combiningMarksRe = RegExp(r'[\u0300-\u036f]');
final RegExp _whitespaceRe = RegExp(r'\s+');
final RegExp _vietnameseDiacriticRe = RegExp(
  r'[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]',
);

bool hasVietnameseDiacritics(String input) =>
    _vietnameseDiacriticRe.hasMatch(input.toLowerCase());

String foldVietnamese(String input) {
  final lower = input.toLowerCase().replaceAll(_combiningMarksRe, '');
  final buf = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    buf.write(_vietnameseFoldMap[ch] ?? ch);
  }
  return buf.toString().replaceAll(_whitespaceRe, ' ').trim();
}

String formatDictionaryBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  final mb = bytes / (1024 * 1024);
  if (mb >= 10) return '${mb.toStringAsFixed(1)} MB';
  if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
  final kb = bytes / 1024;
  return '${kb.toStringAsFixed(0)} KB';
}
