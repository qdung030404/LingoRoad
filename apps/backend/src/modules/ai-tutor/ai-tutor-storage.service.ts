import { BadRequestException, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { learningDate } from '../planning/planning.helpers';

export const DAILY_QUOTA_LIMIT = 30;
export const MAX_STORED_SESSIONS_PER_USER = 30;
export const MAX_MESSAGES_PER_SESSION = 24;
const MAX_STORED_WEEKLY_DIGESTS = 8;

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export interface StoredTutorSessionDto {
  id: string;
  title: string;
  createdAtUtc: string;
  updatedAtUtc: string;
  messages: unknown[];
}

export interface StoredTutorBookmarkDto {
  id: string;
  messageKey: string;
  sessionTitle: string;
  noteText: string;
  cardType: string | null;
  cardSnapshot: unknown | null;
  createdAtUtc: string;
}

export interface WeeklyDigestRecommendedLesson {
  lesson_id: string;
  lesson_code?: string;
  grammar_topic_code?: string | null;
  title: string;
  kind: string;
  cefr: string;
  reason_vi: string;
}

export interface WeeklyDigestPayload {
  weekKey: string;
  totalMinutes: number;
  completedLessons: number;
  rememberedWords: number;
  currentCefr: string;
  targetCefr: string;
  summaryVi: string;
  focusNextWeekVi: string;
  recommendedLesson: WeeklyDigestRecommendedLesson | null;
  createdAtUtc: string;
  isNew: boolean;
}

interface QuotaBucket {
  date: string;
  count: number;
}

@Injectable()
export class AiTutorStorageService {
  private readonly fallbackDailyUsage = new Map<string, QuotaBucket>();

  constructor(private readonly prisma: PrismaService) {}

  private get hasQuotaModel(): boolean {
    const delegate = (
      this.prisma as unknown as {
        aiTutorDailyQuota?: { findUnique?: unknown; upsert?: unknown };
      }
    ).aiTutorDailyQuota;
    return (
      typeof delegate?.findUnique === 'function' &&
      typeof delegate?.upsert === 'function'
    );
  }

  private get hasSessionModel(): boolean {
    const delegate = (
      this.prisma as unknown as {
        aiTutorSession?: { findMany?: unknown; upsert?: unknown };
      }
    ).aiTutorSession;
    return (
      typeof delegate?.findMany === 'function' &&
      typeof delegate?.upsert === 'function'
    );
  }

  async getRemainingQuota(
    userId: string,
    today: string = learningDate(new Date()),
  ): Promise<number> {
    if (!this.hasQuotaModel) {
      const bucket = this.fallbackDailyUsage.get(userId);
      if (!bucket || bucket.date !== today) {
        return DAILY_QUOTA_LIMIT;
      }
      return Math.max(0, DAILY_QUOTA_LIMIT - bucket.count);
    }

    const row = await this.prisma.aiTutorDailyQuota.findUnique({
      where: { userId_date: { userId, date: today } },
      select: { usedCount: true },
    });
    return Math.max(0, DAILY_QUOTA_LIMIT - (row?.usedCount ?? 0));
  }

  async consumeQuota(
    userId: string,
    today: string = learningDate(new Date()),
  ): Promise<number> {
    if (!this.hasQuotaModel) {
      if (this.fallbackDailyUsage.size >= 500) {
        for (const [key, entry] of this.fallbackDailyUsage.entries()) {
          if (entry.date !== today) {
            this.fallbackDailyUsage.delete(key);
          }
        }
      }
      const bucket = this.fallbackDailyUsage.get(userId);
      if (!bucket || bucket.date !== today) {
        this.fallbackDailyUsage.set(userId, { date: today, count: 1 });
        return DAILY_QUOTA_LIMIT - 1;
      }
      bucket.count += 1;
      return Math.max(0, DAILY_QUOTA_LIMIT - bucket.count);
    }

    const row = await this.prisma.aiTutorDailyQuota.upsert({
      where: { userId_date: { userId, date: today } },
      create: { userId, date: today, usedCount: 1 },
      update: { usedCount: { increment: 1 } },
      select: { usedCount: true },
    });
    return Math.max(0, DAILY_QUOTA_LIMIT - row.usedCount);
  }

  async listSessions(userId: string): Promise<StoredTutorSessionDto[]> {
    if (!this.hasSessionModel) return [];
    const rows = await this.prisma.aiTutorSession.findMany({
      where: { userId, isWeeklyDigest: false },
      orderBy: { updatedAt: 'desc' },
      take: MAX_STORED_SESSIONS_PER_USER,
    });
    return rows.map((row) => this.mapSessionRow(row));
  }

  async upsertSession(
    userId: string,
    input: {
      clientSessionId: string;
      title: string;
      messages: unknown[];
      updatedAt?: Date;
    },
  ): Promise<StoredTutorSessionDto | null> {
    if (!this.hasSessionModel) return null;
    const cleanId = input.clientSessionId.trim().slice(0, 80);
    if (!cleanId) {
      throw new BadRequestException('Mã phiên hội thoại không hợp lệ.');
    }
    const cleanTitle =
      input.title.trim().replace(/\s+/g, ' ').slice(0, 120) || 'Đoạn chat mới';
    const trimmedMessages = Array.isArray(input.messages)
      ? input.messages.slice(-MAX_MESSAGES_PER_SESSION)
      : [];
    const jsonMessages = trimmedMessages as Prisma.InputJsonValue;

    const saved = await this.prisma.aiTutorSession.upsert({
      where: {
        userId_clientSessionId: { userId, clientSessionId: cleanId },
      },
      create: {
        userId,
        clientSessionId: cleanId,
        title: cleanTitle,
        messages: jsonMessages,
        isWeeklyDigest: false,
        ...(input.updatedAt ? { updatedAt: input.updatedAt } : {}),
      },
      update: {
        title: cleanTitle,
        messages: jsonMessages,
        ...(input.updatedAt ? { updatedAt: input.updatedAt } : {}),
      },
    });

    await this.pruneOverflowSessions(userId);
    return this.mapSessionRow(saved);
  }

  async syncSessions(
    userId: string,
    incoming: {
      id: string;
      title: string;
      messages: unknown[];
      updatedAtUtc?: string;
    }[],
  ): Promise<StoredTutorSessionDto[]> {
    if (!this.hasSessionModel) return [];
    const bounded = incoming.slice(0, MAX_STORED_SESSIONS_PER_USER);
    if (bounded.length === 0) {
      return this.listSessions(userId);
    }

    const existingRows = await this.prisma.aiTutorSession.findMany({
      where: {
        userId,
        isWeeklyDigest: false,
        clientSessionId: {
          in: bounded
            .map((s) => s.id.trim().slice(0, 80))
            .filter((s) => s.length > 0),
        },
      },
      select: { clientSessionId: true, updatedAt: true, messages: true },
    });
    const existingByClientId = new Map(
      existingRows.map((r) => [r.clientSessionId, r]),
    );

    for (const item of bounded) {
      const cleanId = item.id.trim().slice(0, 80);
      if (!cleanId || !Array.isArray(item.messages) || item.messages.length === 0) {
        continue;
      }
      const parsedUpdated = item.updatedAtUtc
        ? new Date(item.updatedAtUtc)
        : undefined;
      const validUpdated =
        parsedUpdated && !Number.isNaN(parsedUpdated.getTime())
          ? parsedUpdated
          : undefined;
      const existing = existingByClientId.get(cleanId);
      if (existing) {
        const existingLen = Array.isArray(existing.messages)
          ? existing.messages.length
          : 0;
        const incomingIsNewer =
          validUpdated != null &&
          validUpdated.getTime() > existing.updatedAt.getTime();
        if (item.messages.length < existingLen && !incomingIsNewer) {
          continue;
        }
      }
      await this.upsertSession(userId, {
        clientSessionId: cleanId,
        title: item.title,
        messages: item.messages,
        updatedAt: validUpdated,
      });
    }

    return this.listSessions(userId);
  }

  async deleteSession(
    userId: string,
    clientSessionId: string,
  ): Promise<{ deleted: boolean }> {
    if (!this.hasSessionModel) return { deleted: false };
    const cleanId = clientSessionId.trim().slice(0, 80);
    if (!cleanId) return { deleted: false };
    const res = await this.prisma.aiTutorSession.deleteMany({
      where: { userId, clientSessionId: cleanId, isWeeklyDigest: false },
    });
    return { deleted: res.count > 0 };
  }

  async clearAllSessions(userId: string): Promise<{ deletedCount: number }> {
    if (!this.hasSessionModel) return { deletedCount: 0 };
    const res = await this.prisma.aiTutorSession.deleteMany({
      where: { userId, isWeeklyDigest: false },
    });
    return { deletedCount: res.count };
  }

  async listBookmarks(userId: string): Promise<StoredTutorBookmarkDto[]> {
    const rows = await this.prisma.aiTutorBookmark.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 200,
    });
    return rows.map((row) => this.mapBookmarkRow(row));
  }

  async upsertBookmark(
    userId: string,
    input: {
      messageKey: string;
      sessionTitle?: string;
      noteText: string;
      cardType?: string | null;
      cardSnapshot?: unknown;
    },
  ): Promise<StoredTutorBookmarkDto> {
    const cleanKey = input.messageKey.trim().slice(0, 100);
    const cleanText = input.noteText.trim().slice(0, 4000);
    if (!cleanKey || !cleanText) {
      throw new BadRequestException(
        'Nội dung ghi chú ghim không được để trống.',
      );
    }
    const cleanTitle = (input.sessionTitle ?? '')
      .trim()
      .replace(/\s+/g, ' ')
      .slice(0, 120);
    const cleanCardType = input.cardType
      ? input.cardType.trim().slice(0, 40)
      : null;
    const snapshotValue =
      input.cardSnapshot !== undefined && input.cardSnapshot !== null
        ? (input.cardSnapshot as Prisma.InputJsonValue)
        : Prisma.JsonNull;

    const row = await this.prisma.aiTutorBookmark.upsert({
      where: {
        userId_messageKey: { userId, messageKey: cleanKey },
      },
      create: {
        userId,
        messageKey: cleanKey,
        sessionTitle: cleanTitle,
        noteText: cleanText,
        cardType: cleanCardType,
        cardSnapshot: snapshotValue,
      },
      update: {
        sessionTitle: cleanTitle,
        noteText: cleanText,
        cardType: cleanCardType,
        cardSnapshot: snapshotValue,
      },
    });
    return this.mapBookmarkRow(row);
  }

  async deleteBookmark(
    userId: string,
    idOrMessageKey: string,
  ): Promise<{ deleted: boolean }> {
    const clean = idOrMessageKey.trim().slice(0, 100);
    if (!clean) return { deleted: false };
    const where: Prisma.AiTutorBookmarkWhereInput = UUID_REGEX.test(clean)
      ? { userId, OR: [{ id: clean }, { messageKey: clean }] }
      : { userId, messageKey: clean };
    const res = await this.prisma.aiTutorBookmark.deleteMany({ where });
    return { deleted: res.count > 0 };
  }

  static computeIsoWeekKey(now: Date = new Date()): string {
    const vnDateStr = learningDate(now);
    const [y, m, d] = vnDateStr.split('-').map((v) => Number.parseInt(v, 10));
    const utcDate = new Date(Date.UTC(y, m - 1, d));
    const dayNum = utcDate.getUTCDay() || 7;
    utcDate.setUTCDate(utcDate.getUTCDate() + 4 - dayNum);
    const yearStart = new Date(Date.UTC(utcDate.getUTCFullYear(), 0, 1));
    const weekNo = Math.ceil(
      ((utcDate.getTime() - yearStart.getTime()) / 86400000 + 1) / 7,
    );
    return `${utcDate.getUTCFullYear()}-W${String(weekNo).padStart(2, '0')}`;
  }

  async getOrCreateWeeklyDigest(
    userId: string,
    generator: (
      weekKey: string,
    ) => Promise<Omit<WeeklyDigestPayload, 'weekKey' | 'createdAtUtc' | 'isNew'>>,
    now: Date = new Date(),
  ): Promise<WeeklyDigestPayload> {
    const weekKey = AiTutorStorageService.computeIsoWeekKey(now);
    const clientSessionId = `weekly-digest-${weekKey}`;

    if (this.hasSessionModel) {
      const cached = await this.prisma.aiTutorSession.findUnique({
        where: { userId_clientSessionId: { userId, clientSessionId } },
      });
      if (
        cached &&
        cached.messages &&
        typeof cached.messages === 'object' &&
        !Array.isArray(cached.messages)
      ) {
        const snap = cached.messages as Record<string, unknown>;
        return {
          weekKey,
          totalMinutes: Number(snap.totalMinutes ?? 0),
          completedLessons: Number(snap.completedLessons ?? 0),
          rememberedWords: Number(snap.rememberedWords ?? 0),
          currentCefr: String(snap.currentCefr ?? 'A1'),
          targetCefr: String(snap.targetCefr ?? 'B1'),
          summaryVi: String(snap.summaryVi ?? ''),
          focusNextWeekVi: String(snap.focusNextWeekVi ?? ''),
          recommendedLesson:
            snap.recommendedLesson && typeof snap.recommendedLesson === 'object'
              ? (snap.recommendedLesson as WeeklyDigestRecommendedLesson)
              : null,
          createdAtUtc: cached.createdAt.toISOString(),
          isNew: false,
        };
      }
    }

    const generated = await generator(weekKey);
    let createdAtIso = now.toISOString();

    if (this.hasSessionModel) {
      const saved = await this.prisma.aiTutorSession.upsert({
        where: { userId_clientSessionId: { userId, clientSessionId } },
        create: {
          userId,
          clientSessionId,
          title: `Tổng kết tuần ${weekKey}`,
          isWeeklyDigest: true,
          messages: generated as unknown as Prisma.InputJsonValue,
        },
        update: {
          messages: generated as unknown as Prisma.InputJsonValue,
        },
      });
      createdAtIso = saved.createdAt.toISOString();
      await this.pruneOverflowDigests(userId);
    }

    return {
      ...generated,
      weekKey,
      createdAtUtc: createdAtIso,
      isNew: true,
    };
  }

  private async pruneOverflowSessions(userId: string): Promise<void> {
    const overflow = await this.prisma.aiTutorSession.findMany({
      where: { userId, isWeeklyDigest: false },
      orderBy: { updatedAt: 'desc' },
      skip: MAX_STORED_SESSIONS_PER_USER,
      select: { id: true },
    });
    if (overflow.length > 0) {
      await this.prisma.aiTutorSession.deleteMany({
        where: { id: { in: overflow.map((r) => r.id) } },
      });
    }
  }

  private async pruneOverflowDigests(userId: string): Promise<void> {
    const overflow = await this.prisma.aiTutorSession.findMany({
      where: { userId, isWeeklyDigest: true },
      orderBy: { createdAt: 'desc' },
      skip: MAX_STORED_WEEKLY_DIGESTS,
      select: { id: true },
    });
    if (overflow.length > 0) {
      await this.prisma.aiTutorSession.deleteMany({
        where: { id: { in: overflow.map((r) => r.id) } },
      });
    }
  }

  private mapSessionRow(row: {
    clientSessionId: string;
    title: string;
    messages: Prisma.JsonValue;
    createdAt: Date;
    updatedAt: Date;
  }): StoredTutorSessionDto {
    return {
      id: row.clientSessionId,
      title: row.title,
      createdAtUtc: row.createdAt.toISOString(),
      updatedAtUtc: row.updatedAt.toISOString(),
      messages: Array.isArray(row.messages) ? row.messages : [],
    };
  }

  private mapBookmarkRow(row: {
    id: string;
    messageKey: string;
    sessionTitle: string;
    noteText: string;
    cardType: string | null;
    cardSnapshot: Prisma.JsonValue;
    createdAt: Date;
  }): StoredTutorBookmarkDto {
    return {
      id: row.id,
      messageKey: row.messageKey,
      sessionTitle: row.sessionTitle,
      noteText: row.noteText,
      cardType: row.cardType,
      cardSnapshot: row.cardSnapshot ?? null,
      createdAtUtc: row.createdAt.toISOString(),
    };
  }
}
