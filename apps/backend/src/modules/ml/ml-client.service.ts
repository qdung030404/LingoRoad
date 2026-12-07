import { Readable } from 'node:stream';
import { Injectable, Logger } from '@nestjs/common';
import { HttpService } from '@nestjs/axios';
import { ConfigService } from '@nestjs/config';
import { firstValueFrom } from 'rxjs';
import * as FormData from 'form-data';
import {
  AdvisorPathEntry,
  AdvisorResponse,
  AweResponse,
  CatCandidate,
  CatHistoryEntry,
  CatSelectResponse,
  CefrWritingEvaluationRequest,
  CefrWritingEvaluationResult,
  ExerciseResponse,
  KtEvent,
  KtPredictResponse,
  ReadingExplainRequest,
  ReadingExplainResponse,
  SpeechScoreResponse,
  TutorChatRequest,
  TutorChatResponse,
  WeeklyDigestMlRequest,
  WeeklyDigestMlResponse,
  MlWordLookupRequest,
  MlWordLookupResponse,
} from './interfaces/ml-client.interface';
import { InProcessCatFallback } from './fallbacks/in-process-cat.fallback';
import { ReadAloudResult } from '../speaking/speaking.dto';

export interface MlReadinessResult {
  reachable: boolean;
  httpStatus: number | null;
  status: string;
  components: Record<string, unknown>;
  speakingProfiles?: unknown;
  error?: string;
}

@Injectable()
export class MlClientService {
  private readonly logger = new Logger(MlClientService.name);
  private readonly baseUrl: string;
  private readonly internalToken: string;
  private readonly defaultTimeoutMs: number;
  readonly speakingProfile: string;

  constructor(
    private readonly httpService: HttpService,
    private readonly configService: ConfigService,
    private readonly inProcessCatFallback: InProcessCatFallback,
  ) {
    this.speakingProfile = this.configService.get<string>('SPEAKING_SCORING_PROFILE', 'read-aloud-v2');
    if (!['read-aloud-v1', 'read-aloud-v2'].includes(this.speakingProfile)) {
      throw new Error('Invalid SPEAKING_SCORING_PROFILE');
    }
    this.baseUrl = this.configService.get<string>(
      'ML_SERVICE_URL',
      'http://localhost:8001',
    );
    this.internalToken =
      this.configService.get<string>('ML_INTERNAL_TOKEN')?.trim() ||
      this.configService.get<string>('LINGOROAD_ML_INTERNAL_TOKEN')?.trim() ||
      '';
    this.defaultTimeoutMs = this.configService.get<number>(
      'ML_SERVICE_TIMEOUT_MS',
      15000,
    );
  }

  private getHeaders(customHeaders: Record<string, string> = {}): Record<string, string> {
    const headers: Record<string, string> = { ...customHeaders };
    if (this.internalToken) {
      headers['x-internal-token'] = this.internalToken;
    }
    return headers;
  }

  /**
   * Check ML Microservice Health
   */
  async checkHealth(): Promise<boolean> {
    try {
      const res = await firstValueFrom(
        this.httpService.get(`${this.baseUrl}/health`, {
          timeout: 5000,
        }),
      );
      return res.status === 200 && res.data?.status === 'ok';
    } catch {
      return false;
    }
  }

  /**
   * Check ML Component Readiness
   */
  async checkReady(): Promise<MlReadinessResult> {
    try {
      const res = await firstValueFrom(
        this.httpService.get(`${this.baseUrl}/ready`, {
          timeout: 10000,
          validateStatus: (s) => s === 200 || s === 503,
        }),
      );
      const payload =
        res.data && typeof res.data === 'object' && !Array.isArray(res.data)
          ? (res.data as Record<string, unknown>)
          : {};
      const rawComponents = payload.components;
      const components =
        rawComponents &&
        typeof rawComponents === 'object' &&
        !Array.isArray(rawComponents)
          ? (rawComponents as Record<string, unknown>)
          : {};
      const status =
        typeof payload.status === 'string' && payload.status.trim().length > 0
          ? payload.status
          : res.status === 200
            ? 'ready'
            : 'not_ready';
      return {
        reachable: true,
        httpStatus: res.status,
        status,
        components,
        ...(payload.speakingProfiles !== undefined
          ? { speakingProfiles: payload.speakingProfiles }
          : {}),
      };
    } catch (error: unknown) {
      const axiosErr = error as {
        response?: { status?: number };
        message?: string;
      } | null;
      const httpStatus =
        typeof axiosErr?.response?.status === 'number'
          ? axiosErr.response.status
          : null;
      const message = error instanceof Error ? error.message : String(error);
      return {
        reachable: false,
        httpStatus,
        status: 'unreachable',
        components: {},
        error: message,
      };
    }
  }

