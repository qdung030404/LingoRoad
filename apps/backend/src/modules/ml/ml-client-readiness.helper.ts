export interface MlReadinessResult {
  reachable: boolean;
  httpStatus: number | null;
  status: string;
  components: Record<string, unknown>;
  speakingProfiles?: unknown;
  error?: string;
}

export function parseMlReadinessResponse(
  httpStatus: number,
  rawData: unknown,
): MlReadinessResult {
  const payload =
    rawData && typeof rawData === 'object' && !Array.isArray(rawData)
      ? (rawData as Record<string, unknown>)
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
      : httpStatus === 200
        ? 'ready'
        : 'not_ready';
  return {
    reachable: true,
    httpStatus,
    status,
    components,
    ...(payload.speakingProfiles !== undefined
      ? { speakingProfiles: payload.speakingProfiles }
      : {}),
  };
}

export function buildUnreachableReadiness(error: unknown): MlReadinessResult {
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
