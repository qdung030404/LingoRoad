part of 'writing_evaluation_service.dart';

class WritingPracticeItem {
  const WritingPracticeItem({
    required this.id,
    required this.skillCode,
    required this.cefrLevel,
    required this.prompt,
    this.externalId,
    this.category,
    this.title,
    this.rubricCriteria,
    this.sampleText,
    this.coverImageUrl,
    this.isCustomPrompt = false,
  });

  static const categoryMessageNote = 'MESSAGE_NOTE';
  static const categoryLetterEmail = 'LETTER_EMAIL';
  static const categoryStoryDiary = 'STORY_DIARY';
  static const categoryReviewArticle = 'REVIEW_ARTICLE';
  static const categoryReportProposal = 'REPORT_PROPOSAL';
  static const categoryEssay = 'ESSAY';

  static const Set<String> validCategories = {
    categoryMessageNote,
    categoryLetterEmail,
    categoryStoryDiary,
    categoryReviewArticle,
    categoryReportProposal,
    categoryEssay,
  };

  static const Map<String, String> _curatedCoverAssets = {
    'cefr-write-a1-001': 'assets/illustrations/scene-reading-book-club.jpg',
    'cefr-write-a1-002': 'assets/illustrations/scene-campus-cafe.jpg',
    'cefr-write-a1-003': 'assets/illustrations/scene-pilot-ocean.jpg',
    'cefr-write-a1-004': 'assets/illustrations/topic-my-day.jpg',
    'cefr-write-a2-001': 'assets/illustrations/scene-voa-rooms.jpg',
    'cefr-write-a2-002': 'assets/illustrations/scene-first-class.jpg',
    'cefr-write-a2-003': 'assets/illustrations/topic-where-i-live.jpg',
    'cefr-write-a2-004': 'assets/illustrations/picture-street-food.jpg',
    'cefr-write-b1-001': 'assets/illustrations/scene-pilot-tour.jpg',
    'cefr-write-b1-002': 'assets/illustrations/scene-pilot-seafood.jpg',
    'cefr-write-b1-003': 'assets/illustrations/topic-travel-holidays.jpg',
    'cefr-write-b1-004': 'assets/illustrations/scene-voa-skills.jpg',
    'cefr-write-b2-001': 'assets/illustrations/scene-reading-hybrid-office.jpg',
    'cefr-write-b2-002': 'assets/illustrations/picture-study-library.jpg',
    'cefr-write-b2-003': 'assets/illustrations/topic-technology-daily.jpg',
    'cefr-write-b2-004': 'assets/illustrations/scene-reading-pocket-park.jpg',
    'cefr-write-b2-005': 'assets/illustrations/scene-reading-deep-reading.jpg',
    'cefr-write-c1-001': 'assets/illustrations/scene-underground.jpg',
    'cefr-write-c1-002': 'assets/illustrations/picture-office-brainstorm.jpg',
    'cefr-write-c1-003':
        'assets/illustrations/scene-reading-algorithmic-curation.jpg',
    'cefr-write-c2-001':
        'assets/illustrations/scene-reading-linguistic-memory.jpg',
    'cefr-write-c2-002':
        'assets/illustrations/scene-reading-biophilic-design.jpg',
  };

  final String id;
  final String skillCode;
  final String cefrLevel;
  final String prompt;
  final String? externalId;
  final String? category;
  final String? title;
  final Map<String, dynamic>? rubricCriteria;
  final String? sampleText;
  final String? coverImageUrl;
  final bool isCustomPrompt;

  /// Chỉ bài đầu tiên (cefr-write-a1-001) hỗ trợ chức năng "Điền mẫu" để test nhanh.
  bool get supportsQuickSampleFill =>
      !isCustomPrompt &&
      (id.trim().toLowerCase() == 'cefr-write-a1-001' ||
          externalId?.trim().toLowerCase() == 'cefr-write-a1-001');

