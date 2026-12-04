import 'dotenv/config';
import {
  CefrLevel,
  CefrLevelSource,
  LearningAttemptStatus,
  LearningKind,
  NotificationTargetType,
  NotificationType,
  Prisma,
  PrismaClient,
  SessionStatus,
  SkillLevelSource,
} from '@prisma/client';
import { MILESTONE_CEFR_ORDER } from '../src/modules/planning/planning-progress.helpers';

export interface SeedLevelUpTestUserOptions {
  email: string;
  fromCefr: CefrLevel;
  milestoneReady: boolean;
}

function resolveTargetTier(fromCefr: CefrLevel): CefrLevel {
  const idx = MILESTONE_CEFR_ORDER.indexOf(fromCefr);
  if (idx < 0 || idx >= MILESTONE_CEFR_ORDER.length - 1) {
    throw new Error(
      `Không thể nâng bậc từ "${fromCefr}". Hãy chọn một bậc trong A1, A2, B1, B2, C1.`,
    );
  }
  return MILESTONE_CEFR_ORDER[idx + 1];
}

function parseFromCefr(raw: string | undefined): CefrLevel {
  const normalized = (raw ?? 'A2').trim().toUpperCase();
  if (MILESTONE_CEFR_ORDER.includes(normalized as CefrLevel)) {
    return normalized as CefrLevel;
  }
  throw new Error(
    `TEST_FROM_CEFR="${normalized}" không hợp lệ. Chỉ chấp nhận A1, A2, B1, B2, C1.`,
  );
}

/**
 * Prepares an existing learner account for testing the 4-stage CEFR Level-Up feature
 * without overwriting authentication identity fields (firebaseUid, provider, passwordHash, role).
 */
