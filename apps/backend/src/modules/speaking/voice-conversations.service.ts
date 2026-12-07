import { HttpException, Injectable, Logger, OnApplicationBootstrap, OnModuleDestroy, Optional } from '@nestjs/common';
import { HttpAdapterHost } from '@nestjs/core';
import { Prisma, VoiceHistoryStatus } from '@prisma/client';
import { createHash, randomBytes } from 'crypto';
import type { IncomingMessage } from 'node:http';
import type { Duplex } from 'node:stream';
import { WebSocket, WebSocketServer } from 'ws';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';
import {
  conversationSpeechRates, conversationTurnPauses, conversationVoices,
  VoiceConversationPreferences, VoiceLiveConfig,
} from './voice-live.config';
import { conversationPreparation, roleplayScenarios } from './conversation-preparation';
import { MlClientService } from '../ml/ml-client.service';
import { validateSpeakingWav } from './wav';
import { AudioSegment, ConversationTurn, conversationAnswers, conversationPronunciation, parseAudioSegments } from './conversation-assessment';
import {
  computeAssessmentStatus,
  processConversationAssessment,
  StoredConversationAssessment,
  wholeAudioScore,
} from './voice-conversations-assessment.helper';
import { runVoiceWebSocketSession } from './voice-conversations-ws.helper';

const pendingHistoryLifetimeMs = 24 * 60 * 60 * 1000;

