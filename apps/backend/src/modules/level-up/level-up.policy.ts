import {
  AssessmentSkill,
  CefrLevel,
  LevelUpSessionStatus,
  LevelUpStageStatus,
  LevelUpTriggerType,
} from '@prisma/client';
import {
  EvaluationLevelStatus,
  GrammarChecklistStatus,
} from '../ml/dto/evaluate-cefr-writing.dto';

export const CEFR_LADDER: readonly CefrLevel[] = [
  'A1',
  'A2',
  'B1',
  'B2',
  'C1',
  'C2',
];

export const LEVEL_UP_SKILLS: readonly AssessmentSkill[] = [
  AssessmentSkill.READING,
  AssessmentSkill.LISTENING,
  AssessmentSkill.SPEAKING,
  AssessmentSkill.WRITING,
];

export const MILESTONE_READY_RATIO = 0.8;
export const SESSION_WINDOW_DAYS = 7;
export const COOLDOWN_DAYS = 7;
export const MCQ_ITEM_COUNT = 10;
export const MCQ_TIME_LIMIT_SECONDS = 600;
export const MCQ_TIME_GRACE_SECONDS = 3;
export const MAX_STAGE_ATTEMPTS = 2;
export const OVERALL_PASS_THRESHOLD = 70;
export const WRITING_MIN_WORD_COUNT = 30;
export const WRITING_MAX_WORD_COUNT = 1500;

export const DAY_MS = 24 * 60 * 60 * 1000;

export const STAGE_THRESHOLDS: Record<
  AssessmentSkill,
  { pass: number; floor: number }
> = {
  READING: { pass: 70, floor: 60 },
  LISTENING: { pass: 70, floor: 60 },
  SPEAKING: { pass: 65, floor: 55 },
  WRITING: { pass: 70, floor: 55 },
};

export const INITIAL_THETA_BY_CEFR: Record<CefrLevel, number> = {
  A1: -1.6,
  A2: -0.8,
  B1: 0.1,
  B2: 0.9,
  C1: 1.6,
  C2: 2.1,
};

export type EligibilityReasonCode =
  | 'MILESTONE_READY'
  | 'FAST_TRACK_AVAILABLE'
  | 'ACTIVE_SESSION_EXISTS'
  | 'COOLDOWN_ACTIVE'
  | 'MAX_LEVEL_REACHED';

export interface EligibilityDecision {
  eligible: boolean;
  reasonCode: EligibilityReasonCode;
  triggerType: LevelUpTriggerType | null;
  cooldownUntil: Date | null;
  cooldownWaived: boolean;
}

export interface StageScoreOutcome {
  score: number;
  passed: boolean;
  belowFloor: boolean;
}

export interface SessionOutcomeEvaluation {
  allStagesCompleted: boolean;
  sessionStatus: LevelUpSessionStatus;
  overallScore: number | null;
  anyBelowFloor: boolean;
  hasRetryableStage: boolean;
}

export function cefrRank(level: CefrLevel): number {
  return CEFR_LADDER.indexOf(level);
}

export function nextCefrLevel(
  current: CefrLevel | null | undefined,
): CefrLevel | null {
  const effective = current ?? CefrLevel.A1;
  const idx = cefrRank(effective);
  if (idx < 0 || idx >= CEFR_LADDER.length - 1) return null;
  return CEFR_LADDER[idx + 1];
}

export function maxCefr(
  a: CefrLevel | null | undefined,
  b: CefrLevel | null | undefined,
): CefrLevel | null {
  if (!a) return b ?? null;
  if (!b) return a;
  return cefrRank(a) >= cefrRank(b) ? a : b;
}

export function roundScore(value: number): number {
  if (!Number.isFinite(value)) return 0;
  const clamped = Math.max(0, Math.min(100, value));
  return Math.round(clamped * 10) / 10;
}

export function isMcqSkill(skill: AssessmentSkill): boolean {
  return skill === AssessmentSkill.READING || skill === AssessmentSkill.LISTENING;
}

