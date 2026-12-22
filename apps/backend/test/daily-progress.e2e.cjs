// Acceptance tests use real Firebase Auth Emulator, HTTP and PostgreSQL.
// Every modified row belongs to an account this suite creates.
const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { Test } = require('@nestjs/testing');
const { ValidationPipe } = require('@nestjs/common');
const request = require('supertest');
const { AppModule } = require('../dist/app.module');
const { PrismaService } = require('../dist/modules/prisma/prisma.service');
const { HttpExceptionFilter } = require('../dist/common/filters/http-exception.filter');

describe('Daily plans and observed learning time', () => {
  let app, prisma, lessons;
  const users = [], identities = [];
  const emulator = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const project = process.env.FIREBASE_PROJECT_ID;
  const kinds = ['GRAMMAR', 'VOCABULARY', 'READING', 'LISTENING'];
  const dayMs = 86400000;
  const localDate = value => new Date(new Date(value).getTime() + 7 * 3600000).toISOString().slice(0, 10);
  function safeDayWindow(minOffsetMs) {
    const nowMs = Date.now();
    const today = localDate(nowMs);
    const todayStartMs = new Date(`${today}T00:00:00+07:00`).getTime();
    if (nowMs - todayStartMs >= minOffsetMs) {
      return { date: today, endMs: nowMs, isYesterday: false };
    }
    return { date: localDate(todayStartMs - 1), endMs: todayStartMs - 5000, isYesterday: true };
  }

  before(async () => {
    assert.match(emulator || '', /^(127\.0\.0\.1|localhost):\d+$/);
    assert.match(project || '', /^demo-/);
    assert.ok(new URL(process.env.DATABASE_URL).pathname.endsWith('_test'));
    process.env.AUTH_PROVIDER = 'firebase';
    require('ts-node/register');
    const { seedLearningContent } = require('../prisma/seed-learning.ts');
    const module = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = module.createNestApplication({ logger: false });
    app.useGlobalPipes(new ValidationPipe({
      whitelist: true, transform: true,
      forbidNonWhitelisted: true, transformOptions: { enableImplicitConversion: true }
    }));
    app.useGlobalFilters(new HttpExceptionFilter());
    await app.init();
    prisma = app.get(PrismaService);
    await seedLearningContent(prisma);
    const published = await prisma.learningLesson.findMany({
      where: { published: true }, orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
    });
    lessons = Object.fromEntries(kinds.map(kind => [kind, published.find(row => row.kind === kind)]));
    assert.ok(kinds.every(kind => lessons[kind]));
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
      body: JSON.stringify({ email: `daily-e2e-${randomUUID()}@example.com`, password: 'DailyLearning123!', returnSecureToken: true }),
    });
    assert.equal(response.status, 200);
    const identity = await response.json(); identities.push(identity.localId);
    const me = (await api(identity, 'get', '/auth/me').expect(200)).body.data;
    users.push(me.id);
    return { ...identity, userId: me.id };
  }
  async function preferences(owner, minutes, preferredKinds = kinds) {
    const old = (await api(owner, 'get', '/learning/preferences').expect(200)).body.data;
    return (await api(owner, 'patch', '/learning/preferences', {
      dailyGoalMinutes: minutes, preferredKinds, expectedVersion: old.version,
    }).expect(200)).body.data;
  }
  const plan = async owner => (await api(owner, 'post', '/learning/plan/today', {}).expect(200)).body.data.plan;
  const progress = async owner => (await api(owner, 'get', '/learning/progress').expect(200)).body.data;
  const start = async (owner, lesson) => (await api(owner, 'post', `/learning/lessons/${lesson.id}/attempts`, {}).expect(201)).body.data;
  async function finish(owner, lesson, correctCount = 5, existingAttempt = null) {
    let attempt = existingAttempt ?? await start(owner, lesson);
    for (const [index, question] of lesson.content.questions.entries()) {
      const optionId = index < correctCount ? question.correctOptionId
        : question.options.find(option => option.id !== question.correctOptionId).id;
      attempt = (await api(owner, 'put', `/learning/attempts/${attempt.id}/answers/${question.id}/check`, {
        optionId, expectedVersion: attempt.version,
      }).expect(200)).body.data;
    }
    return (await api(owner, 'post', `/learning/attempts/${attempt.id}/submit`, { expectedVersion: attempt.version }).expect(200)).body.data;
  }
  const open = async (owner, attemptId, clientRunId = randomUUID()) =>
    (await api(owner, 'post', `/learning/attempts/${attemptId}/activity-sessions`, { clientRunId }).expect(200)).body.data;
  const send = (owner, sessionId, segments) => api(owner, 'post', `/learning/activity-sessions/${sessionId}/segments`, { segments });
  async function anchored(owner, attempt, anchorAt) {
    const session = await open(owner, attempt.id);
    await prisma.learningActivitySession.update({ where: { id: session.sessionId }, data: { anchorAt } });
    return session.sessionId;
  }

  it('does not create a plan on GET and initializes one stable plan under concurrent starts', async () => {
    await request(app.getHttpServer()).get('/learning/progress').expect(401);
    const owner = await account();
    assert.equal((await api(owner, 'get', '/learning/plan/today').expect(200)).body.data.plan, null);
    const home = (await api(owner, 'get', '/learning/home').expect(200)
      .expect('Cache-Control', 'private, no-store')).body.data;
    assert.equal(home.planStatus, 'missing');
    assert.equal(home.plan, null);
    assert.ok(home.continueLesson?.id);
    assert.equal(await prisma.learningDayPlan.count({ where: { userId: owner.userId } }), 0);
    assert.equal(home.days.length, 7);
    const initial = await progress(owner);
    assert.equal(initial.today.activeSeconds, 0);
    assert.equal(initial.today.timeMeasured, false);
    assert.equal(initial.trackingStartedAt, null);
    const results = await Promise.all(Array.from({ length: 5 }, () => plan(owner)));
    assert.equal(new Set(results.map(item => item.id)).size, 1);
    assert.equal(await prisma.learningDayPlan.count({ where: { userId: owner.userId } }), 1);
    assert.equal(results[0].timeZone, 'Asia/Ho_Chi_Minh');
    assert.deepEqual((await plan(owner)).items, results[0].items);
    const currentHome = (await api(owner, 'get', '/learning/home').expect(200)).body.data;
    assert.equal(currentHome.planStatus, 'ready');
    assert.equal(currentHome.plan.id, results[0].id);
    assert.equal(currentHome.plan.continueLessonId, currentHome.continueLesson.id);
    assert.deepEqual(currentHome.days, (await progress(owner)).days);
    assert.ok(results[0].items.every(item => item.reason && item.reasonCode));
  });

  it('applies a today-only duration to the plan and progress without changing the profile goal', async () => {
    const owner = await account();
    const prefs = await preferences(owner, 20);
    const before = await plan(owner);
    const body = {
      dailyGoalMinutes: prefs.dailyGoalMinutes,
      preferredKinds: prefs.preferredKinds,
      expectedVersion: prefs.version,
      todayDuration: { date: before.date, expectedPlanVersion: before.version, minutes: 5 },
    };
    await api(owner, 'patch', '/learning/preferences', {
      ...body, todayDuration: { ...body.todayDuration, minutes: 121 },
    }).expect(400);
    const saved = (await api(owner, 'patch', '/learning/preferences', body).expect(200)).body.data;
    assert.equal(saved.dailyGoalMinutes, 20);
    assert.equal(saved.version, prefs.version);
    const home = (await api(owner, 'get', '/learning/home').expect(200)).body.data;
    assert.equal(home.planStatus, 'ready');
    assert.equal(home.plan.dailyGoalMinutes, 5);
    assert.equal(home.plan.estimatedMinutes, 5);
    assert.equal(home.today.dailyGoalMinutes, 5);
    assert.equal((await progress(owner)).today.dailyGoalMinutes, 5);
    assert.equal((await plan(owner)).version, home.plan.version);
    await api(owner, 'patch', '/learning/preferences', body).expect(409);

    const reordered = await preferences(owner, 20, ['READING', 'LISTENING', 'GRAMMAR', 'VOCABULARY']);
    assert.equal((await plan(owner)).dailyGoalMinutes, 5);

    const changed = await preferences(owner, 30, reordered.preferredKinds);
    const updated = await plan(owner);
    assert.equal(updated.dailyGoalMinutes, 30);
    const wrongDay = localDate(Date.now() - dayMs);
    await api(owner, 'patch', '/learning/preferences', {
      ...body,
      dailyGoalMinutes: changed.dailyGoalMinutes,
      preferredKinds: changed.preferredKinds,
      expectedVersion: changed.version,
      todayDuration: { date: wrongDay, expectedPlanVersion: updated.version, minutes: 15 },
    }).expect(409);
    await api(owner, 'patch', '/learning/preferences', {
      ...body,
      dailyGoalMinutes: changed.dailyGoalMinutes,
      preferredKinds: changed.preferredKinds,
      expectedVersion: changed.version,
      todayDuration: { date: updated.date, expectedPlanVersion: updated.version, minutes: 15 },
    }).expect(200);
    const overridden = await plan(owner);
    assert.equal(overridden.dailyGoalMinutes, 15);
    await api(owner, 'patch', '/learning/preferences', {
      ...body,
      dailyGoalMinutes: changed.dailyGoalMinutes,
      preferredKinds: changed.preferredKinds,
      expectedVersion: changed.version,
      todayDuration: { date: overridden.date, expectedPlanVersion: overridden.version, minutes: 30 },
    }).expect(200);
    assert.equal((await plan(owner)).dailyGoalMinutes, 30);
    await preferences(owner, 45, changed.preferredKinds);
    assert.equal((await plan(owner)).dailyGoalMinutes, 45);
  });

  it('fits a five-minute lesson and never duplicates lessons to fill a 120-minute target', async () => {
    const owner = await account();
    await preferences(owner, 5);
    let today = await plan(owner);
    assert.equal(today.items.length, 1);
    assert.equal(today.estimatedMinutes, 5);
    await preferences(owner, 120);
    today = await plan(owner);
    const foundationLessons = await prisma.learningLesson.findMany({
      where: {
        published: true,
        AND: [
          { OR: [{ unit: null }, { unit: { cefrLevel: { in: ['A1', 'A2'] } } }] },
          { OR: [{ grammarTopicId: null }, { grammarTopic: { cefrLevel: { in: ['A1', 'A2'] } } }] },
        ],
      },
      select: { id: true, estimatedMinutes: true },
    });
    const foundationById = new Map(foundationLessons.map(lesson => [lesson.id, lesson]));
    const selectedIds = today.items.map(item => item.lessonId);
    assert.equal(today.totalCount, today.items.length);
    assert.equal(new Set(selectedIds).size, selectedIds.length);
    assert.ok(selectedIds.length > 0 && selectedIds.length <= foundationLessons.length);
    assert.ok(selectedIds.every(id => foundationById.has(id)));
    assert.equal(
      today.estimatedMinutes,
      today.items.reduce((sum, item) => sum + item.estimatedMinutes, 0),
    );
    assert.ok(today.estimatedMinutes <= 120);
    const selectedIdSet = new Set(selectedIds);
    const unpickedFoundation = foundationLessons.filter(lesson => !selectedIdSet.has(lesson.id));
    assert.ok(unpickedFoundation.every(lesson => today.estimatedMinutes + lesson.estimatedMinutes > 120));
    const me = (await api(owner, 'get', '/auth/me').expect(200)).body.data;
    assert.equal(me.profile.dailyGoalMinutes, 120);
  });

  it('retains completed and active items when changing preferences without inventing studied minutes', async () => {
    const owner = await account();
    await preferences(owner, 20);
    const initial = await plan(owner);
    const firstLesson = await prisma.learningLesson.findUniqueOrThrow({ where: { id: initial.items[0].lessonId } });
    const done = await finish(owner, firstLesson, 0);
    const activeLesson = await prisma.learningLesson.findUniqueOrThrow({ where: { id: initial.items[1].lessonId } });
    const active = await start(owner, activeLesson);
    const frozen = await plan(owner);
    assert.equal(frozen.version, initial.version);
    assert.deepEqual(frozen.items.map(row => row.id), initial.items.map(row => row.id));
    assert.equal(frozen.completedCount, 1);
    const completedItemId = frozen.items.find(row => row.lessonId === firstLesson.id).id;
    await preferences(owner, 5, ['READING']);
    const updated = await plan(owner);
    assert.equal(updated.dailyGoalMinutes, 5);
    assert.ok(updated.items.some(row => row.id === completedItemId && row.completed && row.completedAttemptId === done.id));
    assert.ok(updated.items.every(row => row.activeAttemptId === null && row.reasonCode !== 'RESUME'));
    assert.equal(updated.continueAttemptId, null);
    assert.ok(active.id);
    await api(owner, 'delete', `/learning/attempts/${active.id}`).expect(200);
    const stats = await progress(owner);
    assert.equal(stats.today.completedLessonCount, 1);
    assert.equal(stats.today.activeSeconds, 0);
    assert.equal(stats.today.goalMet, false);
    await api(owner, 'patch', '/auth/me', { dailyGoalMinutes: 20 }).expect(200);
    assert.equal((await plan(owner)).dailyGoalMinutes, 20);
    assert.equal((await api(owner, 'get', '/learning/preferences').expect(200)).body.data.dailyGoalMinutes, 20);
  });

  it('recommends an A1 roleplay, keeps self-selected speaking out of the plan and removes legacy insertions', async () => {
    const owner = await account();
    await preferences(owner, 5, ['SPEAKING']);
    const firstTopic = await prisma.speakingPrompt.findFirst({
      where: { mode: 'TOPIC', published: true }, orderBy: { sortOrder: 'asc' },
    });
    const firstOrder = firstTopic?.sortOrder ?? 0;
    const topics = [
      {
        id: randomUUID(), code: `roleplay-daily-${randomUUID()}`, title: 'Scheduled roleplay',
        text: 'Meet a new friend', mode: 'TOPIC', sortOrder: firstOrder - 1,
        preparation: { roleplay: { cefrLevel: 'A1' } },
      },
      {
        id: randomUUID(), code: `daily-${randomUUID()}`, title: 'Self-selected topic',
        text: 'Talk about your day', mode: 'TOPIC', sortOrder: firstOrder - 2,
      },
    ];
    const [scheduled, selfSelected] = topics;
    const home = async () => (await api(owner, 'get', '/learning/home').expect(200)).body.data;
    const converse = topic => prisma.voiceConversation.create({ data: {
      userId: owner.userId, clientRequestId: randomUUID(), topicId: topic.id,
      topicSnapshot: { title: topic.title }, status: 'ENDED', endedAt: new Date(),
      turns: { create: { providerItemId: randomUUID(), sequence: 0, role: 'user', transcript: 'I practiced today.' } },
    } });

    await prisma.speakingPrompt.createMany({ data: topics });
    try {
      const old = await plan(owner);
      await prisma.learningDayPlan.update({
        where: { id: old.id },
        data: {
          policyVersion: 'adaptive-v3',
          items: [{
            id: randomUUID(), lessonId: selfSelected.id, kind: 'SPEAKING',
            title: selfSelected.title, estimatedMinutes: 5, reasonCode: 'NEW', reason: 'Chủ đề luyện nói',
          }],
        },
      });
      assert.equal((await home()).planStatus, 'stale');
      const initial = await plan(owner);
      const [scheduledItem] = initial.items;
      assert.deepEqual(initial.items.map(item => item.lessonId), [scheduled.id]);
      assert.equal(scheduledItem.conversationKind, 'ROLEPLAY');
      assert.equal(scheduledItem.cefrLevel, 'A1');
      assert.equal(scheduledItem.code, scheduled.code);

      await converse(selfSelected);
      const refreshed = await plan(owner);
      assert.equal(refreshed.version, initial.version);
      assert.deepEqual(refreshed.items, initial.items);
      assert.deepEqual((await home()).plan.items, initial.items);

      await prisma.learningDayPlan.update({
        where: { id: initial.id },
        data: { items: [
          ...initial.items,
          { id: randomUUID(), lessonId: selfSelected.id, kind: 'SPEAKING', title: selfSelected.title,
            estimatedMinutes: 5, reasonCode: 'COMPLETED_TODAY', reason: 'Đã hoàn thành hôm nay' },
        ] },
      });
      const staleHome = await home();
      assert.equal(staleHome.planStatus, 'stale');
      assert.equal(staleHome.plan, null);
      await converse(scheduled);

      const repaired = await plan(owner);
      assert.deepEqual(repaired.items.map(item => [item.id, item.completed]), [[scheduledItem.id, true]]);
      assert.equal(repaired.completedCount, 1);
      assert.equal((await home()).planStatus, 'ready');
      assert.equal(await prisma.voiceConversation.count({ where: { userId: owner.userId } }), 2);
    } finally {
      await prisma.speakingPrompt.deleteMany({ where: { id: { in: topics.map(topic => topic.id) } } });
    }
  });

  it('counts distinct completed lessons, retakes, and latest results accurately in progress', async () => {
    const owner = await account();
    const weak = await finish(owner, lessons.GRAMMAR, 3);
    const strong = await finish(owner, lessons.VOCABULARY, 4);
    const yesterday = new Date(Date.now() - dayMs);
    await prisma.learningAttempt.updateMany({ where: { id: { in: [weak.id, strong.id] } }, data: { submittedAt: yesterday } });
    const improved = await finish(owner, lessons.GRAMMAR, 5);
    const stats = await progress(owner);
    assert.equal(stats.totals.completedLessonCount, 2);
    assert.equal(stats.totals.completedAttemptCount, 3);
    assert.equal(stats.latestResults.find(row => row.kind === 'GRAMMAR').correctCount, 5);
    assert.equal((await api(owner, 'get', `/learning/attempts/${weak.id}`).expect(200)).body.data.result.correctCount, 3);
    assert.notEqual(improved.id, weak.id);
  });

  it('uses latest results at the 80% cutoff, places a new lesson before review and counts retakes separately', async () => {
    const owner = await account();
    const weak = await finish(owner, lessons.GRAMMAR, 3);
    const strong = await finish(owner, lessons.VOCABULARY, 4);
    const yesterday = new Date(Date.now() - dayMs);
    await prisma.learningAttempt.updateMany({ where: { id: { in: [weak.id, strong.id] } }, data: { submittedAt: yesterday } });
    await preferences(owner, 20, ['READING', 'GRAMMAR', 'VOCABULARY', 'LISTENING']);
    const selected = await plan(owner);
    // The legacy five-question pronouns exercise and its linked quiz share a plan slot.
    const linkedQuiz = lessons.GRAMMAR.code === 'grammar-pronouns-to-be'
      ? await prisma.learningLesson.findFirst({ where: { code: 'qz-grammar-pronouns', published: true } })
      : null;
    const grammarPlanId = linkedQuiz?.id ?? lessons.GRAMMAR.id;
    const newIndex = selected.items.findIndex(row => row.reasonCode === 'NEW');
    const reviewIndex = selected.items.findIndex(row => row.lessonId === grammarPlanId && row.reasonCode === 'REVIEW');
    assert.ok(newIndex >= 0 && reviewIndex > newIndex);
    assert.ok(!selected.items.some(row => row.lessonId === lessons.VOCABULARY.id && row.reasonCode === 'REVIEW'));
    const improved = await finish(owner, lessons.GRAMMAR, 5);
    const stats = await progress(owner);
    assert.equal(stats.totals.completedLessonCount, 2);
    assert.equal(stats.totals.completedAttemptCount, 3);
    assert.equal(stats.latestResults.find(row => row.kind === 'GRAMMAR').correctCount, 5);
    assert.equal((await api(owner, 'get', `/learning/attempts/${weak.id}`).expect(200)).body.data.result.correctCount, 3);
    assert.notEqual(improved.id, weak.id);
    // Replanning retains an already completed item's original snapshot/reason.
    await preferences(owner, 120);
    const replanned = await plan(owner);
    const grammarItems = replanned.items.filter(row => row.lessonId === grammarPlanId);
    assert.equal(grammarItems.length, 1);
    assert.equal(grammarItems[0].completed, true);
    assert.equal(grammarItems[0].id, selected.items[reviewIndex].id);
    assert.equal(grammarItems[0].completedAttemptId, improved.id);
  });

  it('unions device overlap, ACKs exact out-of-order receipts, and keeps activity writes separate from answer versions', async () => {
    const window = safeDayWindow(610000);
    const owner = await account(); await preferences(owner, 5); await plan(owner);
    if (window.isYesterday) {
      await prisma.learningDayPlan.create({
        data: { userId: owner.userId, date: window.date, preferencesVersion: 0, dailyGoalMinutes: 5, items: [] },
      });
    }
    const measuredDay = data => data.days.find(day => day.date === window.date);
    const attempt = await start(owner, lessons.READING);
    const anchorAt = new Date(window.endMs - 60000);
    const one = await anchored(owner, attempt, anchorAt), two = await anchored(owner, attempt, anchorAt);
    const payload = [{ seq: 2, startOffsetMs: 20000, endOffsetMs: 30000 }, { seq: 0, startOffsetMs: 0, endOffsetMs: 10000 }];
    const original = (await send(owner, one, payload).expect(200)).body.data;
    assert.deepEqual(original.acks.map(row => row.seq), [2, 0]);
    await send(owner, two, [{ seq: 0, startOffsetMs: 5000, endOffsetMs: 20000 }]).expect(200);
    const replay = (await send(owner, one, payload).expect(200)).body.data;
    assert.deepEqual(replay.acks, original.acks);
    await send(owner, one, [{ seq: 0, startOffsetMs: 0, endOffsetMs: 9999 }]).expect(409);
    assert.equal(await prisma.learningActivitySegment.count({ where: { sessionId: { in: [one, two] } } }), 3);
    assert.equal((await api(owner, 'get', `/learning/attempts/${attempt.id}`).expect(200)).body.data.version, attempt.version);
    let stats = await progress(owner);
    assert.equal(measuredDay(stats).activeSeconds, 30);
    assert.equal(measuredDay(stats).goalMet, false);
    const three = await anchored(owner, attempt, new Date(window.endMs - 600000));
    await send(owner, three, Array.from({ length: 21 }, (_, seq) => ({ seq, startOffsetMs: seq * 15000, endOffsetMs: (seq + 1) * 15000 }))).expect(200);
    stats = await progress(owner);
    assert.equal(measuredDay(stats).activeSeconds, 345);
    assert.equal(measuredDay(stats).goalMet, true);
    const home = (await api(owner, 'get', '/learning/home').expect(200)).body.data;
    assert.deepEqual(home.days, stats.days);
    assert.equal(home.totals.activeSeconds, stats.totals.activeSeconds);
    const summary = (await api(owner, 'get', '/learning/summary').expect(200)).body.data;
    assert.equal(summary.activeSeconds, stats.totals.activeSeconds);
    assert.equal(summary.completedAttemptCount, stats.totals.completedAttemptCount);
    // Cancelling an unfinished attempt removes all of its recorded activity time as well.
    const cancelledAttempt = await start(owner, lessons.GRAMMAR);
    const cancelledSession = await anchored(owner, cancelledAttempt, new Date(window.endMs - 30000));
    await send(owner, cancelledSession, [{ seq: 0, startOffsetMs: 0, endOffsetMs: 10000 }]).expect(200);
    assert.equal(measuredDay(await progress(owner)).activeSeconds, 355);
    await api(owner, 'delete', `/learning/attempts/${cancelledAttempt.id}`).expect(200);
    assert.equal(measuredDay(await progress(owner)).activeSeconds, 345);
  });

  it('splits uploaded offline intervals at Vietnam midnight and preserves old data as unmeasured', async () => {
    const owner = await account(), attempt = await start(owner, lessons.LISTENING);
    const today = (await progress(owner)).today.date;
    const boundary = new Date(new Date(`${today}T00:00:00+07:00`).getTime() - dayMs);
    const sessionId = await anchored(owner, attempt, new Date(boundary.getTime() - 10000));
    await send(owner, sessionId, [{ seq: 0, startOffsetMs: 0, endOffsetMs: 15000 }]).expect(200);
    const stats = await progress(owner);
    assert.equal(stats.days.find(day => day.date === localDate(boundary.getTime() - 1)).activeSeconds, 10);
    assert.equal(stats.days.find(day => day.date === localDate(boundary)).activeSeconds, 5);
    assert.equal(stats.today.activeSeconds, 0);
    assert.equal(stats.totals.activeSeconds, 15);
    const home = (await api(owner, 'get', '/learning/home').expect(200)).body.data;
    assert.deepEqual(home.days, stats.days);
    assert.equal(home.totals.activeSeconds, 15);
    const before = stats.days.find(day => day.date < localDate(boundary.getTime() - 10000));
    assert.ok(before && !before.timeMeasured);
    const saved = await prisma.learningActivitySegment.findUnique({ where: { sessionId_seq: { sessionId, seq: 0 } } });
    assert.equal(saved.startAt.toISOString(), new Date(boundary.getTime() - 10000).toISOString());
    // A new request reloads canonical database state, independent of a client/controller instance.
    assert.deepEqual((await progress(owner)).days, stats.days);
  });

  it('accepts valid late intervals before submission, clips later intervals, and never opens a new completed timer', async () => {
    const window = safeDayWindow(70000);
    const owner = await account(), attempt = await start(owner, lessons.READING);
    const anchor = new Date(window.endMs - 60000), sessionId = await anchored(owner, attempt, anchor);
    const done = await finish(owner, lessons.READING, 5, attempt);
    // Set an exact earlier submission boundary on our own test row.
    const submittedAt = new Date(anchor.getTime() + 20000);
    await prisma.learningAttempt.update({ where: { id: done.id }, data: { submittedAt } });
    const response = (await send(owner, sessionId, [
      { seq: 0, startOffsetMs: 10000, endOffsetMs: 25000 },
      { seq: 1, startOffsetMs: 25000, endOffsetMs: 30000 },
    ]).expect(200)).body.data;
    assert.equal(response.acks[0].endAt, submittedAt.toISOString());
    assert.equal(response.acks[1].startAt, null);
    assert.equal(response.acks[1].endAt, null);
    await api(owner, 'post', `/learning/attempts/${done.id}/activity-sessions`, { clientRunId: randomUUID() }).expect(400);
    const measured = (await progress(owner)).days.find(day => day.date === window.date);
    assert.equal(measured.activeSeconds, 10);
  });

  it('enforces timer ownership, input limits, canonical future clipping, expiry and preference conflicts', async () => {
    const owner = await account(), other = await account(), attempt = await start(owner, lessons.READING);
    const run = randomUUID();
    const session = await open(owner, attempt.id, run);
    assert.equal((await open(owner, attempt.id, run)).sessionId, session.sessionId);
    await api(other, 'post', `/learning/attempts/${attempt.id}/activity-sessions`, { clientRunId: randomUUID() }).expect(404);
    await send(other, session.sessionId, [{ seq: 0, startOffsetMs: 0, endOffsetMs: 1000 }]).expect(404);
    await send(owner, session.sessionId, [{ seq: 0, startOffsetMs: -1, endOffsetMs: 1000 }]).expect(400);
    await send(owner, session.sessionId, [{ seq: 0, startOffsetMs: 0, endOffsetMs: 15001 }]).expect(400);
    const future = [{ seq: 0, startOffsetMs: 30000, endOffsetMs: 31000 }];
    const first = (await send(owner, session.sessionId, future).expect(200)).body.data.acks;
    assert.equal(first[0].startAt, null);
    assert.deepEqual((await send(owner, session.sessionId, future).expect(200)).body.data.acks, first);
    await prisma.learningActivitySession.update({ where: { id: session.sessionId }, data: { anchorAt: new Date(Date.now() - 8 * dayMs) } });
    assert.deepEqual((await send(owner, session.sessionId, future).expect(200)).body.data.acks, first);
    await send(owner, session.sessionId, [{ seq: 1, startOffsetMs: 0, endOffsetMs: 1000 }]).expect(410);
    const pref = (await api(owner, 'get', '/learning/preferences').expect(200)).body.data;
    await preferences(owner, 20);
    await api(owner, 'patch', '/learning/preferences', { dailyGoalMinutes: 5, preferredKinds: kinds, expectedVersion: pref.version }).expect(409);
    await api(owner, 'patch', '/learning/preferences', { dailyGoalMinutes: 5, preferredKinds: kinds, expectedVersion: pref.version, userId: other.userId }).expect(400);
    assert.equal((await progress(other)).totals.activeSeconds, 0);
  });

  it('tracks A1 roadmap units and practice score stats across weeks', async () => {
    const owner = await account();
    const initial = await progress(owner);
    const totalUnits = await prisma.learningUnit.count();
    const a1Unit1Lessons = await prisma.learningLesson.findMany({
      where: { published: true, unit: { code: 'a1-unit-1' } },
      orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
    });
    const a2Unit1Count = await prisma.learningLesson.count({
      where: { published: true, unit: { code: 'a2-unit-1' } },
    });
    assert.equal(initial.units.length, totalUnits);
    assert.equal(initial.units.find(unit => unit.cefrLevel === 'A2').totalLessons, a2Unit1Count);
    assert.equal(initial.units[0].status, 'IN_PROGRESS');
    assert.equal(initial.units[0].totalLessons, a1Unit1Lessons.length);
    assert.equal(initial.scoreStats.averageScore, null);

    // Complete previous week attempt at 60% and remaining unit-1 attempts this week at 100%
    const firstLesson = a1Unit1Lessons[0];
    const firstCorrect = Math.round(firstLesson.content.questions.length * 0.6);
    const firstPct = Math.round((firstCorrect / firstLesson.content.questions.length) * 100);
    const firstDone = await finish(owner, firstLesson, firstCorrect);
    await prisma.learningAttempt.update({
      where: { id: firstDone.id },
      data: { submittedAt: new Date(Date.now() - 8 * dayMs) },
    });
    for (const lesson of a1Unit1Lessons.slice(1)) {
      await finish(owner, lesson, lesson.content.questions.length);
    }

    const updated = await progress(owner);
    assert.equal(updated.units[0].status, 'COMPLETED');
    assert.equal(updated.units[0].completedLessonCount, a1Unit1Lessons.length);
    assert.equal(updated.units[1].status, 'IN_PROGRESS');
    const expectedAvg = Math.round((firstPct + 100 * (a1Unit1Lessons.length - 1)) / a1Unit1Lessons.length);
    assert.equal(updated.scoreStats.averageScore, expectedAvg);
    assert.equal(updated.scoreStats.previousWeekAverage, firstPct);
    assert.equal(updated.scoreStats.currentWeekAverage, 100);
    assert.equal(updated.scoreStats.deltaPercent, 100 - firstPct);
  });

  it('filters daily plan suggestions by skill-specific CEFR ceiling from placement', async () => {
    const owner = await account();
    await prisma.placementSession.create({
      data: {
        userId: owner.userId,
        status: 'COMPLETED',
        completedAt: new Date(),
        estimatedCefr: 'B1',
        correctCount: 7,
        skillResults: {
          reading: { estimatedCefr: 'B1', correctCount: 4, totalItems: 5, status: 'PROVISIONAL' },
          listening: { estimatedCefr: 'A2', correctCount: 3, totalItems: 5, status: 'PROVISIONAL' },
        },
      },
    });
    await preferences(owner, 120);
    const generated = await plan(owner);
    const readingLessons = await prisma.learningLesson.findMany({
      where: { code: { in: ['reading-b1-hybrid-workday', 'reading-b2-urban-pocket-parks', 'reading-c1-deep-reading-attention'] } },
      select: { id: true, code: true },
    });
    const idByCode = Object.fromEntries(readingLessons.map(row => [row.code, row.id]));
    const plannedIds = new Set(generated.items.map(item => item.lessonId));
    assert.ok(plannedIds.has(idByCode['reading-b1-hybrid-workday']));
    assert.ok(!plannedIds.has(idByCode['reading-b2-urban-pocket-parks']));
    assert.ok(!plannedIds.has(idByCode['reading-c1-deep-reading-attention']));
  });
  it('credits the linked pronouns quiz to an existing legacy grammar plan on Home refresh', async () => {
    const owner = await account();
    const legacy = await prisma.learningLesson.findUniqueOrThrow({
      where: { code: 'grammar-pronouns-to-be' },
    });
    let quiz = await prisma.learningLesson.findUnique({
      where: { code: 'qz-grammar-pronouns' },
    });
    const createdQuiz = !quiz;
    if (!quiz) {
      quiz = await prisma.learningLesson.create({ data: {
        code: 'qz-grammar-pronouns',
        kind: 'GRAMMAR',
        title: 'Pronouns quiz (test fixture)',
        description: legacy.description,
        estimatedMinutes: 5,
        sortOrder: legacy.sortOrder + 1,
        published: true,
        unitId: legacy.unitId,
        content: { ...legacy.content, questions: legacy.content.questions.slice(0, 3) },
      } });
    }
    try {
      await preferences(owner, 45, ['GRAMMAR', 'VOCABULARY']);
      const generated = await plan(owner);
      assert.ok(generated.items.some(item => item.lessonId === quiz.id));
      assert.ok(!generated.items.some(item => item.lessonId === legacy.id));

      // Recreate the existing production plan from before the canonical quiz
      // was preferred. Only a row belonging to our disposable learner changes.
      const persisted = await prisma.learningDayPlan.findUniqueOrThrow({
        where: { userId_date: { userId: owner.userId, date: generated.date } },
      });
      const originalSlot = persisted.items.find(item => item.lessonId === quiz.id);
      const oldSlot = { ...originalSlot, lessonId: legacy.id, title: legacy.title,
        estimatedMinutes: legacy.estimatedMinutes };
      await prisma.learningDayPlan.update({
        where: { id: persisted.id },
        data: { items: persisted.items.map(item => item.id === originalSlot.id ? oldSlot : item) },
      });

      const before = (await api(owner, 'get', '/learning/home').expect(200)).body.data;
      assert.equal(before.plan.items.find(item => item.id === oldSlot.id).completed, false);
      const submit = await finish(owner, quiz, 2);
      assert.equal(submit.status, 'COMPLETED');

      // The read-only Home endpoint must recognise the alias immediately, even
      // before the stored plan is rebuilt or the learner pulls to refresh.
      for (let i = 0; i < 2; i++) {
        const home = (await api(owner, 'get', '/learning/home').expect(200)).body.data;
        const card = home.plan.items.find(item => item.id === oldSlot.id);
        assert.equal(card.completed, true);
        assert.equal(card.completedAttemptId, submit.id);
        assert.ok(home.plan.completedCount >= 1);
        assert.notEqual(home.plan.continueLessonId, legacy.id);
        assert.notEqual(home.plan.continueLessonId, quiz.id);
      }

      // Regeneration keeps one logical grammar slot and its submitted attempt.
      const updated = await plan(owner);
      const aliases = updated.items.filter(item => [legacy.id, quiz.id].includes(item.lessonId));
      assert.equal(aliases.length, 1);
      assert.equal(aliases[0].id, oldSlot.id);
      assert.equal(aliases[0].completed, true);
      assert.equal(aliases[0].completedAttemptId, submit.id);
    } finally {
      if (createdQuiz) {
        await prisma.user.deleteMany({ where: { id: owner.userId } });
        await prisma.learningLesson.delete({ where: { id: quiz.id } });
      }
    }
  });

});
