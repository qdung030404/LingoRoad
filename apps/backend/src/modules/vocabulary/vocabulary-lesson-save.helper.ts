import { VocabularyDeck, VocabularyWord } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { VocabularyCommandService } from './vocabulary-command.service';
import {
  VocabularyBatchWordItemDto,
  VocabularyCreateWordDto,
} from './vocabulary.dto';
import { Db, vocabInvalid, wordView } from './vocabulary.types';

export enum LessonVocabularySource {
  Reading = 'reading',
  Listening = 'listening',
  Speaking = 'speaking',
  Grammar = 'grammar',
  Writing = 'writing',
  AiTutor = 'ai_tutor',
  General = 'general',
}

export const LESSON_VOCABULARY_DECKS: Record<
  LessonVocabularySource,
  { key: string; name: string }
> = {
  [LessonVocabularySource.Reading]: { key: 'READING_WORDS', name: 'Từ vựng Bài đọc' },
  [LessonVocabularySource.Listening]: { key: 'LISTENING_WORDS', name: 'Từ vựng Bài nghe' },
  [LessonVocabularySource.Speaking]: { key: 'SPEAKING_WORDS', name: 'Từ vựng Bài nói' },
  [LessonVocabularySource.Grammar]: { key: 'GRAMMAR_WORDS', name: 'Từ vựng Ngữ pháp' },
  [LessonVocabularySource.Writing]: { key: 'WRITING_WORDS', name: 'Từ vựng Luyện viết' },
  [LessonVocabularySource.AiTutor]: { key: 'AI_TUTOR_WORDS', name: 'Từ vựng Trợ lý AI' },
  [LessonVocabularySource.General]: { key: 'SAVED_WORDS', name: 'Từ đã lưu' },
};

export type RawDeckStatsRow = {
  id: string;
  name: string;
  systemKey?: string | null;
  coverImageUrl: string | null;
  version: number;
  deletedAt: Date | string | null;
  createdAt: Date | string;
  totalWords: number;
  rememberedWords: number;
  reviewedWords: number;
  activeAttemptId: string | null;
};

export const wordDedupeKey = (english: string, partOfSpeech: string): string =>
  JSON.stringify([english.trim().toLowerCase(), partOfSpeech.trim().toLowerCase()]);

export const canEditDeckCover = (
  deck: Pick<VocabularyDeck, 'sourceTopicId' | 'systemKey'>,
): boolean => deck.sourceTopicId == null && deck.systemKey == null;

export function buildDeckViewHelper(
  deck: {
    id: string;
    name: string;
    systemKey?: string | null;
    coverImageUrl: string | null;
    version: number;
    deletedAt: Date | string | null;
    createdAt: Date | string;
  },
  stats?: { totalWords?: number; rememberedWords?: number; reviewedWords?: number },
  activeAttemptId: string | null = null,
) {
  const totalWords = Number(stats?.totalWords ?? 0);
  const rememberedWords = Number(stats?.rememberedWords ?? 0);
  const reviewedWords = Number(stats?.reviewedWords ?? 0);
  return {
    id: deck.id,
    name: deck.name,
    systemKey: deck.systemKey ?? null,
    coverImageUrl: deck.coverImageUrl ?? null,
    version: Number(deck.version),
    deletedAt: deck.deletedAt ? new Date(deck.deletedAt) : null,
    createdAt: new Date(deck.createdAt),
    totalWords,
    rememberedWords,
    needsReviewWords: totalWords - rememberedWords,
    reviewedWords,
    activeAttemptId,
  };
}

export function buildWordDataHelper(
  dto: VocabularyCreateWordDto | VocabularyBatchWordItemDto,
  old?: VocabularyWord,
) {
  const english = dto.english.trim();
  const meaning = dto.meaning.trim();
  if (!english || !meaning) vocabInvalid('Nhập từ tiếng Anh và nghĩa.');
  const aliases = dto.acceptedAnswers ?? old?.acceptedAnswers.filter((a) => a !== old.english) ?? [];
  if (aliases.some((a) => !a.trim())) vocabInvalid('Đáp án thay thế không được rỗng.');
  const alternatives = [...new Set(aliases.map((a) => a.trim()).filter((a) => a !== english))];
  if (alternatives.length > 10) vocabInvalid('Chỉ thêm tối đa 10 đáp án thay thế.');
  return {
    english,
    meaning,
    phonetic: dto.phonetic ?? old?.phonetic ?? '',
    partOfSpeech: dto.partOfSpeech ?? old?.partOfSpeech ?? '',
    example: dto.example ?? old?.example ?? '',
    translation: dto.translation ?? old?.translation ?? '',
    imageUrl: dto.imageUrl === undefined ? old?.imageUrl ?? null : dto.imageUrl,
    acceptedAnswers: [english, ...alternatives],
  };
}

export async function findLessonVocabularyDeckHelper(
  db: Db,
  userId: string,
  source: LessonVocabularySource,
) {
  const { key, name } = LESSON_VOCABULARY_DECKS[source];
  const deck = await db.vocabularyDeck.findFirst({
    where: { userId, systemKey: key, deletedAt: null },
    orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
  });
  if (deck || source !== LessonVocabularySource.Reading) return deck;
  return db.vocabularyDeck.findFirst({
    where: { userId, deletedAt: null, name: { equals: name, mode: 'insensitive' } },
    orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
  });
}

