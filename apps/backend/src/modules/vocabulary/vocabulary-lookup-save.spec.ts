import 'reflect-metadata';
import { plainToInstance } from 'class-transformer';
import { validateSync } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { VocabularyCommandService } from './vocabulary-command.service';
import { VocabularyCreateWordDto } from './vocabulary.dto';
import { LessonVocabularySource, VocabularyService } from './vocabulary.service';

describe('VocabularyService lookup save & DTO validation', () => {
  const now = new Date('2026-11-24T00:00:00Z');
  const userId = '11111111-1111-4111-8111-111111111111';
  const deckRow = (id: string, name: string, deletedAt: Date | null = null) => ({
    id,
    userId,
    sourceTopicId: null,
    name,
    systemKey: null,
    version: 1,
    createdAt: now,
    updatedAt: now,
    deletedAt,
  });

  it('allows bundled learning image paths and https urls on VocabularyCreateWordDto while rejecting unsafe schemes', () => {
    const validLocal = plainToInstance(VocabularyCreateWordDto, {
      commandId: '22222222-2222-4222-8222-222222222222',
      english: 'ready',
      meaning: 'sẵn sàng',
      imageUrl: '/media/learning/v1/images/vocab-ready.jpg',
    });
    expect(validateSync(validLocal)).toHaveLength(0);

    const validHttps = plainToInstance(VocabularyCreateWordDto, {
      commandId: '22222222-2222-4222-8222-222222222222',
      english: 'travel',
      meaning: 'du lịch',
      imageUrl: 'https://cdn.example.com/travel.jpg',
    });
    expect(validateSync(validHttps)).toHaveLength(0);

    const unsafeXss = plainToInstance(VocabularyCreateWordDto, {
      commandId: '22222222-2222-4222-8222-222222222222',
      english: 'bad',
      meaning: 'xấu',
      imageUrl: 'javascript:alert(1)',
    });
    expect(validateSync(unsafeXss).length).toBeGreaterThan(0);

    const unsafeTraversal = plainToInstance(VocabularyCreateWordDto, {
      commandId: '22222222-2222-4222-8222-222222222222',
      english: 'bad',
      meaning: 'xấu',
      imageUrl: '/media/learning/v1/images/../../etc/passwd.jpg',
    });
    expect(validateSync(unsafeTraversal).length).toBeGreaterThan(0);
  });

  it('supports extended skill system decks and idempotent saveLookupWordToDeck deduplication', async () => {
    const customDeckId = '00000000-0000-4000-8000-000000000099';
    const grammarDeckId = '00000000-0000-4000-8000-000000000077';
    const createdWordId = '00000000-0000-4000-8000-000000000123';
    const existingWord = {
      id: '00000000-0000-4000-8000-000000000111',
      deckId: customDeckId,
      english: 'Take off',
      meaning: 'Cất cánh',
      phonetic: '/teɪk ɒf/',
      partOfSpeech: '',
      example: '',
      translation: '',
      imageUrl: null,
      acceptedAnswers: ['Take off'],
      contentVersion: 1,
      version: 1,
      learningState: 'NEEDS_REVIEW',
      lastPresentedAt: null,
      lastReviewedAt: null,
      lastReviewItemId: null,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    };
    const db: Record<string, any> = {
      vocabularyDeck: {
        findFirst: jest.fn(async ({ where }: any) => {
          if (where.systemKey === 'GRAMMAR_WORDS') return null;
          if (where.id === customDeckId) return deckRow(customDeckId, 'My Deck');
          if (where.id === grammarDeckId) {
            return { ...deckRow(grammarDeckId, 'Từ vựng Ngữ pháp'), systemKey: 'GRAMMAR_WORDS' };
          }
          return null;
        }),
        create: jest.fn(async ({ data }: any) => ({
          ...deckRow(grammarDeckId, data.name),
          systemKey: data.systemKey,
        })),
      },
      vocabularyWord: {
        findFirst: jest.fn(async ({ where }: any) => {
          if (where.id === createdWordId) return { ...existingWord, id: createdWordId, deckId: grammarDeckId, english: 'clause', meaning: 'mệnh đề' };
          if (where.id === existingWord.id) return { ...existingWord, partOfSpeech: 'Cụm động từ', version: 2 };
          if (where.deckId === customDeckId && where.OR) return existingWord;
          return null;
        }),
        create: jest.fn(async ({ data }: any) => ({
          ...existingWord,
          id: createdWordId,
          deckId: data.deckId,
          english: data.english,
          meaning: data.meaning,
        })),
        update: jest.fn(async ({ data }: any) => ({
          ...existingWord,
          partOfSpeech: data.partOfSpeech ?? existingWord.partOfSpeech,
          version: 2,
        })),
      },
      vocabularyReviewAttempt: { findMany: jest.fn(async () => []) },
      $queryRaw: jest.fn(async () => []),
    };
    db.$transaction = jest.fn(async (work: (tx: unknown) => Promise<unknown>) => work(db));
    const commands = {
      execute: jest.fn(async (_u, cmdId, _action, _targetId, _payload, run) => {
        const out = await run(db);
        return {
          commandId: cmdId,
          targetId: out.targetId,
          appliedVersion: out.appliedVersion,
          result: out.result,
        };
      }),
      view: jest.fn((receipt: any) => receipt),
    } as unknown as VocabularyCommandService;
    const service = new VocabularyService(db as unknown as PrismaService, commands);

    const skillSaved = await service.saveReadingWord(
      userId,
      {
        commandId: 'cmd-grammar-1',
        english: 'clause',
        meaning: 'mệnh đề',
      } as VocabularyCreateWordDto,
      LessonVocabularySource.Grammar,
    );
    expect(db.vocabularyDeck.create).toHaveBeenCalledWith({
      data: { userId, name: 'Từ vựng Ngữ pháp', systemKey: 'GRAMMAR_WORDS' },
    });
    expect(skillSaved.alreadyExisted).toBe(false);

    const dupCustom = await service.saveLookupWordToDeck(userId, customDeckId, {
      commandId: 'cmd-dup-1',
      english: 'take off',
      meaning: 'cất cánh',
      partOfSpeech: 'Cụm động từ',
    } as VocabularyCreateWordDto);
    expect(dupCustom.alreadyExisted).toBe(true);
    expect(dupCustom.word.partOfSpeech).toBe('Cụm động từ');
  });
});
