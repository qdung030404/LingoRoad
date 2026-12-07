export interface CatHistoryEntry {
  a: number;
  b: number;
  c: number;
  correct: boolean;
}

export interface CatCandidate {
  item_id: string;
  a: number;
  b: number;
  c: number;
}

export interface CatSelectResponse {
  theta: number;
  se: number;
  next_item_id: string | null;
}

export interface SpeechScoreResponse {
  transcript: string;
  accuracy: number;
  completeness: number;
  fluency: number;
  total: number;
  duration_seconds: number;
  model_version: string;
  feedback_vi: string;
}

export interface AdvisorPathEntry {
  code: string;
  name: string;
  mastery: number;
  reason: string;
}

export interface AdvisorResponse {
  answer: string;
}

export interface ExerciseItem {
  stem: string;
  options: string[];
  correct_answer: string;
  explanation_vi: string;
}

export interface ExerciseResponse {
  exercises: ExerciseItem[];
  model_version: string;
}

export interface AweCriteriaScores {
  task_achievement: number;
  coherence_cohesion: number;
  lexical_resource: number;
  grammatical_accuracy: number;
}

export interface AweFeedbackItem {
  sentence: string;
  issue: string;
  suggestion: string;
}

export interface AweResponse {
  scores: AweCriteriaScores;
  feedback: AweFeedbackItem[];
  overall_vi: string;
}

export type CefrWritingLevelStatus =
  | 'EXCEEDS_EXPECTATIONS'
  | 'MEETS_EXPECTATIONS'
  | 'NEEDS_IMPROVEMENT';

export type CefrWritingGrammarChecklistStatus =
  | 'MASTERED'
  | 'ATTEMPTED_WITH_ERRORS'
  | 'NOT_USED';

export interface CefrWritingLevelEvaluation {
  status: CefrWritingLevelStatus;
  summary_vi: string;
  encouragement_vi: string;
}

export interface CefrWritingGrammarChecklistItem {
  grammar_point: string;
  status: CefrWritingGrammarChecklistStatus;
  evidence_sentence?: string;
  feedback_vi: string;
}

export interface CefrWritingFeedbackItem {
  original_sentence: string;
  issue_vi: string;
  suggestion: string;
  explanation_vi?: string;
}

export interface CefrWritingEvaluationResult {
  level_evaluation: CefrWritingLevelEvaluation;
  grammar_checklist: CefrWritingGrammarChecklistItem[];
  improvement_steps: string[];
  feedback: CefrWritingFeedbackItem[];
  overall_comment_vi: string;
}

export interface CefrWritingEvaluationRequest {
  task_type?: 'TASK_1' | 'TASK_2';
  task_prompt: string;
  essay: string;
  target_cefr?: string;
  target_grammars?: string[];
}

export interface KtEvent {
  q_idx: number;
  part: number;
  correct: number;
  elapsed: number;
  lag: number;
}

export interface KtPredictResponse {
  p_next: number[];
}

export interface ReadingExplainRequest {
  source_kind?: 'READING' | 'LISTENING';
  passage: string;
  question_prompt: string;
  question_type: 'MULTIPLE_CHOICE' | 'GAP_FILL' | 'TRUE_FALSE_NOT_GIVEN';
  options: string[];
  selected_option: string;
  correct_option: string;
  evidence?: string;
  curriculum_explanation?: string;
  cefr?: string;
  locale?: string;
}

export interface ReadingExplainResponse {
  explanation: string;
  model_version?: string;
}

export type TutorIntent =
  | 'VOCAB_EXPLAIN'
  | 'LESSON_RECOMMEND'
  | 'REVIEW_YESTERDAY'
  | 'GRAMMAR_QA'
  | 'PRACTICE_PROMPT'
  | 'ERROR_REVIEW'
  | 'FSRS_STORY_DRILL'
  | 'DECK_GENERATE'
  | 'SCHEDULE_ACTION'
  | 'TRANSLATE_DRILL'
  | 'TEXT_ROLEPLAY'
  | 'OUT_OF_SCOPE';

export type TutorQuickAction =
  | 'VOCAB_EXPLAIN'
  | 'LESSON_RECOMMEND'
  | 'REVIEW_YESTERDAY'
  | 'PRACTICE_PROMPT'
  | 'ERROR_REVIEW'
  | 'FSRS_STORY_DRILL'
  | 'DECK_GENERATE'
  | 'SCHEDULE_ACTION'
  | 'TRANSLATE_DRILL'
  | 'TEXT_ROLEPLAY';

export type TutorPracticeSkill =
  | 'WRITING'
  | 'SPEAKING_READ_ALOUD'
  | 'SPEAKING_CONVERSATION';

export interface TutorPracticePromptCard {
  skill: TutorPracticeSkill;
  cefr: string;
  title: string;
  prompt_en: string;
  hints_vi: string[];
  suggested_words: string[];
}

