"""Pydantic models and constants for the AI Learning Tutor."""

from __future__ import annotations

import re
from typing import Literal

from pydantic import BaseModel, Field

MAX_MESSAGE_LENGTH = 500
MAX_HISTORY_TURNS = 6
MAX_OUTPUT_TOKENS = 650
MAX_QUIZ_OUTPUT_TOKENS = 1600
MAX_RICH_CARD_OUTPUT_TOKENS = MAX_QUIZ_OUTPUT_TOKENS
REASONING_MAX_OUTPUT_TOKENS = 2000
REASONING_MAX_QUIZ_OUTPUT_TOKENS = 3500

VALID_PREFERRED_KINDS = {
    "GRAMMAR",
    "VOCABULARY",
    "READING",
    "LISTENING",
    "SPEAKING",
    "WRITING",
}
_REMINDER_TIME_RE = re.compile(r"^([01]\d|2[0-3]):[0-5]\d$")

TutorIntent = Literal[
    "VOCAB_EXPLAIN",
    "LESSON_RECOMMEND",
    "REVIEW_YESTERDAY",
    "GRAMMAR_QA",
    "PRACTICE_PROMPT",
    "ERROR_REVIEW",
    "FSRS_STORY_DRILL",
    "DECK_GENERATE",
    "SCHEDULE_ACTION",
    "TRANSLATE_DRILL",
    "TEXT_ROLEPLAY",
    "OUT_OF_SCOPE",
]

TutorQuickAction = Literal[
    "VOCAB_EXPLAIN",
    "LESSON_RECOMMEND",
    "REVIEW_YESTERDAY",
    "PRACTICE_PROMPT",
    "ERROR_REVIEW",
    "FSRS_STORY_DRILL",
    "DECK_GENERATE",
    "SCHEDULE_ACTION",
    "TRANSLATE_DRILL",
    "TEXT_ROLEPLAY",
]

TutorPracticeSkill = Literal[
    "WRITING",
    "SPEAKING_READ_ALOUD",
    "SPEAKING_CONVERSATION",
]

TutorStatus = Literal["ok", "refused"]

RICH_TOKEN_ACTIONS = {
    "REVIEW_YESTERDAY",
    "ERROR_REVIEW",
    "FSRS_STORY_DRILL",
    "DECK_GENERATE",
    "TRANSLATE_DRILL",
    "TEXT_ROLEPLAY",
}


class TutorVocabCard(BaseModel):
    word: str
    phonetic: str = ""
    part_of_speech: str = ""
    cefr: str = "A1"
    meaning_vi: str
    example_en: str = ""
    example_vi: str = ""


class TutorLessonCard(BaseModel):
    lesson_id: str
    lesson_code: str = ""
    grammar_topic_code: str | None = None
    title: str
    kind: str = "GRAMMAR"
    cefr: str = "A1"
    reason_vi: str = ""


class TutorMiniQuiz(BaseModel):
    topic: str = ""
    question: str
    options: list[str] = Field(default_factory=list)
    correct_index: int = 0
    explanation_vi: str = ""


class TutorPracticePromptCard(BaseModel):
    skill: TutorPracticeSkill
    cefr: str = "A1"
    title: str
    prompt_en: str
    hints_vi: list[str] = Field(default_factory=list)
    suggested_words: list[str] = Field(default_factory=list)


class TutorDeckDraftCard(BaseModel):
    deck_name: str
    cefr: str = "A1"
    words: list[TutorVocabCard] = Field(default_factory=list)


class TutorScheduleActionCard(BaseModel):
    summary_vi: str
    today_goal_minutes: int | None = None
    daily_goal_minutes: int | None = None
    preferred_kinds: list[str] = Field(default_factory=list)
    reminder_enabled: bool | None = None
    reminder_time: str | None = None


class TutorClozeStoryCard(BaseModel):
    title: str
    cefr: str = "A1"
    story_en: str
    story_vi: str = ""
    target_words: list[str] = Field(default_factory=list)
    blanks: list[TutorMiniQuiz] = Field(default_factory=list)


class TutorTranslationCard(BaseModel):
    direction: str = "VI_TO_EN"
    source_text: str
    learner_text: str = ""
    natural_en: str = ""
    upgrade_en: str = ""
    fixes_vi: list[str] = Field(default_factory=list)
    hints_en: list[str] = Field(default_factory=list)
    next_source_text: str = ""


