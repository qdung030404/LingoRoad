import { HttpException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { createHash, randomBytes } from 'crypto';
import { MlClientService } from '../ml/ml-client.service';
import { PrismaService } from '../prisma/prisma.service';
import { conversationPreparation, roleplayScenarios } from './conversation-preparation';
import { conversationVoices, VoiceLiveConfig } from './voice-live.config';

export interface RoleplayHelperDeps {
  prisma: PrismaService;
  config: VoiceLiveConfig;
  ml: MlClientService;
}

type TaskTurn = { role: string; transcript: string };
export type RoleplayTaskDecision = {
  id: string;
  titleVi: string;
  titleEn: string;
  completed: boolean;
  quote: string | null;
  feedbackVi: string;
};
export type RoleplayTaskCheck = {
  basisHash: string;
  taskResults: RoleplayTaskDecision[];
};

// An assistant reply after the last learner turn cannot complete another task.
export function roleplayTaskTurns<T extends TaskTurn>(turns: readonly T[]): T[] {
  const relevant = turns.filter(turn => turn.transcript.trim());
  const lastUser = relevant.map(turn => turn.role).lastIndexOf('USER');
  return relevant.slice(0, lastUser + 1);
}

export function roleplayTaskBasisHash(turns: readonly TaskTurn[]): string {
  return createHash('sha256').update(JSON.stringify(
    roleplayTaskTurns(turns).map(turn => [turn.role, turn.transcript.trim()]),
  )).digest('hex');
}

export function groundedRoleplayTaskResults(
  tasks: readonly Record<string, any>[],
  turns: readonly TaskTurn[],
  results: unknown,
): RoleplayTaskDecision[] {
  const byId = new Map<string, any>(
    Array.isArray(results) ? results.filter(item => item && typeof item.id === 'string').map(item => [item.id, item]) : [],
  );
  const transcript = turns.filter(turn => turn.role === 'USER').map(turn => turn.transcript).join('\n');
  return tasks.map(task => {
    const id = String(task.id ?? '');
    const item = byId.get(id);
    const quote = typeof item?.quote === 'string' ? item.quote.trim() : '';
    const completed = item?.completed === true && !!quote && transcript.includes(quote);
    const feedbackVi = typeof item?.feedbackVi === 'string' && item.feedbackVi.trim() &&
      (completed || item.completed === false)
      ? item.feedbackVi.trim()
      : completed
        ? 'Bạn đã hoàn thành nhiệm vụ này trong cuộc trò chuyện.'
        : 'Nhiệm vụ này chưa được thực hiện trong phiên trò chuyện.';
    return { id, titleVi: String(task.titleVi ?? ''), titleEn: String(task.titleEn ?? ''),
      completed, quote: completed ? quote : null, feedbackVi };
  });
}

export function mergePromptPreparationHelper(code: string, rawPrep: unknown) {
  const defaultPrep = conversationPreparation(code);
  const dbPrep =
    rawPrep && typeof rawPrep === 'object' && !Array.isArray(rawPrep)
      ? (rawPrep as Record<string, unknown>)
      : null;
  if (!dbPrep) return defaultPrep;
  return {
    ...defaultPrep,
    ...(typeof dbPrep.goal === 'string' && dbPrep.goal.trim() ? { goal: dbPrep.goal } : {}),
    ...(typeof dbPrep.sceneImageUrl === 'string' && dbPrep.sceneImageUrl.trim()
      ? { sceneImageUrl: dbPrep.sceneImageUrl }
      : {}),
    ...(dbPrep.roleplay && typeof dbPrep.roleplay === 'object' && !Array.isArray(dbPrep.roleplay)
      ? { roleplay: { ...(defaultPrep.roleplay ?? {}), ...(dbPrep.roleplay as Record<string, unknown>) } }
      : {}),
    ...(Array.isArray(dbPrep.vocabulary) && dbPrep.vocabulary.length > 0
      ? { vocabulary: dbPrep.vocabulary }
      : {}),
    ...(Array.isArray(dbPrep.phrases) && dbPrep.phrases.length > 0
      ? { phrases: dbPrep.phrases }
      : {}),
  };
}

export function extractCompletedTasksFromSessionHelper(session: {
  topicSnapshot: unknown;
  assessment: unknown;
}): string[] {
  const ids = new Set<string>();
  const assessment = session.assessment as Record<string, any> | null;
  const taskResults = assessment?.content?.taskResults;
  if (
    assessment?.content?.status === 'succeeded' &&
    Array.isArray(taskResults) &&
    taskResults.length > 0
  ) {
    for (const item of taskResults) {
      if (item?.completed === true && typeof item.id === 'string' && item.id) {
        ids.add(item.id);
      }
    }
    return [...ids];
  }
  const snap = session.topicSnapshot as Record<string, any> | null;
  if (Array.isArray(snap?.completedTaskIds)) {
    for (const id of snap.completedTaskIds) {
      if (typeof id === 'string' && id) ids.add(id);
    }
  }
  if (Array.isArray(taskResults)) {
    for (const item of taskResults) {
      if (item?.completed === true && typeof item.id === 'string' && item.id) {
        ids.add(item.id);
      }
    }
  }
  return [...ids];
}

export function isOwnedCustomRoleplayHelper(
  prompt: { published?: boolean; code?: string; preparation?: unknown } | null | undefined,
  userId: string,
): boolean {
  if (
    !prompt ||
    prompt.published !== false ||
    typeof prompt.code !== 'string' ||
    !prompt.code.startsWith('roleplay-custom-')
  ) {
    return false;
  }
  const prep = prompt.preparation as Record<string, any> | null;
  return prep?.roleplay?.ownerUserId === userId;
}

export async function ensureRoleplayPromptsHelper(prisma: PrismaService) {
  let rows = await prisma.speakingPrompt.findMany({
    where: { published: true, mode: 'TOPIC', code: { startsWith: 'roleplay-' } },
    orderBy: { sortOrder: 'asc' },
  });
  const expectedByCode = new Map(
    roleplayScenarios.map((s) => [s.code, s.preparation.sceneImageUrl]),
  );
  const needsSync =
    rows.length < roleplayScenarios.length ||
    rows.some((r) => expectedByCode.has(r.code) && r.imageUrl !== expectedByCode.get(r.code));
  if (needsSync && typeof prisma.speakingPrompt.upsert === 'function') {
    for (const [index, scenario] of roleplayScenarios.entries()) {
      const prepJson = scenario.preparation as unknown as Prisma.InputJsonValue;
      await prisma.speakingPrompt.upsert({
        where: { code: scenario.code },
        update: {
          title: scenario.title,
          text: scenario.text,
          difficulty: scenario.difficulty,
          hints: scenario.preparation.roleplay.tasks.map((t) => t.titleEn),
          imageUrl: scenario.preparation.sceneImageUrl,
          preparation: prepJson,
          sortOrder: 100 + index + 1,
        },
        create: {
          code: scenario.code,
          mode: 'TOPIC',
          title: scenario.title,
          text: scenario.text,
          difficulty: scenario.difficulty,
          maxDurationSeconds: 60,
          hints: scenario.preparation.roleplay.tasks.map((t) => t.titleEn),
          imageUrl: scenario.preparation.sceneImageUrl,
          preparation: prepJson,
          contentVersion: 2,
          sortOrder: 100 + index + 1,
          published: true,
        },
      });
    }
    rows = await prisma.speakingPrompt.findMany({
      where: { published: true, mode: 'TOPIC', code: { startsWith: 'roleplay-' } },
      orderBy: { sortOrder: 'asc' },
    });
  }
  return rows;
}

export async function listRoleplaysHelper(deps: RoleplayHelperDeps, userId: string) {
  const { prisma, config } = deps;
  const [curatedPrompts, customPrompts] = await Promise.all([
    ensureRoleplayPromptsHelper(prisma),
    prisma.speakingPrompt.findMany({
      where: {
        published: false,
        mode: 'TOPIC',
        code: { startsWith: 'roleplay-custom-' },
        preparation: { path: ['roleplay', 'ownerUserId'], equals: userId },
      },
      orderBy: { sortOrder: 'desc' },
    }),
  ]);
  const prompts = [...customPrompts, ...curatedPrompts];
  const topicIds = prompts.map((p) => p.id);
  const sessions = topicIds.length > 0
    ? await prisma.voiceConversation.findMany({
        where: {
          userId,
          topicId: { in: topicIds },
          historyStatus: { not: 'DISCARDED' },
          status: { in: ['ENDED', 'INTERRUPTED'] },
        },
        select: { topicId: true, topicSnapshot: true, assessment: true },
      })
    : [];
  const byTopic = new Map<string, { attempts: number; bestCount: number; completedIds: Set<string> }>();
  for (const s of sessions) {
    const entry = byTopic.get(s.topicId) ?? { attempts: 0, bestCount: 0, completedIds: new Set<string>() };
    entry.attempts += 1;
    const done = extractCompletedTasksFromSessionHelper(s);
    if (done.length > entry.bestCount) entry.bestCount = done.length;
    for (const tid of done) entry.completedIds.add(tid);
    byTopic.set(s.topicId, entry);
  }
  const items = prompts.map((p) => {
    const prep = mergePromptPreparationHelper(p.code, p.preparation);
    const rp = (prep.roleplay ?? {}) as Record<string, any>;
    const tasks = Array.isArray(rp.tasks) ? rp.tasks : [];
    const progress = byTopic.get(p.id);
    const completedTaskIds = tasks
      .map((t: any) => String(t.id))
      .filter((tid: string) => progress?.completedIds.has(tid));
    const isCustom = Boolean(rp.isCustom) || p.code.startsWith('roleplay-custom-');
    return {
      id: p.id,
      code: p.code,
      title: p.title,
      text: p.text,
      difficulty: p.difficulty,
      imageUrl: p.imageUrl ?? prep.sceneImageUrl,
      contentVersion: p.contentVersion,
      conversationKind: 'ROLEPLAY',
      isCustom,
      iconKey: typeof rp.iconKey === 'string' ? rp.iconKey : null,
      cefrLevel: String(rp.cefrLevel ?? 'A1'),
      badgeLabel: typeof rp.badgeLabel === 'string' ? rp.badgeLabel : (isCustom ? 'Tự tạo' : null),
      defaultVoice: String(rp.defaultVoice ?? 'standard'),
      goalVi: String(rp.goalVi ?? prep.goal ?? ''),
      goalEn: String(rp.goalEn ?? ''),
      totalTasks: tasks.length,
      bestCompletedTasks: Math.max(progress?.bestCount ?? 0, completedTaskIds.length),
      completedTaskIds,
      attemptCount: progress?.attempts ?? 0,
    };
  });
  return { ...config.readiness(), items };
}

export async function getRoleplayHelper(deps: RoleplayHelperDeps, userId: string, id: string) {
  const { prisma, config } = deps;
  await ensureRoleplayPromptsHelper(prisma);
  const prompt = await prisma.speakingPrompt.findFirst({
    where: {
      id,
      mode: 'TOPIC',
      code: { startsWith: 'roleplay-' },
      OR: [
        { published: true },
        {
          published: false,
          code: { startsWith: 'roleplay-custom-' },
          preparation: { path: ['roleplay', 'ownerUserId'], equals: userId },
        },
      ],
    },
  });
  if (!prompt || (prompt.published === false && !isOwnedCustomRoleplayHelper(prompt, userId))) {
    throw new HttpException({ code: 'roleplay_not_found', message: 'Tình huống nhập vai chưa khả dụng.' }, 404);
  }
  const prep = mergePromptPreparationHelper(prompt.code, prompt.preparation);
  const rp = (prep.roleplay ?? {}) as Record<string, any>;
  const tasks = Array.isArray(rp.tasks) ? rp.tasks : [];
  const sessions = await prisma.voiceConversation.findMany({
    where: {
      userId,
      topicId: id,
      historyStatus: { not: 'DISCARDED' },
      status: { in: ['ENDED', 'INTERRUPTED'] },
    },
    select: { topicSnapshot: true, assessment: true },
  });
  const completedSet = new Set<string>();
  let bestCompletedTasks = 0;
  for (const s of sessions) {
    const done = extractCompletedTasksFromSessionHelper(s);
    if (done.length > bestCompletedTasks) bestCompletedTasks = done.length;
    for (const tid of done) completedSet.add(tid);
  }
  const completedTaskIds = tasks
    .map((t: any) => String(t.id))
    .filter((tid: string) => completedSet.has(tid));
  const isCustom = Boolean(rp.isCustom) || prompt.code.startsWith('roleplay-custom-');
  return {
    ...config.readiness(),
    id: prompt.id,
    code: prompt.code,
    title: prompt.title,
    text: prompt.text,
    hints: prompt.hints,
    imageUrl: prompt.imageUrl ?? prep.sceneImageUrl,
    contentVersion: prompt.contentVersion,
    maxDurationSeconds: 180,
    conversationKind: 'ROLEPLAY',
    isCustom,
    iconKey: typeof rp.iconKey === 'string' ? rp.iconKey : null,
    cefrLevel: String(rp.cefrLevel ?? 'A1'),
    defaultVoice: String(rp.defaultVoice ?? 'standard'),
    completedTaskIds,
    bestCompletedTasks: Math.max(bestCompletedTasks, completedTaskIds.length),
    roleplay: rp,
    preparation: prep,
  };
}

export async function createCustomRoleplayHelper(
  deps: RoleplayHelperDeps,
  userId: string,
  input: {
    prompt: string;
    learnerRole?: string;
    aiRole?: string;
    cefrLevel?: 'A1' | 'A2' | 'B1' | 'B2' | 'C1' | 'C2';
    defaultVoice?: keyof typeof conversationVoices;
  },
) {
  const { prisma, ml } = deps;
  const existingCount = await prisma.speakingPrompt.count({
    where: {
      published: false,
      mode: 'TOPIC',
      code: { startsWith: 'roleplay-custom-' },
      preparation: { path: ['roleplay', 'ownerUserId'], equals: userId },
    },
  });
  if (existingCount >= 30) {
    throw new HttpException(
      { code: 'custom_roleplay_limit_reached', message: 'Bạn đã tạo tối đa 30 tình huống riêng. Hãy xóa bớt tình huống cũ để tạo mới.' },
      429,
    );
  }
  const cefr = input.cefrLevel ?? 'B1';
  let generated: Record<string, any>;
  try {
    generated = await ml.generateRoleplayScenario({
      prompt: input.prompt.trim(),
      learnerRole: input.learnerRole?.trim(),
      aiRole: input.aiRole?.trim(),
      cefrLevel: cefr,
    });
  } catch {
    throw new HttpException(
      { code: 'custom_roleplay_generation_failed', message: 'AI chưa thiết kế được tình huống lúc này. Hãy thử lại sau giây lát.' },
      503,
    );
  }
  const allowedIcons = new Set([
    'custom', 'friend', 'burger', 'sneaker', 'cafe', 'class',
    'birthday', 'hotel', 'clinic', 'interview', 'flight', 'pitch', 'negotiation',
  ]);
  const rawIcon = typeof generated?.iconKey === 'string' ? generated.iconKey.trim().toLowerCase() : 'custom';
  const iconKey = allowedIcons.has(rawIcon) ? rawIcon : 'custom';
  const imageUrl = `/media/learning/v1/images/roleplay-${iconKey}.png`;
  const tasks = Array.isArray(generated?.tasks) && generated.tasks.length > 0
    ? generated.tasks.slice(0, 3).map((t: any, idx: number) => ({
        id: `task-${idx + 1}`,
        titleVi: String(t?.titleVi ?? `Nhiệm vụ ${idx + 1}`),
        titleEn: String(t?.titleEn ?? `Task ${idx + 1}`),
        criteriaEn: String(t?.criteriaEn ?? 'Complete the communicative task.'),
      }))
    : [
        { id: 'task-1', titleVi: 'Chào hỏi và nêu rõ mục đích giao tiếp', titleEn: 'Greet and state your purpose', criteriaEn: 'Greet and state main purpose.' },
        { id: 'task-2', titleVi: 'Hỏi thêm một thông tin liên quan', titleEn: 'Ask a relevant follow-up question', criteriaEn: 'Ask a follow-up question.' },
        { id: 'task-3', titleVi: 'Thống nhất phương án và kết thúc lịch sự', titleEn: 'Confirm next steps and close politely', criteriaEn: 'Agree on next steps or thank politely.' },
      ];
  const difficultyByCefr: Record<string, number> = { A1: 1, A2: 2, B1: 3, B2: 4, C1: 5, C2: 5 };
  const title = String(generated?.title ?? 'Tình huống tự chọn').trim().slice(0, 80);
  const text = String(generated?.text ?? input.prompt.trim()).trim().slice(0, 300);
  const goalVi = String(generated?.goalVi ?? 'Giao tiếp tự nhiên và hoàn thành 3 nhiệm vụ').trim();
  const preparation = {
    goal: goalVi,
    sceneImageUrl: imageUrl,
    vocabulary: Array.isArray(generated?.vocabulary) ? generated.vocabulary.slice(0, 6) : [],
    phrases: Array.isArray(generated?.phrases) ? generated.phrases.slice(0, 5) : [],
    roleplay: {
      isCustom: true,
      ownerUserId: userId,
      badgeLabel: 'Tự tạo',
      iconKey,
      cefrLevel: cefr,
      defaultVoice: input.defaultVoice ?? 'ava',
      situationVi: String(generated?.situationVi ?? input.prompt.trim()).trim(),
      learnerRole: String(generated?.learnerRole ?? input.learnerRole ?? 'An English learner in this custom scenario.').trim(),
      aiPersona: String(generated?.aiPersona ?? input.aiRole ?? 'Alex, a responsive conversation partner staying in character.').trim(),
      openingInstruction: String(generated?.openingInstruction ?? 'Greet the learner naturally in character and begin the scenario.').trim(),
      goalVi,
      goalEn: String(generated?.goalEn ?? 'Communicate naturally and complete 3 tasks').trim(),
      tasks,
    },
  };
  const code = `roleplay-custom-${randomBytes(8).toString('hex')}`;
  const created = await prisma.speakingPrompt.create({
    data: {
      code,
      mode: 'TOPIC',
      title,
      text,
      difficulty: difficultyByCefr[cefr] ?? 3,
      maxDurationSeconds: 60,
      hints: tasks.map((t: { titleEn: string }) => t.titleEn),
      imageUrl,
      preparation: preparation as unknown as Prisma.InputJsonValue,
      contentVersion: 2,
      sortOrder: Math.floor(Date.now() / 1000),
      published: false,
    },
  });
  return getRoleplayHelper(deps, userId, created.id);
}

export async function deleteCustomRoleplayHelper(prisma: PrismaService, userId: string, id: string) {
  const prompt = await prisma.speakingPrompt.findFirst({
    where: { id, mode: 'TOPIC', code: { startsWith: 'roleplay-custom-' } },
  });
  if (!prompt || !isOwnedCustomRoleplayHelper(prompt, userId)) {
    throw new HttpException({ code: 'roleplay_not_found', message: 'Không tìm thấy tình huống tự tạo.' }, 404);
  }
  await prisma.speakingPrompt.delete({ where: { id } });
  return { deletedId: id };
}
