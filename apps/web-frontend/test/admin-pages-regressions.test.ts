import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  button,
  hookHarness,
  loadComponent,
  nodes,
  text,
  tick,
} from './admin-test-harness';

test('AdminShell does not fire onAuthenticated when unauthenticated and admin pages wait before fetching', async () => {
  // Part A: AdminShell without session redirects and never invokes onAuthenticated
  const shellHooks = hookHarness();
  let redirectedTo: string | null = null;
  let authedCalls = 0;
  const { AdminShell } = loadComponent('components/admin/AdminShell.tsx', {
    react: shellHooks.react,
    'next/link': () => null,
    'next/navigation': {
      useRouter: () => ({ replace: (path: string) => { redirectedTo = path; } }),
      usePathname: () => '/admin',
    },
    'lucide-react': {},
    './LingoRoadWordmark': {},
    '@/lib/admin-api': {
      getStoredAdminSession: () => null,
      getAdminMe: async () => { throw new Error('401'); },
      saveAdminSession() {},
      clearAdminSession() {},
    },
  });
  shellHooks.render(AdminShell, {
    title: 'Admin',
    onAuthenticated: () => { authedCalls++; },
    children: () => null,
  });
  shellHooks.flushEffects();
  await tick();
  assert.equal(redirectedTo, '/admin/login');
  assert.equal(authedCalls, 0);

  // Part B: AdminDashboardPage skips API fetch until AdminShell invokes onAuthenticated
  const pageHooks = hookHarness();
  let dashboardCalls = 0;
  const AdminDashboardPage = loadComponent('app/admin/page.tsx', {
    react: pageHooks.react,
    'next/link': () => null,
    'lucide-react': {},
    '@/components/admin/AdminShell': { AdminShell: (props: any) => props },
    '@/components/admin/LegacyStatCard': {},
    '@/lib/admin-api': {
      getDashboardOverview: async () => {
        dashboardCalls++;
        return {
          users: { total: 0, learners: 0, admins: 0, active: 0, suspended: 0, active30d: 0 },
          content: { skillsTotal: 0, unitsTotal: 0, lessonsTotal: 0, lessonsPublished: 0, assessmentItemsTotal: 0, speakingPromptsTotal: 0 },
          activity: { learningAttemptsTotal: 0, learningAttemptsCompleted: 0, placementSessionsTotal: 0, totalAnsweredQuestions: 0, accuracyPercent: 0 },
          lessonsByKind: [],
          masteryBySkill: [],
          recentActivities: [],
          recentUsers: [],
        };
      },
    },
  }).default;

  const shellElement = pageHooks.render(AdminDashboardPage);
  pageHooks.flushEffects();
  await tick();
  assert.equal(dashboardCalls, 0, 'Must not call protected API before AdminShell confirms auth');

  shellElement.props.onAuthenticated();
  pageHooks.render(AdminDashboardPage);
  pageHooks.flushEffects();
  await tick();
  assert.equal(dashboardCalls, 1, 'Must load data once onAuthenticated fires');
});

test('Admin export catches errors, prevents double-click, and displays error banner', async () => {
  const hooks = hookHarness();
  let exportCalls = 0;
  let rejectExport: ((err: Error) => void) | null = null;
  const AdminUsersPage = loadComponent('app/admin/users/page.tsx', {
    react: hooks.react,
    'lucide-react': {},
    '@/components/admin/AdminShell': { AdminShell: (props: any) => props },
    '@/components/admin/GlobalPagination': {},
    '@/components/admin/LegacyStatCard': {},
    '@/lib/admin-api': {
      listAdminUsers: async () => ({
        items: [],
        pagination: { page: 1, limit: 10, total: 0, totalPages: 0 },
        summary: { total: 0, activeLearners30d: 0, learners: 0, admins: 0 },
      }),
      downloadAdminExport: () => {
        exportCalls++;
        return new Promise((_resolve, reject) => { rejectExport = reject; });
      },
    },
  }).default;

  const renderPage = () => {
    const shell = hooks.render(AdminUsersPage);
    return {
      shell,
      actions: shell.props.actions,
      body: shell.props.children[0]({ id: 'admin-1', role: 'ADMIN' }),
    };
  };

  let view = renderPage();
  view.shell.props.onAuthenticated();
  view = renderPage();
  hooks.flushEffects();
  await tick();

  // Trigger export -> button disables & ignores duplicate clicks while in flight
  const exportBtn = button(view.actions, 'Export CSV');
  exportBtn.props.onClick();
  view = renderPage();
  const loadingExportBtn = button(view.actions, 'Đang xuất');
  assert.equal(loadingExportBtn.props.disabled, true);
  loadingExportBtn.props.onClick();
  assert.equal(exportCalls, 1, 'Double-click while exporting must be ignored');

  // Reject export -> error is caught cleanly and shown in page banner
  rejectExport!(new Error('Export server error 500'));
  await tick();
  view = renderPage();
  assert.ok(text(view.body).includes('Export server error 500'));
  assert.equal(button(view.actions, 'Export CSV').props.disabled, false);
});