export function isStageTimedOut(
  stage: { skill: AssessmentSkill; expiresAt: Date | null },
  now: Date,
  graceSeconds: number = MCQ_TIME_GRACE_SECONDS,
): boolean {
  if (!isMcqSkill(stage.skill) || !stage.expiresAt) return false;
  return now.getTime() > stage.expiresAt.getTime() + graceSeconds * 1000;
}

export function evaluateEligibility(input: {
  currentCefr: CefrLevel;
  isMilestoneReady: boolean;
  hasActiveSession: boolean;
  latestCooldownSession: {
    triggerType: LevelUpTriggerType;
    cooldownUntil: Date | null;
    cooldownWaived: boolean;
  } | null;
  now: Date;
}): EligibilityDecision {
  const target = nextCefrLevel(input.currentCefr);
  if (!target) {
    return {
      eligible: false,
      reasonCode: 'MAX_LEVEL_REACHED',
      triggerType: null,
      cooldownUntil: null,
      cooldownWaived: false,
    };
  }

  if (input.hasActiveSession) {
    return {
      eligible: false,
      reasonCode: 'ACTIVE_SESSION_EXISTS',
      triggerType: null,
      cooldownUntil: null,
      cooldownWaived: false,
    };
  }

  const cooldownUntil = input.latestCooldownSession?.cooldownUntil ?? null;
  if (cooldownUntil && cooldownUntil.getTime() > input.now.getTime()) {
    const canWaiveForMilestone =
      input.latestCooldownSession?.triggerType ===
        LevelUpTriggerType.FAST_TRACK &&
      !input.latestCooldownSession.cooldownWaived &&
      input.isMilestoneReady;

    if (canWaiveForMilestone) {
      return {
        eligible: true,
        reasonCode: 'MILESTONE_READY',
        triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
        cooldownUntil: null,
        cooldownWaived: true,
      };
    }

    return {
      eligible: false,
      reasonCode: 'COOLDOWN_ACTIVE',
      triggerType: null,
      cooldownUntil,
      cooldownWaived: false,
    };
  }

  return {
    eligible: true,
    reasonCode: input.isMilestoneReady
      ? 'MILESTONE_READY'
      : 'FAST_TRACK_AVAILABLE',
    triggerType: input.isMilestoneReady
      ? LevelUpTriggerType.MILESTONE_PROGRESS
      : LevelUpTriggerType.FAST_TRACK,
    cooldownUntil: null,
    cooldownWaived: false,
  };
}

export function scoreMcqStage(
  skill: typeof AssessmentSkill.READING | typeof AssessmentSkill.LISTENING,
  correctCount: number,
  totalItems: number = MCQ_ITEM_COUNT,
): StageScoreOutcome {
  const safeTotal = totalItems > 0 ? totalItems : MCQ_ITEM_COUNT;
  const safeCorrect = Math.max(0, Math.min(correctCount, safeTotal));
  const score = roundScore((safeCorrect / safeTotal) * 100);
  const threshold = STAGE_THRESHOLDS[skill];
  return {
    score,
    passed: score >= threshold.pass,
    belowFloor: score < threshold.floor,
  };
}

export function scoreSpeakingStage(
  acousticOverall: number,
  contentOverall: number | null | undefined,
  contentStatus: string | null | undefined,
): StageScoreOutcome {
  const useContent =
    contentStatus === 'succeeded' &&
    typeof contentOverall === 'number' &&
    Number.isFinite(contentOverall);
  const rawScore = useContent
    ? 0.5 * acousticOverall + 0.5 * contentOverall
    : acousticOverall;
  const score = roundScore(rawScore);
  const threshold = STAGE_THRESHOLDS[AssessmentSkill.SPEAKING];
  return {
    score,
    passed: score >= threshold.pass,
    belowFloor: score < threshold.floor,
  };
}