  String get coverImageAsset {
    final explicit = coverImageUrl?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    final normalizedExternal = externalId?.trim().toLowerCase();
    if (normalizedExternal != null && normalizedExternal.isNotEmpty) {
      final byExternal = _curatedCoverAssets[normalizedExternal];
      if (byExternal != null) return byExternal;
    }
    final byId = _curatedCoverAssets[id.trim().toLowerCase()];
    if (byId != null) return byId;
    switch (resolvedCategory) {
      case categoryMessageNote:
        return 'assets/illustrations/scene-campus-cafe.jpg';
      case categoryLetterEmail:
        return 'assets/illustrations/scene-voa-rooms.jpg';
      case categoryStoryDiary:
        return 'assets/illustrations/scene-reading-book-club.jpg';
      case categoryReviewArticle:
        return 'assets/illustrations/scene-reading-deep-reading.jpg';
      case categoryReportProposal:
        return 'assets/illustrations/scene-reading-pocket-park.jpg';
      default:
        return 'assets/illustrations/scene-reading-hybrid-office.jpg';
    }
  }

  List<Json> get promptVocabulary {
    final words = rubricCriteria?['promptVocabulary'];
    return words is List
        ? words.whereType<Map<String, dynamic>>().toList()
        : const [];
  }

  int get minWords {
    final wc = rubricCriteria?['wordCount'];
    if (wc is Map) {
      final minVal = (wc['min'] as num?)?.toInt();
      if (minVal != null) return minVal;
    } else if (wc is String) {
      final parts = wc.split('-');
      if (parts.isNotEmpty) {
        final parsed = int.tryParse(parts[0].trim());
        if (parsed != null) return parsed;
      }
    }
    return (rubricCriteria?['minWords'] as num?)?.toInt() ?? 30;
  }

  int get maxWords {
    final wc = rubricCriteria?['wordCount'];
    if (wc is Map) {
      final maxVal = (wc['max'] as num?)?.toInt();
      if (maxVal != null) return maxVal;
    } else if (wc is String) {
      final parts = wc.split('-');
      if (parts.length > 1) {
        final parsed = int.tryParse(parts[1].trim());
        if (parsed != null) return parsed;
      }
    }
    return (rubricCriteria?['maxWords'] as num?)?.toInt() ?? 100;
  }

  List<String> get expectedPoints {
    final pts = rubricCriteria?['expectedPoints'];
    if (pts is List) {
      return pts.map((e) => e.toString()).toList();
    }
    return const [];
  }

  List<String> get targetGrammars {
    final tg =
        rubricCriteria?['targetGrammars'] ?? rubricCriteria?['target_grammars'];
    if (tg is List) {
      return tg.map((e) => e.toString()).toList();
    }
    return const [];
  }

  String? get _matchedCategory {
    final raw = category?.trim().toUpperCase();
    if (raw != null && validCategories.contains(raw)) {
      return raw;
    }
    final code = skillCode.toLowerCase();
    if (code.contains('message') ||
        code.contains('postcard') ||
        code.contains('sentence')) {
      return categoryMessageNote;
    }
    if (code.contains('letter') || code.contains('email')) {
      return categoryLetterEmail;
    }
    if (code.contains('personal_note') ||
        code.contains('diary') ||
        code.contains('story') ||
        code.contains('experience')) {
      return categoryStoryDiary;
    }
    if (code.contains('review') ||
        code.contains('article') ||
        code.contains('blog')) {
      return categoryReviewArticle;
    }
    if (code.contains('report') || code.contains('proposal')) {
      return categoryReportProposal;
    }
    if (code.contains('essay') ||
        code.contains('cause') ||
        code.contains('solution')) {
      return categoryEssay;
    }
    return null;
  }

  String get resolvedCategory {
    final matched = _matchedCategory;
    if (matched != null) return matched;
    final level = cefrLevel.trim().toUpperCase();
    if (level == 'A1') return categoryMessageNote;
    if (level == 'A2') return categoryLetterEmail;
    return categoryEssay;
  }