test('AdminAuditLogsPage converts local day boundaries to ISO and includes EXPORTS filter', async () => {
  const hooks = hookHarness();
  const queries: any[] = [];
  const AdminAuditLogsPage = loadComponent('app/admin/audit-logs/page.tsx', {
    react: hooks.react,
    'lucide-react': {},
    '@/components/admin/AdminShell': { AdminShell: (props: any) => props },
    '@/components/admin/GlobalPagination': {},
    '@/lib/admin-api': {
      listAdminAuditLogs: async (params: any) => {
        queries.push(params);
        return { items: [], pagination: { page: 1, limit: 20, total: 0, totalPages: 0 } };
      },
      downloadAdminExport: async () => undefined,
    },
  }).default;

  const renderPage = () => {
    const shell = hooks.render(AdminAuditLogsPage);
    return { shell, body: shell.props.children[0]() };
  };

  let view = renderPage();
  hooks.flushEffects();
  assert.equal(queries.length, 0, 'Must not query audit logs before authReady');

  view.shell.props.onAuthenticated();
  view = renderPage();
  hooks.flushEffects();
  await tick();

  const optionValues = nodes(view.body)
    .filter(n => n.type === 'option')
    .map(n => n.props?.value);
  assert.ok(optionValues.includes('EXPORTS'), 'RESOURCE_OPTIONS must include EXPORTS');

  const dateInputs = nodes(view.body).filter(n => n.type === 'input' && n.props?.type === 'date');
  dateInputs[0].props.onChange({ target: { value: '2026-11-27' } });
  dateInputs[1].props.onChange({ target: { value: '2026-11-27' } });
  view = renderPage();
  hooks.flushEffects();
  await tick();

  const lastQuery = queries[queries.length - 1];
  assert.equal(lastQuery.from, new Date('2026-11-27T00:00:00.000').toISOString());
  assert.equal(lastQuery.to, new Date('2026-11-27T23:59:59.999').toISOString());
});