export function scoreWritingStage(
  status: EvaluationLevelStatus | string,
  grammarChecklist: ReadonlyArray<{ status: GrammarChecklistStatus | string }> = [],
): StageScoreOutcome {
  let rawScore: number;
  if (status === EvaluationLevelStatus.EXCEEDS_EXPECTATIONS) {
    rawScore = 90;
  } else if (status === EvaluationLevelStatus.MEETS_EXPECTATIONS) {
    rawScore = 75;
  } else {
    const totalPoints = grammarChecklist.length;
    const masteredPoints = grammarChecklist.filter(
      (item) => item.status === GrammarChecklistStatus.MASTERED,
    ).length;
    const ratio = totalPoints > 0 ? masteredPoints / totalPoints : 0;
    rawScore = 40 + Math.round(18 * ratio);
  }
  const score = roundScore(rawScore);
  const threshold = STAGE_THRESHOLDS[AssessmentSkill.WRITING];
  return {
    score,
    passed: score >= threshold.pass,
    belowFloor: score < threshold.floor,
  };
}

export function evaluateSessionOutcome(
  stages: ReadonlyArray<{
    skill: AssessmentSkill;
    status: LevelUpStageStatus;
    attemptsUsed: number;
    maxAttempts: number;
    score: number | null;
  }>,
): SessionOutcomeEvaluation {
  const stageMap = new Map(stages.map((s) => [s.skill, s]));
  const allPresent = LEVEL_UP_SKILLS.every((skill) => stageMap.has(skill));
  const allCompleted =
    allPresent &&
    stages.every(
      (s) =>
        (s.status === LevelUpStageStatus.PASSED ||
          s.status === LevelUpStageStatus.FAILED) &&
        typeof s.score === 'number' &&
        Number.isFinite(s.score),
    );

  if (!allCompleted) {
    return {
      allStagesCompleted: false,
      sessionStatus: LevelUpSessionStatus.IN_PROGRESS,
      overallScore: null,
      anyBelowFloor: false,
      hasRetryableStage: false,
    };
  }

  const totalScore = stages.reduce((sum, s) => sum + (s.score ?? 0), 0);
  const overallScore = roundScore(totalScore / LEVEL_UP_SKILLS.length);
  const anyBelowFloor = stages.some(
    (s) => (s.score ?? 0) < STAGE_THRESHOLDS[s.skill].floor,
  );
  const overallPassed =
    overallScore >= OVERALL_PASS_THRESHOLD && !anyBelowFloor;

  const hasRetryableStage = stages.some(
    (s) =>
      (s.score ?? 0) < STAGE_THRESHOLDS[s.skill].pass &&
      s.attemptsUsed < s.maxAttempts,
  );

  if (overallPassed) {
    return {
      allStagesCompleted: true,
      sessionStatus: LevelUpSessionStatus.PASSED,
      overallScore,
      anyBelowFloor,
      hasRetryableStage,
    };
  }

  return {
    allStagesCompleted: true,
    sessionStatus: hasRetryableStage
      ? LevelUpSessionStatus.AWAITING_RETRY
      : LevelUpSessionStatus.FAILED,
    overallScore,
    anyBelowFloor,
    hasRetryableStage,
  };
}

export function computeCooldownUntil(
  status: LevelUpSessionStatus,
  stages: ReadonlyArray<{ status: LevelUpStageStatus; attemptsUsed?: number }>,
  completedAt: Date,
): Date | null {
  if (status === LevelUpSessionStatus.FAILED) {
    return new Date(completedAt.getTime() + COOLDOWN_DAYS * DAY_MS);
  }
  if (
    status === LevelUpSessionStatus.ABANDONED &&
    stages.some(
      (s) =>
        s.status === LevelUpStageStatus.FAILED ||
        ((s.attemptsUsed ?? 0) > 0 &&
          s.status === LevelUpStageStatus.IN_PROGRESS),
    )
  ) {
    return new Date(completedAt.getTime() + COOLDOWN_DAYS * DAY_MS);
  }
  return null;
}

const WORD_CHAR_REGEX = /[\p{L}\p{N}]/u;

export function countWords(text: string): number {
  const trimmed = text.trim();
  if (!trimmed) return 0;
  return trimmed
    .split(/\s+/)
    .filter((token) => token.length > 0 && WORD_CHAR_REGEX.test(token)).length;
}
