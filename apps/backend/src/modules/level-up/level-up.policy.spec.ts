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
import {
  computeCooldownUntil,
  COOLDOWN_DAYS,
  countWords,
  DAY_MS,
  evaluateEligibility,
  evaluateSessionOutcome,
  isStageTimedOut,
  MCQ_TIME_GRACE_SECONDS,
  nextCefrLevel,
  roundScore,
  scoreMcqStage,
  scoreSpeakingStage,
  scoreWritingStage,
} from './level-up.policy';

describe('level-up.policy', () => {
  it('computes next CEFR level across A1 -> C2 ladder', () => {
    expect(nextCefrLevel(CefrLevel.A1)).toBe(CefrLevel.A2);
    expect(nextCefrLevel(CefrLevel.A2)).toBe(CefrLevel.B1);
    expect(nextCefrLevel(CefrLevel.B1)).toBe(CefrLevel.B2);
    expect(nextCefrLevel(CefrLevel.B2)).toBe(CefrLevel.C1);
    expect(nextCefrLevel(CefrLevel.C1)).toBe(CefrLevel.C2);
    expect(nextCefrLevel(CefrLevel.C2)).toBeNull();
  });

  it('waives active FAST_TRACK cooldown once user reaches >=80% milestone', () => {
    const now = new Date('2026-12-03T10:00:00.000Z');
    const futureCooldown = new Date(now.getTime() + 5 * DAY_MS);

    const locked = evaluateEligibility({
      currentCefr: CefrLevel.A2,
      isMilestoneReady: false,
      hasActiveSession: false,
      latestCooldownSession: {
        triggerType: LevelUpTriggerType.FAST_TRACK,
        cooldownUntil: futureCooldown,
        cooldownWaived: false,
      },
      now,
    });
    expect(locked.eligible).toBe(false);
    expect(locked.reasonCode).toBe('COOLDOWN_ACTIVE');

    const waived = evaluateEligibility({
      currentCefr: CefrLevel.A2,
      isMilestoneReady: true,
      hasActiveSession: false,
      latestCooldownSession: {
        triggerType: LevelUpTriggerType.FAST_TRACK,
        cooldownUntil: futureCooldown,
        cooldownWaived: false,
      },
      now,
    });
    expect(waived.eligible).toBe(true);
    expect(waived.triggerType).toBe(LevelUpTriggerType.MILESTONE_PROGRESS);
    expect(waived.cooldownWaived).toBe(true);

    const notWaivedTwice = evaluateEligibility({
      currentCefr: CefrLevel.A2,
      isMilestoneReady: true,
      hasActiveSession: false,
      latestCooldownSession: {
        triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
        cooldownUntil: futureCooldown,
        cooldownWaived: false,
      },
      now,
    });
    expect(notWaivedTwice.eligible).toBe(false);
  });

  it('scores 10-question MCQ Reading/Listening stages with pass=70 and floor=60', () => {
    expect(scoreMcqStage(AssessmentSkill.READING, 7, 10)).toEqual({
      score: 70,
      passed: true,
      belowFloor: false,
    });
    expect(scoreMcqStage(AssessmentSkill.LISTENING, 6, 10)).toEqual({
      score: 60,
      passed: false,
      belowFloor: false,
    });
    expect(scoreMcqStage(AssessmentSkill.READING, 5, 10)).toEqual({
      score: 50,
      passed: false,
      belowFloor: true,
    });
  });

  it('scores Speaking stage with 50/50 weighting and acoustic fallback', () => {
    expect(scoreSpeakingStage(80, 70, 'succeeded')).toEqual({
      score: 75,
      passed: true,
      belowFloor: false,
    });
    expect(scoreSpeakingStage(62, null, 'unavailable')).toEqual({
      score: 62,
      passed: false,
      belowFloor: false,
    });
    expect(scoreSpeakingStage(54, 50, 'succeeded')).toEqual({
      score: 52,
      passed: false,
      belowFloor: true,
    });
  });

  it('maps CEFR Writing evaluation to numeric score and checks thresholds', () => {
    expect(
      scoreWritingStage(EvaluationLevelStatus.EXCEEDS_EXPECTATIONS, []),
    ).toEqual({ score: 90, passed: true, belowFloor: false });
    expect(
      scoreWritingStage(EvaluationLevelStatus.MEETS_EXPECTATIONS, []),
    ).toEqual({ score: 75, passed: true, belowFloor: false });
    expect(
      scoreWritingStage(EvaluationLevelStatus.NEEDS_IMPROVEMENT, [
        { status: GrammarChecklistStatus.MASTERED },
        { status: GrammarChecklistStatus.NOT_USED },
      ]),
    ).toEqual({ score: 49, passed: false, belowFloor: true });
    expect(
      scoreWritingStage(EvaluationLevelStatus.NEEDS_IMPROVEMENT, [
        { status: GrammarChecklistStatus.MASTERED },
      ]),
    ).toEqual({ score: 58, passed: false, belowFloor: false });
  });

  it('evaluates overall PASSED, AWAITING_RETRY, and FAILED session states', () => {
    const passed = evaluateSessionOutcome([
      {
        skill: AssessmentSkill.READING,
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 80,
      },
      {
        skill: AssessmentSkill.LISTENING,
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 70,
      },
      {
        skill: AssessmentSkill.SPEAKING,
        status: LevelUpStageStatus.FAILED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 60, // >= 55 floor, avg is 71.3 >= 70
      },
      {
        skill: AssessmentSkill.WRITING,
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 75,
      },
    ]);
    expect(passed.sessionStatus).toBe(LevelUpSessionStatus.PASSED);
    expect(passed.overallScore).toBe(71.3);

    const awaitingRetry = evaluateSessionOutcome([
      {
        skill: AssessmentSkill.READING,
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 70,
      },
      {
        skill: AssessmentSkill.LISTENING,
        status: LevelUpStageStatus.FAILED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 50, // below floor 60, 1 retry left
      },
      {
        skill: AssessmentSkill.SPEAKING,
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 80,
      },
      {
        skill: AssessmentSkill.WRITING,
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        maxAttempts: 2,
        score: 75,
      },
    ]);
    expect(awaitingRetry.sessionStatus).toBe(
      LevelUpSessionStatus.AWAITING_RETRY,
    );
    expect(awaitingRetry.anyBelowFloor).toBe(true);
    expect(awaitingRetry.hasRetryableStage).toBe(true);
  });

  it('enforces MCQ timer expiry after grace buffer and abandon cooldown rules', () => {
    const expiresAt = new Date('2026-12-03T10:10:00.000Z');
    expect(
      isStageTimedOut(
        { skill: AssessmentSkill.READING, expiresAt },
        new Date(expiresAt.getTime() + MCQ_TIME_GRACE_SECONDS * 1000),
      ),
    ).toBe(false);
    expect(
      isStageTimedOut(
        { skill: AssessmentSkill.READING, expiresAt },
        new Date(expiresAt.getTime() + (MCQ_TIME_GRACE_SECONDS + 1) * 1000),
      ),
    ).toBe(true);

    const now = new Date('2026-12-03T10:00:00.000Z');
    expect(
      computeCooldownUntil(
        LevelUpSessionStatus.ABANDONED,
        [{ status: LevelUpStageStatus.PASSED }, { status: LevelUpStageStatus.PENDING }],
        now,
      ),
    ).toBeNull();

    const failCooldown = computeCooldownUntil(
      LevelUpSessionStatus.ABANDONED,
      [{ status: LevelUpStageStatus.FAILED }],
      now,
    );
    expect(failCooldown?.getTime()).toBe(now.getTime() + COOLDOWN_DAYS * DAY_MS);

    const retryThenAbandonCooldown = computeCooldownUntil(
      LevelUpSessionStatus.ABANDONED,
      [{ status: LevelUpStageStatus.IN_PROGRESS, attemptsUsed: 1 }],
      now,
    );
    expect(retryThenAbandonCooldown?.getTime()).toBe(
      now.getTime() + COOLDOWN_DAYS * DAY_MS,
    );
  });

  it('guards roundScore against non-finite values and clamps to [0, 100]', () => {
    expect(roundScore(Number.NaN)).toBe(0);
    expect(roundScore(Number.POSITIVE_INFINITY)).toBe(0);
    expect(roundScore(-12.4)).toBe(0);
    expect(roundScore(115.8)).toBe(100);
    expect(roundScore(69.64)).toBe(69.6);
  });

  it('counts only word tokens containing letters or digits (parity with mobile)', () => {
    expect(countWords('')).toBe(0);
    expect(countWords('   ... --- !!! ??? ')).toBe(0);
    expect(countWords('Hello, world! - 2026 ...')).toBe(3);
    expect(countWords('Học tiếng Anh mỗi ngày để đạt B2.')).toBe(8);
  });
});