test('AdminItemsPage Group modal sends null on cleared fields and reorders/adds itemIds', async () => {
  const hooks = hookHarness();
  let updatedGroupPayload: any = null;
  const existingGroup = {
    id: 'grp-1',
    skill: 'LISTENING',
    title: 'Part 1 Conversation',
    cefrLevel: 'B1',
    partNumber: 1,
    passage: 'Old passage',
    audioUrl: '/media/placement/old.wav',
    transcript: 'Old transcript',
    usageScope: 'MOCK_EXAM',
    itemsCount: 2,
    items: [
      { id: 'item-b', externalId: 'ext-b', itemOrder: 2, skillCode: 'listening.detail', type: 'MULTIPLE_CHOICE', prompt: 'Second item' },
      { id: 'item-a', externalId: 'ext-a', itemOrder: 1, skillCode: 'listening.gist', type: 'MULTIPLE_CHOICE', prompt: 'First item' },
    ],
    createdAt: new Date().toISOString(),
  };

  const AdminItemsPage = loadComponent('app/admin/items/page.tsx', {
    react: hooks.react,
    'next/link': () => null,
    'lucide-react': {},
    '@/components/admin/AdminShell': { AdminShell: (props: any) => props },
    '@/components/admin/AssessmentItemModal': {},
    '@/components/admin/GlobalPagination': {},
    '@/components/admin/LegacyStatCard': {},
    '@/components/admin/MediaUploadField': { MediaUploadField: () => null },
    '@/lib/use-debounced-value': { useDebouncedValue: (v: any) => v },
    '@/lib/admin-api': {
      listDescriptors: async () => [],
      listAdminAssessmentGroups: async () => ({
        items: [existingGroup],
        pagination: { page: 1, limit: 10, total: 1, totalPages: 1 },
      }),
      listAdminAssessmentItems: async () => ({
        items: [
          {
            id: 'item-c',
            externalId: 'ext-c',
            groupId: 'grp-other',
            group: { id: 'grp-other', title: 'Other', skill: 'LISTENING', cefrLevel: 'B1', partNumber: 3 },
            skill: 'LISTENING',
            skillCode: 'listening.detail',
            cefrLevel: 'B1',
            type: 'MULTIPLE_CHOICE',
            usageScope: 'MOCK_EXAM',
            passage: null,
            prompt: 'Candidate item C',
            options: [],
            correctOption: null,
            explanation: null,
            audioUrl: null,
            irtA: 1,
            irtB: 0,
            irtC: 0.25,
            responsesCount: 4,
            createdAt: new Date().toISOString(),
          },
        ],
        pagination: { page: 1, limit: 20, total: 1, totalPages: 1 },
      }),
      createAdminAssessmentGroup: async () => existingGroup,
      updateAdminAssessmentGroup: async (_id: string, payload: any) => {
        updatedGroupPayload = payload;
        return existingGroup;
      },
      deleteAdminAssessmentGroup: async () => ({ id: 'grp-1', action: 'DELETED', detachedItemsCount: 0 }),
      deleteAdminAssessmentItem: async () => ({ id: 'x', action: 'DELETED' }),
      downloadAdminExport: async () => undefined,
    },
  }).default;

  const renderPage = () => {
    const shell = hooks.render(AdminItemsPage);
    return { shell, body: shell.props.children[0]() };
  };

  let view = renderPage();
  view.shell.props.onAuthenticated();
  view = renderPage();
  hooks.flushEffects();
  await tick();

  // Switch to Groups tab and open Edit Group modal
  button(view.body, 'Nhóm đề (Groups').props.onClick();
  view = renderPage();
  hooks.flushEffects();
  await tick();
  view = renderPage();
  button(view.body, 'Sửa').props.onClick();
  view = renderPage();
  hooks.flushEffects();
  await tick();
  view = renderPage();

  // Verify candidate badge for another group & responsesCount > 0, then add item-c
  const pickerText = text(view.body).replace(/\s+/g, ' ');
  assert.ok(pickerText.includes('Thuộc nhóm khác'));
  assert.ok(pickerText.includes('4 lượt trả lời'));
  button(view.body, '+ Thêm').props.onClick();
  view = renderPage();

  // Move second item (item-b) up to first position -> order becomes [item-b, item-a, item-c]
  const upButtons = nodes(view.body).filter(n => n.type === 'button' && n.props?.['aria-label'] === 'Di chuyển lên');
  upButtons[1].props.onClick();
  view = renderPage();

  // Clear title, passage, transcript; save group
  const titleInput = nodes(view.body).find(n => n.type === 'input' && n.props?.value === 'Part 1 Conversation');
  const passageArea = nodes(view.body).find(n => n.type === 'textarea' && n.props?.value === 'Old passage');
  const transcriptArea = nodes(view.body).find(n => n.type === 'textarea' && n.props?.value === 'Old transcript');
  titleInput.props.onChange({ target: { value: '  ' } });
  passageArea.props.onChange({ target: { value: '' } });
  transcriptArea.props.onChange({ target: { value: '' } });
  view = renderPage();

  // Also clear audioUrl via MediaUploadField prop
  const mediaField = nodes(view.body).find(n => typeof n.type === 'function' && n.props?.value === '/media/placement/old.wav');
  mediaField.props.onChange('');
  view = renderPage();

  const forms = nodes(view.body).filter(n => n.type === 'form');
  await forms[forms.length - 1].props.onSubmit({ preventDefault() {} });
  await tick();

  assert.ok(updatedGroupPayload, 'Expected updateAdminAssessmentGroup to be called');
  assert.equal(updatedGroupPayload.title, null);
  assert.equal(updatedGroupPayload.passage, null);
  assert.equal(updatedGroupPayload.audioUrl, null);
  assert.equal(updatedGroupPayload.transcript, null);
  assert.deepEqual(updatedGroupPayload.itemIds, ['item-b', 'item-a', 'item-c']);
});

