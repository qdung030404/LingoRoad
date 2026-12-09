import '../../core/l10n/app_localizations.dart';
import 'grammar_repository.dart';

const Map<String, String> kGrammarGroupSpotlights = <String, String>{
  'grammar.foundations': 'grammar.spotlights.foundations',
  'grammar.tenses': 'grammar.spotlights.tenses',
  'grammar.questions': 'grammar.spotlights.questions',
  'grammar.quantifiers': 'grammar.spotlights.quantifiers',
  'grammar.comparatives_superlatives':
      'grammar.spotlights.comparatives_superlatives',
  'grammar.verb_forms': 'grammar.spotlights.verb_forms',
  'grammar.conditionals': 'grammar.spotlights.conditionals',
  'grammar.clauses_voice': 'grammar.spotlights.clauses_voice',
  'grammar.discourse_emphasis': 'grammar.spotlights.discourse_emphasis',
};

const Map<String, String> kShortGrammarTopicLabels = <String, String>{
  'grammar.pronouns': 'grammar.shortLabels.pronouns',
  'grammar.nouns': 'grammar.shortLabels.nouns',
  'grammar.articles': 'grammar.shortLabels.articles',
  'grammar.prepositions': 'grammar.shortLabels.prepositions',
  'grammar.conjunctions': 'grammar.shortLabels.conjunctions',
  'grammar.modals': 'grammar.shortLabels.modals',
  'grammar.tenses.present_simple': 'grammar.shortLabels.tenses_present_simple',
  'grammar.tenses.present_continuous':
      'grammar.shortLabels.tenses_present_continuous',
  'grammar.tenses.past_simple': 'grammar.shortLabels.tenses_past_simple',
  'grammar.tenses.past_continuous': 'grammar.shortLabels.tenses_past_continuous',
  'grammar.tenses.future_forms': 'grammar.shortLabels.tenses_future_forms',
  'grammar.tenses.present_perfect': 'grammar.shortLabels.tenses_present_perfect',
  'grammar.tenses.present_perfect_continuous':
      'grammar.shortLabels.tenses_present_perfect_continuous',
  'grammar.tenses.future_continuous':
      'grammar.shortLabels.tenses_future_continuous',
  'grammar.tenses.used_to_would': 'grammar.shortLabels.tenses_used_to_would',
  'grammar.tenses.past_perfect': 'grammar.shortLabels.tenses_past_perfect',
  'grammar.tenses.past_perfect_continuous':
      'grammar.shortLabels.tenses_past_perfect_continuous',
  'grammar.tenses.future_perfect': 'grammar.shortLabels.tenses_future_perfect',
  'grammar.tenses.future_perfect_continuous':
      'grammar.shortLabels.tenses_future_perfect_continuous',
  'grammar.questions.yes_no': 'grammar.shortLabels.questions_yes_no',
  'grammar.questions.wh': 'grammar.shortLabels.questions_wh',
  'grammar.questions.tag': 'grammar.shortLabels.questions_tag',
  'grammar.questions.indirect': 'grammar.shortLabels.questions_indirect',
  'grammar.questions.subject_object':
      'grammar.shortLabels.questions_subject_object',
  'grammar.quantifiers.countable_uncountable':
      'grammar.shortLabels.quantifiers_countable_uncountable',
  'grammar.quantifiers.some_any': 'grammar.shortLabels.quantifiers_some_any',
  'grammar.quantifiers.much_many_alotof':
      'grammar.shortLabels.quantifiers_much_many_alotof',
  'grammar.quantifiers.few_little':
      'grammar.shortLabels.quantifiers_few_little',
  'grammar.quantifiers.all_most_some':
      'grammar.shortLabels.quantifiers_all_most_some',
  'grammar.comparatives_superlatives.as_as':
      'grammar.shortLabels.comparatives_as_as',
  'grammar.comparatives_superlatives.comparative_adjectives':
      'grammar.shortLabels.comparatives_comparative_adjectives',
  'grammar.comparatives_superlatives.superlative_adjectives':
      'grammar.shortLabels.comparatives_superlative_adjectives',
  'grammar.comparatives_superlatives.comparative_adverbs':
      'grammar.shortLabels.comparatives_comparative_adverbs',
  'grammar.comparatives_superlatives.superlative_adverbs':
      'grammar.shortLabels.comparatives_superlative_adverbs',
  'grammar.verb_forms.gerunds': 'grammar.shortLabels.verb_forms_gerunds',
  'grammar.verb_forms.infinitives':
      'grammar.shortLabels.verb_forms_infinitives',
  'grammar.verb_forms.verbs_gerund':
      'grammar.shortLabels.verb_forms_verbs_gerund',
  'grammar.verb_forms.verbs_infinitive':
      'grammar.shortLabels.verb_forms_verbs_infinitive',
  'grammar.verb_forms.participles':
      'grammar.shortLabels.verb_forms_participles',
  'grammar.verb_forms.verbs_both': 'grammar.shortLabels.verb_forms_verbs_both',
  'grammar.conditionals.zero': 'grammar.shortLabels.conditionals_zero',
  'grammar.conditionals.first': 'grammar.shortLabels.conditionals_first',
  'grammar.conditionals.second': 'grammar.shortLabels.conditionals_second',
  'grammar.conditionals.third': 'grammar.shortLabels.conditionals_third',
  'grammar.conditionals.mixed': 'grammar.shortLabels.conditionals_mixed',
  'grammar.passive_voice': 'grammar.shortLabels.passive_voice',
  'grammar.relative_clauses': 'grammar.shortLabels.relative_clauses',
  'grammar.reported_speech': 'grammar.shortLabels.reported_speech',
  'grammar.wish_clauses': 'grammar.shortLabels.wish_clauses',
  'grammar.causative_verbs': 'grammar.shortLabels.causative_verbs',
  'grammar.inversion': 'grammar.shortLabels.inversion',
  'grammar.subjunctive': 'grammar.shortLabels.subjunctive',
  'grammar.cleft_sentences': 'grammar.shortLabels.cleft_sentences',
  'grammar.ellipsis_substitution':
      'grammar.shortLabels.ellipsis_substitution',
  'grammar.fronting_emphasis': 'grammar.shortLabels.fronting_emphasis',
  'grammar.formulaic_subjunctive':
      'grammar.shortLabels.formulaic_subjunctive',
  'grammar.nuanced_modality': 'grammar.shortLabels.nuanced_modality',
};

/// Builds a concrete group summary reflecting only the currently visible topics.
String describeGrammarGroup(
  GrammarTreeNode group,
  List<GrammarTreeNode> visibleTopics,
  int totalInGroup, {
  String searchQuery = '',
}) {
  final AppLocalizations l10n = AppLocalizations.current;
  if (visibleTopics.length >= totalInGroup) {
    final String? spotlightKey = kGrammarGroupSpotlights[group.code];
    if (spotlightKey != null) return l10n.tr(spotlightKey);
    if (group.summaryVi.trim().isNotEmpty) return group.summaryVi.trim();
  }
  final List<String> labels = visibleTopics
      .map((GrammarTreeNode t) {
        final String? key = kShortGrammarTopicLabels[t.code];
        return key != null ? l10n.tr(key) : t.titleVi;
      })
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
