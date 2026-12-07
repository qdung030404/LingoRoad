// Real HTTP, PostgreSQL and Firebase Auth Emulator; cleanup is fixture-scoped.
const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { Test } = require('@nestjs/testing');
const { ValidationPipe } = require('@nestjs/common');
const request = require('supertest');
const { AppModule } = require('../dist/app.module');
const { PrismaService } = require('../dist/modules/prisma/prisma.service');
const { MediaStorageService } = require('../dist/modules/media/media-storage.service');
const { HttpExceptionFilter } = require('../dist/common/filters/http-exception.filter');

describe('Personal vocabulary and persisted review', () => {
  let app, prisma;
  const users = [], identities = [];
  const emulator = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const project = process.env.FIREBASE_PROJECT_ID;

  before(async () => {
    assert.match(emulator || '', /^(127\.0\.0\.1|localhost):\d+$/);
    assert.match(project || '', /^demo-/);
    assert.ok(new URL(process.env.DATABASE_URL).pathname.endsWith('_test'));
    process.env.AUTH_PROVIDER = 'firebase';
    const module = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = module.createNestApplication({ logger: false });
    app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true,
      forbidNonWhitelisted: true, transformOptions: { enableImplicitConversion: true } }));
    app.useGlobalFilters(new HttpExceptionFilter());
    await app.init();
    prisma = app.get(PrismaService);
    require('ts-node/register');
    const { seedLearningContent } = require('../prisma/seed-learning.ts');
    await seedLearningContent(prisma);
  });

  after(async () => {
    if (prisma && users.length) await prisma.user.deleteMany({ where: { id: { in: users } } });
    const { getApps } = require('firebase-admin/app');
    const admin = getApps().find(a => a.name === `lingoroad-auth-${project}`);
    if (admin) {
      const { getAuth } = require('firebase-admin/auth');
      for (const uid of identities) await getAuth(admin).deleteUser(uid);
    }
    if (app) await app.close();
  });

  function api(owner, method, url, body) {
    const call = request(app.getHttpServer())[method](url).set('Authorization', `Bearer ${owner.idToken}`);
    return body === undefined ? call : call.send(body);
  }
  async function account() {
    const response = await fetch(`http://${emulator}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-key`, {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: `vocabulary-e2e-${randomUUID()}@example.com`, password: 'VocabularyTest123!', returnSecureToken: true }),
    });
    assert.equal(response.status, 200);
    const identity = await response.json(); identities.push(identity.localId);
    const me = (await api(identity, 'get', '/auth/me').expect(200)).body.data;
    users.push(me.id);
    return { ...identity, userId: me.id };
  }
  async function createDeck(owner, name = 'Bộ từ kiểm thử') {
    return (await api(owner, 'post', '/vocabulary/decks', { commandId: randomUUID(), name }).expect(201)).body.data.deck;
  }
  async function createWord(owner, deck, english = 'apple', extra = {}) {
    return (await api(owner, 'post', `/vocabulary/decks/${deck.id}/words`, {
      commandId: randomUUID(), english, meaning: `Nghĩa ${english}`, ...extra,
    }).expect(201)).body.data.word;
  }
  async function start(owner, deck, scope = 'NEEDS_REVIEW', commandId = randomUUID()) {
    return (await api(owner, 'post', `/vocabulary/decks/${deck.id}/reviews`, { commandId, scope }).expect(200)).body.data;
  }
  const read = async (owner, id) => (await api(owner, 'get', `/vocabulary/reviews/${id}`).expect(200)).body.data.attempt;
  const summary = async owner => (await api(owner, 'get', '/vocabulary/summary').expect(200)).body.data;
  const current = attempt => attempt.items.find(item => item.id === attempt.queue[0]);
  function command(owner, attempt, action, extra = {}, commandId = randomUUID()) {
    return api(owner, 'post', `/vocabulary/reviews/${attempt.id}/commands`, {
      commandId, expectedVersion: attempt.version, action,
      ...(!['SUBMIT', 'ABANDON'].includes(action) ? { itemId: current(attempt).id } : {}), ...extra,
    });
  }
  async function act(owner, attempt, action, extra = {}) {
    return (await command(owner, attempt, action, extra).expect(200)).body.data.attempt;
  }
  async function finish(owner, attempt, rating = 'EASY') {
    while (attempt.queue.length) attempt = await act(owner, attempt, 'RATE', { rating });
    return act(owner, attempt, 'SUBMIT');
  }
  function counts(data, total, remembered, reviewed) {
    assert.equal(data.totals.totalWords, total);
    assert.equal(data.totals.rememberedWords, remembered);
    assert.equal(data.totals.needsReviewWords, total - remembered);
    if (reviewed !== undefined) assert.equal(data.totals.reviewedWords, reviewed);
  }

  it('persists uploaded word images and personal deck covers through the local media route', async (t) => {
    const owner = await account();
    const other = await account();
    const deck = await createDeck(owner);
    assert.equal(deck.canEditCover, true);

    const storage = app.get(MediaStorageService);
    assert.equal(storage.storageMode(), 'local');
    const image = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+X2ioAAAAASUVORK5CYII=',
      'base64',
    );
    const uploaded = await api(owner, 'post', '/vocabulary/upload-image')
      .attach('file', image, { filename: 'illustration.png', contentType: 'image/png' })
      .expect(201);
    const imagePath = uploaded.body.data.url;
    assert.match(imagePath, /^\/media\/vocabulary\/[a-z0-9-]+\.png$/);
    t.after(() => storage.deleteBlob(imagePath.slice('/media/'.length)));
    const downloaded = await request(app.getHttpServer()).get(imagePath)
      .expect('Content-Type', /^image\/png/).expect(200);
    assert.deepEqual(downloaded.body, image);

    const added = await api(owner, 'post', `/vocabulary/decks/${deck.id}/words/batch`, {
      commandId: randomUUID(),
      words: [
        { english: 'tree', meaning: 'cây', imageUrl: imagePath },
        { english: 'leaf', meaning: 'lá' },
      ],
    }).expect(201);
    assert.equal(added.body.data.words[0].imageUrl, imagePath);
    assert.equal(added.body.data.words[1].imageUrl, null);
    const word = added.body.data.words[0];
    const attempt = await start(owner, deck, 'ALL');
    assert.equal(attempt.attempt.items.find(item => item.wordId === word.id).word.imageUrl, imagePath);
    await finish(owner, attempt.attempt);
    const beforeRemove = (await api(owner, 'get', `/vocabulary/decks/${deck.id}/words`).expect(200))
      .body.data.items.find(item => item.id === word.id);
    assert.equal(beforeRemove.learningState, 'REMEMBERED');
    const removed = await api(owner, 'patch', `/vocabulary/words/${word.id}`, {
      commandId: randomUUID(), expectedVersion: beforeRemove.version,
      english: word.english, meaning: word.meaning, imageUrl: null,
    }).expect(200);
    assert.equal(removed.body.data.word.imageUrl, null);
    assert.equal(removed.body.data.word.learningState, 'REMEMBERED');

    const coverUpdate = {
      commandId: randomUUID(), expectedVersion: deck.version, name: deck.name, coverImageUrl: imagePath,
    };
    const deckPath = `/vocabulary/decks/${deck.id}`;
    await api(other, 'patch', deckPath, coverUpdate).expect(404);
    const saved = (await api(owner, 'patch', deckPath, coverUpdate).expect(200)).body.data.deck;
    assert.equal(saved.coverImageUrl, imagePath);
    assert.equal((await api(owner, 'get', deckPath).expect(200)).body.data.deck.coverImageUrl, imagePath);
    assert.equal((await api(owner, 'get', '/vocabulary/decks').expect(200)).body.data.items[0].coverImageUrl, imagePath);
    assert.equal((await summary(owner)).decks[0].coverImageUrl, imagePath);

    const renamed = (await api(owner, 'patch', deckPath, {
      commandId: randomUUID(), expectedVersion: saved.version, name: 'Bộ từ đã đổi tên',
    }).expect(200)).body.data.deck;
    assert.equal(renamed.coverImageUrl, imagePath);
    const cleared = (await api(owner, 'patch', deckPath, {
      commandId: randomUUID(), expectedVersion: renamed.version, name: renamed.name, coverImageUrl: null,
    }).expect(200)).body.data.deck;
    assert.equal(cleared.coverImageUrl, null);
    assert.equal((await summary(owner)).decks[0].coverImageUrl, null);
  });

  it('starts empty and protects CRUD, validation and replay across accounts', async () => {
    await request(app.getHttpServer()).get('/vocabulary/summary').expect(401);
    const a = await account(), b = await account();
    counts(await summary(a), 0, 0, 0);
    await api(a, 'post', '/vocabulary/decks', { commandId: randomUUID(), name: '  ' }).expect(400);
    const payload = { commandId: randomUUID(), name: 'Công việc' };
    const first = (await api(a, 'post', '/vocabulary/decks', payload).expect(201)).body.data;
    const replay = (await api(a, 'post', '/vocabulary/decks', payload).expect(201)).body.data;
    assert.equal(first.deck.id, replay.deck.id);
    assert.deepEqual(first.receipt, replay.receipt);
    await api(a, 'post', '/vocabulary/decks', { ...payload, name: 'Changed' }).expect(409);
    const deck = first.deck;
    const wordPayload = { commandId: randomUUID(), english: 'colleague', meaning: 'đồng nghiệp' };
    const word = (await api(a, 'post', `/vocabulary/decks/${deck.id}/words`, wordPayload).expect(201)).body.data.word;
    const repeatWord = (await api(a, 'post', `/vocabulary/decks/${deck.id}/words`, wordPayload).expect(201)).body.data.word;
    assert.equal(word.id, repeatWord.id);
    counts(await summary(a), 1, 0, 0);
    for (const [method, url, body] of [
      ['get', `/vocabulary/decks/${deck.id}`],
      ['get', `/vocabulary/decks/${deck.id}/words`],
      ['patch', `/vocabulary/decks/${deck.id}`, { commandId: randomUUID(), expectedVersion: deck.version, name: 'Hacked' }],
      ['post', `/vocabulary/decks/${deck.id}/words`, { commandId: randomUUID(), english: 'hack', meaning: 'x' }],
      ['patch', `/vocabulary/words/${word.id}`, { commandId: randomUUID(), expectedVersion: word.version, english: 'hack', meaning: 'x' }],
      ['delete', `/vocabulary/words/${word.id}`, { commandId: randomUUID(), expectedVersion: word.version }],
      ['post', `/vocabulary/decks/${deck.id}/reviews`, { commandId: randomUUID(), scope: 'ALL' }],
    ]) await api(b, method, url, body).expect(404);
    await api(a, 'post', `/vocabulary/decks/${deck.id}/words`, {
      commandId: randomUUID(), english: 'bad', meaning: 'bad', learningState: 'REMEMBERED',
    }).expect(400);
    counts(await summary(b), 0, 0, 0);
  });

  it('deduplicates concurrent start and commands and rejects stale revisions', async () => {
    const owner = await account(), deck = await createDeck(owner);
    await createWord(owner, deck); await createWord(owner, deck, 'pear');
    const starts = await Promise.all(Array.from({ length: 4 }, () => start(owner, deck)));
    assert.equal(new Set(starts.map(r => r.attempt.id)).size, 1);
    let attempt = starts[0].attempt;
    const id = randomUUID();
    const repeated = await Promise.all(Array.from({ length: 4 }, () => command(owner, attempt, 'RATE', { rating: 'EASY' }, id).expect(200)));
    assert.ok(repeated.every(r => r.body.data.receipt.commandId === id));
    assert.equal(new Set(repeated.map(r => r.body.data.receipt.appliedVersion)).size, 1);
    await command(owner, attempt, 'RATE', { rating: 'HARD' }, id).expect(409);
    await command(owner, attempt, 'RATE', { rating: 'EASY' }).expect(409);
    attempt = await read(owner, attempt.id);
    assert.equal(attempt.queue.length, 1);
    counts(await summary(owner), 2, 1, 1);
    const competing = await Promise.all([
      command(owner, attempt, 'RATE', { rating: 'MEDIUM' }),
      command(owner, attempt, 'SKIP'),
    ]);
    assert.deepEqual(competing.map(r => r.status).sort(), [200, 409]);
    const stranger = await account();
    await api(stranger, 'get', `/vocabulary/reviews/${attempt.id}`).expect(404);
    await command(stranger, attempt, 'SKIP').expect(404);
  });

  it('resumes progress, server-normalizes recall and keeps quick ratings separate from correctness', async () => {
    const owner = await account(), deck = await createDeck(owner);
    await createWord(owner, deck, 'apple');
    let attempt = (await start(owner, deck)).attempt;
    attempt = await act(owner, attempt, 'SAVE_PROGRESS', { phase: 'RECALL', draft: '  ＡＰＰＬＥ  ' });
    const restored = await read(owner, attempt.id);
    assert.equal(restored.phase, 'RECALL');
    assert.equal(current(restored).draft, '  ＡＰＰＬＥ  ');
    attempt = await act(owner, restored, 'CHECK_RECALL', { answer: '  ＡＰＰＬＥ  ' });
    assert.equal(current(attempt).isCorrect, true);
    assert.ok(current(attempt).checkedAt);
    counts(await summary(owner), 1, 0, 0);
    await command(owner, attempt, 'CHECK_RECALL', { answer: 'wrong' }).expect(400);
    attempt = await act(owner, attempt, 'RATE', { rating: 'EASY' });
    attempt = await act(owner, attempt, 'SUBMIT');
    assert.equal(attempt.items[0].resultSource, 'RECALL_AFTER_REVEAL');
    assert.equal(attempt.items[0].isCorrect, true);
    assert.equal(attempt.items[0].answerExposed, true);
    counts(await summary(owner), 1, 1, 1);
    attempt = (await start(owner, deck, 'ALL')).attempt;
    attempt = await finish(owner, attempt, 'MEDIUM');
    assert.equal(attempt.items[0].resultSource, 'SELF_REPORT');
    assert.equal(attempt.items[0].isCorrect, null);
    counts(await summary(owner), 1, 0, 1);
  });

  it('rejects false EASY on wrong recall, blank answers, and confirmation before checking', async () => {
    const owner = await account(), deck = await createDeck(owner);
    await createWord(owner, deck, "don't");
    let attempt = (await start(owner, deck)).attempt;
    await command(owner, attempt, 'ADVANCE').expect(400);
    await command(owner, attempt, 'CHECK_RECALL', { answer: '  ' }).expect(400);
    attempt = await act(owner, attempt, 'SAVE_PROGRESS', { phase: 'RECALL' });
    attempt = await act(owner, attempt, 'CHECK_RECALL', { answer: 'dont' });
    assert.equal(current(attempt).isCorrect, false);
    const invalid = await command(owner, attempt, 'RATE', { rating: 'EASY' }).expect(400);
    assert.equal(invalid.body.error.code, 'VOCAB_INVALID_RATING');
    attempt = await act(owner, attempt, 'ADVANCE');
    attempt = await act(owner, attempt, 'SUBMIT');
    assert.equal(attempt.items[0].rating, 'HARD');
    counts(await summary(owner), 1, 0, 1);
  });

  it('preserves meaningful punctuation, accents and explicitly accepted aliases', async () => {
    const owner = await account();
    for (const [english, answer, expected, acceptedAnswers] of [
      ["don't", 'don’t', true, []], ['résumé', 're\u0301sume\u0301', true, []],
      ['résumé', 'resume', false, []], ['apple', 'apple.', false, []],
      ['ice cream', 'ice-cream', false, []], ['colour', 'color', true, ['color']],
    ]) {
      const deck = await createDeck(owner, `Normalize ${randomUUID().slice(0, 8)}`);
      await createWord(owner, deck, english, { acceptedAnswers });
      let attempt = (await start(owner, deck)).attempt;
      attempt = await act(owner, attempt, 'SAVE_PROGRESS', { phase: 'RECALL' });
      attempt = await act(owner, attempt, 'CHECK_RECALL', { answer });
      assert.equal(current(attempt).isCorrect, expected, `${english} versus ${answer}`);
    }
  });

  it('skips only this round, requeues without duplicates, and submits all-skipped honestly', async () => {
    const owner = await account(), deck = await createDeck(owner);
    await createWord(owner, deck); await createWord(owner, deck, 'pear');
    let attempt = (await start(owner, deck)).attempt;
    const first = current(attempt).id;
    attempt = await act(owner, attempt, 'REQUEUE');
    assert.equal(attempt.queue.at(-1), first);
    assert.equal(new Set(attempt.queue).size, 2);
    attempt = await act(owner, attempt, 'SKIP');
    const only = current(attempt).id;
    attempt = await act(owner, attempt, 'REQUEUE');
    assert.deepEqual(attempt.queue, [only]);
    attempt = await act(owner, attempt, 'SKIP');
    const submitId = randomUUID();
    const result = (await command(owner, attempt, 'SUBMIT', {}, submitId).expect(200)).body.data;
    const replay = (await command(owner, attempt, 'SUBMIT', {}, submitId).expect(200)).body.data;
    assert.deepEqual(result.receipt, replay.receipt);
    assert.equal(result.attempt.status, 'COMPLETED');
    assert.equal(result.attempt.items.filter(i => i.state === 'REVIEWED').length, 0);
    assert.equal(result.attempt.items.filter(i => i.state === 'SKIPPED').length, 2);
    counts(await summary(owner), 2, 0, 0);
    const next = await start(owner, deck);
    assert.notEqual(next.attempt.id, attempt.id);
    assert.equal(next.attempt.queue.length, 2);
  });

  it('freezes snapshots and prevents old-version results from restoring a new word state', async () => {
    const owner = await account(), deck = await createDeck(owner);
    const word = await createWord(owner, deck, 'apple');
    let old = (await start(owner, deck)).attempt;
    const edited = (await api(owner, 'patch', `/vocabulary/words/${word.id}`, {
      commandId: randomUUID(), expectedVersion: word.version, english: 'pear', meaning: 'quả lê',
    }).expect(200)).body.data.word;
    assert.ok(edited.contentVersion > word.contentVersion);
    old = await read(owner, old.id);
    assert.equal(current(old).word.english, 'apple');
    await finish(owner, old);
    counts(await summary(owner), 1, 0, 0);
    let next = (await start(owner, deck)).attempt;
    assert.equal(current(next).word.english, 'pear');
    await finish(owner, next);
    counts(await summary(owner), 1, 1, 1);
    const renamed = (await api(owner, 'patch', `/vocabulary/decks/${deck.id}`, {
      commandId: randomUUID(), expectedVersion: deck.version, name: 'Tên mới',
    }).expect(200)).body.data.deck;
    assert.equal(renamed.name, 'Tên mới');
    counts(await summary(owner), 1, 1, 1);
  });

  it('keeps soft-deleted snapshots/history and idempotent delete receipts without resurrection', async () => {
    const owner = await account(), deck = await createDeck(owner);
    const word = await createWord(owner, deck);
    const attempt = (await start(owner, deck)).attempt;
    const deletion = { commandId: randomUUID(), expectedVersion: word.version };
    await api(owner, 'delete', `/vocabulary/words/${word.id}`, deletion).expect(200);
    await api(owner, 'delete', `/vocabulary/words/${word.id}`, deletion).expect(200);
    counts(await summary(owner), 0, 0, 0);
    const done = await finish(owner, attempt);
    assert.equal(done.items[0].word.english, 'apple');
    counts(await summary(owner), 0, 0, 0);
    const deckDelete = { commandId: randomUUID(), expectedVersion: deck.version };
    await api(owner, 'delete', `/vocabulary/decks/${deck.id}`, deckDelete).expect(200);
    await api(owner, 'delete', `/vocabulary/decks/${deck.id}`, deckDelete).expect(200);
    await api(owner, 'get', `/vocabulary/decks/${deck.id}`).expect(404);
    const history = (await api(owner, 'get', '/vocabulary/history').expect(200)).body.data;
    assert.ok(history.items.some(i => i.id === done.id));
    assert.equal((await read(owner, done.id)).items[0].word.english, 'apple');
  });

  it('paginates and searches libraries/history without leaking another account', async () => {
    const owner = await account(), other = await account();
    await createDeck(other, 'Private secret');
    for (let i = 0; i < 3; i++) {
      const deck = await createDeck(owner, `Page ${i}`);
      await createWord(owner, deck, `word${i}`);
      await finish(owner, (await start(owner, deck)).attempt);
    }
    const seen = [];
    let cursor;
    do {
      const page = (await api(owner, 'get', `/vocabulary/decks?limit=1${cursor ? `&cursor=${cursor}` : ''}`).expect(200)).body.data;
      seen.push(...page.items.map(i => i.id)); cursor = page.nextCursor;
    } while (cursor);
    assert.equal(seen.length, 3); assert.equal(new Set(seen).size, 3);
    const search = (await api(owner, 'get', '/vocabulary/decks?query=Page%201').expect(200)).body.data;
    assert.equal(search.items.length, 1);
    const history = (await api(owner, 'get', '/vocabulary/history?limit=1').expect(200)).body.data;
    assert.equal(history.items.length, 1); assert.ok(history.nextCursor);
    const next = (await api(owner, 'get', `/vocabulary/history?limit=1&cursor=${history.nextCursor}`).expect(200)).body.data;
    assert.notEqual(history.items[0].id, next.items[0].id);
  });

  it('rotates batches after skipped words and never inflates lesson or daily activity', async () => {
    const owner = await account(), deck = await createDeck(owner);
    for (let i = 0; i < 101; i++) await createWord(owner, deck, `batch${i}`);
    await api(owner, 'post', '/learning/plan/today', {}).expect(200);
    const initialPlan = (await api(owner, 'get', '/learning/plan/today').expect(200)).body.data;
    const before = (await api(owner, 'get', '/learning/progress').expect(200)).body.data;
    let attempt = (await start(owner, deck)).attempt;
    assert.equal(attempt.items.length, 100);
    const oldIds = new Set(attempt.items.map(i => i.wordId));
    while (attempt.queue.length) attempt = await act(owner, attempt, 'SKIP');
    await act(owner, attempt, 'SUBMIT');
    attempt = (await start(owner, deck)).attempt;
    assert.ok(attempt.items.some(i => !oldIds.has(i.wordId)), 'Words outside the first batch must get an opportunity.');
    await act(owner, attempt, 'ABANDON');
    const after = (await api(owner, 'get', '/learning/progress').expect(200)).body.data;
    assert.deepEqual(after.totals, before.totals);
    assert.equal(after.today.activeSeconds, before.today.activeSeconds);
    assert.equal(after.today.goalMet, before.today.goalMet);
    assert.equal(after.today.hasActivity, before.today.hasActivity);
    assert.deepEqual((await api(owner, 'get', '/learning/plan/today').expect(200)).body.data, initialPlan);
    assert.equal(await prisma.learningActivitySession.count({ where: { userId: owner.userId } }), 0);
    assert.equal(await prisma.learningAttempt.count({ where: { userId: owner.userId } }), 0);
  });

  it('does not invent reviews for empty or remembered decks and keeps abandoned checks unconfirmed', async () => {
    const owner = await account(), deck = await createDeck(owner);
    let result = await start(owner, deck);
    assert.equal(result.attempt, null);
    assert.equal(result.reason, 'NO_WORDS_TO_REVIEW');
    await createWord(owner, deck);
    await finish(owner, (await start(owner, deck)).attempt);
    result = await start(owner, deck);
    assert.equal(result.attempt, null);
    assert.equal(result.reason, 'NO_WORDS_TO_REVIEW');
    let attempt = (await start(owner, deck, 'ALL')).attempt;
    attempt = await act(owner, attempt, 'SAVE_PROGRESS', { phase: 'RECALL' });
    attempt = await act(owner, attempt, 'CHECK_RECALL', { answer: 'wrong' });
    attempt = await act(owner, attempt, 'ABANDON');
    assert.equal(attempt.status, 'ABANDONED');
    assert.equal(attempt.counts.reviewedCount, 0);
    assert.equal(attempt.counts.checkedCount, 0);
    assert.equal(attempt.counts.uncheckedCount, 1);
    assert.equal(attempt.items[0].isCorrect, false);
    counts(await summary(owner), 1, 1, 1);
  });

  it('guards concurrent editorial changes and word pagination/search/cursor ownership', async () => {
    const owner = await account(), other = await account(), deck = await createDeck(owner);
    const word = await createWord(owner, deck, 'apple');
    const updates = await Promise.all(['pear', 'peach'].map(english => api(owner, 'patch', `/vocabulary/words/${word.id}`, {
      commandId: randomUUID(), expectedVersion: word.version, english, meaning: 'trái cây',
    })));
    assert.deepEqual(updates.map(r => r.status).sort(), [200, 409]);
    await createWord(owner, deck, 'banana');
    const first = (await api(owner, 'get', `/vocabulary/decks/${deck.id}/words?limit=1`).expect(200)).body.data;
    assert.equal(first.items.length, 1); assert.ok(first.nextCursor);
    const second = (await api(owner, 'get', `/vocabulary/decks/${deck.id}/words?limit=1&cursor=${first.nextCursor}`).expect(200)).body.data;
    assert.equal(second.items.length, 1); assert.notEqual(first.items[0].id, second.items[0].id);
    const found = (await api(owner, 'get', `/vocabulary/decks/${deck.id}/words?query=BANANA`).expect(200)).body.data;
    assert.equal(found.items.length, 1); assert.equal(found.items[0].english, 'banana');
    const foreignDeck = await createDeck(other), foreignWord = await createWord(other, foreignDeck);
    await api(owner, 'get', `/vocabulary/decks?cursor=${foreignDeck.id}`).expect(404);
    await api(owner, 'get', `/vocabulary/decks/${deck.id}/words?cursor=${foreignWord.id}`).expect(404);
  });

  it('saves reading words atomically without duplicates, survives deck rename, and reflects deletions', async () => {
    const owner = await account();
    const initial = (await api(owner, 'get', '/vocabulary/reading-words').expect(200)).body.data;
    assert.deepEqual(initial, { deck: null, items: [] });

    const payload = { english: 'triage', meaning: 'sàng lọc ưu tiên', phonetic: '/ˈtriːɑːʒ/', example: 'Constant triage shapes reading.' };
    const concurrent = await Promise.all([
      api(owner, 'post', '/vocabulary/reading-words', { commandId: randomUUID(), ...payload }).expect(200),
      api(owner, 'post', '/vocabulary/reading-words', { commandId: randomUUID(), english: '  Triage ', meaning: 'Sàng lọc ưu tiên' }).expect(200),
    ]);
    const flags = concurrent.map(r => r.body.data.alreadyExisted).sort();
    assert.deepEqual(flags, [false, true]);
    const deck = concurrent[0].body.data.deck;
    assert.equal(deck.name, 'Từ vựng Bài đọc');
    assert.equal(deck.totalWords, 1);

    // Same english with distinct meaning is stored as a separate entry.
    const secondMeaning = (await api(owner, 'post', '/vocabulary/reading-words', {
      commandId: randomUUID(), english: 'triage', meaning: 'phân loại mức độ',
    }).expect(200)).body.data;
    assert.equal(secondMeaning.alreadyExisted, false);
    assert.equal(secondMeaning.deck.id, deck.id);

    // Renaming the reading deck preserves its stable systemKey for subsequent saves.
    const renamed = (await api(owner, 'patch', `/vocabulary/decks/${deck.id}`, {
      commandId: randomUUID(), expectedVersion: secondMeaning.deck.version, name: 'Từ hay B2-C1',
    }).expect(200)).body.data.deck;
    const afterRename = (await api(owner, 'post', '/vocabulary/reading-words', {
      commandId: randomUUID(), english: 'permeable', meaning: 'thấm nước',
    }).expect(200)).body.data;
    assert.equal(afterRename.deck.id, renamed.id);
    assert.equal(afterRename.deck.name, 'Từ hay B2-C1');
    assert.equal((await api(owner, 'get', '/vocabulary/decks').expect(200)).body.data.items.length, 1);

    // Deleting a saved word updates GET /vocabulary/reading-words and allows re-saving it later.
    await api(owner, 'delete', `/vocabulary/words/${afterRename.word.id}`, {
      commandId: randomUUID(), expectedVersion: afterRename.word.version,
    }).expect(200);
    const listAfterDelete = (await api(owner, 'get', '/vocabulary/reading-words').expect(200)).body.data;
    assert.equal(listAfterDelete.items.some(w => w.id === afterRename.word.id), false);
    const resaved = (await api(owner, 'post', '/vocabulary/reading-words', {
      commandId: randomUUID(), english: 'permeable', meaning: 'thấm nước',
    }).expect(200)).body.data;
    assert.equal(resaved.alreadyExisted, false);
  });

  it('saves a curated topic once and tracks renamed decks outside the home preview', async () => {
    const owner = await account();
    const other = await account();
    await createDeck(owner, 'First deck');
    await createDeck(owner, 'Second deck');
    const topic = await prisma.curatedTopic.create({ data: {
      slug: `test-${randomUUID()}`, titleEn: 'Test travel', titleVi: 'Du lịch kiểm thử',
      words: { create: { word: 'passport', partOfSpeech: 'noun', meaningVi: 'hộ chiếu' } },
    } });
    try {
      const route = `/vocabulary/curated-topics/${topic.slug}/clone`;
      const results = await Promise.all([0, 1].map(async () =>
        (await api(owner, 'post', route).expect(201)).body.data,
      ));
      const [saved, retry] = results.sort((a, b) => Number(a.alreadySaved) - Number(b.alreadySaved));
      assert.equal(saved.alreadySaved, false);
      assert.equal(saved.importedWordsCount, 1);
      assert.equal(retry.alreadySaved, true);
      assert.equal(retry.deckId, saved.deckId);
      const renamed = await prisma.vocabularyDeck.update({
        where: { id: saved.deckId }, data: { name: 'Chuyến đi' },
      });
      const data = await summary(owner);
      assert.equal(data.decks.some(deck => deck.id === saved.deckId), false);
      assert.deepEqual(data.curatedDecks, { [topic.id]: saved.deckId });
      assert.deepEqual((await summary(other)).curatedDecks, {});
      const library = (await api(owner, 'get', '/vocabulary/decks').expect(200)).body.data;
      assert.equal(library.items.find(deck => deck.id === saved.deckId).name, 'Chuyến đi');
      await api(owner, 'delete', `/vocabulary/decks/${saved.deckId}`, {
        commandId: randomUUID(), expectedVersion: renamed.version,
      }).expect(200);
      assert.deepEqual((await summary(owner)).curatedDecks, {});
    } finally {
      await prisma.curatedTopic.delete({ where: { id: topic.id } });
    }
  });

  it('keeps /vocabulary/summary exact across empty accounts, soft deletes, active reviews and isolated users', async () => {
    const emptyUser = await account();
    const emptyRes = await summary(emptyUser);
    assert.deepEqual(emptyRes, {
      totals: {
        totalWords: 0,
        rememberedWords: 0,
        needsReviewWords: 0,
        reviewedWords: 0,
        completedReviewCount: 0,
      },
      decks: [],
      hasMoreDecks: false,
      curatedDecks: {},
    });

    const owner = await account();
    const other = await account();

    const deck1 = await createDeck(owner, 'Deck One');
    await createWord(owner, deck1, 'alpha');
    await createWord(owner, deck1, 'bravo');
    await finish(owner, (await start(owner, deck1)).attempt, 'EASY');

    const deck2 = await createDeck(owner, 'Deck Two');
    await createWord(owner, deck2, 'charlie');
    const deletedWordInDeck2 = await createWord(owner, deck2, 'delta');
    await finish(owner, (await start(owner, deck2)).attempt, 'HARD');

    const deck3 = await createDeck(owner, 'Deck Three');
    await createWord(owner, deck3, 'echo');

    const withThreeDecks = await summary(owner);
    assert.equal(withThreeDecks.hasMoreDecks, true);
    assert.deepEqual(withThreeDecks.decks.map(d => d.id), [deck1.id, deck2.id]);
    assert.equal(withThreeDecks.totals.totalWords, 5);
    assert.equal(withThreeDecks.totals.rememberedWords, 2);
    assert.equal(withThreeDecks.totals.needsReviewWords, 3);
    assert.equal(withThreeDecks.totals.reviewedWords, 4);
    assert.equal(withThreeDecks.totals.completedReviewCount, 2);

    // Soft-delete one word in deck2 and soft-delete deck1 completely.
    await api(owner, 'delete', `/vocabulary/words/${deletedWordInDeck2.id}`, {
      commandId: randomUUID(), expectedVersion: deletedWordInDeck2.version,
    }).expect(200);
    await api(owner, 'delete', `/vocabulary/decks/${deck1.id}`, {
      commandId: randomUUID(), expectedVersion: deck1.version,
    }).expect(200);

    // Leave an IN_PROGRESS review on deck2 and an ABANDONED review on deck3.
    const activeOnDeck2 = (await start(owner, deck2, 'ALL')).attempt;
    const abandonedOnDeck3 = (await start(owner, deck3, 'ALL')).attempt;
    await act(owner, abandonedOnDeck3, 'ABANDON');

    // Populate a second account with distinct counts to prove per-user isolation.
    const otherDeck = await createDeck(other, 'Other Deck');
    await createWord(other, otherDeck, 'zebra');
    await finish(other, (await start(other, otherDeck)).attempt, 'EASY');

    const ownerSummary = await summary(owner);
    assert.deepEqual(ownerSummary.totals, {
      totalWords: 2,
      rememberedWords: 0,
      needsReviewWords: 2,
      reviewedWords: 1,
      completedReviewCount: 2,
    });
    assert.equal(ownerSummary.hasMoreDecks, false);
    assert.deepEqual(ownerSummary.decks.map(d => d.id), [deck2.id, deck3.id]);
    assert.equal(ownerSummary.decks[0].createdAt, deck2.createdAt);
    assert.equal(ownerSummary.decks[0].deletedAt, null);
    assert.equal(ownerSummary.decks[0].totalWords, 1);
    assert.equal(ownerSummary.decks[0].rememberedWords, 0);
    assert.equal(ownerSummary.decks[0].needsReviewWords, 1);
    assert.equal(ownerSummary.decks[0].reviewedWords, 1);
    assert.equal(ownerSummary.decks[0].activeAttemptId, activeOnDeck2.id);
    assert.equal(ownerSummary.decks[1].totalWords, 1);
    assert.equal(ownerSummary.decks[1].activeAttemptId, null);

    const otherSummary = await summary(other);
    assert.deepEqual(otherSummary.totals, {
      totalWords: 1,
      rememberedWords: 1,
      needsReviewWords: 0,
      reviewedWords: 1,
      completedReviewCount: 1,
    });
    assert.equal(otherSummary.hasMoreDecks, false);
    assert.equal(otherSummary.decks.length, 1);
    assert.equal(otherSummary.decks[0].id, otherDeck.id);
    assert.equal(otherSummary.decks[0].activeAttemptId, null);
  });

  it('keeps /vocabulary/decks exact across empty accounts, tie-break pagination, native ILIKE %, _, \\ semantics, non-matching cursors, invalid cursors, active reviews and isolated users', async () => {
    await request(app.getHttpServer()).get('/vocabulary/decks').expect(401);

    const emptyUser = await account();
    const emptyDecks = (await api(emptyUser, 'get', '/vocabulary/decks').expect(200)).body.data;
    assert.deepEqual(emptyDecks, { items: [], nextCursor: null });

    const owner = await account();
    const other = await account();

    const otherDeck = await createDeck(other, 'A_B Secret');
    await createWord(other, otherDeck, 'secret');

    const tieA = await createDeck(owner, 'Tie Deck A');
    const tieB = await createDeck(owner, 'Tie Deck B');
    const sharedCreatedAt = new Date('2026-11-24T00:00:00.000Z');
    await prisma.vocabularyDeck.updateMany({
      where: { id: { in: [tieA.id, tieB.id] } },
      data: { createdAt: sharedCreatedAt },
    });

    await createWord(owner, tieA, 'alpha');
    await finish(owner, (await start(owner, tieA)).attempt, 'EASY');

    await createWord(owner, tieB, 'bravo');
    await finish(owner, (await start(owner, tieB)).attempt, 'HARD');
    const abandonedOnTieB = (await start(owner, tieB, 'ALL')).attempt;
    await act(owner, abandonedOnTieB, 'ABANDON');

    const deckAB = await createDeck(owner, 'AB');
    const deckAUnderB = await createDeck(owner, 'A_B');
    const deckAPctB = await createDeck(owner, 'A%B');
    const deckAHashB = await createDeck(owner, 'A#B');
    const deckASlashB = await createDeck(owner, 'A\\B');

    await createWord(owner, deckAPctB, 'metric');
    const softDeletedWord = await createWord(owner, deckAPctB, 'obsolete');
    await api(owner, 'delete', `/vocabulary/words/${softDeletedWord.id}`, {
      commandId: randomUUID(),
      expectedVersion: softDeletedWord.version,
    }).expect(200);
    const activeOnPctB = (await start(owner, deckAPctB, 'ALL')).attempt;

    const nonMatchMid = await createDeck(owner, 'Mid NonMatch');
    const beta1 = await createDeck(owner, 'Beta 1');
    const beta2 = await createDeck(owner, 'Beta 2');
    const beta3 = await createDeck(owner, 'Beta 3');

    const orderedDecks = [
      [deckAB, '2026-11-24T00:01:00.000Z'],
      [deckAUnderB, '2026-11-24T00:02:00.000Z'],
      [deckAPctB, '2026-11-24T00:03:00.000Z'],
      [deckAHashB, '2026-11-24T00:04:00.000Z'],
      [deckASlashB, '2026-11-24T00:05:00.000Z'],
      [nonMatchMid, '2026-11-24T00:06:00.000Z'],
      [beta1, '2026-11-24T00:07:00.000Z'],
      [beta2, '2026-11-24T00:08:00.000Z'],
      [beta3, '2026-11-24T00:09:00.000Z'],
    ];
    for (const [deck, iso] of orderedDecks) {
      await prisma.vocabularyDeck.update({ where: { id: deck.id }, data: { createdAt: new Date(iso) } });
    }

    const softDeletedDeck = await createDeck(owner, 'Removed Deck');
    await api(owner, 'delete', `/vocabulary/decks/${softDeletedDeck.id}`, {
      commandId: randomUUID(),
      expectedVersion: softDeletedDeck.version,
    }).expect(200);

    const expectedTieOrder = [tieA.id, tieB.id].sort();
    const expectedAllOrder = [...expectedTieOrder, ...orderedDecks.map(([deck]) => deck.id)];

    const pagedItems = [];
    let cursor = null;
    do {
      const url = `/vocabulary/decks?limit=1${cursor ? `&cursor=${cursor}` : ''}`;
      const page = (await api(owner, 'get', url).expect(200)).body.data;
      assert.equal(page.items.length, 1);
      pagedItems.push(page.items[0]);
      cursor = page.nextCursor;
      if (pagedItems.length < expectedAllOrder.length) {
        assert.equal(cursor, page.items[0].id);
      } else {
        assert.equal(cursor, null);
      }
    } while (cursor);

    assert.deepEqual(pagedItems.map(i => i.id), expectedAllOrder);

    const byId = new Map(pagedItems.map(item => [item.id, item]));
    assert.equal(new Date(byId.get(tieA.id).createdAt).toISOString(), sharedCreatedAt.toISOString());
    assert.equal(byId.get(tieA.id).deletedAt, null);
    assert.equal(byId.get(tieA.id).totalWords, 1);
    assert.equal(byId.get(tieA.id).rememberedWords, 1);
    assert.equal(byId.get(tieA.id).needsReviewWords, 0);
    assert.equal(byId.get(tieA.id).reviewedWords, 1);
    assert.equal(byId.get(tieA.id).activeAttemptId, null);

    assert.equal(byId.get(tieB.id).totalWords, 1);
    assert.equal(byId.get(tieB.id).rememberedWords, 0);
    assert.equal(byId.get(tieB.id).needsReviewWords, 1);
    assert.equal(byId.get(tieB.id).reviewedWords, 1);
    assert.equal(byId.get(tieB.id).activeAttemptId, null);

    assert.equal(byId.get(deckAPctB.id).totalWords, 1);
    assert.equal(byId.get(deckAPctB.id).rememberedWords, 0);
    assert.equal(byId.get(deckAPctB.id).needsReviewWords, 1);
    assert.equal(byId.get(deckAPctB.id).reviewedWords, 0);
    assert.equal(byId.get(deckAPctB.id).activeAttemptId, activeOnPctB.id);

    // Preserves PostgreSQL native ILIKE semantics (wildcards %, _ and backslash escape \)
    // across deck names and active saved word english/meaning ("Nghĩa bravo" in tieB contains "a b").
    const searchCases = [
      ['A_B', [tieB.id, deckAUnderB.id, deckAPctB.id, deckAHashB.id, deckASlashB.id]],
      ['A%B', [tieB.id, deckAB.id, deckAUnderB.id, deckAPctB.id, deckAHashB.id, deckASlashB.id]],
      ['A\\B', [deckAB.id]],
      ['A\\\\B', [deckASlashB.id]],
      ['A\\%B', [deckAPctB.id]],
      ['A\\_B', [deckAUnderB.id]],
      ['\\', []],
      ['bravo', [tieB.id]],
      ['obsolete', []],
    ];
    for (const [term, expectedIds] of searchCases) {
      const res = (
        await api(owner, 'get', `/vocabulary/decks?query=${encodeURIComponent(term)}`).expect(200)
      ).body.data;
      assert.deepEqual(res.items.map(i => i.id), expectedIds, `query=${term}`);
      assert.equal(res.nextCursor, null);
    }

    // Standard pagination over matching cursor rows.
    const betaPage1 = (
      await api(owner, 'get', '/vocabulary/decks?query=Beta&limit=1').expect(200)
    ).body.data;
    assert.deepEqual(betaPage1.items.map(i => i.id), [beta1.id]);
    assert.equal(betaPage1.nextCursor, beta1.id);

    const betaPage2 = (
      await api(owner, 'get', `/vocabulary/decks?query=Beta&limit=1&cursor=${betaPage1.nextCursor}`).expect(200)
    ).body.data;
    assert.deepEqual(betaPage2.items.map(i => i.id), [beta2.id]);
    assert.equal(betaPage2.nextCursor, beta2.id);

    // Valid owned cursor whose deck name does NOT match query before matching rows (>= cursor + OFFSET 1 parity).
    const nonMatchingBeforePage1 = (
      await api(owner, 'get', `/vocabulary/decks?query=Beta&limit=1&cursor=${nonMatchMid.id}`).expect(200)
    ).body.data;
    assert.deepEqual(nonMatchingBeforePage1.items.map(i => i.id), [beta2.id]);
    assert.equal(nonMatchingBeforePage1.nextCursor, beta2.id);

    const nonMatchingBeforePage2 = (
      await api(owner, 'get', `/vocabulary/decks?query=Beta&limit=1&cursor=${nonMatchingBeforePage1.nextCursor}`).expect(200)
    ).body.data;
    assert.deepEqual(nonMatchingBeforePage2.items.map(i => i.id), [beta3.id]);
    assert.equal(nonMatchingBeforePage2.nextCursor, null);

    // Valid owned non-matching cursor positioned after all matching rows returns an empty page (not 404).
    const nonMatchingAfter = (
      await api(owner, 'get', `/vocabulary/decks?query=Tie&cursor=${beta3.id}`).expect(200)
    ).body.data;
    assert.deepEqual(nonMatchingAfter, { items: [], nextCursor: null });

    // Valid cursor at the very end without query returns an empty page (not 404).
    const tailPage = (
      await api(owner, 'get', `/vocabulary/decks?cursor=${beta3.id}`).expect(200)
    ).body.data;
    assert.deepEqual(tailPage, { items: [], nextCursor: null });

    // Soft-deleted, cross-user, or missing cursor must return 404.
    for (const badCursor of [softDeletedDeck.id, otherDeck.id, randomUUID()]) {
      const errRes = await api(owner, 'get', `/vocabulary/decks?cursor=${badCursor}`).expect(404);
      assert.equal(errRes.body.error.code, 'VOCAB_NOT_FOUND');
    }

    const otherDecks = (await api(other, 'get', '/vocabulary/decks').expect(200)).body.data;
    assert.deepEqual(otherDecks.items.map(i => i.id), [otherDeck.id]);
    assert.equal(otherDecks.items[0].totalWords, 1);
    assert.equal(otherDecks.nextCursor, null);
  });

  it('deduplicates mixed batch words case-insensitively and preserves receipt.result.wordIds order across commandId replay', async () => {
    const owner = await account();
    const deck = await createDeck(owner, 'Lô từ vựng hỗn hợp');

    await createWord(owner, deck, 'apple', { partOfSpeech: 'noun' });
    await createWord(owner, deck, 'run', { partOfSpeech: 'verb' });
    const removed = await createWord(owner, deck, 'ghost', { partOfSpeech: 'noun' });
    await api(owner, 'delete', `/vocabulary/words/${removed.id}`, {
      commandId: randomUUID(),
      expectedVersion: removed.version,
    }).expect(200);

    const batchPayload = {
      commandId: randomUUID(),
      words: [
        { english: 'zebra', meaning: 'ngựa vằn', partOfSpeech: 'noun' },
        { english: 'APPLE', meaning: 'quả táo trùng khác hoa thường', partOfSpeech: 'NOUN' },
        { english: 'mango', meaning: 'quả xoài', partOfSpeech: 'noun' },
        { english: 'ZEBRA', meaning: 'ngựa vằn trùng trong lô', partOfSpeech: 'Noun' },
        { english: 'apple', meaning: 'quả táo trùng y hệt', partOfSpeech: 'noun' },
        { english: 'Run', meaning: 'cuộc chạy (danh từ)', partOfSpeech: 'NOUN' },
        { english: 'Ghost', meaning: 'bóng ma thêm lại sau xóa mềm', partOfSpeech: 'noun' },
        { english: 'apricot', meaning: 'quả mơ', partOfSpeech: 'noun' },
        { english: 'mAnGo', meaning: 'quả xoài trùng lần hai', partOfSpeech: 'NOUN' },
      ],
    };

    const first = (await api(owner, 'post', `/vocabulary/decks/${deck.id}/words/batch`, batchPayload).expect(201)).body.data;
    assert.equal(first.receipt.result.count, 5);
    assert.equal(first.receipt.result.wordIds.length, 5);
    assert.deepEqual(first.words.map(w => w.id), first.receipt.result.wordIds);
    assert.deepEqual(
      first.words.map(w => [w.english, w.partOfSpeech]),
      [
        ['zebra', 'noun'],
        ['mango', 'noun'],
        ['Run', 'NOUN'],
        ['Ghost', 'noun'],
        ['apricot', 'noun'],
      ],
    );

    const countAfterFirst = await prisma.vocabularyWord.count({
      where: { deckId: deck.id, deletedAt: null },
    });
    assert.equal(countAfterFirst, 7);

    const replay = (await api(owner, 'post', `/vocabulary/decks/${deck.id}/words/batch`, batchPayload).expect(201)).body.data;
    assert.deepEqual(replay.receipt, first.receipt);
    assert.deepEqual(replay.words.map(w => w.id), replay.receipt.result.wordIds);
    assert.deepEqual(replay.words.map(w => w.id), first.receipt.result.wordIds);
    assert.deepEqual(replay.words, first.words);

    const countAfterReplay = await prisma.vocabularyWord.count({
      where: { deckId: deck.id, deletedAt: null },
    });
    assert.equal(countAfterReplay, countAfterFirst);

    // Regression: tuple serialization avoids delimiter collisions between ("a:::b", "c") and ("a", "b:::c")
    const delimDeck = await createDeck(owner, 'Kiểm tra phân tách khóa');
    await createWord(owner, delimDeck, 'a:::b', { partOfSpeech: 'c' });
    const delimPayload = {
      commandId: randomUUID(),
      words: [
        { english: 'a', meaning: 'nghĩa thứ nhất', partOfSpeech: 'b:::c' },
        { english: 'a:::b', meaning: 'nghĩa thứ hai', partOfSpeech: 'verb' },
      ],
    };
    const delimFirst = (
      await api(owner, 'post', `/vocabulary/decks/${delimDeck.id}/words/batch`, delimPayload).expect(201)
    ).body.data;
    assert.equal(delimFirst.receipt.result.count, 2);
    assert.equal(delimFirst.receipt.result.wordIds.length, 2);
    assert.deepEqual(delimFirst.words.map(w => w.id), delimFirst.receipt.result.wordIds);
    assert.deepEqual(
      delimFirst.words.map(w => [w.english, w.partOfSpeech]),
      [
        ['a', 'b:::c'],
        ['a:::b', 'verb'],
      ],
    );

    const delimReplay = (
      await api(owner, 'post', `/vocabulary/decks/${delimDeck.id}/words/batch`, delimPayload).expect(201)
    ).body.data;
    assert.deepEqual(delimReplay.words.map(w => w.id), delimFirst.receipt.result.wordIds);
    assert.equal(
      await prisma.vocabularyWord.count({ where: { deckId: delimDeck.id, deletedAt: null } }),
      3,
    );
  });
});