test('AdminUsersPage surfaces detail load errors and renders all 5 recent activity entries', async () => {
  const hooks = hookHarness();
  let detailShouldFail = true;
  const sampleUser = {
    id: 'u-1',
    email: 'learner@example.com',
    name: 'Learner One',
    avatarUrl: null,
    provider: 'LOCAL',
    role: 'LEARNER',
    status: 'ACTIVE',
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
    profile: { targetCefr: 'B1', dailyGoalMinutes: 15, learningPurpose: 'WORK' },
    stats: { learningAttempts: 5, placementSessions: 5, vocabularyDecks: 1, speakingSubmissions: 5 },
  };
  const AdminUsersPage = loadComponent('app/admin/users/page.tsx', {
    react: hooks.react,
    'lucide-react': {},
    '@/components/admin/AdminShell': { AdminShell: (props: any) => props },
    '@/components/admin/GlobalPagination': {},
    '@/components/admin/LegacyStatCard': {},
    '@/lib/admin-api': {
      listAdminUsers: async () => ({
        items: [sampleUser],
        pagination: { page: 1, limit: 10, total: 1, totalPages: 1 },
        summary: { total: 1, activeLearners30d: 1, learners: 1, admins: 0 },
      }),
      getAdminUserDetail: async () => {
        if (detailShouldFail) throw new Error('Detail fetch failed 503');
        return {
          ...sampleUser,
          recentAttempts: [1, 2, 3, 4, 5].map(i => ({
            id: `att-${i}`, lessonTitle: `Lesson #${i}`, status: 'COMPLETED', correctCount: 4, totalQuestions: 5, startedAt: new Date().toISOString(), submittedAt: new Date().toISOString(),
          })),
          recentPlacements: [1, 2, 3, 4, 5].map(i => ({
            id: `pl-${i}`, status: 'COMPLETED', estimatedCefr: 'B1', correctCount: 10 + i, totalItems: 20, startedAt: new Date().toISOString(), completedAt: new Date().toISOString(),
          })),
          recentSpeaking: [1, 2, 3, 4, 5].map(i => ({
            id: `sp-${i}`, promptTitle: `Prompt #${i}`, status: 'SUCCEEDED', overallScore: 80 + i, createdAt: new Date().toISOString(),
          })),
        };
      },
      downloadAdminExport: async () => undefined,
    },
  }).default;

  const renderPage = () => {
    const shell = hooks.render(AdminUsersPage);
    return { shell, body: shell.props.children[0]({ id: 'admin-1', role: 'ADMIN' }) };
  };

  let view = renderPage();
  view.shell.props.onAuthenticated();
  view = renderPage();
  hooks.flushEffects();
  await tick();
  view = renderPage();

  // First open fails -> error is surfaced instead of swallowed
  button(view.body, 'Xem / Sửa').props.onClick();
  await tick();
  view = renderPage();
  assert.ok(text(view.body).includes('Detail fetch failed 503'));

  // Second open succeeds -> all 5 attempts, placements, speaking items render without slicing
  detailShouldFail = false;
  button(view.body, 'Xem / Sửa').props.onClick();
  await tick();
  view = renderPage();
  const bodyText = text(view.body);
  assert.ok(bodyText.includes('Lesson #5'));
  assert.ok(bodyText.replace(/\s+/g, '').includes('15/20'));
  assert.ok(bodyText.includes('Prompt #5'));
});

test('AdminShell reuses fresh AdminSessionContext immediately without spinner or redundant /admin/auth/me', async () => {
  const verifiedAdmin = {
    id: 'admin-cached-1',
    email: 'admin@lingoroad.local',
    name: 'Super Admin',
    role: 'ADMIN' as const,
    status: 'ACTIVE' as const,
    avatarUrl: null,
  };
  const storedSession = {
    accessToken: 'tok-fresh-1',
    refreshToken: 'ref-fresh-1',
    user: verifiedAdmin,
  };
  let meCalls = 0;
  let authedAdmin: any = null;
  let verifyCalls = 0;

  const shellHooks = hookHarness();
  const contextValue = {
    admin: verifiedAdmin,
    verifiedAt: Date.now(),
    verifiedAccessToken: storedSession.accessToken,
    setAdminUser() {},
    clearVerifiedSession() {},
    verifySession: async () => {
      verifyCalls++;
      return verifiedAdmin;
    },
  };

  const { AdminShell } = loadComponent('components/admin/AdminShell.tsx', {
    react: {
      ...shellHooks.react,
      useContext: () => contextValue,
    },
    'next/link': () => null,
    'next/navigation': {
      useRouter: () => ({ replace() {} }),
      usePathname: () => '/admin/users',
    },
    'lucide-react': {},
    './LingoRoadWordmark': { LingoRoadWordmark: () => null },
    './AdminToast': { AdminToastProvider: (p: any) => p.children },
    './AdminProfileModal': { AdminProfileModal: () => null },
    '@/lib/admin-api': {
      getStoredAdminSession: () => storedSession,
      getAdminMe: async () => {
        meCalls++;
        return verifiedAdmin;
      },
      saveAdminSession() {},
      clearAdminSession() {},
      resolveAdminMediaUrl: (u: string) => u,
    },
  });

  const tree = shellHooks.render(AdminShell, {
    title: 'Người dùng',
    onAuthenticated: (a: any) => {
      authedAdmin = a;
    },
    children: (a: any) => ({ type: 'section', props: { children: `Hi ${a.name}` } }),
  });

  // Renders protected content immediately (0ms auth spinner)
  assert.ok(!text(tree).includes('Đang xác thực phiên Quản trị viên'));
  assert.ok(text(tree).includes('Hi Super Admin'));

  shellHooks.flushEffects();
  await tick();
  assert.equal(authedAdmin?.id, 'admin-cached-1');
  assert.equal(meCalls, 0);
  assert.equal(verifyCalls, 0);
});

