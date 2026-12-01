import 'grammar_repository.dart';

const Map<String, String> kGrammarGroupSpotlights = <String, String>{
  'grammar.foundations':
      'Đại từ & “to be”, Danh từ, Mạo từ a/an/the, Giới từ, Liên từ…',
  'grammar.tenses':
      'Hiện tại đơn, Quá khứ đơn, Hiện tại hoàn thành, used to/would…',
  'grammar.questions':
      'Yes/No, Wh-questions, Câu hỏi đuôi, Câu hỏi gián tiếp…',
  'grammar.quantifiers':
      'Đếm được/không đếm được, Some/Any, Much/Many, Few/Little…',
  'grammar.comparatives_superlatives':
      'So sánh as…as, too/enough, So sánh hơn & So sánh nhất…',
  'grammar.verb_forms':
      'Danh động từ V-ing, Nguyên mẫu to-V, Mệnh đề phân từ…',
  'grammar.conditionals': 'Điều kiện Loại 0, 1, 2, 3 và Điều kiện Hỗn hợp',
  'grammar.clauses_voice':
      'Câu Bị động, Mệnh đề Quan hệ, Câu Tường thuật, Câu Ước…',
  'grammar.discourse_emphasis':
      'Đảo ngữ, Thức Giả định, Câu Chẻ It/Wh-cleft, Tỉnh lược…',
};

const Map<String, String> kShortGrammarTopicLabels = <String, String>{
  'grammar.pronouns': 'Đại từ & “to be”',
  'grammar.nouns': 'Danh từ & Sở hữu cách',
  'grammar.articles': 'Mạo từ a/an/the',
  'grammar.prepositions': 'Giới từ',
  'grammar.conjunctions': 'Liên từ cơ bản',
  'grammar.modals': 'Động từ khuyết thiếu',
  'grammar.tenses.present_simple': 'Hiện tại đơn',
  'grammar.tenses.present_continuous': 'Hiện tại tiếp diễn',
  'grammar.tenses.past_simple': 'Quá khứ đơn',
  'grammar.tenses.past_continuous': 'Quá khứ tiếp diễn',
  'grammar.tenses.future_forms': 'Tương lai đơn & going to',
  'grammar.tenses.present_perfect': 'Hiện tại hoàn thành',
  'grammar.tenses.present_perfect_continuous': 'Hiện tại HT tiếp diễn',
  'grammar.tenses.future_continuous': 'Tương lai tiếp diễn',
  'grammar.tenses.used_to_would': 'used to / would',
  'grammar.tenses.past_perfect': 'Quá khứ hoàn thành',
  'grammar.tenses.past_perfect_continuous': 'Quá khứ HT tiếp diễn',
  'grammar.tenses.future_perfect': 'Tương lai hoàn thành',
  'grammar.tenses.future_perfect_continuous': 'Tương lai HT tiếp diễn',
  'grammar.questions.yes_no': 'Câu hỏi Yes/No',
  'grammar.questions.wh': 'Câu hỏi Wh-',
  'grammar.questions.tag': 'Câu hỏi đuôi',
  'grammar.questions.indirect': 'Câu hỏi gián tiếp',
  'grammar.questions.subject_object': 'Câu hỏi Chủ ngữ & Tân ngữ',
  'grammar.quantifiers.countable_uncountable': 'Đếm được/không đếm được',
  'grammar.quantifiers.some_any': 'Some & Any',
  'grammar.quantifiers.much_many_alotof': 'Much, Many & A lot of',
  'grammar.quantifiers.few_little': 'Few/A few & Little/A little',
  'grammar.quantifiers.all_most_some': 'All, Most, Both, Neither',
  'grammar.comparatives_superlatives.as_as': 'So sánh as…as & too/enough',
  'grammar.comparatives_superlatives.comparative_adjectives':
      'So sánh hơn (Tính từ)',
  'grammar.comparatives_superlatives.superlative_adjectives':
      'So sánh nhất (Tính từ)',
  'grammar.comparatives_superlatives.comparative_adverbs':
      'So sánh hơn (Trạng từ)',
  'grammar.comparatives_superlatives.superlative_adverbs':
      'So sánh nhất (Trạng từ)',
  'grammar.verb_forms.gerunds': 'Danh động từ (V-ing)',
  'grammar.verb_forms.infinitives': 'Nguyên mẫu (to-V / V)',
  'grammar.verb_forms.verbs_gerund': 'Cụm động từ với V-ing',
  'grammar.verb_forms.verbs_infinitive': 'Nguyên mẫu to have V3',
  'grammar.verb_forms.participles': 'Mệnh đề phân từ',
  'grammar.verb_forms.verbs_both': 'V-ing vs to-V đổi nghĩa',
  'grammar.conditionals.zero': 'Điều kiện Loại 0',
  'grammar.conditionals.first': 'Điều kiện Loại 1',
  'grammar.conditionals.second': 'Điều kiện Loại 2',
  'grammar.conditionals.third': 'Điều kiện Loại 3',
  'grammar.conditionals.mixed': 'Điều kiện Hỗn hợp',
  'grammar.passive_voice': 'Câu Bị động',
  'grammar.relative_clauses': 'Mệnh đề Quan hệ',
  'grammar.reported_speech': 'Câu Tường thuật',
  'grammar.wish_clauses': 'Câu Ước (Wish / If only)',
  'grammar.causative_verbs': 'Thể Sai khiến (Have/Get done)',
  'grammar.inversion': 'Đảo ngữ',
  'grammar.subjunctive': 'Thức Giả định',
  'grammar.cleft_sentences': 'Câu Chẻ (It/Wh-cleft)',
  'grammar.ellipsis_substitution': 'Tỉnh lược & Thay thế',
  'grammar.fronting_emphasis': 'Đưa thành phần lên đầu',
  'grammar.formulaic_subjunctive': 'Giả định Cổ điển',
  'grammar.nuanced_modality': 'Sắc thái Động từ khuyết thiếu',
};

/// Builds a concrete group summary reflecting only the currently visible topics.
String describeGrammarGroup(
  GrammarTreeNode group,
  List<GrammarTreeNode> visibleTopics,
  int totalInGroup, {
  String searchQuery = '',
}) {
  if (visibleTopics.length >= totalInGroup) {
    final String? spotlight = kGrammarGroupSpotlights[group.code];
    if (spotlight != null) return spotlight;
    if (group.summaryVi.trim().isNotEmpty) return group.summaryVi.trim();
  }
  final List<String> labels = visibleTopics
      .map((GrammarTreeNode t) => kShortGrammarTopicLabels[t.code] ?? t.titleVi)
      .toList();
  if (labels.length <= 4) {
    return labels.join(', ');
  }
  if (group.code == 'grammar.tenses' &&
      searchQuery.trim().isEmpty &&
      visibleTopics.any((GrammarTreeNode t) => t.code == 'grammar.tenses.used_to_would')) {
    return '${labels[0]}, ${labels[1]}, used to/would…';
  }
  return '${labels.take(3).join(', ')}…';
}