  /**
   * CAT (Computerized Adaptive Testing) Selection & EAP Theta Estimation
   */
  async selectNextCatItem(
    history: CatHistoryEntry[],
    candidates: CatCandidate[],
  ): Promise<CatSelectResponse> {
    try {
      const res = await firstValueFrom(
        this.httpService.post<CatSelectResponse>(
          `${this.baseUrl}/cat/select`,
          { history, candidates },
          {
            headers: this.getHeaders({ 'Content-Type': 'application/json' }),
            timeout: 3000,
          },
        ),
      );
      return res.data;
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : String(error);
      this.logger.warn(
        `ML microservice /cat/select failed (${message}). Activating In-Process CAT EAP Fallback.`,
      );
      return this.inProcessCatFallback.select(history, candidates);
    }
  }

  /**
   * Speech Pronunciation Scoring via Faster-Whisper & Gemini Feedback
   */
  async scoreSpeaking(
    audioBuffer: Buffer,
    filename: string,
    promptText: string,
    contentType: string = 'audio/wav',
  ): Promise<SpeechScoreResponse> {
    const form = new FormData();
    form.append('file', audioBuffer, {
      filename,
      contentType,
    });
    form.append('prompt_text', promptText);

    const res = await firstValueFrom(
      this.httpService.post<SpeechScoreResponse>(
        `${this.baseUrl}/speech/score`,
        form,
        {
          headers: this.getHeaders(form.getHeaders()),
          timeout: Math.max(this.defaultTimeoutMs, 30000),
          maxBodyLength: 15 * 1024 * 1024,
        },
      ),
    );
    return res.data;
  }

  async scoreTopic(audio: Buffer): Promise<Record<string, any>> {
    const form = new FormData();
    form.append('file', audio, { filename: 'recording.wav', contentType: 'audio/wav' });
    form.append('prompt_text', '');
    const response = await firstValueFrom(this.httpService.post(
      `${this.baseUrl}/speech/topic/score`, form, {
        headers: this.getHeaders(form.getHeaders()),
      timeout: 90000, maxBodyLength: 3 * 1024 * 1024, maxRedirects: 0
    }));
    return response.data;
  }

  async scoreTopicContent(topic: string, hints: string[], transcript: string, durationSeconds: number, visualContext?: string): Promise<Record<string, any>> {
    const response = await firstValueFrom(this.httpService.post(`${this.baseUrl}/speech/topic/content`,
      { topic, hints, transcript, durationSeconds, ...(visualContext ? { visualContext } : {}) },
      { headers: this.getHeaders(), timeout: 30000, maxRedirects: 0 }));
    return response.data;
  }

  async translateConversation(text: string): Promise<string> {
    const response = await firstValueFrom(this.httpService.post(`${this.baseUrl}/speech/conversation/translate`,
      { text }, { headers: this.getHeaders(), timeout: 30000, maxRedirects: 0 }));
    const translated = response.data?.translationVi;
    if (typeof translated !== 'string' || !translated.trim() || translated.length > 24000) throw new Error('Invalid translation');
    return translated.trim();
  }

  async scoreConversationAudio(audio: Buffer): Promise<Record<string, any>> {
    const response = await firstValueFrom(this.httpService.post(
      `${this.baseUrl}/speech/conversation/score`, audio,
      {
        headers: this.getHeaders({ 'Content-Type': 'audio/wav' }), timeout: 210000,
        maxBodyLength: 6 * 1024 * 1024, maxRedirects: 0
      }));
    return response.data;
  }

  async scoreConversationContent(
    topic: string,
    turns: { itemId: string; role: string; transcript: string }[],
    roleplay?: Record<string, unknown>,
  ): Promise<Record<string, any>> {
    const response = await firstValueFrom(this.httpService.post(
      `${this.baseUrl}/speech/conversation/content`,
      { topic, turns, perTurn: true, ...(roleplay ? { roleplay } : {}) },
      { headers: this.getHeaders(), timeout: 240000, maxRedirects: 0 }));
    return response.data;
  }

  async checkRoleplayTasks(
    situation: string,
    tasks: { id: string; titleVi?: string; titleEn?: string; criteriaEn: string }[],
    turns: { itemId?: string; role: string; transcript: string }[],
  ): Promise<{ completedTaskIds: string[] }> {
    const response = await firstValueFrom(this.httpService.post(
      `${this.baseUrl}/speech/roleplay/check-tasks`,
      { situation, tasks, turns },
      { headers: this.getHeaders(), timeout: 10000, maxRedirects: 0 }));
    const ids = Array.isArray(response.data?.completedTaskIds)
      ? response.data.completedTaskIds.filter((id: unknown): id is string => typeof id === 'string')
      : [];
    return { completedTaskIds: ids };
  }