test('adminFetch deduplicates concurrent identical GET requests and never deduplicates POST', async () => {
  const prevApiUrl = process.env.NEXT_PUBLIC_API_URL;
  const prevFetch = globalThis.fetch;
  const prevWindow = (globalThis as any).window;
  process.env.NEXT_PUBLIC_API_URL = 'https://api.example.com';

  const storage = new Map<string, string>();
  (globalThis as any).window = {
    localStorage: {
      getItem: (k: string) => storage.get(k) ?? null,
      setItem: (k: string, v: string) => { storage.set(k, v); },
      removeItem: (k: string) => { storage.delete(k); },
    },
  };

  let fetchCalls = 0;
  let postCalls = 0;
  globalThis.fetch = (async (_url: any, init?: RequestInit) => {
    const method = (init?.method ?? 'GET').toUpperCase();
    if (method === 'POST') postCalls++;
    else fetchCalls++;
    await new Promise((r) => setTimeout(r, 15));
    return {
      ok: true,
      status: 200,
      json: async () => ({ success: true, data: { ok: true, method } }),
    } as Response;
  }) as typeof fetch;

  try {
    const { adminFetch, saveAdminSession } = await import('../src/lib/admin-api-client');
    saveAdminSession({
      accessToken: 'tok-dedup-1',
      refreshToken: 'ref-dedup-1',
      user: {
        id: 'admin-1',
        email: 'a@b.com',
        name: 'Admin',
        role: 'ADMIN',
        status: 'ACTIVE',
        avatarUrl: null,
      },
    });

    const [g1, g2] = await Promise.all([
      adminFetch<{ ok: boolean }>('/admin/units'),
      adminFetch<{ ok: boolean }>('/admin/units'),
    ]);
    assert.equal(g1.ok, true);
    assert.equal(g2.ok, true);
    assert.equal(fetchCalls, 1, 'Concurrent identical GET requests must coalesce into 1 fetch');

    await Promise.all([
      adminFetch('/admin/units', { method: 'POST', body: JSON.stringify({ code: 'u1' }) }),
      adminFetch('/admin/units', { method: 'POST', body: JSON.stringify({ code: 'u2' }) }),
    ]);
    assert.equal(postCalls, 2, 'POST requests must never be deduplicated');
  } finally {
    globalThis.fetch = prevFetch;
    if (prevApiUrl === undefined) delete process.env.NEXT_PUBLIC_API_URL;
    else process.env.NEXT_PUBLIC_API_URL = prevApiUrl;
    if (prevWindow === undefined) delete (globalThis as any).window;
    else (globalThis as any).window = prevWindow;
  }
});

test('AdminSessionProvider does not log out a newly switched account when a stale verify request rejects late', async () => {
  const userA = {
    id: 'admin-a',
    email: 'a@lingoroad.local',
    name: 'Admin A',
    role: 'ADMIN' as const,
    status: 'ACTIVE' as const,
    avatarUrl: null,
  };
  const userB = {
    id: 'admin-b',
    email: 'b@lingoroad.local',
    name: 'Admin B',
    role: 'ADMIN' as const,
    status: 'ACTIVE' as const,
    avatarUrl: null,
  };
  let storedSession: {
    accessToken: string;
    refreshToken: string;
    user: typeof userA;
  } | null = {
    accessToken: 'tok-a',
    refreshToken: 'ref-a',
    user: userA,
  };
  let clearCalls = 0;
  let rejectOldVerify!: (err: Error) => void;
  let meCallIndex = 0;

  const listeners = new Map<string, Set<(...args: any[]) => void>>();
  const prevWindow = (globalThis as any).window;
  (globalThis as any).window = {
    addEventListener: (event: string, fn: (...args: any[]) => void) => {
      if (!listeners.has(event)) listeners.set(event, new Set());
      listeners.get(event)!.add(fn);
    },
    removeEventListener: (event: string, fn: (...args: any[]) => void) => {
      listeners.get(event)?.delete(fn);
    },
    dispatchEvent: (event: { type: string }) => {
      const fns = listeners.get(event.type);
      if (fns) {
        Array.from(fns).forEach((fn) => fn(event));
      }
      return true;
    },
  };

  try {
    const hooks = hookHarness();
    let capturedCtx: any = null;
    const { AdminSessionProvider } = loadComponent(
      'components/admin/AdminSessionContext.tsx',
      {
        react: {
          ...hooks.react,
          createContext: (defaultValue: any) => ({
            Provider: ({ value, children }: any) => {
              capturedCtx = value;
              return children;
            },
            _defaultValue: defaultValue,
          }),
        },
        '../../lib/admin-api': {
          ADMIN_SESSION_CHANGED_EVENT: 'lingoroad:admin-session-changed',
          getStoredAdminSession: () => storedSession,
          saveAdminSession: (next: any) => {
            storedSession = next;
          },
          clearAdminSession: () => {
            clearCalls++;
            storedSession = null;
          },
          getAdminMe: () => {
            meCallIndex++;
            if (meCallIndex === 1) {
              return new Promise((_resolve, reject) => {
                rejectOldVerify = reject;
              });
            }
            return Promise.resolve(userB);
          },
        },
      },
    );

    const renderProvider = () => {
      const el = hooks.render(AdminSessionProvider, { children: null });
      el.type(el.props);
    };
    renderProvider();
    hooks.flushEffects();

    // Start verifying account A (stays in flight)
    const oldVerifyPromise = capturedCtx.verifySession();
    assert.equal(meCallIndex, 1);

    // User switches account to B before A's verify finishes
    storedSession = {
      accessToken: 'tok-b',
      refreshToken: 'ref-b',
      user: userB,
    };
    (globalThis as any).window.dispatchEvent({
      type: 'lingoroad:admin-session-changed',
    });
    renderProvider();

    // New account B verifies cleanly (must not join A's stale in-flight promise)
    const verifiedB = await capturedCtx.verifySession();
    renderProvider();
    assert.equal(meCallIndex, 2);
    assert.equal(verifiedB?.id, 'admin-b');
    assert.equal(capturedCtx.admin?.id, 'admin-b');

    // Now account A's stale verify request rejects late with 401
    rejectOldVerify(new Error('401 stale account A'));
    const oldResult = await oldVerifyPromise;
    renderProvider();

    assert.equal(oldResult, null);
    assert.equal(clearCalls, 0, 'Late rejection for account A must NOT clear account B session');
    assert.equal(storedSession?.user.id, 'admin-b');
    assert.equal(capturedCtx.admin?.id, 'admin-b');
    assert.equal(capturedCtx.verifiedAccessToken, 'tok-b');
  } finally {
    if (prevWindow === undefined) delete (globalThis as any).window;
    else (globalThis as any).window = prevWindow;
  }
});