@Injectable()
export class VoiceConversationsService implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly logger = new Logger(VoiceConversationsService.name);
  private readonly tickets = new Map<string, { id: string; expires: number }>();
  private readonly calls = new Map<string, { close: (reason: string) => Promise<void> }>();
  private server?: WebSocketServer;
  private sweep?: NodeJS.Timeout;
  private readonly translations = new Map<string, Promise<{ translationVi: string }>>();

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: VoiceLiveConfig,
    private readonly adapter: HttpAdapterHost,
    private readonly ml: MlClientService,
    @Optional() private readonly notifications?: NotificationsService,
  ) {}

  async translate(userId: string, id: string, itemId: string) {
    await this.detail(userId, id);
    const turn = await this.prisma.voiceConversationTurn.findFirst({ where: {
      conversationId: id, providerItemId: itemId, role: 'ASSISTANT',
    } });
    if (!turn) throw new HttpException({ code: 'turn_not_found', message: 'Không tìm thấy lời thoại cần dịch.' }, 404);
    if (turn.translationVi) return { translationVi: turn.translationVi };
    const previous = this.translations.get(turn.id);
    if (previous) return previous;
    const operation = (async () => {
      try {
        const translationVi = await this.ml.translateConversation(turn.transcript);
        await this.prisma.voiceConversationTurn.update({ where: { id: turn.id }, data: { translationVi } });
        return { translationVi };
      } catch {
        throw new HttpException({ code: 'translation_unavailable', message: 'Chưa dịch được. Hãy thử lại.' }, 503);
      } finally {
        this.translations.delete(turn.id);
      }
    })();
    this.translations.set(turn.id, operation);
    return operation;
  }

  async onApplicationBootstrap() {
    // One application instance owns the control sockets in this initial deployment.
    await this.prisma.voiceConversation.updateMany({ where: { activeUserId: { not: null } },
      data: { activeUserId: null, status: 'INTERRUPTED', endReason: 'server_restarted', endedAt: new Date() } });
    await this.prisma.voiceConversation.updateMany({ where: { assessmentStatus: 'PROCESSING' },
      data: { assessmentStatus: 'UNKNOWN' } });
    this.server = new WebSocketServer({ noServer: true, maxPayload: 128 * 1024 });
    this.adapter.httpAdapter.getHttpServer().on('upgrade', (request: IncomingMessage, socket: Duplex, head: Buffer) => {
      if (request.url !== '/speaking/conversations/connect') { socket.destroy(); return; }
      this.server!.handleUpgrade(request, socket, head, client => this.accept(client));
    });
    this.sweep = setInterval(() => {
      for (const [key, ticket] of this.tickets) if (ticket.expires < Date.now()) this.tickets.delete(key);
      void this.prisma.voiceConversation.updateMany({
        where: { status: 'CREATED', createdAt: { lt: new Date(Date.now() - 120000) } },
        data: { activeUserId: null, status: 'INTERRUPTED', endReason: 'connection_expired', endedAt: new Date() },
      }).catch(() => this.logger.warn('Voice session expiry failed'));
      void this.expirePendingHistory().catch(() => this.logger.warn('Voice history cleanup failed'));
    }, 30000);
    this.sweep.unref();
  }

  async onModuleDestroy() {
    clearInterval(this.sweep);
    await Promise.all([...this.calls.values()].map(call => call.close('server_stopped')));
    this.server?.close();
  }

  async detail(userId: string, id: string, visibleOnly = false) {
    const row = await this.prisma.voiceConversation.findFirst({ where: { id, userId, historyStatus: { not: 'DISCARDED' },
      ...(visibleOnly ? { historyHiddenAt: null } : {}) },
      include: { turns: { orderBy: { sequence: 'asc' } } } });
    if (!row) throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại.' }, 404);
    if (row.assessmentStatus === 'PROCESSING' && row.assessmentStartedAt && row.assessmentStartedAt.getTime() < Date.now() - 900000) {
      const changed = await this.prisma.voiceConversation.updateMany({ where: { id, userId, assessmentStatus: 'PROCESSING',
        assessmentStartedAt: row.assessmentStartedAt }, data: { assessmentStatus: 'UNKNOWN' } });
      if (changed.count) row.assessmentStatus = 'UNKNOWN';
    }
    const stored = row.assessment as StoredConversationAssessment | null;
    if (stored?.schemaVersion === 2 && Array.isArray(stored.turns)) {
      stored.pronunciation = conversationPronunciation(stored.turns) ?? stored.pronunciation;
      row.assessment = stored as Prisma.JsonValue;
    }
    const { activeUserId, ...result } = row;
    return { ...result, assessmentStatus: computeAssessmentStatus(row), supportsPronunciationRetry: true };
  }

  async summary(userId: string, id: string) {
    const row = await this.prisma.voiceConversation.findFirst({ where: { id, userId, historyHiddenAt: null, historyStatus: { not: 'DISCARDED' } },
      include: { _count: { select: { turns: { where: { role: 'USER', transcript: { not: '' } } } } } } });
    if (!row) throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại.' }, 404);
    if (row.assessmentStatus === 'PROCESSING' && row.assessmentStartedAt && row.assessmentStartedAt.getTime() < Date.now() - 900000) {
      const changed = await this.prisma.voiceConversation.updateMany({ where: { id, userId, assessmentStatus: 'PROCESSING', assessmentStartedAt: row.assessmentStartedAt }, data: { assessmentStatus: 'UNKNOWN' } });
      if (changed.count) row.assessmentStatus = 'UNKNOWN';
    }
    const stored = row.assessment as StoredConversationAssessment | null;
    if (stored?.schemaVersion === 2 && Array.isArray(stored.turns)) {
      stored.pronunciation = conversationPronunciation(stored.turns) ?? stored.pronunciation;
    }
    const { activeUserId, _count, ...result } = row;
    return { ...result, assessmentStatus: computeAssessmentStatus(row), hasUserTurns: _count.turns > 0, supportsPronunciationRetry: true };
  }

  async transcript(userId: string, id: string) {
    const owned = await this.prisma.voiceConversation.findFirst({ where: { id, userId, historyHiddenAt: null,
      historyStatus: { not: 'DISCARDED' } }, select: { id: true } });
    if (!owned) throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại.' }, 404);
    const items = await this.prisma.voiceConversationTurn.findMany({ where: { conversationId: id }, orderBy: { sequence: 'asc' } });
    return { items };
  }

  async sample(userId: string, id: string, text: string) {
    const owned = await this.prisma.voiceConversation.findFirst({
      where: { id, userId, historyHiddenAt: null, historyStatus: { not: 'DISCARDED' }, status: { in: ['ENDED', 'INTERRUPTED'] } },
      select: { id: true },
    });
    if (!owned) throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại.' }, 404);
    try {
      const audio = await this.ml.synthesizeConversationSample(text);
      return { audioBase64: audio.toString('base64') };
    } catch {
      throw new HttpException({ code: 'sample_unavailable', message: 'Chưa phát được giọng mẫu. Hãy thử lại.' }, 503);
    }
  }

  async assess(userId: string, id: string, audio?: Buffer, segmentInput?: unknown, retryPronunciation = false) {
    const row = await this.detail(userId, id, retryPronunciation);
    if (!['ENDED', 'INTERRUPTED'].includes(row.status)) {
      throw new HttpException({ code: 'conversation_active', message: 'Hãy kết thúc hội thoại trước khi chấm điểm.' }, 409);
    }
    const duration = audio ? validateSpeakingWav(audio, 180, 6 * 1024 * 1024) : 0;
    const segments = parseAudioSegments(segmentInput, duration * 1000);
    const segmentHash = createHash('sha256').update(JSON.stringify(segments)).digest('hex');
    const hash = audio ? createHash('sha256').update(audio).digest('hex') : null;
    const initial = row.assessmentStatus === 'UNASSESSED';
    const previous = (row.assessment ?? {}) as StoredConversationAssessment;
    const turns = row.turns.map((turn, index) => ({ itemId: turn.providerItemId ?? `turn-${index}`, role: turn.role, transcript: turn.transcript }));
    const conflicts = (stored: typeof row) => {
      const storedSegments = (stored.assessment as Record<string, unknown> | null)?.segmentHash;
      if (!audio || (retryPronunciation && !stored.assessmentAudioHash)) return false;
      return stored.assessmentAudioHash !== hash || Boolean(storedSegments && storedSegments !== segmentHash);
    };
    if (!initial) {
      if (conflicts(row)) {
        throw new HttpException({ code: 'assessment_audio_conflict', message: 'Phiên đã nhận một bản thu khác.' }, 409);
      }
      if (!retryPronunciation || !audio || row.assessmentStatus === 'PROCESSING' || wholeAudioScore(previous)) return row;
      const recorded = new Set(segments.map(segment => segment.itemId));
      const canRecover = conversationAnswers(turns).some(answer =>
        (!segments.length || recorded.has(answer.itemId)) &&
        !previous.turns?.some((turn) => turn.itemId === answer.itemId && turn.pronunciation),
      );
      if (!canRecover) return row;
    }
    if (!row.turns.some(turn => turn.role === 'USER' && turn.transcript.trim())) {
      throw new HttpException({ code: 'conversation_empty', message: 'Phiên chưa có lời nói của bạn để chấm điểm.' }, 422);
    }
    const assessmentStartedAt = new Date();
    const claimed = await this.prisma.voiceConversation.updateMany({
      where: {
        id, userId, historyStatus: { not: 'DISCARDED' },
        ...(retryPronunciation ? { historyHiddenAt: null } : {}),
        ...(initial ? { assessmentStatus: 'UNASSESSED' } : {
          assessmentStatus: { not: 'PROCESSING' }, assessmentStartedAt: row.assessmentStartedAt,
        }),
      },
      data: {
        assessmentStatus: 'PROCESSING', assessmentStartedAt, assessmentAudioHash: hash,
        assessment: { ...previous, segmentHash } as Prisma.InputJsonValue,
      },
    });
    if (!claimed.count) {
      const winner = await this.detail(userId, id);
      if (conflicts(winner)) {
        throw new HttpException({ code: 'assessment_audio_conflict', message: 'Phiên đã nhận một bản thu khác.' }, 409);
      }
      return winner;
    }
    const snapshot = row.topicSnapshot as Record<string, any>;
    const topic = snapshot.text;
    const roleplay = snapshot?.conversationKind === 'ROLEPLAY' && snapshot.roleplay ? snapshot.roleplay : undefined;
    const liveCompleted = Array.isArray(snapshot?.completedTaskIds) ? snapshot.completedTaskIds : [];
    void this.processAssessment(id, userId, topic, turns, audio, segments,
      { ...previous, segmentHash }, assessmentStartedAt, retryPronunciation, roleplay, liveCompleted).catch(() => {
      this.logger.warn(JSON.stringify({ event: 'conversation_assessment_save_failed', conversationId: id }));
    });
    return this.detail(userId, id);
  }

  async retryContent(userId: string, id: string) {
    const row = await this.detail(userId, id);
    if (!['ENDED', 'INTERRUPTED'].includes(row.status)) {
      throw new HttpException({ code: 'conversation_active', message: 'Hãy kết thúc hội thoại trước khi chấm.' }, 409);
    }
    const previous = (row.assessment ?? {}) as StoredConversationAssessment;
    if (row.assessmentStatus === 'PROCESSING' || previous.content?.status === 'succeeded' && previous.content?.assessmentScope === 'whole_conversation') return row;
    if (!row.turns.some(turn => turn.role === 'USER' && turn.transcript.trim())) {
      throw new HttpException({ code: 'conversation_empty', message: 'Phiên chưa có lời nói của bạn để chấm điểm.' }, 422);
    }
    const assessmentStartedAt = new Date();
    const claim = await this.prisma.voiceConversation.updateMany({ where: { id, userId,
      historyStatus: { not: 'DISCARDED' }, assessmentStatus: { not: 'PROCESSING' }, assessmentStartedAt: row.assessmentStartedAt },
      data: { assessmentStatus: 'PROCESSING', assessmentStartedAt } });
    if (!claim.count) return this.detail(userId, id);
    const turns = row.turns.map(turn => ({ itemId: turn.providerItemId, role: turn.role, transcript: turn.transcript }));
    const snapshot = row.topicSnapshot as Record<string, any>;
    const roleplay = snapshot?.conversationKind === 'ROLEPLAY' && snapshot.roleplay ? snapshot.roleplay : undefined;
    const liveCompleted = Array.isArray(snapshot?.completedTaskIds) ? snapshot.completedTaskIds : [];
    void this.processAssessment(id, userId, snapshot.text, turns, undefined, [], previous, assessmentStartedAt, false, roleplay, liveCompleted)
      .catch(() => this.logger.warn(JSON.stringify({ event: 'conversation_content_save_failed', conversationId: id })));
    return this.detail(userId, id);
  }

  private async processAssessment(id: string, userId: string, topic: string,
    turns: ConversationTurn[], audio: Buffer | undefined, segments: AudioSegment[], previous: StoredConversationAssessment, assessmentStartedAt: Date,
    pronunciationRetry = false, roleplay?: Record<string, unknown>, liveCompletedTaskIds?: readonly string[]) {
    return processConversationAssessment({
      prisma: this.prisma,
      ml: this.ml,
      logger: this.logger,
      notifications: this.notifications,
      id,
      userId,
      topic,
      turns,
      audio,
      segments,
      previous,
      assessmentStartedAt,
      pronunciationRetry,
      roleplay,
      liveCompletedTaskIds,
    });
  }

  private async discardHistory(where: Prisma.VoiceConversationWhereInput) {
    return this.prisma.$transaction(async tx => {
      const changed = await tx.voiceConversation.updateMany({
        where: { ...where, historyStatus: 'PENDING', status: { in: ['ENDED', 'INTERRUPTED'] } },
        data: { historyStatus: 'DISCARDED', assessment: Prisma.DbNull,
          assessmentStatus: 'UNASSESSED', assessmentStartedAt: null, assessmentAudioHash: null,
          topicSnapshot: {} },
      });
      if (changed.count) {
        await tx.voiceConversationTurn.deleteMany({ where: { conversation: { ...where, historyStatus: 'DISCARDED' } } });
      }
      return changed.count;
    });
  }

  private async expirePendingHistory() {
    await this.discardHistory({ endedAt: { lt: new Date(Date.now() - pendingHistoryLifetimeMs) } });
  }

  async chooseHistory(userId: string, id: string, save: boolean) {
    const target = save ? VoiceHistoryStatus.SAVED : VoiceHistoryStatus.DISCARDED;
    const owned = { id, userId };
    const pending = { ...owned, historyStatus: VoiceHistoryStatus.PENDING, status: { in: ['ENDED', 'INTERRUPTED'] } };
    const changed = save
      ? (await this.prisma.voiceConversation.updateMany({ where: pending, data: { historyStatus: target } })).count
      : await this.discardHistory(owned);
    if (changed) return { historyStatus: target };

    const row = await this.prisma.voiceConversation.findFirst({ where: owned, select: { historyStatus: true, status: true } });
    if (!row) throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại.' }, 404);
    if (row.historyStatus === target && ['ENDED', 'INTERRUPTED'].includes(row.status)) return { historyStatus: target };
    throw new HttpException({ code: 'conversation_history_conflict', message: 'Phiên chưa kết thúc hoặc đã có lựa chọn lưu.' }, 409);
  }

  async history(userId: string, cursor?: string, kind?: 'TOPIC' | 'ROLEPLAY') {
    const kindFilter: Prisma.VoiceConversationWhereInput =
      kind === 'ROLEPLAY'
        ? { topicSnapshot: { path: ['conversationKind'], equals: 'ROLEPLAY' } }
        : kind === 'TOPIC'
          ? { NOT: { topicSnapshot: { path: ['conversationKind'], equals: 'ROLEPLAY' } } }
          : {};
    const where: Prisma.VoiceConversationWhereInput = {
      userId,
      historyStatus: VoiceHistoryStatus.SAVED,
      ...kindFilter,
    };
    const anchor = cursor ? await this.prisma.voiceConversation.findFirst({
      where: { ...where, id: cursor }, select: { id: true, createdAt: true },
    }) : null;
    if (cursor && !anchor) {
      throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại.' }, 404);
    }
    const rows = await this.prisma.voiceConversation.findMany({
      where: { ...where, historyHiddenAt: null, ...(anchor ? { OR: [
        { createdAt: { lt: anchor.createdAt } }, { createdAt: anchor.createdAt, id: { lt: anchor.id } },
      ] } : {}) },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }], take: 21,
    });
    return { items: rows.slice(0, 20).map(({ activeUserId, ...row }) => ({ ...row, assessmentStatus: computeAssessmentStatus(row) })),
      nextCursor: rows.length > 20 ? rows[19].id : null };
  }

  async hideHistory(userId: string, ids: string[]) {
    const normalizedIds = [...new Set(ids.map(id => id.toLowerCase()))];
    return this.prisma.$transaction(async tx => {
      const where: Prisma.VoiceConversationWhereInput = {
        userId, id: { in: normalizedIds }, historyStatus: VoiceHistoryStatus.SAVED, status: { in: ['ENDED', 'INTERRUPTED'] },
      };
      const matching = await tx.voiceConversation.count({ where });
      if (matching !== normalizedIds.length) {
        throw new HttpException({ code: 'conversation_not_found', message: 'Không tìm thấy hội thoại đã kết thúc.' }, 404);
      }
      await tx.voiceConversation.updateMany({
        where: { ...where, historyHiddenAt: null }, data: { historyHiddenAt: new Date() },
      });
      return { hiddenIds: normalizedIds };
    });
  }

  private mergePromptPreparation(code: string, rawPrep: unknown) {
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

  private extractCompletedTasksFromSession(session: { topicSnapshot: unknown; assessment: unknown }): string[] {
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

  private isOwnedCustomRoleplay(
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

  private async ensureRoleplayPrompts() {
    let rows = await this.prisma.speakingPrompt.findMany({
      where: { published: true, mode: 'TOPIC', code: { startsWith: 'roleplay-' } },
      orderBy: { sortOrder: 'asc' },
    });
    const expectedByCode = new Map(
      roleplayScenarios.map((s) => [s.code, s.preparation.sceneImageUrl]),
    );
    const needsSync =
      rows.length < roleplayScenarios.length ||
      rows.some((r) => expectedByCode.has(r.code) && r.imageUrl !== expectedByCode.get(r.code));
    if (needsSync && typeof this.prisma.speakingPrompt.upsert === 'function') {
      for (const [index, scenario] of roleplayScenarios.entries()) {
        const prepJson = scenario.preparation as unknown as Prisma.InputJsonValue;
        await this.prisma.speakingPrompt.upsert({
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
      rows = await this.prisma.speakingPrompt.findMany({
        where: { published: true, mode: 'TOPIC', code: { startsWith: 'roleplay-' } },
        orderBy: { sortOrder: 'asc' },
      });
    }
    return rows;
  }

  async listRoleplays(userId: string) {
    const [curatedPrompts, customPrompts] = await Promise.all([
      this.ensureRoleplayPrompts(),
      this.prisma.speakingPrompt.findMany({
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
      ? await this.prisma.voiceConversation.findMany({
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
      const done = this.extractCompletedTasksFromSession(s);
      if (done.length > entry.bestCount) entry.bestCount = done.length;
      for (const tid of done) entry.completedIds.add(tid);
      byTopic.set(s.topicId, entry);
    }
    const items = prompts.map((p) => {
      const prep = this.mergePromptPreparation(p.code, p.preparation);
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
    return { ...this.config.readiness(), items };
  }

  async getRoleplay(userId: string, id: string) {
    await this.ensureRoleplayPrompts();
    const prompt = await this.prisma.speakingPrompt.findFirst({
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
    if (!prompt || (prompt.published === false && !this.isOwnedCustomRoleplay(prompt, userId))) {
      throw new HttpException({ code: 'roleplay_not_found', message: 'Tình huống nhập vai chưa khả dụng.' }, 404);
    }
    const prep = this.mergePromptPreparation(prompt.code, prompt.preparation);
    const rp = (prep.roleplay ?? {}) as Record<string, any>;
    const tasks = Array.isArray(rp.tasks) ? rp.tasks : [];
    const sessions = await this.prisma.voiceConversation.findMany({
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
      const done = this.extractCompletedTasksFromSession(s);
      if (done.length > bestCompletedTasks) bestCompletedTasks = done.length;
      for (const tid of done) completedSet.add(tid);
    }
    const completedTaskIds = tasks
      .map((t: any) => String(t.id))
      .filter((tid: string) => completedSet.has(tid));
    const isCustom = Boolean(rp.isCustom) || prompt.code.startsWith('roleplay-custom-');
    return {
      ...this.config.readiness(),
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

  async createCustomRoleplay(
    userId: string,
    input: {
      prompt: string;
      learnerRole?: string;
      aiRole?: string;
      cefrLevel?: 'A1' | 'A2' | 'B1' | 'B2' | 'C1' | 'C2';
      defaultVoice?: keyof typeof conversationVoices;
    },
  ) {
    const existingCount = await this.prisma.speakingPrompt.count({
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
      generated = await this.ml.generateRoleplayScenario({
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
    const created = await this.prisma.speakingPrompt.create({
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
    return this.getRoleplay(userId, created.id);
  }

  async deleteCustomRoleplay(userId: string, id: string) {
    const prompt = await this.prisma.speakingPrompt.findFirst({
      where: { id, mode: 'TOPIC', code: { startsWith: 'roleplay-custom-' } },
    });
    if (!prompt || !this.isOwnedCustomRoleplay(prompt, userId)) {
      throw new HttpException({ code: 'roleplay_not_found', message: 'Không tìm thấy tình huống tự tạo.' }, 404);
    }
    await this.prisma.speakingPrompt.delete({ where: { id } });
    return { deletedId: id };
  }

  async create(userId: string, topicId: string, clientRequestId: string, deferHistory = false,
    preferences: VoiceConversationPreferences = {}) {
    const previous = await this.prisma.voiceConversation.findUnique({ where: { userId_clientRequestId: { userId, clientRequestId } } });
    if (previous) {
      if (previous.topicId !== topicId) throw new HttpException({ code: 'conversation_conflict', message: 'Yêu cầu đã gắn với chủ đề khác.' }, 409);
      return this.connectionResponse(userId, previous.id);
    }
    if (!this.config.readiness().enabled) throw new HttpException({ code: 'voice_live_unavailable', message: 'Hội thoại AI chưa sẵn sàng. Hãy thử lại sau.' }, 503);
    const topic = await this.prisma.speakingPrompt.findFirst({
      where: {
        id: topicId,
        mode: 'TOPIC',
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
    if (!topic || (topic.published === false && !this.isOwnedCustomRoleplay(topic, userId))) {
      throw new HttpException({ code: 'conversation_topic_not_found', message: 'Chủ đề chưa khả dụng.' }, 404);
    }
    const settings = this.config.read();
    const isRoleplay = typeof topic.code === 'string' && topic.code.startsWith('roleplay-');
    const roleplayPrep = isRoleplay ? this.mergePromptPreparation(topic.code, topic.preparation) : null;
    const roleplayConfig = isRoleplay && roleplayPrep?.roleplay ? (roleplayPrep.roleplay as Record<string, any>) : null;
    const defaultVoiceKey = (roleplayConfig?.defaultVoice as keyof typeof conversationVoices | undefined) ?? 'standard';
    const chosenVoiceKey = preferences.voice ?? defaultVoiceKey;
    try {
      const row = await this.prisma.$transaction(async tx => {
        await tx.$queryRaw`SELECT id FROM users WHERE id = ${userId}::uuid FOR UPDATE`;
        const since = new Date(); since.setUTCHours(0, 0, 0, 0);
        const count = await tx.voiceConversation.count({ where: { userId, createdAt: { gte: since }, startedAt: { not: null } } });
        if (count >= 10) throw new HttpException({ code: 'conversation_daily_limit', message: 'Bạn đã dùng hết 10 phiên hôm nay.' }, 429);
        return tx.voiceConversation.create({ data: { userId, activeUserId: userId, topicId, clientRequestId,
          historyStatus: deferHistory ? 'PENDING' : 'SAVED',
          topicSnapshot: { title: topic.title, text: topic.text, hints: topic.hints, contentVersion: topic.contentVersion,
            ...(topic.imageUrl ? { imageUrl: topic.imageUrl } : {}),
            ...(isRoleplay && roleplayConfig ? {
              conversationKind: 'ROLEPLAY',
              roleplay: roleplayConfig,
              completedTaskIds: [],
            } : {}),
            model: settings.model,
             voice: conversationVoices[chosenVoiceKey] ?? settings.voice,
             speechRate: conversationSpeechRates[preferences.speechRate ?? 'normal'],
             silenceDurationMs: conversationTurnPauses[preferences.turnPause ?? 'normal'],
             instructionsVersion: isRoleplay ? 'roleplay-persona-v1' : 'conversation-tutor-v1', maxDurationSeconds: 180 } } });
      });
      return this.connectionResponse(userId, row.id);
    } catch (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002') {
        const winner = await this.prisma.voiceConversation.findUnique({ where: { userId_clientRequestId: { userId, clientRequestId } } });
        if (winner && winner.topicId === topicId) return this.connectionResponse(userId, winner.id);
        throw new HttpException({ code: 'conversation_active', message: 'Bạn đang có một phiên hội thoại. Hãy kết thúc phiên đó trước.' }, 409);
      }
      throw error;
    }
  }

  private async connectionResponse(userId: string, id: string) {
    const row = await this.detail(userId, id);
    if (row.status !== 'CREATED') return { conversation: row, connectTicket: null };
    for (const [key, ticket] of this.tickets) if (ticket.id === id) this.tickets.delete(key);
    const ticket = randomBytes(32).toString('base64url');
    this.tickets.set(ticket, { id, expires: Date.now() + 30000 });
    return { conversation: row, connectTicket: ticket };
  }

  async finish(userId: string, id: string) {
    await this.detail(userId, id);
    const call = this.calls.get(id);
    if (call) await call.close('user_finished');
    else await this.prisma.voiceConversation.updateMany({ where: { id, userId, status: 'CREATED' },
      data: { activeUserId: null, status: 'ENDED', endedAt: new Date(), endReason: 'user_finished' } });
    return this.detail(userId, id);
  }

  async adminReleaseLock(conversationId: string) {
    const existing = await this.prisma.voiceConversation.findUnique({
      where: { id: conversationId },
      select: { id: true, status: true, activeUserId: true, endReason: true, endedAt: true },
    });
    if (!existing) {
      throw new HttpException(
        { code: 'ADMIN_VOICE_CONVERSATION_NOT_FOUND', message: 'Không tìm thấy phiên hội thoại.' },
        404,
      );
    }

    for (const [key, ticket] of this.tickets) {
      if (ticket.id === conversationId) {
        this.tickets.delete(key);
      }
    }

    const call = this.calls.get(conversationId);
    let released = false;
    const endedAt = new Date();
    if (call) {
      await call.close('admin_released');
      released = true;
    } else {
      const updated = await this.prisma.voiceConversation.updateMany({
        where: {
          id: conversationId,
          OR: [
            { activeUserId: { not: null } },
            { status: { in: ['CREATED', 'CONNECTING', 'ACTIVE'] } },
          ],
        },
        data: {
          activeUserId: null,
          status: 'INTERRUPTED',
          endReason: 'admin_released',
          endedAt,
        },
      });
      released = updated.count > 0;
    }

    const latest = await this.prisma.voiceConversation.findUnique({
      where: { id: conversationId },
      select: { id: true, status: true, activeUserId: true, endReason: true, endedAt: true },
    });
    return {
      id: conversationId,
      released,
      hadLiveCall: Boolean(call),
      status: latest?.status ?? (released ? 'INTERRUPTED' : existing.status),
      endReason: latest?.endReason ?? (released ? 'admin_released' : existing.endReason),
      endedAt: latest?.endedAt ?? (released ? endedAt : existing.endedAt),
      hasActiveLock: latest ? Boolean(latest.activeUserId) : !released && Boolean(existing.activeUserId),
    };
  }

  private accept(client: WebSocket) {
    const timeout = setTimeout(() => client.close(1008, 'Authentication required'), 10000);
    client.once('message', raw => {
      clearTimeout(timeout);
      void this.connect(client, raw.toString()).catch(() => client.close(1011, 'Connection failed'));
    });
    client.on('error', () => undefined);
  }

  private async connect(client: WebSocket, raw: string) {
    const first = JSON.parse(raw);
    const ticket = this.tickets.get(first.ticket);
    this.tickets.delete(first.ticket);
    if (!ticket || ticket.expires < Date.now() || !this.config.readiness().enabled ||
      typeof first.sdp !== 'string' || first.sdp.length > 100000) {
      client.close(1008, 'Invalid connection request'); return;
    }
    const id = ticket.id;
    const claim = await this.prisma.voiceConversation.updateMany({ where: { id, status: 'CREATED' }, data: { status: 'CONNECTING' } });
    if (!claim.count) { client.close(1008, 'Session already claimed'); return; }
    await runVoiceWebSocketSession({
      id,
      firstSdp: first.sdp,
      client,
      prisma: this.prisma,
      config: this.config,
      logger: this.logger,
      calls: this.calls,
      ml: this.ml,
    });
  }
}