export async function seedLevelUpTestUser(
  prisma: PrismaClient,
  options: SeedLevelUpTestUserOptions,
): Promise<{
  userId: string;
  email: string;
  fromCefr: CefrLevel;
  toCefr: CefrLevel;
  seededLessons: number;
  totalLevelLessons: number;
}> {
  const email = options.email.trim().toLowerCase();
  const fromCefr = options.fromCefr;
  const toCefr = resolveTargetTier(fromCefr);

  const user = await prisma.user.findUnique({
    where: { email },
    select: { id: true, email: true, firebaseUid: true, status: true },
  });
  if (!user) {
    throw new Error(
      `Không tìm thấy tài khoản "${email}" trong bảng users. Hãy đăng nhập 1 lần trên App trước để đồng bộ Firebase UID.`,
    );
  }
  if (user.status !== 'ACTIVE') {
    throw new Error(
      `Tài khoản "${email}" hiện có trạng thái ${user.status}, không thể dùng để kiểm thử.`,
    );
  }

  const now = new Date();

  await prisma.userProfile.upsert({
    where: { userId: user.id },
    create: {
      userId: user.id,
      currentCefr: fromCefr,
      currentCefrSource: CefrLevelSource.PLACEMENT,
      currentCefrUpdatedAt: now,
      targetCefr: toCefr,
      dailyGoalMinutes: 10,
      onboardingCompletedAt: now,
    },
    update: {
      currentCefr: fromCefr,
      currentCefrSource: CefrLevelSource.PLACEMENT,
      currentCefrUpdatedAt: now,
      targetCefr: toCefr,
      onboardingCompletedAt: now,
    },
  });

  const latestPlacement = await prisma.placementSession.findFirst({
    where: { userId: user.id, status: SessionStatus.COMPLETED },
    orderBy: [{ completedAt: 'desc' }, { startedAt: 'desc' }],
    select: { id: true, estimatedCefr: true },
  });

  if (!latestPlacement || latestPlacement.estimatedCefr !== fromCefr) {
    await prisma.placementSession.create({
      data: {
        userId: user.id,
        status: SessionStatus.COMPLETED,
        currentItemIndex: 10,
        totalItems: 10,
        correctCount: 8,
        estimatedCefr: fromCefr,
        confidenceScore: 0.9,
        skillResults: {
          reading: {
            estimatedCefr: fromCefr,
            correctCount: 4,
            totalItems: 5,
            status: 'PROVISIONAL',
          },
          listening: {
            estimatedCefr: fromCefr,
            correctCount: 4,
            totalItems: 5,
            status: 'PROVISIONAL',
          },
          speaking: { estimatedCefr: null, status: 'NOT_ASSESSED' },
          writing: { estimatedCefr: null, status: 'NOT_ASSESSED' },
        },
        startedAt: new Date(now.getTime() - 10 * 60_000),
        completedAt: now,
      },
    });
  }

  await prisma.learningSkillLevel.upsert({
    where: {
      userId_kind: { userId: user.id, kind: LearningKind.READING },
    },
    create: {
      userId: user.id,
      kind: LearningKind.READING,
      cefrLevel: fromCefr,
      source: SkillLevelSource.PLACEMENT,
      changedAt: now,
    },
    update: {
      cefrLevel: fromCefr,
      source: SkillLevelSource.PLACEMENT,
      changedAt: now,
    },
  });

  let seededLessons = 0;
  let totalLevelLessons = 0;

  if (options.milestoneReady) {
    const levelLessons = await prisma.learningLesson.findMany({
      where: {
        published: true,
        OR: [
          {
            kind: LearningKind.GRAMMAR,
            grammarTopic: { cefrLevel: fromCefr },
          },
          {
            kind: { in: [LearningKind.READING, LearningKind.LISTENING] },
            unit: { cefrLevel: fromCefr },
          },
        ],
      },
      orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
    });

    totalLevelLessons = levelLessons.length;
    if (totalLevelLessons === 0) {
      throw new Error(
        `Chưa có bài học nào được publish ở bậc ${fromCefr}. Hãy chạy "npm run seed:all" trước.`,
      );
    }

    const targetCompletedCount = Math.ceil(totalLevelLessons * 0.8);
    const existingCompleted = await prisma.learningAttempt.findMany({
      where: {
        userId: user.id,
        status: LearningAttemptStatus.COMPLETED,
        lessonId: { in: levelLessons.map((l) => l.id) },
      },
      select: { lessonId: true },
      distinct: ['lessonId'],
    });
    const completedSet = new Set(existingCompleted.map((row) => row.lessonId));

    for (const lesson of levelLessons) {
      if (completedSet.size >= targetCompletedCount) break;
      if (completedSet.has(lesson.id)) continue;

      const content = lesson.content as Prisma.JsonObject | null;
      const questions = Array.isArray(content?.questions)
        ? content.questions
        : [];
      const totalQuestions = Math.max(1, questions.length);

      await prisma.learningAttempt.create({
        data: {
          userId: user.id,
          lessonId: lesson.id,
          status: LearningAttemptStatus.COMPLETED,
          phase: 'QUIZ',
          positionIndex: totalQuestions - 1,
          contentVersion: lesson.contentVersion,
          correctCount: totalQuestions,
          totalQuestions,
          lessonSnapshot: {
            id: lesson.id,
            code: lesson.code,
            kind: lesson.kind,
            title: lesson.title,
          },
          contentSnapshot: lesson.content as Prisma.InputJsonValue,
          submittedAt: now,
        },
      });
      completedSet.add(lesson.id);
      seededLessons++;
    }

    await prisma.userNotification.upsert({
      where: {
        userId_dedupeKey: {
          userId: user.id,
          dedupeKey: `level_up_ready:${fromCefr}:${toCefr}`,
        },
      },
      create: {
        userId: user.id,
        type: NotificationType.LEVEL_UP_READY,
        title: `Sẵn sàng nâng bậc ${toCefr}!`,
        body: `Bạn đã hoàn thành ${completedSet.size}/${totalLevelLessons} bài học bậc ${fromCefr}. Làm bài đánh giá 4 kỹ năng để mở khóa ${toCefr}.`,
        targetType: NotificationTargetType.LEVEL_UP,
        targetPayload: {
          fromCefr,
          toCefr,
          triggerType: 'MILESTONE_PROGRESS',
        },
        dedupeKey: `level_up_ready:${fromCefr}:${toCefr}`,
      },
      update: {},
    });
  }

  return {
    userId: user.id,
    email: user.email,
    fromCefr,
    toCefr,
    seededLessons,
    totalLevelLessons,
  };
}

async function main(): Promise<void> {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    throw new Error('Set DATABASE_URL to the target database.');
  }
  const databaseName = new URL(databaseUrl).pathname.slice(1);
  if (!/^(lingoroad(_(demo|test))?|postgres)$/.test(databaseName)) {
    throw new Error(
      'Seed CLI only accepts databases named lingoroad, lingoroad_demo, lingoroad_test or postgres.',
    );
  }

  const email = process.env.TEST_USER_EMAIL ?? 'krito7900@gmail.com';
  const fromCefr = parseFromCefr(process.env.TEST_FROM_CEFR);
  const milestoneReady = process.env.TEST_MILESTONE_READY !== 'false';

  const prisma = new PrismaClient();
  try {
    const result = await seedLevelUpTestUser(prisma, {
      email,
      fromCefr,
      milestoneReady,
    });
    console.log(
      `Prepared Level-Up test user ${result.email} (id=${result.userId}): ${result.fromCefr} -> ${result.toCefr}, ` +
        `milestoneReady=${milestoneReady}, newlySeededLessons=${result.seededLessons}, totalLevelLessons=${result.totalLevelLessons}`,
    );
  } finally {
    await prisma.$disconnect();
  }
}

if (require.main === module) {
  main().catch((error: unknown) => {
    console.error(
      error instanceof Error
        ? error.message
        : 'Level-Up test user seed failed.',
    );
    process.exitCode = 1;
  });
}
