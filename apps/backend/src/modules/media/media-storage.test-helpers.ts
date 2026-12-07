import { ConfigService } from '@nestjs/config';
import { LearningContent } from '../learning/learning.types';

export function makeConfig(
  values: Record<string, string | undefined>,
): ConfigService {
  return {
    get: jest.fn((key: string, defaultVal?: string) =>
      values[key] !== undefined ? values[key] : defaultVal,
    ),
  } as unknown as ConfigService;
}

export function buildMono16kWav(durationSeconds: number): Buffer {
  const dataSize = durationSeconds * 32000;
  const buf = Buffer.alloc(44 + dataSize);
  buf.write('RIFF', 0, 'ascii');
  buf.writeUInt32LE(36 + dataSize, 4);
  buf.write('WAVE', 8, 'ascii');
  buf.write('fmt ', 12, 'ascii');
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(16000, 24);
  buf.writeUInt32LE(32000, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write('data', 36, 'ascii');
  buf.writeUInt32LE(dataSize, 40);
  return buf;
}

export function makeListeningContent(
  audioUrl: string,
  audioDurationMs: number,
): LearningContent {
  return {
    listeningVersion: 1,
    steps: [],
    audioUrl,
    audioDurationMs,
    preparation: {
      situation: 'A quick dialogue at the station.',
      objective: 'Catch the departure time and gate.',
    },
    keyVocabulary: [
      { id: 'v1', word: 'platform', meaning: 'sân ga' },
      { id: 'v2', word: 'departure', meaning: 'khởi hành' },
      { id: 'v3', word: 'ticket', meaning: 'vé' },
    ],
    transcript: 'Hello. The train leaves at nine.',
    transcriptSegments: [
      {
        id: 's1',
        speaker: 'Staff',
        startMs: 0,
        endMs: Math.min(15000, audioDurationMs),
        text: 'Hello.',
        translationVi: 'Xin chào.',
      },
      {
        id: 's2',
        speaker: 'Staff',
        startMs: Math.min(15000, audioDurationMs),
        endMs: audioDurationMs,
        text: 'The train leaves at nine.',
        translationVi: 'Tàu rời bến lúc chín giờ.',
      },
    ],
    questions: [
      {
        id: 'q1',
        skillCode: 'listening.gist',
        prompt: 'What is this announcement about?',
        options: [
          { id: 'A', text: 'Train schedule' },
          { id: 'B', text: 'Weather alert' },
          { id: 'C', text: 'Cafe menu' },
          { id: 'D', text: 'Library hours' },
        ],
        correctOptionId: 'A',
        explanation: 'Mentions train departure.',
        evidenceSegmentIds: ['s2'],
      },
      {
        id: 'q2',
        skillCode: 'listening.specific_information',
        prompt: 'When does the train leave?',
        options: [
          { id: 'A', text: 'At nine' },
          { id: 'B', text: 'At ten' },
          { id: 'C', text: 'At eight' },
          { id: 'D', text: 'At seven' },
        ],
        correctOptionId: 'A',
        explanation: 'Leaves at nine.',
        evidenceSegmentIds: ['s2'],
      },
      {
        id: 'q3',
        skillCode: 'listening.detail',
        prompt: 'Who is speaking?',
        options: [
          { id: 'A', text: 'Staff' },
          { id: 'B', text: 'Passenger' },
          { id: 'C', text: 'Doctor' },
          { id: 'D', text: 'Teacher' },
        ],
        correctOptionId: 'A',
        explanation: 'Station staff speaks.',
        evidenceSegmentIds: ['s1'],
      },
      {
        id: 'q4',
        skillCode: 'listening.detail',
        prompt: 'How does the speaker open?',
        options: [
          { id: 'A', text: 'Hello' },
          { id: 'B', text: 'Goodbye' },
          { id: 'C', text: 'Sorry' },
          { id: 'D', text: 'Thanks' },
        ],
        correctOptionId: 'A',
        explanation: 'Says hello.',
        evidenceSegmentIds: ['s1'],
      },
      {
        id: 'q5',
        skillCode: 'listening.specific_information',
        prompt: 'What vehicle is mentioned?',
        options: [
          { id: 'A', text: 'Train' },
          { id: 'B', text: 'Bus' },
          { id: 'C', text: 'Ferry' },
          { id: 'D', text: 'Plane' },
        ],
        correctOptionId: 'A',
        explanation: 'Mentions train.',
        evidenceSegmentIds: ['s2'],
      },
    ],
  };
}