async function upsertExistingLookupWord(
  db: Db,
  deckId: string,
  existing: VocabularyWord,
  normalized: ReturnType<typeof buildWordDataHelper>,
) {
  const needsImage = !existing.imageUrl && Boolean(normalized.imageUrl);
  const needsPos = !existing.partOfSpeech && Boolean(normalized.partOfSpeech);
  if (needsImage || needsPos) {
    const updated = await db.vocabularyWord.update({
      where: { id: existing.id },
      data: {
        ...(needsImage ? { imageUrl: normalized.imageUrl } : {}),
        ...(needsPos ? { partOfSpeech: normalized.partOfSpeech } : {}),
        version: { increment: 1 },
      },
    });
    return {
      targetId: updated.id,
      appliedVersion: updated.version,
      result: { deckId, wordId: updated.id, alreadyExisted: true },
    };
  }
  return {
    targetId: existing.id,
    appliedVersion: existing.version,
    result: { deckId, wordId: existing.id, alreadyExisted: true },
  };
}

export async function saveReadingWordHelper(params: {
  prisma: PrismaService;
  commands: VocabularyCommandService;
  userId: string;
  dto: VocabularyCreateWordDto;
  source: LessonVocabularySource;
  ownedDeck: (db: Db, uid: string, id: string, includeDeleted?: boolean) => Promise<VocabularyDeck>;
  deckView: (db: Db, deck: VocabularyDeck) => Promise<ReturnType<typeof buildDeckViewHelper>>;
  readWord: (uid: string, id: string) => Promise<ReturnType<typeof wordView> & { acceptedAnswers: string[] }>;
}) {
  const { prisma, commands, userId, dto, source, ownedDeck, deckView, readWord } = params;
  const normalized = buildWordDataHelper(dto);
  const { key, name } = LESSON_VOCABULARY_DECKS[source];
  const action = `SAVE_${source.toUpperCase()}_WORD`;
  const receipt = await commands.execute(userId, dto.commandId, action, `${source}-deck`, dto, async (db) => {
    let deck = await findLessonVocabularyDeckHelper(db, userId, source);
    if (!deck) {
      deck = await db.vocabularyDeck.create({
        data: { userId, name, systemKey: key },
      });
    } else if (deck.systemKey !== key) {
      deck = await db.vocabularyDeck.update({
        where: { id: deck.id },
        data: { systemKey: key },
      });
    }
    const existing = await db.vocabularyWord.findFirst({
      where: {
        deckId: deck.id,
        deletedAt: null,
        english: { equals: normalized.english, mode: 'insensitive' },
        meaning: { equals: normalized.meaning, mode: 'insensitive' },
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
    });
    if (existing) {
      return upsertExistingLookupWord(db, deck.id, existing, normalized);
    }
    const word = await db.vocabularyWord.create({ data: { deckId: deck.id, ...normalized } });
    return {
      targetId: word.id,
      appliedVersion: word.version,
      result: { deckId: deck.id, wordId: word.id, alreadyExisted: false },
    };
  });
  const result = receipt.result as { deckId: string; alreadyExisted?: boolean };
  const deck = await ownedDeck(prisma, userId, result.deckId, true);
  return {
    receipt: commands.view(receipt),
    deck: await deckView(prisma, deck),
    word: await readWord(userId, receipt.targetId),
    alreadyExisted: Boolean(result.alreadyExisted),
  };
}

export async function saveLookupWordToDeckHelper(params: {
  prisma: PrismaService;
  commands: VocabularyCommandService;
  userId: string;
  deckId: string;
  dto: VocabularyCreateWordDto;
  ownedDeck: (db: Db, uid: string, id: string, includeDeleted?: boolean) => Promise<VocabularyDeck>;
  deckView: (db: Db, deck: VocabularyDeck) => Promise<ReturnType<typeof buildDeckViewHelper>>;
  readWord: (uid: string, id: string) => Promise<ReturnType<typeof wordView> & { acceptedAnswers: string[] }>;
}) {
  const { prisma, commands, userId, deckId, dto, ownedDeck, deckView, readWord } = params;
  const normalized = buildWordDataHelper(dto);
  const receipt = await commands.execute(userId, dto.commandId, 'SAVE_LOOKUP_WORD_TO_DECK', deckId, dto, async (db) => {
    await ownedDeck(db, userId, deckId);
    const existing = await db.vocabularyWord.findFirst({
      where: {
        deckId,
        deletedAt: null,
        english: { equals: normalized.english, mode: 'insensitive' },
        OR: [
          { meaning: { equals: normalized.meaning, mode: 'insensitive' } },
          { partOfSpeech: { equals: normalized.partOfSpeech, mode: 'insensitive' } },
        ],
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
    });
    if (existing) {
      return upsertExistingLookupWord(db, deckId, existing, normalized);
    }
    const word = await db.vocabularyWord.create({ data: { deckId, ...normalized } });
    return {
      targetId: word.id,
      appliedVersion: word.version,
      result: { deckId, wordId: word.id, alreadyExisted: false },
    };
  });
  const result = receipt.result as { deckId: string; alreadyExisted?: boolean };
  const deck = await ownedDeck(prisma, userId, result.deckId, true);
  return {
    receipt: commands.view(receipt),
    deck: await deckView(prisma, deck),
    word: await readWord(userId, receipt.targetId),
    alreadyExisted: Boolean(result.alreadyExisted),
  };
}
