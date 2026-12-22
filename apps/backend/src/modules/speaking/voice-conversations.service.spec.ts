import { EventEmitter } from 'events';
import { createHash } from 'crypto';
import { HttpException } from '@nestjs/common';
import { VoiceConversationsService } from './voice-conversations.service';
import { splitConversationAudio } from './conversation-assessment';

describe('Voice conversations account boundaries and replay', () => {
  let service: VoiceConversationsService;
  let prisma: any;
  let ml: any;
  const row = { id: 'session-a', userId: 'user-a', topicId: 'topic-a', status: 'CREATED',
    activeUserId: 'user-a', topicSnapshot: { text: 'My family' }, turns: [] };

  beforeEach(() => {
    prisma = {
      voiceConversation: {
        findFirst: jest.fn().mockResolvedValue(row),
        findUnique: jest.fn().mockResolvedValue(null),
        count: jest.fn().mockResolvedValue(0),
        create: jest.fn().mockResolvedValue(row),
        updateMany: jest.fn().mockResolvedValue({ count: 1 }),
        findMany: jest.fn().mockResolvedValue([]),
      },
      speakingPrompt: { findFirst: jest.fn().mockResolvedValue({ id: 'topic-a', text: 'My family', title: 'My family', hints: [], contentVersion: 1 }) },
      $queryRaw: jest.fn(),
    };
    prisma.$transaction = jest.fn((callback: any) => callback(prisma));
    prisma.voiceConversationTurn = { findFirst: jest.fn().mockResolvedValue({ id: 'turn', transcript: 'Hello', translationVi: null }), update: jest.fn() };
    ml = { translateConversation: jest.fn().mockResolvedValue('Xin chào') };
    service = new VoiceConversationsService(prisma, {
      readiness: () => ({ enabled: true }), read: () => ({ model: 'gpt-4o', voice: 'test' }),
    } as any, {} as any, ml);
  });

  it('translates only assistant turns owned by the current account', async () => {
    expect(await service.translate('user-a', 'session-a', 'item')).toEqual({ translationVi: 'Xin chào' });
    expect(prisma.voiceConversationTurn.findFirst).toHaveBeenCalledWith({ where: { conversationId: 'session-a', providerItemId: 'item', role: 'ASSISTANT' } });
    expect(prisma.voiceConversationTurn.update).toHaveBeenCalledWith({ where: { id: 'turn' }, data: { translationVi: 'Xin chào' } });
    prisma.voiceConversation.findFirst.mockResolvedValue(null);
    await expect(service.translate('user-b', 'session-a', 'item')).rejects.toBeInstanceOf(HttpException);
    expect(ml.translateConversation).toHaveBeenCalledTimes(1);
  });

  it('reuses a saved translation and retries after a provider failure', async () => {
    prisma.voiceConversationTurn.findFirst.mockResolvedValueOnce({ id: 'turn', translationVi: 'Đã lưu' });
    expect(await service.translate('user-a', 'session-a', 'item')).toEqual({ translationVi: 'Đã lưu' });
    expect(ml.translateConversation).not.toHaveBeenCalled();
    ml.translateConversation.mockRejectedValueOnce(new Error('timeout'));
    await expect(service.translate('user-a', 'session-a', 'item')).rejects.toBeInstanceOf(HttpException);
    expect(await service.translate('user-a', 'session-a', 'item')).toEqual({ translationVi: 'Xin chào' });
  });

  it('restricts detail to the authenticated account and hides active ownership lock', async () => {
    const detail = await service.detail('user-a', 'session-a');
    expect(prisma.voiceConversation.findFirst).toHaveBeenCalledWith(expect.objectContaining({ where: { id: 'session-a', userId: 'user-a', historyStatus: { not: 'DISCARDED' } } }));
    expect(detail).not.toHaveProperty('activeUserId');
  });

  it('rejects another account before finishing anything', async () => {
    prisma.voiceConversation.findFirst.mockResolvedValue(null);
    await expect(service.finish('user-b', 'session-a')).rejects.toBeInstanceOf(HttpException);
    expect(prisma.voiceConversation.updateMany).not.toHaveBeenCalled();
  });

  it('persists queued final transcripts and normal completion before closing the sockets', async () => {
    const events: string[] = [];
    const provider = Object.assign(new EventEmitter(), {
      readyState: 1, send: jest.fn<void, [string]>(), close: jest.fn(() => events.push('provider-closed')),
    });
    const client = Object.assign(new EventEmitter(), {
      readyState: 1, send: jest.fn(), close: jest.fn(() => events.push('client-closed')),
    });
    const socket = jest.spyOn(require('ws'), 'WebSocket').mockImplementation(() => provider);
    Object.assign(socket, { OPEN: 1 });
    const cfg = { readiness: () => ({ enabled: true }),
      read: () => ({ endpoint: 'https://fixture.services.ai.azure.com', apiVersion: 'test' }) };
    service = new VoiceConversationsService(prisma, cfg as any, {} as any, ml);
    let current: any = { ...row, status: 'ACTIVE', turns: [], topicSnapshot: {
      ...row.topicSnapshot, voice: 'en-US-AvaMultilingualNeural', speechRate: '0.85', silenceDurationMs: 1200,
    } };
    prisma.voiceConversation.findUniqueOrThrow = jest.fn().mockResolvedValue(current);
    prisma.voiceConversation.findFirst.mockImplementation(async () => current);
    prisma.voiceConversation.updateMany.mockImplementation(async ({ data }: any) => {
      current = { ...current, ...data };
      if (data.status === 'ENDED') events.push('ended');
      return { count: 1 };
    });
    let releaseWrite!: () => void;
    prisma.voiceConversationTurn.upsert = jest.fn(async ({ create }: any) => {
      await new Promise<void>(resolve => { releaseWrite = resolve; });
      current.turns.push(create);
      events.push('transcript');
    });
    service['tickets'].set('fixture', { id: row.id, expires: Date.now() + 1000 });

    try {
      await service['connect'](client as any, JSON.stringify({ ticket: 'fixture', sdp: 'fixture' }));
      provider.emit('open');
      expect(JSON.parse(provider.send.mock.calls[0][0])).toMatchObject({
        type: 'rtc.call.sdp.create',
        session: {
          voice: { type: 'azure-standard', name: 'en-US-AvaMultilingualNeural', rate: '0.85' },
          turn_detection: { type: 'server_vad', silence_duration_ms: 1200 },
        },
      });
      const update = (requestId: string, turnPause: string) =>
        client.emit('message', JSON.stringify({ type: 'settings.update', requestId, turnPause, speechRate: 'slow' }));
      const confirmed = '00000000-0000-4000-8000-000000000001';
      const rejected = '00000000-0000-4000-8000-000000000002';
      const invalid = '00000000-0000-4000-8000-000000000003';
      client.emit('message', JSON.stringify({ type: 'ready' }));
      update(confirmed, 'normal');
      expect(JSON.parse(provider.send.mock.calls[2][0])).toEqual({
        type: 'session.update', event_id: 'settings:' + confirmed,
        session: {
          voice: { type: 'azure-standard', name: 'en-US-AvaMultilingualNeural', rate: '0.85' },
          turn_detection: { type: 'server_vad', threshold: 0.5, prefix_padding_ms: 300, silence_duration_ms: 700 },
        },
      });
      expect(client.send).not.toHaveBeenCalled();
      provider.emit('message', JSON.stringify({ type: 'session.updated', session: {
        voice: { rate: '0.85' },
        turn_detection: { type: 'server_vad', silence_duration_ms: 700 },
      } }));
      await new Promise(resolve => setImmediate(resolve));
      expect(client.send).toHaveBeenLastCalledWith(JSON.stringify({ type: 'settings.updated', requestId: confirmed }));
      update(rejected, 'long');
      provider.emit('message', JSON.stringify({ type: 'error', error: { event_id: 'settings:' + rejected } }));
      await new Promise(resolve => setImmediate(resolve));
      expect(client.send).toHaveBeenLastCalledWith(JSON.stringify({ type: 'settings.rejected', requestId: rejected }));
      update(invalid, 'arbitrary');
      expect(provider.send).toHaveBeenCalledTimes(4);
      expect(client.send).toHaveBeenLastCalledWith(JSON.stringify({ type: 'settings.rejected', requestId: invalid }));
      expect(events).toEqual([]);
      provider.emit('message', Buffer.from(JSON.stringify({
        type: 'conversation.item.input_audio_transcription.completed', item_id: 'last', transcript: 'Final reply',
      })));
      const finished = service.finish('user-a', 'session-a');
      await new Promise(resolve => setImmediate(resolve));
      expect(events).toEqual([]);
      releaseWrite();
      expect((await finished).endReason).toBe('user_finished');
      expect(current.turns).toHaveLength(1);
      expect(events).toEqual(['transcript', 'ended', 'provider-closed', 'client-closed']);
    } finally {
      socket.mockRestore();
    }
  });

  it('creates a snapshot with a single-use connection ticket', async () => {
    const result = await service.create('user-a', 'topic-a', 'request-a');
    expect(result.connectTicket).toHaveLength(43);
    expect(prisma.voiceConversation.create).toHaveBeenCalledWith(expect.objectContaining({
      data: expect.objectContaining({ userId: 'user-a', activeUserId: 'user-a',
        topicSnapshot: expect.objectContaining({
          text: 'My family', maxDurationSeconds: 180, voice: 'test', speechRate: '1.0', silenceDurationMs: 700,
        }) }),
    }));
    expect(JSON.stringify(result)).not.toContain('api-key');
  });

  it('stores the selected Azure voice, rate and turn pause for a new call', async () => {
    await service.create('user-a', 'topic-a', 'request-a', true, {
      voice: 'brian', speechRate: 'fast', turnPause: 'long',
    });
    expect(prisma.voiceConversation.create).toHaveBeenCalledWith({
      data: expect.objectContaining({
        historyStatus: 'PENDING',
        topicSnapshot: expect.objectContaining({
          voice: 'en-US-BrianMultilingualNeural', speechRate: '1.15', silenceDurationMs: 1200,
        }),
      }),
    });
  });

  it('replays a create without creating a second row', async () => {
    prisma.voiceConversation.findUnique.mockResolvedValue(row);
    await service.create('user-a', 'topic-a', 'request-a');
    expect(prisma.voiceConversation.create).not.toHaveBeenCalled();
  });

  it('rejects a reused request id with a different topic', async () => {
    prisma.voiceConversation.findUnique.mockResolvedValue(row);
    await expect(service.create('user-a', 'other-topic', 'request-a')).rejects.toBeInstanceOf(HttpException);
  });

  it('never reconnects a completed session on replay', async () => {
    prisma.voiceConversation.findUnique.mockResolvedValue({ ...row, status: 'ENDED' });
    prisma.voiceConversation.findFirst.mockResolvedValue({ ...row, status: 'ENDED' });
    expect((await service.create('user-a', 'topic-a', 'request-a')).connectTicket).toBeNull();
  });

  it('enforces the daily quota before creating a provider session', async () => {
    prisma.voiceConversation.count.mockResolvedValue(10);
    await expect(service.create('user-a', 'topic-a', 'request-a')).rejects.toBeInstanceOf(HttpException);
    expect(prisma.voiceConversation.create).not.toHaveBeenCalled();
  });

  it('rejects an untrusted cursor before querying history', async () => {
    prisma.voiceConversation.findFirst.mockResolvedValue(null);
    await expect(service.history('user-b', 'session-a')).rejects.toBeInstanceOf(HttpException);
    expect(prisma.voiceConversation.findMany).not.toHaveBeenCalled();
  });

  it('rejects scoring during an active call and another account before any provider call', async () => {
    await expect(service.assess('user-a', 'session-a')).rejects.toBeInstanceOf(HttpException);
    prisma.voiceConversation.findFirst.mockResolvedValue(null);
    await expect(service.assess('user-b', 'session-a')).rejects.toBeInstanceOf(HttpException);
    expect(prisma.voiceConversation.updateMany).not.toHaveBeenCalled();
  });

  it('keeps saved results and refuses a different microphone recording', async () => {
    const saved = { ...row, status: 'ENDED', assessmentStatus: 'READY', assessmentAudioHash: 'saved', assessment: { content: {} } };
    prisma.voiceConversation.findFirst.mockResolvedValue(saved);
    expect((await service.assess('user-a', 'session-a')).assessment).toEqual(saved.assessment);
    await expect(service.assess('user-a', 'session-a', Buffer.from('different'))).rejects.toBeInstanceOf(HttpException);
    expect(prisma.voiceConversation.updateMany).not.toHaveBeenCalled();
  });

  it('claims an assessment atomically and uses only USER transcripts as evidence', async () => {
    const turns = [{ role: 'ASSISTANT', transcript: 'Question from AI' }, { role: 'USER', transcript: 'My answer' }];
    const ended = { ...row, status: 'ENDED', assessmentStatus: 'UNASSESSED', turns };
    let current = ended;
    prisma.voiceConversation.findFirst.mockImplementation(async () => current);
    prisma.voiceConversation.updateMany.mockImplementation(async ({ data }: any) => {
      current = { ...current, ...data };
      return { count: 1 };
    });
    ml.scoreConversationContent = jest.fn().mockResolvedValue({ status: 'succeeded', rubricVersion: 'conversation-content-v1',
      vocabulary: 90, grammar: 90, topic: 90, overall: 90, strengths: [],
      improvements: [{ quote: 'Question from AI', explanationVi: 'invalid', suggestion: 'invalid' }] });
    await service.assess('user-a', 'session-a');
    await new Promise(resolve => setImmediate(resolve));
    expect(prisma.voiceConversation.updateMany).toHaveBeenCalledWith(expect.objectContaining({
      where: { id: 'session-a', userId: 'user-a', historyStatus: { not: 'DISCARDED' }, assessmentStatus: 'UNASSESSED' },
    }));
    expect((current as any).assessment.content.status).toBe('unavailable');
    await service.assess('user-a', 'session-a');
    expect(ml.scoreConversationContent).toHaveBeenCalledTimes(1);
  });

  it('keeps a segmented result partial when content retry succeeds but one reply has no score', async () => {
    const pronunciation = { accuracy: 90, fluency: 85, prosody: 80, durationSeconds: 2, words: [] };
    const turns = [
      { providerItemId: 'a', role: 'USER', transcript: 'First reply.' },
      { providerItemId: 'b', role: 'USER', transcript: 'Second reply.' },
    ];
    let current: any = { ...row, status: 'ENDED', assessmentStatus: 'PARTIAL', turns,
      assessment: { schemaVersion: 2, pronunciation, turns: [
        { itemId: 'a', pronunciation }, { itemId: 'b', pronunciation: null },
      ], content: { status: 'unavailable' } } };
    prisma.voiceConversation.findFirst.mockImplementation(async () => current);
    prisma.voiceConversation.updateMany.mockImplementation(async ({ data }: any) => {
      current = { ...current, ...data };
      return { count: 1 };
    });
    ml.scoreConversationContent = jest.fn().mockResolvedValue({
      status: 'succeeded', rubricVersion: 'conversation-content-v1', assessmentScope: 'whole_conversation',
      vocabulary: 80, grammar: 80, topic: 80, overall: 80, strengths: [], improvements: [],
    });

    await service.retryContent('user-a', 'session-a');
    await new Promise(resolve => setImmediate(resolve));

    expect(current.assessmentStatus).toBe('PARTIAL');
    expect(current.assessment.content.status).toBe('succeeded');
    expect(current.assessment.turns[0].pronunciation).toEqual(pronunciation);
    expect(current.assessment.turns[1].pronunciation).toBeNull();
    current.assessmentStatus = 'READY';
    expect((await service.detail('user-a', 'session-a')).assessmentStatus).toBe('PARTIAL');
  });

  it('marks stale processing as unknown without calling the provider again', async () => {
    prisma.voiceConversation.findFirst.mockResolvedValue({ ...row, status: 'ENDED', assessmentStatus: 'PROCESSING',
      assessmentStartedAt: new Date(Date.now() - 950000), assessmentAudioHash: null });
    expect((await service.assess('user-a', 'session-a')).assessmentStatus).toBe('UNKNOWN');
  });

  it('retries only missing pronunciation from the same recording and preserves content', async () => {
    const pcm = Buffer.alloc(44 + 6400);
    pcm.write('fmt ', 12);
    pcm.writeUInt32LE(16, 16);
    pcm.write('data', 36);
    pcm.writeUInt32LE(6400, 40);
    pcm.fill(1, 44);
    const wav = splitConversationAudio(pcm, [{ itemId: 'whole', offsetMs: 0, durationMs: 200 }]).get('whole')!;
    const segments = [
      { itemId: 'a', offsetMs: 0, durationMs: 100 },
      { itemId: 'b', offsetMs: 100, durationMs: 100 },
    ];
    const hash = (value: string | Buffer) => createHash('sha256').update(value).digest('hex');
    const pronunciation = { accuracy: 90, fluency: 85, prosody: 80, durationSeconds: 0.1, words: [] };
    const content = { status: 'succeeded', rubricVersion: 'conversation-content-v1', overall: 80 };
    const turnContent = { status: 'succeeded', overall: 70 };
    const assessment = { schemaVersion: 2, pronunciationScope: 'per_turn', segmentHash: hash(JSON.stringify(segments)),
      content, turns: [{ itemId: 'a', pronunciation, content: turnContent }, { itemId: 'b', pronunciation: null }] };
    let current: any = { ...row, status: 'ENDED', assessment, assessmentStatus: 'PARTIAL',
      assessmentStartedAt: new Date(0), assessmentAudioHash: hash(wav), turns: [
        { providerItemId: 'a', role: 'USER', transcript: 'First reply.' },
        { providerItemId: 'b', role: 'USER', transcript: 'Second reply.' },
      ] };
    prisma.voiceConversation.findFirst.mockImplementation(async () => current);
    prisma.voiceConversation.updateMany.mockImplementation(async ({ data }: any) => {
      current = { ...current, ...data };
      return { count: 1 };
    });
    ml.scoreConversationContent = jest.fn();
    ml.scoreConversationAudio = jest.fn(async (audio: Buffer) => ({
      schemaVersion: 3, assessmentProfile: 'conversation-speaking-v1', mode: 'TOPIC', provider: 'azure',
      adapterVersion: 'test', audioHash: hash(audio), transcript: 'Reply',
      accuracy: 80, fluency: 80, prosody: 80, overall: 80, durationSeconds: 0.1,
      words: [{ word: 'Reply', accuracy: 80, errorType: 'None', offsetMs: null, durationMs: null }],
    }));

    const otherAudio = Buffer.from(wav);
    otherAudio[44] = 2;
    await expect(service.assess('user-a', 'session-a', otherAudio, segments, true)).rejects.toMatchObject({ status: 409 });
    await service.assess('user-a', 'session-a', wav, segments, true);
    await new Promise(resolve => setImmediate(resolve));
    expect(ml.scoreConversationAudio).toHaveBeenCalledTimes(1);
    expect(ml.scoreConversationAudio).toHaveBeenCalledWith(splitConversationAudio(wav, segments).get('b'));
    expect(ml.scoreConversationContent).not.toHaveBeenCalled();
    expect(current.assessmentStatus).toBe('READY');
    expect(current.assessment.content).toEqual(content);
    expect(current.assessment.turns[0]).toMatchObject({ pronunciation, content: turnContent });
    await service.assess('user-a', 'session-a', wav, segments, true);
    expect(ml.scoreConversationAudio).toHaveBeenCalledTimes(1);
  });

  it('summary excludes raw turns and chat loading checks ownership', async () => {
    prisma.voiceConversation.findFirst.mockResolvedValue({ ...row, turns: undefined, _count: { turns: 2 } });
    const result = await service.summary('user-a', 'session-a');
    expect(result.hasUserTurns).toBe(true);
    expect(prisma.voiceConversation.findFirst.mock.calls[0][0].include).not.toHaveProperty('turns');
    prisma.voiceConversationTurn.findMany = jest.fn().mockResolvedValue([{ transcript: 'Hello' }]);
    expect((await service.transcript('user-a', 'session-a')).items).toEqual([{ transcript: 'Hello' }]);
    prisma.voiceConversation.findFirst.mockResolvedValue(null);
    await expect(service.transcript('user-b', 'session-a')).rejects.toBeInstanceOf(HttpException);
    expect(prisma.voiceConversationTurn.findMany).toHaveBeenCalledTimes(1);
  });

  it('snapshots roleplay persona, streams live task updates, and merges task assessment', async () => {
    prisma.speakingPrompt.findFirst.mockResolvedValue({
      id: 'roleplay-uuid-1',
      code: 'roleplay-1',
      title: 'Gặp một người bạn mới',
      text: 'Meet a new friend at a birthday party.',
      hints: ['Ask a question'],
      contentVersion: 2,
      imageUrl: '/media/learning/v1/images/scene-greetings.jpg',
      preparation: null,
    });
    let createdSnapshot: any;
    prisma.voiceConversation.create.mockImplementation(async ({ data }: any) => {
      createdSnapshot = data.topicSnapshot;
      return { ...row, id: 'rp-session', topicId: 'roleplay-uuid-1', topicSnapshot: data.topicSnapshot };
    });
    prisma.voiceConversation.findFirst.mockImplementation(async () => ({
      ...row,
      id: 'rp-session',
      topicId: 'roleplay-uuid-1',
      topicSnapshot: createdSnapshot,
      turns: [],
    }));

    await service.create('user-a', 'roleplay-uuid-1', 'req-rp-1', true);
    expect(createdSnapshot).toMatchObject({
      conversationKind: 'ROLEPLAY',
      instructionsVersion: 'roleplay-persona-v1',
      voice: 'en-US-AvaMultilingualNeural',
      completedTaskIds: [],
    });
    expect(createdSnapshot.roleplay.tasks).toHaveLength(3);

    // Live WebSocket session pushes roleplay.tasks.updated on USER turn
    const provider = Object.assign(new EventEmitter(), {
      readyState: 1,
      send: jest.fn<void, [string]>(),
      close: jest.fn(),
    });
    const client = Object.assign(new EventEmitter(), {
      readyState: 1,
      send: jest.fn(),
      close: jest.fn(),
    });
    const socket = jest.spyOn(require('ws'), 'WebSocket').mockImplementation(() => provider);
    Object.assign(socket, { OPEN: 1 });
    ml.checkRoleplayTasks = jest.fn()
      .mockResolvedValueOnce({ status: 'succeeded', completedTaskIds: ['task-2'],
        taskResults: [{ id: 'task-2', completed: true, quote: 'San Francisco', feedbackVi: 'Đã kể quê hương.' }] })
      .mockResolvedValueOnce({ status: 'succeeded', completedTaskIds: ['task-1'],
        taskResults: [{ id: 'task-1', completed: true, quote: 'How do you know Amy?', feedbackVi: 'Bạn đã hỏi.' }] });
    const cfg = {
      readiness: () => ({ enabled: true }),
      read: () => ({ endpoint: 'https://fixture.services.ai.azure.com', apiVersion: 'test' }),
    };
    service = new VoiceConversationsService(prisma, cfg as any, {} as any, ml);
    let liveRow: any = {
      ...row,
      id: 'rp-session',
      status: 'ACTIVE',
      turns: [],
      topicSnapshot: createdSnapshot,
    };
    prisma.voiceConversation.findUniqueOrThrow = jest.fn().mockResolvedValue(liveRow);
    prisma.voiceConversation.updateMany.mockImplementation(async ({ data }: any) => {
      liveRow = { ...liveRow, ...data };
      return { count: 1 };
    });
    prisma.voiceConversationTurn.upsert = jest.fn().mockResolvedValue({});
    service['tickets'].set('rp-ticket', { id: 'rp-session', expires: Date.now() + 5000 });

    try {
      await service['connect'](client as any, JSON.stringify({ ticket: 'rp-ticket', sdp: 'sdp-offer' }));
      provider.emit('open');
      const openPayload = JSON.parse(provider.send.mock.calls[0][0]);
      expect(openPayload.session.instructions).toContain('Stay strictly in character at all times');

      provider.emit('message', Buffer.from(JSON.stringify({
        type: 'response.audio_transcript.done',
        item_id: 'a-1',
        transcript: "I'm Maya from San Francisco. How do you know Amy?",
      })));
      provider.emit('message', Buffer.from(JSON.stringify({
        type: 'conversation.item.input_audio_transcription.completed',
        item_id: 'u-0',
        transcript: 'Amy is my friend.',
      })));
      await new Promise((resolve) => setImmediate(resolve));
      await new Promise((resolve) => setImmediate(resolve));
      expect(liveRow.topicSnapshot.completedTaskIds).toEqual([]);

      provider.emit('message', Buffer.from(JSON.stringify({
        type: 'conversation.item.input_audio_transcription.completed',
        item_id: 'u-1',
        transcript: 'How do you know Amy?',
      })));
      await new Promise((resolve) => setImmediate(resolve));
      await new Promise((resolve) => setImmediate(resolve));

      expect(ml.checkRoleplayTasks).toHaveBeenCalledTimes(2);
      expect(client.send).toHaveBeenCalledWith(
        JSON.stringify({ type: 'roleplay.tasks.updated', completedTaskIds: ['task-1'] }),
      );
      expect(liveRow.topicSnapshot.completedTaskIds).toEqual(['task-1']);
    } finally {
      await service.onModuleDestroy();
      socket.mockRestore();
    }
  });

  it('creates, scopes, and deletes custom AI roleplay scenarios only for the owner', async () => {
    ml.generateRoleplayScenario = jest.fn().mockResolvedValue({
      title: 'Phỏng vấn Frontend Dev',
      text: 'Interview for a Frontend Developer position.',
      cefrLevel: 'C1',
      iconKey: 'interview',
      situationVi: 'Bạn đang phỏng vấn vị trí Frontend Developer.',
      goalVi: 'Trình bày kinh nghiệm và hỏi về quy trình nhóm',
      goalEn: 'Share frontend experience and ask about team workflow',
      learnerRole: 'Frontend Developer candidate',
      aiPersona: 'Sarah, Engineering Manager',
      openingInstruction: 'Welcome the candidate and ask about their projects.',
      tasks: [
        { id: 'task-1', titleVi: 'Nêu dự án nổi bật', titleEn: 'Share a key project', criteriaEn: 'Describe a project.' },
        { id: 'task-2', titleVi: 'Giải thích tối ưu hiệu năng', titleEn: 'Explain performance tuning', criteriaEn: 'Explain optimization.' },
        { id: 'task-3', titleVi: 'Đặt câu hỏi cho nhóm', titleEn: 'Ask about the team', criteriaEn: 'Ask a team question.' },
      ],
      vocabulary: [{ word: 'scalability', meaningVi: 'khả năng mở rộng', example: 'Scalability matters.' }],
      phrases: [{ text: 'I built reusable UI components.', meaningVi: 'Tôi đã xây dựng các component tái sử dụng.' }],
    });
    let savedPrompt: any = null;
    prisma.speakingPrompt = {
      count: jest.fn().mockResolvedValue(0),
      findMany: jest.fn().mockResolvedValue(Array.from({ length: 12 }, (_, i) => ({
        id: `rp-${i + 1}`,
        code: `roleplay-${i + 1}`,
        imageUrl: `/media/learning/v1/images/roleplay-friend.png`,
        published: true,
      }))),
      create: jest.fn(async ({ data }: any) => {
        savedPrompt = { id: 'custom-rp-1', ...data };
        return savedPrompt;
      }),
      findFirst: jest.fn(async () => savedPrompt),
      delete: jest.fn().mockResolvedValue({}),
    };

    const created = await service.createCustomRoleplay('user-a', {
      prompt: 'Phỏng vấn vị trí Frontend Developer',
      cefrLevel: 'C1',
      defaultVoice: 'ava',
    });
    expect(created.isCustom).toBe(true);
    expect(created.cefrLevel).toBe('C1');
    expect(created.iconKey).toBe('interview');
    expect(savedPrompt.published).toBe(false);
    expect(savedPrompt.code.startsWith('roleplay-custom-')).toBe(true);

    // Another user cannot access or delete user-a's custom roleplay
    await expect(service.getRoleplay('user-b', 'custom-rp-1')).rejects.toBeInstanceOf(HttpException);
    await expect(service.deleteCustomRoleplay('user-b', 'custom-rp-1')).rejects.toBeInstanceOf(HttpException);
    expect(prisma.speakingPrompt.delete).not.toHaveBeenCalled();

    // Owner can delete their own custom roleplay
    const deleted = await service.deleteCustomRoleplay('user-a', 'custom-rp-1');
    expect(deleted).toEqual({ deletedId: 'custom-rp-1' });
    expect(prisma.speakingPrompt.delete).toHaveBeenCalledWith({ where: { id: 'custom-rp-1' } });
  });

  it.each(['content', 'cached', 'fresh'])('reconciles task results using the %s evaluation', async (source) => {
    const turns = [
      { providerItemId: 'q1', role: 'ASSISTANT', transcript: 'Hi! How do you know Amy?' },
      { providerItemId: 'u1', role: 'USER', transcript: 'Amy is my friend from school.' },
      { providerItemId: 'q2', role: 'ASSISTANT', transcript: 'Let’s keep in touch!' },
    ];
    let current: any = {
      ...row,
      id: 'rp-contradict',
      status: 'ENDED',
      assessmentStatus: 'UNASSESSED',
      turns,
      topicSnapshot: {
        ...row.topicSnapshot,
        conversationKind: 'ROLEPLAY',
        completedTaskIds: ['task-1', 'task-2'],
        roleplay: {
          tasks: [
            { id: 'task-1', titleVi: 'Giới thiệu mối quan hệ', titleEn: 'Explain how you know Amy' },
            { id: 'task-2', titleVi: 'Đề xuất giữ liên lạc', titleEn: 'Suggest staying in touch' },
          ],
        },
      },
    };
    const taskResults = [
      { id: 'task-1', completed: false, quote: null, feedbackVi: 'Chưa xác nhận.' },
      { id: 'task-2', completed: false, quote: null, feedbackVi: 'Bạn chưa đề xuất giữ liên lạc trong cuộc trò chuyện.' },
    ];
    if (source === 'cached') {
      const { roleplayTaskBasisHash } = require('./voice-conversations-roleplay.helper');
      current.topicSnapshot.roleplayTaskCheck = {
        basisHash: roleplayTaskBasisHash(turns.slice(0, 2)),
        taskResults,
      };
      ml.checkRoleplayTasks = jest.fn();
    } else if (source === 'fresh') {
      ml.checkRoleplayTasks = jest.fn().mockResolvedValue({
        status: 'succeeded', completedTaskIds: [], taskResults,
      });
    }
    prisma.voiceConversation.findFirst.mockImplementation(async () => current);
    prisma.voiceConversation.updateMany.mockImplementation(async ({ data }: any) => {
      current = { ...current, ...data };
      return { count: 1 };
    });
    ml.scoreConversationContent = jest.fn().mockResolvedValue({
      status: 'succeeded',
      rubricVersion: 'roleplay-content-v1',
      assessmentScope: 'whole_conversation',
      vocabulary: 80,
      grammar: 80,
      topic: 80,
      overall: 80,
      strengths: [],
      improvements: [],
      taskResults: [
        {
          id: 'task-1',
          completed: true,
          quote: 'Amy is my friend from school.',
          feedbackVi: 'Bạn đã giới thiệu rõ ràng.',
        },
        {
          id: 'task-2',
          completed: false,
          quote: null,
          feedbackVi: 'Bạn chưa đề xuất giữ liên lạc trong cuộc trò chuyện.',
        },
      ],
    });

    await service.assess('user-a', 'rp-contradict');
    await new Promise((resolve) => setImmediate(resolve));

    const results = current.assessment.content.taskResults;
    expect(results).toEqual([
      expect.objectContaining({ id: 'task-1', completed: source === 'content', quote: source === 'content' ? 'Amy is my friend from school.' : null }),
      expect.objectContaining({
        id: 'task-2',
        completed: false,
        quote: null,
        feedbackVi: 'Bạn chưa đề xuất giữ liên lạc trong cuộc trò chuyện.',
      }),
    ]);
    if (source === 'cached') expect(ml.checkRoleplayTasks).not.toHaveBeenCalled();
    if (source === 'fresh') expect(ml.checkRoleplayTasks).toHaveBeenCalledWith(expect.any(String), expect.any(Array), expect.arrayContaining([expect.objectContaining({ itemId: 'u1' })]));
    expect(current.topicSnapshot.completedTaskIds).toEqual(source === 'content' ? ['task-1'] : []);
    expect((service as any).extractCompletedTasksFromSession(current)).toEqual(source === 'content' ? ['task-1'] : []);
  });
});