test('adminFetch refresh race: switching A -> B while A refresh is pending preserves B on both late refresh error AND late refresh success without retrying A', async () => {
  const prevApiUrl = process.env.NEXT_PUBLIC_API_URL;
  const prevFetch = globalThis.fetch;
  const prevWindow = (globalThis as any).window;
  process.env.NEXT_PUBLIC_API_URL = 'https://api.example.com';

  const storage = new Map<string, string>();
  (globalThis as any).window = {
    localStorage: {
      getItem: (k: string) => storage.get(k) ?? null,
      setItem: (k: string, v: string) => {
        storage.set(k, v);
      },
      removeItem: (k: string) => {
        storage.delete(k);
      },
    },
  };

  const sessionA = {
    accessToken: 'tok-a-old',
    refreshToken: 'ref-a-old',
    user: {
      id: 'admin-a',
      email: 'a@lingoroad.local',
      name: 'Admin A',
      role: 'ADMIN' as const,
      status: 'ACTIVE' as const,
      avatarUrl: null,
    },
  };
  const sessionARotated = {
    accessToken: 'tok-a-rotated',
    refreshToken: 'ref-a-rotated',
    user: sessionA.user,
  };
  const sessionB = {
    accessToken: 'tok-b-live',
    refreshToken: 'ref-b-live',
    user: {
      id: 'admin-b',
      email: 'b@lingoroad.local',
      name: 'Admin B',
      role: 'ADMIN' as const,
      status: 'ACTIVE' as const,
      avatarUrl: null,
    },
  };

  try {
    const { getAdminMe, getStoredAdminSession, saveAdminSession } = await import(
      '../src/lib/admin-api-client'
    );

    // Case 1: Account A hits 401 -> enters POST /admin/auth/refresh -> user switches to B -> A's refresh fails 401
    {
      storage.clear();
      saveAdminSession(sessionA);
      let resolveRefresh!: (res: Response) => void;
      let refreshStarted!: () => void;
      const refreshStartedPromise = new Promise<void>((r) => {
        refreshStarted = r;
      });
      const meAuthHeaders: string[] = [];

      globalThis.fetch = (async (url: any, init?: RequestInit) => {
        const href = String(url);
        if (href.endsWith('/admin/auth/me')) {
          const auth = new Headers(init?.headers).get('Authorization') ?? '';
          meAuthHeaders.push(auth);
          return {
            ok: false,
            status: 401,
            json: async () => ({
              success: false,
              error: { code: 'UNAUTHORIZED', message: 'Expired A' },
            }),
          } as Response;
        }
        if (href.endsWith('/admin/auth/refresh')) {
          refreshStarted();
          return new Promise<Response>((resolve) => {
            resolveRefresh = resolve;
          });
        }
        throw new Error(`Unexpected URL: ${href}`);
      }) as typeof fetch;

      const reqA = getAdminMe();
      await refreshStartedPromise;

      // Switch account from A to B while A's refresh is in flight
      saveAdminSession(sessionB);

      // A's stale refresh now fails with 401
      resolveRefresh({
        ok: false,
        status: 401,
        json: async () => ({
          success: false,
          error: { code: 'REFRESH_REVOKED', message: 'Revoked A' },
        }),
      } as Response);

      await assert.rejects(() => reqA, /Expired A/);
      assert.deepEqual(
        meAuthHeaders,
        ['Bearer tok-a-old'],
        'Account A request must NOT retry with account B token',
      );
      assert.equal(getStoredAdminSession()?.user.id, 'admin-b');
      assert.equal(getStoredAdminSession()?.accessToken, 'tok-b-live');
    }

    // Case 2: Account A hits 401 -> enters POST /admin/auth/refresh -> user switches to B -> A's refresh SUCCEEDS 200 late
    {
      storage.clear();
      saveAdminSession(sessionA);
      let resolveRefresh!: (res: Response) => void;
      let refreshStarted!: () => void;
      const refreshStartedPromise = new Promise<void>((r) => {
        refreshStarted = r;
      });
      const meAuthHeaders: string[] = [];

      globalThis.fetch = (async (url: any, init?: RequestInit) => {
        const href = String(url);
        if (href.endsWith('/admin/auth/me')) {
          const auth = new Headers(init?.headers).get('Authorization') ?? '';
          meAuthHeaders.push(auth);
          return {
            ok: false,
            status: 401,
            json: async () => ({
              success: false,
              error: { code: 'UNAUTHORIZED', message: 'Expired A' },
            }),
          } as Response;
        }
        if (href.endsWith('/admin/auth/refresh')) {
          refreshStarted();
          return new Promise<Response>((resolve) => {
            resolveRefresh = resolve;
          });
        }
        throw new Error(`Unexpected URL: ${href}`);
      }) as typeof fetch;

      const reqA = getAdminMe();
      await refreshStartedPromise;

      // Switch account from A to B while A's refresh is in flight
      saveAdminSession(sessionB);

      // A's stale refresh resolves 200 with rotated A tokens
      resolveRefresh({
        ok: true,
        status: 200,
        json: async () => ({
          success: true,
          data: sessionARotated,
        }),
      } as Response);

      await assert.rejects(() => reqA, /Expired A/);
      assert.deepEqual(
        meAuthHeaders,
        ['Bearer tok-a-old'],
        'Account A request must NOT retry after account switched to B',
      );
      assert.equal(
        getStoredAdminSession()?.user.id,
        'admin-b',
        'Late refresh success for A must NOT overwrite B session in localStorage',
      );
      assert.equal(getStoredAdminSession()?.accessToken, 'tok-b-live');
    }
  } finally {
    globalThis.fetch = prevFetch;
    if (prevApiUrl === undefined) delete process.env.NEXT_PUBLIC_API_URL;
    else process.env.NEXT_PUBLIC_API_URL = prevApiUrl;
    if (prevWindow === undefined) delete (globalThis as any).window;
    else (globalThis as any).window = prevWindow;
  }
});