  String get skillTitle {
    final l10n = AppLocalizations.current;
    switch (_matchedCategory) {
      case categoryMessageNote:
        return l10n.tr('learning.writing.item.skill_message_note');
      case categoryLetterEmail:
        return l10n.tr('learning.writing.item.skill_letter_email');
      case categoryStoryDiary:
        return l10n.tr('learning.writing.item.skill_story_diary');
      case categoryReviewArticle:
        return l10n.tr('learning.writing.item.skill_review_article');
      case categoryReportProposal:
        return l10n.tr('learning.writing.item.skill_report_proposal');
      case categoryEssay:
        return l10n.tr('learning.writing.item.skill_essay');
      default:
        return l10n.tr('learning.writing.item.skill_default');
    }
  }

  static String? _extractShortTitleFromPrompt(String rawPrompt) {
    final cleaned = rawPrompt
        .replaceAll(_promptWordRange, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return null;

    final firstBreak = RegExp(r'[.?!:]').firstMatch(cleaned);
    var candidate = firstBreak != null
        ? cleaned.substring(0, firstBreak.end).trim()
        : cleaned;
    if (candidate.endsWith('.') ||
        candidate.endsWith(':') ||
        candidate.endsWith('!')) {
      candidate = candidate.substring(0, candidate.length - 1).trim();
    }
    if (candidate.isEmpty) candidate = cleaned;

    const maxLen = 48;
    if (candidate.length <= maxLen) return candidate;
    final cut = candidate.lastIndexOf(' ', maxLen - 1);
    final end = cut >= 16 ? cut : maxLen - 1;
    return '${candidate.substring(0, end).trim()}…';
  }

  String get displayTitle {
    final trimmed = title?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return trimmed;
    }
    if (isCustomPrompt) {
      return AppLocalizations.current.tr(
        'learning.writing.item.custom_prompt_title',
        args: {'cefr': cefrLevel},
      );
    }
    final extracted = _extractShortTitleFromPrompt(prompt);
    if (extracted != null && extracted.isNotEmpty) {
      return extracted;
    }
    return '$skillTitle · $cefrLevel';
  }

  String get taskPillLabel {
    final l10n = AppLocalizations.current;
    switch (_matchedCategory) {
      case categoryMessageNote:
        return l10n.tr('learning.writing.item.pill_message');
      case categoryLetterEmail:
        return l10n.tr('learning.writing.item.pill_email');
      case categoryStoryDiary:
        return skillCode.toLowerCase().contains('personal_note')
            ? l10n.tr('learning.writing.item.pill_diary')
            : l10n.tr('learning.writing.item.pill_story');
      case categoryReviewArticle:
        return l10n.tr('learning.writing.item.pill_review');
      case categoryReportProposal:
        return l10n.tr('learning.writing.item.pill_proposal');
      case categoryEssay:
        return l10n.tr('learning.writing.item.pill_essay');
      default:
        return l10n.tr('learning.writing.item.pill_write');
    }
  }

  String get taskType {
    final matched = _matchedCategory;
    if (matched == categoryMessageNote ||
        matched == categoryLetterEmail ||
        matched == categoryStoryDiary) {
      return 'TASK_1';
    }
    if (matched == categoryReviewArticle ||
        matched == categoryReportProposal ||
        matched == categoryEssay) {
      return 'TASK_2';
    }
    final code = skillCode.toLowerCase();
    final lowerId = id.toLowerCase();
    final level = cefrLevel.trim().toUpperCase();
    if (code.contains('letter') ||
        code.contains('email') ||
        code.contains('message') ||
        code.contains('postcard') ||
        code.contains('note') ||
        code.contains('sentence') ||
        code.contains('diary') ||
        code.contains('story') ||
        lowerId.contains('a1') ||
        lowerId.contains('a2') ||
        level == 'A1' ||
        level == 'A2') {
      return 'TASK_1';
    }
    return 'TASK_2';
  }

  static List<WritingPracticeItem> get defaultItems =>
      _buildDefaultWritingPracticeItems();

  static final _promptWordRange = RegExp(
    r'\((\d+)\s*[-–—]\s*(\d+)\s+words?\)',
    caseSensitive: false,
  );

