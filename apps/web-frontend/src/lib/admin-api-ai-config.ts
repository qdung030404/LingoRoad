import type {
  AdminAiConfigView,
  AiConnectionTestResult,
  AiModelsListResult,
  TestAiConnectionPayload,
  UpdateAdminAiConfigPayload,
} from '../types/admin';
import { adminFetch } from './admin-api-client';

export async function getAdminAiConfig(): Promise<AdminAiConfigView> {
  return adminFetch<AdminAiConfigView>('/admin/ai-config');
}

export async function updateAdminAiConfig(
  payload: UpdateAdminAiConfigPayload,
): Promise<AdminAiConfigView> {
  return adminFetch<AdminAiConfigView>('/admin/ai-config', {
    method: 'PUT',
    body: JSON.stringify(payload),
  });
}

export async function testAdminAiConnection(
  payload: TestAiConnectionPayload,
): Promise<AiConnectionTestResult> {
  return adminFetch<AiConnectionTestResult>('/admin/ai-config/test', {
    method: 'POST',
    body: JSON.stringify(payload),
  });
}

export async function syncAdminAiConfig(): Promise<AdminAiConfigView> {
  return adminFetch<AdminAiConfigView>('/admin/ai-config/sync', {
    method: 'POST',
  });
}

export async function resetAdminAiConfig(): Promise<AdminAiConfigView> {
  return adminFetch<AdminAiConfigView>('/admin/ai-config/reset', {
    method: 'DELETE',
  });
}

export async function listAdminAiModels(
  payload: UpdateAdminAiConfigPayload,
): Promise<AiModelsListResult> {
  return adminFetch<AiModelsListResult>('/admin/ai-config/models', {
    method: 'POST',
    body: JSON.stringify(payload),
  });
}