test('adminChangePassword and adminLogoutAll bind localStorage mutations to the initiating session identity', async () => {
  const prevApiUrl = process.env.NEXT_PUBLIC_API_URL;
  const prevFetch = globalThis.fetch;
  const prevWindow = (globalThis as any).window;
  process.env.NEXT_PUBLIC_API_URL = 'https://api.example.com';

  const storage = new Map<string, string>();
  (globalThis as any).window = {
    localStorage: {
      getItem: (k: string) => storage.get(k) ?? null,
      setItem: (k: string, v: string) => {
        storage.set(k, v);
      },
      removeItem: (k: string) => {
        storage.delete(k);
      },
    },
  };

  const userA = {
    id: 'admin-a',
    email: 'a@lingoroad.local',
    name: 'Admin A',
    role: 'ADMIN' as const,
    status: 'ACTIVE' as const,
    avatarUrl: null,
  };
  const sessionA1 = {
    accessToken: 'tok-a-1',
    refreshToken: 'ref-a-1',
    user: userA,
  };
  const sessionA2 = {
    accessToken: 'tok-a-2-relogin',
    refreshToken: 'ref-a-2-relogin',
    user: userA,
  };
  const sessionARotatedAfterPwd = {
    accessToken: 'tok-a-pwd-rotated',
    refreshToken: 'ref-a-pwd-rotated',
    user: userA,
  };

  try {
    const {
      adminChangePassword,
      adminLogoutAll,
      clearAdminSession,
      getStoredAdminSession,
      saveAdminSession,
    } = await import('../src/lib/admin-api-client');

    // Case 1: adminChangePassword in flight -> user logs out -> late 200 MUST NOT restore logged-out session
    {
      storage.clear();
      saveAdminSession(sessionA1);
      let resolvePwd!: (res: Response) => void;
      let pwdStarted!: () => void;
      const pwdStartedPromise = new Promise<void>((r) => {
        pwdStarted = r;
      });

      globalThis.fetch = (async (url: any) => {
        assert.ok(String(url).endsWith('/admin/auth/change-password'));
        pwdStarted();
        return new Promise<Response>((resolve) => {
          resolvePwd = resolve;
        });
      }) as typeof fetch;

      const pwdPromise = adminChangePassword({
        currentPassword: 'OldPassword1!',
        newPassword: 'NewPassword1!',
      });
      await pwdStartedPromise;

      // User logs out before change-password completes
      clearAdminSession();
      assert.equal(getStoredAdminSession(), null);

      resolvePwd({
        ok: true,
        status: 200,
        json: async () => ({ success: true, data: sessionARotatedAfterPwd }),
      } as Response);

      await pwdPromise;
      assert.equal(
        getStoredAdminSession(),
        null,
        'Late change-password response must NOT restore a logged-out session',
      );
    }

    // Case 2: adminLogoutAll in flight -> user logs in again as the SAME account A -> late 200 MUST NOT clear new session
    {
      storage.clear();
      saveAdminSession(sessionA1);
      let resolveLogoutAll!: (res: Response) => void;
      let logoutAllStarted!: () => void;
      const logoutAllStartedPromise = new Promise<void>((r) => {
        logoutAllStarted = r;
      });

      globalThis.fetch = (async (url: any) => {
        assert.ok(String(url).endsWith('/admin/auth/logout-all'));
        logoutAllStarted();
        return new Promise<Response>((resolve) => {
          resolveLogoutAll = resolve;
        });
      }) as typeof fetch;

      const logoutAllPromise = adminLogoutAll();
      await logoutAllStartedPromise;

      // User logs back into the SAME account A with brand new tokens while old logout-all is still in flight
      saveAdminSession(sessionA2);

      resolveLogoutAll({
        ok: true,
        status: 200,
        json: async () => ({ success: true, data: { revokedSessionsCount: 3 } }),
      } as Response);

      await logoutAllPromise;
      assert.equal(
        getStoredAdminSession()?.accessToken,
        'tok-a-2-relogin',
        'Late logout-all response for old session must NOT clear a newer session of the same account',
      );
      assert.equal(getStoredAdminSession()?.refreshToken, 'ref-a-2-relogin');
    }

    // Case 3: adminChangePassword hits 401 -> refreshes S1 -> S1' -> retries and still persists new rotated password session when user did NOT log out
    {
      storage.clear();
      saveAdminSession(sessionA1);
      const sessionARefreshed = {
        accessToken: 'tok-a-refreshed',
        refreshToken: 'ref-a-refreshed',
        user: userA,
      };
      let pwdAttempt = 0;

      globalThis.fetch = (async (url: any) => {
        const href = String(url);
        if (href.endsWith('/admin/auth/change-password')) {
          pwdAttempt++;
          if (pwdAttempt === 1) {
            return {
              ok: false,
              status: 401,
              json: async () => ({
                success: false,
                error: { code: 'UNAUTHORIZED', message: 'Expired' },
              }),
            } as Response;
          }
          return {
            ok: true,
            status: 200,
            json: async () => ({ success: true, data: sessionARotatedAfterPwd }),
          } as Response;
        }
        if (href.endsWith('/admin/auth/refresh')) {
          return {
            ok: true,
            status: 200,
            json: async () => ({ success: true, data: sessionARefreshed }),
          } as Response;
        }
        throw new Error(`Unexpected URL: ${href}`);
      }) as typeof fetch;

      await adminChangePassword({
        currentPassword: 'OldPassword1!',
        newPassword: 'NewPassword1!',
      });
      assert.equal(pwdAttempt, 2);
      assert.equal(
        getStoredAdminSession()?.accessToken,
        'tok-a-pwd-rotated',
        'Successful change-password after transparent token refresh must persist the rotated session',
      );
    }
  } finally {
    globalThis.fetch = prevFetch;
    if (prevApiUrl === undefined) delete process.env.NEXT_PUBLIC_API_URL;
    else process.env.NEXT_PUBLIC_API_URL = prevApiUrl;
    if (prevWindow === undefined) delete (globalThis as any).window;
    else (globalThis as any).window = prevWindow;
  }
});