  static String? _firstNonEmpty(Iterable<String?> candidates) {
    for (final raw in candidates) {
      final trimmed = raw?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  static String _normalizedPromptKey(String text) {
    final cleaned = text
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll(_promptWordRange, ' ')
        .replaceAll(RegExp(r'\([^)]*$'), ' ')
        .replaceAll(RegExp(r'[…\.!?:]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    return cleaned.length > 48 ? cleaned.substring(0, 48) : cleaned;
  }

  /// Resolves a [WritingPracticeItem] from [candidates] + [defaultItems] by exact
  /// id/externalId first, then by displayTitle or normalized prompt prefix (so
  /// truncated English prompts like `"Write a short message (25–40 w…"` reliably
  /// resolve to the curated Vietnamese title & item).
  static WritingPracticeItem? resolveMatchingItem({
    String? itemId,
    String? externalId,
    String? rawTitleOrPrompt,
    String? cefrLevel,
    Iterable<WritingPracticeItem> candidates = const [],
  }) {
    final pool = <WritingPracticeItem>[...candidates, ...defaultItems];
    final normId = itemId?.trim().toLowerCase() ?? '';
    final normExt = externalId?.trim().toLowerCase() ?? '';
    final normCefr = cefrLevel?.trim().toUpperCase() ?? '';

    if (normId.isNotEmpty) {
      for (final item in pool) {
        if (item.id.trim().toLowerCase() == normId ||
            (item.externalId?.trim().toLowerCase() ?? '') == normId) {
          return item;
        }
      }
    }
    if (normExt.isNotEmpty) {
      for (final item in pool) {
        if (item.id.trim().toLowerCase() == normExt ||
            (item.externalId?.trim().toLowerCase() ?? '') == normExt) {
          return item;
        }
      }
    }

    final rawTitle = rawTitleOrPrompt?.trim() ?? '';
    if (rawTitle.isEmpty) return null;
    final lowerTitle = rawTitle.toLowerCase();

    WritingPracticeItem? pickBest(Iterable<WritingPracticeItem> matches) {
      final list = matches.toList(growable: false);
      if (list.isEmpty) return null;
      if (normCefr.isNotEmpty) {
        final sameCefr = list
            .where((e) => e.cefrLevel.trim().toUpperCase() == normCefr)
            .firstOrNull;
        if (sameCefr != null) return sameCefr;
      }
      return list.first;
    }

    final titleMatches = pool.where(
      (item) => item.displayTitle.trim().toLowerCase() == lowerTitle,
    );
    final byExactTitle = pickBest(titleMatches);
    if (byExactTitle != null) return byExactTitle;

    final normQuery = _normalizedPromptKey(rawTitle);
    if (normQuery.length >= 12) {
      final promptMatches = pool.where((item) {
        final itemKey = _normalizedPromptKey(item.prompt);
        if (itemKey.isEmpty) return false;
        return itemKey.startsWith(normQuery) || normQuery.startsWith(itemKey);
      });
      final byPrompt = pickBest(promptMatches);
      if (byPrompt != null) return byPrompt;
    }
    return null;
  }

  static WritingPracticeItem? _findDefaultMatch({
    required String id,
    required String? externalId,
    required String prompt,
  }) {
    if (externalId != null && externalId.isNotEmpty) {
      final byExternal = defaultItems
          .where((d) => d.id == externalId || d.externalId == externalId)
          .firstOrNull;
      if (byExternal != null) return byExternal;
    }
    if (id.isNotEmpty) {
      final byId = defaultItems
          .where((d) => d.id == id || d.externalId == id)
          .firstOrNull;
      if (byId != null) return byId;
    }
    final key = _normalizedPromptKey(prompt);
    if (key.length >= 16) {
      return defaultItems
          .where((d) => _normalizedPromptKey(d.prompt) == key)
          .firstOrNull;
    }
    return null;
  }

  factory WritingPracticeItem.fromJson(Map<String, dynamic> json) {
    final rubric = json['rubricCriteria'] is Map<String, dynamic>
        ? json['rubricCriteria'] as Map<String, dynamic>
        : (json['rubricCriteria'] is Map
              ? Map<String, dynamic>.from(json['rubricCriteria'] as Map)
              : null);
    final id = json['id']?.toString() ?? '';
    final rawExternalId = _firstNonEmpty([
      json['externalId']?.toString(),
      json['external_id']?.toString(),
    ]);
    final prompt = json['prompt']?.toString() ?? '';
    final defaultMatch = _findDefaultMatch(
      id: id,
      externalId: rawExternalId,
      prompt: prompt,
    );

    final resolvedTitle = _firstNonEmpty([
      json['title']?.toString(),
      rubric?['title']?.toString(),
      json['group'] is Map ? (json['group'] as Map)['title']?.toString() : null,
      defaultMatch?.title,
    ]);
    final resolvedCategory = _firstNonEmpty([
      json['category']?.toString(),
      rubric?['category']?.toString(),
      defaultMatch?.category,
    ]);
    final resolvedSample = _firstNonEmpty([
      rubric?['sampleAnswer']?.toString(),
      rubric?['sampleText']?.toString(),
      defaultMatch?.sampleText,
    ]);
    final resolvedCoverImageUrl = _firstNonEmpty([
      json['coverImageUrl']?.toString(),
      json['cover_image_url']?.toString(),
      defaultMatch?.coverImageUrl,
    ]);

    final range = _promptWordRange.firstMatch(prompt);
    final min = int.tryParse(range?.group(1) ?? '');
    final max = int.tryParse(range?.group(2) ?? '');

    final mergedRubric = <String, dynamic>{...?rubric};
    final defaultRubric = defaultMatch?.rubricCriteria;
    if (defaultRubric != null) {
      final defaultPromptVocabulary = defaultRubric['promptVocabulary'];
      if (defaultPromptVocabulary != null) {
        mergedRubric.putIfAbsent(
          'promptVocabulary',
          () => defaultPromptVocabulary,
        );
      }
      final hasExpectedPoints =
          mergedRubric['expectedPoints'] is List &&
          (mergedRubric['expectedPoints'] as List).isNotEmpty;
      if (!hasExpectedPoints && defaultRubric['expectedPoints'] != null) {
        mergedRubric['expectedPoints'] = defaultRubric['expectedPoints'];
      }
      final existingGrammars =
          mergedRubric['targetGrammars'] ?? mergedRubric['target_grammars'];
      final hasTargetGrammars =
          existingGrammars is List && existingGrammars.isNotEmpty;
      if (!hasTargetGrammars && defaultRubric['targetGrammars'] != null) {
        mergedRubric['targetGrammars'] = defaultRubric['targetGrammars'];
      }
      final hasWordCount =
          mergedRubric.containsKey('wordCount') ||
          mergedRubric.containsKey('minWords') ||
          mergedRubric.containsKey('maxWords');
      if (!hasWordCount) {
        if (defaultRubric['minWords'] != null) {
          mergedRubric['minWords'] = defaultRubric['minWords'];
        }
        if (defaultRubric['maxWords'] != null) {
          mergedRubric['maxWords'] = defaultRubric['maxWords'];
        }
      }
    }
    if (min != null && max != null && min > 0 && min <= max) {
      mergedRubric['wordCount'] = {'min': min, 'max': max};
    }

    return WritingPracticeItem(
      id: id,
      externalId: rawExternalId ?? defaultMatch?.externalId ?? defaultMatch?.id,
      skillCode: _firstNonEmpty([
            json['skillCode']?.toString(),
            defaultMatch?.skillCode,
          ]) ??
          '',
      category: resolvedCategory,
      cefrLevel: _firstNonEmpty([
            json['cefrLevel']?.toString(),
            defaultMatch?.cefrLevel,
          ]) ??
          'B1',
      title: resolvedTitle,
      prompt: prompt,
      rubricCriteria: mergedRubric.isNotEmpty ? mergedRubric : rubric,
      sampleText: resolvedSample,
      coverImageUrl: resolvedCoverImageUrl,
    );
  }
}