  async generateRoleplayScenario(payload: {
    prompt: string;
    learnerRole?: string;
    aiRole?: string;
    cefrLevel?: string;
  }): Promise<Record<string, any>> {
    const response = await firstValueFrom(this.httpService.post(
      `${this.baseUrl}/speech/roleplay/generate`,
      {
        prompt: payload.prompt,
        learnerRole: payload.learnerRole ?? '',
        aiRole: payload.aiRole ?? '',
        cefrLevel: payload.cefrLevel ?? 'B1',
      },
      { headers: this.getHeaders({ 'Content-Type': 'application/json' }), timeout: 35000, maxRedirects: 0 }));
    return response.data;
  }

  async synthesizeConversationSample(text: string): Promise<Buffer> {
    const response = await firstValueFrom(this.httpService.post(
      `${this.baseUrl}/speech/conversation/sample`, { text }, {
      headers: this.getHeaders(), timeout: 12000, maxRedirects: 0,
      responseType: 'arraybuffer', maxContentLength: 256 * 1024,
    }));
    const audio = Buffer.from(response.data);
    if (!audio.length || response.headers['content-type'] !== 'audio/mpeg') {
      throw new Error('Invalid sample audio');
    }
    return audio;
  }

  async scoreReadAloud(audio: Buffer, promptText: string, profile = this.speakingProfile): Promise<ReadAloudResult> {
    const form = new FormData();
    form.append('file', audio, { filename: 'recording.wav', contentType: 'audio/wav' });
    form.append('prompt_text', promptText);
    const response = await firstValueFrom(this.httpService.post<ReadAloudResult>(
      `${this.baseUrl}/speech/read-aloud/score`, form, {
        headers: this.getHeaders({ ...form.getHeaders(), 'x-speaking-profile': profile }),
      timeout: 50000, maxBodyLength: 3 * 1024 * 1024, maxRedirects: 0
    }));
    return response.data;
  }