export interface TutorVocabCard {
  word: string;
  phonetic: string;
  part_of_speech: string;
  cefr: string;
  meaning_vi: string;
  example_en: string;
  example_vi: string;
}

export interface TutorLessonCard {
  lesson_id: string;
  lesson_code?: string;
  grammar_topic_code?: string | null;
  title: string;
  kind: string;
  cefr: string;
  reason_vi: string;
}

export interface TutorMiniQuiz {
  topic: string;
  question: string;
  options: string[];
  correct_index: number;
  explanation_vi: string;
}

export interface TutorDeckDraftCard {
  deck_name: string;
  cefr: string;
  words: TutorVocabCard[];
}

export interface TutorScheduleActionCard {
  summary_vi: string;
  today_goal_minutes: number | null;
  daily_goal_minutes: number | null;
  preferred_kinds: string[];
  reminder_enabled: boolean | null;
  reminder_time: string | null;
}

export interface TutorClozeStoryCard {
  title: string;
  cefr: string;
  story_en: string;
  story_vi: string;
  target_words: string[];
  blanks: TutorMiniQuiz[];
}

export interface TutorTranslationCard {
  direction: string;
  source_text: string;
  learner_text: string;
  natural_en: string;
  upgrade_en: string;
  fixes_vi: string[];
  hints_en: string[];
  next_source_text: string;
}

export interface TutorRoleplayCard {
  scenario_id: string;
  scenario_title: string;
  learner_role: string;
  ai_role: string;
  ai_reply_en: string;
  ai_reply_vi: string;
  correction_vi: string;
  better_en: string;
  suggested_replies_en: string[];
}

export interface TutorYesterdayLesson {
  lesson_id: string;
  title: string;
  kind: string;
  cefr: string;
  score_text: string;
  topics: string[];
}

export interface TutorDueVocab {
  word: string;
  meaning: string;
}

export interface TutorHardVocabItem {
  word: string;
  meaning: string;
  part_of_speech: string;
  hard_count: number;
}

export interface TutorMistakeItem {
  lesson_title: string;
  kind: string;
  question_prompt: string;
  selected_option: string;
  correct_option: string;
  explanation: string;
}

export interface TutorScheduleSnapshot {
  daily_goal_minutes: number;
  today_goal_minutes: number;
  preferred_kinds: string[];
  reminder_enabled: boolean;
  reminder_time: string;
}

export interface TutorRecommendedLesson {
  lesson_id: string;
  lesson_code?: string;
  grammar_topic_code?: string | null;
  title: string;
  kind: string;
  cefr: string;
  reason: string;
}

export interface TutorUserContext {
  current_cefr: string;
  target_cefr: string;
  weak_skills: string[];
  yesterday_lessons: TutorYesterdayLesson[];
  recent_fallback_lessons: TutorYesterdayLesson[];
  due_vocab: TutorDueVocab[];
  hard_vocab?: TutorHardVocabItem[];
  recent_lookup_words?: string[];
  recent_mistakes?: TutorMistakeItem[];
  current_schedule?: TutorScheduleSnapshot | null;
  recommended_lessons: TutorRecommendedLesson[];
}

export interface TutorMessageTurn {
  role: 'user' | 'assistant';
  content: string;
}

export interface TutorWordContext {
  selected_text: string;
  sentence?: string;
  surface_kind?: string;
  cefr?: string;
}

export interface TutorChatRequest {
  message: string;
  quick_action?: TutorQuickAction;
  history: TutorMessageTurn[];
  context: TutorUserContext;
  word_context?: TutorWordContext;
}

export interface TutorChatResponse {
  status: 'ok' | 'refused';
  intent: TutorIntent;
  reply_vi: string;
  vocab_card: TutorVocabCard | null;
  lesson_card: TutorLessonCard | null;
  mini_quiz: TutorMiniQuiz | null;
  mini_quizzes?: TutorMiniQuiz[];
  practice_prompt_card: TutorPracticePromptCard | null;
  deck_draft_card?: TutorDeckDraftCard | null;
  schedule_action_card?: TutorScheduleActionCard | null;
  cloze_story_card?: TutorClozeStoryCard | null;
  translation_card?: TutorTranslationCard | null;
  roleplay_card?: TutorRoleplayCard | null;
}

export interface WeeklyDigestMlRequest {
  current_cefr: string;
  target_cefr: string;
  total_minutes: number;
  completed_lessons: number;
  remembered_words: number;
  weak_skills: string[];
}

export interface WeeklyDigestMlResponse {
  summary_vi: string;
  focus_next_week_vi: string;
}

export interface MlWordLookupRequest {
  text: string;
  sentence?: string;
}

export interface MlWordLookupSense {
  pos: string;
  definition_vi: string;
  example_en?: string;
  example_vi?: string;
}

export interface MlWordLookupResponse {
  word: string;
  lemma?: string;
  phonetic?: string;
  senses: MlWordLookupSense[];
}