class TutorRoleplayCard(BaseModel):
    scenario_id: str = "general"
    scenario_title: str
    learner_role: str = "Learner"
    ai_role: str = "Partner"
    ai_reply_en: str
    ai_reply_vi: str = ""
    correction_vi: str = ""
    better_en: str = ""
    suggested_replies_en: list[str] = Field(default_factory=list)


class TutorResponse(BaseModel):
    status: TutorStatus
    intent: TutorIntent
    reply_vi: str
    vocab_card: TutorVocabCard | None = None
    lesson_card: TutorLessonCard | None = None
    mini_quiz: TutorMiniQuiz | None = None
    mini_quizzes: list[TutorMiniQuiz] = Field(default_factory=list)
    practice_prompt_card: TutorPracticePromptCard | None = None
    deck_draft_card: TutorDeckDraftCard | None = None
    schedule_action_card: TutorScheduleActionCard | None = None
    cloze_story_card: TutorClozeStoryCard | None = None
    translation_card: TutorTranslationCard | None = None
    roleplay_card: TutorRoleplayCard | None = None


class TutorMessageTurn(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(..., min_length=1, max_length=1600)


class TutorWordContext(BaseModel):
    selected_text: str = Field(..., min_length=1, max_length=80)
    sentence: str | None = Field(default="", max_length=600)
    surface_kind: str | None = Field(default="", max_length=40)
    cefr: str | None = Field(default="", max_length=10)


class TutorYesterdayLesson(BaseModel):
    lesson_id: str = Field(..., max_length=100)
    title: str = Field(..., max_length=200)
    kind: str = Field(default="GRAMMAR", max_length=30)
    cefr: str = Field(default="A1", max_length=10)
    score_text: str = Field(default="", max_length=50)
    topics: list[str] = Field(default_factory=list, max_length=10)


class TutorDueVocab(BaseModel):
    word: str = Field(..., max_length=100)
    meaning: str = Field(default="", max_length=300)


class TutorHardVocabItem(BaseModel):
    word: str = Field(..., max_length=100)
    meaning: str = Field(default="", max_length=300)
    part_of_speech: str = Field(default="", max_length=50)
    hard_count: int = Field(default=0, ge=0)


class TutorMistakeItem(BaseModel):
    lesson_title: str = Field(default="", max_length=200)
    kind: str = Field(default="GRAMMAR", max_length=30)
    question_prompt: str = Field(..., max_length=600)
    selected_option: str = Field(default="", max_length=300)
    correct_option: str = Field(default="", max_length=300)
    explanation: str = Field(default="", max_length=500)


class TutorScheduleSnapshot(BaseModel):
    daily_goal_minutes: int = 10
    today_goal_minutes: int = 10
    preferred_kinds: list[str] = Field(default_factory=list, max_length=6)
    reminder_enabled: bool = True
    reminder_time: str = "19:30"


class TutorRecommendedLesson(BaseModel):
    lesson_id: str = Field(..., max_length=100)
    lesson_code: str = Field(default="", max_length=100)
    grammar_topic_code: str | None = Field(default=None, max_length=100)
    title: str = Field(..., max_length=200)
    kind: str = Field(default="GRAMMAR", max_length=30)
    cefr: str = Field(default="A1", max_length=10)
    reason: str = Field(default="", max_length=300)


class TutorUserContext(BaseModel):
    current_cefr: str = Field(default="A1", max_length=10)
    target_cefr: str = Field(default="B1", max_length=10)
    weak_skills: list[str] = Field(default_factory=list, max_length=10)
    yesterday_lessons: list[TutorYesterdayLesson] = Field(default_factory=list, max_length=5)
    recent_fallback_lessons: list[TutorYesterdayLesson] = Field(default_factory=list, max_length=5)
    due_vocab: list[TutorDueVocab] = Field(default_factory=list, max_length=10)
    hard_vocab: list[TutorHardVocabItem] = Field(default_factory=list, max_length=8)
    recent_lookup_words: list[str] = Field(default_factory=list, max_length=10)
    recent_mistakes: list[TutorMistakeItem] = Field(default_factory=list, max_length=6)
    current_schedule: TutorScheduleSnapshot | None = None
    recommended_lessons: list[TutorRecommendedLesson] = Field(default_factory=list, max_length=8)


class WeeklyDigestStats(BaseModel):
    current_cefr: str = "A1"
    target_cefr: str = "B1"
    total_minutes: int = 0
    completed_lessons: int = 0
    remembered_words: int = 0
    weak_skills: list[str] = Field(default_factory=list)


class WeeklyDigestResult(BaseModel):
    summary_vi: str
    focus_next_week_vi: str