  /**
   * AI Learning Advisor Consultation
   */
  async askAdvisor(
    question: string,
    path: AdvisorPathEntry[],
    locale: string = 'vi',
  ): Promise<AdvisorResponse> {
    const res = await firstValueFrom(
      this.httpService.post<AdvisorResponse>(
        `${this.baseUrl}/llm/advisor`,
        { question, path, locale },
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 25000),
        },
      ),
    );
    return res.data;
  }

  /**
   * Dynamic Exercise Generation
   */
  async generateExercises(
    skillCode: string,
    skillName: string,
    cefr: string,
    type: string = 'mcq',
    count: number = 3,
  ): Promise<ExerciseResponse> {
    const res = await firstValueFrom(
      this.httpService.post<ExerciseResponse>(
        `${this.baseUrl}/llm/exercises`,
        {
          skill_code: skillCode,
          skill_name: skillName,
          cefr,
          type,
          count,
        },
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 25000),
        },
      ),
    );
    return res.data;
  }

  /**
   * Automated Writing Evaluation (AWE)
   */
  async evaluateWriting(
    taskPrompt: string,
    essay: string,
  ): Promise<AweResponse> {
    const res = await firstValueFrom(
      this.httpService.post<AweResponse>(
        `${this.baseUrl}/llm/awe`,
        { task_prompt: taskPrompt, essay },
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 25000),
        },
      ),
    );
    return res.data;
  }

  /**
   * CEFR Automated Writing Evaluation (4 Criteria Rubric)
   */
  async evaluateCefrWriting(
    request: CefrWritingEvaluationRequest,
  ): Promise<CefrWritingEvaluationResult> {
    const payload = {
      task_type: request.task_type || 'TASK_2',
      task_prompt: request.task_prompt,
      essay: request.essay,
      target_cefr: request.target_cefr,
      target_grammars: request.target_grammars || [],
    };

    const res = await firstValueFrom(
      this.httpService.post<CefrWritingEvaluationResult>(
        `${this.baseUrl}/ml/awe/evaluate-cefr`,
        payload,
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 60000),
        },
      ),
    );
    return res.data;
  }

  /**
   * Knowledge Tracing Next Probability Prediction
   */
  async predictKt(sequence: KtEvent[]): Promise<KtPredictResponse> {
    const res = await firstValueFrom(
      this.httpService.post<KtPredictResponse>(
        `${this.baseUrl}/kt/predict`,
        { sequence },
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: this.defaultTimeoutMs,
        },
      ),
    );
    return res.data;
  }

  /**
   * Grounded AI explanation for a checked reading question (capped below Flutter 20s timeout)
   */
  async explainReadingAnswer(
    request: ReadingExplainRequest,
  ): Promise<ReadingExplainResponse> {
    const res = await firstValueFrom(
      this.httpService.post<ReadingExplainResponse>(
        `${this.baseUrl}/llm/reading-explain`,
        request,
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.min(Math.max(this.defaultTimeoutMs, 12000), 15000),
        },
      ),
    );
    return res.data;
  }

  /**
   * Personalized AI Learning Tutor with guardrails & structured cards
   */
  async askTutor(request: TutorChatRequest): Promise<TutorChatResponse> {
    const res = await firstValueFrom(
      this.httpService.post<TutorChatResponse>(
        `${this.baseUrl}/llm/tutor`,
        request,
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 22000),
        },
      ),
    );
    return res.data;
  }

  async askTutorStream(
    request: TutorChatRequest,
    signal?: AbortSignal,
  ): Promise<Readable> {
    const res = await this.httpService.axiosRef.post<Readable>(
      `${this.baseUrl}/llm/tutor/stream`,
      request,
      {
        headers: this.getHeaders({
          'Content-Type': 'application/json',
          Accept: 'text/event-stream',
        }),
        responseType: 'stream',
        timeout: Math.max(this.defaultTimeoutMs, 35000),
        signal,
      },
    );
    return res.data;
  }

  async generateWeeklyDigest(
    request: WeeklyDigestMlRequest,
  ): Promise<WeeklyDigestMlResponse> {
    const res = await firstValueFrom(
      this.httpService.post<WeeklyDigestMlResponse>(
        `${this.baseUrl}/llm/tutor/weekly-digest`,
        request,
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 15000),
        },
      ),
    );
    return res.data;
  }

  /**
   * Fast contextual English word/phrase/clause Vietnamese lookup via LLM
   */
  async lookupWordOrPhrase(
    request: MlWordLookupRequest,
  ): Promise<MlWordLookupResponse> {
    const res = await firstValueFrom(
      this.httpService.post<MlWordLookupResponse>(
        `${this.baseUrl}/llm/lookup`,
        request,
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: Math.max(this.defaultTimeoutMs, 12000),
        },
      ),
    );
    return res.data;
  }

  async getAiConfigStatus(): Promise<Record<string, unknown> | null> {
    try {
      const res = await firstValueFrom(
        this.httpService.get<Record<string, unknown>>(
          `${this.baseUrl}/internal/ai-config/status`,
          {
            headers: this.getHeaders(),
            timeout: 5000,
          },
        ),
      );
      return res.data ?? null;
    } catch {
      return null;
    }
  }

  async reloadAiConfig(payload: {
    reset?: boolean;
    overrides?: Record<string, string | null>;
  }): Promise<Record<string, unknown>> {
    const res = await firstValueFrom(
      this.httpService.post<Record<string, unknown>>(
        `${this.baseUrl}/internal/ai-config/reload`,
        payload,
        {
          headers: this.getHeaders({ 'Content-Type': 'application/json' }),
          timeout: 8000,
        },
      ),
    );
    return res.data;
  }

  async testAiConfig(payload: {
    target: 'llm' | 'azure_speech';
    overrides: Record<string, string | null>;
  }): Promise<{
    ok: boolean;
    target: 'llm' | 'azure_speech';
    provider: string;
    model: string | null;
    latencyMs: number;
    message: string;
  }> {
    const res = await firstValueFrom(
      this.httpService.post<{
        ok: boolean;
        target: 'llm' | 'azure_speech';
        provider: string;
        model: string | null;
        latencyMs: number;
        message: string;
      }>(`${this.baseUrl}/internal/ai-config/test`, payload, {
        headers: this.getHeaders({ 'Content-Type': 'application/json' }),
        timeout: 20000,
      }),
    );
    return res.data;
  }

  async listAiModels(payload: {
    overrides: Record<string, string | null>;
  }): Promise<{
    ok: boolean;
    provider: string;
    models: string[];
    message: string;
  }> {
    const res = await firstValueFrom(
      this.httpService.post<{
        ok: boolean;
        provider: string;
        models: string[];
        message: string;
      }>(`${this.baseUrl}/internal/ai-config/models`, payload, {
        headers: this.getHeaders({ 'Content-Type': 'application/json' }),
        timeout: 15000,
      }),
    );
    return res.data;
  }
}
